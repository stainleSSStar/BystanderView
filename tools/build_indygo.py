"""Rysuje 20 oryginalnych stylow indygo dla BystanderView: paski HUD/nameplate i ramki czatu/lootu.

    pip install pillow numpy
    python tools/build_indygo.py [klucz ...]

Kazdy motyw ma wlasny rysunek (ksiezyc, sen, lilia, gwiazda, kropla, wir, pawie oko, dzwonek,
pajeczyna, zaslona, wachlarz, plyw, platki, runa, lustro, maska, pioro, spirala, glif, mgla)
i wlasna palete indygo. Ksztalty budowane sa od zera z tych samych pomocnikow co reszta tekstur.
"""
from concurrent.futures import ProcessPoolExecutor
import math
import sys
from pathlib import Path

import numpy as np

TOOLS = Path(__file__).resolve().parent
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import build_neonpack as N
from build_neonpack import ringd, ellip, seg, disc, gem, leaf, box, union, every

OUT = TOOLS.parent / "BystanderView" / "media"
S, H, G = N.S, N.H, N.G
TAU = 2 * math.pi


class Col:
    def __init__(self, accent, second, bright, metal):
        self.accent, self.second, self.bright, self.metal = accent, second, bright, metal


def rot(u, v, a):
    c, s = math.cos(a), math.sin(a)
    return u * c + v * s, -u * s + v * c


def rays(u, v, cx, cy, R, n=5, ang=0.0, width=0.16):
    parts = []
    for i in range(n):
        a = ang + i * TAU / n
        uu, vv = rot(u - cx, v - cy, a)
        parts.append(leaf(uu, vv, 0, 0, 0, -R, R * width))
    return union(*parts)


# ---------------------------------------------------------------------------
# 20 oryginalnych motywow indygo
# ---------------------------------------------------------------------------
def moon_orn(u, v, C):
    cas = np.maximum(disc(u, v, 0, 0, 8.0), -disc(u, v, 2.9, 1.3, 6.7))
    cres = np.maximum(disc(u, v, 0, 0, 7.2), -disc(u, v, 2.5, 1.2, 6.3))
    stars = union(disc(u, v, 3.1, -3.0, 0.7), disc(u, v, 4.4, 1.4, 0.55), disc(u, v, 0.8, 4.3, 0.5))
    return [(S, cas, C.metal), (H, cres, C.accent), (G, stars, C.bright)]


def moon_rail(k, s, t, C):
    x, i, st = every(k, s, 22)
    cr = np.maximum(disc(x, t, 2.4, 0, 2.8), -disc(x, t, 3.8, 0.6, 2.4))
    cas = np.maximum(disc(x, t, 2.4, 0, 3.2), -disc(x, t, 3.9, 0.7, 2.7))
    dot = np.where(i % 2 == 0, disc(x, t, -2.8, 0, 0.55), 99)
    return [(S, union(np.abs(t) - 1.9, cas), C.metal), (H, cr, C.accent), (H, dot, C.second),
            (G, np.where(i % 3 == 0, disc(x, t, -3.6, 0.8, 0.32), 99), C.bright)]


def dream_orn(u, v, C):
    r = np.hypot(u + 1.2, v)
    th = np.arctan2(v, u + 1.2)
    sp = np.abs(((r - 1.15 * th) % 2.9) - 1.45) - 0.42
    cas = sp - 0.32
    core = disc(u, v, 0, 0, 1.15)
    return [(S, union(disc(u, v, 0, 0, 9.0), cas), C.metal), (H, sp, C.accent),
            (H, ringd(u, v, 0, 0, 7.9, 0.24), C.second), (G, core, C.bright)]


def dream_rail(k, s, t, C):
    x, i, st = every(k, s, 26)
    a = 1.25 * np.sin(x * 0.36)
    b = 1.25 * np.sin(x * 0.36 + 2.1)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - a) - 0.62, np.abs(t - b) - 0.62), C.metal),
            (H, np.abs(t - a) - 0.34, C.accent), (H, np.abs(t - b) - 0.3, C.second),
            (G, np.where(i % 3 == 0, disc(x, t - a, 0, 0, 0.45), 99), C.bright)]


