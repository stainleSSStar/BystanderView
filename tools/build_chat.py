"""Rysuje ramki okna czatu, jego zakladek i pola pisania.

    pip install pillow numpy
    python tools/build_chat.py

    chat_*_b  ksztalt tla, bialy: kolor i krycie nadaje gra
    chat_*_r  cien, ramka i ozdoby
    chat_*_g  swiatla (dodawane do obrazu), tylko style z glow w Chat.lua

Tekstura 128x128 to dziewiec pol: narozniki maja po 48 pikseli i nie sa rozciagane, srodkowy pas
(48-80) jest rozciagany, wiec musi byc jednolity wzdluz krawedzi. Rysujemy w jednostkach 256x256:
okno zajmuje 0-208, po 24 jednostki z kazdej strony zostaja na cien i ozdoby, ktore moga siegac
najwyzej 72 jednostek od naroznika.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_side as B
from build_forge import DARK, INK, PALE, YELLOW, mirror
from build_neon import AMBER, CYAN, LIME, PINK, RED, VIOLET, rgb, tube

clip, BLACK, WHITE, GOLD, STEEL, BONE, IRON = B.clip, B.BLACK, B.WHITE, B.GOLD, B.STEEL, B.BONE, B.IRON
box, disc, gem, seg, spike, leaf, union, inside = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside
c = B.Canvas(256, 256, 208, 208, 2)
X, Y = c.X, c.Y
U, V = np.minimum(X, 208 - X), np.minimum(Y, 208 - Y)           # odleglosc od najblizszych krawedzi


def rect(m=0.0, r=0.0): return box(X, Y, m, m, 208 - m, 208 - m, r)


def cut(m, k):
    """Prostokat ze scietymi naroznikami."""
    return np.maximum(rect(m), (k + m * 0.6 - (U - m) - (V - m) + 0) / np.sqrt(2) + m * 0.3)


def corners(shape):
    """Ozdoba dla lewego gornego rogu powtorzona w czterech."""
    return shape(U, V)


def make(key, back, trim, glow=None, shadow=0.75, spread=13, body=None):
    """back, body: ksztalt tla i calosci (cien). trim(l), glow(l): rysuja ramke i swiatla."""
    body = back if body is None else body
    c.layer().add(WHITE, inside(back, 1.2)).write(f"chat_{key}_b", 2)
    l = c.layer()
    # cien tylko na zewnatrz okna, inaczej przyciemnialby tlo, ktore gracz ustawil na przezroczyste
    l.add(BLACK, clip(1 - np.maximum(body, 0) / spread) ** 2 * shadow * (1 - inside(back + 1, 1.5)))
    trim(l)
    l.write(f"chat_{key}_r", 2)
    if glow:
        l = c.layer(); glow(l); l.write(f"chat_{key}_g", 2)


def band(shape, thick):
    """Ramka: od zewnetrznego ksztaltu thick jednostek do srodka."""
    return np.maximum(shape, -shape - thick)


def neon(l, d, col, **k): tube(l, inside, d, col, **{"core": 0.9, "halo": 4, **k})


def main():
    # proste
    make("clean", rect(0, 1), lambda l: l.add((0.03, 0.03, 0.04), inside(band(rect(0, 1), 2.2))), shadow=0, spread=1)
    make("soft", rect(0, 9), lambda l: l.add(WHITE, inside(band(rect(0, 9), 1.2), 1.5) * 0.14), shadow=0.85, spread=22)
    side = np.maximum(np.abs(X - 3) - 3, np.abs(Y - 104) - 104)
    make("line", rect(), lambda l: l.solid(side, (0.95, 0.3, 0.25), 0.6, 1.1, 0.6), shadow=0.35, spread=10)

    def glass(l):
        d = rect(0, 12)
        l.add(WHITE, inside(d + 3) * clip(1 - (Y - 3) / 34) ** 1.6 * 0.24)
        l.add((0.75, 0.85, 1), inside(band(d, 2.6)) * (0.35 + 0.5 * c.bevel(d)))
        l.add(WHITE, inside(np.maximum(np.abs(Y - 5.5) - 0.8, np.abs(X - 104) - 94)) * 0.35)
    make("glass", rect(0, 12), glass, shadow=0.6, spread=16)

    # metal i kamien
    def gold(l):
        d = rect(-3, 5)
        l.solid(band(d, 7), GOLD, 0.35, 1.15, 1.3); l.add((0.25, 0.14, 0.03), inside(np.abs(rect(0.6, 3)) - 0.7) * 0.8)
        l.solid(corners(lambda u, v: gem(u, v, 2, 2, 15, 15)), GOLD, 0.35, 1.15, 1.3)
        l.solid(corners(lambda u, v: gem(u, v, 2, 2, 8, 8)), (0.85, 0.12, 0.15), 0.45, 1.25, 1)
        for a, b in (((18, 0), (44, 0)), ((0, 18), (0, 44))):
            l.solid(corners(lambda u, v: leaf(u, v, *a, b[0] - a[0], b[1] - a[1], 5)), GOLD, 0.4, 1.2, 1)
    make("gold", rect(0, 3), gold, body=rect(-3, 5))

    def steel(l):
        l.solid(band(rect(-3, 2), 8), (0.62, 0.66, 0.74), 0.3, 1.15, 1.3)
        plate = corners(lambda u, v: np.minimum(box(u, v, -6, -6, 26, 7, 2), box(u, v, -6, -6, 7, 26, 2)))
        l.solid(plate, (0.8, 0.84, 0.92), 0.35, 1.12, 1.4)
        for x, y in ((0.5, 0.5), (19, 0.5), (0.5, 19)): l.solid(corners(lambda u, v: disc(u, v, x, y, 2.9)), (0.95, 0.97, 1), 0.4, 1.1, 0.9)
    make("steel", rect(0, 1), steel, body=rect(-4, 2))

    def royal(l):
        l.solid(band(rect(-4, 3), 10), (0.36, 0.1, 0.5), 0.35, 1.2, 1.3)
        for m in (-4, 4): l.solid(band(rect(m, 3), 2.2), GOLD, 0.4, 1.2, 0.8)
        l.solid(corners(lambda u, v: disc(u, v, 1, 1, 12)), GOLD, 0.35, 1.15, 1.3)
        l.solid(corners(lambda u, v: disc(u, v, 1, 1, 7.4)), (0.2, 0.4, 0.95), 0.4, 1.3, 0.8, 0.4)
        l.add(WHITE, inside(disc(X, Y, -1.5, -2, 2), 1.5) * 0.9)
        for s in ((13, 0, 18, -7), (13, 0, 20, 0), (0, 13, -7, 18), (0, 13, 0, 20)): l.solid(corners(lambda u, v: leaf(u, v, *s, 4)), GOLD, 0.4, 1.2, 1)
    make("royal", rect(2, 2), royal, body=rect(-4, 3))

    def wood(l):
        d = band(rect(-6, 3), 13)
        tone = np.array((0.55, 0.34, 0.18))[None, None] * np.where(V < U, 0.78 + 0.22 * np.sin(V * 2.1), 0.78 + 0.22 * np.sin(U * 2.1))[..., None]
        l.solid(d, tone, 0.35, 1.15, 1.4)
        l.add(BLACK, inside(np.abs(U - V) / 1.4 - 0.5) * inside(d) * 0.7)
        for x, y in ((9, 0), (0, 9)): l.solid(corners(lambda u, v: disc(u, v, x, y, 2.4)), (0.75, 0.75, 0.8), 0.35, 1.1, 0.8)
    make("wood", rect(4, 1), wood, body=rect(-6, 3))

    def stone(l):
        d = band(rect(-5, 2), 12)
        l.solid(d, (0.6, 0.6, 0.65), 0.35, 1.1, 1.4)
        for k in (24, 48): l.add(BLACK, inside(np.minimum(np.maximum(np.abs(U - k) - 0.8, V - 7), np.maximum(np.abs(V - k) - 0.8, U - 7))) * inside(d) * 0.65)
        l.solid(corners(lambda u, v: box(u, v, -9, -9, 13, 13, 2)), (0.7, 0.7, 0.76), 0.35, 1.12, 1.4)
        for a in (((-4, 8), (2, -4), (8, 8)), ((-2, 3), (6, 3))):
            for p, q in zip(a, a[1:]): l.add((0.12, 0.12, 0.15), inside(corners(lambda u, v: seg(u, v, *p, *q, 1))) * 0.9)
    make("stone", rect(3), stone, body=rect(-6, 2))

    def parchment(l):
        d = rect(0, 2)
        l.add((0.36, 0.22, 0.1), inside(band(d, 5), 3) * 0.75)
        l.add((0.3, 0.17, 0.07), clip(1 + d / 26) ** 2 * inside(d) * 0.5)
        rod = np.minimum(np.maximum(np.abs(Y + 5) - 5.5, np.abs(X - 104) - 112), np.maximum(np.abs(Y - 213) - 5.5, np.abs(X - 104) - 112))
        l.solid(rod, (0.62, 0.42, 0.22), 0.35, 1.15, 1.2)
        l.solid(np.minimum(np.maximum(np.abs(np.abs(X - 104) - 115) - 4, np.abs(Y + 5) - 8.5), np.maximum(np.abs(np.abs(X - 104) - 115) - 4, np.abs(Y - 213) - 8.5)), GOLD, 0.4, 1.2, 1)
    make("parchment", rect(0, 2), parchment, body=rect(-3, 2))

    # zywioly
    def ice(l):
        l.solid(band(rect(-2, 2), 6), (0.7, 0.88, 1), 0.45, 1.2, 1)
        for a in ((2, 2, -15, -15, 7), (13, 0, 7, -15, 5), (0, 13, -15, 7, 5), (27, 0, 4, -9, 4), (0, 27, -9, 4, 4)): l.solid(corners(lambda u, v: spike(u, v, *a)), (0.75, 0.92, 1), 0.45, 1.2, 1)
        for a in ((8, 4, 5, 15, 3), (17, 4, 2, 10, 2.6)): l.solid(np.where(Y < 104, spike(U, V, *a), 99), (0.85, 0.95, 1), 0.5, 1.2, 0.8)
    make("ice", rect(0, 2), ice, lambda l: l.add((0.5, 0.8, 1), clip(1 - np.abs(rect(0, 2)) / 6) ** 2 * 0.5), body=rect(-3, 2))

    def fire(l):
        l.solid(band(rect(-2, 2), 6), (0.42, 0.14, 0.07), 0.3, 1.1, 1.1)
        for a in ((3, 3, -14, -17, 7), (14, 1, -2, -18, 6), (1, 14, -17, -9, 6), (27, 1, -3, -13, 5), (1, 28, -13, -9, 5), (39, 1, -2, -8, 3.6)):
            d = corners(lambda u, v: leaf(u, v, *a)); hot = clip(-d / 3.6)
            l.add((0.35, 0.05, 0), inside(d - 1.2)); l.add(rgb(1 + 0 * X, 0.28 + 0.62 * hot, 0.04 + 0.45 * hot ** 2), inside(d))
    make("fire", rect(0, 2), fire, lambda l: l.add((1, 0.45, 0.08), clip(1 - np.abs(rect(0, 2)) / 9) ** 2 * 0.8), body=rect(-3, 2))

    def vine(l):
        wav = 2.4 * np.sin(np.where(V < U, U, V) * np.pi / 18) * clip((60 - np.maximum(U, V)) / 12)
        d = np.abs(np.minimum(U, V) + wav) - 2.2
        l.solid(np.maximum(d, rect(-6)), (0.46, 0.31, 0.16), 0.35, 1.15, 1)
        for a in ((16, 0, 9, -11, 5), (30, 2, 11, 9, 4.6), (44, 0, 9, -9, 4), (0, 16, -11, 9, 5), (2, 30, 9, 11, 4.6), (0, 44, -9, 9, 4)): l.solid(corners(lambda u, v: leaf(u, v, *a)), (0.3, 0.72, 0.22), 0.4, 1.15, 0.9)
        for t in np.radians(range(0, 360, 72)): l.solid(corners(lambda u, v: disc(u, v, 1 + 6 * np.cos(t), 1 + 6 * np.sin(t), 5)), (1, 0.5, 0.72), 0.55, 1.15, 0.9)
        l.solid(corners(lambda u, v: disc(u, v, 1, 1, 3.8)), (1, 0.85, 0.3), 0.5, 1.2, 0.8)
    make("vine", rect(), vine, body=rect(-2))

    def drip_shape(seed):
        r, out = np.random.default_rng(seed), []
        for x in (6, 17, 27, 40, 52, 63): out.append(union(seg(U, Y, x, 210, x, 210 + r.uniform(3, 10), 1.9), disc(U, Y, x, 211 + r.uniform(3, 9), 2.6)))
        return union(*out)
    def wet(col, seed):
        d, drops = band(rect(-3, 9), 6), drip_shape(seed)
        return union(d, drops), lambda l: (l.solid(union(d, drops), col, 0.35, 1.15, 1.1), l.add(WHITE, inside(np.maximum(np.abs(V + 0.6) - 0.6, np.abs(U - 26) - 14)) * (Y < 104) * 0.55))
    d, draw = wet((0.42, 0.9, 0.16), 32)
    bubbles = union(*[disc(U, Y, x, y, r) for x, y, r in ((12, -12, 3.6), (21, -17, 2), (36, -10, 2.6), (50, -14, 1.8))])
    make("toxic", rect(0, 7), lambda l: (draw(l), l.solid(bubbles, (0.5, 0.95, 0.25), 0.5, 1.2, 0.8, 0.3)), lambda l: l.add((0.5, 1, 0.2), clip(1 - np.abs(d) / 6) ** 2 * 0.6), body=rect(-3, 9))
    d2, draw2 = wet((0.72, 0.03, 0.05), 33)
    splat = union(*[corners(lambda u, v: disc(u, v, x, y, r)) for x, y, r in ((-4, -4, 7), (-14, 3, 3), (4, -14, 2.6), (-13, -13, 2.2), (15, -11, 1.8))])
    make("blood", rect(0, 7), lambda l: (draw2(l), l.solid(splat, (0.72, 0.03, 0.05), 0.35, 1.15, 1)), body=rect(-3, 9))

    # bestie
    def bone(l):
        for d in (np.maximum(np.abs(V) - 3.6, 14 - U), np.maximum(np.abs(U) - 3.6, 14 - V)): l.solid(d, BONE, 0.35, 1.1, 1.2)
        for x, y in ((17, -4), (17, 4), (-4, 17), (4, 17)): l.solid(corners(lambda u, v: disc(u, v, x, y, 4.4)), BONE, 0.35, 1.1, 1.2)
        skull = lambda u, v: union(disc(u, v, 0, -3, 10.5), box(u, v, -5.5, 2, 5.5, 12, 2))
        l.solid(corners(skull), BONE, 0.4, 1.08, 1.3)
        l.add((0.1, 0.04, 0.04), inside(corners(lambda u, v: union(disc(u, v, -4, -3, 2.9), disc(u, v, 4, -3, 2.9), gem(u, v, 0, 3, 1.6, 2.4), seg(u, v, -2, 8, -2, 12, 0.4), seg(u, v, 2, 8, 2, 12, 0.4)))))
    make("bone", rect(0, 1), bone, body=rect(-3, 1))

    def dragon(l):
        l.solid(band(rect(-4, 3), 9), (0.5, 0.17, 0.12), 0.3, 1.15, 1.3)
        for k in (30, 42, 54): l.solid(union(spike(U, V, k, -3, -3, -9, 4.4), spike(U, V, -3, k, -9, -3, 4.4)), (0.62, 0.24, 0.15), 0.35, 1.15, 1)
        for flip in (0, 1):
            for off, size in ((0, 1), (9, 0.8)):
                claw = lambda u, v: union(*[np.hypot((v if flip else u) - (off - 8 + 26 * t * size), (u if flip else v) - (-10 + 28 * t * size + 7 * np.sin(t * 3))) - 5.6 * size * (1 - t) ** 0.8 - 0.3 for t in np.linspace(0, 1, 14)])
                if off or not flip: l.solid(corners(claw), BONE, 0.35, 1.1, 1.1)
    make("dragon", rect(0, 2), dragon, body=rect(-5, 3))

    def void(l):
        l.solid(band(rect(-2, 4), 6), (0.4, 0.22, 0.58), 0.25, 1.2, 1.1)
        for x0, y0, dx, dy, k in ((8, 0, 6, -16, 4), (22, 0, -3, -15, -4), (36, 0, 5, -11, 3)):
            for swap in (0, 1):
                a, b = (V, U) if swap else (U, V)
                pts = [(x0 + dx * t + k * np.sin(t * 5), y0 + dy * t) for t in np.linspace(0, 1, 9)]
                l.solid(union(*[seg(a, b, *p, *q) - 3.4 * (1 - i / 8.4) for i, (p, q) in enumerate(zip(pts, pts[1:]))]), (0.38, 0.2, 0.55), 0.25, 1.2, 0.9)
        l.solid(corners(lambda u, v: disc(u, v, 0, 0, 10)), (0.5, 0.3, 0.72), 0.3, 1.2, 1.2)
        l.add((0.06, 0.02, 0.09), inside(corners(lambda u, v: disc(u, v, 0, 0, 7)))); l.add((0.9, 0.35, 1), inside(corners(lambda u, v: disc(u, v, 0, 0, 5)))); l.add(BLACK, inside(corners(lambda u, v: gem(u, v, 0, 0, 1.6, 5.4))))
    make("void", rect(0, 3), void, lambda l: (l.add((0.85, 0.3, 1), clip(1 - np.maximum(corners(lambda u, v: disc(u, v, 0, 0, 4)), 0) / 12) ** 2 * 0.9), l.add((0.55, 0.2, 1), clip(1 - np.abs(rect(0, 3)) / 7) ** 2 * 0.5)), body=rect(-3, 4))

    # neony
    pink, cyan_ = np.abs(rect(-1, 5)), np.abs(rect(5, 3))
    make("neon", rect(0, 5), lambda l: (neon(l, pink, PINK, core=1.1), neon(l, np.where((U < 46) | (V < 46), cyan_, 99), CYAN, core=0.8)), lambda l: neon(l, pink, PINK, core=1.2, halo=8), body=rect(-2, 5))

    chop = cut(0, 22)
    def cyber(l):
        l.add((0.98, 0.85, 0.1), inside(band(chop, 2.4)))
        l.add((0.98, 0.85, 0.1), inside(np.maximum(band(chop, 7), np.maximum(np.minimum(U, V) - 99, np.maximum(U, V) - 50))) * 0.95)
        stripe = (np.abs((U - V) % 8 - 4) < 2) & (U + V > 34)
        l.add((0.08, 0.08, 0.09), inside(np.maximum(band(chop, 6), np.maximum(U, V) - 48) + 1) * stripe)
        l.add(CYAN, inside(np.maximum(np.abs(np.minimum(U, V) - 11) - 0.7, np.maximum(np.abs(np.maximum(U, V) - 36) - 18, 0))) * 0.9)
    make("cyber", chop, cyber, lambda l: l.add(CYAN, clip(1 - np.abs(np.maximum(np.abs(np.minimum(U, V) - 11), np.abs(np.maximum(U, V) - 36) - 18)) / 4) ** 2 * 0.7))

    chop2 = cut(0, 14)
    lines = union(np.abs(chop2), corners(lambda u, v: np.abs(disc(u, v, -6, -6, 8))), corners(lambda u, v: disc(u, v, -6, -6, 2)))
    inner = np.where(np.maximum(U, V) < 62, np.abs(cut(7, 12)), 99)
    make("tron", chop2, lambda l: (neon(l, lines, (0.35, 0.95, 1), core=1), neon(l, inner, (0.35, 0.95, 1), core=0.5, halo=2)), lambda l: neon(l, lines, (0.45, 0.95, 1), core=1.2, halo=9, power=0.7))

    brackets = np.maximum(np.abs(rect(-2)) - 1.5, np.maximum(U, V) - 38)
    ticks = np.minimum(np.maximum(np.maximum(np.abs(U % 8 - 4) - 0.5, np.abs(V + 6) - 2), U - 40), np.maximum(np.maximum(np.abs(V % 8 - 4) - 0.5, np.abs(U + 6) - 2), V - 40))
    make("holo", rect(), lambda l: (l.add(CYAN, inside(rect()) * 0.07), l.add(CYAN, inside(np.abs(rect()) - 0.3) * 0.4), l.add((0.7, 0.98, 1), inside(brackets)), l.add(CYAN, inside(ticks) * 0.8)),
         lambda l: neon(l, brackets, CYAN, core=0, halo=8, power=0.8), shadow=0.25, spread=8)

    traces, pads = [np.abs(rect(-1, 2))], []
    for pts in (((8, 5), (30, 5), (37, 12), (56, 12)), ((5, 8), (5, 26), (12, 33), (12, 54)), ((14, 9), (24, 9), (31, 16), (44, 16)), ((9, 14), (9, 22), (17, 30), (17, 42))):
        traces += [corners(lambda u, v: seg(u, v, *p, *q)) for p, q in zip(pts, pts[1:])]; pads += [corners(lambda u, v: disc(u, v, *pts[-1], 2.6))]
    make("circuit", rect(0, 2), lambda l: (neon(l, union(*traces), LIME, core=0.8, halo=2.4), l.solid(union(*pads), GOLD, 0.5, 1.2, 0.8), l.solid(corners(lambda u, v: box(u, v, -6, -6, 8, 8, 1)), (0.12, 0.3, 0.18), 0.5, 1.2, 1), l.add(LIME, inside(corners(lambda u, v: np.abs(box(u, v, -2, -2, 4, 4)) - 0.6)))),
         lambda l: neon(l, union(*traces), LIME, core=0.9, halo=5, power=0.7))

    edge = np.abs(rect(-1, 2))
    stripes = (np.abs((np.hypot(U - 0, V - 0)) % 7 - 3.5) > 1.2)
    sun = corners(lambda u, v: disc(u, v, 2, 2, 22))
    hot = rgb(1 + 0 * X, 0.3 + 0.55 * clip(1 - np.hypot(U, V) / 24), 0.6 - 0.4 * clip(1 - np.hypot(U, V) / 24))
    make("retro", rect(0, 2), lambda l: (l.add(hot, inside(np.maximum(sun, -rect(3))) * stripes), neon(l, edge, PINK, core=1), neon(l, np.where(np.maximum(U, V) < 60, np.abs(rect(6)), 99), CYAN, core=0.6, halo=2.5)),
         lambda l: neon(l, edge, PINK, core=1.1, halo=8, power=0.8), body=rect(-2, 2))

    def rune(l):
        l.solid(band(rect(-4, 3), 10), (0.3, 0.33, 0.42), 0.35, 1.2, 1.3)
        l.solid(corners(lambda u, v: gem(u, v, 1, 1, 17, 17)), (0.38, 0.42, 0.54), 0.35, 1.2, 1.3)
        l.add((0.55, 0.85, 1), inside(glyphs))
    marks = [((1, -7), (1, 9)), ((1, -5), (6, 0)), ((1, 1), (-4, 5))]
    glyphs = union(*[corners(lambda u, v: seg(u, v, *p, *q, 0.8)) for p, q in marks])
    for k, g in ((26, (((-3, -3), (-3, 3)), ((-3, 0), (3, -3)), ((-3, 0), (3, 3)))), (40, (((-3, -3), (3, 3)), ((3, -3), (-3, 3)))), (54, (((0, -3), (0, 3)), ((-3, -1), (3, -1))))):
        for p, q in g: glyphs = union(glyphs, seg(U, V, k + p[0], 1 + p[1], k + q[0], 1 + q[1], 0.5), seg(V, U, k + p[0], 1 + p[1], k + q[0], 1 + q[1], 0.5))
    make("rune", rect(3, 1), rune, lambda l: neon(l, glyphs, (0.4, 0.75, 1), core=0.4, halo=5, power=0.9), body=rect(-4, 3))


FAR = np.maximum(U, V)                                          # polozenie wzdluz krawedzi, liczone od rogu
NEAR = np.minimum(U, V)                                         # w poprzek krawedzi


def along(shape, spots):
    """Ozdoba shape(wzdluz, w poprzek) powtorzona na obu krawedziach kazdego rogu."""
    return union(*[shape(a - k, b) for k in spots for a, b in ((U, V), (V, U))])


def metal():
    """Wersja 1.7.0: zlote i stalowe."""
    def laurel(l):
        l.solid(band(rect(-2, 4), 5), GOLD, 0.35, 1.15, 1)
        for k in range(12, 64, 9):
            for s in (-1, 1): l.solid(along(lambda a, b: leaf(a, b, 0, 0, 9, s * 7, 3.4), [k]), PALE, 0.3, 1.15, 0.9)
        l.solid(corners(lambda u, v: disc(u, v, 1, 1, 9)), GOLD, 0.35, 1.2, 1.3); l.solid(corners(lambda u, v: disc(u, v, 1, 1, 5.4)), (0.08, 0.6, 0.26), 0.4, 1.35, 0.9)
    make("laurel", rect(0, 3), laurel, body=rect(-3, 4))

    def filigree(l):
        for m in (-3, 5): l.solid(band(rect(m, 4), 1.8), GOLD, 0.45, 1.2, 0.6)
        for k, y, rad in ((20, -7, 5), (30, 6, 5), (42, -6, 4.2), (52, 6, 4.2), (62, -5, 3)): l.solid(along(lambda a, b: np.abs(np.hypot(a, b - y) - rad) - 0.9, [k]), GOLD, 0.4, 1.25, 0.6)
        for k, y in ((25, -12), (36, 11), (47, -11), (57, 10)): l.solid(along(lambda a, b: np.hypot(a, b - y) - 1.9, [k]), (1, 0.97, 0.9), 0.55, 1.1, 0.6)
        for q in (13, 8): l.solid(corners(lambda u, v: np.abs(disc(u, v, 2, 2, q)) - 1.1), GOLD, 0.4, 1.25, 0.7)
        l.solid(corners(lambda u, v: disc(u, v, 2, 2, 5)), (1, 0.97, 0.9), 0.5, 1.12, 0.9)
    make("filigree", rect(0, 3), filigree, body=rect(-3, 4))

    # czarne zloto: laka, podwojna linia i wachlarze w rogach
    fan = corners(lambda u, v: np.minimum.reduce([np.abs(np.hypot(u + 4, v + 4) - k) - 0.7 for k in (12, 19, 26, 33)] + [np.maximum(seg(u, v, -4, -4, -4 + 33 * np.cos(t), -4 + 33 * np.sin(t), 0.45), 12 - np.hypot(u + 4, v + 4)) for t in np.radians((15, 30, 45, 60, 75))]))
    plate = union(band(rect(-6, 0), 12), np.maximum(rect(-6), corners(lambda u, v: np.hypot(u + 4, v + 4) - 35)))
    lines = union(np.abs(rect(-3.4)) - 0.8, np.maximum(np.abs(rect(3)) - 0.6, 31 - corners(lambda u, v: np.hypot(u + 4, v + 4))), np.maximum(fan, rect(-4)))
    make("goldink", rect(0), lambda l: (l.solid(plate, INK, 0.7, 1.7, 1.2), l.solid(lines, GOLD, 0.5, 1.2, 0.5)), body=rect(-6))

    def sun(l):
        l.solid(band(rect(-2, 3), 6), GOLD, 0.35, 1.15, 1.1)
        for i, t in enumerate(np.radians(np.arange(0, 360, 24))): l.solid(corners(lambda u, v: leaf(u, v, 1 + 9 * np.cos(t), 1 + 9 * np.sin(t), (13, 9)[i % 2] * np.cos(t), (13, 9)[i % 2] * np.sin(t), 2.6)), GOLD, 0.35, 1.2, 0.8)
        l.solid(corners(lambda u, v: disc(u, v, 1, 1, 11)), GOLD, 0.35, 1.2, 1.3); l.solid(corners(lambda u, v: disc(u, v, 1, 1, 7.4)), (1, 0.45, 0.06), 0.5, 1.3, 1)
        for k in (30, 44, 58): l.solid(along(lambda a, b: gem(a, b, 0, 0, 5, 3.4), [k]), PALE, 0.4, 1.15, 0.8)
    make("sun", rect(0, 3), sun, lambda l: l.add((1, 0.6, 0.12), clip(1 - np.maximum(corners(lambda u, v: disc(u, v, 1, 1, 6)), 0) / 15) ** 2 * 0.8), body=rect(-3, 3))

    def armor(l):
        d = band(rect(-6, 2), 13)
        step = np.where(FAR < 68, (FAR % 17) / 17, 1)
        l.solid(d, np.asarray(STEEL)[None, None] * (0.6 + 0.45 * step)[..., None], 0.28, 1.15, 1.4); l.add(BLACK, inside(d) * clip(1 - step / 0.06) * (FAR < 68) * 0.85)
        l.solid(corners(lambda u, v: np.maximum(np.maximum(-10 - u, -10 - v), (u + v - 26) / 1.41)), STEEL, 0.28, 1.15, 1.6)
        l.solid(corners(lambda u, v: np.maximum(np.maximum(-4 - u, -4 - v), (u + v - 12) / 1.41)), DARK, 0.4, 1.4, 1)
        l.solid(along(lambda a, b: np.hypot(a, b) - 2.1, (30, 47, 64)), (0.95, 0.97, 1), 0.4, 1.15, 0.8)
    make("plate", rect(3), armor, body=rect(-6, 2))

    def thorns(l):
        for k, h in ((14, 15), (26, 12), (37, 10), (47, 8), (56, 6)): l.solid(along(lambda a, b: spike(a, b, 0, -2, 0, -h, 4.4), [k]), (0.72, 0.75, 0.82), 0.22, 1.2, 1)
        l.solid(corners(lambda u, v: spike(u, v, 4, 4, -23, -23, 9)), (0.8, 0.83, 0.9), 0.22, 1.2, 1.4)
        l.solid(band(rect(-3, 1), 8), (0.52, 0.55, 0.62), 0.25, 1.2, 1.3)
        l.solid(along(lambda a, b: np.hypot(a, b - 1) - 1.8, (8, 20, 32, 44)), (0.95, 0.97, 1), 0.4, 1.15, 0.7)
    make("spike", rect(0, 1), thorns, body=rect(-3, 1))

    slits = along(lambda a, b: np.maximum(np.abs(b + 1) - 1.1, np.abs(a) - 9), (28, 52))
    hull = np.minimum(band(rect(-5, 1), 11), np.maximum(rect(-9, 1), np.maximum(NEAR - 9, FAR - 62 - NEAR * 0.6)))
    make("darksteel", rect(2), lambda l: (l.solid(hull, np.asarray(DARK) * 0.9, 0.3, 1.5, 1.5), l.solid(corners(lambda u, v: gem(u, v, 1, 1, 12, 12)), (0.42, 0.44, 0.5), 0.3, 1.3, 1.3), neon(l, slits, (1, 0.28, 0.06), core=0.3, halo=2.4)),
         lambda l: neon(l, slits, (1, 0.25, 0.05), core=0, halo=8, power=0.8), body=rect(-6, 1))

    def chrome(l):
        d = band(rect(-7, 16), 13)
        l.add(BLACK, inside(d - 1)); l.add(mirror(clip(-rect(-7, 16) / 13)), inside(d)); l.add(BLACK, inside(np.abs(d) - 0.4, 1) * 0.5)
        l.add(WHITE, inside(d) * clip(1 - np.abs(U - V + 6) / 9) * (X < 104) * (Y < 104) * 0.7)
    make("chrome", rect(3, 10), chrome, body=rect(-7, 16))

    # lancuch: ogniwa przy rogach, dalej sztaba
    m = 13.0
    a0, a1 = (FAR % m) - m / 2, ((FAR + m / 2) % m) - m / 2
    link = np.maximum(np.abs(np.hypot(np.maximum(np.abs(a0) - 3, 0), NEAR) - 4.6) - 1.6, np.maximum(FAR - 65, 11 - FAR))
    joint = np.maximum(np.hypot(np.maximum(np.abs(a1) - 3.8, 0), NEAR) - 1.9, np.maximum(FAR - 65, 11 - FAR))
    def chain(l):
        l.solid(np.maximum(np.abs(rect()) - 3, 63 - FAR), (0.55, 0.58, 0.65), 0.25, 1.2, 1.1); l.solid(along(lambda a, b: box(a, b, -4, -7, 4, 7, 2), [66]), DARK, 0.3, 1.6, 1.2)
        l.solid(link, (0.7, 0.73, 0.8), 0.22, 1.2, 0.8); l.solid(joint, (0.88, 0.9, 0.96), 0.25, 1.2, 0.8)
        l.solid(corners(lambda u, v: disc(u, v, 0, 0, 13)), DARK, 0.3, 1.6, 1.4); l.solid(corners(lambda u, v: np.abs(disc(u, v, 0, 0, 7)) - 2.2), (0.8, 0.83, 0.9), 0.25, 1.2, 1)
    make("chain", rect(), chain)


def wired():
    """Wersja 1.7.0: cyberpunkowe i zywioly."""
    RD = (0.94, 0.08, 0.11)

    slab = np.maximum(rect(), (30 - X - (208 - Y)) / 1.41)                              # sciety lewy dolny rog
    slab = np.maximum(slab, (30 - (208 - X) - Y) / 1.41)
    edge = np.abs(slab) - 1.3
    tag = box(X, Y, -14, 6, 2, 62)
    sign = union(*[seg(X, Y, *p, 1) for p in ((-11, 14, -1, 14), (-6, 10, -6, 30), (-11, 21, -1, 21), (-11, 37, -1, 37), (-6, 33, -6, 45), (-6, 45, -11, 56), (-6, 45, -1, 56))])
    dash = union(box(X, Y, 8, -7, 48, -3.6), box(X, Y, 52, -7, 57, -3.6), box(X, Y, 151, 211.6, 200, 215), box(X, Y, 142, 211.6, 147, 215))
    make("samurai", slab, lambda l: (l.add(RD, inside(union(edge, tag, dash))), l.add((0.05, 0.02, 0.03), inside(sign)), l.add(WHITE, inside(box(X, Y, -14, 64, 2, 66)))),
         lambda l: l.add((1, 0.08, 0.1), clip(1 - np.abs(slab) / 8) ** 2 * 0.45), body=union(slab, tag))

    chop = cut(-4, 18)
    tape = np.maximum(band(chop, 11), FAR - 62 - NEAR)
    make("hazard", cut(0, 16), lambda l: (l.add((0.07, 0.07, 0.08), inside(band(chop, 9))), l.add(YELLOW, inside(union(band(chop, 1.8), np.abs(chop + 9) - 0.7, tape))), l.add((0.05, 0.05, 0.06), inside(tape + 1.6) * (np.abs((U - V) % 14 - 7) < 3.5))), body=chop)

    # nocne miasto: na gorze wiezowce, wokol neon
    rng = np.random.default_rng(841)
    tall = np.append(rng.uniform(5, 19, 12), 4)
    col = clip(np.where(U < 70, U / 6, 12), 0, 12).astype(int)
    town = np.maximum(np.maximum(-Y - tall[col], Y), -U)
    lit = ((np.floor(U / 2) * 7 + np.floor(Y / 2.6) * 13) % 5 < 2) & (U % 2 < 1.1) & (Y % 2.6 < 1.5) & (U < 70)
    top, low = np.where(Y < 104, np.abs(rect(0, 2)), 99), np.where(Y >= 104, np.abs(rect(0, 2)), 99)
    fade = clip((Y - 50) / 108)[..., None]
    mix = np.asarray(PINK)[None, None] * (1 - fade) + np.asarray(CYAN)[None, None] * fade
    make("city", rect(0, 2), lambda l: (l.add((0.08, 0.06, 0.15), inside(town)), l.add(np.where((col % 3 == 0)[..., None], np.array(CYAN), np.array(AMBER)), inside(town + 1) * lit), l.add(mix, clip(1 - np.abs(rect(0, 2)) / 5) ** 2 * 0.7), l.add(WHITE, inside(np.abs(rect(0, 2)) - 0.8) * 0.75)),
         lambda l: l.add(mix, clip(1 - np.abs(rect(0, 2)) / 11) ** 2 * 0.7))

    # zaklocenie: rozjechane kolory i poszarpane rogi
    shift = lambda dx, dy: np.abs(np.maximum(np.abs(X + dx - 104), np.abs(Y + dy - 104)) - 104) - 1
    bits = [(RD, ((-10, 10, 20, 14), (34, -8, 56, -5), (-6, 40, 8, 42))), (CYAN, ((-4, 18, 30, 21), (20, 3, 44, 5), (-12, 52, 2, 56))), (WHITE, ((-8, 25, 14, 26.4), (46, -3, 64, -1.6)))]
    def glitch(l):
        l.add(RD, inside(shift(3, 1.6)) * 0.85); l.add(CYAN, inside(shift(-3, -1.6)) * 0.85); l.add(WHITE, inside(shift(0, 0)))
        for colr, list_ in bits:
            for b in list_: l.add(colr, inside(np.minimum(box(X, Y, *b), box(208 - X, 208 - Y, *b))) * 0.95)
    make("glitch", rect(), glitch, lambda l: (l.add(RD, clip(1 - np.abs(shift(3, 1.6)) / 6) ** 2 * 0.4), l.add(CYAN, clip(1 - np.abs(shift(-3, -1.6)) / 6) ** 2 * 0.4)))

    # celownik
    hook = np.maximum(np.abs(rect(-7)) - 1.7, FAR - 24)
    tick = np.maximum(np.maximum(np.abs(FAR % 6 - 3) - 0.6, np.abs(NEAR + 4) - 2.2), np.maximum(FAR - 66, 26 - FAR))
    dot = corners(lambda u, v: np.minimum(np.abs(disc(u, v, 0, 0, 8)) - 0.8, union(seg(u, v, -12, 0, 12, 0, 0.6), seg(u, v, 0, -12, 0, 12, 0.6))))
    make("target", rect(), lambda l: (l.add((1, 0.3, 0.25), inside(np.abs(rect()) - 0.7) * 0.8), l.add((1, 0.45, 0.4), inside(union(tick, dot)) * 0.9), l.add((1, 0.85, 0.82), inside(hook))),
         lambda l: (l.add((1, 0.12, 0.08), clip(1 - np.maximum(hook, 0) / 8) ** 2 * 0.6), l.add((1, 0.12, 0.08), clip(1 - np.abs(rect()) / 7) ** 2 * 0.45)), shadow=0.45)

    # implant: przewody i chromowane zaciski
    flat = clip((66 - FAR) / 12)
    wires = [np.abs(NEAR + 3 + o - 4 * flat * np.sin(FAR * f + ph)) - 1.7 for o, f, ph in ((0, 0.16, 0), (3.4, 0.2, 2), (-3.4, 0.13, 4))]
    grips = along(lambda a, b: box(a, b, -5, -11, 5, 6, 2), (30, 60))
    leds = union(along(lambda a, b: np.hypot(a, b + 3) - 1.8, (30, 60)), corners(lambda u, v: disc(u, v, -1, -1, 3.4)))
    def implant(l):
        for d, colr in zip(wires, ((0.75, 0.1, 0.14), (0.1, 0.5, 0.65), (0.75, 0.55, 0.1))): l.solid(d, colr, 0.3, 1.35, 0.8)
        l.solid(band(rect(0, 1), 4), (0.42, 0.44, 0.5), 0.3, 1.25, 1); l.solid(grips, (0.7, 0.73, 0.8), 0.22, 1.2, 1.2)
        l.solid(corners(lambda u, v: box(u, v, -13, -13, 11, 11, 4)), (0.7, 0.73, 0.8), 0.22, 1.2, 1.5); l.add((0.12, 0.02, 0.02), inside(leds - 1.6)); l.add((1, 0.25, 0.2), inside(leds))
    make("implant", rect(0, 1), implant, lambda l: l.add((1, 0.15, 0.1), clip(1 - np.maximum(leds, 0) / 9) ** 2 * 0.85), body=rect(-5, 3))

    # burza
    bolts = []
    for seed, flip in ((842, 0), (843, 1)):
        r2 = np.random.default_rng(seed)
        pts = [(-6 + 11.5 * i, r2.uniform(-10, 5) * (i < 6)) for i in range(7)]
        a, b = (V, U) if flip else (U, V)
        bolts += [seg(a, b, *p, *q) for p, q in zip(pts, pts[1:])] + [seg(a, b, *pts[k], pts[k][0] + 8, pts[k][1] - 11) for k in (1, 3)]
    bolt = union(*bolts)
    make("storm", rect(0, 3), lambda l: (l.solid(band(rect(-1, 3), 4), (0.35, 0.42, 0.6), 0.3, 1.25, 1), neon(l, bolt, (0.55, 0.8, 1), core=0.9, halo=3.6)), lambda l: (neon(l, bolt, (0.5, 0.75, 1), core=0.6, halo=9, power=0.7), l.add((0.4, 0.65, 1), clip(1 - np.abs(rect(0, 3)) / 8) ** 2 * 0.4)))

    # lawa: skala z zarem w peknieciach
    wob = clip((68 - FAR) / 14)
    rock = band(rect(-6, 4), 13) - wob * (2.2 * np.sin(FAR * 0.55) * np.cos(FAR * 0.23 + 1))
    crack = np.minimum(np.abs(NEAR - 0.5 - 4 * wob * np.sin(FAR * 0.31)) - 0.9, np.maximum(np.minimum.reduce([seg(FAR, NEAR, k, 0, k + d, s, 0.6) for k, d, s in ((14, 5, -9), (27, -4, 9), (39, 5, -9), (52, -5, 9))]), FAR - 66))
    make("lava", rect(3), lambda l: (l.solid(rock, (0.34, 0.27, 0.26), 0.3, 1.35, 1.6), l.add((0.7, 0.12, 0.02), inside(np.maximum(crack - 1.4, rock + 1.2))), l.add((1, 0.62, 0.14), inside(np.maximum(crack, rock + 1.2)))), lambda l: l.add((1, 0.4, 0.05), clip(1 - np.maximum(crack, 0) / 8) ** 2 * inside(rock - 2, 3) * 0.75), body=rect(-6, 4))


def draw(part): part()


if __name__ == "__main__":
    with ProcessPoolExecutor(3) as pool: list(pool.map(draw, (main, metal, wired)))
