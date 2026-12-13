"""Build an offline report from actual captured evidence, not a live game dashboard."""
import hashlib
import html
import json
import pathlib
import subprocess
import sys

def build(root):
    root = pathlib.Path(root)
    screenshots = sorted(root.glob("[0-9][0-9]-*.png"))
    if len(screenshots) != 8:
        raise ValueError("expected eight screenshots")
    video = root / "combat.mp4"
    probe = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", str(video)]))
    stream = next(s for s in probe["streams"] if s["codec_type"] == "video")
    if float(probe["format"]["duration"]) <= 0 or stream["width"] < 320:
        raise ValueError("invalid video")
    for p in screenshots + [video]:
        subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-i", str(p), "-f", "null", "-"], check=True)
    files = screenshots + [video, root / "native.log", root / "source.txt"]
    manifest = {"source": (root / "source.txt").read_text().strip(), "engine": "Godot 4.7.2",
                "scope": "scripted viewport samples; accelerated test state; not human play or device FPS",
                "video": {"duration": probe["format"]["duration"], "width": stream["width"], "height": stream["height"]},
                "files": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in files}}
    (root / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    cards = "".join(f'<figure><img loading="lazy" src="{html.escape(p.name)}" alt="{html.escape(p.stem)}"><figcaption>{html.escape(p.stem)}</figcaption></figure>' for p in screenshots)
    (root / "index.html").write_text('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>AETHERFALL evidence</title><style>body{background:#101018;color:#eee;font:16px system-ui;margin:20px}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr));gap:16px}figure{margin:0}img,video{width:100%;border-radius:8px}video{max-width:960px}a{color:#9ee6ff}code{overflow-wrap:anywhere}</style><h1>AETHERFALL — Starfall evidence</h1><p>Scripted engine capture. Timing and positions are test-controlled. Not a human match or hardware performance test.</p><p>Source: <code>'+html.escape(manifest["source"])+'</code></p><video controls preload="metadata" src="combat.mp4"></video><p><a href="manifest.json">Evidence manifest</a> · <a href="native.log">Native test log</a></p><main>'+cards+'</main></html>')
if __name__ == "__main__":
    build(sys.argv[1])