def lily_orn(u, v, C):
    petals, cas_p = [], []
    for a in (-1.05, -0.53, 0, 0.53, 1.05):
        uu, vv = rot(u, v, a)
        petals.append(leaf(uu, vv, 0, -1.6, 0, -6.8, 1.75))
        cas_p.append(leaf(uu, vv, 0, -1.6, 0, -7.4, 2.05))
    return [(S, union(disc(u, v, 0, 0, 7.8), union(*cas_p)), C.metal), (H, union(*petals), C.accent),
            (G, disc(u, v, 0, 0, 1.55), C.bright), (H, ringd(u, v, 0, 0, 2.8, 0.28), C.second)]


def lily_rail(k, s, t, C):
    x, i, st = every(k, s, 24)
    p = leaf(x, t, 0, 0, 0, -2.3, 0.95)
    cas = leaf(x, t, 0, 0, 0, -2.7, 1.2)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, p, 99), C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 2.4, 0.4), 99), C.bright),
            (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.55), 99), C.second)]


def star_orn(u, v, C):
    st = rays(u, v, 0, 0, 7.2, 5, 0.3, 0.15)
    cas = rays(u, v, 0, 0, 7.8, 5, 0.3, 0.19)
    inner = rays(u, v, 0, 0, 3.6, 5, 0.3, 0.18)
    return [(S, union(disc(u, v, 0, 0, 8.8), cas), C.metal), (H, st, C.accent),
            (H, inner, C.second), (G, disc(u, v, 0, 0, 1.35), C.bright)]


def star_rail(k, s, t, C):
    x, i, st = every(k, s, 21)
    sp = rays(x, t, 0, 0, 2.2, 4, 0.3, 0.18)
    cas = rays(x, t, 0, 0, 2.55, 4, 0.3, 0.22)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, sp, 99), C.accent),
            (G, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.55), 99), C.bright),
            (H, np.where(i % 2 == 1, rays(x, t, 0, 0, 1.5, 4, 0.2, 0.2), 99), C.second)]


def drop_orn(u, v, C):
    body = union(disc(u, v, 0, 2.4, 3.7), leaf(u, v, 0, 2.2, 0, -9.8, 3.6))
    cas = union(disc(u, v, 0, 2.4, 4.3), leaf(u, v, 0, 2.2, 0, -10.6, 4.05))
    hi = leaf(u - 1.0, v + 0.4, 0, 0, 0, -2.8, 0.75)
    return [(S, union(disc(u, v, 0, 0, 8.8), cas), C.metal), (H, body, C.accent),
            (H, ringd(u, v, 0, 2.6, 1.6, 0.3), C.second), (G, hi, C.bright)]


def drop_rail(k, s, t, C):
    x, i, st = every(k, s, 20)
    d = union(disc(x, t, 0, 1.0, 1.45), leaf(x, t, 0, 1.0, 0, -3.4, 1.35))
    cas = union(disc(x, t, 0, 1.0, 1.8), leaf(x, t, 0, 1.0, 0, -3.9, 1.7))
    wav = np.abs(t - 1.3 * np.sin(x * 0.28)) - 0.28
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99), wav - 0.35), C.metal),
            (H, np.where(i % 2 == 0, d, 99), C.accent), (H, np.abs(t - 1.3 * np.sin(x * 0.28)) - 0.3, C.second),
            (G, np.where(i % 3 == 0, disc(x, t, -0.4, -0.4, 0.35), 99), C.bright)]


def vortex_orn(u, v, C):
    r = np.hypot(u, v)
    th = np.arctan2(v, u)
    a1 = np.abs(((r - 1.35 * th) % 4.4) - 2.2) - 0.42
    a2 = np.abs(((r - 1.35 * (th + math.pi)) % 4.4) - 2.2) - 0.36
    arms = np.minimum(a1, a2)
    return [(S, union(disc(u, v, 0, 0, 9.0), arms - 0.32), C.metal), (H, a1, C.accent),
            (H, a2, C.second), (G, disc(u, v, 0, 0, 1.4), C.bright)]


def vortex_rail(k, s, t, C):
    x, i, st = every(k, s, 23)
    y = 1.2 * np.sin(x * 0.42)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - y) - 0.64, np.abs(t + y) - 0.64), C.metal),
            (H, np.abs(t - y) - 0.34, C.accent), (H, np.abs(t + y) - 0.3, C.second),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 0, 0.4), 99), C.bright)]


