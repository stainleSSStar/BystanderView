"""Rysuje style z wersji 1.4.0: poziome paski, luki, kule i znaki rangi (smok elite i rare).

    pip install pillow numpy
    python tools/build_more.py

Warstwy jak w build_deep.py, build_side.py i build_neon.py. Ramki okna czatu rysuje build_chat.py.
"""
import numpy as np

import build_deep as D
import build_side as B
from build_neon import AMBER, CYAN, LIME, PINK, RED, VIOLET, rgb, tube

clip, BLACK, WHITE = D.clip, D.BLACK, D.WHITE
GOLD, STEEL, BONE, IRON = B.GOLD, B.STEEL, B.BONE, B.IRON


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12 z build_deep.py
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, C = D.X, D.Y, D.T, D.C
    box, disc, seg, poly, gem, leaf, union, inside, solid, noise = D.box, D.disc, D.seg, D.poly, D.gem, D.leaf, D.union, D.inside, D.solid, D.noise

    def make(key, *args, frame=None, **k): D.make(key, *args, frame=None if frame is None else (np.array(frame), 0.32, 1.15), **k)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **k)
    path = lambda *p: union(*[seg(*a, *b) for a, b in zip(p, p[1:])])
    base, fade = box(0.9, 0.9, 119.1, 11.1, 0.6), 1 - 0.45 * T ** 1.25
    ring = lambda m, r=0.8: box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])                  # lewa ozdoba powtorzona po prawej

    # lancuch
    pitch = 120 / 14
    da = X - (np.floor(X / pitch) + 0.5) * pitch
    rail = np.abs(np.abs(Y - 6) - 8.6)                          # os lancucha nad paskiem i pod nim
    links = np.maximum(np.abs(np.hypot(np.maximum(np.abs(da) - 1.9, 0), rail) - 1.8) - 0.62, np.abs(X - 60) - 64.6)
    joint = np.maximum(np.hypot(np.maximum(np.abs(np.abs(da) - pitch / 2) - 1.7, 0), rail) - 0.75, np.abs(X - 60) - 62)
    def chain(l):
        solid(l, links, (0.7, 0.73, 0.8), line=0.35); solid(l, joint, (0.86, 0.89, 0.96), line=0.35)
    make("chainbar", union(ring(0.6), links, joint), base, fade, trim=chain, frame=(0.42, 0.44, 0.5), gloss=0.25)

    # helisa
    w, amp = 0.2094, 7.4
    wave = lambda s: np.maximum(np.abs(Y - 6 - s * amp * np.sin(X * w)) / np.hypot(1, amp * w * np.cos(X * w)) - 0.8, np.abs(X - 60) - 63)
    rungs = union(*[box(x - 0.35, 6 - abs(amp * np.sin(x * w)), x + 0.35, 6 + abs(amp * np.sin(x * w))) for x in np.arange(2, 120, 5)])
    front = np.cos(X * w)
    def helix(l):
        solid(l, np.maximum(rungs, -box(0, 0.6, 120, 11.4)), (0.75, 0.8, 0.9), line=0.25)
        for s, col in ((1, (0.3, 0.8, 1)), (-1, (1, 0.35, 0.65))): solid(l, np.where(front * s > 0, wave(s), np.maximum(wave(s), -box(0, 0.6, 120, 11.4))), col, 0.35, 1.15)
    make("helix", union(box(0, 0, 120, 12, 2), wave(1), wave(-1)), box(0.8, 0.8, 119.2, 11.2, 1.4), fade * (0.85 + 0.15 * np.cos(X * w * 2)), trim=helix, gloss=0.2,
         glow=lambda l: (neon(l, wave(1), (0.3, 0.8, 1), core=0, halo=1.8), neon(l, wave(-1), (1, 0.35, 0.65), core=0, halo=1.8)))

    # miernik z podzialka
    ticks = union(*[box(x - (0.45 if i % 5 == 0 else 0.25), 13, x + (0.45 if i % 5 == 0 else 0.25), 17 if i % 5 == 0 else 15.2) for i, x in enumerate(np.linspace(0.6, 119.4, 41))])
    zone = box(0, 12.6, 26, 13.6)
    needle = poly((-4, -5.2), (4, -5.2), (0, 0.4))
    def gauge(l):
        l.add(BLACK, inside(ticks - 0.35) * 0.7); l.add((0.95, 0.95, 0.9), inside(ticks)); l.add((0.95, 0.95, 0.9), inside(box(0, 12.8, 120, 13.4))); l.add(RED, inside(zone))
        for x in (-4.5, 124.5): solid(l, disc(x, 6, 5.4), (0.8, 0.82, 0.88)); l.add((0.08, 0.08, 0.1), inside(union(box(x - 3, 5.5, x + 3, 6.5))))
    make("gaugebar", union(ring(1.1), disc(-4.5, 6, 5.4), disc(124.5, 6, 5.4)), base, fade, frame=(0.78, 0.8, 0.86), trim=gauge, gloss=0.35, glow=lambda l: neon(l, zone, RED, core=0, halo=1.8))

    # katana: ostrze po prawej, rekojesc po lewej
    blade = lambda m: np.maximum(poly((0, m), (112, m), (121 - m, 9 - m * 0.4), (118 - m, 12 - m), (0, 12 - m)), -X)
    hilt, guard = box(-13.8, 3.2, -1.8, 8.8, 0.9), box(-2.6, -2.6, -0.4, 14.6, 1)
    def katana(l):
        solid(l, hilt, (0.16, 0.14, 0.18))
        for x in (-12, -9, -6): solid(l, gem(x + 0.8, 6, 1.5, 2.2), (0.85, 0.2, 0.2), line=0.2)
        solid(l, guard, GOLD)
        l.add((0.95, 0.97, 1), inside(np.maximum(np.abs(blade(0.2)) - 0.42, -(Y - 8.2)), 0.4) * (X > 1) * 0.95)
    hamon = 8.6 + 0.7 * np.sin(X * 0.5) + 0.4 * np.sin(X * 1.3 + 1)
    make("katanabar", union(blade(-0.4), hilt, guard), blade(0.7), clip(np.where(Y > hamon, 1.05, 0.55 + 0.4 * T)), trim=katana, gloss=0.3)

    # topor
    haft = box(-9, 1.2, 128, 10.8, 1)
    edge_ = np.maximum(np.maximum(np.hypot(X - 119, (Y - 6) * 0.86) - 11.5, 113 - X), -np.minimum(np.hypot(X - 113, Y + 6.8) - 5.2, np.hypot(X - 113, Y - 18.8) - 5.2))
    edge_ = np.maximum(edge_, -box(-20, 0.8, 119, 11.2))
    def axe(l):
        solid(l, edge_, (0.8, 0.84, 0.92)); l.add(WHITE, inside(np.maximum(np.abs(edge_ + 0.7) - 0.5, 124 - X), 0.4) * 0.6)
        solid(l, np.maximum(box(-10.5, -0.6, -1, 12.6, 2.4), -box(-6.5, 2.6, -4, 9.4, 1)), (0.55, 0.36, 0.2))
        for x in (0, 109.5): solid(l, np.maximum(box(x - 1, -1.7, x + 1.6, 13.7, 0.5), -base), GOLD, line=0.3)
    make("axe", union(ring(0.4), edge_, box(-10.5, -0.6, -1, 12.6, 2.4)), base, fade * (0.9 + 0.1 * noise(4, 20, 611)), trim=axe, frame=(0.5, 0.33, 0.2), gloss=0.2)

    # kostur z krysztalem
    prongs = [leaf(118, 6 + s * 3, 11, s * 8.6, 1.9) for s in (-1, 1)] + [leaf(125, 6 + s * 9.2, 7.6, -s * 5.4, 1.5) for s in (-1, 1)]
    orb = disc(126, 6, 4.4)
    grip = [disc(x, 6, r) for x, r in ((-4, 4.2), (-9.4, 2.8))]
    def staff(l):
        for d in grip + prongs: solid(l, d, (0.9, 0.7, 0.34))
        solid(l, orb, (0.4, 0.75, 1)); l.add(WHITE, inside(disc(124.6, 4.4, 1), 0.8) * 0.9)
    make("staff", union(ring(0.6, 3), orb, *grip, *prongs), box(0.9, 0.9, 119.1, 11.1, 2.4), clip(fade * (0.72 + 0.4 * noise(12, 2, 612))), trim=staff, frame=(0.9, 0.7, 0.34), gloss=0.25,
         glow=lambda l: l.add((0.45, 0.8, 1), clip(1 - np.maximum(orb + 2, 0) / 7) ** 1.7))

    # trojzab
    tines = [np.maximum(poly((112, 6 + k * 7 - 1.6 + 0.6 * k), (124, 6 + k * 8.4 - 1.4), (133.6, 6 + k * 8.4), (124, 6 + k * 8.4 + 1.4), (112, 6 + k * 7 + 1.6 + 0.6 * k)), 0 * X - 99) for k in (-1, 1)]
    mid_ = np.maximum(poly((117, 0.6), (133.6, 6), (117, 11.4)), -poly((0, 0.6), (117, 0.6), (120.4, 6), (117, 11.4), (0, 11.4)))
    tail = [leaf(0, 6 + k * 2, -12, k * 5, 1.9) for k in (-1, 0, 1)]
    def trident(l):
        for d in tail: solid(l, d, (0.2, 0.62, 0.66))
        for d in tines + [mid_]: solid(l, d, (0.98, 0.82, 0.42))
        solid(l, np.maximum(box(107, -4, 111, 16, 1.4), -base), (0.98, 0.82, 0.42)); solid(l, gem(109, -1.6, 1.8, 1.8), (0.2, 0.9, 0.9)); solid(l, gem(109, 13.6, 1.8, 1.8), (0.2, 0.9, 0.9))
    make("trident", union(ring(0.6), mid_, *tines, *tail), poly((0.8, 0.8), (116.6, 0.8), (119.4, 6), (116.6, 11.2), (0.8, 11.2)), clip(fade * (0.85 + 0.2 * np.sin(X * 0.4 + 2 * np.sin(Y * 0.5)))), trim=trident, frame=(0.75, 0.66, 0.4), gloss=0.3)

    # nietoperz: skrzydla z blona i oczy
    wing = lambda s: np.maximum(np.maximum(np.hypot((60 + s * (X - 60)) - 4, Y - 13) - 19.4, (60 + s * (X - 60)) - 3), -union(*[np.hypot((60 + s * (X - 60)) - cx, (Y - cy)) - r for cx, cy, r in ((-13.6, 15.4, 6.4), (-5, 19.6, 6), (-17, 4, 4.6))]))
    wings = [np.maximum(wing(s), -5.4 - Y) for s in (1, -1)]
    bones = [union(*[seg(60 - s * 57, 7, 60 - s * (60 - x), y, ) for x, y in ((-12.6, -3), (-13, 8), (-6.6, 14.6))]) for s in (1, -1)]
    ears = union(poly((55.6, -0.6), (56.2, -5.6), (59, -1.4)), poly((61, -1.4), (63.8, -5.6), (64.4, -0.6)), np.maximum(disc(60, 1.2, 4.2), Y - 1.2))
    def bat(l):
        for d, b in zip(wings, bones): solid(l, d, (0.42, 0.14, 0.24), 0.3); solid(l, np.maximum(b - 0.45, d), (0.72, 0.36, 0.42), line=0.2)
        solid(l, ears, (0.34, 0.12, 0.2)); l.add((1, 0.75, 0.1), inside(union(gem(58.4, -0.8, 1.1, 0.8), gem(61.6, -0.8, 1.1, 0.8))))
    make("bat", union(ring(0.8), ears, *wings), base, fade * (0.9 + 0.1 * noise(20, 4, 613)), trim=bat, frame=(0.46, 0.2, 0.28), gloss=0.22, glow=lambda l: neon(l, union(disc(58.4, -0.8, 0.5), disc(61.6, -0.8, 0.5)), (1, 0.6, 0.1), core=0, halo=2))

    # korona
    pts = [(48, -0.4), (50, -4.4), (54, -1.8), (60, -5.8), (66, -1.8), (70, -4.4), (72, -0.4)]
    crown = union(*[poly((x0, 0.2), (x1, y), (x2, 0.2)) for x0, x1, y, x2 in ((48, 49.4, -4.6, 55), (52, 60, -6, 68), (65, 70.6, -4.6, 72))])
    cushions = [disc(x, 6, 7) for x in (-3.4, 123.4)]
    def crowned(l):
        for x, d in zip((-3.4, 123.4), cushions): solid(l, np.maximum(d, -box(0.6, 0.6, 119.4, 11.4)), GOLD); solid(l, gem(x, 6, 3.4, 4.4), (0.2, 0.35, 0.95)); l.add(WHITE, inside(gem(x - 0.7, 4.6, 0.9, 1.1), 0.5) * 0.8)
        solid(l, crown, GOLD)
        for x, y, col in ((60, -1.8, RED), (52.4, -1.4, (0.2, 0.8, 0.35)), (67.6, -1.4, (0.2, 0.8, 0.35))): solid(l, gem(x, y, 1.5, 1.5), col, line=0.25)
    make("crown", union(ring(1.3), crown, *cushions), base, fade, trim=crowned, frame=GOLD, gloss=0.36)

    # bambus
    knots = np.arange(0, 121, 20)
    leaves = [leaf(x, y, dx, dy, 1.3) for x, y, dx, dy in ((20, 0, 9, -5), (20, 0, 3, -6), (60, 12, 9, 4.6), (60, 12, -8, 4.6), (100, 0, -9, -5), (100, 0, 6, -5.4), (80, 12, 5, 5.6))]
    stalk = np.maximum(np.abs(Y - 6) - 6.8 - 0.7 * np.exp(-(((X + 10) % 20 - 10) / 1.3) ** 2), np.abs(X - 60) - 66)
    def bamboo(l):
        solid(l, np.maximum(stalk, -base), (0.52, 0.76, 0.28))
        for x in knots: l.add((0.2, 0.32, 0.08), inside(np.maximum(np.abs(X - x) - 0.35, np.abs(Y - 6) - 7)) * 0.9)
        for d in leaves: solid(l, d, (0.3, 0.72, 0.22), line=0.3)
    make("bamboo", union(stalk, *leaves), base, fade * (0.9 + 0.1 * noise(3, 24, 614)) * (1 - 0.3 * np.exp(-(((X + 10) % 20 - 10) / 0.6) ** 2)), trim=bamboo, gloss=0.3)

    # sciekajace: miod, toksyna, krew
    def drips(seed, n, top=False):
        rng, out = np.random.default_rng(seed), []
        for x in np.linspace(2, 118, n) + rng.uniform(-2, 2, n):
            w, h = rng.uniform(1.1, 2.1), rng.uniform(1.4, 5)
            out.append(union(box(x - w, 11, x + w, 12.4 + h, w), poly((x - w * 2.1, 12), (x + w * 2.1, 12), (x + w * 0.8, 13.6), (x - w * 0.8, 13.6))))
        return union(*out)
    goo = union(ring(1.1, 3), drips(621, 15))
    cells_, _ = __import__("build_neon").hexes(X, Y - 6, 7)
    def honey(l):
        solid(l, np.maximum(goo, -box(0.9, 0.9, 119.1, 11.1, 2)), (1, 0.66, 0.1), 0.45, 1.2); l.add(WHITE, inside(np.maximum(np.abs(Y + 0.1) - 0.25, np.abs(X - 40) - 26), 0.4) * 0.7)
    make("honey", goo, box(0.9, 0.9, 119.1, 11.1, 2), clip(0.62 + 0.25 * clip(cells_ / 2.6) + 0.18 * (1 - T)) * (0.7 + 0.3 * inside(0.25 - cells_, 0.4)), trim=honey, gloss=0.34)

    slime, rng = union(ring(1.1, 3), drips(622, 13)), np.random.default_rng(623)
    bub = [(x, y, r) for x, y, r in zip(rng.uniform(4, 116, 34), rng.uniform(1.6, 10.4, 34), rng.uniform(0.6, 1.9, 34))]
    fizz = union(*[np.abs(disc(x, y, r)) - 0.16 for x, y, r in bub])
    up = union(*[disc(x, y, r) for x, y, r in ((14, -3, 1.5), (18, -4.8, 0.8), (71, -3.4, 1.2), (102, -2.9, 1.7), (106.4, -4.7, 0.9), (43, -3.2, 0.9))])
    def toxic(l):
        solid(l, np.maximum(slime, -box(0.9, 0.9, 119.1, 11.1, 2)), (0.42, 0.9, 0.16), 0.35, 1.15); solid(l, up, (0.5, 0.95, 0.25), 0.5, 1.2, 0.3)
    make("toxic", union(slime, up), box(0.9, 0.9, 119.1, 11.1, 2), clip(0.5 + 0.3 * noise(9, 3, 624) + 0.5 * inside(fizz, 0.4)), trim=toxic, gloss=0.25,
         glow=lambda l: (l.add((0.5, 1, 0.2), clip(1 - np.abs(slime) / 1.8) ** 2 * 0.6), l.add((0.8, 1, 0.5), inside(box(0.9, 0.9, 119.1, 11.1, 2)) * inside(fizz, 0.5) * 0.5)))

    gore = union(ring(0.8, 1), drips(625, 11))
    splat = union(*[disc(x, y, r) for x, y, r in ((-5, 2, 2.2), (-8.6, 6.4, 1.3), (-4, 9.6, 1.7), (-11.4, 1.4, 0.8), (125, 10, 2.1), (128.6, 5, 1.4), (124, 2.4, 1.5), (131.4, 11, 0.8))], seg(-5, 2, 1, 5, ) - 0.9, seg(125, 10, 119, 6) - 0.9)
    def blood(l):
        d = np.maximum(union(gore, splat), -base)
        solid(l, d, (0.72, 0.02, 0.05), 0.3, 1.1); l.add(WHITE, inside(np.maximum(d + 0.6, np.abs(Y + 0.2) - 0.2), 0.4) * 0.5)
    make("blood", union(gore, splat), base, clip(0.55 + 0.4 * noise(8, 2, 626) + 0.15 * (1 - T)), trim=blood, gloss=0.4)

    # ocean
    crest = lambda x: 1.7 * np.abs(((x / 9.2) % 1) - 0.35) ** 0.7
    foam = np.maximum(Y - 0.4, -(Y + 3.4 - 2.6 * np.abs(np.sin((X + 1.4 * np.sin(X * 0.34)) * 0.342))))
    foam = np.maximum(foam, np.abs(X - 60) - 60.6)
    fins = [np.maximum(np.maximum(np.hypot(X - 26.5, Y - 1) - 7, 8 - np.hypot(X - 33, Y + 3.4)), Y + 0.6), np.maximum(np.maximum(np.hypot(X - 93.5, Y - 1) - 7, 8 - np.hypot(X - 87, Y + 3.4)), Y + 0.6)]
    shell = [union(*[leaf(x0, 11, s * 11.4 * np.cos(t), -11.4 * np.sin(t), 2.1) for t in np.radians((-8, 18, 44, 70, 96))]) for x0, s in ((0, -1), (120, 1))]
    def ocean(l):
        for d in fins: solid(l, d, (0.36, 0.48, 0.58))
        solid(l, foam, (0.72, 0.92, 1), 0.5, 1.15)
        for d in shell: solid(l, d, (1, 0.72, 0.62), 0.4)
    make("ocean", union(ring(0.8), foam, *shell, *fins), base, clip(0.55 + 0.35 * np.sin(Y * 1.5 + 1.6 * np.sin(X * 0.21) + X * 0.05) * 0.5 + 0.35 * clip(1 - np.abs(noise(16, 5, 631) - 0.5) / 0.06)), trim=ocean, frame=(0.34, 0.66, 0.82), gloss=0.26)

    # tasma filmowa
    holes = np.maximum(np.maximum(np.abs((X + 3) % 6 - 3) - 1.5, np.abs(np.abs(Y - 6) - 8.6) - 1), np.abs(X - 60) - 63)
    def film(l):
        solid(l, np.maximum(box(-5, -4.6, 125, 16.6, 0.8), -base), (0.2, 0.2, 0.23)); l.add((0.88, 0.9, 0.95), inside(holes))
    make("film", box(-5, -4.6, 125, 16.6, 0.8), base, fade * np.where(np.abs((X + 10) % 20 - 10) > 9.3, 0.35, 1), trim=film, gloss=0.2)

    # retrofala: slonce, siatka, palmy zostaja w wyobrazni
    sun = np.maximum(disc(60, 1, 6.6), Y + 0.4)
    bands = (np.abs((Y + 6) % 1.5 - 0.75) > 0.3) | (Y < -3.4)
    persp = (X - 60) / (4 + clip(Y - 1, 0, 20) * 0.7)
    grid = np.minimum(np.abs(persp % 1.6 - 0.8) * (4 + clip(Y - 1, 0, 20) * 0.7), np.min([np.abs(Y - v) for v in (1.6, 3, 5.2, 8.2)], 0))
    hot = rgb(1 + 0 * X, 0.25 + 0.6 * clip(-Y / 6), 0.62 - 0.4 * clip(-Y / 6))
    side_ = lambda m: twin(np.maximum(poly((-13 + m, 6), (-7 + m, -1 + m), (0, -1 + m), (0, 13 - m), (-7 + m, 13 - m)), X))
    def retro(l):
        l.add(hot, inside(sun) * bands)
        neon(l, np.abs(ring(0.7, 0.4)), PINK, core=0.36, halo=1.6); neon(l, np.where(np.abs(X - 60) > 60.5, np.abs(side_(0.6)), 9), CYAN, core=0.32, halo=1.4)
    make("retrowave", union(ring(0.4, 0.4), sun, side_(0.4)), base, clip(0.45 + 0.3 * T + 0.7 * inside(grid - 0.16, 0.4)), trim=retro, gloss=0.08, rim=0,
         glow=lambda l: (neon(l, np.abs(ring(0.7, 0.4)), PINK, core=0.4, halo=2.2), l.add(hot, inside(sun) * bands * 0.7)))

    # tron: cienkie linie z dyskami
    line_ = union(np.abs(ring(1.6, 1.4)), path((-1.6, 6), (-5, 6)), path((121.6, 6), (125, 6)), path((30, -1.6), (34, -4.4), (86, -4.4), (90, -1.6)), path((30, 13.6), (34, 16.4), (86, 16.4), (90, 13.6)))
    discs = union(np.abs(disc(-9, 6, 4)), np.abs(disc(129, 6, 4)), disc(-9, 6, 1), disc(129, 6, 1))
    def tron(l): neon(l, union(line_, discs), (0.35, 0.95, 1), core=0.26, halo=1.5)
    make("tron", union(ring(1.6, 1.4), np.abs(disc(-9, 6, 4)) - 0.6, np.abs(disc(129, 6, 4)) - 0.6), base, 0.6 + 0.4 * clip(1 - C / 5) ** 0.7, trim=tron, gloss=0.1, rim=0.1, back=0.03,
         glow=lambda l: neon(l, union(line_, discs), (0.45, 0.95, 1), core=0.35, halo=2.8, power=0.7))

    # oscyloskop
    beat = np.zeros_like(X)
    for x0 in np.arange(8, 120, 22):
        for c0, a, s in ((0, -0.9, 1.1), (3, 5, 0.6), (4.6, -3.6, 0.6), (8, 1.4, 1.4)): beat = beat + a * np.exp(-((X - x0 - c0) / s) ** 2)
    trace = np.abs(Y - 6.4 + beat * 0.9) / np.hypot(1, np.gradient(beat, axis=1) / (X[0, 1] - X[0, 0]) * 0.9)
    mesh = np.minimum(np.abs(X % 6 - 3), np.abs((Y + 3) % 3 - 1.5))
    def scope(l):
        for x in (-7, 127):
            solid(l, box(x - 5.4, -2.4, x + 5.4, 14.4, 1.2), (0.36, 0.38, 0.42)); solid(l, disc(x, 2.6, 2.6), (0.75, 0.76, 0.8)); l.add((0.1, 0.1, 0.1), inside(box(x - 0.3, 0.4, x + 0.3, 2.6))); l.add((0.15, 0.5, 0.15), inside(disc(x, 9.8, 1.5)))
    make("oscillo", union(ring(1.6), box(-12.4, -2.4, -1.6, 14.4, 1.2), box(121.6, -2.4, 132.4, 14.4, 1.2)), base, clip(0.32 + 0.16 * inside(mesh - 0.1, 0.4) + 0.9 * clip(1 - trace / 1.5) ** 1.5), trim=scope, frame=(0.4, 0.42, 0.46), gloss=0.3, back=0.05,
         glow=lambda l: l.add((0.85, 1, 0.9), inside(base) * clip(1 - trace / 1.1) ** 1.6))

    # zamek
    merlon = lambda y0, y1: np.maximum(np.maximum(np.abs((X + 4) % 8 - 4) - 2.4, np.abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2), np.abs(X - 60) - 60)
    towers = [union(box(x - 6, -1.6, x + 6, 16.6, 0.3), *[box(x + k - 1.5, -5, x + k + 1.5, -1, 0.2) for k in (-4.6, 0, 4.6)]) for x in (-6.4, 126.4)]
    brick = np.minimum(np.abs(Y % 3 - 1.5) * -1 + 1.5, np.abs((X + (np.floor(Y / 3) % 2) * 3) % 6 - 3) * -1 + 3)
    def castle(l):
        stone = np.array((0.62, 0.62, 0.68))[None, None] * (0.75 + 0.35 * noise(30, 6, 641))[..., None]
        solid(l, np.maximum(union(ring(1.2, 0), merlon(-4.4, 0)), -base), stone)
        for d in towers: solid(l, d, stone); 
        l.add(BLACK, inside(union(*towers)) * inside(brick - 0.18, 0.4) * 0.4)
        l.add((0.05, 0.04, 0.05), inside(union(*[union(box(x - 1.3, 5, x + 1.3, 11, 0.2), disc(x, 5, 1.3)) for x in (-6.4, 126.4)])))
        l.add((1, 0.7, 0.2), inside(union(*[box(x - 0.7, 5, x + 0.7, 10, 0.4) for x in (-6.4, 126.4)])) * 0.9)
    make("castle", union(ring(1.2, 0), merlon(-4.4, 0), *towers), base, fade * (0.86 + 0.14 * inside(0.2 - brick, 0.3)), trim=castle, gloss=0.18,
         glow=lambda l: l.add((1, 0.6, 0.15), clip(1 - np.maximum(union(*[box(x - 0.6, 5, x + 0.6, 10, 0.4) for x in (-6.4, 126.4)]), 0) / 2.6) ** 2 * 0.9))

    # demon: rogi i kly
    horn = lambda s: union(*[np.hypot((60 + s * (X - 60)) - (-1.5 - 11 * t), Y - (5 + 5.6 * np.sin(t * 2.6) - 14 * t * t)) - 3.4 * (1 - t) ** 0.8 for t in np.linspace(0, 0.97, 26)])
    teeth = union(*[poly((x - 1.4, 12), (x + 1.4, 12), (x, 12 + h)) for x, h in zip(np.arange(8, 113, 8), (2.4, 4.6, 2.2, 3, 2.2, 3, 2.2, 2.2, 3, 2.2, 3, 2.2, 4.6, 2.4))])
    horns = [horn(1), horn(-1)]
    eyes = union(poly((49, -2.6), (56.4, -0.6), (52, 0.4)), poly((63.6, -0.6), (71, -2.6), (68, 0.4)))
    brow = poly((44, -4.2), (60, -1.4), (76, -4.2), (72, 1), (48, 1))
    def demon(l):
        solid(l, teeth, BONE, line=0.3); solid(l, brow, (0.5, 0.08, 0.07))
        for d in horns:
            solid(l, d, (0.32, 0.26, 0.26)); l.add(BLACK, inside(d) * (np.abs((X + Y * 0.6) % 2.4 - 1.2) < 0.25) * 0.5)
        l.add((1, 0.8, 0.15), inside(eyes))
    make("demon", union(ring(1.2, 0.6), teeth, brow, *horns), base, clip(0.5 + 0.55 * noise(14, 4, 651)), trim=demon, frame=(0.5, 0.1, 0.09), gloss=0.2, glow=lambda l: neon(l, eyes, (1, 0.55, 0.05), core=0, halo=2.4, power=0.9))


