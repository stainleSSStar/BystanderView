"""Rysuje style z wersji 1.3.0: cyberpunk i efektowne, poziome oraz boczne.

    pip install pillow numpy
    python tools/build_neon.py

Oprocz warstw z build_deep.py i build_side.py styl moze miec *_g: swiecace czesci ozdob. Gra dodaje
te warstwe do obrazu i animuje (glow = "pulse", "flicker" albo "run" w Shapes.lua). lit = true:
swieci tylko wypelniona czesc paska.
"""
import numpy as np

import build_deep as D
import build_side as B

clip, BLACK, WHITE = D.clip, D.BLACK, D.WHITE
CYAN, PINK, LIME, AMBER, RED, VIOLET = (0.25, 0.92, 1), (1, 0.2, 0.75), (0.6, 1, 0.25), (1, 0.68, 0.12), (1, 0.16, 0.1), (0.66, 0.32, 1)


def rgb(*parts): return np.stack(parts, -1)


def rainbow(t):
    """Kolory teczy, t 0-1."""
    return rgb(*[clip(np.abs((t * 6 + k) % 6 - 3) - 1) for k in (0, 4, 2)]) * 0.85 + 0.15


def tube(layer, inside, d, color, core=0.3, halo=1.8, power=0.5):
    """Swiecaca linia: miekka poswiata, kolor i jasny srodek. d: odleglosc od osi linii."""
    c = np.asarray(color, float)
    layer.add(c, clip(1 - np.maximum(d, 0) / halo) ** 2 * power)
    layer.add(c, inside(d - core))
    layer.add(c * 0.35 + 0.65, inside(d - core * 0.4))
    return layer