def peacock_orn(u, v, C):
    eye = ellip(u, v, 0, 0, 5.6, 6.9, 0.42, 0.0)
    inner = ellip(u, v, 0, 0, 3.2, 4.0, 0.38, 0.0)
    core = ellip(u, v, 0, 0, 1.35, 1.9, 0.34, 0.0)
    stem = seg(u, v, 0, 5.2, 0, 8.8, 0.42)
    cas = union(ellip(u, v, 0, 0, 6.2, 7.5, 0.64, 0.0), stem)
    return [(S, cas, C.metal), (H, eye, C.accent), (H, inner, C.second), (G, core, C.bright),
            (H, stem, C.second)]


def peacock_rail(k, s, t, C):
    x, i, st = every(k, s, 26)
    e = ellip(x, t, 0, 0, 2.9, 1.55, 0.32, 0.25)
    e2 = ellip(x, t, 0, 0, 1.5, 0.8, 0.3, 0.25)
    cas = ellip(x, t, 0, 0, 3.35, 1.95, 0.52, 0.25)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, e, 99), C.accent), (H, np.where(i % 2 == 0, e2, 99), C.second),
            (G, np.where(i % 3 == 0, disc(x, t, 0, 0, 0.35), 99), C.bright)]


def bell_orn(u, v, C):
    skirt = union(disc(u, v, 0, 1.4, 4.6), box(u, v, -5.6, 3.2, 5.6, 5.0, 1.0))
    cas = union(disc(u, v, 0, 1.4, 5.2), box(u, v, -6.2, 3.1, 6.2, 5.5, 1.2))
    clap = disc(u, v, 0, 6.4, 1.25)
    band = box(u, v, -5.2, 0.2, 5.2, 1.3, 0.5)
    return [(S, cas, C.metal), (H, skirt, C.accent), (H, band, C.second), (G, clap, C.bright),
            (G, disc(u, v, 0, -4.6, 1.1), C.bright)]


def bell_rail(k, s, t, C):
    x, i, st = every(k, s, 25)
    body = union(disc(x, t, 0, 0.6, 1.65), box(x, t, -2.0, 1.4, 2.0, 2.1, 0.4))
    cas = union(disc(x, t, 0, 0.6, 2.05), box(x, t, -2.4, 1.3, 2.4, 2.5, 0.5))
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, body, 99), C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 3.0, 0.45), 99), C.bright),
            (H, np.where(i % 2 == 1, ringd(x, t, 0, 0, 1.1, 0.34), 99), C.second)]


def web_orn(u, v, C):
    spokes = union(*[seg(u, v, 0, 0, 7.6 * math.cos(a), 7.6 * math.sin(a), 0.32)
                     for a in (0, 0.52, 1.05, 1.57, 2.09, 2.62, 3.14)])
    arcs = union(ringd(u, v, 0, 0, 3.3, 0.3), ringd(u, v, 0, 0, 5.6, 0.3), ringd(u, v, 0, 0, 7.9, 0.28))
    return [(S, union(disc(u, v, 0, 0, 8.8), spokes - 0.28), C.metal), (H, union(spokes, arcs), C.accent),
            (H, ringd(u, v, 0, 0, 1.6, 0.34), C.second), (G, disc(u, v, 0, 0, 0.9), C.bright)]


def web_rail(k, s, t, C):
    x, i, st = every(k, s, 22)
    cr = union(seg(x, t, -8, -1.4, 8, 1.4, 0.26), seg(x, t, -8, 1.4, 8, -1.4, 0.26))
    vr = seg(x, t, 0, -1.7, 0, 1.7, 0.24)
    net = union(cr, vr)
    cas = union(np.abs(t) - 1.9, net - 0.22)
    return [(S, cas, C.metal), (H, np.where(i % 2 == 0, net, 99), C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 0, 0.45), 99), C.bright),
            (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.55), 99), C.second)]


def veil_orn(u, v, C):
    drapes = union(*[ellip(u, v, a, 0.6, 1.7, 5.2, 0.36, 0.0) for a in (-3.2, -0.9, 1.4)])
    cas = union(*[ellip(u, v, a, 0.6, 2.05, 5.7, 0.56, 0.0) for a in (-3.2, -0.9, 1.4)])
    tie = box(u, v, -5.0, 0.4, 3.2, 1.3, 0.5)
    return [(S, cas, C.metal), (H, drapes, C.accent), (H, tie, C.second),
            (G, union(disc(u, v, -3.2, 5.4, 0.55), disc(u, v, -0.9, 5.4, 0.55), disc(u, v, 1.4, 5.4, 0.55)), C.bright)]


