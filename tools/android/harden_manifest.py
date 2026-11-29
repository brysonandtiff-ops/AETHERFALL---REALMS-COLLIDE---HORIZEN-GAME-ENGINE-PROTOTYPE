#!/usr/bin/env python3
"""Strict post-export AndroidManifest.xml audit and repair for a Godot debug APK.

This works on an UNSIGNED intermediate copy only. The caller MUST run zipalign
and apksigner again after this operation. It never handles private signing keys.
The only permitted manifest change is to give AndroidX InitializationProvider
its documented ${applicationId}.androidx-startup authority, distinct from
FileProvider. Unexpected or malformed manifests fail closed.
"""
from __future__ import annotations

import argparse
import json
import struct
import zipfile
from dataclasses import dataclass, field
from pathlib import Path

NO_STRING = 0xFFFFFFFF
START_TAG = 0x0102
END_TAG = 0x0103
MAX_APK_FILES = 8000


class ManifestError(ValueError):
    pass


def u16(data: bytes, pos: int) -> int:
    return struct.unpack_from("<H", data, pos)[0]


def u32(data: bytes, pos: int) -> int:
    return struct.unpack_from("<I", data, pos)[0]


def set_u32(data: bytearray, pos: int, value: int) -> None:
    struct.pack_into("<I", data, pos, value)


@dataclass
class Element:
    name: str
    attrs: dict[str, str] = field(default_factory=dict)
    attr_positions: dict[str, tuple[int, int, int]] = field(default_factory=dict)
    children: list["Element"] = field(default_factory=list)

    def descendants(self):
        yield self
        for child in self.children:
            yield from child.descendants()


def _decode_length(data: bytes, off: int, wide: bool) -> tuple[int, int]:
    if wide:
        first = u16(data, off)
        if first & 0x8000:
            return ((first & 0x7FFF) << 16) | u16(data, off + 2), off + 4
        return first, off + 2
    first = data[off]
    if first & 0x80:
        return ((first & 0x7F) << 8) | data[off + 1], off + 2
    return first, off + 1


def _read_pool(blob: bytes) -> tuple[list[str], int, int, int]:
    if u16(blob, 0) != 3 or u16(blob, 2) != 8 or u32(blob, 4) != len(blob):
        raise ManifestError("Not a canonical Android binary XML document")
    start = 8
    if u16(blob, start) != 1 or u16(blob, start + 2) != 28:
        raise ManifestError("Unexpected AXML string-pool header")
    size = u32(blob, start + 4)
    count = u32(blob, start + 8)
    styles = u32(blob, start + 12)
    flags = u32(blob, start + 16)
    string_start = u32(blob, start + 20)
    if count > 10000 or styles != 0 or u32(blob, start + 24) != 0:
        raise ManifestError("Unsupported string pool or style table")
    if string_start != 28 + count * 4 or start + size > len(blob):
        raise ManifestError("Noncanonical string-pool offsets")
    utf8 = bool(flags & 0x100)
    values = []
    for i in range(count):
        offset = start + string_start + u32(blob, start + 28 + 4 * i)
        if offset >= start + size:
            raise ManifestError("String index escapes AXML pool")
        if utf8:
            _, offset = _decode_length(blob, offset, False)
            length, offset = _decode_length(blob, offset, False)
            values.append(blob[offset:offset + length].decode("utf-8"))
        else:
            length, offset = _decode_length(blob, offset, True)
            values.append(blob[offset:offset + 2 * length].decode("utf-16-le"))
    return values, start, size, flags