# ---------------------------------------------------------------------------
# Boczne: Q w poprzek (0 = zewnetrzna krawedz), A wzdluz, patrz build_side.py
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    X, Y = c.X, c.Y
    box, disc, gem, seg, spike, leaf, union, inside, ramp = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside, B.ramp
    flat = np.maximum(-Y, Y - 256)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.7, "halo": 5, **k})
    within = lambda d, a, half: np.where(np.abs(a) < half, d, 99)

    def band(q, a, half, thick, rim):
        end = np.maximum(flat, np.abs(a) - half)
        return np.maximum(np.maximum(-q, q - thick), end), np.maximum(np.maximum(-q - rim, q - thick - rim), end - rim)
    def make(key, *args, **k): B.make(c, key, *args, **k)
    q, a, L = c.arc(46, 14)
    q0, a0, L0 = c.arc(46, 6)

    # tron
    T = 9
    inner, outer = band(q, a, L, T, 2.6)
    lines = union(np.abs(band(q, a, L, T, 2.4)[1]), within(np.abs(q + 8), a, L * 0.5), seg(q, a, -8, L * 0.5, -2.4, L * 0.62), seg(q, a, -8, -L * 0.5, -2.4, -L * 0.62), np.abs(disc(q, a, -12, 0, 5)))
    tron = lambda l: (neon(l, lines, (0.35, 0.95, 1), core=0.6, halo=3.6), l.add(WHITE, inside(disc(q, a, -12, 0, 1.8))))
    make("sidetron", union(outer, np.abs(disc(q, a, -12, 0, 5)) - 1), inner, q / T, 0.62 + 0.38 * clip(1 - np.abs(q / T - 0.5) * 2) ** 0.7, tron, gloss=0.1, back=0.03, glow=lambda l: neon(l, lines, (0.45, 0.95, 1), core=0.9, halo=6.5, power=0.7))

    # toksyna i krew: krople splywaja z zewnetrznej krawedzi w dol
    def wet(seed, n):
        rng, out = np.random.default_rng(seed), []
        for y in np.linspace(-L + 8, L - 18, n) + rng.uniform(-3, 3, n):
            w, h = rng.uniform(1.8, 3), rng.uniform(7, 19)
            t = y / (128 * 128 + 46 * 46) * 92
            x0, y0 = 14 + 174.6 * (1 - np.cos(t)) - 1.5, 128 + 174.6 * np.sin(t)
            if y0 + h > 250: continue
            out.append(union(seg(X, Y, x0, y0, x0, y0 + h, w * 0.75), disc(X, Y, x0, y0 + h, w * 1.15)))
        return union(*out)
    T = 14
    inner, outer = band(q, a, L, T, 2.4)
    rng = np.random.default_rng(661)
    fizz = union(*[np.abs(disc(q, a, x, y, r)) - 0.4 for x, y, r in zip(rng.uniform(2, 12, 46), rng.uniform(-L, L, 46), rng.uniform(1.4, 4, 46))])
    drip, float_ = wet(662, 13), union(*[disc(q, a, x, y, r) for x, y, r in ((-9, -90, 3), (-13, -84, 1.8), (-11, -30, 2.6), (-8, 26, 3.4), (-14, 20, 1.6), (-10, 84, 2.4))])
    goo = union(outer, drip)
    def toxic(l):
        l.solid(np.maximum(goo, -inner), (0.42, 0.9, 0.16), 0.35, 1.15); l.solid(float_, (0.5, 0.95, 0.25), 0.5, 1.2, 0.8, 0.3)
    make("sidetoxic", union(goo, float_), inner, q / T, clip(0.5 + 0.3 * c.noise(4, 10, 663) + 0.5 * inside(fizz, 1)), toxic, gloss=0.35,
         glow=lambda l: (l.add((0.5, 1, 0.2), clip(1 - np.abs(goo) / 5) ** 2 * 0.55), l.add((0.8, 1, 0.5), inside(inner) * inside(fizz, 1.2) * 0.5)))
    drip2 = wet(664, 10)
    drops = union(*[disc(q, a, x, y, r) for x, y, r in ((-10, -96, 2.6), (-7, -60, 1.8), (-12, 8, 2.2), (-9, 62, 3), (-15, 58, 1.4), (20, -70, 2), (21, 44, 2.4))])
    gore = union(outer, drip2, drops)
    make("sideblood", gore, inner, q / T, clip(0.55 + 0.4 * c.noise(3, 9, 665) + 0.1), lambda l: l.solid(np.maximum(gore, -inner), (0.72, 0.02, 0.05), 0.3, 1.15), gloss=0.55)

    # ocean
    T = 15
    inner, outer = band(q, a, L, T, 2.4)
    ph = a / (2 * L) * 13 * 2 * np.pi
    foam = np.maximum(np.maximum(-q - 7.5 - 4.5 * np.sin(ph + 0.9 * np.sin(ph)), q + 0.5), np.abs(a) - L)
    shells = [union(*[leaf(q, a, T / 2, s * (L - 4), 19 * np.sin(t), s * 19 * np.cos(t), 3.6) for t in np.radians((-60, -30, 0, 30, 60))]) for s in (-1, 1)]
    def ocean(l):
        l.solid(foam, (0.72, 0.92, 1), 0.5, 1.15)
        for d in shells: l.solid(d, (1, 0.72, 0.62), 0.4)
    make("sideocean", union(outer, foam, *shells), inner, q / T, clip(0.55 + 0.18 * np.sin(q * 0.9 + 2 * np.sin(a * 0.07)) + 0.35 * clip(1 - np.abs(c.noise(6, 16, 671) - 0.5) / 0.06)), ocean, (0.34, 0.66, 0.82), gloss=0.4)

    # demon: rogi na gorze, kolce i oko
    T = 14
    inner, outer = band(q, a, L, T, 2.8)
    pts = [(T / 2 - 22 * t + 8 * t * t, -L + 10 - 40 * t + 22 * t * t) for t in np.linspace(0, 0.97, 22)]
    horn = union(*[np.hypot(q - x, a - y) - 8 * (1 - t) ** 0.8 for (x, y), t in zip(pts, np.linspace(0, 0.97, 22))])
    thorn = [spike(q, a, -1, y, -11, -7, 4) for y in np.linspace(-L + 34, L - 20, 9)]
    tail = [spike(q, a, T / 2 + k * 4, L - 5, k * 6, 20 - abs(k) * 5, 4.4) for k in (-1, 0, 1)]
    eye = np.maximum(disc(q, a, -9.5, 0, 14), disc(q, a, 9.5, 0, 14))
    eye = np.maximum(disc(q, a, T / 2 - 11, 0, 17), disc(q, a, T / 2 + 11, 0, 17))
    def demon(l):
        for d in thorn: l.solid(d, (0.32, 0.26, 0.26))
        for d in tail: l.solid(d, BONE)
        l.solid(horn, (0.36, 0.29, 0.28)); l.add(BLACK, inside(horn) * (np.abs((a + q * 0.5) % 6 - 3) < 0.7) * 0.45)
        l.solid(eye, (0.5, 0.08, 0.07)); l.add((1, 0.8, 0.15), inside(eye + 2.2)); l.add(BLACK, inside(gem(q, a, T / 2, 0, 1.8, 8)))
    make("sidedemon", union(outer, horn, eye, *thorn, *tail), inner, q / T, clip(0.5 + 0.55 * c.noise(5, 14, 681)), demon, (0.5, 0.1, 0.09), glow=lambda l: neon(l, eye + 3, (1, 0.55, 0.05), core=0, halo=8, power=0.7))

    # bambus
    T = 13
    knot = np.exp(-(((a + L / 7) % (2 * L / 7) - L / 7) / 2.8) ** 2)
    inner, _ = band(q, a, L, T, 1)
    outer = np.maximum(np.maximum(-q - 2.6 - 1.8 * knot, q - T - 2.6 - 1.8 * knot), np.maximum(flat, np.abs(a) - L) - 2.6)
    spots = [(k * 2 * L / 7) for k in (-2, -1, 0, 1, 2)]
    leaves = [leaf(q, a, -3, y, dx, dy, 3.4) for i, y in enumerate(spots) for dx, dy in (((-13, -17), (-15, -3)) if i % 2 else ((-14, 14), (-10, -19)))]
    def bamboo(l):
        l.solid(np.maximum(outer, -inner), (0.52, 0.76, 0.28)); l.add((0.2, 0.32, 0.08), inside(outer) * (knot > 0.93) * 0.8)
        for d in leaves: l.solid(d, (0.3, 0.72, 0.22))
    make("sidebamboo", union(outer, *leaves), inner, q / T, ramp(q / T) * (0.9 + 0.1 * c.noise(24, 5, 682)), bamboo, gloss=0.4)

    # retrofala
    T = 16
    inner, outer = band(q, a, L, T, 1.4)
    sun = np.maximum(disc(q, a, 2, 0, 25), q + 1.5)
    bars_ = (np.abs((a + 40) % 7 - 3.5) > 1.1) | (a < -8)
    hot = rgb(1 + 0 * X, 0.25 + 0.6 * clip(-(a - 25) / 50), 0.62 - 0.45 * clip(-(a - 25) / 50))
    grid = np.minimum(np.abs(q % 5.33 - 2.67), np.abs(a % 9 - 4.5))
    edge = np.abs(band(q, a, L, T, 1.6)[1])
    def retro(l):
        l.add(hot, inside(sun) * bars_); neon(l, edge, PINK, core=0.9, halo=4)
        for s in (-1, 1): neon(l, within(np.abs(q + 6), a - s * L * 0.68, L * 0.26), CYAN, core=0.7, halo=3.4)
    make("sideretro", union(outer, sun), inner, q / T, clip(0.5 + 0.7 * inside(grid - 0.4, 1)), retro, gloss=0.12, back=0.04, glow=lambda l: (neon(l, edge, PINK, core=1, halo=6), l.add(hot, inside(sun) * bars_ * 0.6)))

    # skorpion: czlony odwloka i zadlo
    T = 13
    inner, _ = band(q, a, L, T, 1)
    n = 11
    u = (a + L) / (2 * L) * n
    f = u - np.floor(u)
    outer = np.maximum(np.maximum(-q - 7 + 5 * f ** 1.6, q - T - 5 + 3.4 * f ** 1.6), np.maximum(flat, np.abs(a) - L) - 1.5)
    st = [(T / 2 + 20 * t * (1 - t) * 1.2 - 17 * t * t, -L + 2 - 22 * np.sin(t * 2.5)) for t in np.linspace(0, 1, 20)]
    sting = union(*[np.hypot(q - x, a - y) - 7.4 * (1 - t) ** 0.7 - 0.4 for (x, y), t in zip(st, np.linspace(0, 1, 20))])
    claw = [leaf(q, a, T / 2 + k * 5, L - 5, k * 12, 22, 5) for k in (-1, 1)]
    def scorpion(l):
        for d in claw: l.solid(d, (0.7, 0.42, 0.16))
        l.solid(np.maximum(outer, -inner), (0.74, 0.44, 0.16)); l.add(BLACK, inside(outer) * (f < 0.07) * 0.75); l.solid(sting, (0.86, 0.5, 0.18))
        l.add((0.5, 1, 0.3), inside(disc(q, a, *st[-3], 2)))
    make("sidescorpion", union(outer, sting, *claw), inner, q / T, ramp(q / T) * (0.75 + 0.25 * clip(f * 3)), scorpion, gloss=0.4, glow=lambda l: neon(l, disc(q, a, *st[-3], 1), (0.5, 1, 0.3), core=0, halo=8, power=0.8))


