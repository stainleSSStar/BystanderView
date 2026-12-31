"""Rysuje 20 dodatkowych stylow BystanderView: 10 neonowych i 10 cyberowych (paski HUD i nameplate).

    pip install pillow numpy
    python tools/build_pack20.py [klucz ...]

Korzysta z pomocnikow tools/build_neonpack.py (te same warstwy i ksztalty co poprzednie motywy).
"""
from concurrent.futures import ProcessPoolExecutor
import sys
from pathlib import Path

import numpy as np

TOOLS = Path(__file__).resolve().parent
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import build_neonpack as N
from build_neonpack import (ringd, ellip, star, hexsd, hexring, seg, disc, gem, leaf, box, union,
                            every, METAL, CYAN, ICE, PINK, VIOLET, LIME, AMBER, GOLD, BLUE, TEAL, WHITE)

OUT = TOOLS.parent / "BystanderView" / "media"
N.D.OUT = OUT
N.B.OUT = OUT
N.OUT = OUT

S, H, G = N.S, N.H, N.G
SKY = (0.35, 0.7, 1.0)
MINT = (0.25, 1.0, 0.66)
MAGENTA = (1.0, 0.15, 0.62)
SILVER = (0.8, 0.88, 1.0)
YELLOW = (1.0, 0.9, 0.25)
LASER = (1.0, 0.1, 0.16)
ORANGE = (1.0, 0.52, 0.12)
REDLAN = (1.0, 0.22, 0.2)
MAGLIME = (0.78, 1.0, 0.3)


# ---------------------------------------------------------------------------
# 10 neonowych
# ---------------------------------------------------------------------------
def arc_orn(u, v):
    body = disc(u, v, 0, 0, 9.2)
    cas = union(ringd(u, v, 0, 0, 5.6, 0.75), ringd(u, v, 0, 0, 3.0, 0.62))
    arc = np.maximum(ringd(u, v, 0, 0, 7.8, 0.3), u - 1.2)
    return [(S, union(body, cas), METAL), (H, ringd(u, v, 0, 0, 5.6, 0.3), CYAN),
            (H, ringd(u, v, 0, 0, 3.0, 0.28), ICE), (H, arc, CYAN), (G, disc(u, v, 0, 0, 1.1), WHITE)]


def arc_rail(k, s, t):
    x, i, st = every(k, s, 24)
    y = 1.2 * np.sin(x * 0.34)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - y) - 0.68), METAL), (H, np.abs(t - y) - 0.4, CYAN),
            (G, np.where(i % 2 == 0, disc(x, t - y, 0, 0, 0.5), 99), ICE)]


def dots_orn(u, v):
    body = disc(u, v, 0, 0, 9.0)
    pts = [(0, 0), (3.6, 0), (-3.6, 0), (1.8, 3.1), (-1.8, 3.1), (1.8, -3.1), (-1.8, -3.1)]
    dots = union(*[disc(u, v, a, b, 1.0) for a, b in pts])
    cas = union(*[disc(u, v, a, b, 1.35) for a, b in pts])
    return [(S, union(body, cas), METAL), (H, dots, PINK),
            (G, union(*[disc(u, v, a, b, 0.45) for a, b in pts]), WHITE)]


def dots_rail(k, s, t):
    x, i, st = every(k, s, 16)
    d = disc(x, t, 0, 0, 0.85)
    return [(S, union(np.abs(t) - 1.9, disc(x, t, 0, 0, 1.18)), METAL),
            (H, np.where(i % 2 == 0, d, 99), PINK), (H, np.where(i % 2 == 1, d, 99), VIOLET),
            (G, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.38), 99), ICE)]


