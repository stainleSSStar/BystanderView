"""Rysuje style z wersji 1.9.0: piec hakerskich motywow, kazdy jako pasek, luk, kula i ramka czatu.

    pip install pillow numpy
    python tools/build_hack.py

Motywy: terminal, kod binarny, zapora, oko AI, haker. Warstwy jak w build_deep.py, build_side.py i build_chat.py.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_chat as W
import build_deep as D
import build_side as B
from build_forge import Orb
from build_neon import AMBER, CYAN, tube

clip = D.clip
box, disc, gem, seg, leaf, union = B.box, B.disc, B.gem, B.seg, B.leaf, B.union
GREEN, DEEP, HOT, BRICK = (0.25, 1, 0.42), (0.08, 0.42, 0.18), (1, 0.42, 0.08), (0.5, 0.09, 0.06)
RED, GREY, CLOTH = (1, 0.1, 0.07), (0.36, 0.38, 0.44), (0.13, 0.12, 0.2)


# Ksztalty wspolne: (u, v) wzgledem srodka, v w dol, k = skala
def digit(u, v, k, bit):
    if bit: return union(seg(u, v, 0, -1.7 * k, 0, 1.7 * k), seg(u, v, 0, -1.7 * k, -0.8 * k, -0.9 * k))
    return np.abs(box(u, v, -k, -1.7 * k, k, 1.7 * k, 0.6 * k))


def prompt(u, v, k):
    """Znak zachety: >_"""
    return union(seg(u, v, -2.4 * k, -1.4 * k, -0.6 * k, 0), seg(u, v, -0.6 * k, 0, -2.4 * k, 1.4 * k), seg(u, v, 0.4 * k, 1.5 * k, 2.6 * k, 1.5 * k))


def padlock(u, v, k):
    """Korpus, kablak i dziurka."""
    bow = np.where(v < 0, np.abs(disc(u, v, 0, -1.4 * k, 2 * k)), 99)
    bow = np.where((v >= -1.4 * k) & (v < 0.4 * k), np.abs(np.abs(u) - 2 * k), bow)
    return box(u, v, -3.2 * k, -0.2 * k, 3.2 * k, 4.6 * k, 0.7 * k), bow, union(disc(u, v, 0, 1.6 * k, 0.8 * k), seg(u, v, 0, 1.6 * k, 0, 3.2 * k, 0.35 * k))


def hood(u, v, k):
    """Kaptur z ramionami, cien twarzy, oczy."""
    top = union(disc(u, v, 0, -0.4 * k, 4.1 * k), disc(u, v, 0, 1.4 * k, 3.9 * k), leaf(u, v, 0, 1 * k, 0.9 * k, -6.6 * k, 3.6 * k))
    arms = np.maximum(np.hypot(u / 1.25, v - 8.6 * k) - 5.4 * k, v - 5.8 * k)
    face = union(disc(u, v, 0, 0.7 * k, 2.8 * k), disc(u, v, 0, -0.8 * k, 2.4 * k))
    eyes = union(seg(u, v, -1.8 * k, 0.1 * k, -0.6 * k, 0.8 * k), seg(u, v, 1.8 * k, 0.1 * k, 0.6 * k, 0.8 * k))
    return union(top, arms), face, eyes


def bricks(u, v, w, h):
    """Odleglosc od fugi muru i jasnosc cegly; u wzdluz, v w poprzek."""
    row = np.floor(v / h)
    x = u / w + 0.5 * (row % 2)
    seam = np.minimum(np.abs((x + 0.5) % 1 - 0.5) * w, np.abs((v / h + 0.5) % 1 - 0.5) * h)
    return seam, 0.7 + 0.5 * ((np.sin(np.floor(x) * 12.9 + row * 78.2) * 43758.5) % 1)


def eye(l, r, solid, inside, k):
    """Obiektyw: stalowa obrecz, czarne szklo, czerwone wnetrze. r: odleglosc od srodka."""
    solid(l, r - 5 * k, (0.62, 0.65, 0.72))
    l.add((0.02, 0.01, 0.015), inside(r - 3.9 * k))
    l.add((0.5, 0.03, 0.03), inside(np.abs(r - 3 * k) - 0.22 * k))
    l.add(RED, inside(r - 1.9 * k) * clip(1.25 - r / (2.2 * k)))
    l.add((1, 0.86, 0.6), inside(r - 0.7 * k))


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, inside, noise, solid = D.X, D.Y, D.T, D.inside, D.noise, D.solid
    make = lambda key, *args, **k: D.make(key, *args, **{"back": 0.03, "gloss": 0.16, "rim": 0.1, **k})
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.28, "halo": 1.2, **k})
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.6)
    ring = lambda m, r=0.8: D.box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])
    soft = clip(0.52 + 0.48 * (1 - T))
    rng = np.random.default_rng(1001)

    # terminal: belka tytulu z przyciskami, nawiasy, linie ekranu
    title = box(X, Y, -1.4, -5.6, 44, -1.4, 0.6)
    marks = union(prompt(X - 5, Y + 3.6, 0.95), seg(X, Y, 10, -3.5, 21, -3.5), seg(X, Y, 23, -3.5, 28, -3.5))
    knobs = [box(X, Y, x, -4.5, x + 2.2, -2.4) for x in (32.6, 36.4, 40.2)]
    hooks = twin(union(seg(X, Y, -6.6, -1.4, -6.6, 13.4), seg(X, Y, -6.6, -1.4, -4, -1.4), seg(X, Y, -6.6, 13.4, -4, 13.4)))
    lines = union(np.abs(ring(1.4)), np.abs(title), hooks)
    make("terminal", union(ring(1.8), title - 0.4, hooks - 0.9), base, clip(soft * (0.74 + 0.26 * (Y % 1.7 < 1.05))), trim=lambda l: (l.add(DEEP, inside(title) * 0.5), neon(l, lines, GREEN), neon(l, marks, GREEN, core=0.3, halo=0.8), l.add((1, 0.3, 0.25), inside(knobs[2])), l.add(AMBER, inside(knobs[1])), l.add(GREEN, inside(knobs[0]))),
         glow=lambda l: (neon(l, lines, GREEN, core=0.1, halo=2.6, power=0.55), neon(l, marks, GREEN, core=0.1, halo=1.8, power=0.6)))

    # kod binarny: cyfry nad i pod paskiem, duze 1 i 0 na koncach
    cells = [(x, y, rng.integers(2), rng.random()) for y in (-3.6, 15.6) for x in np.arange(4, 118, 4)]
    dim, lit = [np.minimum.reduce([digit(X - x, Y - y, 0.92, b) for x, y, b, p in cells if (p > 0.55) == on]) for on in (False, True)]
    big = np.minimum(digit(X + 6.2, Y - 6, 2.7, 0), digit(X - 126.2, Y - 6, 2.7, 1))
    make("binary", union(ring(1.2), dim - 0.5, lit - 0.5, big - 0.8), base, clip(soft * (0.86 + 0.14 * (X % 4 < 3.3))), trim=lambda l: (neon(l, np.abs(ring(1.1)), DEEP, core=0.2), l.add(DEEP, inside(dim - 0.26)), l.add((0.3, 0.75, 0.4), inside(dim - 0.1) * 0.6), neon(l, lit, GREEN, core=0.32, halo=1), neon(l, big, GREEN, core=0.5, halo=1.6)),
         glow=lambda l: (neon(l, lit, GREEN, core=0.1, halo=1.7, power=0.8), neon(l, dim, GREEN, core=0, halo=1, power=0.3), neon(l, big, GREEN, core=0.2, halo=2.8, power=0.6)))

    # zapora: mur z zarem w fugach, klodki
    seam, tone = bricks(X - 60, Y - 6 + 40, 8.6, 2.5)
    wall = np.maximum(ring(4.4, 0.4), -D.box(-0.3, -0.3, 120.3, 12.3, 0.4))
    lock, bow, hole = [twin(d) for d in padlock(X + 7.8, Y - 4.4, 1.35)]
    def firewall(l):
        l.add(np.asarray(BRICK)[None, None] * (tone * (0.75 + 0.35 * noise(60, 6, 1002)))[..., None], inside(wall)); l.add(HOT, inside(wall) * clip(1 - seam / 0.42) ** 1.3)
        l.add((0.02, 0.01, 0.01), inside(union(lock, bow) - 0.9)); neon(l, bow, AMBER, core=0.45, halo=1); l.add((0.16, 0.06, 0.03), inside(lock)); neon(l, np.abs(lock), AMBER, core=0.3, halo=1); l.add((1, 0.92, 0.6), inside(hole))
    make("firewall", union(ring(4.4, 0.4), lock - 0.6, bow - 0.9), base, clip(soft * (0.88 + 0.12 * noise(20, 4, 1003))), trim=firewall, glow=lambda l: (l.add(HOT, inside(wall) * clip(1 - seam / 0.8) ** 2 * 0.7), neon(l, union(np.abs(lock), bow, hole), AMBER, core=0.1, halo=2.2, power=0.6)))

    # oko AI: obiektywy na koncach, matowa stal z czerwona szczelina
    far = twin(np.hypot(X + 6.6, Y - 6))
    hull = union(ring(2.4, 1.2), D.poly((44, -1), (48, -4.6), (72, -4.6), (76, -1)), D.poly((44, 13), (76, 13), (72, 16.6), (48, 16.6)))
    cut = union(seg(X, Y, 50, -2.7, 70, -2.7), seg(X, Y, 50, 14.7, 70, 14.7))
    make("aieye", union(hull, far - 6.4), base, soft, frame=(np.asarray(GREY, float), 0.28, 1.2), trim=lambda l: (neon(l, cut, RED, core=0.3, halo=1), eye(l, far, solid, inside, 1.25)),
         glow=lambda l: (l.add(RED, clip(1 - far / 6.5) ** 2 * 0.9), neon(l, cut, RED, core=0.1, halo=2.2, power=0.8)))

    # haker: kaptury na koncach, klawisze pod spodem
    cloak, face, eyes = [twin(d) for d in hood(X + 7, Y - 5.4, 1.12)]
    keys = union(*[box(X, Y, x, 14, x + 2.7, 16.4, 0.4) for x in np.arange(27.6, 90, 3.6)])
    line = np.where(cloak > 0.4, np.abs(ring(1.3)), 99)
    sel = union(*[box(X, Y, 27.6 + 3.6 * i, 14, 30.3 + 3.6 * i, 16.4, 0.4) for i in (2, 5, 6, 11, 15)])
    make("hacker", union(ring(1.8), cloak - 0.5, keys - 0.5), base, clip(soft * (0.88 + 0.12 * (Y % 2 < 1.4))), trim=lambda l: (neon(l, line, CYAN), solid(l, cloak, CLOTH, 0.5, 1.9), neon(l, np.abs(cloak), CYAN, core=0.2, halo=0.8), l.add((0.01, 0.01, 0.02), inside(face)), neon(l, eyes, CYAN, core=0.42, halo=1.1), l.add((0.16, 0.2, 0.28), inside(keys)), l.add(CYAN, inside(sel))),
         glow=lambda l: (neon(l, eyes, CYAN, core=0.2, halo=3, power=0.9), neon(l, line, CYAN, core=0.1, halo=2.4, power=0.5), neon(l, sel, CYAN, core=0, halo=1.6, power=0.7)))


# ---------------------------------------------------------------------------
# Boczne: q w poprzek (0 = zewnetrzna krawedz), a wzdluz
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    Y, inside, ramp, T = c.Y, B.inside, B.ramp, 11
    q, a, L = c.arc(46, 14)
    flat = np.maximum(-Y, Y - 256)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.8, "halo": 3.2, **k})
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    end = np.maximum(flat, np.abs(a) - L)
    inner = np.maximum(np.maximum(-q, q - T), end)
    outer = np.maximum(np.maximum(-q - 2.6, q - T - 2.6), end - 2.6)
    rail = np.where(np.abs(a) < L + 1.4, np.abs(np.maximum(np.maximum(-q - 1.5, q - T - 1.5), np.abs(a) - L)), 99)
    make = lambda key, outer_, light, trim, glow, frame=None: B.make(c, key, outer_, inner, q / T, light, trim, frame, 0.03, 0.22, glow=glow)
    rng = np.random.default_rng(1011)
    many = lambda shapes: np.minimum.reduce(list(shapes))

    # terminal: linijki kodu roznej dlugosci, na dole migajacy kursor
    code = [(y, rng.uniform(4, 13), rng.random()) for y in np.arange(-L + 8, L - 16, 5.4)]
    dim, lit = [many(seg(q, a, -5 - n, y, -5, y) for y, n, p in code if (p > 0.6) == on) for on in (False, True)]
    cursor = box(q, a, -13, L - 13, -5, L - 3)
    make("sideterminal", union(outer, dim - 1.6, lit - 1.6, cursor - 1), clip(ramp(q / T) * (0.76 + 0.24 * (a % 4 < 2.5))), lambda l: (neon(l, rail, GREEN), l.add(DEEP, inside(dim - 1)), neon(l, lit, GREEN, core=1, halo=2.4), l.add(GREEN, inside(cursor))),
         lambda l: (neon(l, rail, GREEN, core=0.4, halo=6, power=0.5), neon(l, lit, GREEN, core=0.3, halo=4, power=0.6), neon(l, cursor, GREEN, core=0, halo=6, power=0.8)))

    # kod binarny
    cells = [(y, rng.integers(2), rng.random()) for y in np.arange(-L + 7, L - 3, 9.4)]
    dim, lit = [many(digit(q + 8, a - y, 2.1, b) for y, b, p in cells if (p > 0.5) == on) for on in (False, True)]
    make("sidebinary", union(outer, dim - 1.8, lit - 1.8), clip(ramp(q / T) * (0.86 + 0.14 * (a % 9.4 < 8))), lambda l: (neon(l, rail, DEEP, core=0.6), l.add((0.14, 0.55, 0.26), inside(dim - 0.9)), neon(l, lit, GREEN, core=1, halo=3)),
         lambda l: (neon(l, lit, GREEN, core=0.3, halo=5.5, power=0.8), neon(l, dim, GREEN, core=0, halo=3, power=0.3), neon(l, rail, GREEN, core=0, halo=4, power=0.3)))

    # zapora
    seam, tone = bricks(a, q + 80.6, 15, 4.7)
    wall = np.maximum(np.maximum(np.maximum(-q - 12.2, q - T - 3), np.maximum(np.abs(a) - L - 2.4, flat)), -inner)
    lock, bow, hole = padlock(q + 7, a + 2, 2.7)
    def firewall(l):
        l.add(np.asarray(BRICK)[None, None] * (tone * (0.75 + 0.35 * c.noise(20, 60, 1012)))[..., None], inside(wall)); l.add(HOT, inside(wall) * clip(1 - seam / 1.1) ** 1.3)
        l.add((0.02, 0.01, 0.01), inside(np.maximum(union(lock, bow) - 2.2, -inner))); l.add((0.16, 0.06, 0.03), inside(np.maximum(lock, -inner)))
        neon(l, np.maximum(union(np.abs(lock), bow), -inner), AMBER, core=0.9, halo=2.4); l.add((1, 0.92, 0.6), inside(np.maximum(hole, -inner)))
    make("sidefirewall", union(wall, inner, np.maximum(union(lock, bow) - 2, flat)), ramp(q / T), firewall, lambda l: (l.add(HOT, inside(wall) * clip(1 - seam / 2) ** 2 * 0.65), neon(l, union(np.abs(lock), bow), AMBER, core=0.3, halo=5, power=0.55)))

    # oko AI
    spots = [(-7, -L * 0.62, 1.4), (-9, 0, 2.05), (-7, L * 0.62, 1.4)]
    far = [(np.hypot(q - x, a - y), k) for x, y, k in spots]
    lens = union(*[r - 5.2 * k for r, k in far])
    cut = np.where((np.abs(np.abs(a) - L * 0.31) < 13) | (np.abs(a) > L * 0.84), np.where(np.abs(a) < L - 3, np.abs(q + 4.4), 99), 99)
    make("sideaieye", union(outer, np.maximum(-q - 7.4, np.maximum(q, np.abs(a) - L)), lens - 1), ramp(q / T), lambda l: (solid(l, np.maximum(np.maximum(-q - 6.6, q + 2), np.maximum(np.abs(a) - L + 1, flat)), (0.26, 0.27, 0.32), 0.3, 1.2), neon(l, cut, RED, core=0.8, halo=2.4), [eye(l, r, solid, inside, k) for r, k in far]),
         lambda l: ([l.add(RED, clip(1 - r / (6 * k)) ** 2 * 0.9) for r, k in far], neon(l, cut, RED, core=0.3, halo=5, power=0.8)), GREY)

    # haker
    cloak, face, eyes = hood(q + 9, a, 1.9)
    tops = [(y, box(q, a, -9, y, -4.6, y + 5, 1)) for y in np.arange(-L + 6, L - 8, 6.6) if abs(y + 2.5) > 19]
    keys, sel = many(d for _, d in tops), many(d for i, (_, d) in enumerate(tops) if i % 5 in (1, 2))
    line = np.where(cloak > 0.8, rail, 99)
    make("sidehacker", union(outer, cloak - 1, keys - 1), clip(ramp(q / T) * (0.88 + 0.12 * (a % 5 < 3.4))), lambda l: (neon(l, line, CYAN), l.add((0.16, 0.2, 0.28), inside(keys)), l.add(CYAN, inside(sel)), solid(l, cloak, CLOTH, 0.5, 1.9), neon(l, np.abs(cloak), CYAN, core=0.6, halo=2), l.add((0.01, 0.01, 0.02), inside(face)), neon(l, eyes, CYAN, core=1, halo=2.6)),
         lambda l: (neon(l, eyes, CYAN, core=0.4, halo=8, power=0.9), neon(l, line, CYAN, core=0.4, halo=6, power=0.5), neon(l, sel, CYAN, core=0, halo=4, power=0.7)))


# ---------------------------------------------------------------------------
# Kule
# ---------------------------------------------------------------------------
def orbs():
    o = Orb()
    c, X, Y, R, ang, ball, spin, around, inside = o.c, o.X, o.Y, o.R, o.ang, o.ball, o.spin, o.around, B.inside
    neon = lambda l, d, col, **k: tube(l, inside, d, col, **{"core": 0.8, "halo": 3, **k})
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    shell = lambda key, outer, light, trim, glow, frame=None: B.shell(c, key, outer, light, trim, frame, glow=glow)
    many = lambda shapes: np.minimum.reduce(list(shapes))
    rim = np.abs(R - 66)
    rng = np.random.default_rng(1021)

    # terminal: kod promieniscie, tabliczka z zacheta na dole
    code = [(d, rng.uniform(2.5, 9), rng.random()) for d in range(0, 360, 6) if not 150 < d < 210]
    dim, lit = [many(seg(*spin(d), 64, -5.6 - n, 64, -5.6) for d, n, p in code if (p > 0.6) == on) for on in (False, True)]
    plate = box(X, Y, 47, 127, 81, 141, 2)
    m = np.abs(X - 64)                                                  # <_> czyta sie tak samo w lustrze, a strona celu jest odbita
    sign = union(seg(m, Y, 8.6, 130, 13.4, 134), seg(m, Y, 13.4, 134, 8.6, 138), seg(m, Y, 0, 137.4, 4.4, 137.4))
    shell("orbterminal", union(R - 68, dim - 1.6, lit - 1.6, plate - 1), clip(ball * (0.8 + 0.2 * (Y % 4 < 2.5))), lambda l: (neon(l, rim, GREEN), l.add(DEEP, inside(dim - 1)), neon(l, lit, GREEN, core=1, halo=2.4), l.add((0.02, 0.09, 0.04), inside(plate)), neon(l, np.abs(plate), GREEN, core=0.6, halo=2.4), neon(l, sign, GREEN, core=1, halo=2)),
          lambda l: (neon(l, rim, GREEN, core=0.4, halo=7, power=0.5), neon(l, lit, GREEN, core=0.3, halo=4, power=0.6), neon(l, sign, GREEN, core=0.4, halo=5, power=0.8)))

    cells = [(d, rng.integers(2), rng.random()) for d in range(0, 360, 9)]
    dim, lit = [many(digit(u - 64, v + 9.4, 2.15, b) for (u, v), b in [(spin(d), b) for d, b, p in cells if (p > 0.5) == on]) for on in (False, True)]
    shell("orbbinary", union(R - 68, dim - 1.8, lit - 1.8), ball * (0.9 + 0.1 * (X % 8 < 6.6)), lambda l: (neon(l, rim, DEEP, core=0.6), l.add((0.14, 0.55, 0.26), inside(dim - 0.9)), neon(l, lit, GREEN, core=1, halo=3)),
          lambda l: (neon(l, lit, GREEN, core=0.3, halo=5, power=0.8), neon(l, dim, GREEN, core=0, halo=3, power=0.3), neon(l, rim, GREEN, core=0, halo=5, power=0.4)))

    seam, tone = bricks((ang + np.pi) / (2 * np.pi) * 28, (R - 64) / 4.6 + 20, 1, 1)
    seam = seam * 4.6 * 1.4
    wall = np.maximum(R - 77.8, 64 - R)
    lock, bow, hole = padlock(X - 64, Y + 2.6, 2.4)
    def firewall(l):
        l.add(np.asarray(BRICK)[None, None] * (tone * (0.75 + 0.35 * c.noise(30, 30, 1022)))[..., None], inside(wall)); l.add(HOT, inside(wall) * clip(1 - seam / 1.1) ** 1.3)
        l.add((0.02, 0.01, 0.01), inside(union(lock, bow) - 2.2)); l.add((0.16, 0.06, 0.03), inside(lock)); neon(l, union(np.abs(lock), bow), AMBER, core=0.9, halo=2.4); l.add((1, 0.92, 0.6), inside(hole))
    shell("orbfirewall", union(R - 77.8, union(lock, bow) - 2), ball, firewall, lambda l: (l.add(HOT, inside(wall) * clip(1 - seam / 2) ** 2 * 0.65), neon(l, union(np.abs(lock), bow), AMBER, core=0.3, halo=5, power=0.55)))

    # oko AI: cala kula jest obiektywem
    far = [(np.hypot(u - 64, v + 6), 1.5) for u, v in (spin(d) for d in (60, 180, 300))]
    iris = 0.5 + 0.5 * np.sin(ang * 48 + 2 * np.sin(R * 0.35))
    light = clip(ball * (0.74 + 0.26 * iris * clip((R - 16) / 10) * clip((50 - R) / 6)) + 0.3 * np.exp(-((R - 50) / 2) ** 2) + 0.35 * clip(1 - R / 15) ** 0.6)
    slit = np.where(union(*[r for r, _ in far]) > 10, np.abs(R - 70.6), 99)
    shell("orbaieye", union(R - 75.6, *[r - 8.4 for r, _ in far]), light, lambda l: (l.add(RED, inside(np.abs(R - 65) - 0.8)), neon(l, slit, RED, core=0.6, halo=1.6), [eye(l, r, solid, inside, k) for r, k in far]),
          lambda l: ([l.add(RED, clip(1 - r / 9) ** 2 * 0.9) for r, k in far], neon(l, slit, RED, core=0.2, halo=3, power=0.5)), GREY)

    cloak, face, eyes = hood(X - 64, Y + 3.4, 1.75)
    tops = [(d, box(*spin(d), 61, -11, 67, -5.4, 1.2)) for d in range(0, 360, 8) if 20 < d < 340]
    keys, sel = many(d for _, d in tops), many(d for i, (_, d) in enumerate(tops) if i % 6 in (1, 2, 4))
    line = np.where(cloak > 0.8, rim, 99)
    shell("orbhacker", union(R - 68, cloak - 1, keys - 1), ball * (0.9 + 0.1 * (Y % 5 < 3.4)), lambda l: (neon(l, line, CYAN), l.add((0.16, 0.2, 0.28), inside(keys)), l.add(CYAN, inside(sel)), solid(l, cloak, CLOTH, 0.5, 1.9), neon(l, np.abs(cloak), CYAN, core=0.6, halo=2), l.add((0.01, 0.01, 0.02), inside(face)), neon(l, eyes, CYAN, core=0.9, halo=2.4)),
          lambda l: (neon(l, eyes, CYAN, core=0.4, halo=8, power=0.9), neon(l, line, CYAN, core=0.4, halo=6, power=0.5), neon(l, sel, CYAN, core=0, halo=4, power=0.7)))


# ---------------------------------------------------------------------------
# Czat: okno 0-208, ozdoby tylko do 72 jednostek od rogu (reszta jest rozciagana)
# ---------------------------------------------------------------------------
def chats():
    X, Y, U, V, FAR, NEAR, inside = W.X, W.Y, W.U, W.V, W.FAR, W.NEAR, B.inside
    rect, band, corners, along, neon, make = W.rect, W.band, W.corners, W.along, W.neon, W.make
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    rng = np.random.default_rng(1031)
    many = lambda shapes: np.minimum.reduce(list(shapes))
    edge = np.abs(rect(0, 1))

    # terminal: podwojna linia, linijki kodu przy krawedziach, zacheta w lewym gornym rogu
    code = [(y, rng.uniform(3, 11), rng.random()) for y in range(26, 68, 6)]
    dim, lit = [many(seg(U, V, -5 - n, y, -5, y) for y, n, p in code if (p > 0.5) == on) for on in (False, True)]
    plate = np.minimum(box(X, Y, -13, -13, 19, 7, 1), box(208 - X, 208 - Y, -13, -13, 19, 7, 1))
    sign = np.minimum(prompt(X - 2, Y + 3.4, 3.2), prompt(X - 205, Y - 211, 3.2))
    line = np.where(plate > 0.8, edge, 99)
    thin = np.where(plate > 0.8, np.abs(rect(5, 1)) - 0.3, 99)
    make("terminal", rect(0, 1), lambda l: (neon(l, line, GREEN), l.add(GREEN, inside(thin) * 0.35), l.add(DEEP, inside(dim - 0.9)), neon(l, lit, GREEN, core=0.9, halo=2.4), l.add((0.02, 0.09, 0.04), inside(plate)), neon(l, np.abs(plate), GREEN, core=0.6, halo=2.4), neon(l, sign, GREEN, core=0.9, halo=2)),
         lambda l: (neon(l, line, GREEN, core=0.5, halo=7, power=0.5), neon(l, lit, GREEN, core=0.3, halo=4, power=0.6), neon(l, sign, GREEN, core=0.4, halo=5, power=0.8)))

    # kod binarny
    cells = [(k, side, rng.integers(2), rng.random()) for side in (0, 1) for k in range(12, 68, 9)]
    place = lambda k, side: (U - k, V + 8) if side else (U + 8, V - k)
    dim, lit = [many(digit(*place(k, side), 2.1, b) for k, side, b, p in cells if (p > 0.5) == on) for on in (False, True)]
    big = corners(lambda u, v: digit(u + 5, v + 5, 3.4, 0))
    make("binary", rect(0, 1), lambda l: (neon(l, edge, (0.12, 0.62, 0.28), core=0.7), l.add((0.14, 0.55, 0.26), inside(dim - 0.9)), neon(l, lit, GREEN, core=0.9, halo=3), l.add((0.01, 0.04, 0.02), inside(corners(lambda u, v: box(u, v, -10.6, -12.6, 0.6, 2.6, 2)))), neon(l, big, GREEN, core=1.3, halo=3)),
         lambda l: (neon(l, union(lit, big), GREEN, core=0.3, halo=5, power=0.75), neon(l, edge, GREEN, core=0, halo=5, power=0.4)))

    # zapora: cegly przy rogach, dalej same poziome fugi
    seam, tone = bricks(FAR, NEAR + 90, 14, 5)
    rows = np.abs(((NEAR + 90) / 5 + 0.5) % 1 - 0.5) * 5
    seam, tone = np.where(FAR < 68, seam, rows), np.where(FAR < 68, tone, 0.95)
    wall = band(rect(-10, 1), 15)
    lock, bow, hole = [corners(lambda u, v: padlock(u + 1, v + 0.6, 2.7)[i]) for i in range(3)]
    lock, bow, hole = [np.where(Y < 104, d, np.minimum(*[padlock(s, Y - 206, 2.7)[i] for s in (X + 1, 209 - X)])) for i, d in enumerate((lock, bow, hole))]
    def firewall(l):
        l.add(np.asarray(BRICK)[None, None] * tone[..., None], inside(wall)); l.add(HOT, inside(wall) * clip(1 - seam / 1.1) ** 1.3)
        l.add((0.02, 0.01, 0.01), inside(union(lock, bow) - 2.4)); l.add((0.16, 0.06, 0.03), inside(lock)); neon(l, union(np.abs(lock), bow), AMBER, core=0.9, halo=2.4); l.add((1, 0.92, 0.6), inside(hole))
    make("firewall", rect(3), firewall, lambda l: (l.add(HOT, inside(wall) * clip(1 - seam / 2) ** 2 * 0.5), neon(l, union(np.abs(lock), bow), AMBER, core=0.3, halo=5, power=0.5)), body=rect(-10, 1))

    # oko AI
    far = corners(lambda u, v: np.hypot(u - 0.5, v - 0.5))
    cut = along(lambda s, t: np.maximum(np.abs(t + 1) - 1, np.abs(s) - 15), (42,))
    make("aieye", rect(2, 1), lambda l: (l.solid(band(rect(-5, 3), 9), GREY, 0.28, 1.2, 1.4), neon(l, cut, RED, core=0.3, halo=2.4), eye(l, far, solid, inside, 2.7)),
         lambda l: (l.add(RED, clip(1 - far / 16) ** 2 * 0.9), neon(l, cut, RED, core=0, halo=6, power=0.8)), body=rect(-5, 3))

    # haker: kaptury u gory, klawisze przy dolnych rogach i po bokach
    parts = [hood(s, Y + 1, 2.15) for s in (X - 1, 207 - X)]
    cloak, face, eyes = [np.minimum(*[p[i] for p in parts]) for i in range(3)]
    keys_ = [(i, np.where(Y > 104, W.box(U, V, k, -9, k + 6, -3, 1), 99)) for i, k in enumerate(range(2, 66, 8))] + [(i + 1, np.where(Y > 104, W.box(V, U, k, -9, k + 6, -3, 1), 99)) for i, k in enumerate(range(2, 66, 8))]
    keys, sel = many(d for _, d in keys_), many(d for i, d in keys_ if i % 4 == 1)
    line = np.where(cloak > 1, edge, 99)
    make("hacker", rect(0, 1), lambda l: (neon(l, line, CYAN), l.add((0.16, 0.2, 0.28), inside(keys)), l.add(CYAN, inside(sel)), solid(l, cloak, CLOTH, 0.5, 1.9), neon(l, np.abs(cloak), CYAN, core=0.6, halo=2), l.add((0.01, 0.01, 0.02), inside(face)), neon(l, eyes, CYAN, core=1.1, halo=2.6)),
         lambda l: (neon(l, eyes, CYAN, core=0.4, halo=8, power=0.9), neon(l, line, CYAN, core=0.5, halo=7, power=0.5), neon(l, sel, CYAN, core=0, halo=4, power=0.7)))


def draw(part): part()


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool: list(pool.map(draw, (bars, sides, orbs, chats)))