def hexes(x, y, size):
    """Plaster miodu: odleglosc od krawedzi komorki i losowa liczba 0-1 kazdej komorki."""
    w, h = size, size * np.sqrt(3)
    ax, ay = (x + w / 2) % w - w / 2, (y + h / 2) % h - h / 2
    bx, by = x % w - w / 2, y % h - h / 2
    first = ax * ax + ay * ay < bx * bx + by * by
    gx, gy = np.where(first, ax, bx), np.where(first, ay, by)
    ix, iy = np.round((x - gx) / w * 2).astype(int), np.round((y - gy) / h * 2).astype(int)
    seed = np.sin(ix * 127.1 + iy * 311.7) * 43758.5453
    return size / 2 - np.maximum(np.abs(gx), np.abs(gx) * 0.5 + np.abs(gy) * 0.8660254), seed - np.floor(seed)


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12 z build_deep.py
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, C = D.X, D.Y, D.T, D.C
    box, disc, seg, poly, gem, leaf, union, inside, solid, noise = D.box, D.disc, D.seg, D.poly, D.gem, D.leaf, D.union, D.inside, D.solid, D.noise
    def make(key, *args, frame=None, **k): D.make(key, *args, frame=None if frame is None else (frame, 0.35, 1.15), **k)
    base, fade = box(0.9, 0.9, 119.1, 11.1, 0.6), 1 - 0.45 * T ** 1.25
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **k)
    path = lambda *p: union(*[seg(*a, *b) for a, b in zip(p, p[1:])])
    both = lambda f: union(f(X), f(120 - X))

    # glitch: porozrywane rzedy i przesuniete obrysy
    rng = np.random.default_rng(301)
    rows = np.floor(clip(Y / 12, 0, 0.999) * 9).astype(int)
    shift = np.array([0, 2.6, -1.4, 0, 3.4, 0, -2.2, 1.2, 0])[rows]
    block = rng.random((9, 60))[rows, np.clip(((X + shift * 3) / 2.4).astype(int) % 60, 0, 59)]
    blocks = [box(x, y, x + w, y + h) for x, y, w, h in zip(rng.uniform(-12, 124, 26), rng.uniform(-4.5, 14.5, 26), rng.uniform(1.5, 8, 26), rng.uniform(0.5, 1.1, 26)) if x < -3 or x > 114 or y < -1.6 or y > 12.6]
    def ghosts(l):
        for k, col in ((-1.5, CYAN), (1.5, PINK)):
            l.add(col, inside(np.abs(box(k, k * 0.5, 120 + k, 12 + k * 0.5)) - 0.34, 0.5) * 0.95)
            for b in blocks[(0 if k < 0 else 1)::2]: l.add(col, inside(b, 0.4) * 0.95)
    make("glitch", box(0, 0, 120, 12), base, (0.5 + 0.5 * block) * (0.75 + 0.25 * (rows % 2)), gloss=0, rim=0.1, trim=ghosts, glow=ghosts, back=0.04)

    # obwod: sciezki i luty
    rng, traces, dots = np.random.default_rng(303), [], []
    for i, x in enumerate(np.arange(6, 114, 9)):
        for y0, way in ((-0.6, -1), (12.6, 1)):
            if rng.random() < 0.16: continue
            run, out = rng.uniform(2, 6) * (1 if i % 2 else -1), rng.uniform(2.2, 3.6)
            traces.append(path((x, y0), (x, y0 + way * 1.2), (x + run * 0.4, y0 + way * out), (x + run, y0 + way * out)))
            dots.append(disc(x + run, y0 + way * out, 0.85))
    for y in (2, 6, 10):
        traces += [path((0, y), (-6 - (y == 6) * 4, y)), path((120, y), (126 + (y == 6) * 4, y))]
        dots += [disc(-6 - (y == 6) * 4, y, 1), disc(126 + (y == 6) * 4, y, 1)]
    lines, pads = union(*traces), union(*dots)
    def circuit(l):
        neon(l, lines, (0.2, 1, 0.72), core=0.24, halo=1.3)
        l.add((0.85, 1, 0.95), inside(pads)).add((0.02, 0.1, 0.08), inside(pads + 0.5))
    board = np.minimum(np.abs(X % 6 - 3), np.abs((Y + X * 0.5) % 5 - 2.5))
    make("circuit", union(box(-0.7, -0.7, 120.7, 12.7, 0.8), pads), base, fade * (0.78 + 0.35 * inside(board - 0.22, 0.6)), frame=np.array([0.2, 0.52, 0.42]), trim=circuit, gloss=0.15,
         glow=lambda l: neon(l, union(lines, pads), (0.3, 1, 0.8), core=0.4, halo=2.4))

    # hologram: podwojny obrys z przerwami, naroza, linie skanowania
    cut = lambda m: np.maximum(box(m, m, 120 - m, 12 - m), (np.abs(X - 60) + C - 63.4 + m * 1.4) * 0.72)
    gaps = 1 - inside(both(lambda x: np.abs(x - 38) - 5))
    corner = both(lambda x: union(D.box(-6, -3.6, -4.9, 4.4) if x is X else D.box(124.9, 7.6, 126, 15.6), D.box(-6, -3.6, 14, -2.9) if x is X else D.box(106, 14.9, 126, 15.6)))
    def holo(l):
        l.add(CYAN, inside(np.abs(cut(-1.2)) - 0.24, 0.5) * gaps)
        l.add((0.7, 0.98, 1), inside(corner))
        for k in range(4): l.add(CYAN, inside(poly((111 + k * 3.4, -4), (113 + k * 3.4, -4), (111.6 + k * 3.4, -1.8), (109.6 + k * 3.4, -1.8)), 0.4) * (0.95 - k * 0.2))
    make("holo", cut(0), cut(0.9), (0.72 + 0.28 * (Y % 1.5 < 0.8)) * (0.7 + 0.45 * clip(1 - C / 5)), gloss=0, rim=0.2, back=0.05, back_a=0.55, trim=holo,
         glow=lambda l: (l.add(CYAN, clip(1 - np.abs(cut(-1.2)) / 2.2) ** 2 * gaps * 0.7), neon(l, corner, CYAN, core=0.1, halo=2)))

    # plaster: szescienne ogniwa, czesc z nich rozblyska
    dist, val = hexes(X, Y - 6, 6)
    lit = val > 0.72
    make("hexgrid", box(-1, -1, 121, 13, 1), base, clip(0.4 + 0.42 * val + 0.3 * clip(dist / 2.4)) * inside(0.32 - dist, 0.4) + 0.12, gloss=0.16, frame=np.array([0.42, 0.46, 0.55]),
         over=lambda o: o.add(BLACK, inside(base) * inside(dist - 0.3, 0.4) * 0.6),
         glow=lambda l: l.add(rgb(0.4 + 0.6 * val, 0.9 + 0 * X, 1 + 0 * X), inside(base) * lit * clip(dist / 1.4) * 0.75))

    # podwojny neon
    o1, o2 = np.abs(box(-3, -3, 123, 15, 4.5)), np.abs(box(-0.6, -0.6, 120.6, 12.6, 2.8))
    broken = 1 - inside(union(disc(18, -3, 3.4), disc(102, 15, 3.4)))
    def sign(l):
        neon(l, np.where(broken > 0.5, o1, 9), PINK, core=0.42, halo=2.4)
        neon(l, o2, CYAN, core=0.36, halo=1.8)
    make("neonsign", box(-0.6, -0.6, 120.6, 12.6, 2.8), box(0.9, 0.9, 119.1, 11.1, 1.8), 0.72 + 0.28 * clip(1 - C / 4), gloss=0.12, rim=0, back=0.03, trim=sign, glow=sign, spread=6)

    # plazma: wijace sie wloski
    field = noise(9, 3, 311, 4) + 0.10 * np.sin(X * 0.3 + Y)
    ridge = clip(1 - np.abs(field - 0.52) / 0.05) ** 1.5 + 0.7 * clip(1 - np.abs(noise(13, 4, 312, 4) - 0.5) / 0.04) ** 1.5
    make("plasma", box(-0.8, -0.8, 120.8, 12.8, 6), box(0.9, 0.9, 119.1, 11.1, 4.8), clip(0.34 + 0.3 * noise(8, 2, 313) + 0.75 * ridge), gloss=0.2, back=0.03, frame=np.array([0.62, 0.42, 0.95]),
         glow=lambda l: l.add(rgb(0.75 + 0.25 * clip(ridge), 0.5 + 0.5 * clip(ridge), 1 + 0 * X), inside(box(0.9, 0.9, 119.1, 11.1, 4.8)) * clip(ridge) * 0.7))

    # reaktor: tablice ostrzegawcze, lampy, chlodnica
    plate = both(lambda x: np.maximum(np.maximum(np.abs(x + 6) - 6.6, np.abs(Y - 6) - 8.6), (np.abs(x + 6) + np.abs(Y - 6) - 12.6) * 0.72))
    hazard = ((X + Y) % 6 < 3)[..., None]
    lamps = union(*[disc(x, y, 1.15) for x in (-6, 126) for y in (1.6, 6, 10.4)])
    fins = union(*[box(x, -3.2, x + 2.2, -0.9, 0.4) for x in np.arange(18, 101, 4.1)])
    def reactor(l):
        solid(l, fins, (0.45, 0.47, 0.52))
        solid(l, plate, (0.95, 0.72, 0.1))
        l.add(np.where(hazard, np.array([0.08, 0.08, 0.09]), np.array([0.95, 0.7, 0.08])), inside(plate + 0.7) * 0.92)
        l.add((0.13, 0.13, 0.15), inside(both(lambda x: np.maximum(np.abs(x + 6) - 2.1, np.abs(Y - 6) - 6.4))))
        l.add((0.4, 0.08, 0.04), inside(lamps + 0.1))
    make("reactor", union(box(-1.4, -1.2, 121.4, 13.2, 0.6), plate, fins), base, (0.62 + 0.38 * clip(1 - C / 5)) * (0.86 + 0.14 * np.sin(X * 0.52) ** 2), gloss=0.2, frame=np.array([0.42, 0.44, 0.5]), trim=reactor,
         glow=lambda l: neon(l, lamps, (1, 0.32, 0.08), core=0.1, halo=3, power=0.8))

    # strumien danych
    rng = np.random.default_rng(321)
    gx, gy = X / 1.9, Y / 1.72
    bits = rng.random((8, 70))[np.clip(gy.astype(int), 0, 7), np.clip(gx.astype(int), 0, 69)]
    cell = inside(np.maximum(np.abs(gx % 1 - 0.5) - 0.36, np.abs(gy % 1 - 0.5) - 0.34), 0.12)
    edge = lambda l: [l.add((0.55, 1, 0.75), inside(union(D.box(-4, y - 0.35, 124, y + 0.35), *[D.box(x, y - 1.1, x + 5, y + 1.1) for x in xs]))) for y, xs in ((-1.9, (-4, 40, 92)), (13.9, (24, 78, 119)))]
    make("data", box(0, 0, 120, 12), base, clip(0.16 + 0.95 * bits ** 1.5 * cell), gloss=0, rim=0, back=0.03 + 0.10 * cell * (bits > 0.6), trim=edge,
         glow=lambda l: l.add((0.7, 1, 0.85), inside(base) * cell * (bits > 0.55) * 0.8))

    # celownik
    ring = both(lambda x: np.where(x < 1.6, np.abs(np.hypot(x + 3, Y - 6) - 8.2), 9))
    dash = np.abs(np.arctan2(Y - 6, np.minimum(X + 3, 123 - X)) * 6 % 2 - 1) - 0.62
    cross = union(path((-13.4, 6), (-7.5, 6)), path((133.4, 6), (127.5, 6)), path((60, -5.4), (60, -1.4)), path((60, 13.4), (60, 17.4)), path((50, -2.2), (70, -2.2)), path((50, 14.2), (70, 14.2)))
    def scope(l):
        neon(l, np.where(dash < 0, ring, 9), RED, core=0.42, halo=1.8)
        neon(l, cross, (1, 0.4, 0.3), core=0.26, halo=1.4)
        l.add(RED, inside(np.abs(box(-0.4, -0.4, 120.4, 12.4, 0.4)) - 0.2, 0.4) * 0.8)
    make("scope", box(0, 0, 120, 12, 0.4), base, fade * (0.8 + 0.2 * (X % 9.83 < 9.1)), gloss=0.16, trim=scope, glow=scope)

    # miecz swietlny
    hilt = union(box(-13.6, 3.6, -1.6, 8.4, 0.8), box(-3.4, 2.4, -0.4, 9.6, 0.6), box(-13.8, 3, -11.6, 9, 0.5))
    def handle(l):
        solid(l, hilt, (0.8, 0.83, 0.9))
        for x in (-10.4, -8.8, -7.2): l.add((0.07, 0.07, 0.08), inside(box(x, 3.6, x + 0.8, 8.4)))
        l.add(RED, inside(disc(-4.9, 5.2, 0.7)))
    blade = box(0, 1.6, 120, 10.4, 4.4)
    make("saber", union(blade, hilt), box(0, 2.3, 119.4, 9.7, 3.7), clip(0.62 + 0.42 * clip(1 - C / 3.6) ** 0.6), gloss=0, rim=0, back=0.05, trim=handle, spread=6,
         glow=lambda l: l.add((0.9, 0.96, 1), inside(box(2, 4.7, 117, 7.3, 1.3), 2) * 0.85))

    # pryzmat: teczowa ramka
    hue = rainbow(X / 120 * 1.0 % 1)
    facet = np.abs(((X * 0.55 + Y * 1.4) / 9) % 2 - 1)
    make("prism", D.poly((-3, 6), (4, -1.6), (116, -1.6), (123, 6), (116, 13.6), (4, 13.6)), D.poly((0, 6), (4.6, 0.7), (115.4, 0.7), (120, 6), (115.4, 11.3), (4.6, 11.3)), 0.55 + 0.45 * facet, frame=hue, gloss=0.28, rim=0.6,
         glow=lambda l: l.add(hue, clip(1 - np.abs(D.poly((-1.6, 6), (4.2, -0.5), (115.8, -0.5), (121.6, 6), (115.8, 12.5), (4.2, 12.5))) / 1.9) ** 1.6))

    # mecha: pancerne plyty
    armor = [None, poly((44, -4), (76, -4), (71, 0.4), (49, 0.4)), poly((49, 11.6), (71, 11.6), (76, 16), (44, 16))]
    armor[0] = np.maximum(union(poly((-13, 3), (-6, -4.4), (9, -4.4), (3, 1), (-13, 9)), poly((-13, 3), (3, 11), (9, 16.4), (-6, 16.4), (-13, 9)), box(-12, 2.6, -2, 9.4)), -box(-1.6, 0.2, 130, 11.8))
    flipped = armor[0][:, ::-1]
    lights = union(poly((-10.6, 4), (-7, 0.4), (-5.8, 0.4), (-9.4, 4.4)), poly((-10.6, 8), (-9.4, 7.6), (-5.8, 11.6), (-7, 11.6)))
    lights = union(lights, lights[:, ::-1], box(52, -2.6, 68, -1.5, 0.4), box(52, 13.5, 68, 14.6, 0.4))
    def mech(l):
        for a in (armor[0], flipped, armor[1], armor[2]): solid(l, a, (0.6, 0.66, 0.78))
        l.add((0.45, 0.14, 0.02), inside(lights))
        for x in (3.4, 116.6):
            for y in (-2.6, 14.6): l.add((0.1, 0.1, 0.12), inside(disc(x, y, 0.8)))
    make("mech", union(box(-1.4, -1, 121.4, 13, 0.4), armor[0], flipped, armor[1], armor[2]), base, fade * (0.88 + 0.12 * (X % 14.75 < 13.9)), frame=np.array([0.42, 0.46, 0.56]), trim=mech, gloss=0.22,
         glow=lambda l: neon(l, lights, (1, 0.5, 0.1), core=0.05, halo=2.2, power=0.75))

    # wir
    cells = 15.0
    u, v = (X % cells) - cells / 2, (Y - 6) * 1.25
    arms = 0.5 + 0.5 * np.sin(2 * np.arctan2(v, u) + np.hypot(u, v) * 1.15)
    make("vortex", box(-1, -1, 121, 13, 6.4), box(0.8, 0.8, 119.2, 11.2, 5.2), clip(0.34 + 0.66 * arms ** 1.7), gloss=0.2, back=0.04, frame=np.array([0.5, 0.72, 0.95]),
         glow=lambda l: l.add((0.6, 0.85, 1), inside(box(0.8, 0.8, 119.2, 11.2, 5.2)) * arms ** 6 * 0.75))

    # kometa: ogon i jasna glowa
    tail = lambda m: np.maximum(union(poly((0, 4.6 + m * 0.3), (108, m), (108, 12 - m), (0, 7.4 - m * 0.3)), disc(113.4, 6, 6.4 - m)), -X + m * 0.2)
    streak = noise(3, 44, 331)
    rng = np.random.default_rng(333)
    sparks = [(x, y, r) for x, y, r in zip(rng.uniform(2, 96, 26), rng.uniform(-4, 16, 26), rng.uniform(0.7, 1.8, 26)) if abs(y - 6) > 3.4 + x * 0.034]
    stars = union(*[union(gem(x, y, r * 0.42, r * 1.7), gem(x, y, r * 1.7, r * 0.42)) for x, y, r in sparks])
    def comet(l):
        l.add((1, 0.9, 0.6), inside(stars, 0.5))
        l.add((1, 0.85, 0.5), inside(np.abs(tail(0)) - 0.25, 0.6) * clip((X - 20) / 80) * 0.9)
    make("comet", tail(-0.4), tail(0.7), clip((0.5 + 0.42 * streak) * (0.72 + 0.4 * X / 120) + 0.5 * clip(1 - disc(113.4, 6, 0) / 6)), gloss=0.12, trim=comet,
         glow=lambda l: (l.add((1, 0.85, 0.5), clip(1 - disc(113.4, 6, 0) / 9) ** 1.4 * 0.8), neon(l, stars, (1, 0.8, 0.4), core=0.1, halo=1.4)))

    # szyna: cewki, przez ktore biegnie impuls
    coils = union(*[box(x, y, x + 3.4, y + 3.4, 0.5) for x in np.arange(5, 114, 9.6) for y in (-3.7, 12.3)])
    rails = union(box(-9, -2.1, 129, -0.7, 0.4), box(-9, 12.7, 129, 14.1, 0.4))
    slots = union(*[box(x + 1.2, y + 0.6, x + 2.2, y + 2.8) for x in np.arange(5, 114, 9.6) for y in (-3.7, 12.3)])
    def rail(l):
        solid(l, rails, (0.66, 0.7, 0.8))
        solid(l, coils, (0.85, 0.5, 0.25))
        l.add((0.05, 0.16, 0.24), inside(slots))
    make("rail", union(box(0, 0, 120, 12, 0.4), coils, rails), base, 0.62 + 0.38 * clip(1 - C / 4.4), gloss=0.14, trim=rail, back=0.04,
         glow=lambda l: (neon(l, slots, CYAN, core=0.1, halo=2.6, power=0.8), l.add(CYAN, inside(rails + 0.4) * 0.6)))

    # korektor dzwieku
    rng = np.random.default_rng(341)
    n, step = 40, 118.2 / 40
    col = np.clip(((X - 0.9) / step).astype(int), 0, n - 1)
    tall = clip(0.62 + 0.3 * np.sin(np.arange(n) * 0.62) + rng.uniform(-0.22, 0.22, n), 0.25, 1)[col]
    seg_y = (11.1 - Y) / 10.2
    bar = inside(np.abs((X - 0.9) % step - step / 2) - step * 0.36, 0.3) * (seg_y < tall) * inside(np.abs(seg_y * 9 % 1 - 0.5) - 0.38, 0.12)
    make("equalizer", box(-0.4, -0.4, 120.4, 12.4, 1), box(0.9, 0.9, 119.1, 11.1, 0.4), clip(0.55 + 0.5 * seg_y), hole=clip(bar + 0.13), gloss=0.05, rim=0.1, back=0.03,
         glow=lambda l: l.add(WHITE, inside(base) * bar * (seg_y > tall - 0.12) * 0.8))

    # wlocznia
    point = np.maximum(union(poly((106, -1.6), (117, -4.6), (133.6, 6), (117, 16.6), (106, 13.6)), gem(107, 6, 6, 9.8)), -poly((0, 0.5), (108, 0.5), (120.4, 6), (108, 11.5), (0, 11.5)))
    shaft = lambda m: poly((m, m), (108, m), (120 - m * 1.8, 6), (108, 12 - m), (m, 12 - m))
    tassel = [leaf(-0.5, 6 + k * 1.1, -12.6 + abs(k) * 1.4, k * 2.6, 1.5) for k in (-3, -2, -1, 0, 1, 2, 3)]
    def spear(l):
        for i, t in enumerate(tassel): solid(l, t, (0.82, 0.1, 0.12) if i % 2 else (0.98, 0.3, 0.2), line=0.35)
        solid(l, point, (0.86, 0.89, 0.96))
        for x in (-0.6, 101): solid(l, np.maximum(box(x, -1.8, x + 3, 13.8, 0.8), -box(-20, 0.9, 140, 11.1)) if x > 0 else box(x - 1, -1.8, x + 1.8, 13.8, 0.8), (1, 0.76, 0.3))
    make("spear", union(shaft(-0.3), point, *tassel), shaft(0.8), fade, trim=spear, gloss=0.26)

    # pajeczyna
    strands = []
    for cx, cy, a0, a1 in ((-9, -4.6, 0.05, 1.2), (129, -4.6, np.pi - 1.2, np.pi - 0.05)):
        for t in np.linspace(a0, a1, 5): strands.append(seg(cx, cy, cx + 34 * np.cos(t), cy + 34 * np.sin(t)))
        r, t = np.hypot(X - cx, Y - cy), np.arctan2(Y - cy, X - cx)
        sag = np.abs(((t - a0) / (a1 - a0) * 4) % 1 - 0.5)
        ok = (t > a0 - 0.02) & (t < a1 + 0.02) & (r < 31)
        strands.append(np.where(ok, np.abs((r + 2.4 * (0.5 - sag) * 1.6 + 2.2) % 5.6 - 2.8), 9))
    web = union(*strands)
    spider = union(gem(124, 13, 2.2, 3.2), disc(124, 9.8, 1.4))
    legs = union(*[path((124, 11), (124 + s * 3.4, 11 + k * 1.6 - 1.6), (124 + s * 5.6, 12.4 + k * 2.4 - 1.4)) for s in (-1, 1) for k in (-1, 0, 1, 2)])
    def webs(l):
        l.add((0.92, 0.94, 1), inside(web - 0.17, 0.4) * 0.85)
        l.add((0.05, 0.04, 0.05), inside(legs - 0.42, 0.4))
        solid(l, spider, (0.3, 0.26, 0.32))
        l.add(RED, inside(gem(124, 13.2, 0.8, 1.6), 0.4))
    make("web", union(box(-0.8, -0.8, 120.8, 12.8, 1), spider), base, fade * (0.9 + 0.1 * noise(30, 4, 351)), frame=np.array([0.42, 0.42, 0.5]), trim=webs, gloss=0.2)

    # feniks: plomienne skrzydla
    plume = []
    for s, x0 in ((-1, 1), (1, 119)):
        for y0, dx, dy, w in ((10.5, 9, 4.6, 1.6), (9, 12, 1.4, 1.9), (7.4, 13.6, -2.6, 2.1), (5.6, 13.4, -6.6, 2.1), (3.4, 10.4, -8.4, 1.9), (1.8, 6, -7.4, 1.6)): plume.append((leaf(x0, y0, s * dx, dy, w)))
    crest = [leaf(x, 0.6, 2.4 * k, -4.6 - (k == 0) * 1, 1.3) for x in (60,) for k in (-2, -1, 0, 1, 2)]
    def flames(l):
        for d in plume + crest:
            hot = clip(-d / 1.5)
            l.add((0.35, 0.05, 0), inside(d - 0.5))
            l.add(rgb(1 + 0 * X, 0.3 + 0.6 * hot, 0.05 + 0.45 * hot ** 2), inside(d))
        solid(l, gem(60, 0.2, 2.6, 2.8), (1, 0.8, 0.35))
    make("phoenix", union(box(-1, -1, 121, 13, 1.4), *plume, *crest), base, clip(0.55 + 0.45 * noise(18, 4, 361) + 0.2 * (1 - T)), frame=np.array([1, 0.68, 0.25]), trim=flames, gloss=0.16,
         glow=lambda l: [l.add((1, 0.5, 0.1), clip(1 - np.maximum(d + 0.6, 0) / 2.4) ** 2 * 0.5) for d in plume + crest])

    # pustka: macki i oko
    arms_ = []
    rng = np.random.default_rng(371)
    for i, x in enumerate(np.concatenate([np.arange(4, 50, 8.6), np.arange(74, 120, 8.6)])):
        for y0, way in ((0, -1), (12, 1)):
            bend, tall_ = rng.uniform(-3, 3), rng.uniform(3, 4.8)
            pts = [(x + bend * np.sin(t * 2.6), y0 + way * tall_ * t) for t in np.linspace(0, 1, 6)]
            arms_.append(union(*[seg(*a, *b) - 1.05 * (1 - k / 5.4) for k, (a, b) in enumerate(zip(pts, pts[1:]))]))
    for s, x0 in ((-1, 0), (1, 120)):
        for k in (-1, 0, 1):
            pts = [(x0 + s * 12.6 * t, 6 + k * 3.4 + 2.4 * k * np.sin(t * 3) + 0.8 * np.sin(t * 7)) for t in np.linspace(0, 1, 8)]
            arms_.append(union(*[seg(*a, *b) - 1.7 * (1 - i / 7.4) for i, (a, b) in enumerate(zip(pts, pts[1:]))]))
    eye = np.maximum(disc(60, 5, 9.4), disc(60, -7.6, 9.4))
    def void(l):
        for a in arms_: solid(l, a, (0.36, 0.2, 0.52), 0.18, 1.2, 0.4)
        solid(l, eye, (0.62, 0.4, 0.85), line=0.7)
        l.add((0.06, 0.02, 0.09), inside(eye + 0.7)); l.add((0.9, 0.35, 1), inside(disc(60, -1.3, 1.7))); l.add(BLACK, inside(gem(60, -1.3, 0.55, 1.8), 0.3))
    make("void", union(box(-0.8, -0.8, 120.8, 12.8, 1.6), eye, *arms_), base, clip(0.3 + 0.75 * noise(10, 3, 372, 4) ** 1.3), frame=np.array([0.4, 0.24, 0.58]), trim=void, gloss=0.14, back=0.03,
         glow=lambda l: (l.add((0.85, 0.3, 1), clip(1 - np.maximum(disc(60, -1.3, 1.5), 0) / 3) ** 2 * 0.9), l.add((0.6, 0.25, 1), clip(1 - np.abs(box(-0.4, -0.4, 120.4, 12.4, 1.6)) / 1.6) ** 2 * 0.55)))