def chev_orn(u, v):
    body = box(u, v, -2.2, -5.2, 2.0, 5.2, 1.1)
    a, b = seg(u, v, 2.4, 0, -2.0, 4.4, 0.42), seg(u, v, 2.4, 0, -2.0, -4.4, 0.42)
    a2, b2 = seg(u, v, -0.8, 0, -4.4, 3.2, 0.34), seg(u, v, -0.8, 0, -4.4, -3.2, 0.34)
    cas = union(seg(u, v, 2.8, 0, -2.0, 4.9, 0.68), seg(u, v, 2.8, 0, -2.0, -4.9, 0.68))
    return [(S, union(body, cas), METAL), (H, union(a, b), GOLD), (H, union(a2, b2), AMBER)]


def chev_rail(k, s, t):
    x, i, st = every(k, s, 17)
    p = i % 2 == 0
    a, b = seg(x, t, 3.0, 0, -1.2, 2.2, 0.4), seg(x, t, 3.0, 0, -1.2, -2.2, 0.4)
    ca, cb = seg(x, t, 3.4, 0, -1.2, 2.7, 0.66), seg(x, t, 3.4, 0, -1.2, -2.7, 0.66)
    return [(S, union(np.abs(t) - 1.9, np.where(p, union(ca, cb), 99)), METAL),
            (H, np.where(p, union(a, b), 99), GOLD),
            (G, np.where(p & (i % 4 == 0), disc(x, t, 3.1, 0, 0.5), 99), ICE)]


def nova_orn(u, v):
    body = disc(u, v, 0, 0, 9.0)
    return [(S, union(body, star(u, v, 0, 0, 5.9, 1.55)), METAL), (H, star(u, v, 0, 0, 5.2, 1.55), VIOLET),
            (H, ringd(u, v, 0, 0, 8.1, 0.28), MAGENTA), (G, star(u, v, 0, 0, 2.4, 1.55), WHITE)]


def nova_rail(k, s, t):
    x, i, st = every(k, s, 24)
    r = 1.1 + 0.5 * (i % 3) / 2
    d = star(x, t, 0, 0, r, 1.5)
    return [(S, union(np.abs(t) - 1.9, star(x, t, 0, 0, r + 0.36, 1.5)), METAL),
            (H, np.where(i % 2 == 0, d, 99), VIOLET), (H, np.where(i % 2 == 1, d, 99), MAGENTA),
            (G, np.where(i % 3 == 0, disc(x, t, 0, 0, 0.42), 99), ICE)]


def orbit_orn(u, v):
    body = disc(u, v, 0, 0, 9.0)
    cas = union(body, ellip(u, v, 0, 0, 8.0, 3.6, 0.6, 0.5))
    return [(S, cas, METAL), (H, ellip(u, v, 0, 0, 7.4, 3.0, 0.32, 0.5), CYAN),
            (H, ellip(u, v, 0, 0, 7.4, 3.0, 0.32, -0.5), VIOLET), (G, disc(u, v, 0, 0, 1.2), WHITE)]


def orbit_rail(k, s, t):
    x, i, st = every(k, s, 26)
    return [(S, union(np.abs(t) - 1.9, ellip(x, t, 0, 0, 4.2, 1.85, 0.5, 0.0)), METAL),
            (H, np.where(i % 2 == 0, ellip(x, t, 0, 0, 4.2, 1.45, 0.34, 0.0), 99), CYAN),
            (H, np.where(i % 2 == 1, ellip(x, t, 0, 0, 3.2, 1.1, 0.3, 0.0), 99), VIOLET),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 0, 0.42), 99), ICE)]


def tri_orn(u, v):
    t = union(seg(u, v, 2.4, 0, -2.8, 4.6, 0.42), seg(u, v, 2.4, 0, -2.8, -4.6, 0.42),
              seg(u, v, -2.8, 4.6, -2.8, -4.6, 0.42))
    cas = union(seg(u, v, 3.0, 0, -2.8, 5.1, 0.68), seg(u, v, 3.0, 0, -2.8, -5.1, 0.68),
                seg(u, v, -2.8, 5.1, -2.8, -5.1, 0.68))
    inner = union(seg(u, v, 0.6, 0, -1.6, 2.4, 0.28), seg(u, v, 0.6, 0, -1.6, -2.4, 0.28),
                  seg(u, v, -1.6, 2.4, -1.6, -2.4, 0.28))
    return [(S, union(gem(u, v, 0, 0, 4.4, 5.4), cas), METAL), (H, t, MINT), (H, inner, TEAL)]