def veil_rail(k, s, t, C):
    x, i, st = every(k, s, 24)
    y = 1.25 * np.abs(np.sin(x * 0.42)) - 0.45
    line = np.abs(t - y) - 0.34
    cas = np.abs(t - y) - 0.62
    return [(S, union(np.abs(t) - 1.9, cas), C.metal), (H, line, C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, y + 0.05, 0.42), 99), C.bright),
            (H, np.abs(t + 1.35) - 0.26, C.second)]


def fan_orn(u, v, C):
    px, py = 1.6, 4.5
    ribs, rim_p, rim_c = [], [], []
    angs = (-1.25, -0.95, -0.65, -0.35, -0.05, 0.25)
    for a in angs:
        dx, dy = -7.4 * math.cos(a), -7.4 * math.sin(a)
        ribs.append(seg(u, v, px, py, px + dx, py + dy, 0.32))
        rim_p.append(disc(u, v, px - 7.4 * math.cos(a), py - 7.4 * math.sin(a), 0.7))
        rim_c.append(seg(u, v, px, py, px - 7.8 * math.cos(a), py - 7.8 * math.sin(a), 0.58))
    cas = union(*rim_c, disc(u, v, px, py, 1.6))
    return [(S, cas, C.metal), (H, union(*ribs), C.accent), (H, union(*rim_p), C.second),
            (G, disc(u, v, px, py, 1.0), C.bright)]


def fan_rail(k, s, t, C):
    x, i, st = every(k, s, 22)
    fold = np.abs(((s * 0.55 + t * 0.85) % 3.2) - 1.6) - 0.28
    cas = np.abs(((s * 0.55 + t * 0.85) % 3.2) - 1.6) - 0.55
    return [(S, union(np.abs(t) - 1.9, np.maximum(cas, np.abs(t) - 1.55)), C.metal),
            (H, np.maximum(fold, np.abs(t) - 1.5), C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 1.25, 0.42), 99), C.bright),
            (H, np.abs(t + 1.35) - 0.25, C.second)]


def tide_orn(u, v, C):
    body = disc(u, v, 0, 0, 8.8)
    cres = np.maximum(disc(u, v, -0.6, -0.8, 5.0), -disc(u, v, 1.4, -1.2, 4.4))
    waves = union(*[seg(u, v, -7.4, y, 7.4, y, 0.3) for y in (4.6, 6.1)])
    return [(S, body, C.metal), (H, cres, C.accent), (H, waves, C.second),
            (G, disc(u, v, 3.8, -3.8, 0.7), C.bright), (G, disc(u, v, 5.0, -1.8, 0.45), C.bright)]


def tide_rail(k, s, t, C):
    x, i, st = every(k, s, 26)
    a = 1.1 * np.sin(x * 0.33)
    b = 1.1 * np.sin(x * 0.33 + 1.75)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - a) - 0.6, np.abs(t - b) - 0.56), C.metal),
            (H, np.abs(t - a) - 0.33, C.accent), (H, np.abs(t - b) - 0.28, C.second),
            (G, np.where(i % 2 == 0, disc(x, t, 0, -a * 0.2, 0.38), 99), C.bright)]


def petal_orn(u, v, C):
    petals, cas_p = [], []
    for a in (0.0, 2.1, 4.2):
        uu, vv = rot(u, v, a)
        petals.append(leaf(uu, vv, 0.6, 1.6, 0, -6.4, 1.6))
        cas_p.append(leaf(uu, vv, 0.6, 1.6, 0, -7.0, 1.95))
    dots = union(disc(u, v, -4.8, -3.6, 0.6), disc(u, v, 4.9, 2.9, 0.55), disc(u, v, -2.4, 5.2, 0.45))
    return [(S, union(disc(u, v, 0, 0, 8.8), union(*cas_p)), C.metal), (H, union(*petals), C.accent),
            (G, disc(u, v, 0.6, 1.6, 1.1), C.bright), (H, dots, C.second)]


def petal_rail(k, s, t, C):
    x, i, st = every(k, s, 22)
    ue, ve = rot(x, t, 0.7)
    uo, vo = rot(x, t, -0.7)
    pe, ce = leaf(ue, ve, 0, 0, 0, -2.4, 0.95), leaf(ue, ve, 0, 0, 0, -2.8, 1.25)
    po, co = leaf(uo, vo, 0, 0, 0, -2.4, 0.95), leaf(uo, vo, 0, 0, 0, -2.8, 1.25)
    p = np.minimum(pe, po)
    cas = np.minimum(ce, co)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, ce, 99), np.where(i % 2 == 1, co, 99)), C.metal),
            (H, np.where(i % 2 == 0, pe, 99), C.accent), (H, np.where(i % 2 == 1, po, 99), C.second),
            (G, np.where(i % 2 == 0, disc(x, t, 1.2, 0.4, 0.35), 99), C.bright),
            (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.5), 99), C.second)]


