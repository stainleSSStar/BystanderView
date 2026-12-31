"""Rysuje tekstury poswiaty _s dla stylow z ozdobami (trim = true) tak jak w main/build_deep.py:

    alpha = clip(1 - odleglosc_od_ksztaltu / spread) ** 2.2

Sylwetka to zlozenie prawdziwego rysunku stylu (_b, _f, _r), wiec poswiata (HUD, nameplate,
cel, ranga) idzie za ksztaltem paska i jego ozdob zamiast kwadratowego wypelnienia.

    pip install pillow numpy
    python tools/build_glow.py [klucz ...]
"""
from concurrent.futures import ProcessPoolExecutor
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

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


def shift(mask, dy, dx):
    out = np.zeros_like(mask)
    ys, xs = slice(max(dy, 0), mask.shape[0] + min(dy, 0)), slice(max(dx, 0), mask.shape[1] + min(dx, 0))
    yd, xd = slice(max(-dy, 0), mask.shape[0] + min(-dy, 0)), slice(max(-dx, 0), mask.shape[1] + min(-dx, 0))
    out[ys, xs] = mask[yd, xd]
    return out


def draw(key):
    s = OUT / (key + "_s.tga")
    paths = [OUT / (key + suf + ".tga") for suf in ("_b", "_f", "_r")]
    if not s.exists() or not all(p.exists() for p in paths):
        return False
    size = Image.open(s).size
    w, h = size
    sil = np.maximum.reduce([alpha_of(p, size) for p in paths])
    mask = sil > 0.30
    spread = max(4, int(round(min(w, h) * 0.30)))
    alpha = np.where(mask, 1.0, 0.0).astype(np.float32)
    cur = mask.copy()
    dirs = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]
    for step in range(1, spread + 1):
        dil = cur.copy()
        for dy, dx in dirs:
            dil |= shift(cur, dy, dx)
        new = dil & ~cur
        alpha[new] = (1 - step / (spread + 1)) ** 1.15
        cur = dil
    # wygaszenie przy krawedzi tekstury, zeby poswiata nie byla ucieta
    fade = max(2, int(round(min(w, h) * 0.08)))
    yy = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None]
    xx = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
    alpha *= np.clip((np.minimum(yy, xx) + 0.5) / fade, 0, 1)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(s)
    return True


def main():
    keys = sys.argv[1:] or trim_keys()
    with ProcessPoolExecutor(min(8, max(1, len(keys)))) as pool:
        done = sum(pool.map(draw, keys))
    print("gotowe:", done, "poswiat _s")


if __name__ == "__main__":
    main()