def tri_rail(k, s, t):
    x, i, st = every(k, s, 20)
    tr = union(seg(x, t, 2.0, 0, -1.6, 2.8, 0.32), seg(x, t, 2.0, 0, -1.6, -2.8, 0.32),
               seg(x, t, -1.6, 2.8, -1.6, -2.8, 0.32))
    cas = union(seg(x, t, 2.4, 0, -1.6, 3.2, 0.55), seg(x, t, 2.4, 0, -1.6, -3.2, 0.55))
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), METAL),
            (H, np.where(i % 2 == 0, tr, 99), MINT), (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.55), 99), TEAL)]


def ribbon_orn(u, v):
    body = gem(u, v, 0, 0, 4.0, 5.4)
    return [(S, union(body, leaf(u, v, 1.4, 0.4, -9.2, 0.85, 1.3)), METAL),
            (H, leaf(u, v, 1.4, 0.4, -8.6, 0.8, 1.0), PINK),
            (H, leaf(u, v, 1.2, -0.8, -7.4, -0.6, 0.6), VIOLET), (G, disc(u, v, 1.2, 0.2, 0.9), ICE)]


def ribbon_rail(k, s, t):
    x, i, st = every(k, s, 28)
    y = 1.25 * np.sin(x * 0.36)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - y) - 0.72), METAL), (H, np.abs(t - y) - 0.42, CYAN),
            (H, np.abs(t - y * 0.55) - 0.24, VIOLET),
            (G, np.where(i % 3 == 0, disc(x, t - y, 0, 0, 0.5), 99), ICE)]


def crystal_orn(u, v):
    s1, s2 = seg(u, v, 2.5, 1.8, -2.4, 4.2, 0.34), seg(u, v, 2.2, -2.2, -2.6, -4.0, 0.32)
    return [(S, union(gem(u, v, 0, 0, 4.1, 6.4), gem(u, v, 0, 0, 3.6, 5.8)), METAL),
            (H, gem(u, v, 0, 0, 2.6, 4.4), LIME), (H, union(s1, s2), TEAL), (G, gem(u, v, 0, 0, 1.1, 3.0), WHITE)]


def crystal_rail(k, s, t):
    x, i, st = every(k, s, 19)
    d = union(seg(x, t, 0, 1.6, 1.5, 0, 0.3), seg(x, t, 1.5, 0, 0, -1.6, 0.3),
              seg(x, t, 0, -1.6, -1.5, 0, 0.3), seg(x, t, -1.5, 0, 0, 1.6, 0.3))
    cas = union(seg(x, t, 0, 2.0, 1.9, 0, 0.5), seg(x, t, 1.9, 0, 0, -2.0, 0.5),
                seg(x, t, 0, -2.0, -1.9, 0, 0.5), seg(x, t, -1.9, 0, 0, 2.0, 0.5))
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), METAL),
            (H, np.where(i % 2 == 0, d, 99), LIME), (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.6), 99), TEAL),
            (G, np.where(i % 3 == 0, disc(x, t, 1.4, 0, 0.35), 99), ICE)]


def tower_orn(u, v):
    cas = union(box(u, v, -5.2, -3.4, 1.8, 3.4, 0.8), box(u, v, -2.4, -5.6, 3.0, 5.6, 0.8))
    slots = union(box(u, v, -0.4, -1.0, 0.6, 1.0, 0.3), box(u, v, -3.6, -1.2, -2.6, 1.2, 0.3))
    return [(S, cas, METAL), (H, slots, AMBER), (G, disc(u, v, 1.6, 0, 0.7), GOLD)]


