"""Buduje atlasy osmiu grubosci poswiaty bez skalowania sylwetki.

Kazda komorka zawiera ten sam rysunek i zapas przezroczystego miejsca.
Odleglosci sa liczone w jednostkach ekranu, z proporcjami warstw dodatku.
Pillow i numpy; python tools/build_glow.py [klucz ...].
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
RADII = (0.5, 1, 2, 4, 8, 12, 20, 32)
PADDING = 34
SCALE = 2
TILES = {"bar": (128, 64), "side": (64, 128), "orb": (128, 128)}


def styles():
    result = {}
    for key, kind, rest in re.findall(r'key = "(\w+)",\s+name = "[^"]+",\s+kind = "(\w+)"([^\n]*)',
                                     (ADDON / "Shapes.lua").read_text(encoding="utf-8")):
        ratio = re.search(r"ratio = ([\d.]+)", rest)
        result[key] = (kind, "deep = true" in rest, float(ratio.group(1)) if ratio else 0.5)
    return result


def geometry(kind, deep, ratio):
    width, height = (120, 12) if kind == "bar" else (104, 104) if kind == "orb" else (208 * ratio, 208)
    if deep:
        width *= 256 / 208
        height *= 2 if kind == "bar" else 256 / 208
    return width, height


def silhouette(key, size):
    layers = []
    for ending in ("_b", "_f", "_r"):
        path = OUT / (key + ending + ".tga")
        if path.exists():
            with Image.open(path) as source:
                layers.append(np.asarray(source.getchannel("A").resize(size, Image.Resampling.LANCZOS)))
    return np.maximum.reduce(layers) >= 64


def distance(mask):
    width = mask.shape[1]
    columns = np.arange(width)[None, :]
    left = np.maximum.accumulate(np.where(mask, columns, -100000), axis=1)
    right = np.minimum.accumulate(np.where(mask, columns, 100000)[:, ::-1], axis=1)[:, ::-1]
    horizontal = (np.minimum(columns - left, right - columns) / SCALE).astype(np.float32) ** 2
    squared = horizontal.copy()
    for offset in range(1, int(RADII[-1] * SCALE) + 1):
        delta = (offset / SCALE) ** 2
        np.minimum(squared[offset:], horizontal[:-offset] + delta, out=squared[offset:])
        np.minimum(squared[:-offset], horizontal[offset:] + delta, out=squared[:-offset])
    return np.sqrt(squared)


def profile(distances, radius):
    normalized = distances / radius
    core = 0.55 * np.exp(-0.5 * (normalized / 0.18) ** 2)
    soft = 0.45 * np.exp(-0.5 * (normalized / 0.46) ** 2)
    return (core + soft) * np.clip((1 - normalized) / 0.15, 0, 1)


def draw(item):
    key, (kind, deep, ratio) = item
    width, height = geometry(kind, deep, ratio)
    padding = PADDING * SCALE
    mask = np.pad(silhouette(key, (round(width * SCALE), round(height * SCALE))), padding)
    distances = distance(mask)
    tile_width, tile_height = TILES[kind]
    atlas = Image.new("RGBA", (tile_width * 2, tile_height * 4), (255, 255, 255, 0))
    for index, radius in enumerate(RADII):
        alpha = Image.fromarray((profile(distances, radius) * 255).astype(np.uint8))
        alpha = alpha.resize((tile_width, tile_height), Image.Resampling.LANCZOS)
        pixels = np.array(alpha)
        pixels[0, :], pixels[-1, :], pixels[:, 0], pixels[:, -1] = 0, 0, 0, 0
        tile = Image.new("RGBA", (tile_width, tile_height), (255, 255, 255, 0))
        tile.putalpha(Image.fromarray(pixels))
        atlas.paste(tile, ((index % 2) * tile_width, (index // 2) * tile_height))
    atlas.save(OUT / (key + "_s.tga"))
    return key


def main():
    available = styles()
    selected = sys.argv[1:] or list(available)
    with ProcessPoolExecutor(min(8, max(1, len(selected)))) as pool:
        completed = list(pool.map(draw, ((key, available[key]) for key in selected)))
    print("gotowe:", len(completed), "atlasow poswiaty")


if __name__ == "__main__":
    main()
