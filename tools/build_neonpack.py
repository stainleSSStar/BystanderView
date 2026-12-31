"""Rysuje style z wersji 1.16.0: dziesiec neonowych motywow, kazdy jako pasek, luk, kula i ramka czatu.

    pip install pillow numpy
    python tools/build_neonpack.py [motyw ...]

Kazdy motyw rysuje te same warstwy co styles z tools/build_*.py:
    bar:  T_f, T_b, T_o, T_s, T_r, T_g           (uklad 120 x 12)
    side: sideT_f, sideT_b, sideT_o, sideT_s, sideT_r, sideT_g
    orb:  orbT_f, orbT_b, orbT_o, orbT_s, orbT_r, orbT_g
    chat: chat_T_b, chat_T_r, chat_T_g            (9-slice 128 px)

Pliki trafiaja do BystanderView/media.
Wzorzec: tools/build_crimson.py (Kit, tube, orn, rail).
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import sys

import numpy as np

TOOLS = Path(__file__).resolve().parent
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import build_chat as W
import build_deep as D
import build_side as B
from build_forge import Orb
from build_neon import hexes

HERE = Path(__file__).resolve().parent
OUT = TOOLS.parent / "BystanderView" / "media"
D.OUT = OUT
B.OUT = OUT

clip, BLACK, WHITE = B.clip, B.BLACK, B.WHITE
box, disc, gem, seg, spike, leaf, union = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union

S, H, K, G = "solid", "hot", "dark", "fill"

CYAN = (0.25, 0.9, 1.0)
ICE = (0.72, 0.95, 1.0)
PINK = (1.0, 0.22, 0.78)
VIOLET = (0.68, 0.32, 1.0)
LIME = (0.55, 1.0, 0.28)
AMBER = (1.0, 0.68, 0.14)
GOLD = (1.0, 0.8, 0.26)
BLUE = (0.2, 0.55, 1.0)
TEAL = (0.2, 1.0, 0.8)
PRISM = [PINK, VIOLET, (0.3, 0.82, 1.0), LIME, AMBER, (1.0, 0.38, 0.3)]
METAL = (0.055, 0.068, 0.098)

SQ2 = np.sqrt(2.0)


# ---------------------------------------------------------------------------
# Pomocnicze ksztalty i rysowanie neonu
# ---------------------------------------------------------------------------
def tube(l, inside, d, color, core, halo, power):
    """Swiecacy neon: szeroka poswiata, kolor tuby i jasny bialawy rdzen."""
    c = np.asarray(color, float)
    l.add(c, clip(1 - np.maximum(d, 0) / halo) ** 2 * power)
    l.add(c, inside(d - core))
    l.add(c * 0.4 + 0.6, inside(d - core * 0.4))


def ringd(u, v, cx, cy, r, w=0.35):
    return np.abs(np.hypot(u - cx, v - cy) - r) - w


def ellip(u, v, cx, cy, a, b, w=0.35, rot=0.0):
    c, s = np.cos(rot), np.sin(rot)
    x, y = (u - cx) * c + (v - cy) * s, -(u - cx) * s + (v - cy) * c
    return np.abs(np.hypot(x / a, y / b) - 1) * min(a, b) - w


def star(u, v, cx, cy, r, arm=1.7, thin=0.34):
    """Czteroramienna iskra o promieniu r (moze byc tablica)."""
    wx, hy = r * thin, r * arm
    m = np.minimum(wx, hy)
    g1 = (np.abs(u - cx) / wx + np.abs(v - cy) / hy - 1) * m * 0.8
    g2 = (np.abs(u - cx) / hy + np.abs(v - cy) / wx - 1) * m * 0.8
    return np.minimum(g1, g2)


def hexsd(u, v, cx, cy, r):
    return np.maximum(np.abs(u - cx) * 0.8660254 + np.abs(v - cy) * 0.5, np.abs(v - cy)) - r


def hexring(u, v, cx, cy, r, w=0.35):
    return np.abs(hexsd(u, v, cx, cy, r)) - w


def poly(u, v, *pts):
    """Wielokat wypukly, kolejnosc punktow dowolna wzgledem kierunku."""
    p = np.array(pts, float)
    q = np.roll(p, -1, 0)
    if np.sum(p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]) < 0:
        p = p[::-1]
        q = np.roll(p, -1, 0)
    d = np.full(np.shape(u), -1e9)
    for (ax, ay), (bx, by) in zip(p, q):
        d = np.maximum(d, ((u - ax) * (by - ay) - (v - ay) * (bx - ax)) / np.hypot(bx - ax, by - ay))
    return d


def hook(u, v, pts, w0, w1=0.12):
    """Zwezajacy sie rog albo ostrze wzdluz krzywej (Beziera) przez pts."""
    p = np.array(pts, float)
    t = np.linspace(0, 1, 22)[:, None]
    line = (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t ** 2 * p[2] if len(p) == 3 else p[0] + t * (p[1] - p[0])
    out = np.full(np.shape(u), 1e9)
    for (ax, ay), (bx, by), k in zip(line, line[1:], t[:, 0]):
        out = np.minimum(out, seg(u, v, ax, ay, bx, by, w0 + (w1 - w0) * k ** 1.3))
    return out


def every(K_, s, step):
    """Odcinki dlugosci step (na kuli dopasowane do obwodu): polozenie od srodka odcinka i jego numer."""
    if K_.loop:
        step = K_.loop / round(K_.loop / step)
    n = np.floor(s / step)
    return s - (n + 0.5) * step, n.astype(int), step


# ---------------------------------------------------------------------------
# Motywy: ozdoba(u, v) i szyna(K, s, t)
# u: 0 na krawedzi okna, dodatnie do srodka, ujemne na zewnatrz; v w poprzek
# s: wzdluz krawedzi, t: 0 na szynie, dodatnie na zewnatrz
# ---------------------------------------------------------------------------
def voltaic_orn(u, v):
    body = union(box(u, v, -2.4, -4.8, 1.2, 4.8, 0.9), gem(u, v, -1.0, 0, 3.4, 5.6))
    main = union(seg(u, v, 1.0, -4.2, -1.8, -1.8, 0.34), seg(u, v, -1.8, -1.8, 0.8, -0.4, 0.34),
                 seg(u, v, 0.8, -0.4, -2.4, 1.8, 0.34), seg(u, v, -2.4, 1.8, -0.2, 4.6, 0.34))
    branches = union(seg(u, v, -1.8, -1.8, -5.6, -3.6, 0.25), seg(u, v, 0.8, -0.4, -4.4, -0.6, 0.23),
                     seg(u, v, -2.4, 1.8, -6.2, 0.6, 0.25), seg(u, v, -0.2, 4.6, -3.4, 6.2, 0.25))
    casing = union(seg(u, v, 1.0, -4.2, -1.8, -1.8, 0.6), seg(u, v, -1.8, -1.8, 0.8, -0.4, 0.6),
                   seg(u, v, 0.8, -0.4, -2.4, 1.8, 0.6), seg(u, v, -2.4, 1.8, -0.2, 4.6, 0.6),
                   seg(u, v, -1.8, -1.8, -5.6, -3.6, 0.46), seg(u, v, 0.8, -0.4, -4.4, -0.6, 0.42),
                   seg(u, v, -2.4, 1.8, -6.2, 0.6, 0.46), seg(u, v, -0.2, 4.6, -3.4, 6.2, 0.46))
    tips = union(disc(u, v, -5.6, -3.6, 0.55), disc(u, v, -4.4, -0.6, 0.5),
                 disc(u, v, -6.2, 0.6, 0.55), disc(u, v, -3.4, 6.2, 0.5))
    return [(S, union(body, casing), METAL), (H, main, CYAN), (H, branches, (0.45, 0.7, 1)), (H, tips, ICE)]


def voltaic_rail(k, s, t):
    x, i, step = every(k, s, 15)
    zig = union(seg(x, t, -5.0, -1.5, -1.8, 1.2, 0.34), seg(x, t, -1.8, 1.2, 1.4, -1.2, 0.34),
                seg(x, t, 1.4, -1.2, 5.0, 1.5, 0.34))
    casing = union(seg(x, t, -5.4, -1.5, -1.8, 1.65, 0.6), seg(x, t, -1.8, 1.65, 1.4, -1.65, 0.6),
                   seg(x, t, 1.4, -1.65, 5.4, 1.5, 0.6))
    dot = np.where(i % 2 == 0, disc(x, t, 0.0, 0.0, 0.55), 99)
    return [(S, casing, METAL), (H, zig, CYAN), (H, dot, ICE)]


def pulsar_orn(u, v):
    body = union(disc(u, v, 0.0, 0.0, 9.2), disc(u, v, -1.4, 0.0, 5.0))
    casing = union(ringd(u, v, 0, 0, 5.6, 0.75), ringd(u, v, 0, 0, 3.2, 0.62))
    return [(S, union(body, casing), METAL),
            (H, ringd(u, v, 0, 0, 3.2, 0.3), PINK),
            (H, ringd(u, v, 0, 0, 5.6, 0.28), VIOLET),
            (H, ringd(u, v, 0, 0, 8.0, 0.26), (0.45, 0.6, 1)),
            (G, disc(u, v, 0, 0, 1.15), ICE)]


def pulsar_rail(k, s, t):
    x, i, step = every(k, s, 22)
    casing = union(np.abs(t) - 1.95, np.where(i % 2 == 0, ringd(x, t, 0, 0, 3.0, 0.55), 99))
    dot = np.where(i % 2 == 0, disc(x, t, 0.0, 0.0, 0.8), 99)
    return [(S, casing, METAL),
            (H, ringd(x, t, 0, 0, 1.7, 0.28), PINK),
            (H, ringd(x, t, 0, 0, 3.0, 0.26), VIOLET),
            (G, dot, ICE)]


def spectra_orn(u, v):
    body = poly(u, v, (1.2, -5.4), (1.2, 5.4), (-5.4, 0.0))
    parts = [(S, body, METAL)]
    for j in range(5):
        y0 = (j - 2) * 1.85
        d = np.abs(v - y0 - 0.32 * u) - 0.34
        d = np.maximum(d, body + 0.35)
        parts.append((H, d, PRISM[j]))
    return parts


def spectra_rail(k, s, t):
    q = (s + 0.75 * t) % 6.0
    stripe = np.maximum(np.abs(q - 3.0) - 2.4, np.abs(t) - 2.15)
    idx = np.floor((s + 0.75 * t) / 6.0).astype(int) % len(PRISM)
    parts = [(S, np.abs(t) - 2.0, METAL)]
    for j, c in enumerate(PRISM):
        parts.append((H, np.where(idx == j, stripe, 99), c))
    return parts


def iontrail_orn(u, v):
    cas, trails, heads, cores = [], [], [], []
    for k_ in (-2, -1, 0, 1, 2):
        y, x0 = 1.55 * k_, 1.4
        dx = -8.0 - (1.0 if k_ == 0 else 0.6 if abs(k_) == 1 else 0.0)
        dy = -0.32 * k_
        w = 0.95 if k_ == 0 else 0.72
        col = TEAL if abs(k_) == 1 or k_ == 0 else (0.25, 0.7, 1)
        trails.append((leaf(u, v, x0, y, dx, dy, w), col))
        cas.append(leaf(u, v, x0, y, dx, dy, w + 0.28))
        heads.append(disc(u, v, x0 + dx, y + dy, w + 0.06))
        cores.append(disc(u, v, x0 + dx, y + dy, w * 0.7))
    body = gem(u, v, 0.8, 0, 2.6, 3.4)
    parts = [(S, union(body, *cas, *heads), METAL)]
    parts += [(H, d, c) for d, c in trails]
    parts.append((G, union(*cores), ICE))
    return parts


def iontrail_rail(k, s, t):
    x, i, step = every(k, s, 24)
    cas, trails, heads = [], [], []
    for j, (yy, sl, ln, w) in enumerate(((-1.15, 0.55, 15.0, 0.62), (0.15, -0.42, 17.0, 0.7), (1.25, 0.5, 14.0, 0.55))):
        d = leaf(x, t, -ln / 2, yy, ln, sl, w)
        trails.append((d, TEAL if j != 1 else (0.25, 0.7, 1)))
        cas.append(leaf(x, t, -ln / 2, yy, ln, sl, w + 0.3))
        heads.append(disc(x, t, ln / 2, yy + sl, w + 0.06))
    parts = [(S, union(np.abs(t) - 1.9, *cas, *heads), METAL)]
    parts += [(H, d, c) for d, c in trails]
    parts.append((G, union(*[disc(x, t, ln / 2, yy + sl, 0.62) for yy, sl, ln in ((-1.15, 0.55, 15.0), (0.15, -0.42, 17.0), (1.25, 0.5, 14.0))]), ICE))
    return parts


def blitzen_orn(u, v):
    body = gem(u, v, 0, 0, 4.2, 5.4)
    main = star(u, v, -0.4, 0.0, 2.3, 1.5)
    s1, s2 = star(u, v, -4.2, 3.0, 1.45, 1.5), star(u, v, -3.6, -3.2, 1.15, 1.5)
    s3 = star(u, v, 1.2, 4.2, 0.95, 1.5)
    casing = union(star(u, v, -0.4, 0.0, 2.7, 1.5), star(u, v, -4.2, 3.0, 1.85, 1.5),
                   star(u, v, -3.6, -3.2, 1.5, 1.5), star(u, v, 1.2, 4.2, 1.3, 1.5))
    dots = union(disc(u, v, -6.4, 0.6, 0.55), disc(u, v, -1.6, 5.4, 0.45), disc(u, v, -6.0, -4.8, 0.4))
    return [(S, union(body, casing), METAL), (H, main, GOLD), (H, union(s1, s2), AMBER),
            (H, s3, ICE), (H, dots, (1, 0.9, 0.6))]


def blitzen_rail(k, s, t):
    x, i, step = every(k, s, 20)
    t0 = 0.75 * np.sin(i * 1.7)
    r = 0.72 + 0.46 * ((i * 5) % 3) / 2.0
    st = star(x, t - t0, 0.0, 0.0, r, 1.4)
    cas = star(x, t - t0, 0.0, 0.0, r + 0.32, 1.4)
    dot = np.where((i % 3) != 1, disc(x, t, 0.0, 0.0, 0.38), 99)
    return [(S, union(np.abs(t) - 1.85, cas), METAL),
            (H, np.where(i % 2 == 0, st, 99), GOLD),
            (H, np.where(i % 2 == 1, st, 99), AMBER),
            (H, dot, ICE)]


def lumen_orn(u, v):
    body = hexsd(u, v, 0, 0, 6.4)
    casing = np.maximum(hexring(u, v, 0, 0, 5.4, 0.55), hexring(u, v, 0, 0, 2.7, 0.5))
    dots = union(*[disc(u, v, 4.2 * np.cos(a), 4.2 * np.sin(a), 0.55)
                   for a in np.radians((0, 60, 120, 180, 240, 300))])
    return [(S, union(body, casing), METAL),
            (H, hexring(u, v, 0, 0, 5.4, 0.34), LIME),
            (H, hexring(u, v, 0, 0, 2.7, 0.32), (0.25, 0.95, 0.65)),
            (H, dots, (0.8, 1, 0.35)),
            (G, disc(u, v, 0, 0, 1.15), (0.85, 1, 0.55))]


def lumen_rail(k, s, t):
    dist, val = hexes(s, t, 6.0)
    edges = np.maximum(np.abs(dist) - 0.33, np.abs(t) - 2.0)
    lit = np.maximum(np.where(val > 0.70, 1.55 - dist, 99), np.abs(t) - 1.85)
    return [(S, np.abs(t) - 1.95, METAL), (H, edges, LIME), (G, lit, (0.75, 1, 0.45))]


def chroma_orn(u, v):
    body = gem(u, v, 0.2, 0, 4.0, 5.8)
    cas, waves = [], []
    for ph, amp, col in ((0.0, 3.6, PINK), (np.pi, 2.8, VIOLET), (np.pi / 2, 2.0, (0.3, 0.85, 1))):
        s_ = np.sin(u * 0.85 + ph)
        d = np.maximum(np.maximum(np.abs(v - amp * s_) - 0.42, np.abs(v) - 5.8),
                       np.maximum(u - 1.6, -u - 8.6))
        waves.append((d, col))
        c = np.maximum(np.maximum(np.abs(v - amp * s_) - 0.72, np.abs(v) - 6.0),
                       np.maximum(u - 1.8, -u - 8.8))
        cas.append(c)
    return [(S, union(body, *cas), METAL)] + [(H, d, c) for d, c in waves]


def chroma_rail(k, s, t):
    period = 16.0
    w = 2 * np.pi / period if not k.loop else 2 * np.pi * max(1, round(k.loop / period)) / k.loop
    parts = [(S, np.abs(t) - 2.0, METAL)]
    for ph, amp, col in ((0.0, 1.6, PINK), (np.pi, 1.3, VIOLET), (np.pi / 2, 0.9, (0.3, 0.85, 1))):
        d = np.maximum(np.abs(t - amp * np.sin(s * w + ph)) - 0.38, np.abs(t) - 2.1)
        parts.append((H, d, col))
    return parts


def radiance_orn(u, v):
    band = np.maximum(np.abs(u - 0.9) - 0.55, np.abs(v) - 5.4)
    cas, rays, tips = [], [], []
    for y in np.linspace(-4.4, 4.4, 7):
        L = 7.4 - 1.8 * abs(y) / 4.4
        by = y * 0.72
        cas.append(spike(u, v, 0.5, by, -L, y * 0.35, 0.75))
        rays.append(spike(u, v, 0.5, by, -L, y * 0.35, 0.34))
        tips.append(disc(u, v, 0.5 - L, by + y * 0.35, 0.55))
    body = union(gem(u, v, 0.6, 0, 3.2, 5.8), band)
    return [(S, union(body, *cas), METAL), (H, band, GOLD), (H, union(*rays), GOLD),
            (H, union(*tips), (1, 0.92, 0.6)), (G, gem(u, v, 0.8, 0, 1.1, 2.2), ICE)]


def radiance_rail(k, s, t):
    x, i, step = every(k, s, 14)
    h = 2.1 + 0.5 * ((i * 5) % 3) / 2
    cas, rays = [], []
    for jx in (-3.2, 0.0, 3.2):
        hh = h * 0.75 + (0.5 if jx == 0 else 0.0)
        cas.append(spike(x, t, jx, -0.9, 0.0, hh + 0.45, 0.75))
        rays.append(spike(x, t, jx, -0.9, 0.0, hh, 0.33))
    base = np.abs(t + 0.9) - 0.42
    dot = np.where(i % 2 == 0, disc(x, t, 0.0, 0.0, 0.5), 99)
    return [(S, union(np.abs(t) - 1.5, *cas), METAL), (H, base, (1, 0.6, 0.15)),
            (H, union(*rays), GOLD), (H, dot, ICE)]


def surge_orn(u, v):
    cx, cy = 1.2, 0.0
    du, dv = u - cx, v - cy
    r, a = np.hypot(du, dv), np.arctan2(dv, du)
    f = (a / (2 * np.pi) * 3 + r * 0.16) % 1.0
    arc = np.abs(f - 0.5) * (2 * np.pi * np.maximum(r, 0.4) / 3)
    arm = np.maximum(arc - 0.34, np.maximum(r - 8.6, 1.0 - r))
    cas = np.maximum(arc - 0.66, np.maximum(r - 8.8, 0.7 - r))
    body = disc(u, v, cx, cy, 8.9)
    return [(S, union(body, cas), METAL), (H, arm, BLUE),
            (H, ringd(u, v, cx, cy, 6.4, 0.28), (0.55, 0.35, 1)),
            (G, disc(u, v, cx, cy, 1.5), ICE)]


def surge_rail(k, s, t):
    x, i, step = every(k, s, 20)
    r, a = np.hypot(x, t), np.arctan2(t, x)
    f = (a / (2 * np.pi) * 2 + r * 0.32) % 1.0
    arc = np.abs(f - 0.5) * (2 * np.pi * np.maximum(r, 0.35) / 2)
    arm = np.maximum(arc - 0.3, np.maximum(r - 2.9, 0.8 - r))
    cas = np.maximum(arc - 0.58, np.maximum(r - 3.1, 0.5 - r))
    core = np.where(r < 0.8, disc(x, t, 0, 0, 0.72), 99)
    return [(S, union(np.abs(t) - 1.9, cas), METAL), (H, arm, BLUE), (G, core, (0.6, 0.45, 1))]


def quasar_orn(u, v):
    body = gem(u, v, -0.4, 0, 4.9, 6.4)
    ring_ = ellip(u, v, -0.2, 0.0, 6.4, 2.5, 0.48, np.radians(25))
    cas_r = ellip(u, v, -0.2, 0.0, 6.4, 2.5, 0.88, np.radians(25))
    jets_c = union(seg(u, v, -0.7, -6.4, -0.7, 6.4, 0.68), seg(u, v, 0.7, -5.0, 0.7, 5.0, 0.52))
    jets = union(seg(u, v, -0.7, -5.8, -0.7, 5.8, 0.34), seg(u, v, 0.7, -4.4, 0.7, 4.4, 0.24))
    core_cas = disc(u, v, -0.2, 0.0, 2.0)
    return [(S, union(body, cas_r, jets_c, core_cas), METAL),
            (H, ring_, VIOLET), (H, jets, (0.45, 0.85, 1)),
            (H, star(u, v, -0.2, 0.0, 0.95, 1.4), ICE),
            (G, disc(u, v, -0.2, 0.0, 1.3), WHITE)]


def quasar_rail(k, s, t):
    x, i, step = every(k, s, 30)
    e = np.abs(np.hypot(x / 3.8, t / 1.75) - 1) * 1.75 - 0.4
    ec = np.abs(np.hypot(x / 3.8, t / 1.75) - 1) * 1.75 - 0.78
    jets_c = seg(x, t, 0, -2.05, 0, 2.05, 0.62)
    jets = seg(x, t, 0, -1.95, 0, 1.95, 0.3)
    st = star(x, t, 0.0, 0.0, 0.78, 1.4)
    stc = star(x, t, 0.0, 0.0, 1.15, 1.4)
    return [(S, union(np.abs(t) - 1.9, ec, stc, jets_c), METAL),
            (H, e, VIOLET), (H, st, (0.6, 0.9, 1)), (H, jets, ICE),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 0, 0.66), disc(x, t, 0, 0, 0.5)), WHITE)]


MOTIFS = {
    # key: (orn, rail, metal, akcent, spots, degs, side_scale, orb_scale, chat_scale)
    "voltaic":  (voltaic_orn,  voltaic_rail,  METAL, CYAN,                  (0,),             (0, 180),                1.35, 0.95, 1.50),
    "pulsar":   (pulsar_orn,   pulsar_rail,   METAL, PINK,                  (-0.5, 0.5),      (0, 120, 240),           1.30, 1.00, 1.60),
    "spectra":  (spectra_orn,  spectra_rail,  METAL, PINK,                  (-0.5, 0.5),      (0, 90, 180, 270),       1.25, 0.95, 1.50),
    "iontrail": (iontrail_orn, iontrail_rail, METAL, TEAL,                  (0,),             (0, 180),                1.35, 0.90, 1.45),
    "blitzen":  (blitzen_orn,  blitzen_rail,  METAL, GOLD,                  (-0.55, 0, 0.55), (0, 60, 120, 180, 240, 300), 1.25, 0.85, 1.40),
    "lumen":    (lumen_orn,    lumen_rail,    METAL, LIME,                  (-0.5, 0.5),      (0, 90, 180, 270),       1.30, 0.95, 1.50),
    "chroma":   (chroma_orn,   chroma_rail,   METAL, PINK,                  (0,),             (0, 180),                1.35, 1.00, 1.55),
    "radiance": (radiance_orn, radiance_rail, METAL, GOLD,                  (-0.5, 0.5),      (0, 90, 180, 270),       1.30, 0.95, 1.50),
    "surge":    (surge_orn,    surge_rail,    METAL, BLUE,                  (0,),             (0, 180),                1.40, 1.00, 1.55),
    "quasar":   (quasar_orn,   quasar_rail,   METAL, ICE,                   (-0.5, 0.5),      (0, 180),                1.30, 0.95, 1.50),
}

# Nazwy, tryby swiatel i kolory do manifestu.
INFO = {
    "voltaic":  ("Neon: Błyskawica",   "strobe",  0, (0.25, 0.85, 1.00), (0.50, 0.55, 1.00), (0.30, 0.90, 1.00)),
    "pulsar":   ("Neon: Pulsar",       "pulse",   1, (1.00, 0.22, 0.78), (0.55, 0.25, 1.00), (1.00, 0.30, 0.82)),
    "spectra":  ("Neon: Pryzmat",      "run",     0, (0.88, 0.42, 1.00), (0.30, 0.88, 1.00), (1.00, 0.52, 0.88)),
    "iontrail": ("Neon: Smuga jonowa", "run",     1, (0.20, 1.00, 0.80), (0.15, 0.60, 1.00), (0.25, 0.95, 0.85)),
    "blitzen":  ("Neon: Iskry",        "flicker", 0, (1.00, 0.82, 0.25), (1.00, 0.45, 0.10), (1.00, 0.75, 0.30)),
    "lumen":    ("Neon: Sześciokąty",  "pulse",   0, (0.55, 1.00, 0.30), (0.20, 0.90, 0.55), (0.60, 1.00, 0.35)),
    "chroma":   ("Neon: Fale",         "glitch",  1, (0.72, 0.35, 1.00), (1.00, 0.30, 0.75), (0.80, 0.45, 1.00)),
    "radiance": ("Neon: Korona",       "spark",   0, (1.00, 0.78, 0.28), (1.00, 0.45, 0.10), (1.00, 0.72, 0.30)),
    "surge":    ("Neon: Wir",          "spark",   1, (0.25, 0.65, 1.00), (0.65, 0.30, 1.00), (0.35, 0.75, 1.00)),
    "quasar":   ("Neon: Kwazar",       "flicker", 1, (0.72, 0.90, 1.00), (0.65, 0.35, 1.00), (0.80, 0.85, 1.00)),
}


class Kit:
    """Laczy uklady: jednostka = ile jednostek plotna ma jedna jednostka ozdoby."""
    def __init__(self, solid, inside, core, halo, loop=0, noise=0):
        self.solid, self.inside, self.core, self.halo, self.loop, self.noise = solid, inside, core, halo, loop, noise

    def paint(self, l, parts, k, stay):
        for kind, d, color in parts:
            d = np.maximum(d * k, stay)
            if kind == S:
                self.solid(l, d, color)
            elif kind == K:
                l.add((0.012, 0.004, 0.01), self.inside(d))
            elif kind == G:
                l.add(color, self.inside(d) * 0.92)
            else:
                tube(l, self.inside, d, color, self.core, self.halo, 0.5)

    def glow(self, l, parts, k, stay):
        for kind, d, color in parts:
            d = np.maximum(d * k, stay)
            if kind == H:
                l.add(color, clip(1 - np.maximum(d, 0) / (self.halo * 2.2)) ** 2 * 0.42)
            elif kind == G:
                l.add(color, self.inside(d) * 0.45)
            elif kind == K:
                l.rgb *= 1 - self.inside(d)[..., None]
                l.a *= 1 - self.inside(d)


def outline(sets, stay):
    return union(*[np.maximum(d * k, stay) for parts, k in sets for kind, d, _ in parts if kind == S])


# ---------------------------------------------------------------------------
# Uklady
# ---------------------------------------------------------------------------
def bar(key):
    orn, rail, metal, col = MOTIFS[key][:4]
    X, Y, T = D.X, D.Y, D.T
    fold = np.minimum(X, 120 - X)
    kit = Kit(lambda l, d, c: D.solid(l, d, c, 0.3, 1.9, 0.5), D.inside, 0.45, 2.3, noise=D.noise(60, 4, 1301))
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.6)
    ring = np.maximum(D.box(-1.5, -1.5, 121.5, 13.5, 0.7), -base)
    line = np.abs(D.box(-0.1, -0.1, 120.1, 12.1, 0.7))
    t = np.where(Y < 6, -Y - 1.4, Y - 13.4)
    span = np.where((fold > 11) & (fold <= 60), -9, 9)
    side = [(kind, np.maximum(d, span), c) for kind, d, c in rail(kit, X - 60, t)]
    end = orn(fold, Y - 6)
    sets = [(side, 1), (end, 1)]
    stay = -base - 0.35

    def trim(l):
        kit.solid(l, ring, metal)
        tube(l, D.inside, np.maximum(line, stay), col, 0.3, 1.8, 0.55)
        for p, k in sets:
            kit.paint(l, p, k, stay)

    def glow(l):
        l.add(col, clip(1 - line / 2.8) ** 2 * 0.22 * (base > -0.4))
        for p, k in sets:
            kit.glow(l, p, k, stay)

    light = clip((0.46 + 0.44 * (1 - T)) * (0.86 + 0.14 * D.noise(26, 3, 1302)))
    D.make(key, union(ring, base, outline(sets, stay)), base, light, back=0.02, gloss=0.22, rim=0.14, trim=trim, glow=glow)


def side(key):
    orn, rail, metal, col, spots, _, size = MOTIFS[key][:7]
    c, wide = B.Canvas(256, 512, 128, 256, 2), 11
    q, a, L = c.arc(46, 14)
    end = np.maximum(np.maximum(-c.Y, c.Y - 256), np.abs(a) - L)
    inner = np.maximum(np.maximum(-q, q - wide), end)
    shape = np.maximum(np.maximum(-q - 2.7, q - wide - 2.7), end - 2.7)
    ring = np.maximum(shape, -inner)
    line = np.where(np.abs(a) < L + 1, np.abs(np.maximum(np.maximum(-q - 1, q - wide - 1), np.abs(a) - L - 0.6)), 99)
    kit = Kit(lambda l, d, col_: l.solid(d, col_, 0.3, 1.9, 1.1), B.inside, 0.85, 3.7, noise=c.noise(7, 60, 1303))
    k = 1.45
    away = np.minimum.reduce([np.abs(np.abs(a) - np.abs(y) * L) for y in spots])
    room = 15 * size / 1.3
    edge = [(kind, np.maximum(d, np.where((away > room) & (np.abs(a) < L - 3), -9, 9)), col_)
            for kind, d, col_ in rail(kit, a / k, (-q - 2.4) / k)]
    sets = [(edge, k)] + [(orn(q / size, (a - y * L) / size * (-1 if y > 0 else 1)), size) for y in spots]
    tips = [(S, hook(q, a * j - L, [(wide + 1, -2), (4, 3), (-8, 8)], 3.6, 0.3), metal) for j in (-1, 1)]
    sets.append((tips, 1))
    stay = -inner - 0.7

    def trim(l):
        l.solid(ring, metal, 0.3, 1.9, 1.1)
        tube(l, B.inside, np.maximum(line, stay), col, 0.55, 3.4, 0.55)
        for p, z in sets:
            kit.paint(l, p, z, stay)

    def glow(l):
        l.add(col, clip(1 - line / 5.5) ** 2 * 0.2)
        for p, z in sets:
            kit.glow(l, p, z, stay)

    B.make(c, "side" + key, union(shape, outline(sets, stay)), inner, q / wide,
           clip(B.ramp(q / wide) * (0.84 + 0.18 * c.noise(5, 14, 1304))), trim, None, 0.03, 0.26, glow=glow)


def orb(key):
    orn, rail, metal, col, _, spots, _, size = MOTIFS[key][:8]
    o = Orb()
    c, R = o.c, o.R
    loop = 2 * np.pi * 66
    k = 1.2
    kit = Kit(lambda l, d, col_: l.solid(d, col_, 0.3, 1.9, 1.0), B.inside, 0.78, 3.4, loop=loop / k, noise=c.noise(26, 26, 1305))
    ring = np.maximum(R - 68.6, 64 - R)
    line = np.abs(R - 66)
    away = np.minimum.reduce([np.abs((np.degrees(o.ang) + 90 - d + 180) % 360 - 180) for d in spots])
    room = 14 * (size + 0.1)
    edge = [(kind, np.maximum(d, np.where(away > room, -9, 9)), col_)
            for kind, d, col_ in rail(kit, (o.ang + np.pi) * 66 / k, (R - 68) / k)]
    sets = [(edge, k)]
    for d in spots:
        x, y = o.spin(d)
        sets.append((orn((y + 1) / size, (x - 64) / size), size))
    stay = 63.6 - R

    def trim(l):
        l.solid(ring, metal, 0.3, 1.9, 1.1)
        tube(l, B.inside, line, col, 0.55, 3.4, 0.55)
        for p, z in sets:
            kit.paint(l, p, z, stay)

    def glow(l):
        l.add(col, clip(1 - line / 5.5) ** 2 * 0.2)
        for p, z in sets:
            kit.glow(l, p, z, stay)

    B.shell(c, "orb" + key, union(R - 68.6, outline(sets, stay)),
            clip(o.ball * (0.82 + 0.22 * c.noise(6, 6, 1306))), trim, None, glow=glow)


def chat(key):
    orn, rail, metal, col = MOTIFS[key][:4]
    size = MOTIFS[key][8]
    c, U, V = W.c, W.U, W.V
    frame = W.band(W.rect(-4, 1.5), 7)
    line = np.abs(W.rect(-0.6, 1))
    kit = Kit(lambda l, d, col_: l.solid(d, col_, 0.3, 1.9, 1.2), B.inside, 0.95, 4.0, noise=c.noise(40, 40, 1307))
    k = 1.7
    far, near = np.maximum(U, V), np.minimum(U, V)
    room = np.where((far > 9.5 * size) & (far < 68), -9, 9)
    parts = [(kind, np.maximum(d, room), col_) for kind, d, col_ in rail(kit, (far - 68) / k, (-near - 3.4) / k)]
    corner = orn((U + V) / SQ2 / size,
                 np.where((W.X < 104) == (W.Y < 104), 1, -1) * (U - V) / SQ2 / size)
    sets = [(parts, k), (corner, size)]
    stay = -W.rect(9)

    def trim(l):
        l.solid(frame, metal, 0.3, 1.9, 1.3)
        tube(l, B.inside, np.maximum(line, stay), col, 0.75, 3.8, 0.55)
        for p, z in sets:
            kit.paint(l, p, z, stay)

    def glow(l):
        l.add(col, clip(1 - line / 6.5) ** 2 * 0.22)
        for p, z in sets:
            kit.glow(l, p, z, stay)

    W.make(key, W.rect(1), trim, glow, body=union(W.rect(-4, 1.5), outline(sets, stay)))


def draw(job):
    OUT.mkdir(parents=True, exist_ok=True)
    D.OUT = OUT
    B.OUT = OUT
    job[0](job[1])


def build(keys=None):
    keys = list(keys or MOTIFS)
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(f, k) for k in keys for f in (bar, side, orb, chat)]
    with ProcessPoolExecutor(min(6, len(jobs))) as pool:
        list(pool.map(draw, jobs))


# ---------------------------------------------------------------------------
# Manifest
# ---------------------------------------------------------------------------
def files_for(key):
    names = [f"{key}_{s}" for s in ("f", "b", "o", "s", "r", "g")]
    names += [f"side{key}_{s}" for s in ("f", "b", "o", "s", "r", "g")]
    names += [f"orb{key}_{s}" for s in ("f", "b", "o", "s", "r", "g")]
    names += [f"chat_{key}_{s}" for s in ("b", "r", "g")]
    return names


def manifest():
    from PIL import Image
    lines = ["# BystanderView - pakiet neonowych motywow (10 x bar/side/orb/chat)", ""]
    for key in MOTIFS:
        name, glow, lit, accent, color2, chat_accent = INFO[key]
        lines.append(f"[{key}]")
        lines.append(f"nazwa = {name}")
        lines.append(f"glow = {glow}")
        lines.append(f"lit = {lit}")
        lines.append("akcent = %.3f %.3f %.3f" % accent)
        lines.append("color2 = %.3f %.3f %.3f" % color2)
        lines.append("akcent_czatu = %.3f %.3f %.3f" % chat_accent)
        lines.append("pliki:")
        for n in files_for(key):
            p = OUT / (n + ".tga")
            im = Image.open(p)
            lines.append(f"  {n}.tga {im.size[0]}x{im.size[1]} {p.stat().st_size} B")
        lines.append("")
    (HERE / "neonpack.txt").write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    keys = sys.argv[1:] or list(MOTIFS)
    build(keys)
    manifest()
    print("gotowe:", len(list(OUT.glob("*.tga"))), "plikow w", OUT)
