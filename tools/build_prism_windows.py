"""Trzy wspolne motywy pryzmatycznych okien dla osmiu dodatkow Bystander.

python tools/build_prism_windows.py
Pillow i numpy. Zapisuje tylko nowe tekstury metal_prism* w repozytoriach obok.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FAMILY = ("BystanderView", "BystanderScore", "BystanderQuest", "BystanderSpy", "BystanderRec", "BystanderMisc", "BystanderAuction", "BystanderAtlas")
THEMES = ("prismaurora", "prismorbit", "prismwave")
COLORS = np.array(((0.35, 0.9, 1), (0.65, 0.36, 1), (1, 0.32, 0.72), (1, 0.76, 0.35), (0.35, 1, 0.72), (0.35, 0.9, 1)))


def spectrum(phase):
    position = np.asarray(phase) % 1 * (len(COLORS) - 1)
    index = np.floor(position).astype(int)
    blend = (position - index)[..., None]
    return COLORS[index % (len(COLORS) - 1)] * (1 - blend) + COLORS[(index + 1) % (len(COLORS) - 1)] * blend


def image(rgb, alpha):
    pixels = np.concatenate((np.broadcast_to(rgb, alpha.shape + (3,)), alpha[..., None]), axis=2)
    return Image.fromarray((np.clip(pixels, 0, 1) * 255 + 0.5).astype(np.uint8))


def coat(distance, color, theme, angle=0):
    tracks = (-4, 0, 4) if theme == "prismaurora" else (0,)
    rail = distance - 20
    if theme == "prismwave":
        rail = rail - 2.5 * np.sin(angle * 4)
    light = sum(np.exp(-0.5 * ((rail - offset) / 1.15) ** 2) for offset in tracks)
    glow = np.exp(-0.5 * (rail / 6) ** 2)
    alpha = np.clip(distance / 3, 0, 1) * np.clip((61 - distance) / 12, 0, 1)
    rgb = np.ones(distance.shape + (3,)) * (0.025 + 0.012 * np.clip(distance / 40, 0, 1))[..., None]
    rgb += color * (glow * 0.45 + light * 0.72)[..., None] + light[..., None] * 0.2
    alpha *= np.maximum(0.7, np.clip(glow + light, 0, 1))
    return rgb, alpha


def edge(theme):
    samples = (np.arange(192) + 0.5) / 3
    horizontal, vertical = np.meshgrid(samples, samples)
    cells = []
    phases = (0, 0.4, 0.2, 0.65)
    for distance, phase in zip((horizontal, 64 - horizontal, horizontal, 64 - horizontal), phases):
        cells.append(coat(distance, spectrum(phase), theme))
    for flipped_x, flipped_y, first, second in ((False, False, 0, 0.2), (True, False, 0.4, 0.2),
                                               (False, True, 0, 0.65), (True, True, 0.4, 0.65)):
        across = 64 - horizontal if flipped_x else horizontal
        down = 64 - vertical if flipped_y else vertical
        distance = np.where((across < 60) & (down < 60), 60 - np.hypot(across - 60, down - 60), np.minimum(across, down))
        angle = np.arctan2(np.maximum(60 - down, 0), np.maximum(60 - across, 0))
        blend = np.clip(angle / (np.pi / 2), 0, 1)[..., None]
        color = spectrum(first) * (1 - blend) + spectrum(second) * blend
        rgb, alpha = coat(distance, color, theme, angle)
        if theme == "prismorbit":
            orbit = np.minimum(np.abs(np.hypot((across - 29) * 0.75, (down - 29) * 1.2) - 8),
                               np.abs(np.hypot((across - 29) * 1.2, (down - 29) * 0.75) - 8))
            light = np.exp(-0.5 * (orbit / 1.15) ** 2) * np.clip(distance / 5, 0, 1)
            rgb += color * light[..., None] * 0.8 + light[..., None] * 0.3
        cells.append((rgb, alpha))
    atlas = image(np.concatenate([cell[0] for cell in cells], axis=1), np.concatenate([cell[1] for cell in cells], axis=1))
    return atlas.resize((512, 64), Image.Resampling.LANCZOS)


def head(theme):
    vertical, horizontal = np.mgrid[0:32, 0:256]
    position = horizontal / 255
    curve = 27 + (1.5 * np.sin(position * np.pi * 2) if theme == "prismwave" else 0)
    light = np.exp(-0.5 * ((vertical - curve) / 0.9) ** 2)
    if theme == "prismaurora": light += np.exp(-0.5 * ((vertical - curve + 4) / 0.7) ** 2) * 0.4
    if theme == "prismorbit": light *= 0.7 + 0.3 * np.cos(position * np.pi * 4) ** 2
    color = spectrum(position * 0.8)
    rgb = np.ones((32, 256, 3)) * np.array((0.035, 0.04, 0.07))
    rgb += color * (light * 0.85 + np.exp(-np.abs(vertical - curve) / 5) * 0.12)[..., None]
    alpha = np.ones((32, 256)) * 0.9
    return image(rgb, alpha)


def heat(theme):
    vertical, horizontal = np.mgrid[0:32, 0:128]
    alpha = (1 - vertical / 32) ** 3 * np.sin(np.pi * (horizontal + 0.5) / 128) ** 0.5 * 0.22
    return image(spectrum(horizontal / 160 + THEMES.index(theme) * 0.04), alpha)


def box(theme, enabled):
    vertical, horizontal = np.mgrid[0:64, 0:64]
    radius = np.hypot(horizontal - 31.5, vertical - 31.5)
    ring = np.exp(-0.5 * ((radius - 23) / 1.8) ** 2)
    rgb = np.ones((64, 64, 3)) * np.array((0.025, 0.03, 0.05))
    rgb += spectrum(np.arctan2(vertical - 31.5, horizontal - 31.5) / (2 * np.pi)) * ring[..., None] * (1 if enabled else 0.6)
    if enabled:
        first = np.abs(vertical - horizontal - 10) / np.sqrt(2)
        first = np.maximum(first, np.maximum(15 - horizontal, horizontal - 28))
        second = np.abs(vertical + horizontal - 65) / np.sqrt(2)
        second = np.maximum(second, np.maximum(26 - horizontal, horizontal - 49))
        check = np.exp(-0.5 * (np.minimum(first, second) / 2) ** 2)
        rgb += check[..., None] * np.array((0.8, 1, 1))
    return image(rgb, np.clip((28 - radius) / 2, 0, 1)).resize((32, 32), Image.Resampling.LANCZOS)


def face():
    vertical, horizontal = np.mgrid[0:32, 0:64]
    across, down = np.abs(horizontal - 31.5) - 24.5, np.abs(vertical - 15.5) - 8.5
    distance = np.hypot(np.maximum(across, 0), np.maximum(down, 0)) + np.minimum(np.maximum(across, down), 0) - 7
    grey = 0.72 + 0.25 * np.exp(-((vertical - 5) / 9) ** 2)
    return image(grey[..., None] * np.ones(3), np.clip(0.5 - distance, 0, 1))


def plate():
    vertical, horizontal = np.mgrid[0:128, 0:128]
    grey = 0.7 + 0.2 * np.exp(-((vertical - 25) / 70) ** 2) + 0.04 * np.sin(horizontal / 70)
    return image(grey[..., None] * np.ones(3), np.ones((128, 128)))


def main():
    files = {"prism_face": face(), "prism_plate": plate()}
    for theme in THEMES:
        files.update({theme + "_edge": edge(theme), theme + "_head": head(theme), theme + "_heat": heat(theme),
                      theme + "_on": box(theme, True), theme + "_off": box(theme, False)})
    for name in FAMILY:
        target = ROOT.parent / name / name / "media"
        if not target.is_dir():
            raise FileNotFoundError(target)
        for key, texture in files.items(): texture.save(target / ("metal_" + key + ".tga"))
        print(name, len(files), "tekstur pryzmatycznych")


if __name__ == "__main__":
    main()