def tower_rail(k, s, t):
    x, i, st = every(k, s, 15)
    h = 1.1 + 0.5 * (i % 3) / 2
    d = np.maximum(np.abs(x) - 0.5, np.abs(t) - h)
    c = np.maximum(np.abs(x) - 0.78, np.abs(t) - h - 0.22)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 4 != 3, c, 99)), METAL),
            (H, np.where(i % 4 != 3, d, 99), AMBER), (G, np.where(i % 4 == 1, disc(x, t, 0, -h + 0.25, 0.3), 99), GOLD)]


def comet_orn(u, v):
    return [(S, disc(u, v, 0, 0, 8.6), METAL), (H, leaf(u, v, 1.4, 0, -10.5, 0.5, 1.5), SILVER),
            (H, leaf(u, v, 1.0, 2.2, -8.0, 1.2, 0.8), ICE), (H, leaf(u, v, 1.0, -2.2, -8.0, -1.2, 0.8), SKY),
            (G, disc(u, v, 1.2, 0, 2.4), WHITE)]


def comet_rail(k, s, t):
    x, i, st = every(k, s, 24)
    ln = 10.0 + 4.0 * (i % 2)
    y = 0.3 * np.sin(i)
    tail = leaf(x, t, -ln / 2, y, ln, 0.4, 0.55)
    cas = leaf(x, t, -ln / 2 - 0.5, y, ln + 1.0, 0.4, 0.85)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), METAL),
            (H, np.where(i % 2 == 0, tail, 99), SILVER),
            (G, np.where(i % 2 == 0, disc(x, t, ln / 2, y, 0.62), 99), WHITE)]


# ---------------------------------------------------------------------------
# 10 cyberowych
# ---------------------------------------------------------------------------
def code_orn(u, v):
    body = box(u, v, -4.6, -5.2, 2.2, 5.2, 0.9)
    blocks = [box(u, v, a, b, c, d, 0.25) for a, b, c, d in (
        (-3.6, -4.0, -1.6, -2.4), (0.0, -4.0, 1.4, -2.4), (-3.6, -1.2, -2.2, 0.8),
        (0.0, -1.2, 1.4, 0.8), (-3.6, 2.0, -1.0, 4.0), (0.0, 2.0, 1.4, 4.0))]
    return [(S, body, METAL), (H, union(*blocks), LIME), (H, box(u, v, -4.4, -5.4, 2.6, 5.4, 0.3), TEAL)]


def code_rail(k, s, t):
    x, i, st = every(k, s, 14)
    b = np.maximum(np.abs(x) - 2.0, np.abs(t) - 0.8)
    cas = np.maximum(np.abs(x) - 2.3, np.abs(t) - 1.05)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 3 != 1, cas, 99)), METAL),
            (H, np.where(i % 3 != 1, b, 99), LIME),
            (G, np.where(i % 3 == 0, np.maximum(np.abs(x) - 0.5, np.abs(t) - 0.4), 99), WHITE)]


def grid_orn(u, v):
    body = box(u, v, -4.8, -5.0, 2.2, 5.0, 0.8)
    vl = union(*[np.abs(u - a) - 0.28 for a in (-3.0, -0.4, 2.2)])
    hl = union(*[np.abs(v - b) - 0.28 for b in (-3.2, 0.0, 3.2)])
    grid = union(np.maximum(vl, 5.0 - np.abs(v) * 0 - 0 * v - 0), np.maximum(hl, 4.0 - np.abs(u)))
    return [(S, body, METAL), (H, union(np.maximum(vl, -5.0), np.maximum(hl, -4.0)), SKY), (G, disc(u, v, -0.4, 0, 0.75), WHITE)]


def grid_rail(k, s, t):
    x, i, st = every(k, s, 12)
    tick = np.maximum(np.abs(x) - 0.26, np.abs(t) - 1.55)
    bar = np.maximum(np.abs(t) - 0.45, np.abs((s + 600) % 12 - 6) - 1.0)
    return [(S, np.abs(t) - 1.9, METAL), (H, np.where(i % 2 == 0, tick, 99), SKY), (H, bar, VIOLET)]