def rune_orn(u, v, C):
    body = gem(u, v, 0, 0, 4.6, 6.2)
    cas = gem(u, v, 0, 0, 5.1, 6.8)
    glyph = union(seg(u, v, -2.6, -4.4, 2.0, 0.2, 0.44), seg(u, v, 2.0, 0.2, -2.6, 4.6, 0.44),
                  seg(u, v, -0.7, -2.6, -0.7, 2.8, 0.36), disc(u, v, 2.0, 0.2, 0.9))
    return [(S, union(body, cas), C.metal), (H, glyph, C.accent),
            (H, ringd(u, v, 0, 0, 6.6, 0.3), C.second), (G, disc(u, v, -2.0, 0.8, 0.6), C.bright)]


def rune_rail(k, s, t, C):
    x, i, st = every(k, s, 23)
    flip = np.where(i % 2 == 0, 1.0, -1.0)
    g = union(seg(x, t, -2.0 * flip, -1.3, 1.6 * flip, 0.0, 0.36), seg(x, t, 1.6 * flip, 0.0, -2.0 * flip, 1.3, 0.36),
              seg(x, t, 0, -1.3, 0, 1.4, 0.3))
    cas = union(seg(x, t, -2.4 * flip, -1.6, 1.9 * flip, 0.0, 0.58), seg(x, t, 1.9 * flip, 0.0, -2.4 * flip, 1.6, 0.58))
    return [(S, union(np.abs(t) - 1.9, cas), C.metal), (H, g, C.accent),
            (G, np.where(i % 3 == 0, disc(x, t, 0, 0, 0.4), 99), C.bright),
            (H, np.abs(t + 1.55) - 0.24, C.second)]


def mirror_orn(u, v, C):
    body = box(u, v, -4.6, -5.3, 2.6, 5.3, 0.9)
    diamond = union(seg(u, v, 0, -5.2, 4.0, 0, 0.4), seg(u, v, 4.0, 0, 0, 5.2, 0.4),
                    seg(u, v, 0, 5.2, -4.0, 0, 0.4), seg(u, v, -4.0, 0, 0, -5.2, 0.4))
    inner = union(seg(u, v, 0, -2.8, 2.1, 0, 0.32), seg(u, v, 2.1, 0, 0, 2.8, 0.32),
                  seg(u, v, 0, 2.8, -2.1, 0, 0.32), seg(u, v, -2.1, 0, 0, -2.8, 0.32))
    return [(S, body, C.metal), (H, diamond, C.accent), (H, inner, C.second), (G, gem(u, v, 0, 0, 0.9, 1.3), C.bright)]


def mirror_rail(k, s, t, C):
    x, i, st = every(k, s, 20)
    d = union(seg(x, t, 0, -1.7, 1.5, 0, 0.3), seg(x, t, 1.5, 0, 0, 1.7, 0.3),
              seg(x, t, 0, 1.7, -1.5, 0, 0.3), seg(x, t, -1.5, 0, 0, -1.7, 0.3))
    cas = union(seg(x, t, 0, -2.1, 1.9, 0, 0.5), seg(x, t, 1.9, 0, 0, 2.1, 0.5),
                seg(x, t, 0, 2.1, -1.9, 0, 0.5), seg(x, t, -1.9, 0, 0, -2.1, 0.5))
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, d, 99), C.accent),
            (G, np.where(i % 3 == 0, disc(x, t, 0, 0, 0.4), 99), C.bright),
            (H, np.abs(t + 1.55) - 0.24, C.second)]


def mask_orn(u, v, C):
    wings, cas_w = [], []
    for a in (-1.12, 1.12):
        uu, vv = rot(u, v, a)
        wings.append(leaf(uu, vv, 0, 0.5, 0, -7.6, 2.0))
        cas_w.append(leaf(uu, vv, 0, 0.5, 0, -8.2, 2.35))
    cas = union(union(*cas_w), disc(u, v, 0, 0, 5.8))
    eyes = union(ellip(u, v, -3.0, 0.2, 2.3, 1.25, 0.34, 0.0), ellip(u, v, 3.0, 0.2, 2.3, 1.25, 0.34, 0.0))
    sockets = union(ellip(u, v, -3.0, 0.2, 2.7, 1.6, 0.5, 0.0), ellip(u, v, 3.0, 0.2, 2.7, 1.6, 0.5, 0.0))
    return [(S, cas, C.metal), (H, np.maximum(sockets, -disc(u, v, 0, 0, 7.4)), C.accent),
            (H, eyes, C.second), (G, gem(u, v, 0, 0, 1.0, 1.5), C.bright)]


