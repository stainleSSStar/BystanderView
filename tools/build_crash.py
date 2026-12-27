"""Rysuje style z wersji 1.11.0: druga piatka motywow glitch, kazdy jako pasek, luk, kula i ramka czatu.

    pip install pillow numpy
    python tools/build_crash.py

Motywy: niebieski ekran, peknieta matryca, zaklocona fala, zly sektor, zawieszone okna.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_chat as W
import build_deep as D
import build_side as B
from build_forge import Orb
from build_glitch import BLACK, CYAN, MAGENTA, RED, WHITE, YELLOW, clip, halo, moved, rand, split

box, disc, seg, union = B.box, B.disc, B.seg, B.union
BLUE, PALE, GREEN = (0.03, 0.24, 0.86), (0.85, 0.93, 1), (0.25, 1, 0.45)
BEZEL, GREY, TITLE = (0.13, 0.13, 0.16), (0.78, 0.78, 0.8), (0.08, 0.22, 0.8)
SECTORS = np.array([(0.12, 0.35, 0.95), (0.12, 0.35, 0.95), (0.1, 0.7, 1), (0.1, 0.7, 1), (0.2, 0.9, 0.4), (0.85, 0.92, 1), (1, 0.8, 0.1), (1, 0.1, 0.12)])
STUCK = (CYAN, MAGENTA, GREEN, YELLOW, (0.4, 0.3, 1))


def face(u, v, k):
    """Smutna buzka, symetryczna: oczy i usta wygiete w dol."""
    eyes = box(np.abs(u), v, 1.1 * k, -2.9 * k, 2.3 * k, -0.9 * k, 0.3 * k)
    return union(eyes, np.maximum(np.abs(np.hypot(u, v - 4.1 * k) - 3.1 * k) - 0.55 * k, v - 2.9 * k))


def failed(u, v, k):
    """Znaczek bledu: czerwony krazek i bialy krzyzyk."""
    return np.hypot(u, v) - 3 * k, union(seg(u, v, -1.2 * k, -1.2 * k, 1.2 * k, 1.2 * k), seg(u, v, -1.2 * k, 1.2 * k, 1.2 * k, -1.2 * k)) - 0.5 * k


def cracks(u, v, size, n, seed, width):
    """Pekniecia od punktu uderzenia: lamane promienie i odcinki pajeczyny miedzy nimi."""
    r = lambda i, j: float(rand(i, j, seed))
    steps = (0.0, 0.2, 0.45, 0.72, 1.0)
    rays = []
    for k in range(n):
        a, reach = 2 * np.pi * (k + 0.7 * r(k, 0)) / n, size * (0.55 + 0.45 * r(k, 1))
        rays.append([(reach * s * np.cos(a + 0.45 * (r(k, i + 2) - 0.5)), reach * s * np.sin(a + 0.45 * (r(k, i + 2) - 0.5))) for i, s in enumerate(steps)])
    parts = [seg(u, v, *p[i], *p[i + 1]) - width * (1 - 0.18 * i) for p in rays for i in range(4)]
    parts += [seg(u, v, *rays[k][i], *rays[(k + 1) % n][i]) - width * 0.7 for k in range(n) for i in (1, 2) if r(k, i + 9) > 0.35]
    return union(*parts)


def signal(t, step, seed, wrap=0):
    """Poszarpany przebieg -1..1 i jego nachylenie; wrap = po ilu krokach ma sie zamknac."""
    i = np.floor(t / step)
    def h(n):
        n = n % wrap if wrap else n
        return np.where(n % 2 == 0, 1, -1) * (0.12 + 0.88 * rand(n, 1, seed)) * np.where(rand(np.floor(n / 5), 2, seed) > 0.45, 1, 0.3)
    a, b = h(i), h(i + 1)
    return a + (b - a) * (t / step - i), (b - a) / step


def wave(across, along, amp, step, seed, thick, wrap=0, scale=1):
    y, slope = signal(along, step, seed, wrap)
    return np.abs(across - amp * y) / np.sqrt(1 + (amp * slope * scale) ** 2) - thick


def paint_sectors(l, inside, solid_d, i, j, u, v, g, seed):
    """Bloki dysku; czerwone maja krzyzyk. u, v licza sie od srodka bloku."""
    kind = (rand(i, j, seed) * 8).astype(int)
    color = SECTORS[kind] * (0.72 + 0.28 * clip(0.5 - v / g))[..., None]
    l.add(color, inside(solid_d))
    cross = np.where(kind == 7, np.maximum(np.minimum(np.abs(u - v), np.abs(u + v)) * 0.707 - g * 0.09, solid_d + g * 0.12), 9)
    l.add(WHITE, inside(cross))
    return kind


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, inside, solid = D.X, D.Y, D.T, D.inside, D.solid
    unit = D.S * 208 / 120
    make = lambda key, *args, **k: D.make(key, *args, **{"back": 0.03, "gloss": 0.14, "rim": 0.1, **k})
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.4)
    ring = lambda m, r=0.4: D.box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])
    keep = lambda d: np.maximum(d, -base)
    soft = clip(0.52 + 0.48 * (1 - T))

    # niebieski ekran
    panel = D.box(-13, -3.6, 133, 15.6, 0.5)
    lane = np.where(Y < 6, 1, 2)
    text = np.where((np.abs(X - 60) < 58) & (rand(np.floor(X / 1.55), lane, 81) > 0.24) & (rand(np.floor(X / 17), lane, 82) > 0.12), np.maximum(np.abs(np.abs(Y - 6) - 7.7) - 0.52, np.abs(X % 1.55 - 0.77) - 0.6), 9)
    sad = twin(face(X + 6.7, Y - 6, 1.35))
    make("bluescreen", panel, base, clip(soft * (0.86 + 0.14 * (rand(np.floor(Y / 1.2), 83) > 0.35))), trim=lambda l: (l.add(BLUE, inside(keep(panel))), l.add(PALE, inside(keep(np.abs(panel + 0.45) - 0.22)) * 0.8), l.add(PALE, inside(np.abs(base - 0.3) - 0.3)), split(l, inside, text, 0.3 * unit), split(l, inside, sad, 0.5 * unit)),
         glow=lambda l: (halo(l, sad, CYAN, 2, 0.2), l.add(CYAN, inside(moved(text, -0.8 * unit)) * 0.45), l.add(MAGENTA, inside(moved(text, 0.8 * unit)) * 0.45)))

    # peknieta matryca: pekniecia ida tez po wypelnieniu, dlatego sa cienkie
    frame = D.box(-4.4, -3.4, 124.4, 15.4, 1.2)
    crack = union(cracks(X - 3, Y - 2, 27, 11, 84, 0.24), cracks(X - 112, Y - 11, 33, 12, 85, 0.24))
    ink = union(np.hypot(X - 1, (Y - 0.5) * 1.1) - 5.2 - 1.6 * np.sin(X * 0.9 + Y * 1.3), np.hypot(X - 117, (Y - 12) * 1.1) - 6 - 1.6 * np.sin(X * 0.8 - Y * 1.1))
    lines = [(x, STUCK[n % 5]) for n, x in enumerate((22, 24.2, 41, 63, 65, 66.6, 84, 97, 99.4))]
    stuck = lambda l, power: [l.add(color, inside(np.maximum(np.abs(X - x) - 0.42, keep(frame + 0.5))) * power) for x, color in lines]
    make("cracked", frame, base, clip(soft * (1 - 0.45 * inside(ink))), trim=lambda l: (solid(l, keep(frame), BEZEL, 0.4, 1.4), stuck(l, 1), l.add((0.5, 0.15, 0.9), inside(np.maximum(keep(ink - 0.7), frame + 0.3)) * 0.9), l.add((0.02, 0.01, 0.04), inside(np.maximum(keep(ink), frame + 0.3))), l.add((0.88, 0.95, 1), inside(np.maximum(crack, frame + 0.2)) * np.where(base < 0, 0.5, 0.95))),
         glow=lambda l: (stuck(l, 0.8), halo(l, np.where(frame < 0, crack, 9), CYAN, 1.1, 0.3)))

    # zaklocona fala, na koncach slupki poziomu
    away = np.abs(Y - 6) - 9.6
    line = np.where(np.abs(X - 60) < 61.5, wave(away * np.where(Y < 6, -1, 1), X + np.where(Y < 6, 200, 0), 2.1, 1.45, 86, 0.3), 9)
    level = twin(union(*[box(X, Y, -x - 1.4, 6 - h, -x, 6 + h, 0.3) for x, h in ((3, 7.4), (5.4, 4.6), (7.8, 6), (10.2, 2.8), (12.2, 1.3))]))
    rail = np.abs(ring(0.9)) - 0.32
    make("waveform", union(ring(1.6), np.maximum(line - 0.6, np.abs(away) - 2.5), level - 0.5), base, clip(soft * (0.84 + 0.2 * (np.abs(Y - 6 - 3.4 * signal(X + 60, 2.1, 87)[0]) < 0.55))), trim=lambda l: (split(l, inside, line, 0.65 * unit, MAGENTA, CYAN, GREEN), split(l, inside, level, 0.55 * unit, MAGENTA, CYAN, GREEN), l.add(GREEN, inside(rail))),
         glow=lambda l: (halo(l, line, GREEN, 1.9, 0.55), halo(l, level, GREEN, 1.9, 0.5), halo(l, rail, GREEN, 1.6, 0.35)))

    # zly sektor: rowna siatka blokow
    g = 2.5
    ix, iy = np.where(X < 0, np.floor(X / g), np.where(X > 120, 100 + np.floor((X - 120) / g), np.floor(X / g))), np.where(Y < 0, np.floor(Y / g), np.where(Y > 12, 50 + np.floor((Y - 12) / g), np.floor(Y / 2.4)))
    u = np.where(X > 120, (X - 120) % g, X % g) - g / 2
    v = np.where(Y < 0, Y % g, np.where(Y > 12, (Y - 12) % g, Y % 2.4 * g / 2.4)) - g / 2
    far = np.maximum(np.maximum(-ix, ix - 99) * (np.abs(X - 60) > 60), 0)
    use = (ring(0, 0) > 0) & (np.abs(Y - 6) < 11) & (np.abs(X - 60) < 72.5) & (np.abs(Y - 6) < 6 + np.maximum(6 - far, 0) * g) & ((np.abs(Y - 6) < 8.5) | (rand(ix, iy, 88) > 0.45))
    block = np.where(use, np.maximum(np.abs(u), np.abs(v)) - g / 2 + 0.2, 2)
    kind = (rand(ix, iy, 89) * 8).astype(int)
    make("badsector", union(ring(0.5), np.where(use, -0.4, 9)), base, clip(soft * (0.8 + 0.2 * rand(np.floor(X / 2.5), np.floor(Y / 2.4), 90))), trim=lambda l: (l.add((0.02, 0.03, 0.08), inside(np.where(use, -0.4, 9))), paint_sectors(l, inside, block, ix, iy, u, v, g, 89), l.add(PALE, inside(np.abs(base - 0.3) - 0.28))),
         glow=lambda l: (l.add(RED, inside(block) * (kind == 7) * 0.9), l.add(CYAN, inside(block) * (rand(ix, iy, 91) > 0.75) * 0.6)))

    # zawieszone okna: slad okien rozchodzi sie w dol na obie strony
    window = lambda dx, dy: box(X, Y, -1.6 + dx, -4.6 + dy, 121.6 + dx, 13.4 + dy, 0.5)
    trail = [window(s * n * 2.35, n * 1.05) for n in (4, 3, 2, 1) for s in (-1, 1)] + [window(0, 0)]
    tops = [Y - (-1.4 + n * 1.05) for n in (4, 3, 2, 1) for s in (-1, 1)] + [Y + 1.4]
    red, cross = [twin(d) for d in failed(X + 7, Y - 8.4, 1.25)]
    def windows(l):
        for d, top in zip(trail, tops):
            l.add((0.05, 0.05, 0.12), inside(keep(d))); l.add(GREY, inside(keep(d + 0.4))); l.add(TITLE, inside(keep(np.maximum(d + 0.55, top))))
        l.add(WHITE, inside(np.where((rand(np.floor(X / 1.4), 92) > 0.2) & (X > 2) & (X < 34), np.maximum(np.abs(Y + 2.8) - 0.45, np.abs(X % 1.4 - 0.7) - 0.5), 9)) * 0.9)
        for x, color in ((111.4, GREY), (114.4, GREY), (117.4, RED)): l.add(color, inside(box(X, Y, x, -3.8, x + 2.2, -1.9, 0.2)))
        l.add((0.08, 0.08, 0.14), inside(np.abs(base - 0.2) - 0.35)); solid(l, red, RED, 0.4, 1.2); l.add(WHITE, inside(cross))
    make("frozen", union(*trail, red), base, clip(soft * (0.88 + 0.12 * (rand(np.floor(Y / 1.6), 93) > 0.3))), trim=windows,
         glow=lambda l: (halo(l, np.abs(trail[-1]), CYAN, 1.8, 0.4), halo(l, np.abs(red), RED, 2, 0.7), l.add(CYAN, inside(np.maximum(trail[-1] + 0.55, tops[-1])) * 0.3)))


# ---------------------------------------------------------------------------
# Boczne: q w poprzek (0 = zewnetrzna krawedz), a wzdluz
# ---------------------------------------------------------------------------
def sides():
    c = B.Canvas(256, 512, 128, 256, 2)
    Y, inside, ramp, T = c.Y, B.inside, B.ramp, 11
    unit = c.X.shape[1] / 128
    q, a, L = c.arc(46, 14)
    flat = np.maximum(-Y, Y - 256)
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    end = np.maximum(flat, np.abs(a) - L)
    inner = np.maximum(np.maximum(-q, q - T), end)
    keep = lambda d: np.maximum(d, -inner)
    shell = lambda left, right, more=2: np.maximum(np.maximum(-q - left, q - T - right), np.maximum(np.abs(a) - L - more, flat))
    make = lambda key, outer_, light, trim, glow: B.make(c, key, outer_, inner, q / T, light, trim, None, 0.03, 0.2, glow=glow)
    spots = ((0, 1), (-L * 0.62, 0.72), (L * 0.62, 0.72))

    panel = union(shell(8.6, 2.4), *[box(q, a, -8 - 7.6 * k, y - 7.6 * k, -8 + 7 * k, y + 7.6 * k, 1) for y, k in spots])
    sad = union(*[face(q + 8.4, a - y, 1.75 * k) for y, k in spots])
    lane = np.floor((q + 8) / 3.1)
    text = np.where((q < -1.4) & (q > -8) & (np.abs(a) < L - 2) & (sad > 6.4) & (rand(np.floor(a / 3.2), lane, 101) > 0.24) & (rand(np.floor(a / 23), lane, 102) > 0.2), np.maximum(np.abs((q + 8) % 3.1 - 1.5) - 0.72, np.abs(a % 3.2 - 1.6) - 1.2), 9)
    make("sidebluescreen", panel, clip(ramp(q / T) * (0.86 + 0.14 * (rand(np.floor(a / 3), 103) > 0.35))), lambda l: (l.add(BLUE, inside(keep(panel))), l.add(PALE, inside(keep(np.abs(panel + 0.9) - 0.45)) * 0.85), l.add(PALE, inside(np.abs(inner - 0.5) - 0.5)), split(l, inside, text, 0.5 * unit), split(l, inside, sad, 0.35 * unit)),
         lambda l: (halo(l, sad, CYAN, 3, 0.12), l.add(CYAN, inside(moved(text, -1.6 * unit)) * 0.45), l.add(MAGENTA, inside(moved(text, 1.6 * unit)) * 0.45)))

    frame = shell(6, 3)
    hits = ((-L * 0.6, 1, 104), (L * 0.08, -2, 105), (L * 0.66, 8, 106))
    crack = union(*[cracks(q - x, a - y, 34, 12, s, 0.5) for y, x, s in hits])
    ink = union(*[np.hypot((q - x) * 1.1, a - y) - 8 - 2 * np.sin(q * 0.5 + a * 0.45 + s) for y, x, s in hits])
    lines = [(L * y, STUCK[n % 5]) for n, y in enumerate((-0.88, -0.84, -0.36, -0.31, -0.18, 0.3, 0.35, 0.42, 0.88))]
    stuck = lambda l, power: [l.add(color, inside(np.maximum(np.abs(a - y) - 0.95, keep(frame + 1))) * power) for y, color in lines]
    make("sidecracked", union(frame, inner), clip(ramp(q / T) * (1 - 0.4 * inside(ink))), lambda l: (solid(l, keep(frame), BEZEL, 0.4, 1.4), stuck(l, 1), l.add((0.5, 0.15, 0.9), inside(np.maximum(keep(ink - 1.4), frame + 0.7)) * 0.9), l.add((0.02, 0.01, 0.04), inside(np.maximum(keep(ink), frame + 0.7))), l.add((0.88, 0.95, 1), inside(np.maximum(crack, frame + 0.5)) * np.where(inner < 0, 0.5, 0.95))),
         lambda l: (stuck(l, 0.8), halo(l, np.where(frame < 0, crack, 9), CYAN, 2.4, 0.3)))

    rail = np.where(np.abs(a) < L + 1.4, np.abs(np.maximum(np.maximum(-q - 1.4, q - T - 1.4), np.abs(a) - L)) - 0.7, 99)
    line = np.maximum(wave(q + 9, a + 300, 5.4, 3.1, 107, 0.6), np.abs(a) - L)
    make("sidewaveform", union(shell(2.6, 2.6), np.maximum(np.maximum(line - 1.2, np.abs(q + 9) - 6.4), np.maximum(np.abs(a) - L, flat))), clip(ramp(q / T) * (0.86 + 0.2 * (np.abs(q - T / 2 - 3 * signal(a + 300, 4.2, 108)[0]) < 0.8))), lambda l: (split(l, inside, line, 1.2 * unit, MAGENTA, CYAN, GREEN), l.add(GREEN, inside(rail))),
         lambda l: (halo(l, line, GREEN, 4.5, 0.5), halo(l, rail, GREEN, 4, 0.35)))

    g = 4.1
    i, j = np.where(q > T, 50 + np.floor((q - T) / g), np.floor(q / g)), np.floor(a / g)
    u, v = np.where(q > T, (q - T) % g, q % g) - g / 2, a % g - g / 2
    use = ((q < 0) | (q > T)) & (q > -3 * g) & (q < T + g) & (np.abs((j + 0.5) * g) < L - 1) & (rand(i, j, 109) > np.select([q < -2 * g, q < -g], [0.62, 0.22], 0.0))
    block = np.maximum(np.where(use, np.maximum(np.abs(u), np.abs(v)) - g / 2 + 0.35, 3), np.maximum(flat, np.abs(a) - L))
    kind = (rand(i, j, 110) * 8).astype(int)
    make("sidebadsector", union(shell(0.8, 0.8, 0.8), np.maximum(np.where(use, -0.6, 20), flat)), clip(ramp(q / T) * (0.82 + 0.2 * rand(np.floor(q / 5.5), np.floor(a / 5.5), 111))), lambda l: (l.add((0.02, 0.03, 0.08), inside(np.maximum(np.where(use, -0.6, 9), np.maximum(flat, np.abs(a) - L)))), paint_sectors(l, inside, block, i, j, u, v, g, 110), l.add(PALE, inside(np.abs(inner - 0.5) - 0.45))),
         lambda l: (l.add(RED, inside(block) * (kind == 7) * 0.9), l.add(CYAN, inside(block) * (rand(i, j, 112) > 0.75) * 0.6)))

    trail = [np.maximum(np.maximum(-q - 2.6 - 3 * n, q - T - 2.6), np.maximum(np.abs(a) - L - 1.6 + 8 * n, flat)) for n in (4, 3, 2, 1, 0)]
    signs = [failed(q + 8.4, a - y, 2.3 * k) for y, k in spots]
    red, cross = [union(*[s[n] for s in signs]) for n in (0, 1)]
    def windows(l):
        for n, d in zip((4, 3, 2, 1, 0), trail):
            l.add((0.05, 0.05, 0.12), inside(keep(d))); l.add(GREY, inside(keep(d + 0.7))); l.add(TITLE, inside(np.maximum(keep(d + 0.7), q + 1 + 3 * n)))
        l.add((0.08, 0.08, 0.14), inside(np.abs(inner - 0.3) - 0.6)); solid(l, red, RED, 0.4, 1.2); l.add(WHITE, inside(cross))
    make("sidefrozen", union(*trail, red - 0.8), clip(ramp(q / T) * (0.88 + 0.12 * (rand(np.floor(a / 4), 113) > 0.3))), windows,
         lambda l: (halo(l, np.abs(red), RED, 5, 0.7), halo(l, keep(np.abs(trail[-1])), CYAN, 4, 0.35)))


# ---------------------------------------------------------------------------
# Kule
# ---------------------------------------------------------------------------
def orbs():
    o = Orb()
    c, X, Y, R, ang, ball, inside = o.c, o.X, o.Y, o.R, o.ang, o.ball, B.inside
    unit = X.shape[1] / (X.max() - X.min())
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    shell = lambda key, outer, light, trim, glow: B.shell(c, key, outer, light, trim, None, glow=glow)
    part = (ang + np.pi) / (2 * np.pi)
    def at(deg, r=70):                                                  # znaki stoja pionowo w kazdym miejscu obwodu
        t = np.radians(deg)
        return X - 64 - r * np.sin(t), Y - 64 + r * np.cos(t)
    places = ((0, 1), (125, 0.8), (235, 0.8))

    badge = union(*[box(*at(d), -8.4 * k, -8 * k, 8.4 * k, 8 * k, 1) for d, k in places])
    panel = union(np.maximum(R - 76.4, 64.4 - R), np.maximum(badge, 63 - R))
    sad = union(*[face(*at(d), 1.75 * k) for d, k in places])
    lane = np.floor((R - 67.2) / 3.6)
    cell = part * 150
    text = np.where((R > 67.2) & (R < 74.4) & (badge > 1) & (rand(np.floor(cell), lane, 121) > 0.24) & (rand(np.floor(part * 21), lane, 122) > 0.2), np.maximum(np.abs((R - 67.2) % 3.6 - 1.8) - 0.75, (np.abs(cell % 1 - 0.5) - 0.38) * 2.9), 9)
    shell("orbbluescreen", union(panel, R - 66), clip(ball * (0.88 + 0.12 * (rand(np.floor(Y / 3.4), 123) > 0.35))), lambda l: (l.add(BLUE, inside(panel)), l.add(PALE, inside(np.abs(panel + 0.8) - 0.5) * 0.85), split(l, inside, text, 0.6 * unit), split(l, inside, sad, 0.4 * unit)),
          lambda l: (halo(l, sad, CYAN, 3, 0.12), l.add(CYAN, inside(moved(text, -1.7 * unit)) * 0.45), l.add(MAGENTA, inside(moved(text, 1.7 * unit)) * 0.45)))

    frame = np.maximum(R - 74, 64.5 - R)
    hits = ((40, 50, 124, 74), (228, 62, 125, 50))
    crack = union(*[cracks(*at(d, r), size, 13, s, 0.62) for d, r, s, size in hits])
    ink = union(*[np.hypot(*at(d, 67)) - 9 - 2.2 * np.sin(X * 0.42 + Y * 0.5 + s) for d, r, s, size in hits])
    stuck = lambda l, power: [l.add(STUCK[n % 5], inside(np.maximum(np.abs(X - x) - 0.95, frame + 1)) * power) for n, x in enumerate((20, 25, 57, 61, 74, 101, 105, 109))]
    shell("orbcracked", R - 74, clip(ball * (1 - 0.4 * inside(ink))), lambda l: (solid(l, frame, BEZEL, 0.4, 1.5), stuck(l, 1), l.add((0.5, 0.15, 0.9), inside(np.maximum(ink - 1.5, frame + 0.7)) * 0.9), l.add((0.02, 0.01, 0.04), inside(np.maximum(ink, frame + 0.7))), l.add((0.88, 0.95, 1), inside(np.maximum(crack, R - 73.4)) * np.where(R < 64.5, 0.5, 0.95))),
          lambda l: (stuck(l, 0.8), halo(l, np.where(R < 73, crack, 9), CYAN, 2.6, 0.28)))

    rail = np.abs(R - 65.4) - 0.9
    line = wave(R - 73, part * 130, 5, 1, 126, 0.75, 130, 130 / (2 * np.pi * 73))
    shell("orbwaveform", union(R - 67, np.maximum(line - 1.3, np.abs(R - 73) - 6)), clip(ball * (0.88 + 0.2 * (np.abs(Y - 92 - 9 * signal(X + 60, 4.5, 127)[0]) < 1.1))), lambda l: (split(l, inside, line, 1.2 * unit, MAGENTA, CYAN, GREEN), l.add(GREEN, inside(rail))),
          lambda l: (halo(l, line, GREEN, 4.5, 0.5), halo(l, rail, GREEN, 5, 0.35)))

    row = np.floor((R - 66) / 4.7)
    n = 92
    i = np.floor(part * n)
    u, v = (part * n - i - 0.5) * 2 * np.pi * R / n, (R - 66) % 4.7 - 2.35
    use = (R > 66) & (row < 3) & (rand(i, row, 128) > np.select([row == 2, row == 1], [0.6, 0.15], 0.0))
    block = np.where(use, np.maximum(np.abs(u) - np.pi * R / n, np.abs(v) - 2.35) + 0.4, 3)
    kind = (rand(i, row, 129) * 8).astype(int)
    shell("orbbadsector", union(R - 66.6, np.where(use, -0.6, 20)), clip(ball * (0.84 + 0.2 * rand(np.floor(X / 6), np.floor(Y / 6), 130))), lambda l: (l.add((0.02, 0.03, 0.08), inside(np.where(use, -0.6, 9))), paint_sectors(l, inside, block, i, row, u, v, 4.7, 129), l.add(PALE, inside(np.abs(R - 65.2) - 0.6))),
          lambda l: (l.add(RED, inside(block) * (kind == 7) * 0.9), l.add(CYAN, inside(block) * (rand(i, row, 131) > 0.75) * 0.6)))

    # trzy slady okienek bledu ciagnace sie po obwodzie
    pops = [at(d + s * 7.5) for d in (-52, 68, 188) for s in range(9)]
    boxes = [np.maximum(box(u, v, -7.4, -5.2, 7.4, 5.2, 0.6), 63 - R) for u, v in pops]
    rim = np.maximum(R - 71, 64.4 - R)
    def windows(l):
        solid(l, rim, GREY, 0.4, 1.3); l.add(TITLE, inside(np.abs(R - 67.6) - 1.4))
        for (u, v), d in zip(pops, boxes):
            l.add((0.05, 0.05, 0.12), inside(d)); l.add(GREY, inside(d + 0.75)); l.add(TITLE, inside(np.maximum(d + 0.75, v + 2.1))); l.add(RED, inside(box(u, v, 4, -4.3, 6.4, -2.4)))
        for u, v in pops[8::9]:
            red, cross = failed(u, v - 1.5, 0.95); l.add(RED, inside(red)); l.add(WHITE, inside(cross))
    last = union(*boxes[8::9])
    shell("orbfrozen", union(R - 71, *boxes), clip(ball * (0.9 + 0.1 * (rand(np.floor(Y / 4), 132) > 0.3))), windows,
          lambda l: (halo(l, np.abs(last), CYAN, 4, 0.55), l.add(CYAN, inside(np.abs(R - 67.6) - 1.4) * 0.3)))


# ---------------------------------------------------------------------------
# Czat: okno 0-208, ozdoby tylko do 72 jednostek od rogu (reszta jest rozciagana)
# ---------------------------------------------------------------------------
def chats():
    X, Y, U, V, FAR, NEAR, inside = W.X, W.Y, W.U, W.V, W.FAR, W.NEAR, B.inside
    rect, band, make = W.rect, W.band, W.make
    unit = X.shape[1] / 256
    corner4 = lambda f: np.minimum.reduce([f(x, y) for x in (X, 208 - X) for y in (Y, Y - 208)])
    near, which = FAR < 66, np.where(U < V, 1, 2) + np.where(X < 104, 0, 2) + np.where(Y < 104, 0, 4)

    d = rect(-11, 1)
    panel = band(d, 13)
    sad = corner4(lambda u, v: face(u + 1, v - np.where(Y < 104, -1, 1), 2.1))
    text = np.where(near & (FAR > 12) & (NEAR < -2) & (NEAR > -9) & (rand(np.floor(FAR / 3.2), which, 141) > 0.24), np.maximum(np.abs(NEAR + 5) - 1.3, np.abs(FAR % 3.2 - 1.6) - 1.2), 9)
    badge = corner4(lambda u, v: box(u, v, -10.6, -10.6, 9, 9, 1))
    make("bluescreen", rect(1), lambda l: (l.add(BLUE, inside(union(panel, badge))), l.add(PALE, inside(np.abs(rect(1)) - 1)), l.add(PALE, inside(np.abs(d + 1) - 0.5) * 0.6), split(l, inside, text, 0.7 * unit), split(l, inside, sad, 0.5 * unit)),
         lambda l: (halo(l, sad, CYAN, 3, 0.12), halo(l, np.abs(rect(1)), CYAN, 4, 0.2), l.add(CYAN, inside(moved(text, -2 * unit)) * 0.4)), body=d)

    d = rect(-8, 3)
    frame = band(d, 10)
    crack = union(cracks(X - 4, Y - 4, 34, 11, 142, 0.6), cracks(X - 206, Y - 206, 62, 14, 143, 0.6), cracks(X - 206, Y - 2, 26, 9, 144, 0.6), cracks(X - 2, Y - 206, 26, 9, 145, 0.6))
    ink = union(np.hypot(X, Y) - 13 - 2.5 * np.sin(X * 0.4 + Y * 0.5), np.hypot(X - 208, Y - 208) - 13 - 2.5 * np.sin(X * 0.4 - Y * 0.5))
    stuck = lambda l, power: [l.add(STUCK[n % 5], inside(np.maximum(np.abs(FAR - x) - 1, np.where(which % 4 == n % 4, frame + 1, 9))) * power) for n, x in enumerate((26, 30, 38, 44, 49, 57, 61, 33))]
    make("cracked", rect(1), lambda l: (l.solid(frame, BEZEL, 0.4, 1.6, 1.3), stuck(l, 1), l.add((0.5, 0.15, 0.9), inside(np.maximum(ink - 1.6, frame + 0.7)) * 0.9), l.add((0.02, 0.01, 0.04), inside(np.maximum(ink, frame + 0.7))), l.add((0.88, 0.95, 1), inside(np.maximum(crack, d + 0.6)) * np.where(rect(2) < 0, 0.32, 0.95))),
         lambda l: (stuck(l, 0.8), halo(l, np.where(d < 0, crack, 9), CYAN, 3, 0.25)), body=d)

    y, slope = signal(FAR + 40 * which, 3.6, 146)
    amp = 7 * clip((66 - FAR) / 30) * clip((FAR - 2) / 8)
    line = np.where(FAR > -8, np.abs(NEAR + 8 - amp * y) / np.sqrt(1 + (amp * slope) ** 2) - 0.9, 9)
    rail = np.abs(rect(0, 0)) - 0.9
    make("waveform", rect(), lambda l: (split(l, inside, line, 1.3 * unit, MAGENTA, CYAN, GREEN), l.add(GREEN, inside(rail))), lambda l: (halo(l, line, GREEN, 6, 0.45), halo(l, rail, GREEN, 6, 0.35)))

    g = 5.2
    i, j = np.floor(X / g), np.floor(Y / g)
    u, v = X % g - g / 2, Y % g - g / 2
    row, run = np.floor(-NEAR / g), (np.floor(FAR / g) + 0.5) * g
    use = (NEAR < 0) & (row < 3) & (run < 66) & (rand(i, j, 147) > np.select([row == 0, row == 1], [clip((run - 40) / 30), clip((run - 8) / 50)], clip(0.45 + run / 60)))
    block = np.where(use, np.maximum(np.abs(u), np.abs(v)) - g / 2 + 0.45, 3)
    kind = (rand(i, j, 148) * 8).astype(int)
    rail = np.abs(rect(0.6, 0)) - 1
    make("badsector", rect(), lambda l: (l.add((0.2, 0.55, 1), inside(rail)), l.add((0.02, 0.03, 0.08), inside(np.where(use, -0.6, 9))), paint_sectors(l, inside, block, i, j, u, v, g, 148)),
         lambda l: (l.add(RED, inside(block) * (kind == 7) * 0.9), l.add(CYAN, inside(block) * (rand(i, j, 149) > 0.75) * 0.5), halo(l, rail, (0.2, 0.55, 1), 6, 0.4)))

    trail = [box(X, Y, -3 + s * 3.1 * n, -10 + 3.1 * n, 211 + s * 3.1 * n, 211 + 3.1 * n, 1) for n in (3, 2, 1) for s in (-1, 1)] + [box(X, Y, -3, -10, 211, 211, 1)]
    hole = -rect(1)
    red, cross = failed(X - 5, Y + 4.6, 1.35)
    def windows(l):
        for n, w in zip((3, 3, 2, 2, 1, 1, 0), trail):
            l.add((0.05, 0.05, 0.12), inside(np.maximum(w, hole))); l.add(GREY, inside(np.maximum(w + 0.8, hole))); l.add(TITLE, inside(np.maximum(w + 0.8, Y + 1 - 3.1 * n)))
        l.add((0.08, 0.08, 0.14), inside(np.abs(rect(1)) - 0.8)); l.add(RED, inside(red)); l.add(WHITE, inside(cross))
        l.add(RED, inside(box(X, Y, 200, -8.2, 207, -2.4, 0.6))); l.add(WHITE, inside(union(seg(X, Y, 202, -7, 205, -3.6), seg(X, Y, 205, -7, 202, -3.6)) - 0.5))
        for x in (184, 192): l.add(GREY, inside(box(X, Y, x, -8.2, x + 6, -2.4, 0.6)))
    make("frozen", rect(1), windows, lambda l: (halo(l, np.abs(trail[-1]), CYAN, 5, 0.4), halo(l, np.abs(red), RED, 5, 0.6)), body=union(*trail))


def draw(part): part()


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool: list(pool.map(draw, (bars, sides, orbs, chats)))