def trace_orn(u, v):
    body = box(u, v, -4.8, -5.0, 2.2, 5.0, 0.8)
    tr = union(seg(u, v, -4.2, -3.2, -1.6, -3.2, 0.3), seg(u, v, -1.6, -3.2, -1.6, 0.8, 0.3),
               seg(u, v, -1.6, 0.8, 1.4, 0.8, 0.3), seg(u, v, 1.4, 0.8, 1.4, 4.0, 0.3),
               seg(u, v, -4.2, 2.6, -3.0, 2.6, 0.3), seg(u, v, -3.0, 2.6, -3.0, -0.8, 0.3),
               seg(u, v, -3.0, -0.8, 0.2, -0.8, 0.3), seg(u, v, 0.2, -0.8, 0.2, -4.0, 0.3))
    pads = union(disc(u, v, -4.2, -3.2, 0.75), disc(u, v, 1.4, 4.0, 0.75),
                 disc(u, v, -4.2, 2.6, 0.65), disc(u, v, 0.2, -4.0, 0.65))
    return [(S, body, METAL), (H, tr, TEAL), (G, pads, WHITE)]


def trace_rail(k, s, t):
    x, i, st = every(k, s, 24)
    y = 1.2 * np.sign(np.sin(x * 0.28))
    tr = np.abs(t - y) - 0.34
    cas = np.abs(t - y) - 0.62
    return [(S, union(np.abs(t) - 1.9, cas), METAL), (H, tr, TEAL),
            (G, np.where(i % 2 == 0, disc(x, t - y, 0, 0, 0.4), 99), WHITE)]


def chip_orn(u, v):
    px = (-2.2, -0.7, 0.8, 2.3)
    pins = union(*[np.maximum(np.abs(u - a) - 0.26, np.abs(v) - 4.7) for a in px],
                 *[np.maximum(np.abs(v - a) - 0.26, np.abs(u) - 4.7) for a in px])
    pins = np.where((np.abs(u) > 3.2) | (np.abs(v) > 3.2), pins, 99)
    return [(S, union(box(u, v, -3.4, -3.4, 3.4, 3.4, 0.5), pins), METAL),
            (H, pins, SKY), (H, box(u, v, -2.0, -2.0, 2.0, 2.0, 0.4), TEAL), (G, box(u, v, -1.0, -1.0, 1.0, 1.0, 0.3), WHITE)]


def chip_rail(k, s, t):
    x, i, st = every(k, s, 18)
    line = np.maximum(np.abs(x) - 0.3, np.abs(t) - 1.55)
    return [(S, union(np.abs(t) - 1.9, line - 0.25), METAL),
            (H, np.where(i % 2 == 0, line, 99), SKY), (G, np.where(i % 4 == 1, disc(x, t, 0, 0, 0.5), 99), ICE)]


def laser_orn(u, v):
    body = disc(u, v, 0, 0, 9.0)
    ring, inner = ringd(u, v, 0, 0, 6.2, 0.42), ringd(u, v, 0, 0, 3.0, 0.34)
    cross = union(np.maximum(np.abs(u) - 0.3, np.abs(v) - 4.6), np.maximum(np.abs(v) - 0.3, np.abs(u) - 4.6))
    return [(S, union(body, ring + 0.4, inner + 0.35), METAL), (H, ring, LASER), (H, inner, ORANGE), (H, cross, WHITE)]


def laser_rail(k, s, t):
    x, i, st = every(k, s, 26)
    ln = np.maximum(np.abs(t) - 0.3, np.abs(x) - 7.0)
    tick = np.maximum(np.abs(x) - 0.3, np.abs(t) - 1.7)
    return [(S, np.abs(t) - 1.9, METAL), (H, np.where(i % 2 == 0, ln, 99), LASER), (H, np.where(i % 2 == 1, tick, 99), ORANGE)]