def mask_rail(k, s, t, C):
    x, i, st = every(k, s, 27)
    e = union(ellip(x, t, -1.1, 0, 1.1, 0.7, 0.3, 0.2), ellip(x, t, 1.1, 0, 1.1, 0.7, 0.3, -0.2))
    cas = ellip(x, t, 0, 0, 3.0, 1.3, 0.38, 0.0)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, e, 99), C.accent),
            (G, np.where(i % 2 == 0, disc(x, t, 0, 0, 0.35), 99), C.bright),
            (H, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.55), 99), C.second)]


def plume_orn(u, v, C):
    body = leaf(u, v, -2.0, 0, 1.6, 11.6, 2.2)
    cas = leaf(u, v, -2.0, 0, 1.6, 12.2, 2.65)
    spine = seg(u, v, 1.9, -5.8, -2.3, 5.8, 0.36)
    barbs = []
    for i in range(-4, 5):
        y = i * 1.15
        x = 1.9 - 0.345 * (y + 5.8)
        barbs += [seg(u, v, x, y, x - 2.9, y + 1.7, 0.24), seg(u, v, x, y, x + 2.5, y + 1.5, 0.22)]
    return [(S, cas, C.metal), (H, body, C.accent), (H, union(spine, *barbs), C.second),
            (G, disc(u, v, -2.3, 5.8, 1.0), C.bright)]


def plume_rail(k, s, t, C):
    x, i, st = every(k, s, 25)
    y = 0.4 * np.sin(x * 0.4)
    sp = np.abs(t - y) - 0.34
    cas = np.abs(t - y) - 0.6
    barbs = union(*[seg(x, t, xx, y, xx - 0.9, 1.1, 0.22) for xx in (-4.5, -2.0, 0.5, 3.0)])
    return [(S, union(np.abs(t) - 1.9, cas), C.metal), (H, sp, C.accent),
            (H, np.maximum(barbs, np.abs(t) - 1.5), C.second),
            (G, np.where(i % 2 == 0, disc(x, t, 5.5, y, 0.45), 99), C.bright)]


def spiral_orn(u, v, C):
    r = np.hypot(u, v)
    ang = (np.arctan2(v, u) + math.pi) % (TAU / 3)
    arm = np.abs(((r * 0.9 - ang * 2.6) % 2.6) - 1.3) - 0.4
    return [(S, union(disc(u, v, 0, 0, 9.0), arm - 0.32), C.metal), (H, arm, C.accent),
            (H, ringd(u, v, 0, 0, 8.2, 0.25), C.second), (G, disc(u, v, 0, 0, 1.25), C.bright)]


def spiral_rail(k, s, t, C):
    x, i, st = every(k, s, 24)
    y = 1.25 * np.sin(x * 0.4)
    c1 = np.abs(t - y) - 0.32
    c2 = np.abs(t + y * 0.55) - 0.28
    return [(S, union(np.abs(t) - 1.9, c1 - 0.28, c2 - 0.28), C.metal), (H, c1, C.accent), (H, c2, C.second),
            (G, np.where(i % 3 == 0, disc(x, t, 0, y, 0.42), 99), C.bright)]


def glyph_orn(u, v, C):
    body = disc(u, v, 0, 0, 8.6)
    outer = ringd(u, v, 0, 0, 6.6, 0.42)
    inner = ringd(u, v, 0, 0, 3.6, 0.34)
    ticks = union(*[seg(u, v, 5.0 * math.cos(a), 5.0 * math.sin(a), 7.5 * math.cos(a), 7.5 * math.sin(a), 0.3)
                    for a in [q * TAU / 8 for q in range(8)]])
    cross = union(seg(u, v, -2.2, 0, 2.2, 0, 0.3), seg(u, v, 0, -2.2, 0, 2.2, 0.3))
    return [(S, body, C.metal), (H, union(outer, ticks), C.accent), (H, inner, C.second), (G, cross, C.bright)]


