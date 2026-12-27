"""Rysuje style z wersji 1.7.0: zlote, stalowe i cyberpunkowe paski, luki i kule.

    pip install pillow numpy
    python tools/build_forge.py

Warstwy jak w build_deep.py, build_side.py i build_neon.py. Pasujace ramki czatu rysuje build_chat.py.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_deep as D
import build_side as B
from build_neon import AMBER, CYAN, LIME, PINK, RED, rgb, tube

clip, BLACK, WHITE = D.clip, D.BLACK, D.WHITE
GOLD, STEEL, BONE = B.GOLD, B.STEEL, B.BONE
DARK, INK, YELLOW = (0.3, 0.32, 0.37), (0.1, 0.095, 0.11), (0.99, 0.86, 0.08)
PALE = (1, 0.88, 0.5)                                       # jasniejsze zloto na drobne ozdoby


def mirror(t):
    """Chrom: jasne niebo, ciemny horyzont, odbicie ziemi. t 0-1 z gory na dol."""
    return np.stack([np.interp(t, (0, 0.3, 0.46, 0.52, 0.75, 1), v) for v in ((0.75, 1, 0.8, 0.16, 0.55, 0.95), (0.85, 1, 0.86, 0.17, 0.56, 0.96), (1, 1, 0.98, 0.24, 0.62, 1))], -1)


def mist(noise, k):
    """Slojowany wzor damastu."""
    return 0.62 + 0.38 * np.sin(k + 9 * noise) * 1.0


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12 z build_deep.py
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, C = D.X, D.Y, D.T, D.C
    box, disc, seg, poly, gem, leaf, union, inside, solid, noise = D.box, D.disc, D.seg, D.poly, D.gem, D.leaf, D.union, D.inside, D.solid, D.noise

    def make(key, *args, frame=None, **k): D.make(key, *args, frame=None if frame is None else (np.asarray(frame, float), 0.28, 1.2), **k)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **k)
    base, fade = box(0.9, 0.9, 119.1, 11.1, 0.6), 1 - 0.45 * T ** 1.25
    ring = lambda m, r=0.8: box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])                          # lewa ozdoba powtorzona po prawej
    blade = lambda x, y, dx, dy, w: np.maximum(leaf(x, y, dx, dy, w), -1e9)

    # zlote skrzydla
    wing = [twin(leaf(x, y, dx, dy, w)) for x, y, dx, dy, w in ((1, 11, -9, 6, 1.5), (0.5, 9.5, -12, 3.6, 1.7), (0, 7.6, -13.4, 0.4, 1.8), (0, 5.6, -13, -4, 1.8), (0.6, 3.6, -10.6, -7.4, 1.8), (2.4, 2.2, -6.6, -7.6, 1.6))]
    def wings(l):
        for d in wing: solid(l, d, GOLD, 0.3, 1.25)
        for x in (0.6, 119.4): solid(l, gem(x, 6, 3.2, 6.4), PALE); solid(l, gem(x, 6, 1.6, 3.6), (0.8, 0.05, 0.08), 0.4, 1.3, 0.3)
    make("goldwing", union(ring(1.2), *wing), base, fade, trim=wings, frame=GOLD, gloss=0.3)

    # zlote slonce
    rays = [twin(leaf(-4 + 3.6 * np.cos(t), 6 + 3.6 * np.sin(t), 5.6 * k * np.cos(t), 5.6 * k * np.sin(t), 1.0)) for t, k in zip(np.radians(np.arange(75, 290, 21)), (1, 0.8) * 6)]
    def sun(l):
        for d in rays: solid(l, d, GOLD, 0.35, 1.25, 0.4)
        solid(l, twin(disc(-4, 6, 4.4)), GOLD); solid(l, twin(disc(-4, 6, 2.9)), (1, 0.45, 0.06), 0.5, 1.3, 0.3)
        l.add((1, 0.9, 0.55), inside(twin(disc(-4.4, 5.4, 1.1)), 1.2))
    make("goldsun", union(ring(1.2), twin(disc(-4, 6, 4.6)), *rays), base, fade * (0.88 + 0.12 * noise(20, 3, 801)), trim=sun, frame=GOLD, gloss=0.3, glow=lambda l: neon(l, twin(disc(-4, 6, 2)), (1, 0.6, 0.12), core=0, halo=4.5, power=0.9))

    # wawrzyn
    sprig = []
    for i, x in enumerate(np.arange(8, 58, 5.2)):
        for y, s in ((-0.9, -1), (12.9, 1)): sprig.append(twin(leaf(x, y, -5.6, s * (2.6 + 0.5 * (i % 2)), 1.15)))
    ends = [twin(leaf(1, 6 + s * 2, -9, s * 5.4, 1.7)) for s in (-1, 1)] + [twin(leaf(0.5, 6, -10, 0, 1.6))]
    def laurel(l):
        for d in sprig + ends: solid(l, d, PALE, 0.3, 1.2, 0.4)
        for y in (-1.4, 13.4): solid(l, gem(60, y, 4.6, 2.6), GOLD); solid(l, gem(60, y, 2.4, 1.3), (0.1, 0.6, 0.25), 0.4, 1.3, 0.2)
    make("laurel", union(ring(0.9), *sprig, *ends), base, fade, trim=laurel, frame=GOLD, gloss=0.32)

    # filigran: rzad zawijasow z perlami
    p = 10.0
    u = (X + p / 2) % p - p / 2
    curls = [np.maximum(np.abs(np.hypot(u - s * 1.9, Y - y) - 1.7) - 0.42, np.abs(X - 60) - 60) for y in (-2.1, 14.1) for s in (-1, 1)]
    pearl = np.maximum(np.minimum(np.hypot(u, Y + 3.2), np.hypot(u, Y - 15.2)) - 0.85, np.abs(X - 60) - 56)
    tips = [twin(np.abs(disc(-3.6, 6 + s * 3.2, 2.7)) - 0.5) for s in (-1, 1)] + [twin(leaf(-1, 6, -11, 0, 1.5))]
    def filigree(l):
        for d in curls + tips: solid(l, d, GOLD, 0.4, 1.25, 0.35)
        solid(l, pearl, (1, 0.97, 0.9), 0.55, 1.1, 0.3)
    make("filigree", union(ring(0.8), pearl, *curls, *tips), base, fade, trim=filigree, frame=GOLD, gloss=0.3)

    # czarne zloto: laka i linie art deco
    lines = union(np.abs(ring(2.1, 0)) - 0.22, np.abs(ring(0.2, 0)) - 0.2)
    fan = union(*[twin(np.maximum(np.abs(disc(-2.2, 6, r)) - 0.28, X + 2.2)) for r in (3.4, 5.4, 7.4, 9.4)])
    spokes = union(*[twin(seg(-2.2, 6, -2.2 + 10.2 * np.cos(t), 6 + 10.2 * np.sin(t), 0.18)) for t in np.radians((130, 155, 180, 205, 230))])
    shield = union(ring(2.4, 0), twin(np.maximum(disc(-2.2, 6, 10), X + 2.2)))
    make("goldink", shield, base, fade, trim=lambda l: solid(l, union(lines, fan, spokes), GOLD, 0.55, 1.2, 0.2), frame=INK, gloss=0.24)

    # ostrza
    knife = [twin(leaf(4, 6, -17.6, 0, 3.3)), twin(leaf(3, 3, -13, -7.6, 2.1)), twin(leaf(3, 9, -13, 7.6, 2.1))]
    def knives(l):
        for d in knife[1:] + knife[:1]: solid(l, d, STEEL, 0.25, 1.2)
        l.add((0.1, 0.1, 0.13), inside(twin(seg(-11, 6, 0, 6, 0.12)), 0.3) * 0.8)
        solid(l, twin(box(0, -2.6, 3.4, 14.6, 0.7)), DARK, 0.3, 1.5)
        for y in (0, 12): solid(l, twin(disc(1.7, y, 0.9)), (0.95, 0.97, 1), 0.4, 1.2, 0.3)
    make("steelblade", union(ring(1.2), *knife, twin(box(0, -2.6, 3.4, 14.6, 0.7))), base, fade, trim=knives, frame=STEEL, gloss=0.28)

    # pancerz z zachodzacych plyt
    w = 15.0
    v = (X % w) / w
    plate = np.maximum(ring(3.2, 0.6), -box(-0.4, -0.4, 120.4, 12.4, 0.4))
    tone = np.asarray(STEEL)[None, None] * (0.55 + 0.55 * v)[..., None] * (0.86 + 0.28 * noise(80, 5, 802))[..., None]
    rivet = np.maximum(np.hypot((X % w) - w + 2.4, np.minimum(np.abs(Y + 1.8), np.abs(Y - 13.8))) - 0.62, np.abs(X - 60) - 61)
    collar = twin(poly((-9.4, 6), (-4.6, -4.4), (0.2, -4.4), (0.2, 16.4), (-4.6, 16.4)))
    def armor(l):
        lit = 0.25 + 0.95 * D.bevel(plate) ** 1.2
        l.add(BLACK, inside(plate - 0.5)); l.add(clip(tone * lit[..., None]), inside(plate)); l.add(BLACK, inside(plate) * clip(1 - v / 0.05) * 0.85)
        solid(l, collar, STEEL, 0.22, 1.15); solid(l, twin(poly((-6.6, 6), (-3.6, 0), (-1.6, 0), (-1.6, 12), (-3.6, 12))), DARK, 0.4, 1.3, 0.3)
        solid(l, rivet, (0.95, 0.97, 1), 0.4, 1.2, 0.35)
    make("steelplate", union(ring(3.2, 0.6), collar), base, fade, trim=armor, gloss=0.24)

    # kolczasta stal
    s = 7.5
    d0 = np.abs((X % s) - s / 2)
    thorns = np.maximum((d0 + (np.abs(Y - 6) - 7) * 0.42 - 1.75) * 0.9, np.maximum(6.4 - np.abs(Y - 6), np.abs(X - 60) - 59.5))
    side = [twin(leaf(1.4, y, dx, dy, 1.7)) for y, dx, dy in ((2, -8.6, -6), (6, -13.6, 0), (10, -8.6, 6))]
    def spikes(l):
        for d in [thorns] + side: solid(l, d, (0.7, 0.73, 0.8), 0.22, 1.25)
    make("steelspike", union(ring(1.6), thorns, *side), base, fade, trim=spikes, frame=(0.52, 0.55, 0.62), gloss=0.24)

    # ciemna stal z zarem w szczelinach
    hull = union(ring(2, 0.3), twin(poly((-11, 9), (-7, -3.6), (3, -3.6), (3, 15.6), (-4, 15.6))), poly((42, 1), (46, -4), (74, -4), (78, 1)), poly((42, 11), (78, 11), (74, 16), (46, 16)))
    slits = union(twin(seg(-6.4, 9.2, -4.6, 1.6, 0.42)), twin(seg(-3.6, 10.8, -1.6, 1.6, 0.42)), seg(49, -2, 71, -2, 0.36), seg(49, 14, 71, 14, 0.36))
    make("darksteel", hull, base, fade, frame=np.asarray(DARK)[None, None] * (0.8 + 0.5 * noise(70, 6, 803))[..., None], trim=lambda l: neon(l, slits, (1, 0.28, 0.06), core=0.2, halo=0.9), gloss=0.2, glow=lambda l: neon(l, slits, (1, 0.25, 0.05), core=0.15, halo=2.6, power=0.9))

    # damast
    grain = noise(16, 5, 804, 2)
    damask = np.asarray((0.8, 0.83, 0.9))[None, None] * mist(grain, X * 0.35 + Y * 1.2)[..., None]
    guard = [twin(box(-3.4, -4.4, 0.4, 16.4, 1.6)), twin(disc(-8.4, 6, 3.2)), twin(box(-7, 4, -2, 8, 0.6))]
    def damascus(l):
        solid(l, guard[2], (0.42, 0.2, 0.12)); solid(l, guard[0], GOLD); solid(l, guard[1], GOLD); solid(l, twin(disc(-8.4, 6, 1.7)), (0.1, 0.35, 0.85), 0.4, 1.4, 0.3)
    make("damascus", union(ring(2.8, 1.2), *guard), base, fade, trim=damascus, frame=damask, gloss=0.26)

    # chrom
    shell = union(box(-9, -2.8, 129, 14.8, 8.8), ring(2.4, 2))
    def chrome(l):
        rim = np.maximum(shell, -base)
        l.add(BLACK, inside(rim - 0.5)); l.add(mirror(clip((Y + 2.8) / 17.6)), inside(rim)); l.add(BLACK, inside(np.abs(rim) - 0.2, 0.5) * 0.5)
        l.add(WHITE, inside(twin(gem(-4.4, 0.8, 1.6, 1.6)), 0.8)); solid(l, twin(disc(-3.6, 6, 2.2)), (0.1, 0.11, 0.14)); l.add(CYAN, inside(twin(disc(-3.6, 6, 1.1)), 0.6))
    make("chrome", shell, base, fade, trim=chrome, gloss=0.5, glow=lambda l: neon(l, twin(disc(-3.6, 6, 0.8)), CYAN, core=0, halo=3, power=0.9))

    # samuraj: czerwien, czern i biale naciecia
    cut_ = lambda m: poly((-6 - m, 12 + m), (-0.5 - m * 0.4, -m), (126 + m, -m), (120.5 + m * 0.4, 12 + m))
    edge = np.abs(cut_(1.4)) - 0.28
    tag = np.maximum(box(-12.6, -3.6, -3.4, 15.6), -1e9)
    sign = union(seg(-10.8, 0.4, -5.2, 0.4, 0.42), seg(-8, -2, -8, 14, 0.42), seg(-10.8, 4.6, -5.2, 4.6, 0.42), seg(-8, 7, -11, 12.6, 0.42), seg(-8, 7, -5, 12.6, 0.42))
    slash = np.maximum(np.abs((X - Y * 0.5) % 3 - 1.5) - 0.7, np.maximum(np.abs(X - 112) - 9, np.abs(Y - 15.4) - 0.9))
    def samurai(l):
        l.add((0.94, 0.1, 0.12), inside(edge)); l.add((0.92, 0.07, 0.1), inside(tag)); l.add((0.05, 0.02, 0.03), inside(sign)); l.add(WHITE, inside(slash)); l.add((0.92, 0.07, 0.1), inside(box(4, -3.4, 40, -2.2))); l.add((0.92, 0.07, 0.1), inside(box(43, -3.4, 46, -2.2)))
    make("samurai", union(cut_(1.8), tag, slash), base, clip(fade * (0.9 + 0.1 * (Y % 1.6 < 0.9))), trim=samurai, gloss=0.12, rim=0.1, glow=lambda l: (neon(l, edge + 0.28, (1, 0.1, 0.15), core=0, halo=2.2, power=0.55), l.add((1, 0.15, 0.2), inside(np.maximum(tag, -sign)) * 0.35)))

    # alarm: zolte bloki w czarne pasy
    chop = poly((-10.6, 1), (-6.6, -3), (126.6, -3), (130.6, 1), (130.6, 11), (126.6, 15), (-6.6, 15), (-10.6, 11))
    block = np.maximum(chop, np.minimum(X + 2.6, 122.6 - X))
    tape = np.maximum(np.maximum(chop, box(30, 11, 90, 16)), -box(0, 0, 120, 12))
    hazard = np.abs((X + Y) % 5.2 - 2.6) < 1.3
    def alarm(l):
        l.add((0.06, 0.06, 0.07), inside(np.maximum(chop, -base))); l.add(YELLOW, inside(np.abs(chop + 0.4) - 0.36)); l.add(YELLOW, inside(union(block, tape) + 0.4)); l.add((0.05, 0.05, 0.06), inside(union(block, tape) + 1.1) * hazard)
        l.add(CYAN, inside(np.maximum(np.abs(Y + 1.4) - 0.3, np.abs(X - 24) - 18)))
    make("hazard", chop, base, fade * (0.86 + 0.14 * (X % 6 < 5.2)), trim=alarm, gloss=0.14, glow=lambda l: neon(l, np.maximum(np.abs(Y + 1.4), np.abs(X - 24) - 18), CYAN, core=0.1, halo=1.8, power=0.9))

    # nocne miasto: wiezowce z oknami i neon pod nimi
    rng = np.random.default_rng(805)
    n = 34
    tall = rng.uniform(1.4, 5, n); tall[[3, 11, 19, 27]] += 0.9
    col = clip(((X + 6) / 132 * n).astype(int), 0, n - 1).astype(int)
    town = np.maximum(-(Y + 1 + tall[col]), np.maximum(Y + 0.4, np.abs(X - 60) - 66)) * 0.9
    lit = ((np.floor(X / 0.95) * 7 + np.floor(Y / 1.1) * 13) % 5 < 2) & (X % 0.95 < 0.5) & (Y % 1.1 < 0.6)
    street, water = seg(-5, 12.9, 125, 12.9), seg(-5, -0.7, 125, -0.7)
    def city(l):
        l.add((0.09, 0.07, 0.16), inside(town)); l.add(np.where((col % 3 == 0)[..., None], np.array(CYAN), np.array(AMBER)), inside(town + 0.35) * lit)
        neon(l, water, PINK, core=0.32, halo=1.2); neon(l, street, CYAN, core=0.32, halo=1.2)
        for x in (-5, 125): neon(l, seg(x, -0.7, x, 12.9), PINK, core=0.32, halo=1.2)
    make("city", union(ring(1), town, box(-5.6, -1.2, 125.6, 13.4)), base, clip(0.55 + 0.45 * (1 - T) + 0.1 * noise(30, 2, 806)), trim=city, gloss=0.1, rim=0.1, back=0.03, glow=lambda l: (neon(l, water, PINK, core=0.2, halo=2.6, power=0.8), neon(l, street, CYAN, core=0.2, halo=2.6, power=0.8)))

    # implant: chromowane zaciski i przewody
    wires = [np.maximum(np.abs(Y - yy - 1.3 * np.sin(X * f + ph)) - 0.42, np.abs(X - 60) - 60) for yy, f, ph in ((-2.4, 0.13, 0), (-3, 0.17, 2), (14.4, 0.15, 1), (15, 0.12, 3))]
    clampy = [box(x - 3, -4.6, x + 3, 16.6, 1) for x in (0, 40, 80, 120)]
    leds = [disc(x, y, 0.75) for x in (0, 40, 80, 120) for y in (-2.8, 14.8)]
    def implant(l):
        for d, c in zip(wires, ((0.75, 0.1, 0.14), (0.12, 0.12, 0.15), (0.1, 0.5, 0.65), (0.75, 0.55, 0.1))): solid(l, d, c, 0.35, 1.4, 0.3)
        for d in clampy: solid(l, np.maximum(d, -box(-9, 0.6, 129, 11.4, 0.4)), (0.7, 0.73, 0.8), 0.22, 1.25)
        for d in leds: l.add((1, 0.25, 0.2), inside(d))
    make("implant", union(ring(1), *wires, *clampy), base, fade, trim=implant, frame=(0.4, 0.42, 0.48), gloss=0.24, glow=lambda l: [neon(l, d, (1, 0.15, 0.1), core=0, halo=2.4, power=0.9) for d in leds])

    # uklad scalony
    pin = np.abs((X % 4) - 2) - 0.75
    pins = np.maximum(pin, np.maximum(np.abs(np.abs(Y - 6) - 8.6) - 1.7, np.abs(X - 60) - 60))
    die = union(*[twin(box(-11.4, 1, -2.2, 11, 0.6))])
    etched = union(np.abs(twin(box(-9.4, 3, -4.2, 9))) - 0.2, twin(seg(-2.2, 6, 0, 6, 0.3)), *[twin(seg(x, y, x, 6 + (y - 6) * 1.7, 0.3)) for x in (-9, -6.8, -4.6) for y in (1, 11)])
    make("chip", union(ring(1.4, 0.4), pins, die), base, fade * (0.85 + 0.15 * (X % 4 < 3.3)), frame=(0.13, 0.16, 0.18), trim=lambda l: (solid(l, pins, PALE, 0.5, 1.2, 0.3), solid(l, die, (0.13, 0.16, 0.18), 0.6, 1.6), neon(l, etched, LIME, core=0.14, halo=0.7)), gloss=0.2, glow=lambda l: neon(l, union(etched, np.abs(ring(1.2, 0.4))), LIME, core=0.1, halo=1.7, power=0.7))

    # neonowe ostrza
    mant = [twin(poly((-13.4, 0.5), (4, -3.8), (0, 1))), twin(poly((-9.5, 8.6), (0, 6), (4, 15.6)))]
    outline = union(*[np.abs(d) for d in mant])
    make("mantis", union(ring(1), *mant), base, clip(0.5 + 0.5 * (1 - C / 6)), trim=lambda l: ([solid(l, d, (0.16, 0.13, 0.22), 0.4, 1.8, 0.3) for d in mant], neon(l, np.abs(mant[0]), PINK, core=0.2, halo=0.9), neon(l, np.abs(mant[1]), CYAN, core=0.2, halo=0.9), neon(l, np.abs(ring(1)), PINK, core=0.16, halo=0.7)), gloss=0.14, back=0.03, glow=lambda l: neon(l, outline, (1, 0.35, 0.85), core=0.1, halo=2.4, power=0.8))


# ---------------------------------------------------------------------------
# Boczne: Q w poprzek (0 = zewnetrzna krawedz), A wzdluz, patrz build_side.py
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    X, Y = c.X, c.Y
    box, disc, gem, seg, spike, leaf, union, inside, ramp = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside, B.ramp
    flat = np.maximum(-Y, Y - 256)
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.7, "halo": 5, **k})

    def band(q, a, half, thick, rim):
        end = np.maximum(flat, np.abs(a) - half)
        return np.maximum(np.maximum(-q, q - thick), end), np.maximum(np.maximum(-q - rim, q - thick - rim), end - rim)
    def make(key, *args, **k): B.make(c, key, *args, **k)
    q, a, L = c.arc(46, 14)
    T = 11
    inner, outer = band(q, a, L, T, 2.6)
    rail = np.maximum(outer, -inner)

    # zlote skrzydlo: piora wzdluz zewnetrznej krawedzi
    plume = [leaf(q, a, 1, y, -17 - 4 * np.cos(y / L * 1.4), -13 + y * 0.05, 4) for y in np.arange(-L + 22, L - 4, 11)]
    def wing(l):
        for d in plume[::-1]: l.solid(d, GOLD, 0.25, 1.2)
        for y in (-L + 6, L - 6): l.solid(gem(q, a, T / 2, y, 10, 13), PALE); l.jewel(q, a, T / 2, y, 4.4, 6.4, (0.85, 0.06, 0.1))
    make("sidegoldwing", union(outer, *plume, *[gem(q, a, T / 2, y, 10, 13) for y in (-L + 6, L - 6)]), inner, q / T, ramp(q / T), wing, GOLD)

    # wawrzyn
    sprig = [leaf(q, a, -2, y, -9, -np.sign(y + 0.1) * -9 * -1, 3.4) for y in np.arange(-L + 14, L - 10, 9.5) if abs(y) > 8] + [leaf(q, a, T + 2, y, 7, np.sign(y + 0.1) * -7 * -1, 2.8) for y in np.arange(-L + 18, L - 14, 13) if abs(y) > 10]
    def laurel(l):
        for d in sprig: l.solid(d, PALE, 0.28, 1.15)
        l.solid(gem(q, a, -3, 0, 7.5, 12), GOLD); l.jewel(q, a, -3, 0, 3.6, 6.4, (0.08, 0.65, 0.28))
    make("sidelaurel", union(outer, gem(q, a, -3, 0, 7.5, 12), *sprig), inner, q / T, ramp(q / T), laurel, GOLD)

    # czarne zloto
    deco = [np.abs(np.maximum(disc(q, a, -2.6, y, r), q + 2.6)) - 0.6 for y in (-L * 0.62, 0, L * 0.62) for r in (5, 9, 13)]
    shield = union(np.maximum(outer - 3, np.abs(a) - L - 1), *[np.maximum(disc(q, a, -2.6, y, 14.4), q + 2.6) for y in (-L * 0.62, 0, L * 0.62)])
    lines = union(np.abs(np.maximum(outer - 1.6, np.abs(a) - L)) - 0.55, *deco)
    make("sidegoldink", shield, inner, q / T, ramp(q / T), lambda l: l.solid(lines, GOLD, 0.5, 1.2, 0.5), INK)

    # slonca na koncach i w polowie
    spots = [(T / 2, -L + 4), (-3, 0), (T / 2, L - 4)]
    rays = [leaf(q, a, x + 7 * np.cos(t), y + 7 * np.sin(t), 9 * k * np.cos(t), 9 * k * np.sin(t), 2) for x, y in spots for t, k in zip(np.radians(np.arange(0, 360, 30)), (1, 0.7) * 6) if x < 0 or True]
    def sun(l):
        for d in rays: l.solid(np.maximum(d, -inner), GOLD, 0.3, 1.2, 0.8)
        for x, y in spots: l.solid(disc(q, a, x, y, 8.4), GOLD); l.solid(disc(q, a, x, y, 5.4), (1, 0.45, 0.06), 0.45, 1.3, 0.8); l.add((1, 0.92, 0.6), inside(disc(q, a, x - 1, y - 1.4, 1.8), 2))
    make("sidesun", union(outer, *rays, *[disc(q, a, x, y, 8.6) for x, y in spots]), inner, q / T, ramp(q / T) * (0.88 + 0.14 * c.noise(5, 14, 811)), sun, GOLD, glow=lambda l: [neon(l, disc(q, a, x, y, 4), (1, 0.6, 0.12), core=0, halo=10, power=0.9) for x, y in spots])

    # kolczasta stal
    thorn = [spike(q, a, -1, y, -15 + 4 * abs(y) / L, -4, 4) for y in np.arange(-L + 10, L - 6, 14.5)]
    def spikes(l):
        for d in thorn: l.solid(d, (0.72, 0.75, 0.82), 0.2, 1.2)
        for y in np.arange(-L + 17, L - 10, 14.5): l.solid(disc(q, a, -1.4, y, 1.8), (0.95, 0.97, 1), 0.4, 1.2, 0.6)
    make("sidespike", union(outer - 1, *thorn), inner, q / T, ramp(q / T), spikes, (0.56, 0.59, 0.66))

    # pancerz
    w = 24.0
    v = ((a + L) % w) / w
    plate = np.maximum(np.maximum(-q - 7 + 3.4 * v, q - T - 2.6), np.maximum(np.abs(a) - L - 2, flat - 2))
    skin = np.maximum(plate, -inner)
    def armor(l):
        l.solid(skin, np.asarray(STEEL)[None, None] * (0.55 + 0.55 * v)[..., None] * (0.85 + 0.3 * c.noise(6, 90, 812))[..., None])
        l.add(BLACK, inside(skin) * clip(1 - v / 0.05) * 0.85)
        for y in np.arange(-L + 19, L, w): l.solid(np.maximum(disc(q, a, -2.8, y, 1.9), flat), (0.95, 0.97, 1), 0.4, 1.2, 0.7)
    make("sideplate", plate, inner, q / T, ramp(q / T), armor)

    # ciemna stal
    hull = union(outer - 1, *[np.maximum(box(q, a, -10, y - 17, T + 4, y + 17, 1), np.abs(a - y) - 19 - q * 0.6 - 1) for y in (-L * 0.6, 0, L * 0.6)])
    slits = union(*[seg(q, a, -5.4, y - 10 + k, -5.4, y - 4 + k, 0.8) for y in (-L * 0.6, 0, L * 0.6) for k in (0, 14)])
    make("sidedarksteel", hull, inner, q / T, ramp(q / T), lambda l: neon(l, slits, (1, 0.28, 0.06), halo=3), np.asarray(DARK)[None, None] * (0.8 + 0.5 * c.noise(8, 80, 813))[..., None], glow=lambda l: neon(l, slits, (1, 0.25, 0.05), core=0.5, halo=8, power=0.9))

    # chrom
    tube_ = np.maximum(outer - 2.4, np.abs(a) - L)
    ends = [disc(q, a, T / 2, y, 11) for y in (-L + 6, L - 6)]
    def chrome(l):
        d = np.maximum(union(tube_, *ends), -inner)
        l.add(BLACK, inside(d - 1)); l.add(mirror(clip((q + 5) / (T + 10)) * 0.999), inside(d)); l.add(BLACK, inside(np.abs(d) - 0.4, 1) * 0.5)
        for y in (-L + 6, L - 6): l.solid(np.maximum(disc(q, a, -3, y, 3), flat), (0.1, 0.11, 0.14)); l.add(CYAN, inside(np.maximum(disc(q, a, -3, y, 1.7), flat)))
    make("sidechrome", union(tube_, *ends), inner, q / T, ramp(q / T), chrome, gloss=0.6, glow=lambda l: [neon(l, disc(q, a, -3, y, 1.4), CYAN, core=0, halo=8, power=0.9) for y in (-L + 6, L - 6)])

    # samuraj
    edge = np.abs(np.maximum(outer - 1.4, np.abs(a) - L))
    tag = box(q, a, -15, -24, -4, 24)
    sign = union(*[seg(q, a, *p, 0.9) for p in ((-13, -17, -6, -17), (-9.5, -21, -9.5, -6), (-13, -11, -6, -11), (-13, 2, -6, 2), (-9.5, -2, -9.5, 8), (-9.5, 8, -13.4, 18), (-9.5, 8, -5.6, 18))])
    dash = union(*[box(q, a, -7, y, -4.6, y + h) for y, h in ((-L + 14, 34), (-L + 52, 5), (32, 5), (41, 34))])
    make("sidesamurai", union(outer - 1.6, tag, dash), inner, q / T, ramp(q / T) * (0.88 + 0.12 * (a % 4 < 2.4)), lambda l: (l.add((0.94, 0.1, 0.12), inside(edge - 0.7)), l.add((0.92, 0.07, 0.1), inside(union(tag, dash))), l.add((0.05, 0.02, 0.03), inside(sign)), l.add(WHITE, inside(box(q, a, -15, 26, -4, 27.6)))), gloss=0.2,
         glow=lambda l: (neon(l, edge, (1, 0.1, 0.15), core=0, halo=7, power=0.55), l.add((1, 0.15, 0.2), inside(np.maximum(tag, -sign)) * 0.35)))

    # nocne miasto: wieze wyrastaja z luku na zewnatrz
    rng = np.random.default_rng(814)
    n = 30
    tall = rng.uniform(4, 15, n)
    row = clip(((a + L) / (2 * L) * n).astype(int), 0, n - 1).astype(int)
    town = np.maximum(np.maximum(-(q + 2 + tall[row]), q + 1), np.maximum(np.abs(a) - L + 4, flat))
    lit = ((np.floor(a / 2.3) * 7 + np.floor(q / 2.4) * 13) % 5 < 2) & (a % 2.3 < 1.2) & (q % 2.4 < 1.3)
    line, line2 = np.where(np.abs(a) < L, np.abs(q + 1.6), 99), np.where(np.abs(a) < L, np.abs(q - T - 1.6), 99)
    make("sidecity", union(outer, town), inner, q / T, clip(0.55 + 0.4 * (1 - q / T) + 0.15 * c.noise(4, 14, 815)), lambda l: (l.add((0.09, 0.07, 0.16), inside(town)), l.add(np.where((row % 3 == 0)[..., None], np.array(CYAN), np.array(AMBER)), inside(town + 0.8) * lit), neon(l, line, PINK, halo=3), neon(l, line2, CYAN, halo=3)), back=0.03, gloss=0.15,
         glow=lambda l: (neon(l, line, PINK, core=0.6, halo=8, power=0.8), neon(l, line2, CYAN, core=0.6, halo=8, power=0.8)))

    # implant
    wires = [np.maximum(np.abs(q + 6 + o - 3 * np.sin(a * f + ph)) - 1.3, np.abs(a) - L + 8) for o, f, ph in ((0, 0.05, 0), (2, 0.07, 2), (1, 0.04, 4))]
    grips = [np.maximum(box(q, a, -11, y - 6, T + 4, y + 6, 2), flat - 1) for y in (-L + 9, -L / 3, L / 3, L - 9)]
    leds = [disc(q, a, -7, y, 1.9) for y in (-L + 9, -L / 3, L / 3, L - 9)]
    def implant(l):
        for d, col in zip(wires, ((0.75, 0.1, 0.14), (0.1, 0.5, 0.65), (0.75, 0.55, 0.1))): l.solid(d, col, 0.3, 1.35, 0.7)
        for d in grips: l.solid(np.maximum(d, -inner - 0.6), (0.7, 0.73, 0.8), 0.2, 1.2)
        for d in leds: l.add((1, 0.25, 0.2), inside(d))
    make("sideimplant", union(outer, *wires, *grips), inner, q / T, ramp(q / T), implant, (0.4, 0.42, 0.48), glow=lambda l: [neon(l, d, (1, 0.15, 0.1), core=0, halo=7, power=0.9) for d in leds])

    # neonowe ostrza
    sickle = [np.maximum(leaf(q, a, 3, s * (L - 34), -17, s * 34, 7), -inner) for s in (-1, 1)] + [np.maximum(leaf(q, a, 2, s * 6, -15, s * 32, 6), -inner) for s in (-1, 1)]
    both = lambda l, k: (neon(l, union(*[np.abs(d) for d in sickle[:2]]), PINK, **k), neon(l, union(*[np.abs(d) for d in sickle[2:]]), CYAN, **k))
    make("sidemantis", union(outer, *sickle), inner, q / T, clip(0.5 + 0.5 * (1 - np.abs(q / T - 0.5) * 2)), lambda l: ([l.solid(d, (0.16, 0.13, 0.22), 0.4, 1.8, 0.7) for d in sickle], both(l, {"core": 0.6, "halo": 2.6}), neon(l, np.abs(np.maximum(outer, np.abs(a) - L)), PINK, core=0.5, halo=2.4)), back=0.03, gloss=0.2, glow=lambda l: both(l, {"core": 0.5, "halo": 8, "power": 0.8}))


# ---------------------------------------------------------------------------
# Kule: promien 64 w srodku plotna 128 x 128
# ---------------------------------------------------------------------------
class Orb:
    def __init__(self):
        c = self.c = B.Canvas(256, 256, 128, 128, 2)
        self.X, self.Y = c.X, c.Y
        self.R, self.ang = np.hypot(c.X - 64, c.Y - 64), np.arctan2(c.Y - 64, c.X - 64)
        self.ball = 0.42 + 0.42 * clip(1 - np.hypot(c.X - 48, c.Y - 42) / 74) + 0.2 * clip((self.R - 40) / 24) ** 2

    def spin(self, deg):
        s, k = np.sin(np.radians(deg)), np.cos(np.radians(deg))
        return 64 + (self.X - 64) * k + (self.Y - 64) * s, 64 - (self.X - 64) * s + (self.Y - 64) * k

    def around(self, shape, degs): return [shape(*self.spin(d)) for d in degs]     # ozdoba narysowana u gory (64, 0), obrocona


def orbs(part):
    o = Orb()
    c, X, Y, R, ang, ball, spin, around = o.c, o.X, o.Y, o.R, o.ang, o.ball, o.spin, o.around
    box, disc, gem, seg, spike, leaf, union, inside = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside
    shell = lambda *args, **k: B.shell(c, *args, **k)
    neon = lambda l, d, col, **k: tube(l, inside, d, col, **{"core": 0.7, "halo": 3, **k})
    glowing = lambda l, d, col, halo=6, power=0.8: tube(l, inside, d, col, core=0, halo=halo, power=power)
    ring = lambda r, w: np.abs(R - r) - w
    turn = lambda n, off=0.0: ((ang / (2 * np.pi) + off) * n) % 1

    def gold():
        rays = around(lambda u, v: leaf(u, v, 64, 0, 0, -15, 4.4), range(0, 360, 30)) + around(lambda u, v: leaf(u, v, 64, 0, 2, -10, 3), range(15, 375, 30))
        shell("orbsun", union(R - 70, *rays), clip(ball * 0.85 + 0.35 * c.noise(6, 6, 821) * clip(R / 64)), lambda l: ([l.solid(d, GOLD, 0.28, 1.2) for d in rays], l.solid(ring(67.5, 3.4), GOLD, 0.3, 1.2), l.solid(ring(67.5, 1), (1, 0.5, 0.08), 0.5, 1.3, 0.4)), None, glow=lambda l: glowing(l, np.abs(R - 67.5), (1, 0.6, 0.12), 8, 0.6))

        # korona nad kula, klejnoty na oprawie
        crown = union(*[spike(X, Y, 64 + x, 3 + abs(x) * 0.12, x * 0.22, -h, 6.4) for x, h in ((-22, 13), (-11, 11), (0, 17.4), (11, 11), (22, 13))], np.maximum(np.abs(R - 66) - 5, np.abs(X - 64) - 28 + clip(Y - 20, 0, 99) * 9))
        gems = [(64 + x, y, col) for x, y, col in ((0, -1.6, (0.85, 0.06, 0.1)), (-14, 0.4, (0.1, 0.4, 0.95)), (14, 0.4, (0.1, 0.4, 0.95)))]
        beads = around(lambda u, v: disc(u, v, 64, -3.6, 2.6), range(60, 301, 24))
        shell("orbcrown", union(R - 71, crown, *beads), ball, lambda l: (l.solid(ring(67.6, 3.6), (0.42, 0.1, 0.5), 0.3, 1.2), [l.solid(d, GOLD, 0.35, 1.2, 0.7) for d in (ring(71, 1.2), ring(64.6, 1.2))], [l.solid(d, PALE, 0.35, 1.15, 0.7) for d in beads], l.solid(crown, GOLD, 0.3, 1.2), [l.jewel(X, Y, x, y, 3.6, 4.6, col) for x, y, col in gems]), None)

        # wieniec laurowy, otwarty u gory
        wreath = [leaf(*spin(s * t), 64, -3, s * -11, -5 if i % 2 else 5, 4) for s in (-1, 1) for i, t in enumerate(np.arange(26, 172, 9.5))]
        knot = [disc(X, Y, 64, 132, 5)] + [leaf(X, Y, 64, 132, s * 13, 7, 3.6) for s in (-1, 1)]
        shell("orblaurel", union(R - 68, *wreath, *knot), ball, lambda l: (l.solid(ring(66, 2), GOLD), [l.solid(d, PALE, 0.28, 1.15) for d in wreath], [l.solid(d, (0.75, 0.08, 0.12), 0.35, 1.2) for d in knot[1:] + knot[:1]]), None)

        # czarne zloto
        petals = around(lambda u, v: np.abs(np.maximum(disc(u, v, 64, -1, 9.4), v + 1)) - 0.7, range(0, 360, 45)) + around(lambda u, v: np.abs(np.maximum(disc(u, v, 64, -1, 5.2), v + 1)) - 0.7, range(0, 360, 45))
        body = union(R - 72, *around(lambda u, v: np.maximum(disc(u, v, 64, -1, 10.8), v), range(0, 360, 45)))
        shell("orbgoldink", body, ball, lambda l: (l.solid(union(ring(65.6, 0.8), ring(70.6, 0.6), *petals), GOLD, 0.5, 1.2, 0.5), l.add(GOLD, inside(np.maximum(ring(68.1, 1.2), np.abs(turn(72) - 0.5) * 5 - 0.9)))), INK)

        # filigran
        curl = around(lambda u, v: np.abs(disc(u, v, 60, -4.6, 3.6)) - 0.9, range(0, 360, 18)) + around(lambda u, v: np.abs(disc(u, v, 67, -3.2, 2.2)) - 0.8, range(0, 360, 18))
        pearls = around(lambda u, v: disc(u, v, 64, -10.4, 2), range(9, 369, 18))
        shell("orbfiligree", union(R - 68, *curl, *pearls), ball, lambda l: (l.solid(ring(66, 2.2), GOLD), [l.solid(d, GOLD, 0.4, 1.25, 0.7) for d in curl], [l.solid(d, (1, 0.97, 0.9), 0.55, 1.1, 0.6) for d in pearls]), None)

        # zloty waz okrecony wokol kuli
        phase = np.pi + 0.5
        t = (ang + np.pi / 2 + 0.55) % (2 * np.pi) / (2 * np.pi)                     # 0 glowa, 1 ogon
        coil = np.abs(R - 68.5 - 1.6 * np.sin(ang * 7)) - (6.2 - 5 * t) * (t < 0.97)
        k = 5.6
        s1, s2 = (ang * 68) % k - k / 2, (R - 62) % (k * 0.7)
        skin = np.asarray(GOLD)[None, None] * (1.08 - 0.5 * clip(np.hypot(s1, s2) / (k * 0.62)) ** 3)[..., None]
        hx, hy = 64 + 68 * np.cos(-np.pi / 2 - 0.5), 64 + 68 * np.sin(-np.pi / 2 - 0.5)
        dirx, diry = np.cos(-0.5 - np.pi + 0.15), np.sin(-0.5 - np.pi + 0.15)
        head = leaf(X, Y, hx + 9, hy - 5, -25, 10, 8.4)
        hornz = [spike(X, Y, hx + 5, hy - 8 + j * 5, 14, -7 + j * 3, 2.6) for j in (0, 1)]
        eye = gem(X, Y, hx - 4, hy - 1.4, 3.2, 1.8)
        def snake(l):
            l.solid(coil, skin, 0.25, 1.2); [l.solid(d, PALE, 0.3, 1.2, 0.8) for d in hornz]; l.solid(head, GOLD, 0.3, 1.25)
            l.add(BLACK, inside(eye - 1)); l.add((1, 0.18, 0.05), inside(eye)); l.add(BLACK, inside(seg(X, Y, hx - 15, hy + 4.6, hx - 4, hy + 3.4, 0.5)) * 0.8)
        shell("orbserpent", union(R - 66, coil, head, *hornz), clip(ball * (0.9 + 0.12 * c.noise(7, 7, 822))), snake, None, glow=lambda l: glowing(l, eye, (1, 0.25, 0.05), 6, 0.9))

        # zlote zebro: ciezka oprawa z czterema szponami
        claws = around(lambda u, v: union(*[np.hypot(u - 64 - 5 * np.sin(t * 2.6), v - (-12 + 27 * t)) - 5.4 * (1 - t) ** 0.75 - 0.3 for t in np.linspace(0, 1, 16)]), (0, 60, 120, 180, 240, 300))
        shell("orbtalon", union(R - 72, *claws), clip(ball * (0.92 + 0.1 * np.cos(ang * 6))), lambda l: (l.solid(ring(68, 4), GOLD, 0.25, 1.2), l.add((0.2, 0.1, 0.02), inside(ring(68, 0.7)) * 0.8), [l.solid(d, PALE, 0.25, 1.2) for d in claws]), None)

    def steel():
        thorn = around(lambda u, v: spike(u, v, 64, -3, 0, -12, 4.8), range(0, 360, 20))
        studs = around(lambda u, v: disc(u, v, 64, -4.4, 1.9), range(10, 370, 20))
        shell("orbspike", union(R - 73, *thorn), ball, lambda l: ([l.solid(d, (0.78, 0.81, 0.88), 0.2, 1.2) for d in thorn], l.solid(ring(68.4, 4.2), (0.52, 0.55, 0.62), 0.22, 1.2), [l.solid(d, (0.95, 0.97, 1), 0.4, 1.2, 0.6) for d in studs]), None)

        # ciemna stal: luki pancerza i zar w szczelinach
        seg3 = np.abs(turn(6) - 0.5) * 2
        arcs = np.maximum(ring(70.5, 7), (seg3 - 0.8) * 34)
        slit = np.maximum(ring(70.5, 0.9), (seg3 - 0.45) * 34)
        shell("orbdarksteel", union(R - 71, arcs), ball * 0.95, lambda l: (l.solid(ring(67, 3.4), (0.2, 0.21, 0.25), 0.3, 1.2), l.solid(arcs, np.asarray(DARK)[None, None] * (0.8 + 0.5 * c.noise(40, 40, 823))[..., None], 0.25, 1.4), neon(l, slit, (1, 0.28, 0.06), core=0.3)), None, glow=lambda l: l.add((1, 0.22, 0.03), clip(1 - np.maximum(slit, 0) / 6) ** 2 * 0.55))

        def chrome(l):
            d = ring(70, 6.4)
            l.add(BLACK, inside(d - 1)); l.add(mirror(clip((R - 63.6) / 12.8)) * (0.72 + 0.4 * clip(0.5 - 0.5 * np.sin(ang + 0.6)))[..., None], inside(d)); l.add(WHITE, inside(d) * clip(1 - np.abs((ang + 2.2 + np.pi) % (2 * np.pi) - np.pi) / 0.35) * 0.8)
            for a in around(lambda u, v: disc(u, v, 64, -6, 3.4), (45, 135, 225, 315)): l.solid(a, (0.1, 0.11, 0.14)); l.add(CYAN, inside(a + 1.5))
        lamps = around(lambda u, v: disc(u, v, 64, -6, 1.6), (45, 135, 225, 315))
        shell("orbchrome", R - 76.4, ball, chrome, None, glow=lambda l: [glowing(l, d, CYAN, 7, 0.9) for d in lamps])

        # wieniec ostrzy
        knives = around(lambda u, v: leaf(u, v, 60, 5, 15, -19, 5.4), range(0, 360, 30))
        shell("orbblades", union(R - 69, *knives), ball, lambda l: ([l.solid(np.maximum(d, 65 - R), STEEL, 0.18, 1.25) for d in knives], l.solid(ring(67, 2.8), DARK, 0.3, 1.5)), None)

        # lancuch
        m = 22
        b = (turn(m) - 0.5) * 2 * np.pi * 70 / m
        link = np.maximum(np.abs(np.hypot(np.maximum(np.abs(b) - 3.4, 0), R - 70) - 4.4) - 1.5, -99)
        b2 = (turn(m, 0.5 / m) - 0.5) * 2 * np.pi * 70 / m
        joint = np.hypot(np.maximum(np.abs(b2) - 4.6, 0), R - 70) - 1.8
        shell("orbchain", union(R - 66.5, link, joint), ball, lambda l: (l.solid(ring(65.6, 1.7), DARK, 0.3, 1.5), l.solid(link, (0.68, 0.71, 0.78), 0.2, 1.2), l.solid(joint, (0.85, 0.88, 0.95), 0.25, 1.2)), None)

        # damast ze zlota obrecza
        grain = c.noise(7, 7, 824, 2)
        shell("orbdamascus", R - 76, ball, lambda l: ([l.solid(ring(r, 1.3), GOLD, 0.35, 1.25, 0.8) for r in (65.4, 75)], [(l.solid(d, GOLD, 0.35, 1.2), l.solid(d + 2.4, (0.1, 0.35, 0.85), 0.4, 1.4, 0.6)) for d in around(lambda u, v: disc(u, v, 64, -6, 5.6), (0, 90, 180, 270))]), np.asarray((0.8, 0.83, 0.9))[None, None] * mist(grain, R * 0.9)[..., None])

        # nity i sruby: wlaz
        bolt = around(lambda u, v: np.maximum(np.abs(u - 64) * 0.866 + np.abs(v + 6) * 0.5, np.abs(v + 6)) - 3.6, range(0, 360, 45))
        rust = np.stack([0.5 + 0.25 * c.noise(30, 30, 825), 0.42 + 0.12 * c.noise(30, 30, 825), 0.4 - 0.05 * c.noise(30, 30, 825)], -1)
        shell("orbhatch", R - 77, ball * (0.95 - 0.12 * (np.abs(R % 16 - 8) < 0.8)), lambda l: (l.add(BLACK, inside(ring(66, 0.5)) * 0.8), [l.solid(d, (0.85, 0.87, 0.92), 0.25, 1.2) for d in bolt], [l.add(BLACK, inside(d) * 0.8) for d in around(lambda u, v: seg(u, v, 61.8, -6, 66.2, -6, 0.4), range(0, 360, 45))]), rust)

    def cyber():
        cutout = np.maximum(ring(71, 5), -(np.abs(turn(3, 0.08) - 0.5) * 2 - 0.12) * 40)
        tag = np.maximum(box(X, Y, 46, 128, 82, 141), -1e9)
        sign = union(*[seg(X, Y, *p, 0.8) for p in ((50, 131, 58, 131), (54, 130, 54, 139), (50, 135, 58, 135), (62, 131, 66, 139), (66, 131, 62, 139), (70, 131, 78, 131), (74, 131, 74, 135), (74, 135, 70, 139), (74, 135, 78, 139))])
        thin = np.maximum(ring(66, 0.8), -99)
        shell("orbsamurai", union(R - 67.4, cutout, tag), ball * (0.9 + 0.1 * (Y % 4 < 2.4)), lambda l: (l.add((0.92, 0.07, 0.1), inside(cutout)), l.add((0.05, 0.02, 0.03), inside(cutout + 1) * (np.abs(turn(60) - 0.5) < 0.2) * (np.abs(turn(3, 0.08) - 0.2) < 0.08)), l.add((1, 0.2, 0.22), inside(thin)), l.add((0.92, 0.07, 0.1), inside(tag)), l.add((0.05, 0.02, 0.03), inside(sign))), None,
              glow=lambda l: (l.add((1, 0.08, 0.1), clip(1 - np.abs(cutout) / 5) ** 2 * 0.4), l.add((1, 0.08, 0.1), inside(np.maximum(tag, -sign)) * 0.12)))

        haz = np.abs((ang / (2 * np.pi) * 40) % 1 - 0.5) < 0.25
        wide = np.maximum(ring(71, 5.4), (np.abs(turn(4) - 0.5) * 2 - 0.62) * 50)
        nar = ring(66.2, 1.1)
        shell("orbhazard", union(R - 72, wide), ball, lambda l: (l.add((0.07, 0.07, 0.08), inside(ring(68, 3.6))), l.add(YELLOW, inside(union(wide, nar))), l.add((0.05, 0.05, 0.06), inside(wide + 1.3) * haz), l.add(CYAN, inside(np.maximum(ring(70, 0.7), (0.8 - np.abs(turn(4) - 0.5) * 2) * 50)))), None, glow=lambda l: glowing(l, np.maximum(np.abs(R - 70), (0.8 - np.abs(turn(4) - 0.5) * 2) * 50), CYAN, 5, 0.9))

        # celownik
        cross = around(lambda u, v: box(u, v, 63, -13, 65, 4), (0, 90, 180, 270))
        jaws = np.maximum(ring(73.5, 1.5), (np.abs(turn(4, 0.125) - 0.5) * 2 - 0.42) * 50)
        tick = np.maximum(ring(69.4, 1.6), np.abs(turn(72) - 0.5) * 5.6 - 1.2)
        red = np.abs(R - 66)
        shell("orbtarget", R - 72, ball * (0.86 + 0.14 * (np.abs(R - 34) > 0.8)), lambda l: (neon(l, red, (1, 0.25, 0.2), core=0.8), l.add((1, 0.5, 0.42), inside(tick) * 0.85), l.add((1, 0.75, 0.7), inside(union(jaws, *cross)))), None, glow=lambda l: (l.add((1, 0.12, 0.08), clip(1 - red / 8) ** 2 * 0.5), l.add((1, 0.12, 0.08), clip(1 - np.maximum(jaws, 0) / 5) ** 2 * 0.3)))

        # nocne miasto dookola kuli
        rng = np.random.default_rng(826)
        n = 64
        tall = rng.uniform(2.5, 9.5, n); tall[::9] += 3
        col = clip((turn(1) * n).astype(int), 0, n - 1).astype(int)
        town = np.maximum(R - 67.5 - tall[col], 66 - R)
        lit = (((np.floor(R / 2.2) * 7 + np.floor(turn(1) * n * 3) * 13) % 5) < 2) & (R % 2.2 < 1.2) & ((turn(1) * n * 3) % 1 < 0.6)
        both = lambda l, **k: (neon(l, np.where(X < 64, np.abs(R - 66), 99), PINK, **k), neon(l, np.where(X >= 64, np.abs(R - 66), 99), CYAN, **k))
        shell("orbcity", union(R - 68, town), ball, lambda l: (l.add((0.09, 0.07, 0.16), inside(town)), l.add(np.where((col % 3 == 0)[..., None], np.array(CYAN), np.array(AMBER)), inside(town + 0.8) * lit), both(l, core=1)), None, glow=lambda l: both(l, core=1, halo=9, power=0.8))

        # procesor
        pins = around(lambda u, v: box(u, v, 62.8, -12, 65.2, -2), range(0, 360, 10))
        path = around(lambda u, v: union(seg(u, v, 64, 3, 64, 12), seg(u, v, 64, 12, 70, 18), disc(u, v, 70, 18, 1.6)), range(0, 360, 30))
        shell("orbchip", union(R - 73, *pins), clip(ball * 0.85 + 0.3 * inside(union(*path) - 0.5, 1)), lambda l: ([l.solid(d, PALE, 0.4, 1.2, 0.6) for d in pins], l.solid(ring(68.6, 4), (0.12, 0.17, 0.19), 0.5, 1.7), neon(l, ring(68.6, 0), LIME, core=0.6, halo=2.4)), None, glow=lambda l: (neon(l, ring(68.6, 0), LIME, core=0.6, halo=7, power=0.8), l.add(LIME, inside(R - 62) * inside(union(*path) - 0.4, 1) * 0.5)))

        # implant: przewody i zaciski
        cable = [np.abs(R - 70 - r0 - 2.6 * np.sin(ang * f + ph)) - 1.5 for r0, f, ph in ((0, 5, 0), (1, 7, 2), (0.5, 6, 4))]
        grip = around(lambda u, v: box(u, v, 57, -13, 71, 2, 2), range(0, 360, 60))
        led = around(lambda u, v: disc(u, v, 64, -7, 1.9), range(0, 360, 60))
        def implant(l):
            for d, colr in zip(cable, ((0.75, 0.1, 0.14), (0.1, 0.5, 0.65), (0.75, 0.55, 0.1))): l.solid(d, colr, 0.3, 1.35, 0.7)
            l.solid(ring(66, 1.8), (0.5, 0.52, 0.58)); [l.solid(d, (0.7, 0.73, 0.8), 0.2, 1.2) for d in grip]; [l.add((1, 0.25, 0.2), inside(d)) for d in led]
        shell("orbimplant", union(R - 68, *cable, *grip), ball, implant, None, glow=lambda l: [glowing(l, d, (1, 0.15, 0.1), 7, 0.9) for d in led])

        # potrojny neon
        trio = [(np.where(np.abs(turn(3, 0.25) - 0.5) < 0.43, np.abs(R - 66), 99), PINK), (np.where(np.abs(turn(3, 0.42) - 0.5) < 0.36, np.abs(R - 70.5), 99), CYAN), (np.where(np.abs(turn(3, 0.08) - 0.5) < 0.22, np.abs(R - 75), 99), (0.7, 0.35, 1))]
        # ciemny podklad pod lukami: bez niego przez przerwy widac oprawe malej kuli
        plate = union(R - 67, np.where(np.abs(turn(3, 0.42) - 0.5) < 0.37, R - 73, 99), np.where(np.abs(turn(3, 0.08) - 0.5) < 0.23, R - 77.4, 99))
        shell("orbneon", plate, ball, lambda l: [neon(l, d, col_, core=1) for d, col_ in trio], None, glow=lambda l: [l.add(col_, clip(1 - d / 8) ** 2 * 0.5) for d, col_ in trio])

    def wild():
        # czaszki na oprawie
        def head(u, v): return union(disc(u, v, 64, -5.4, 8), box(u, v, 60, 0, 68, 6.4, 1.6))
        holes = lambda u, v: union(gem(u, v, 60.8, -4.4, 2.6, 2.4), gem(u, v, 67.2, -4.4, 2.6, 2.4), gem(u, v, 64, 0, 1.1, 1.8), *[seg(u, v, x, 3, x, 6, 0.35) for x in (62, 64, 66)])
        degs = (0, 72, 144, 216, 288)
        ribs = around(lambda u, v: leaf(u, v, 64, -1, 12, -7, 3.2), range(18, 378, 24))
        eyes = around(lambda u, v: union(disc(u, v, 60.9, -4.3, 0.9), disc(u, v, 67.1, -4.3, 0.9)), degs)
        shell("orbskull", union(R - 70, *around(head, degs), *ribs), clip(ball * (0.85 + 0.2 * c.noise(7, 7, 831))), lambda l: ([l.solid(d, BONE, 0.2, 1.0) for d in ribs], l.solid(ring(67, 3), (0.3, 0.24, 0.2), 0.25, 1.3), [l.solid(d, BONE, 0.25, 1.1) for d in around(head, degs)], [l.add((0.05, 0.01, 0.01), inside(d)) for d in around(holes, degs)], [l.add((1, 0.3, 0.05), inside(d)) for d in eyes]), None, glow=lambda l: [glowing(l, d, (1, 0.25, 0.05), 4, 0.9) for d in eyes])

        rng = np.random.default_rng(832)
        drops = [union(seg(X, Y, x, y, x, y + h, 2.6), disc(X, Y, x, y + h, 3.8)) for x, y, h in ((22, 116, 10), (38, 126, 8), (56, 131, 7), (76, 130, 8), (96, 122, 8), (110, 110, 9))]
        blots = [disc(X, Y, 64 + r * np.cos(t), 64 + r * np.sin(t), s) for r, t, s in zip(rng.uniform(72, 79, 14), rng.uniform(np.pi, 2 * np.pi, 14), rng.uniform(1.2, 3.4, 14))]
        gore = union(np.abs(R - 67 - 1.6 * np.sin(ang * 5 + 1) * np.cos(ang * 3)) - 3.4, *drops, *blots)
        shell("orbblood", union(R - 68, gore), clip(ball * 0.8 + 0.35 * c.noise(5, 9, 833)), lambda l: (l.solid(gore, (0.7, 0.02, 0.05), 0.3, 1.2), l.add(WHITE, inside(np.maximum(ring(68.4, 0.7), np.abs(ang + 2.2) * 30 - 14)) * 0.7)), None)

        # burza
        bolt = lambda pts: union(*[seg(X, Y, *p, *q_) for p, q_ in zip(pts, pts[1:])])
        zig = []
        for i in range(9):
            t0 = np.radians(i * 40 + 8)
            rr = [65, 69, 67, 73, 71, 78]
            zig.append(bolt([(64 + r * np.cos(t0 + j * 0.11), 64 + r * np.sin(t0 + j * 0.11)) for j, r in enumerate(rr)]))
        cloud = c.noise(5, 5, 834, 4)
        vein = np.abs(c.noise(4, 4, 835, 3) - 0.5)
        shell("orbstorm", R - 68, clip(0.2 + 0.35 * ball + 0.45 * cloud + 0.8 * clip(1 - vein / 0.02)), lambda l: (l.solid(ring(66, 2), (0.35, 0.42, 0.6)), [neon(l, d, (0.55, 0.8, 1), core=0.8, halo=3) for d in zig]), None, glow=lambda l: ([neon(l, d, (0.5, 0.75, 1), core=0.6, halo=7, power=0.7) for d in zig], l.add((0.7, 0.88, 1), inside(R - 62) * clip(1 - vein / 0.03) * 0.8)))

        # lawa: popekana skala
        crackn = np.min([np.abs(c.noise(6, 6, s, 3) - 0.5) for s in (836, 837)], 0)
        rock = union(R - 73 - 4 * (c.noise(12, 12, 838) - 0.5) * 2)
        shell("orblava", rock, clip(0.25 + 0.3 * ball + 0.9 * clip(1 - crackn / 0.05)), lambda l: (l.solid(np.maximum(rock, 65 - R), np.asarray((0.36, 0.28, 0.26))[None, None] * (0.6 + 0.8 * c.noise(30, 30, 839))[..., None], 0.2, 1.3), l.add((1, 0.45, 0.06), inside(np.maximum(rock + 1, 65 - R)) * clip(1 - crackn / 0.03))), None, glow=lambda l: (l.add((1, 0.4, 0.05), inside(np.maximum(rock, 65 - R), 2) * clip(1 - crackn / 0.05)), l.add((1, 0.6, 0.15), inside(R - 62) * clip(1 - crackn / 0.04) * 0.6)))

        # ocean: fale i muszle na oprawie
        wave = np.abs(R - 68.5 - 3 * np.abs(np.sin(ang * 9))) - 2.6
        shellz = around(lambda u, v: np.maximum(disc(u, v, 64, 3, 11), v - 1), (0, 120, 240))
        grooves = around(lambda u, v: np.abs((np.arctan2(v - 3, u - 64) * 4) % 1 - 0.5) < 0.14, (0, 120, 240))
        shell("orbocean", union(R - 67, wave, *shellz), clip(ball * 0.75 + 0.3 * np.sin(Y * 0.22 + 2.2 * np.sin(X * 0.09)) ** 2), lambda l: (l.solid(wave, (0.25, 0.62, 0.85), 0.3, 1.25), l.add(WHITE, inside(np.abs(wave + 1) - 0.5) * 0.4), [(l.solid(d, (1, 0.82, 0.72), 0.4, 1.12), l.add((0.55, 0.3, 0.25), inside(d) * g * 0.6)) for d, g in zip(shellz, grooves)]), None)

    {"gold": gold, "steel": steel, "cyber": cyber, "wild": wild}[part]()


def draw(job): job[0](*job[1:])


if __name__ == "__main__":
    with ProcessPoolExecutor(6) as pool: list(pool.map(draw, [(bars,), (sides,), (orbs, "gold"), (orbs, "steel"), (orbs, "cyber"), (orbs, "wild")]))       # czesci sa niezalezne