def read_manifest(blob: bytes) -> tuple[Element, dict[str, object]]:
    strings, pool_at, pool_size, flags = _read_pool(blob)

    def string(index: int) -> str | None:
        if index == NO_STRING:
            return None
        if index < 0 or index >= len(strings):
            raise ManifestError("Invalid AXML string reference")
        return strings[index]

    stack = []
    root = None
    pos = pool_at + pool_size
    while pos < len(blob):
        if pos + 8 > len(blob):
            raise ManifestError("Truncated Android XML chunk")
        kind, header_len, chunk_len = struct.unpack_from("<HHI", blob, pos)
        if chunk_len < header_len or chunk_len == 0 or pos + chunk_len > len(blob):
            raise ManifestError("Malformed AXML chunk bounds")
        if kind == START_TAG:
            if header_len != 16 or chunk_len < 36:
                raise ManifestError("Malformed AXML start node")
            ext = pos + 16
            name = string(u32(blob, ext + 4))
            attr_start = u16(blob, ext + 8)
            attr_size = u16(blob, ext + 10)
            attr_count = u16(blob, ext + 12)
            if attr_size != 20 or attr_count > 128 or ext + attr_start + attr_size * attr_count > pos + chunk_len:
                raise ManifestError("Invalid AXML attributes")
            node = Element(name or "")
            for i in range(attr_count):
                addr = ext + attr_start + attr_size * i
                key = string(u32(blob, addr + 4))
                raw = u32(blob, addr + 8)
                typ = blob[addr + 15]
                data = u32(blob, addr + 16)
                if typ == 3:
                    val = string(data)
                elif typ == 0x12:
                    val = "true" if data != 0 else "false"
                elif typ in (0x10, 0x11):
                    val = str(data)
                else:
                    val = string(raw) if raw != NO_STRING else str(data)
                if key is None or val is None:
                    raise ManifestError("Empty or unknown manifest attribute")
                node.attrs[key] = val
                node.attr_positions[key] = (addr + 8, addr + 16, typ)
            if stack:
                stack[-1].children.append(node)
            elif root is not None:
                raise ManifestError("Multiple XML roots")
            else:
                root = node
            stack.append(node)
        elif kind == END_TAG:
            if header_len != 16 or chunk_len < 24 or not stack:
                raise ManifestError("Unexpected closing XML tag")
            ending = string(u32(blob, pos + 20))
            if stack[-1].name != ending:
                raise ManifestError("Mismatched binary XML closing tag")
            stack.pop()
        pos += chunk_len
    if root is None or stack or root.name != "manifest":
        raise ManifestError("Incomplete binary manifest")

    package = root.attrs.get("package", "")
    app = next((e for e in root.children if e.name == "application"), None)
    if app is None:
        raise ManifestError("Application element not found")
    activities = [e for e in app.children if e.name in ("activity", "activity-alias")]
    names = {e.attrs.get("name") for e in activities}
    launchers = []
    for e in activities:
        if e.attrs.get("exported") != "true":
            continue
        for filt in e.children:
            if filt.name != "intent-filter":
                continue
            actions = {n.attrs.get("name") for n in filt.children if n.name == "action"}
            cats = {n.attrs.get("name") for n in filt.children if n.name == "category"}
            if "android.intent.action.MAIN" in actions and "android.intent.category.LAUNCHER" in cats:
                target = e.attrs.get("targetActivity")
                if e.name == "activity-alias" and target not in names:
                    raise ManifestError("Launcher alias targets a missing activity")
                launchers.append(e.attrs.get("name", ""))
    sdk = next((e for e in root.children if e.name == "uses-sdk"), None)
    providers = [e for e in app.children if e.name == "provider"]
    details = {
        "package": package,
        "min_sdk": int(sdk.attrs["minSdkVersion"]) if sdk else None,
        "target_sdk": int(sdk.attrs["targetSdkVersion"]) if sdk else None,
        "launchers": launchers,
        "providers": [
            {"name": e.attrs.get("name"), "authority": e.attrs.get("authorities")} for e in providers
        ],
        "permissions": [
            e.attrs.get("name") for e in root.children if e.name.startswith("uses-permission")
        ],
        "debuggable": app.attrs.get("debuggable") == "true",
        "allow_backup": app.attrs.get("allowBackup") != "false",
    }
    return root, details


def _add_pool_string(blob: bytes, text: str) -> tuple[bytearray, int, int]:
    strings, start, size, flags = _read_pool(blob)
    if text in strings:
        return bytearray(blob), strings.index(text), 0
    count = len(strings)
    utf8 = bool(flags & 0x100)
    if utf8:
        raw = text.encode("utf-8")
        if len(text) >= 128 or len(raw) >= 128:
            raise ManifestError("Unsupported long UTF-8 authority string")
        encoded = bytes((len(text), len(raw))) + raw + b"\0"
    else:
        if len(text) >= 32768:
            raise ManifestError("Authority string too long")
        encoded = struct.pack("<H", len(text)) + text.encode("utf-16-le") + b"\0\0"
    string_at = u32(blob, start + 20)
    base = bytearray(blob[start + string_at:start + size])
    new_offset = len(base)
    base += encoded
    while len(base) % 4:
        base.append(0)
    pool = bytearray(blob[start:start + 28])
    pool += blob[start + 28:start + string_at]
    pool += struct.pack("<I", new_offset)
    pool += base
    set_u32(pool, 4, len(pool))
    set_u32(pool, 8, count + 1)
    set_u32(pool, 20, string_at + 4)
    out = bytearray(blob[:start]) + pool + blob[start + size:]
    set_u32(out, 4, len(out))
    return out, count, len(pool) - size


