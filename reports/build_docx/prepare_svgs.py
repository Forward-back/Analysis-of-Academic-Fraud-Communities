import os
import shutil
import json
from lxml import etree

SRC = r"data/outputs/audits/figures"
OUT = r"reports/build_docx/svg"
os.makedirs(OUT, exist_ok=True)

svgs = []
for root, dirs, files in os.walk(SRC):
    for f in files:
        if f.lower().endswith(".svg"):
            svgs.append(os.path.join(root, f))
svgs.sort()

items = []
for i, p in enumerate(svgs, 1):
    tree = etree.parse(p)
    rootel = tree.getroot()
    w = rootel.get("width")
    h = rootel.get("height")
    vb = rootel.get("viewBox")
    # strip units, only keep numeric px values
    def num(v):
        if not v:
            return None
        v = v.strip().replace("px", "")
        try:
            return float(v)
        except ValueError:
            return None
    W, H = num(w), num(h)
    if not W or not H:
        if vb:
            parts = [float(x) for x in vb.replace(",", " ").split()]
            if len(parts) == 4:
                W, H = parts[2], parts[3]
    if not W or not H:
        W, H = 1400, 900
    dst = os.path.join(OUT, f"fig{i:02d}.svg")
    shutil.copyfile(p, dst)
    items.append({"i": i, "src": p, "dst": dst, "w": W, "h": H})

with open(r"reports/build_docx/svg_manifest.json", "w", encoding="utf-8") as f:
    json.dump(items, f, ensure_ascii=False, indent=1)
print(f"copied {len(items)} svgs")
for it in items:
    print(it["i"], it["w"], it["h"], it["src"])
