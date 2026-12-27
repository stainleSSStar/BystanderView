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
import numpy as np

import build_side as B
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


def main():
    neon = lambda l, d, col, **k: tube(l, inside, d, col, **{"core": 0.9, "halo": 4, **k})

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


if __name__ == "__main__":
    main()
