"""Rysuje miekkie tekstury poswiaty _s dla stylow z ozdobami (trim = true).

    pip install pillow numpy
    python tools/build_glow.py [klucz ...]

Zamiast kwadratowego wypelnienia _s robi rozmyta sylwetke paska i jego ozdob (_f + _r),
wiec poswiata (HUD, nameplate, cel, ranga, atak) idzie za ksztaltem stylu i nie ma kwadratow.
"""
from concurrent.futures import ProcessPoolExecutor
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ADDON = ROOT / "BystanderView"
OUT = ADDON / "media"


def trim_keys():
    keys = []
    for m in re.finditer(r'key = "(\w+)",\s+name = "[^"]+",\s+([^\n]+)', (ADDON / "Shapes.lua").read_text(encoding="utf-8")):
        key, rest = m.group(1), m.group(2)
        if "trim = true" in rest and key not in keys:
            keys.append(key)
    return keys


def alpha_of(path, size):
    im = Image.open(path).convert("RGBA")
    if im.size != size:
        im = im.resize(size, Image.LANCZOS)
    return np.asarray(im).astype(np.float32)[..., 3] / 255.0


def draw(key):
    s = OUT / (key + "_s.tga")
    f = OUT / (key + "_f.tga")
    r = OUT / (key + "_r.tga")
    if not (s.exists() and f.exists() and r.exists()):
        return False
    size = Image.open(s).size
    w, h = size
    sil = np.maximum(alpha_of(f, size), alpha_of(r, size))
    # rozmycie sylwetki: promien proporcjonalny do wysokosci tekstury
    rad = max(2.0, min(w, h) * 0.16)
    im = Image.fromarray((np.clip(sil, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(rad))
    glow = np.asarray(im).astype(np.float32) / 255.0
    glow = np.clip(glow * 2.1, 0, 1)
    # wygaszenie przy krawedziach, zeby poswiata nie byla ucieta na ramce tekstury
    yy = np.linspace(-1, 1, h, dtype=np.float32)[:, None]
    xx = np.linspace(-1, 1, w, dtype=np.float32)[None, :]
    edge = np.clip((1 - np.abs(yy)) * 7.0, 0, 1) * np.clip((1 - np.abs(xx)) * 7.0, 0, 1)
    glow *= edge
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (np.clip(glow, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(s)
    return True


def main():
    keys = sys.argv[1:] or trim_keys()
    with ProcessPoolExecutor(min(8, max(1, len(keys)))) as pool:
        done = sum(pool.map(draw, keys))
    print("gotowe:", done, "poswiat _s")


if __name__ == "__main__":
    main()