def glyph_rail(k, s, t, C):
    x, i, st = every(k, s, 22)
    ring = ringd(x, t, 0, 0, 1.45, 0.3)
    ticks = union(*[seg(x, t, 1.15 * math.cos(a), 1.15 * math.sin(a), 1.9 * math.cos(a), 1.9 * math.sin(a), 0.22)
                    for a in [q * TAU / 6 for q in range(6)]])
    cas = ringd(x, t, 0, 0, 1.45, 0.52)
    return [(S, union(np.abs(t) - 1.9, np.where(i % 2 == 0, cas, 99)), C.metal),
            (H, np.where(i % 2 == 0, ring, 99), C.accent), (H, np.where(i % 2 == 0, ticks, 99), C.second),
            (G, np.where(i % 2 == 1, disc(x, t, 0, 0, 0.48), 99), C.bright)]


def mist_orn(u, v, C):
    body = union(disc(u, v, -3.2, 1.4, 3.2), disc(u, v, 0.4, -0.6, 4.0), disc(u, v, 3.5, 1.5, 3.0), disc(u, v, 0.2, 2.8, 2.5))
    cas = union(disc(u, v, -3.2, 1.4, 3.7), disc(u, v, 0.4, -0.6, 4.5), disc(u, v, 3.5, 1.5, 3.5), disc(u, v, 0.2, 2.8, 3.0))
    strands = union(seg(u, v, -5.2, 2.6, 4.6, 2.6, 0.28), seg(u, v, -4.4, 4.4, 3.8, 4.4, 0.26), seg(u, v, -4.6, 0.8, 2.4, 0.8, 0.24))
    return [(S, cas, C.metal), (H, body, C.accent), (H, strands, C.second),
            (G, union(disc(u, v, -1.4, -1.2, 0.6), disc(u, v, 2.2, 0.5, 0.55)), C.bright)]


def mist_rail(k, s, t, C):
    x, i, st = every(k, s, 28)
    a = 0.9 * np.sin(x * 0.3)
    b = 0.9 * np.sin(x * 0.3 + 2.4)
    return [(S, union(np.abs(t) - 1.9, np.abs(t - a) - 0.62, np.abs(t - b) - 0.56), C.metal),
            (H, np.abs(t - a) - 0.36, C.accent), (H, np.abs(t - b) - 0.28, C.second),
            (G, np.where(i % 2 == 0, disc(x, t, 0, a - 0.1, 0.38), 99), C.bright)]