# ---------------------------------------------------------------------------
# Boczne: Q w poprzek (0 = zewnetrzna krawedz), A wzdluz, patrz build_side.py
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    X, Y = c.X, c.Y
    box, disc, gem, seg, spike, leaf, union, inside = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union, B.inside
    flat = np.maximum(-Y, Y - 256)
    q, a, L = c.arc(46, 6)
    q9, a9, L9 = c.arc(46, 14)                               # odsuniety luk: wiecej miejsca na ozdoby na zewnatrz
    neon = lambda l, d, color, **k: tube(l, inside, d, color, **{"core": 0.7, "halo": 5, **k})
    ramp = B.ramp

    def band(q, a, half, thick, rim):
        end = np.maximum(flat, np.abs(a) - half)
        return np.maximum(np.maximum(-q, q - thick), end), np.maximum(np.maximum(-q - rim, q - thick - rim), end - rim)

    def make(key, *args, **k): B.make(c, key, *args, **k)
    within = lambda d, lim: np.where(np.abs(lim[0]) < lim[1], d, 99)

    # podwojny neon
    T = 12
    inner, outer = band(q9, a9, L9, T, 1.6)
    def sign(l):
        neon(l, within(np.abs(q9 + 6.5), (a9, L9 - 16)), PINK, core=1.1, halo=6)
        neon(l, np.abs(band(q9, a9, L9, T, 1.6)[1]), CYAN, core=0.8, halo=4.5)
        for s in (-1, 1): neon(l, seg(q9, a9, -6.5, s * (L9 - 16), 2, s * (L9 + 1)), PINK, core=1.1, halo=6)
    make("sideneon", outer, inner, q9 / T, 0.7 + 0.3 * clip(1 - np.abs(q9 / T - 0.5) * 2), sign, gloss=0.15, back=0.04, glow=sign)

    # obwod
    rng, traces, dots = np.random.default_rng(403), [], []
    for i, y in enumerate(np.arange(-L9 + 12, L9 - 6, 17)):
        n, up = rng.uniform(9, 17), rng.uniform(5, 10) * (1 if i % 2 else -1)
        traces.append(union(seg(q9, a9, -1, y, -4, y), seg(q9, a9, -4, y, -n * 0.75, y + up), seg(q9, a9, -n * 0.75, y + up, -n, y + up)))
        dots.append(disc(q9, a9, -n - 1.4, y + up, 2.1))
        if i % 3 == 1:
            traces.append(seg(q9, a9, T + 1, y + 4, T + 7, y + 4)); dots.append(disc(q9, a9, T + 8, y + 4, 1.8))
    lines, pads = union(*traces), union(*dots)
    inner, outer = band(q9, a9, L9, T, 2.2)
    def circuit(l):
        neon(l, lines, (0.2, 1, 0.72), core=0.6, halo=3)
        l.add((0.85, 1, 0.95), inside(pads)).add((0.02, 0.1, 0.08), inside(pads + 1.1))
    weave = np.minimum(np.abs(a9 % 15 - 7.5), np.abs((q9 + a9 * 0.5) % 13 - 6.5))
    make("sidecircuit", union(outer, pads), inner, q9 / T, ramp(q9 / T) * (0.8 + 0.35 * inside(weave - 0.5, 1.4)), circuit, (0.2, 0.52, 0.42), gloss=0.25,
         glow=lambda l: neon(l, union(lines, pads), (0.3, 1, 0.8), core=1, halo=5))

    # hologram: trzy odcinki, luk pomocniczy z przerwami
    T = 14
    part = np.abs((a9 + L9) / (2 * L9) * 3 % 1 - 0.5)
    inner, outer = band(q9, a9, L9, T, 1.2)
    side = np.where((part < 0.4) & (np.abs(a9) < L9), np.abs(q9 + 5), 99)
    far = np.where(np.abs(a9) < L9 * 0.34, np.abs(q9 + 10.5), 99)
    arrows = union(*[np.maximum(np.abs(np.abs(a9 - k * 7) * 0.7 - (q9 + 17)) - 1, np.abs(a9 - k * 7) - 4) for k in (-1, 0, 1)])
    def holo(l):
        l.add(CYAN, inside(np.abs(outer) - 0.6, 1.1) * 0.9)
        neon(l, side, CYAN, core=0.7, halo=3.4)
        l.add((0.7, 0.98, 1), inside(far - 1.5) * (np.abs(a9 % 5 - 2.5) < 1.6))
        l.add((0.7, 0.98, 1), inside(arrows))
    make("sideholo", outer, inner, q9 / T, (0.7 + 0.3 * (Y % 3.4 < 1.8)) * (0.68 + 0.4 * clip(1 - np.abs(q9 / T - 0.5) * 2)), holo, gloss=0.08, back=0.05,
         glow=lambda l: (neon(l, union(side, far), CYAN, core=0.9, halo=6), l.add(CYAN, clip(1 - np.abs(outer) / 5) ** 2 * 0.5)))

    # plaster
    T = 18
    inner, outer = band(q, a, L, T, 2.4)
    dist, val = hexes(q - T / 2, a, 9.6)
    make("sidehex", outer, inner, q / T, clip(0.38 + 0.44 * val + 0.3 * clip(dist / 3.6)) * inside(0.5 - dist, 0.8) + 0.1, lambda l: l.add(BLACK, inside(inner) * inside(dist - 0.5, 0.8) * 0.5), (0.42, 0.46, 0.55), gloss=0.2,
         glow=lambda l: l.add(rgb(0.4 + 0.6 * val, 0.9 + 0 * X, 1 + 0 * X), inside(inner) * (val > 0.7) * clip(dist / 2.4) * 0.8))

    # plazma
    T = 16
    inner, outer = band(q, a, L, T, 2.4)
    ridge = clip(1 - np.abs(c.noise(9, 18, 411, 4) - 0.5) / 0.05) ** 1.5 + 0.7 * clip(1 - np.abs(c.noise(14, 28, 412, 4) - 0.5) / 0.045) ** 1.5
    knobs = [disc(q, a, T / 2, s * (L + 1), 9.5) for s in (-1, 1)]
    def balls(l):
        for d in knobs: l.solid(d, (0.6, 0.55, 0.7), dome=0.35)
        for s in (-1, 1): l.jewel(q, a, T / 2, s * (L + 1), 5, 5, (0.75, 0.4, 1))
    make("sideplasma", union(outer, *knobs), inner, q / T, clip(0.34 + 0.28 * c.noise(4, 10, 413) + 0.75 * ridge), balls, (0.6, 0.45, 0.85), gloss=0.3, back=0.04,
         glow=lambda l: l.add(rgb(0.75 + 0.25 * clip(ridge), 0.5 + 0.5 * clip(ridge), 1 + 0 * X), inside(inner) * clip(ridge) * 0.75))

    # reaktor
    T = 14
    inner, outer = band(q, a, L, T, 3)
    caps = [box(q, a, -6, min(s * (L - 24), s * (L + 5)), T + 6, max(s * (L - 24), s * (L + 5)), 2.5) for s in (-1, 1)]
    caps = [np.maximum(d, -np.maximum(np.maximum(1 - q, q - T + 1), np.abs(a) - L + 7)) for d in caps]
    stripes = ((q + a) % 9 < 4.5)[..., None]
    lamps = union(*[disc(q, a, -6.6, y, 2.5) for y in np.linspace(-L * 0.66, L * 0.66, 9)])
    def reactor(l):
        l.solid(union(*[disc(q, a, -5.6, y, 4.4) for y in np.linspace(-L * 0.66, L * 0.66, 9)]), (0.45, 0.47, 0.52))
        l.add((0.4, 0.08, 0.04), inside(lamps))
        for d in caps:
            l.solid(d, (0.95, 0.72, 0.1))
            l.add(np.where(stripes, np.array([0.08, 0.08, 0.09]), np.array([0.95, 0.7, 0.08])), inside(d + 1.6) * 0.92)
    make("sidereactor", union(outer, lamps - 2, *caps), inner, q / T, ramp(q / T) * (0.84 + 0.16 * np.sin(a * 0.3) ** 2), reactor, (0.42, 0.44, 0.5),
         glow=lambda l: neon(l, lamps, (1, 0.32, 0.08), core=0.2, halo=7, power=0.8))

    # strumien danych
    T = 17
    inner, outer = band(q, a, L, T, 1.4)
    gx, gy = q / T * 4, (a + L) / 4.6
    bits = np.random.default_rng(421).random((130, 4))[np.clip(gy.astype(int), 0, 129), np.clip(gx.astype(int), 0, 3)]
    cell = inside(np.maximum(np.abs(gx % 1 - 0.5) - 0.36, np.abs(gy % 1 - 0.5) - 0.33), 0.14)
    edges = union(within(np.abs(q + 4.4) - 0.6, (a, L)), *[box(q, a, -7.4, y, -3.4, y + 13, 0.5) for y in (-L + 4, -48, 34, L - 20)])
    make("sidedata", outer, inner, q / T, clip(0.14 + 0.95 * bits ** 1.4 * cell), lambda l: l.add((0.55, 1, 0.75), inside(edges)), gloss=0.0, back=0.03 + 0.12 * cell * (bits > 0.6),
         glow=lambda l: l.add((0.7, 1, 0.85), inside(inner) * cell * (bits > 0.5) * 0.85))

    # miecz swietlny
    qs, As, Ls = c.arc(26, 22)
    T = 13
    tip = Ls - np.abs(As)
    round_ = np.where(As < -Ls + T, np.hypot(qs - T / 2, As + Ls - T / 2) - T / 2, np.abs(qs - T / 2) - T / 2)
    inner = np.maximum(np.where(As < -Ls + T / 2, round_, np.abs(qs - T / 2) - T / 2), flat)
    grip = union(box(qs, As, -1, Ls - 1, T + 1, Ls + 25, 2.5), box(qs, As, -4, Ls - 3, T + 4, Ls + 4, 1.6))
    core = np.abs(qs - T / 2)
    def saber(l):
        l.solid(grip, (0.8, 0.83, 0.9))
        for k in range(3): l.add((0.07, 0.07, 0.08), inside(box(qs, As, -1, Ls + 11.5 + k * 4, T + 1, Ls + 13.4 + k * 4)))
        l.add(RED, inside(disc(qs, As, T / 2, Ls + 8, 1.7)))
    make("sidesaber", union(inner - 1, grip), inner, qs / T, clip(0.62 + 0.42 * clip(1 - core / 6) ** 0.6), saber, gloss=0, back=0.05, spread=14,
         glow=lambda l: l.add((0.85, 0.93, 1), inside(np.maximum(core - 2, inner + 3), 4) * 0.85))

    # pryzmat
    T = 14
    inner, outer = band(q, a, L, T, 3.4)
    hue = rainbow(clip((a + L) / (2 * L)) * 0.999)
    ends = [gem(q, a, T / 2, s * (L + 2), 13, 17) for s in (-1, 1)]
    make("sideprism", union(outer, *ends), inner, q / T, 0.55 + 0.45 * np.abs(((q * 1.2 + a) / 16) % 2 - 1), lambda l: [l.solid(d, hue, 0.4, 1.2) for d in ends] and l.add(WHITE, inside(union(*[gem(q, a, T / 2 - 1.5, s * (L + 2) - 2, 3.4, 5) for s in (-1, 1)]), 2) * 0.7), hue, gloss=0.3,
         glow=lambda l: l.add(hue, clip(1 - np.minimum(np.abs(q + 1.7), np.abs(q - T - 1.7)) / 5) ** 1.6 * (np.abs(a) < L + 2)))

    # mecha
    T = 13
    inner, outer = band(q9, a9, L9, T, 2.2)
    plates, slits = [], []
    for y in np.linspace(-L9 + 20, L9 - 20, 7):
        plates.append(np.maximum(np.maximum(np.maximum(-q9 - 13 + np.abs(a9 - y) * 0.28, q9 - 1), np.abs(a9 - y - (q9 + 6) * 0.5) - 13), -(inner + 1)))
        slits.append(box(q9, a9 - (q9 + 6) * 0.5, -9, y - 1.3, -3, y + 1.3, 0.6))
    ends = [box(q9, a9, -5, s * (L9 + 1) - 6, T + 5, s * (L9 + 1) + 6, 2.5) for s in (-1, 1)]
    slot = union(*slits)
    def mech(l):
        for d in plates + ends: l.solid(d, (0.6, 0.66, 0.78))
        l.add((0.45, 0.14, 0.02), inside(slot))
        for s in (-1, 1): l.add((0.1, 0.1, 0.12), inside(union(disc(q9, a9, 0, s * (L9 + 1), 1.8), disc(q9, a9, T, s * (L9 + 1), 1.8))))
    make("sidemech", union(outer, *plates, *ends), inner, q9 / T, ramp(q9 / T) * (0.86 + 0.14 * (a9 % 20 < 18.6)), mech, (0.42, 0.46, 0.56),
         glow=lambda l: neon(l, slot, (1, 0.5, 0.1), core=0.2, halo=6, power=0.8))

    # pustka
    T = 14
    inner, outer = band(q9, a9, L9, T, 2.4)
    rng, tent = np.random.default_rng(431), []
    for y in np.linspace(-L9 + 6, L9 - 6, 15):
        n, w = rng.uniform(12, 19), rng.uniform(-1, 1)
        pts = [(-n * t, y + 9 * w * np.sin(t * 3.4) + 5 * t) for t in np.linspace(0, 1, 7)]
        tent.append(union(*[seg(q9, a9, *u, *v) - 3.3 * (1 - i / 6.4) for i, (u, v) in enumerate(zip(pts, pts[1:]))]))
    eyes = [(T / 2, -L9 + 2), (T / 2, L9 - 2)]
    def void(l):
        for d in tent: l.solid(d, (0.36, 0.2, 0.52), 0.18, 1.2)
        for x, y in eyes:
            l.solid(gem(q9, a9, x, y, 13, 9), (0.5, 0.3, 0.72)); l.add((0.06, 0.02, 0.09), inside(disc(q9, a9, x, y, 5)))
            l.add((0.9, 0.35, 1), inside(disc(q9, a9, x, y, 3.8))); l.add(BLACK, inside(gem(q9, a9, x, y, 1.3, 4)))
    make("sidevoid", union(outer, *tent, *[gem(q9, a9, x, y, 13, 9) for x, y in eyes]), inner, q9 / T, clip(0.3 + 0.75 * c.noise(5, 12, 432, 4) ** 1.3), void, (0.4, 0.24, 0.58), gloss=0.22, back=0.04,
         glow=lambda l: ([l.add((0.85, 0.3, 1), clip(1 - np.maximum(disc(q9, a9, x, y, 3), 0) / 8) ** 2 * 0.9) for x, y in eyes], l.add((0.6, 0.25, 1), clip(1 - np.abs(outer) / 5) ** 2 * 0.55)))

    # feniks
    plume = []
    for y in np.linspace(L9 - 4, -L9 + 14, 13):
        n = 17 + 10 * np.cos(y / L9 * 1.3)
        plume.append(leaf(q9, a9, 3, y, -n * 0.78, -n * 0.72, 5))
    tail = [leaf(q9, a9, T / 2, L9 - 4, k * 5, 32 - abs(k) * 5, 4) for k in (-1.4, 0, 1.4)]
    def flames(l):
        for d in plume + tail:
            hot = clip(-d / 3.6)
            l.add((0.35, 0.05, 0), inside(d - 1.1))
            l.add(rgb(1 + 0 * X, 0.28 + 0.62 * hot, 0.04 + 0.45 * hot ** 2), inside(d))
        l.solid(gem(q9, a9, T / 2, -L9 - 1, 10, 14), (1, 0.76, 0.3)); l.jewel(q9, a9, T / 2, -L9 - 1, 4.4, 6.4, RED)
    make("sidephoenix", union(outer, *plume, *tail), inner, q9 / T, clip(0.55 + 0.45 * c.noise(6, 20, 441) + 0.1), flames, (1, 0.68, 0.25), gloss=0.25,
         glow=lambda l: [l.add((1, 0.5, 0.1), clip(1 - np.maximum(d + 1.5, 0) / 6) ** 2 * 0.5) for d in plume + tail])

    # interfejs: cienki pasek i wspolsrodkowe luki
    qh, ah, Lh = c.arc(46, 20)
    T = 9
    inner, outer = band(qh, ah, Lh, T, 1.2)
    ring1, ring2 = within(np.abs(qh + 7), (ah, Lh * 0.72)), within(np.abs(qh + 15) - 1.6, (ah + 20, Lh * 0.36))
    ticks = union(*[box(qh, ah, -12 if i % 4 == 0 else -9.6, y - 0.6, -6.4, y + 0.6) for i, y in enumerate(np.linspace(-Lh * 0.7, Lh * 0.7, 41))])
    marks = union(disc(qh, ah, -7, -Lh * 0.72, 3), disc(qh, ah, -7, Lh * 0.72, 3), box(qh, ah, T + 4, -Lh * 0.2, T + 5.6, Lh * 0.2, 0.6))
    def iface(l):
        l.add(CYAN, inside(np.abs(outer) - 0.4, 0.9) * 0.8)
        neon(l, ring1, CYAN, core=0.5, halo=2.6)
        l.add((0.7, 0.98, 1), inside(ticks) * 0.85); l.add(AMBER, inside(ring2) * (np.abs(ah % 9 - 4.5) < 3.6)); l.add((0.8, 1, 1), inside(marks))
    make("sidehud", outer, inner, qh / T, 0.72 + 0.28 * clip(1 - np.abs(qh / T - 0.5) * 2), iface, gloss=0.1, back=0.05,
         glow=lambda l: (neon(l, ring1, CYAN, core=0.8, halo=6), neon(l, marks, CYAN, core=0.1, halo=5), l.add(AMBER, inside(ring2) * 0.7)))

    # zegar: podzialka, czerwone pole przy koncu zycia
    T = 12
    inner, outer = band(q9, a9, L9, T, 2.6)
    scale = [box(q9, a9, -14 if i % 5 == 0 else -9, y - (1.1 if i % 5 == 0 else 0.7), -4.5, y + (1.1 if i % 5 == 0 else 0.7)) for i, y in enumerate(np.linspace(-L9 + 2, L9 - 2, 31))]
    zone = within(np.abs(q9 + 4.4) - 1.2, (a9 - L9 * 0.8, L9 * 0.2))
    def gauge(l):
        l.add(BLACK, inside(union(*scale) - 1) * 0.7); l.add((0.95, 0.95, 0.9), inside(union(*scale))); l.add(RED, inside(zone))
        l.add((0.95, 0.95, 0.9), inside(within(np.abs(q9 + 4.4) - 0.5, (a9 + L9 * 0.2, L9 * 0.8))))
        for s in (-1, 1): l.solid(disc(q9, a9, T / 2, s * (L9 + 1), 8), (0.82, 0.84, 0.9), dome=0.4)
    make("sidegauge", union(outer, *[disc(q9, a9, T / 2, s * (L9 + 1), 8) for s in (-1, 1)]), inner, q9 / T, ramp(q9 / T), gauge, (0.8, 0.82, 0.88),
         glow=lambda l: neon(l, zone, RED, core=0.2, halo=6))

    # DNA
    T = 11
    inner, outer = band(q9, a9, L9, T, 1)
    w = 0.115
    wave = lambda s: np.abs(q9 - T / 2 - s * 11 * np.sin(a9 * w)) / np.hypot(1, 11 * w * np.cos(a9 * w)) - 2.1
    strands = [np.maximum(wave(s), np.abs(a9) - L9 - 2) for s in (-1, 1)]
    rungs = [box(q9, a9, T / 2 - abs(11 * np.sin(y * w)), y - 1, T / 2 + abs(11 * np.sin(y * w)), y + 1, 0.6) for y in np.arange(-L9 + 4, L9, 6.83)]
    front = np.cos(a9 * w)
    def dna(l):
        l.solid(np.maximum(union(*rungs), -(inner + 0.5)), (0.75, 0.8, 0.9))
        for d, col, s in ((strands[0], (0.3, 0.8, 1), 1), (strands[1], (1, 0.35, 0.65), -1)): l.solid(np.where(front * s > 0, d, np.maximum(d, -(inner + 0.4))), col, 0.35, 1.15)
    make("sidedna", union(outer, *strands), inner, q9 / T, ramp(q9 / T) * (0.8 + 0.2 * np.cos(a9 * w * 2)), dna, gloss=0.35,
         glow=lambda l: (neon(l, strands[0], (0.3, 0.8, 1), core=0.1, halo=5), neon(l, strands[1], (1, 0.35, 0.65), core=0.1, halo=5)))

    # lancuch
    T = 12
    inner, outer = band(q, a, L, T, 1)
    pitch = 2 * L / 13
    k = np.round(a / pitch)
    da = a - k * pitch
    ring = np.abs(np.hypot(np.maximum(np.abs(da) - pitch * 0.32, 0), q - T / 2) - T / 2 - 2.4) - 2.3
    half = (a / pitch + 0.5) % 1
    link = box(q, a - (np.floor(a / pitch) + 0.5) * pitch, T / 2 - 2.4, -pitch * 0.34, T / 2 + 2.4, pitch * 0.34, 2.2)
    chain = np.maximum(ring, np.abs(a) - L - 9)
    steel_ = np.array((0.72, 0.75, 0.82))[None, None] * (0.8 + 0.35 * c.noise(40, 90, 451))[..., None]
    def links(l):
        l.solid(np.maximum(link, np.abs(a) - L + 4), steel_, 0.3, 1.1)
        l.solid(chain, steel_)
    make("sidechain", union(outer, chain), inner, q / T, ramp(q / T), links, gloss=0.3)

    # glitch
    T = 14
    rng = np.random.default_rng(461)
    rows = np.clip(((a + L) / 9).astype(int), 0, 40)
    jump = np.where(rng.random(41) < 0.4, rng.uniform(-5, 5, 41), 0)[rows]
    qg = q9 - jump * 0.55
    end = np.maximum(flat, np.abs(a9) - L9)
    inner, outer = np.maximum(np.maximum(-qg, qg - T), end), np.maximum(np.maximum(-qg - 1, qg - T - 1), end - 1)
    noise_ = rng.random((41, 5))[rows, np.clip((qg / T * 5).astype(int), 0, 4)]
    chips = [box(q9, a9, x, y, x + w_, y + h) for x, y, w_, h in zip(rng.uniform(-18, -5, 20), rng.uniform(-L9, L9 - 4, 20), rng.uniform(3, 9, 20), rng.uniform(1.4, 3.2, 20))]
    def ghosts(l):
        for s, col in ((-3.2, CYAN), (3.2, PINK)):
            l.add(col, inside(np.maximum(np.abs(qg - (0 if s < 0 else T) - s) - 0.9, np.abs(a9) - L9)))
            for d in chips[(0 if s < 0 else 1)::2]: l.add(col, inside(d) * 0.95)
    make("sideglitch", outer, inner, clip(qg / T), (0.5 + 0.5 * noise_) * (0.8 + 0.2 * (rows % 2)), ghosts, gloss=0.05, back=0.04, glow=ghosts)

    # korektor: slupki rosnace na zewnatrz
    T = 26
    n, step = 44, 2 * L / 44
    row = np.clip(((a + L) / step).astype(int), 0, n - 1)
    tall = clip(0.6 + 0.3 * np.sin(np.arange(n) * 0.55) + np.random.default_rng(471).uniform(-0.2, 0.2, n), 0.25, 1)[row]
    inner, outer = band(q, a, L, T, 1.2)
    out_ = (T - q) / T
    lit = inside(np.abs((a + L) % step - step / 2) - step * 0.33, 0.8) * (out_ < tall)
    make("sideequalizer", np.maximum(outer, (out_ - tall) * T - 2), inner, q / T, clip(0.55 + 0.5 * out_), lambda l: l.add((0.75, 0.8, 0.9), inside(within(np.abs(q - T - 2.6) - 0.8, (a, L)))), hole=lit, gloss=0.05, back=0.04,
         glow=lambda l: l.add(WHITE, inside(inner) * lit * (out_ > tall - 0.13) * 0.85))


