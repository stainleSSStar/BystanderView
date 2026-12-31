"""Rysuje neonowe warianty tekstur metalowych okien dla dodatkow z rodziny Bystander.

    pip install pillow numpy
    python tools/build_metal_themes.py

Z bazowych metal_*.tga (stal + czerwony zar) robi piec wersji kolorystycznych:
cyan, pink, lime, violet, amber. Pliki metal_<motyw>_*.tga trafiaja do kazdego dodatku
BystanderX (jesli lezy obok w katalogu projektow). Motywy obsluguje Metal.lua.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FAMILY = ["BystanderRec", "BystanderScore", "BystanderSpy", "BystanderMisc", "BystanderAuction", "BystanderAtlas", "BystanderQuest"]
THEMES = {
    "cyan": (0.20, 0.95, 1.00),
    "pink": (1.00, 0.25, 0.78),
    "lime": (0.55, 1.00, 0.25),
    "violet": (0.68, 0.38, 1.00),
    "amber": (1.00, 0.70, 0.20),
}
PARTS = ["plate", "face", "head", "edge", "heat", "on", "off"]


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
    for key, accent in THEMES.items():
        files = {}
        for part in PARTS:
            base = src / f"metal_{part}.tga"
            files[part] = recolour(base, accent)
            files[part].save(src / f"metal_{key}_{part}.tga")
        for name in FAMILY:
            addon = ROOT.parent / name / name
            if not addon.is_dir():
                continue
            (addon / "media").mkdir(exist_ok=True)
            for part, im in files.items():
                im.save(addon / "media" / f"metal_{key}_{part}.tga")
        print("motyw:", key)


if __name__ == "__main__":
    main()