def hex_orn(u, v):
    body = hexsd(u, v, 0, 0, 7.0)
    return [(S, union(body, hexring(u, v, 0, 0, 5.4, 0.5)), METAL), (H, hexring(u, v, 0, 0, 5.4, 0.26), MINT),
            (H, hexring(u, v, 0, 0, 2.8, 0.26), TEAL), (G, hexsd(u, v, 0, 0, 1.2), WHITE)]


def hex_rail(k, s, t):
    x, i, st = every(k, s, 22)
    h = hexring(x, t, 0, 0, 3.0, 0.3)
    cas = hexring(x, t, 0, 0, 3.4, 0.55)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), METAL),
            (H, np.where(i % 2 == 0, h, 99), MINT), (G, np.where((i % 4 == 0), hexsd(x, t, 0, 0, 1.0), 99), ICE)]


def arrow_orn(u, v):
    body = box(u, v, -4.4, -4.2, 2.4, 4.2, 0.8)
    head = union(seg(u, v, 3.6, 0, 0.0, 4.2, 0.42), seg(u, v, 3.6, 0, 0.0, -4.2, 0.42))
    cas = union(seg(u, v, 3.8, 0, 0.0, 4.8, 0.68), seg(u, v, 3.8, 0, 0.0, -4.8, 0.68))
    return [(S, union(body, cas), METAL), (H, union(head, seg(u, v, 2.0, 0, -4.0, 0, 0.42)), YELLOW),
            (G, disc(u, v, 3.2, 0, 0.8), WHITE)]


def arrow_rail(k, s, t):
    x, i, st = every(k, s, 22)
    p = i % 2 == 0
    a = union(seg(x, t, 3.4, 0, 0.0, 2.6, 0.34), seg(x, t, 3.4, 0, 0.0, -2.6, 0.34), seg(x, t, 1.4, 0, -3.4, 0, 0.34))
    cas = union(seg(x, t, 3.8, 0, 0.0, 3.1, 0.56), seg(x, t, 3.8, 0, 0.0, -3.1, 0.56))
    return [(S, union(np.abs(t) - 1.9, np.where(p, cas, 99)), METAL), (H, np.where(p, a, 99), YELLOW),
            (G, np.where(p, disc(x, t, 3.0, 0, 0.45), 99), ICE)]


def cross_orn(u, v):
    body = disc(u, v, 0, 0, 9.0)
    plus = union(box(u, v, -1.0, -5.3, 1.0, 5.3, 0.4), box(u, v, -5.3, -1.0, 5.3, 1.0, 0.4))
    cplus = union(box(u, v, -1.4, -5.8, 1.4, 5.8, 0.4), box(u, v, -5.8, -1.4, 5.8, 1.4, 0.4))
    return [(S, union(body, cplus), METAL), (H, plus, REDLAN), (G, disc(u, v, 0, 0, 1.1), WHITE)]


def cross_rail(k, s, t):
    x, i, st = every(k, s, 20)
    p = i % 2 == 0
    plus = union(box(x, t, -0.42, -1.5, 0.42, 1.5, 0.2), box(x, t, -1.5, -0.42, 1.5, 0.42, 0.2))
    cas = union(box(x, t, -0.7, -1.8, 0.7, 1.8, 0.2), box(x, t, -1.8, -0.7, 1.8, 0.7, 0.2))
    return [(S, union(np.abs(t) - 1.9, np.where(p, cas, 99)), METAL), (H, np.where(p, plus, 99), REDLAN),
            (G, np.where(p, disc(x, t, 0, 0, 0.36), 99), WHITE)]