# klucz: (nazwa, tryb swiatla, lit, akcent, drugi, jasny)
STYLES = [
    ("indmoon", "Indygo: Ksiezyc", "pulse", 0, (0.55, 0.62, 1.00), (0.30, 0.25, 0.85), (0.86, 0.88, 1.00)),
    ("inddream", "Indygo: Sen", "run", 1, (0.45, 0.32, 1.00), (0.75, 0.50, 1.00), (0.88, 0.84, 1.00)),
    ("indlily", "Indygo: Lilia", "pulse", 0, (0.62, 0.42, 0.98), (0.35, 0.25, 0.88), (0.88, 0.82, 1.00)),
    ("indstar", "Indygo: Gwiazda", "spark", 0, (0.70, 0.72, 1.00), (0.40, 0.35, 0.95), (0.92, 0.94, 1.00)),
    ("inddrop", "Indygo: Kropla", "flicker", 0, (0.35, 0.38, 0.95), (0.60, 0.75, 1.00), (0.85, 0.90, 1.00)),
    ("indvortex", "Indygo: Wir", "glitch", 0, (0.50, 0.30, 0.95), (0.30, 0.20, 0.80), (0.86, 0.80, 1.00)),
    ("indpeacock", "Indygo: Pawie oko", "pulse", 1, (0.33, 0.50, 0.95), (0.65, 0.40, 1.00), (0.82, 0.90, 1.00)),
    ("indbell", "Indygo: Dzwonek", "run", 0, (0.58, 0.35, 0.90), (0.40, 0.30, 1.00), (0.86, 0.82, 1.00)),
    ("indweb", "Indygo: Pajeczyna", "flicker", 0, (0.50, 0.55, 1.00), (0.28, 0.28, 0.80), (0.88, 0.90, 1.00)),
    ("indveil", "Indygo: Zaslona", "run", 0, (0.45, 0.28, 0.85), (0.70, 0.55, 1.00), (0.84, 0.80, 1.00)),
    ("indfan", "Indygo: Wachlarz", "spark", 1, (0.60, 0.45, 1.00), (0.35, 0.28, 0.90), (0.90, 0.86, 1.00)),
    ("indtide", "Indygo: Plyw", "pulse", 0, (0.30, 0.42, 0.95), (0.55, 0.60, 1.00), (0.82, 0.88, 1.00)),
    ("indpetal", "Indygo: Platki", "run", 0, (0.66, 0.40, 0.96), (0.42, 0.30, 0.88), (0.90, 0.84, 1.00)),
    ("indrune", "Indygo: Runa", "strobe", 0, (0.52, 0.62, 1.00), (0.32, 0.25, 0.82), (0.86, 0.90, 1.00)),
    ("indmirror", "Indygo: Lustro", "glitch", 0, (0.62, 0.68, 1.00), (0.38, 0.30, 0.92), (0.90, 0.92, 1.00)),
    ("indmask", "Indygo: Maska", "spark", 1, (0.48, 0.30, 0.90), (0.72, 0.52, 1.00), (0.88, 0.82, 1.00)),
    ("indplume", "Indygo: Pioro", "run", 0, (0.38, 0.36, 0.96), (0.62, 0.50, 1.00), (0.84, 0.86, 1.00)),
    ("indspiral", "Indygo: Spirala", "pulse", 1, (0.56, 0.34, 0.98), (0.32, 0.24, 0.82), (0.88, 0.82, 1.00)),
    ("indglyph", "Indygo: Glif", "strobe", 0, (0.40, 0.50, 0.98), (0.68, 0.58, 1.00), (0.86, 0.90, 1.00)),
    ("indmist", "Indygo: Mgla", "flicker", 1, (0.53, 0.58, 1.00), (0.36, 0.32, 0.88), (0.90, 0.90, 1.00)),
]
METALS = [(0.075, 0.062, 0.16), (0.085, 0.070, 0.19), (0.065, 0.055, 0.14), (0.10, 0.08, 0.22)]
ORN = {"indmoon": moon_orn, "inddream": dream_orn, "indlily": lily_orn, "indstar": star_orn, "inddrop": drop_orn,
       "indvortex": vortex_orn, "indpeacock": peacock_orn, "indbell": bell_orn, "indweb": web_orn, "indveil": veil_orn,
       "indfan": fan_orn, "indtide": tide_orn, "indpetal": petal_orn, "indrune": rune_orn, "indmirror": mirror_orn,
       "indmask": mask_orn, "indplume": plume_orn, "indspiral": spiral_orn, "indglyph": glyph_orn, "indmist": mist_orn}
RAIL = {"indmoon": moon_rail, "inddream": dream_rail, "indlily": lily_rail, "indstar": star_rail, "inddrop": drop_rail,
        "indvortex": vortex_rail, "indvortex": vortex_rail, "indpeacock": peacock_rail, "indbell": bell_rail,
        "indweb": web_rail, "indveil": veil_rail, "indfan": fan_rail, "indtide": tide_rail, "indpetal": petal_rail,
        "indrune": rune_rail, "indmirror": mirror_rail, "indmask": mask_rail, "indplume": plume_rail,
        "indspiral": spiral_rail, "indglyph": glyph_rail, "indmist": mist_rail}

for _i, (_key, _name, _mode, _lit, _acc, _sec, _bri) in enumerate(STYLES):
    _metal = METALS[_i % len(METALS)]
    _C = Col(_acc, _sec, _bri, _metal)
    _o, _r = ORN[_key], RAIL[_key]
    N.MOTIFS[_key] = (lambda u, v, f=_o, C=_C: f(u, v, C), lambda k, s, t, f=_r, C=_C: f(k, s, t, C),
                      _metal, _acc, (0,), (0, 180), 1.3, 1.0, 1.6)
    N.INFO[_key] = (_name, _mode, _lit, _acc, _sec, _bri)


def draw(job):
    N.D.OUT = OUT
    N.B.OUT = OUT
    N.OUT = OUT
    job[0](job[1])


def main():
    keys = sys.argv[1:] or [s[0] for s in STYLES]
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(fn, k) for k in keys for fn in (N.bar, N.chat)]
    with ProcessPoolExecutor(min(6, len(jobs))) as pool:
        list(pool.map(draw, jobs))
    print("gotowe:", len(keys), "oryginalnych stylow indygo (paski + czat)")


if __name__ == "__main__":
    main()
