"""Rysuje ksztalty HUD-a: *_f wypelnienie, *_b tlo, *_o polysk i cieniowanie krawedzi, *_s miekki cien.

    pip install pillow numpy
    python tools/build_media.py

Kazdy ksztalt rysowany jest dla lewej strony ekranu, prawa strona to odbicie w grze.
Rysunek ma margines M pikseli, o ktory kod w Shapes.lua koryguje przycinanie paska.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "BystanderView" / "media"
S = 4           # nadprobkowanie
M = 4           # margines na obrys


def grid(w, h):
    y, x = np.mgrid[0:h * S, 0:w * S]
    return (x + 0.5) / S, (y + 0.5) / S


def ramp(t, low=0.62):
    """Cieniowanie w poprzek paska: jasny srodek, ciemniejsze krawedzie."""
    return low + (1 - low) * np.clip(1 - np.abs(t * 2 - 0.85) ** 1.7, 0, 1)


def blur(a, radius):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(radius)), float) / 255


def shrink(a, w, h):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).resize((w, h), Image.BOX), float) / 255


def dress(name, mask, streak):
    """Swiatlo z lewej od gory na zaokraglonych krawedziach, smuga polysku i cien wokol ksztaltu."""
    h, w = mask.shape[0] // S, mask.shape[1] // S
    solid = mask.astype(float)
    gy, gx = np.gradient(blur(solid, 1.7 * S))
    lit = (gx * 0.5 + gy * 0.85) * 1.7 * S * 2.6
    white = np.clip(lit, 0, 1) * 0.6
    if streak is not None:
        white = np.maximum(white, 0.45 * np.exp(-((streak - 0.3) / 0.12) ** 2))
    dark = np.clip(-lit, 0, 1) * 0.6
    white, dark = shrink(white * solid, w, h), shrink(dark * solid, w, h)
    alpha = white + dark * (1 - white)
    write(name + "_o", white / np.maximum(alpha, 1e-3), alpha)
    # cien ma wlasne plotno, o 16 px wieksze z kazdej strony
    pad = 16 * S
    wide = np.pad(solid, pad)
    y, x = np.mgrid[0:wide.shape[0], 0:wide.shape[1]]
    edge = np.minimum(np.minimum(x, wide.shape[1] - 1 - x), np.minimum(y, wide.shape[0] - 1 - y)) / (5 * S)
    soft = np.clip(np.maximum(blur(wide, 3 * S), blur(wide, 6 * S) * 1.15) * 1.25, 0, 1) * np.clip(edge, 0, 1)
    tw, th = max(32, w // 2), max(32, h // 2)
    write(name + "_s", np.ones((th, tw)), shrink(soft, tw, th))


def save(name, mask, shade, streak=None, glow=0, back=True):
    dress(name, mask, streak)
    h, w = mask.shape[0] // S, mask.shape[1] // S
    small = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).resize((w, h), Image.BOX), float) / 255
    alpha, light = small(mask), small(np.where(mask > 0, shade, 0)) / np.maximum(small(mask), 1e-3)
    if glow:
        halo = np.asarray(Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(glow)), float) / 255
        light = np.where(alpha > 0.02, light, 1)
        alpha = np.maximum(alpha, np.clip(halo * 1.1, 0, 0.6))
    write(name + "_f", np.where(alpha > 0.01, np.clip(light, 0, 1), 1), alpha)
    if back:
        im = Image.fromarray((mask * 255).astype("uint8"))
        wide = small(np.asarray(im.filter(ImageFilter.MaxFilter(2 * 2 * S + 1)), float) / 255)      # obrys 2 px
        core = small(np.asarray(im, float) / 255)
        edge = np.clip(wide - core, 0, 1)
        write(name + "_b", edge * 0.02 + core * 0.10, wide * 0.72 + edge * 0.18)


def write(name, light, alpha):
    h, w = alpha.shape
    px = np.zeros((h, w, 4), "uint8")
    px[..., :3] = (np.clip(light, 0, 1) * 255)[..., None]
    px[..., 3] = np.clip(alpha, 0, 1) * 255
    head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, 32, 0x28])
    (OUT / f"{name}.tga").write_bytes(head + px[..., [2, 1, 0, 3]].tobytes())


def arc(sag, thick, w=128, h=256):
    """Luk '(' o strzalce sag. Zwraca maske, pozycje w poprzek 0-1 i wzdluz 0-1."""
    x, y = grid(w, h)
    half = h / 2 - M
    radius = (half * half + sag * sag) / (2 * sag)
    cx = M + radius
    r = np.hypot(x - cx, y - h / 2)
    ang = np.arctan2(y - h / 2, cx - x)
    top = np.arcsin(min(1, half / radius))
    along = (ang + top) / (2 * top)
    return (r <= radius) & (r >= radius - thick) & (y >= M) & (y <= h - M), (radius - r) / thick, along, r, radius


def cells(along, n, gap):
    return (along * n) % 1 > gap


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    # --- luki -------------------------------------------------------------
    mask, t, a, r, R = arc(46, 17)
    save("arc", mask, ramp(t), t)
    save("arccell", mask & cells(a, 20, 0.2), ramp(t), t)
    mask, t, a, r, R = arc(46, 7)
    save("arcthin", mask, ramp(t, 0.8), t)
    mask, t, a, r, R = arc(46, 6)
    save("neon", np.roll(mask, 5 * S, 1), np.ones_like(t), glow=4)
    # kropki
    x, y = grid(128, 256)
    n, half, sag = 17, 124 - 6, 46
    radius = (half * half + sag * sag) / (2 * sag)
    top, dots = np.arcsin(half / radius), np.zeros_like(x, bool)
    shade = np.ones_like(x)
    for i in range(n):
        th = -top + 2 * top * i / (n - 1)
        px, py = M + 6 + radius - radius * np.cos(th), 128 + radius * np.sin(th)
        d = np.hypot(x - px, y - py)
        dots |= d <= 5.6
        shade = np.where(d <= 5.6, 1 - 0.35 * np.clip(np.hypot(x - px + 1.5, y - py + 1.5) / 7, 0, 1), shade)
    save("dots", dots, shade)
    # ostrze: gruby srodek, spiczaste konce
    mask, t, a, r, R = arc(46, 26)
    width = np.sin(np.clip(a, 0, 1) * np.pi) ** 0.8
    save("blade", mask & (t <= width), ramp(t / np.maximum(width, 0.05)), t / np.maximum(width, 0.05))
    # pazur: szeroki u dolu, ostry u gory
    width = np.clip(a, 0, 1) ** 0.75
    save("claw", mask & (t <= width), ramp(t / np.maximum(width, 0.05)), t / np.maximum(width, 0.05))
    # skrzydlo: skosne piora
    mask, t, a, r, R = arc(46, 30)
    save("wing", mask & cells(a + (1 - t) * 0.035, 13, 0.16) & (t <= 0.35 + 0.65 * np.sin(np.clip(a, 0, 1) * np.pi)), 0.6 + 0.4 * t)
    # pierscien: polowa okregu
    mask, t, a, r, R = arc(124, 13)
    save("ring", mask, ramp(t), t)
    save("ringcell", mask & cells(a, 30, 0.22), ramp(t), t)
    # --- katowe -------------------------------------------------------------
    y0 = np.abs(y - 128) / 124
    left = M + 44 * y0
    t = (x - left) / 17
    body = (y >= M) & (y <= 252)
    save("chevron", body & (t >= 0) & (t <= 1), ramp(t), t)
    left = M + 34 * np.clip((y0 - 0.55) / 0.45, 0, 1)
    t = (x - left) / 15
    save("clamp", body & (t >= 0) & (t <= 1), ramp(t), t)
    step = np.floor((y - M) / 248 * 16)
    long = 14 + 30 * np.sin((step + 0.5) / 16 * np.pi)
    t = (x - (M + 46 - long)) / long
    save("ladder", body & (t >= 0) & (t <= 1) & (((y - M) / 248 * 16) % 1 > 0.2), 0.6 + 0.4 * np.clip(t, 0, 1))
    # --- slupy --------------------------------------------------------------
    x, y = grid(32, 256)
    body = (x >= M) & (x <= 28) & (y >= M) & (y <= 252)
    t = (x - M) / 24
    save("pillar", body, ramp(t), t)
    save("pillarcell", body & (((y - M) / 248 * 20) % 1 > 0.2), ramp(t), t)
    # --- poziome ------------------------------------------------------------
    x, y = grid(256, 32)
    body = (x >= M) & (x <= 252) & (y >= M) & (y <= 28)
    t = (y - M) / 24
    save("flat", body, 1 - 0.3 * t, t)
    save("glass", body, np.where(t < 0.45, 1.0 - 0.25 * t, 0.62 + 0.25 * t))
    slant = body & (x - M >= (28 - y) * 0.6) & (252 - x >= (y - M) * 0.6)
    save("slant", slant, 1 - 0.35 * t, t)
    save("block", body & (((x - M) / 248 * 24) % 1 > 0.16), ramp(t, 0.7))
    # --- kula ---------------------------------------------------------------
    x, y = grid(128, 128)
    d = np.hypot(x - 64, y - 64) / 60
    light = 0.45 + 0.4 * np.clip(1 - np.hypot(x - 50, y - 44) / 70, 0, 1) + 0.3 * np.exp(-(((x - 46) / 16) ** 2 + ((y - 34) / 9) ** 2))
    save("orb", d <= 1, light)
    # --- drobiazgi ------------------------------------------------------------
    x, y = grid(32, 32)
    d = np.hypot(x - 16, y - 16)
    save("pip", d <= 11, 1 - 0.4 * np.clip(np.hypot(x - 13, y - 12) / 14, 0, 1))


if __name__ == "__main__":
    build()
    files = list(OUT.glob("*.tga"))
    print("ksztalty gotowe, w media jest", len(files), "plikow,", sum(f.stat().st_size for f in files) // 1024, "KB")