def data_orn(u, v):
    body = box(u, v, -4.8, -5.2, 2.2, 5.2, 0.8)
    bars = [box(u, v, a, t0, a + w, 4.4, 0.2) for a, w, t0 in ((-4.1, 0.8, -4.4), (-2.8, 1.3, -3.6), (-1.0, 0.7, -4.4), (0.3, 1.5, -3.6))]
    return [(S, body, METAL), (H, union(*bars), VIOLET), (H, box(u, v, -4.5, 4.0, 1.9, 4.5, 0.2), CYAN),
            (G, box(u, v, -4.4, -4.8, -2.6, -4.0, 0.2), WHITE)]


def data_rail(k, s, t):
    x, i, st = every(k, s, 13)
    h = 0.7 + 0.65 * ((i * 3) % 4) / 3
    b = np.maximum(np.abs(x) - 1.3, np.abs(t) - h)
    cas = np.maximum(np.abs(x) - 1.55, np.abs(t) - h - 0.2)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 4 != 2, cas, 99)), METAL),
            (H, np.where(i % 4 != 2, b, 99), VIOLET),
            (H, np.where(i % 4 == 1, np.maximum(np.abs(x) - 1.2, np.abs(t) - 0.35), 99), CYAN)]


def pulse_orn(u, v):
    body = box(u, v, -4.8, -4.8, 2.4, 4.8, 0.8)
    w = union(seg(u, v, -4.0, 0, -2.0, 0, 0.34), seg(u, v, -2.0, 0, -1.0, 3.6, 0.36),
              seg(u, v, -1.0, 3.6, 0.0, -3.8, 0.36), seg(u, v, 0.0, -3.8, 1.0, 0.8, 0.34),
              seg(u, v, 1.0, 0.8, 2.4, 0, 0.34))
    return [(S, body, METAL), (H, w, MAGLIME), (G, disc(u, v, -1.0, 3.6, 0.65), WHITE)]


def pulse_rail(k, s, t):
    x, i, st = every(k, s, 30)
    y = 1.3 * np.sin(x * 0.42)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - y) - 0.64), METAL), (H, np.abs(t - y) - 0.36, MAGLIME),
            (G, np.where(i % 2 == 0, disc(x, t - y, 0, 0, 0.42), 99), WHITE)]


MOTIFS = {
    "neonarc": (arc_orn, arc_rail, CYAN),
    "neondots": (dots_orn, dots_rail, PINK),
    "neonchev": (chev_orn, chev_rail, GOLD),
    "neonnova": (nova_orn, nova_rail, VIOLET),
    "neonorbit": (orbit_orn, orbit_rail, SKY),
    "neontri": (tri_orn, tri_rail, MINT),
    "neonribbon": (ribbon_orn, ribbon_rail, CYAN),
    "neoncrystal": (crystal_orn, crystal_rail, LIME),
    "neontower": (tower_orn, tower_rail, AMBER),
    "neoncomet": (comet_orn, comet_rail, ICE),
    "cybercode": (code_orn, code_rail, LIME),
    "cybergrid": (grid_orn, grid_rail, SKY),
    "cybertrace": (trace_orn, trace_rail, TEAL),
    "cyberchip": (chip_orn, chip_rail, SKY),
    "cyberlaser": (laser_orn, laser_rail, LASER),
    "cyberhex": (hex_orn, hex_rail, MINT),
    "cyberarrow": (arrow_orn, arrow_rail, YELLOW),
    "cybercross": (cross_orn, cross_rail, REDLAN),
    "cyberdata": (data_orn, data_rail, VIOLET),
    "cyberpulse": (pulse_orn, pulse_rail, MAGLIME),
}
for key, (orn, rail, col) in MOTIFS.items():
    N.MOTIFS[key] = (orn, rail, METAL, col, (0,), (0, 180), 1.3, 1.0, 1.5)


def draw(key):
    N.D.OUT = OUT
    N.bar(key)


def main():
    keys = sys.argv[1:] or list(MOTIFS)
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(min(6, len(keys))) as pool:
        list(pool.map(draw, keys))
    print("gotowe:", len(keys), "stylow")


if __name__ == "__main__":
    main()
