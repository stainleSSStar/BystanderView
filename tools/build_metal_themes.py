"""Rysuje neonowe warianty tekstur metalowych okien dla dodatkow z rodziny Bystander.

    pip install pillow numpy
    python tools/build_metal_themes.py

Z bazowych metal_*.tga (stal + czerwony zar) robi neutralne, biale tekstury metal_w_*.tga:
head, edge, heat, on, off. Metal.lua barwi je kolorem wybranego motywu (46 palet: klasyczna,
25 neonowych, 20 cyberowych), wiec nie trzeba osobnych plikow dla kazdego motywu.
Pliki trafiaja do BystanderView oraz do kazdego dodatku BystanderX lezacego obok.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FAMILY = ["BystanderRec", "BystanderScore", "BystanderSpy", "BystanderMisc", "BystanderAuction", "BystanderAtlas", "BystanderQuest"]
PARTS = ["head", "edge", "heat", "on", "off"]


def recolour(path, accent):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    redness = np.clip((r - np.maximum(g, b)) / 0.75, 0, 1)
    steel = np.maximum(g, b)
    base = steel[..., None] * np.array((1.0, 0.97, 0.98))
    rgb = a[..., :3] * (1 - redness[..., None]) + (base + np.asarray(accent) * redness[..., None]) * redness[..., None]
    res = np.concatenate([rgb, a[..., 3:4]], axis=2)
    return Image.fromarray((np.clip(res, 0, 1) * 255 + 0.5).astype("uint8"), "RGBA")


def main():
    src = ROOT / "BystanderView" / "media"
    files = {part: recolour(src / f"metal_{part}.tga", (1, 1, 1)) for part in PARTS}
    for part, im in files.items():
        im.save(src / f"metal_w_{part}.tga")
    for name in ["BystanderView"] + FAMILY:
        addon = ROOT / name / name if name == "BystanderView" else ROOT.parent / name / name
        if not addon.is_dir():
            continue
        (addon / "media").mkdir(exist_ok=True)
        for part, im in files.items():
            im.save(addon / "media" / f"metal_w_{part}.tga")
        print("motyw neutralny:", name)


if __name__ == "__main__":
    main()
