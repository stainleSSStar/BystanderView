"""Wspolny metaliczny wyglad okien dodatkow Bystander: ciemna szczotkowana stal i rozgrzana, czerwona krawedz.

    pip install pillow numpy
    python tools/build_metal.py            zapisuje media/metal_*.tga tutaj i we wszystkich dodatkach obok
                                           (razem z Metal.lua i tools/draw.py, ktorych wzory leza w tym repozytorium)
"""
from pathlib import Path
import shutil

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FAMILY = ["BystanderView", "BystanderRec", "BystanderScore", "BystanderSpy", "BystanderMisc", "BystanderAuction", "BystanderAtlas", "BystanderQuest"]
RNG = np.random.default_rng(335)
RED, HOT = np.array((0.86, 0.06, 0.04)), np.array((1, 0.38, 0.24))


def smooth(a, n, axis):
    """Srednia ruchoma, ktora zawija sie na brzegach, wiec kafelek nie ma szwow."""
    return sum(np.roll(a, k, axis) for k in range(-n, n + 1)) / (2 * n + 1)


def brushed(w, h, streak=20, power=1.0):
    a = smooth(RNG.normal(size=(h, w)), streak, 1) * streak ** 0.5
    b = smooth(smooth(RNG.normal(size=(h, w)), streak // 2, 1), 2, 0) * streak ** 0.5
    return (a * 0.6 + b) * power


def write(name, rgb, alpha=None):
    h, w = rgb.shape[:2]
    out = np.ones((h, w, 4))
    out[..., :3] = rgb
    if alpha is not None: out[..., 3] = alpha
    return name, Image.fromarray((out.clip(0, 1) * 255 + 0.5).astype("uint8"), "RGBA")


def plate():
    """Tlo okna; dodatek przyciemnia je kolorem, stad jasny srodek skali."""
    g = 0.62 + brushed(128, 128, 24, 0.075)
    for _ in range(9):                                       # rysy: jasna krawedz i ciemny row pod nia
        y, x, n = RNG.integers(128), RNG.integers(128), RNG.integers(18, 60)
        cols = (x + np.arange(n)) % 128
        fade = np.sin(np.linspace(0, np.pi, n)) * RNG.uniform(0.06, 0.16)
        g[y, cols] += fade
        g[(y + 1) % 128, cols] -= fade
    return write("metal_plate", g[..., None] * np.array((1.0, 0.965, 0.97)))


def head():
    """Belka tytulowa: walcowana stal, a na dole rozgrzana szczelina."""
    w, h = 256, 32
    y = np.linspace(0, 1, h)[:, None]
    g = 0.235 - 0.15 * np.abs(y - 0.30) ** 0.8 + brushed(w, h, 30, 0.018)
    g += 0.20 * np.exp(-((y - 0.03) / 0.035) ** 2) - 0.05 * np.exp(-((y - 0.52) / 0.03) ** 2)
    rgb = g[..., None] * np.array((1.0, 0.95, 0.96))
    x = np.linspace(-1, 1, w)[None, :]
    way = (1 - 0.55 * np.abs(x) ** 3)[..., None]             # zar slabnie ku bokom
    rgb = rgb + (np.exp(-np.abs(y - 0.95) / 0.13) ** 1.2)[..., None] * RED * 0.55 * way
    rgb = np.where((y > 0.90)[..., None], HOT * way * 0.95, rgb)
    rgb = np.where((y > 0.965)[..., None], np.array((0.05, 0.01, 0.01)), rgb)
    return write("metal_head", rgb)


def face():
    """Lico przycisku i pola; tez barwione przez dodatek."""
    w, h = 64, 32
    y = np.linspace(0, 1, h)[:, None]
    g = 0.86 - 0.42 * y + 0.22 * np.exp(-((y - 0.04) / 0.06) ** 2) - 0.10 * (y > 0.5) + brushed(w, h, 14, 0.035)
    return write("metal_face", np.repeat(g[..., None], 3, 2))


def edge():
    """Ramka okna: osiem kratek 32x32 w kolejnosci gry: lewo, prawo, gora, dol i cztery rogi."""
    def coat(d):
        """d = odleglosc od zewnetrznej krawedzi, 0..32; kolor i krycie."""
        d = np.asarray(d, float)
        steel = np.interp(d, (0, 2, 4, 11, 15, 17), (0.02, 0.05, 0.56, 0.20, 0.09, 0.03))
        rgb = steel[..., None] * np.array((1.0, 0.95, 0.96))
        rgb += (np.exp(-np.abs(d - 19.5) / 3.0) * 0.52)[..., None] * RED
        rgb += (np.exp(-((d - 19.5) / 1.3) ** 2) * 0.32)[..., None] * HOT
        return rgb, np.interp(d, (0, 1.2, 24, 31), (0, 1, 1, 0))
    c = np.arange(32) + 0.5
    x, y = np.meshgrid(c, c)
    cells = []
    for d in (x, 32 - x, x, 32 - x): cells.append(coat(d))    # gora i dol leza w pliku obrocone, jak lewo i prawo
    for px, py in ((x, y), (32 - x, y), (x, 32 - y), (32 - x, 32 - y)):
        d = np.minimum(np.minimum(px, py), (px + py) * 0.7071 - 4.5)     # rog sciety pod skosem
        rgb, a = coat(np.maximum(d, 0))
        # czerwona zadra w rogu
        spike = np.clip(1.6 - np.abs(px - py) * 0.7, 0, 1) * np.clip((px + py - 9) / 4, 0, 1) * np.clip((44 - px - py) / 10, 0, 1)
        rgb = rgb * (1 - spike[..., None] * 0.85) + spike[..., None] * (RED * 0.6 + HOT * 0.4)
        cells.append((rgb, np.maximum(a * (d > 0), spike)))
    return write("metal_edge", np.concatenate([c[0] for c in cells], 1), np.concatenate([c[1] for c in cells], 1))


def box(on):
    """Pole wyboru: stalowa ramka, a w srodku czarna studzienka albo rozzarzony rdzen."""
    c = np.arange(32) + 0.5
    x, y = np.meshgrid(c, c)
    d = np.minimum(np.minimum(x, 32 - x), np.minimum(y, 32 - y))
    lit = np.clip(((32 - x) + (32 - y)) / 64, 0, 1)
    rgb = np.interp(d, (0, 2, 3, 6, 7.5), (0.02, 0.05, 0.62, 0.34, 0.03))[..., None] * (0.6 + 0.6 * lit[..., None])
    if on:
        core = np.clip((d - 8.5) / 1.5, 0, 1)[..., None]
        rgb = rgb + (np.exp(-np.abs(d - 9.5) / 2.0) * 0.55 * (d > 6.5))[..., None] * RED
        rgb = rgb * (1 - core) + core * (RED * (0.55 + 0.45 * lit[..., None]) + HOT * 0.45 * np.exp(-((x - 13) ** 2 + (y - 12) ** 2) / 22)[..., None])
    return write("metal_on" if on else "metal_off", rgb)


def heat():
    """Odblask zaru pod belka."""
    y, x = np.linspace(0, 1, 32)[:, None], np.linspace(-1, 1, 64)[None, :]
    a = (1 - y) ** 2.6 * (1 - np.abs(x) ** 2.5 * 0.75)
    return write("metal_heat", np.ones((32, 64, 3)) * RED, a * 0.62)


def main():
    files = [f() for f in (plate, head, face, edge, heat)] + [box(True), box(False)]
    for name in FAMILY:
        addon = ROOT.parent / name / name
        if not addon.is_dir(): continue
        (addon / "media").mkdir(exist_ok=True)
        for key, im in files: im.save(addon / "media" / f"{key}.tga")
        if addon != ROOT / "BystanderView":
            shutil.copyfile(ROOT / "BystanderView" / "Metal.lua", addon / "Metal.lua")
            (addon.parent / "tools").mkdir(exist_ok=True)
            shutil.copyfile(ROOT / "tools" / "draw.py", addon.parent / "tools" / "draw.py")
        print(name)


if __name__ == "__main__": main()