# ---------------------------------------------------------------------------
# Kule: promien 64 w srodku plotna 128 x 128
# ---------------------------------------------------------------------------
def orbs():
    c = B.Canvas(256, 256, 128, 128, 2)
    X, Y = c.X, c.Y
    box, disc, gem, seg, spike, leaf, union, inside = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside
    R, ang = np.hypot(X - 64, Y - 64), np.arctan2(Y - 64, X - 64)
    ball = 0.42 + 0.42 * clip(1 - np.hypot(X - 48, Y - 42) / 74) + 0.2 * clip((R - 40) / 24) ** 2
    spin = lambda deg: (64 + (X - 64) * np.cos(np.radians(deg)) + (Y - 64) * np.sin(np.radians(deg)), 64 - (X - 64) * np.sin(np.radians(deg)) + (Y - 64) * np.cos(np.radians(deg)))
    around = lambda shape, degs: [shape(*spin(d)) for d in degs]                # ozdoba narysowana u gory (64, 0), obrocona
    glowing = lambda l, d, col, halo=6, power=0.8: tube(l, inside, d, col, core=0, halo=halo, power=power)
    shell = lambda *args, **k: B.shell(c, *args, **k)

    # ogien
    tongues = around(lambda u, v: leaf(u, v, 64, 2, 5, -15, 5.4), range(0, 360, 20)) + around(lambda u, v: leaf(u, v, 64, 2, -3, -9, 4), range(10, 370, 20))
    def fire(l):
        for d in tongues:
            hot = clip(-d / 3.4); l.add((0.35, 0.05, 0), inside(d - 1)); l.add(rgb(1 + 0 * X, 0.28 + 0.62 * hot, 0.04 + 0.45 * hot ** 2), inside(d))
        l.solid(np.abs(R - 66) - 2.4, (0.55, 0.2, 0.08))
    shell("orbfire", union(R - 68, *tongues), clip(0.35 + 0.35 * ball + 0.5 * c.noise(5, 7, 701) ** 1.3), fire, None, glow=lambda l: [glowing(l, d + 1.5, (1, 0.5, 0.1), 7, 0.5) for d in tongues])

    # lod
    shards = around(lambda u, v: spike(u, v, 64, 1, 0, -14, 6), range(0, 360, 45)) + around(lambda u, v: spike(u, v, 64, 1, 3, -8, 4.4), range(22, 382, 45))
    crack = np.min([np.abs(c.noise(4, 4, s, 2) - 0.5) for s in (702, 703)], 0)
    def ice(l):
        for d in shards: l.solid(d, (0.72, 0.9, 1), 0.45, 1.2)
    shell("orbice", union(R - 68, *shards), clip(ball + 0.4 * clip(1 - crack / 0.03)), ice, (0.62, 0.84, 1), glow=lambda l: [l.add((0.6, 0.9, 1), inside(d + 1.2, 2) * 0.5) for d in shards])

    # pustka: macki i oko u gory
    rng = np.random.default_rng(704)
    tent = []
    for i, deg in enumerate(range(20, 341, 20)):
        u, v = spin(deg)
        k = rng.uniform(-1, 1)
        pts = [(64 + 7 * k * np.sin(t * 3), 1 - 14 * t) for t in np.linspace(0, 1, 7)]
        tent.append(union(*[seg(u, v, *p, *r) - 3.6 * (1 - j / 6.4) for j, (p, r) in enumerate(zip(pts, pts[1:]))]))
    eye = np.maximum(disc(X, Y, 64, -9, 17), disc(X, Y, 64, 11, 17))
    def void(l):
        for d in tent: l.solid(d, (0.36, 0.2, 0.52), 0.18, 1.2)
        l.solid(np.abs(R - 66.5) - 2.8, (0.42, 0.25, 0.6)); l.solid(eye, (0.55, 0.34, 0.78)); l.add((0.06, 0.02, 0.09), inside(eye + 1.8)); l.add((0.9, 0.35, 1), inside(disc(X, Y, 64, 1, 4.6))); l.add(BLACK, inside(gem(X, Y, 64, 1, 1.5, 4.8)))
    shell("orbvoid", union(R - 69, eye, *tent), clip(0.25 + 0.3 * ball + 0.6 * c.noise(5, 5, 705, 4) ** 1.4), void, None, glow=lambda l: (glowing(l, disc(X, Y, 64, 1, 4), (0.85, 0.3, 1), 9, 0.9), l.add((0.6, 0.25, 1), clip(1 - np.abs(R - 65) / 5) ** 2 * 0.6)))

    # stal z nitami
    plates = [np.maximum(np.abs(R - 68.5) - 5.5, np.abs((ang + np.radians(o) + np.pi) % (np.pi / 2) - np.pi / 4) * 68 - 40) for o in (0,)]
    rivets = around(lambda u, v: disc(u, v, 64, -4.6, 2.2), range(0, 360, 30))
    bands = [np.maximum(np.abs(R - 68.5) - 7.4, d) for d in around(lambda u, v: box(u, v, 58, -14, 70, 6, 1), (0, 90, 180, 270))]
    def steel(l):
        l.solid(plates[0], B.STEEL)
        for d in bands: l.solid(d, (0.55, 0.58, 0.66))
        for d in rivets: l.solid(d, (0.92, 0.94, 1), dome=0.3)
    shell("orbsteel", R - 74, ball, steel, (0.4, 0.42, 0.48))

    # winorosl
    vine = np.abs(R - 68 - 3 * np.sin(ang * 9)) - 1.7
    vine2 = np.abs(R - 68 + 3 * np.sin(ang * 9)) - 1.7
    foliage = around(lambda u, v: leaf(u, v, 64, -4, 9, -9, 4.4), range(12, 372, 40)) + around(lambda u, v: leaf(u, v, 64, -3, -9, -7, 4), range(32, 392, 40))
    flowers = [(64 + 69 * np.cos(np.radians(t)), 64 + 69 * np.sin(np.radians(t))) for t in (-90, 30, 150)]
    def vines(l):
        l.solid(vine, (0.4, 0.28, 0.14)); l.solid(vine2, (0.5, 0.35, 0.18))
        for d in foliage: l.solid(d, (0.3, 0.72, 0.22))
        for x, y in flowers:
            for t in np.radians(range(0, 360, 72)): l.solid(disc(X, Y, x + 4.6 * np.cos(t), y + 4.6 * np.sin(t), 3.8), (1, 0.5, 0.72), 0.55, 1.15, 0.7)
            l.solid(disc(X, Y, x, y, 2.7), (1, 0.85, 0.3), line=0.6)
    shell("orbvine", union(R - 69, vine, vine2, *foliage, *[disc(X, Y, x, y, 8) for x, y in flowers]), ball * (0.9 + 0.14 * c.noise(8, 8, 706)), vines, None)

    # aniol: skrzydla obejmuja kule
    feathers = []
    for s in (-1, 1):
        for i, t in enumerate(np.linspace(62, -34, 11)):
            r = np.radians(t)
            x, y = 64 + s * 65 * np.cos(r), 64 + 65 * np.sin(r)
            feathers.append(leaf(X, Y, x, y, s * 14 * np.cos(r - 0.9), 14 * np.sin(r - 0.9) - 5, 4.6))
    halo = np.abs(np.hypot((X - 64) / 1, (Y + 7.5) * 3.2) - 20) - 2.4
    def angel(l):
        l.solid(np.abs(R - 66) - 2.4, GOLD)
        for d in feathers: l.solid(d, (0.97, 0.97, 1), 0.5, 1.08)
        l.solid(halo, (1, 0.85, 0.4), 0.7, 1.2, 0.7); l.solid(gem(X, Y, 64, 131, 7, 8), GOLD); l.jewel(X, Y, 64, 131, 4, 5, (0.3, 0.7, 1))
    shell("orbangel", union(R - 68, halo, *feathers), ball + 0.08, angel, None, glow=lambda l: glowing(l, halo, (1, 0.85, 0.4), 7))

    # smok: szpony i luski
    k = 9.0
    row = np.floor(Y / (k * 0.7))
    su, sv = (X + (row % 2) * k / 2) % k - k / 2, Y - row * k * 0.7
    scale = clip(np.hypot(su, sv - 0) / (k * 0.72))
    talons = around(lambda u, v: union(*[np.hypot(u - (64 + 13 * t * t), v - (-9 + 25 * t)) - 6.4 * (1 - t) ** 0.8 - 0.3 for t in np.linspace(0, 1, 16)]), (45, 135, 225, 315))
    ridge = around(lambda u, v: spike(u, v, 64, 0, 4, -11, 4.6), [d for d in range(0, 360, 15) if min(abs(d - x) for x in (45, 135, 225, 315)) > 12])
    def dragon(l):
        for d in ridge: l.solid(d, (0.55, 0.2, 0.12))
        l.solid(np.abs(R - 67) - 3.2, (0.62, 0.26, 0.15))
        for d in talons: l.solid(d, BONE)
    shell("orbdragon", union(R - 70, *talons, *ridge), clip(ball * (1.12 - 0.5 * scale ** 2)), dragon, None)

    # reaktor
    seg_ = (ang / (2 * np.pi) * 24) % 1 < 0.5
    lamps = around(lambda u, v: disc(u, v, 64, -5.5, 2.6), range(45, 405, 90))
    bolts = around(lambda u, v: box(u, v, 56, -13, 72, 3, 2), range(45, 405, 90))
    core = clip(1 - np.abs(R % 13 - 6.5) / 2.2) * clip(1 - R / 64)
    def reactor(l):
        l.solid(np.abs(R - 69) - 5, (0.95, 0.72, 0.1)); l.add(np.where(seg_[..., None], np.array([0.08, 0.08, 0.09]), np.array([0.95, 0.7, 0.08])), inside(np.abs(R - 69) - 3.8) * 0.92)
        for d in bolts: l.solid(d, (0.45, 0.47, 0.52))
        for d in lamps: l.add((0.4, 0.08, 0.04), inside(d))
    shell("orbreactor", union(R - 74, *bolts), clip(ball * 0.85 + 0.35 * core), reactor, None, glow=lambda l: [glowing(l, d, (1, 0.32, 0.08), 8) for d in lamps])

    # hologram: orbity i podzialka
    orbit = lambda deg, w: np.abs(np.hypot(spin(deg)[0] - 64, (spin(deg)[1] - 64) * 2.6) - 73) / 1.6 - w
    outside = R > 64.5
    marks = union(*around(lambda u, v: box(u, v, 63.2, -8, 64.8, -2.6), range(0, 360, 15)), *around(lambda u, v: box(u, v, 62.8, -12, 65.2, -2.6), range(0, 360, 90)))
    def holo(l):
        tube(l, inside, np.abs(R - 65.6), CYAN, core=0.7, halo=3); l.add((0.7, 0.98, 1), inside(marks))
        for deg in (24, -24): l.add(CYAN, inside(orbit(deg, 0.7)) * np.where(outside, 1, 0.35))
    shell("orbholo", R - 66, ball * (0.72 + 0.28 * (Y % 3.4 < 1.8)), holo, None, glow=lambda l: (tube(l, inside, np.abs(R - 65.6), CYAN, core=0.9, halo=6), l.add((0.7, 0.98, 1), inside(marks) * 0.7)))

    # toksyna: babelki i szlam na oprawie
    rng = np.random.default_rng(711)
    fizz = union(*[np.abs(disc(X, Y, x, y, r)) - 0.6 for x, y, r in zip(rng.uniform(10, 118, 40), rng.uniform(10, 122, 40), rng.uniform(2, 7, 40))])
    ooze = union(np.abs(R - 67) - 3, *[union(seg(X, Y, x, y, x, y + h, 2.4), disc(X, Y, x, y + h, 3.6)) for x, y, h in ((28, 122, 8), (47, 129, 7), (80, 129, 7), (101, 121, 9), (10, 103, 8), (118, 104, 7))])
    def toxic(l): l.solid(ooze, (0.42, 0.9, 0.16), 0.35, 1.15)
    shell("orbtoxic", union(R - 69, ooze), clip(0.3 + 0.5 * ball + 0.35 * inside(fizz, 1.2)), toxic, None, glow=lambda l: (l.add((0.5, 1, 0.2), clip(1 - np.abs(ooze) / 5) ** 2 * 0.55), l.add((0.8, 1, 0.5), inside(R - 62) * inside(fizz, 1.4) * 0.4)))

    # mechanizm
    teeth = np.maximum(R - 77, np.maximum(R - 70, -99) * 0 + np.where(np.abs((ang / (2 * np.pi) * 20) % 1 - 0.5) < 0.27, -99, R - 71))
    small = [disc(X, Y, x, y, 8) for x, y in ((14, 118), (114, 118))]
    def gear(l):
        l.solid(np.maximum(teeth, 65 - R), (0.78, 0.52, 0.24))
        for (x, y), d in zip(((14, 118), (114, 118)), small):
            r, t = np.hypot(X - x, Y - y), np.arctan2(Y - y, X - x)
            l.solid(r - 8 - 2.6 * (np.abs((t / (2 * np.pi) * 10) % 1 - 0.5) < 0.27), (0.9, 0.72, 0.36)); l.solid(disc(X, Y, x, y, 3), (0.4, 0.3, 0.2))
        for d in around(lambda u, v: disc(u, v, 64, -3.6, 1.6), range(0, 360, 36)): l.solid(d, (0.95, 0.85, 0.6), line=0.5)
    shell("orbgear", union(np.maximum(teeth, -99), *[d - 3 for d in small]), ball, gear, None)

    # galaktyka
    swirl = clip(0.5 + 0.5 * np.sin(2 * ang - R * 0.13)) ** 2 * clip(1.15 - R / 62)
    rng = np.random.default_rng(712)
    stars = union(*[disc(X, Y, x, y, r) for x, y, r in zip(rng.uniform(4, 124, 70), rng.uniform(4, 124, 70), rng.uniform(0.4, 1.3, 70))])
    moons = [(64 + 71 * np.cos(np.radians(t)), 64 + 71 * np.sin(np.radians(t)), r, col) for t, r, col in ((-50, 6.5, (0.95, 0.75, 0.5)), (110, 4.6, (0.5, 0.75, 1)), (200, 3.6, (1, 0.5, 0.6)))]
    def galaxy(l):
        l.solid(np.abs(R - 66) - 1.7, (0.62, 0.55, 0.9))
        l.add((0.7, 0.65, 1), inside(np.abs(R - 71) - 0.5) * 0.7)
        for x, y, r, col in moons: l.solid(disc(X, Y, x, y, r), col, 0.3, 1.1, 0.8, 0.3)
    shell("orbgalaxy", union(R - 68, *[disc(X, Y, x, y, r) for x, y, r, _ in moons]), clip(0.22 + 0.25 * ball + 0.75 * swirl + 0.8 * clip(1 - R / 14) + 0.7 * inside(stars)), galaxy, None,
          glow=lambda l: l.add((0.9, 0.85, 1), inside(R - 62) * clip(0.7 * swirl + clip(1 - R / 16) + inside(stars)) * 0.6))