def orbs():
    c = B.Canvas(256, 256, 128, 128, 2)
    X, Y = c.X, c.Y
    R, ang = np.hypot(X - 64, Y - 64), np.arctan2(Y - 64, X - 64)
    ball = 0.42 + 0.42 * clip(1 - np.hypot(X - 48, Y - 42) / 74) + 0.2 * clip((R - 40) / 24) ** 2
    turn = lambda n, k, width: np.abs((ang / (2 * np.pi) * n + k) % 1 - 0.5) < width / 2
    dist, val = hexes(X - 64, Y - 64, 13)

    def cyber(l):
        for r0, n, k, w, col in ((70, 3, 0.1, 0.8, CYAN), (75.5, 5, 0.3, 0.55, PINK), (66.6, 1, 0, 1, CYAN)): l.add(col, B.inside(np.abs(R - r0) - (1.4 if r0 > 67 else 0.5)) * turn(n, k, w))
        l.add((0.8, 1, 1), B.inside(np.abs(R - 72.6) - 1.2) * turn(60, 0, 0.35) * 0.8)
    B.shell(c, "orbcyber", R - 68, ball * (0.75 + 0.35 * val) * (0.55 + 0.45 * B.inside(0.6 - dist, 1)), cyber, None,
            glow=lambda l: [l.add(col, clip(1 - np.abs(R - r0) / 5) ** 2 * turn(n, k, w)) for r0, n, k, w, col in ((70, 3, 0.1, 0.8, CYAN), (75.5, 5, 0.3, 0.55, PINK))])

    ridge = clip(1 - np.abs(c.noise(5, 5, 501, 4) - 0.5) / 0.045) ** 1.4 + 0.7 * clip(1 - np.abs(np.sin(ang * 3.5 + R * 0.07 + 5 * c.noise(4, 4, 502))) / 0.12) ** 1.5 * clip(1 - R / 66)
    prongs = [B.leaf(X, Y, 64 + 60 * np.cos(t), 64 + 60 * np.sin(t), 20 * np.cos(t + 0.5), 20 * np.sin(t + 0.5), 6) for t in np.radians(range(0, 360, 45))]
    def claws(l):
        for d in prongs: l.solid(d, (0.62, 0.58, 0.78))
    B.shell(c, "orbplasma", B.union(R - 69, *prongs), clip(0.32 + 0.35 * ball + 0.8 * ridge), claws, (0.5, 0.46, 0.68),
            glow=lambda l: l.add(rgb(0.75 + 0.25 * clip(ridge), 0.5 + 0.5 * clip(ridge), 1 + 0 * X), B.inside(R - 63) * clip(ridge) * 0.8))


if __name__ == "__main__":
    bars()
    sides()
    orbs()
