import json
import os
import subprocess
import sys

BASE = os.path.abspath("reports/build_docx")
SVG_DIR = os.path.join(BASE, "svg")
PNG_DIR = os.path.join(BASE, "png")
HTML_DIR = os.path.join(BASE, "html")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
PROFILE = os.path.join(BASE, "edge_profile")

os.makedirs(PNG_DIR, exist_ok=True)
os.makedirs(HTML_DIR, exist_ok=True)
os.makedirs(PROFILE, exist_ok=True)

with open(os.path.join(BASE, "svg_manifest.json"), encoding="utf-8") as f:
    items = json.load(f)

W = 1200  # CSS px width
SCALE = 1.5

failures = []
for it in items:
    svg = it["dst"]
    H = max(1, round(W * it["h"] / it["w"]))
    html = os.path.join(HTML_DIR, f"fig{it['i']:02d}.html")
    with open(html, "w", encoding="utf-8") as f:
        f.write(
            "<!doctype html><html><head><meta charset=\"utf-8\">"
            "<style>html,body{margin:0;padding:0;background:#fff;}"
            f"img{{display:block;width:{W}px;height:{H}px;}}</style></head>"
            f"<body><img src=\"../svg/fig{it['i']:02d}.svg\"></body></html>"
        )
    png = os.path.join(PNG_DIR, f"fig{it['i']:02d}.png")
    url = "file:///" + html.replace("\\", "/")
    cmd = [
        EDGE, "--headless", "--disable-gpu", "--no-first-run",
        "--no-default-browser-check", "--hide-scrollbars",
        "--allow-file-access-from-files",
        f"--force-device-scale-factor={SCALE}",
        f"--window-size={W},{H}",
        f"--user-data-dir={PROFILE}",
        f"--screenshot={png}",
        url,
    ]
    try:
        subprocess.run(cmd, capture_output=True, timeout=120)
    except Exception as exc:  # noqa: BLE001
        failures.append((it["i"], str(exc)))
        continue
    if not os.path.exists(png) or os.path.getsize(png) < 5000:
        failures.append((it["i"], "missing/small png"))
    else:
        print(f"fig{it['i']:02d}.png {os.path.getsize(png)} bytes")

print("failures:", failures)
sys.exit(1 if failures else 0)