# ---------------------------------------------------------------------------
# Rangi: smok (elite zloty, rare srebrny, rare elite srebrny ze zlotem) i czaszka bossa
# ---------------------------------------------------------------------------
def ranks():
    c = B.Canvas(128, 128, 64, 64, 4)
    U, V = c.X, c.Y
    X0, Y0 = c.X, c.Y
    disc, gem, seg, spike, leaf, union, inside = B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside
    curve = lambda pts, w0, w1: union(*[np.hypot(U - x, V - y) - (w0 + (w1 - w0) * i / (len(pts) - 1)) for i, (x, y) in enumerate(pts)])

    def poly(*pts):
        d = np.full_like(U, -1e9)
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            d = np.maximum(d, ((U - ax) * (by - ay) - (V - ay) * (bx - ax)) / np.hypot(bx - ax, by - ay))
        return d

    # smok z profilu, patrzy w lewo: szyja, duza glowa z rogami i skrzydlo. Glowa zajmuje pol znaku,
    # bo przy nameplacie ma on dwadziescia pare pikseli.
    U, V = X0 * 0.76 + 3, Y0 * 0.76 + 1
    t = np.linspace(0, 1, 60)
    neck = curve([(24 + 13 * s + 4 * np.sin(s * 5.0), 19 + 33 * s) for s in t], 5.6, 10)
    head = union(poly((2, 20), (9, 13.5), (24, 9.5), (32, 14), (31, 24), (20, 24.5), (4, 23.6)), disc(U, V, 25, 17, 7.6))
    jaw = poly((8, 26.6), (24, 24), (29, 27), (22, 31), (10, 29.4))
    horns = [curve([(25 + 19 * s, 11 - 13 * s + 5 * s * s) for s in t], 3.2, 0.4), curve([(30 + 17 * s, 16 - 6 * s + 3 * s * s) for s in t], 2.6, 0.4)]
    wing = np.maximum(poly((29, 40), (34, 6), (52, -1), (52, 42), (42, 48)), -union(disc(U, V, 55, 17, 7.5), disc(U, V, 54, 33, 7), disc(U, V, 48, 48, 6.5)))
    bones = union(seg(U, V, 34, 7, 51, 0, 1.4), seg(U, V, 35, 9, 48, 25, 1.1), seg(U, V, 35, 13, 46, 41, 1.1))
    fins = [spike(U, V, x, y, 9, -4, 3.4) for x, y in ((32, 26), (36, 34))]
    eye = gem(U, V, 20, 16.8, 4.2, 2.7)

    def dragon(name, body, membrane, horn):
        l = c.layer()
        l.solid(wing, membrane, 0.3, 1.05, 1.6)
        l.solid(np.maximum(bones, wing - 2), horn, 0.35, 1.15, 0.7)
        for d in fins: l.solid(d, horn, 0.35, 1.15)
        l.solid(neck, body, 0.3, 1.15, 1.6)
        l.add(BLACK, inside(neck) * (np.abs((V + U * 0.35) % 5 - 2.5) < 0.5) * 0.28)
        for d in horns: l.solid(d, horn, 0.4, 1.2, 1.3)
        l.solid(jaw, body, 0.3, 1.0, 1.4)
        l.solid(head, body, 0.4, 1.2, 1.5)
        l.add((0.1, 0.05, 0.02), inside(union(eye - 1, disc(U, V, 6.6, 18.6, 1.1))))
        l.add((1, 0.25, 0.1), inside(eye))
        l.write(name)
    dragon("rank_elite", (1, 0.74, 0.22), (0.8, 0.45, 0.12), (1, 0.9, 0.55))
    dragon("rank_rare", (0.82, 0.86, 0.94), (0.5, 0.55, 0.66), (0.97, 0.98, 1))
    dragon("rank_rareelite", (0.84, 0.88, 0.96), (0.95, 0.62, 0.14), (1, 0.82, 0.36))

    U, V = X0, Y0
    skull = union(disc(U, V, 32, 26, 21), B.box(U, V, 21, 34, 43, 55, 5))
    holes = union(disc(U, V, 24, 28, 5.8), disc(U, V, 40, 28, 5.8), gem(U, V, 32, 38, 3, 4.4), *[seg(U, V, x, 48, x, 55, 0.7) for x in (26.5, 32, 37.5)])
    spikes = [curve([(32 + s * (17 + 14 * k), 14 - 22 * k + 6 * k * k) for k in t], 4.4, 0.5) for s in (-1, 1)]
    l = c.layer()
    for d in spikes: l.solid(d, (0.6, 0.12, 0.1), 0.35, 1.15, 1.4)
    l.solid(skull, (0.98, 0.9, 0.78), 0.4, 1.08, 1.8)
    l.add((0.1, 0.02, 0.02), inside(holes, 1))
    l.add((1, 0.2, 0.08), inside(union(disc(U, V, 24, 28, 2.4), disc(U, V, 40, 28, 2.4)), 1.4))
    l.write("rank_boss")


if __name__ == "__main__":
    bars()
    sides()
    orbs()
    ranks()
