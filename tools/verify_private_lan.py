#!/usr/bin/env python3
"""Run the existing native LAN acceptance test over loopback, with isolated saves.

This proves two-process transport only. It is not physical LAN/device acceptance.
Do not use --fixed-fps: an accelerated tick budget can expire before ENet connects.
"""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import time


ROOT = Path(__file__).resolve().parents[1]
ENGINE_VERSION = "4.7.2.stable.official.ed1daf0bf"
ERROR = re.compile(r"(?m)^\s*(?:SCRIPT ERROR|ERROR|FATAL):")


def stop(process):
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=3)


def run_case(engine, output, arguments, project):
    output.mkdir(parents=True, exist_ok=False)
    command = [engine, "--headless", "--audio-driver", "Dummy", "--path",
               str(project), "--max-fps", "60", "--script",
               "res://tests/starfall_lan.gd", "--"]
    processes = []
    handles = []
    started = time.monotonic()
    timed_out = False
    try:
        for role in ("host", "guest"):
            folder = output / role
            folder.mkdir()
            environment = os.environ.copy()
            for key, child in (("XDG_DATA_HOME", "data"),
                               ("XDG_CONFIG_HOME", "config"),
                               ("XDG_CACHE_HOME", "cache")):
                environment[key] = str(folder / child)
            log = (folder / "native.log").open("w", encoding="utf-8")
            handles.append(log)
            process = subprocess.Popen(command + [role] + arguments,
                                       env=environment, stdout=log,
                                       stderr=subprocess.STDOUT)
            processes.append((role, process))
            if role == "host":
                time.sleep(0.25)
        while any(process.poll() is None for _, process in processes):
            if any(process.poll() not in (None, 0) for _, process in processes):
                break
            if time.monotonic() - started > 80:
                timed_out = True
                break
            time.sleep(0.05)
    finally:
        for _, process in processes:
            stop(process)
        for handle in handles:
            handle.close()
    results = []
    for role, process in processes:
        log = (output / role / "native.log").read_text(encoding="utf-8", errors="replace")
        marker = "PRIVATE_LAN_PASS " + ("true" if role == "host" else "false")
        passed = (process.returncode == 0 and marker in log and not ERROR.search(log))
        results.append({"role": role, "returncode": process.returncode,
                        "pass_marker": marker in log,
                        "engine_error": bool(ERROR.search(log)), "passed": passed})
    receipt = {"command": command, "arguments": arguments, "results": results,
               "seconds": round(time.monotonic() - started, 3),
               "timed_out": timed_out,
               "passed": not timed_out and len(results) == 2 and all(r["passed"] for r in results)}
    (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--project", type=Path, default=ROOT / "game")
    args = parser.parse_args()
    version = subprocess.check_output([args.godot, "--version"], text=True, timeout=10).strip()
    if version != ENGINE_VERSION:
        raise SystemExit("Expected approved Godot " + ENGINE_VERSION + "; got " + version)
    output = args.output_dir.resolve()
    if output.exists():
        raise SystemExit("Use a fresh output directory; existing evidence is preserved.")
    output.mkdir(parents=True)
    cases = []
    for name, flags in (("crossing-allies", []), ("crown-opponents", ["crown", "opponents"])):
        result = run_case(args.godot, output / name, flags, args.project.resolve())
        cases.append({"name": name, **result})
        print(name + ": " + ("PASS" if result["passed"] else "FAIL"), flush=True)
        if not result["passed"]:
            break
    passed = len(cases) == 2 and all(case["passed"] for case in cases)
    summary = {"engine": version, "cases": cases, "passed": passed,
               "scope": "native two-process loopback UDP; no physical-device or Wi-Fi acceptance"}
    (output / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print("PRIVATE_LAN_TWO_PROCESS_" + ("PASS" if passed else "FAIL"), flush=True)
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