def repair_and_verify(blob: bytes, expected_package: str) -> tuple[bytes, dict[str, object]]:
    root, before = read_manifest(blob)
    if before["package"] != expected_package:
        raise ManifestError("Unexpected package: " + str(before["package"]))
    if not before["launchers"]:
        raise ManifestError("No exported MAIN/LAUNCHER activity or alias")
    if before["min_sdk"] is None or before["target_sdk"] is None:
        raise ManifestError("Missing Android SDK compatibility metadata")
    if before["permissions"]:
        raise ManifestError("Unexpected Android permissions in evaluation app")
    if not before["debuggable"] or before["allow_backup"]:
        raise ManifestError("Unsafe debug-build flags or application backups enabled")
    if before["min_sdk"] < 24 or before["target_sdk"] < 35:
        raise ManifestError("Unsupported or outdated Android SDK policy")
    app = next(e for e in root.children if e.name == "application")
    providers = {e.attrs.get("name"): e for e in app.children if e.name == "provider"}
    file_provider = providers.get("androidx.core.content.FileProvider")
    startup = providers.get("androidx.startup.InitializationProvider")
    if not file_provider or not startup:
        raise ManifestError("Expected both FileProvider and Startup provider")
    required_file = expected_package + ".fileprovider"
    required_start = expected_package + ".androidx-startup"
    if file_provider.attrs.get("authorities") != required_file:
        raise ManifestError("FileProvider authority is not the expected package-scoped value")
    source_auth = startup.attrs.get("authorities")
    if source_auth == required_start:
        repaired = bytes(blob)
        changed = False
    elif source_auth == required_file:
        raw_off, val_off, typ = startup.attr_positions["authorities"]
        if typ != 3:
            raise ManifestError("Provider authority isn't a string resource")
        repaired_blob, new_idx, delta = _add_pool_string(blob, required_start)
        if raw_off and u32(blob, raw_off) != NO_STRING:
            set_u32(repaired_blob, raw_off + delta, new_idx)
        set_u32(repaired_blob, val_off + delta, new_idx)
        repaired = bytes(repaired_blob)
        changed = True
    else:
        raise ManifestError("Unexpected Startup authority: " + str(source_auth))
    _, after = read_manifest(repaired)
    authorities = [p["authority"] for p in after["providers"]]
    if len(authorities) != len(set(authorities)):
        raise ManifestError("Duplicate content provider authorities remain after repair")
    if after["launchers"] != before["launchers"] or after["permissions"] != before["permissions"]:
        raise ManifestError("Manifest repair altered launcher or permissions")
    if not any(p["authority"] == required_start for p in after["providers"]):
        raise ManifestError("Startup provider repair missing")
    return repaired, {"status": "REPAIRED" if changed else "ALREADY_CORRECT",
                      "package": expected_package, "launcher_aliases": after["launchers"],
                      "min_sdk": after["min_sdk"], "target_sdk": after["target_sdk"],
                      "requested_permissions": after["permissions"],
                      "debuggable": after["debuggable"], "allow_backup": after["allow_backup"],
                      "providers_before": before["providers"], "providers_after": after["providers"]}


def rewrite_unsigned_apk(source: Path, dest: Path, package: str) -> dict[str, object]:
    if source.resolve() == dest.resolve() or dest.exists():
        raise ManifestError("Must write to a NEW separate unsigned APK path")
    with zipfile.ZipFile(source) as apk:
        entries = apk.infolist()
        if len(entries) > MAX_APK_FILES or len({i.filename for i in entries}) != len(entries):
            raise ManifestError("Duplicate or excessive ZIP entries")
        manifest = apk.read("AndroidManifest.xml")
        repaired, info = repair_and_verify(manifest, package)
        with zipfile.ZipFile(dest, "x", allowZip64=True) as output:
            for item in entries:
                name = item.filename
                if name.startswith("/") or ".." in name.split("/"):
                    raise ManifestError("Unsafe APK ZIP entry name")
                # Remove stale v1 signature data. The whole APK is re-aligned and re-signed.
                upper = name.upper()
                if upper.startswith("META-INF/") and (upper.endswith((".SF", ".RSA", ".DSA", ".EC")) or upper == "META-INF/MANIFEST.MF"):
                    continue
                output.writestr(item, repaired if name == "AndroidManifest.xml" else apk.read(name))
    with zipfile.ZipFile(dest) as checked:
        _, verify = read_manifest(checked.read("AndroidManifest.xml"))
        if not verify["launchers"]:
            raise ManifestError("Launcher lost during APK ZIP rewrite")
        if checked.testzip() is not None:
            raise ManifestError("Rewritten APK has bad ZIP CRC")
    return info


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--package", required=True)
    parser.add_argument("--report", required=True, type=Path)
    args = parser.parse_args()
    try:
        info = rewrite_unsigned_apk(args.input, args.output, args.package)
        args.report.write_text(json.dumps(info, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        print("AETHERFALL_MANIFEST_HARDENED: launcher alias, unique providers, SDK and permissions verified")
    except (ManifestError, struct.error, UnicodeError, KeyError, OSError, zipfile.BadZipFile) as exc:
        parser.exit(1, "AETHERFALL_MANIFEST_HARDEN_FAILED: " + str(exc) + "\n")


if __name__ == "__main__":
    main()
