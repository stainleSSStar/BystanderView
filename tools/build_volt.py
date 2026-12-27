"""Rysuje style z wersji 1.8.0: piec neonowych motywow, kazdy jako pasek, luk i kula.

    pip install pillow numpy
    python tools/build_volt.py

Motywy: czaszka, skrzydla, nitro, arkada, ogien. Warstwy jak w build_deep.py i build_side.py.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_deep as D
import build_side as B
from build_forge import Orb
from build_neon import AMBER, CYAN, LIME, PINK, VIOLET, tube

clip = D.clip
box, disc, gem, seg, leaf, union = B.box, B.disc, B.gem, B.seg, B.leaf, B.union
ORANGE, DARK = (1, 0.42, 0.06), (0.05, 0.045, 0.08)


def blend(a, b, t):
    t = clip(t)[..., None]
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


# Ksztalty wspolne: (u, v) wzgledem srodka, v w dol, k = skala
def skull(u, v, k):
    head = union(disc(u, v, 0, -1.2 * k, 4.4 * k), box(u, v, -2.5 * k, 1.5 * k, 2.5 * k, 5.2 * k, 0.8 * k))
    eyes = union(gem(u, v, -1.8 * k, -0.7 * k, 1.5 * k, 1.3 * k), gem(u, v, 1.8 * k, -0.7 * k, 1.5 * k, 1.3 * k))
    teeth = union(*[seg(u, v, x * k, 3.4 * k, x * k, 5 * k) for x in (-0.9, 0.9)], seg(u, v, 0, 1.2 * k, 0, 1.9 * k))
    return head, eyes, teeth


INVADER = ("..#.....#..", "...#...#...", "..#######..", ".##.###.##.", "###########", "#.#######.#", "#.#.....#.#", "...##.##...")


def invader(u, v, k):
    """k = bok piksela."""
    return union(*[box(u, v, (x - 5.5) * k, (y - 4) * k, (x - 4.5) * k, (y - 3) * k) for y, row in enumerate(INVADER) for x, p in enumerate(row) if p == "#"])


def chevron(u, v, k, thick):
    """Grot w prawo."""
    return union(seg(u, v, -0.5 * k, -k, 0.5 * k, 0), seg(u, v, 0.5 * k, 0, -0.5 * k, k)) - thick


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, C, inside, noise = D.X, D.Y, D.T, D.C, D.inside, D.noise
    make = lambda key, *args, **k: D.make(key, *args, **{"back": 0.03, "gloss": 0.16, "rim": 0.1, **k})
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.3, "halo": 1.3, **k})
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.6)
    ring = lambda m, r=0.8: D.box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])
    soft = clip(0.52 + 0.48 * (1 - T))
    mid = np.abs(X - 60) / 60                                           # 0 srodek, 1 konce

    # czaszka: na koncach, z kosci tylko kontur
    head, eyes, teeth = [twin(d) for d in skull(X + 6.4, Y - 6, 1.28)]
    line = np.where(head > 0.2, np.abs(ring(1.3)), 99)
    bones = twin(union(seg(X, Y, 9, -2.8, 24, -2.8), disc(X, Y, 9, -3.6, 0.5), disc(X, Y, 9, -2, 0.5), seg(X, Y, 9, 14.8, 24, 14.8), disc(X, Y, 9, 15.6, 0.5), disc(X, Y, 9, 14, 0.5)))
    def bone(l, **k): neon(l, line, VIOLET, **k); neon(l, bones, VIOLET, **k); neon(l, np.abs(head), LIME, **k)
    make("neonskull", union(ring(1.8), head - 0.4, bones - 0.6), base, soft * (0.88 + 0.12 * noise(24, 3, 901)), trim=lambda l: (bone(l), l.add(LIME, inside(teeth - 0.22)), l.add(PINK, inside(eyes)), l.add((1, 0.85, 0.95), inside(eyes + 0.8))),
         glow=lambda l: (bone(l, core=0.1, halo=2.8, power=0.6), neon(l, eyes, PINK, core=0, halo=3, power=0.9)))

    # skrzydla: puste piora z rurek
    quills = [twin(leaf(X, Y, *q)) for q in ((0.5, 10.6, -9.5, 6.2, 1.6), (0, 8.4, -13, 3, 1.9), (0, 6, -13.6, -2, 1.9), (0.4, 3.6, -11.6, -6.6, 1.9), (2.6, 1.6, -7.4, -8, 1.6))]
    tint = blend(PINK, CYAN, clip((mid - 0.55) / 0.45))
    side = union(*[np.abs(d) for d in quills])
    def wing(l, **k):
        neon(l, np.abs(ring(1.3)), tint, **k)
        for i, d in enumerate(quills): neon(l, np.abs(d), (CYAN, PINK)[i % 2], **k)
    make("neonwing", union(ring(1.8), *quills), base, soft, trim=wing, glow=lambda l: wing(l, core=0.1, halo=2.6, power=0.55))

    # nitro: sciety pasek i groty, ktore gra zapala po kolei
    slant = D.poly((-3.6, -1.5), (121.6, -1.5), (123.6, 0.6), (123.6, 13.5), (-1.6, 13.5), (-3.6, 11.4))
    tips = [twin(chevron(-(X + x), Y - 6, k, 0.75)) for x, k in ((5.6, 6.2), (8.8, 5), (11.6, 3.8))]
    dashes = union(*[D.poly((x, 14.6), (x + 5, 14.6), (x + 6.4, 16.4), (x + 1.4, 16.4)) for x in range(30, 84, 8)], *[D.poly((x + 1.4, -4.4), (x + 6.4, -4.4), (x + 5, -2.6), (x, -2.6)) for x in range(30, 84, 8)])
    edge = np.where(union(*tips) > 0.5, np.abs(slant), 99)
    def nitro(l):
        neon(l, edge, ORANGE)
        for d, colr in zip(tips, (ORANGE, AMBER, CYAN)): l.add(colr, clip(1 - np.maximum(d, 0) / 1.6) ** 2 * 0.5); l.add(colr, inside(d)); l.add((1, 1, 0.92), inside(d + 0.5))
        l.add(CYAN, inside(dashes) * 0.9)
    make("nitro", union(slant - 0.4, dashes - 0.4, *[d - 0.3 for d in tips]), base, clip(soft * (0.84 + 0.16 * ((X + Y * 0.8) % 12 < 7.5))), trim=nitro,
         glow=lambda l: ([neon(l, d, colr, core=0, halo=2.6, power=0.9) for d, colr in zip(tips, (ORANGE, AMBER, CYAN))], neon(l, edge, ORANGE, core=0.1, halo=2.4, power=0.6), neon(l, dashes, CYAN, core=0, halo=2, power=0.8)))

    # arkada: najezdzcy z pikseli i kropki do zjedzenia
    alien = twin(invader(X + 7.6, Y - 6, 1.06))
    pixel = lambda y0: np.maximum(np.maximum(np.abs((X % 6) - 3), np.abs(Y - y0)) - 0.6, np.abs(X - 60) - 57)
    pips, stairs = union(pixel(-3.4), pixel(15.4)), np.abs(ring(1.4, 0)) - 0.42
    big = twin(union(*[box(X, Y, 11, y - 1, 13, y + 1) for y in (-3.4, 15.4)]))
    make("arcade", union(ring(2), alien - 0.3, pips - 0.3, big - 0.3), base, clip((0.6 + 0.4 * (1 - np.floor(T * 5) / 5)) * (0.86 + 0.14 * (X % 3 < 2.6))), trim=lambda l: (l.add((0.25, 0.4, 1), clip(1 - np.maximum(stairs, 0) / 1.2) ** 2 * 0.5), l.add((0.35, 0.5, 1), inside(stairs)), l.add(AMBER, inside(pips)), l.add(PINK, inside(big)), l.add(LIME, inside(alien))),
         glow=lambda l: (neon(l, alien, LIME, core=0, halo=2.2, power=0.7), neon(l, union(pips, big), AMBER, core=0, halo=1.8, power=0.7), neon(l, stairs, (0.3, 0.45, 1), core=0, halo=1.9, power=0.6)))

    # ogien: kontury plomieni na gorze i na koncach
    rng = np.random.default_rng(902)
    tongue = [leaf(X, Y, x, -0.6, -2.2 + rng.uniform(-0.8, 0.8), -h, 1.7) for x, h in zip(np.arange(6, 60, 5.3), 3.4 + 3 * np.abs(np.sin(np.arange(11) * 1.7)))]
    tongue = [twin(d) for d in tongue] + [twin(leaf(X, Y, 0, y, dx, dy, w)) for y, dx, dy, w in ((10.6, -8.6, 3.4, 1.5), (8, -12, -0.4, 2), (4.8, -13, -4.6, 2.1), (1.6, -8.4, -8, 2))]
    flame = union(*tongue)
    heat = blend(AMBER, PINK, clip((5 - Y) / 9 + mid * 0.35))
    body = union(ring(1.1), flame)
    def fire(l, **k): neon(l, np.abs(body), heat, **k)
    make("neonfire", body - 0.4, base, clip(0.58 + 0.42 * (1 - T) + 0.22 * (noise(24, 4, 903) - 0.5)), trim=lambda l: (l.add(ORANGE, inside(flame) * inside(-ring(1.1)) * 0.22), fire(l), neon(l, np.where(ring(1.1) < 0, 99, np.abs(flame + 1.05)), AMBER, core=0.12, halo=0.7)), glow=lambda l: fire(l, core=0.1, halo=3, power=0.65))


# ---------------------------------------------------------------------------
# Boczne: q w poprzek (0 = zewnetrzna krawedz), a wzdluz
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    Y, inside, ramp, T = c.Y, B.inside, B.ramp, 11
    q, a, L = c.arc(46, 14)
    flat = np.maximum(-Y, Y - 256)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.8, "halo": 3.4, **k})
    end = np.maximum(flat, np.abs(a) - L)
    inner = np.maximum(np.maximum(-q, q - T), end)
    outer = np.maximum(np.maximum(-q - 2.6, q - T - 2.6), end - 2.6)
    rail = np.where(np.abs(a) < L + 1.4, np.abs(np.maximum(np.maximum(-q - 1.5, q - T - 1.5), np.abs(a) - L)), 99)
    keep = lambda d: np.maximum(d, -inner)                              # ozdoby nie zaslaniaja wypelnienia
    make = lambda key, outer_, light, trim, glow: B.make(c, key, outer_, inner, q / T, light, trim, None, 0.03, 0.22, glow=glow)

    parts = [skull(q + 9, a - y, k) for y, k in ((0, 1.7), (-L * 0.62, 1.15), (L * 0.62, 1.15))]
    head, eyes, teeth = [union(*[p[i] for p in parts]) for i in range(3)]
    line = np.where(head > 0.8, rail, 99)
    def bone(l, **k): neon(l, line, VIOLET, **k); neon(l, np.abs(head), LIME, **k)
    make("sideneonskull", union(outer, head - 1), ramp(q / T) * (0.88 + 0.14 * c.noise(5, 14, 911)), lambda l: (bone(l), l.add(LIME, inside(teeth - 0.4)), l.add(PINK, inside(eyes))),
         lambda l: (bone(l, core=0.4, halo=7, power=0.55), neon(l, eyes, PINK, core=0, halo=6, power=0.9)))

    quill = [leaf(q, a, -2, y, -15 - 3 * np.cos(y / L * 1.4), -15, 4.6) for y in np.arange(-L + 24, L - 2, 15)]
    tint = blend(CYAN, PINK, (a + L) / (2 * L))
    def wing(l, **k): neon(l, rail, tint, **k); neon(l, union(*[np.abs(d) for d in quill]), tint, **k)
    make("sideneonwing", union(outer, *quill), ramp(q / T), wing, lambda l: wing(l, core=0.4, halo=7, power=0.55))

    rows = [(y, colr) for y, colr in zip(np.arange(-L + 22, L - 10, 16), (CYAN, AMBER, ORANGE) * 6)]
    arrows = [(union(seg(q, a, -12, y + 7, -7.6, y - 1), seg(q, a, -7.6, y - 1, -3.6, y + 7)) - 1.4, colr) for y, colr in rows]
    streak = np.maximum(np.abs(q - T - 4.4) - 0.9, np.maximum(np.abs((a % 26) - 13) - 9, np.abs(a) - L + 8))
    make("sidenitro", union(outer, streak - 0.8, *[d - 0.8 for d, _ in arrows]), clip(ramp(q / T) * (0.86 + 0.14 * ((a + q) % 20 < 13))),
         lambda l: (neon(l, rail, ORANGE), l.add(CYAN, inside(streak)), [(neon(l, d, colr, core=0, halo=3), l.add(colr, inside(d)), l.add((1, 1, 0.92), inside(d + 0.9))) for d, colr in arrows]),
         lambda l: (neon(l, rail, ORANGE, core=0.4, halo=6, power=0.5), [neon(l, d, colr, core=0, halo=6, power=0.9) for d, colr in arrows]))

    alien = union(*[invader(q + 9.6, a - y, k) for y, k in ((-L * 0.62, 1.05), (0, 1.35), (L * 0.62, 1.05))])
    pips = np.where(np.minimum.reduce([np.abs(a - y) for y in (-L * 0.62, 0, L * 0.62)]) > 10, np.maximum(np.maximum(np.abs((a % 9) - 4.5), np.abs(q + 6)) - 1.2, np.abs(a) - L + 4), 99)
    blue = rail - 0.9
    make("sidearcade", union(outer, alien - 0.8, pips - 0.8), clip(ramp(q / T) * (0.86 + 0.14 * (a % 7 < 6))), lambda l: (neon(l, blue, (0.3, 0.45, 1), core=0), l.add((0.35, 0.5, 1), inside(blue)), l.add(AMBER, inside(pips)), l.add(LIME, inside(alien))),
         lambda l: (neon(l, alien, LIME, core=0, halo=5, power=0.7), neon(l, pips, AMBER, core=0, halo=4, power=0.7), neon(l, blue, (0.3, 0.45, 1), core=0, halo=5, power=0.5)))

    flame = union(*[leaf(q, a, 1, y, -10 - 6 * np.abs(np.sin(i * 1.9)), -13, 4.4) for i, y in enumerate(np.arange(-L + 18, L - 1, 9.4))])
    body = union(np.maximum(np.maximum(-q - 1.5, q - T - 1.5), np.abs(a) - L), np.maximum(flame, np.abs(a) - L - 2))
    heat = blend(AMBER, PINK, (-q - 1) / 12)
    core_ = np.where(q < -2.5, np.abs(flame + 2.4), 99)
    make("sideneonfire", union(outer, body - 1), clip(ramp(q / T) + 0.24 * (c.noise(5, 16, 912) - 0.5)), lambda l: (l.add(ORANGE, inside(keep(body)) * 0.2), neon(l, np.abs(body), heat), neon(l, core_, AMBER, core=0.4, halo=1.8)),
         lambda l: neon(l, np.abs(body), heat, core=0.4, halo=8, power=0.65))


# ---------------------------------------------------------------------------
# Kule
# ---------------------------------------------------------------------------
def orbs():
    o = Orb()
    c, X, Y, R, ang, ball, spin, around, inside = o.c, o.X, o.Y, o.R, o.ang, o.ball, o.spin, o.around, B.inside
    neon = lambda l, d, col, **k: tube(l, inside, d, col, **{"core": 0.8, "halo": 3, **k})
    shell = lambda key, outer, light, trim, glow: B.shell(c, key, outer, light, trim, None, glow=glow)
    rim = np.abs(R - 66)

    parts = [skull(*(lambda u, v: (u - 64, v + 4))(*spin(d)), k) for d, k in ((0, 1.55), (120, 1.3), (240, 1.3))]
    head, eyes, teeth = [union(*[p[i] for p in parts]) for i in range(3)]
    line = np.where(head > 0.8, rim, 99)
    outer_ring = np.where((head > 2) & (np.abs((ang / (2 * np.pi) * 24) % 1 - 0.5) < 0.3), np.abs(R - 71.5), 99)
    def bone(l, **k): neon(l, line, VIOLET, **k); neon(l, outer_ring, VIOLET, **{**k, "core": 0.6}); neon(l, np.abs(head), LIME, **k)
    shell("orbneonskull", union(R - 68, head - 1, outer_ring - 1.4), ball * (0.86 + 0.2 * c.noise(7, 7, 921)), lambda l: (bone(l), l.add(LIME, inside(teeth - 0.4)), l.add(PINK, inside(eyes))), lambda l: (bone(l, core=0.4, halo=7, power=0.55), neon(l, eyes, PINK, core=0, halo=6, power=0.9)))

    # dlugie piora zawiniete ku gorze, u gory i na dole wolne
    quill = []
    for s in (-1, 1):
        u = 64 + s * (X - 64)
        for t in np.radians(range(-50, 62, 14)): quill.append(leaf(u, Y, 64 + 63 * np.cos(t), 64 + 63 * np.sin(t), 25 * np.cos(t - 1.05), 25 * np.sin(t - 1.05), 4.6))
    quill = [np.maximum(d, 65 - R) for d in quill]
    tint = blend(CYAN, PINK, Y / 128)
    def wing(l, **k): neon(l, rim, tint, **k); neon(l, union(*[np.abs(d) for d in quill]), blend(PINK, CYAN, Y / 128), **k)
    shell("orbneonwing", union(R - 68, *quill), ball, wing, lambda l: wing(l, core=0.4, halo=7, power=0.55))

    # obrotomierz: podzialka przechodzi w czerwone pole, groty na dole
    sweep = ((ang - np.pi / 2) % (2 * np.pi)) / (2 * np.pi)              # 0 na dole, rosnie zgodnie z zegarem
    scale = (sweep > 0.12) & (sweep < 0.88)
    step = np.abs((sweep * 60) % 1 - 0.5) * 2 * np.pi * 72 / 60
    ticks = np.where(scale, np.maximum(step - 1.5, np.abs(R - 72.4) - 3 - 1.2 * (sweep * 12 % 1 < 0.2)), 99)
    heat = np.where((sweep > 0.68)[..., None], np.asarray((1, 0.14, 0.1)), blend(CYAN, ORANGE, (sweep - 0.12) / 0.5))
    arrows = union(*[union(seg(X, Y, 64 - w, y - 4, 64, y), seg(X, Y, 64, y, 64 + w, y - 4)) for w, y in ((12, 134), (8, 139))]) - 1.3
    shell("orbnitro", union(R - 68, ticks - 1.2, arrows - 0.8), ball * (0.9 + 0.1 * (np.abs(R % 14 - 7) < 6)), lambda l: (neon(l, rim, ORANGE), l.add(heat, inside(ticks)), l.add(AMBER, inside(arrows))), lambda l: (neon(l, rim, ORANGE, core=0.4, halo=7, power=0.5), l.add(heat, clip(1 - np.maximum(ticks, 0) / 5) ** 2 * 0.7), neon(l, arrows, AMBER, core=0, halo=5, power=0.8)))

    # arkada: oprawa z pikseli
    px = 3.4
    PX, PY = np.floor((X - 64) / px + 0.5) * px, np.floor((Y - 64) / px + 0.5) * px
    PR = np.hypot(PX, PY)
    blocks = np.where((PR > 65.2) & (PR < 69.4) & (R > 63.5), -1.0, 1.0)
    gap = inside(np.maximum(np.abs((X - 64) - PX), np.abs((Y - 64) - PY)) - px / 2 + 0.35, 0.6)
    alien = union(*[invader(X - x, Y - y, k) for x, y, k in ((64, -3.6, 1.5), (3, 112, 1.15), (125, 112, 1.15))])
    dots = np.where(alien > 3, union(*around(lambda u, v: box(u, v, 62.6, -11.4, 65.4, -8.6), range(0, 360, 15))), 99)
    shell("orbarcade", union(R - 69, alien - 0.8, dots - 0.8), ball * (0.8 + 0.2 * gap), lambda l: (l.add((0.35, 0.5, 1), clip(-blocks) * gap * (alien > 0.6)), l.add(AMBER, inside(dots)), l.add(LIME, inside(alien))),
          lambda l: (neon(l, alien, LIME, core=0, halo=5, power=0.7), neon(l, dots, AMBER, core=0, halo=4, power=0.7), l.add((0.3, 0.45, 1), clip(1 - np.abs(R - 67.3) / 6) ** 2 * 0.5)))

    # ogien: plomienie wokol, wszystkie ida w gore
    flame = []
    for i, t in enumerate(np.radians(np.arange(0, 360, 15))):
        up = 0.5 - 0.5 * np.sin(t)                                      # 1 u gory, 0 na dole
        side = np.cos(t)
        flame.append(leaf(X, Y, 64 + 63 * np.cos(t), 64 + 63 * np.sin(t), side * (9 + 2 * (i % 2)), (9 if np.sin(t) > 0.3 else -5) * np.sin(t) * (1 if np.sin(t) > 0.3 else -1) * 0.6 - 9 * up - 3 * (i % 2), 4.6))
    body = union(R - 66, *flame)
    warm = blend(AMBER, PINK, (R - 66) / 12)
    core_ = np.where(R > 67, np.abs(union(*flame) + 2.2), 99)
    shell("orbneonfire", body - 1, clip(ball * 0.85 + 0.32 * c.noise(5, 6, 922) * clip(R / 64)), lambda l: (l.add(ORANGE, inside(np.maximum(body, 65 - R)) * 0.2), neon(l, np.abs(body), warm), neon(l, core_, AMBER, core=0.4, halo=1.6)), lambda l: neon(l, np.abs(body), warm, core=0.4, halo=6, power=0.6))


def draw(part): part()


if __name__ == "__main__":
    with ProcessPoolExecutor(3) as pool: list(pool.map(draw, (bars, sides, orbs)))
