"""Rysuje style z wersji 1.13.0: dziesiec czerwono-czarnych motywow, kazdy jako pasek, luk, kula i ramka czatu.

    pip install pillow numpy
    python tools/build_crimson.py [motyw ...]

Motyw to dwie funkcje we wspolnych ukladach, dzieki czemu kazda ozdoba powstaje raz:
    ozdoba(u, v)     u ujemne na zewnatrz okna, v w poprzek, wielkosc okolo 10 jednostek
    szyna(K, s, t)   s wzdluz krawedzi, t odleglosc na zewnatrz od srodka szyny
Obie zwracaja liste (rodzaj, ksztalt, kolor): "solid" czarna stal, "hot" zar, "dark" czern na wierzchu.
"""
from concurrent.futures import ProcessPoolExecutor
import sys

import numpy as np

import build_chat as W
import build_deep as D
import build_side as B
from build_forge import Orb

clip, BLACK, WHITE = B.clip, B.BLACK, B.WHITE
box, disc, gem, seg, spike, leaf, union = B.box, B.disc, B.gem, B.seg, B.spike, B.leaf, B.union
STEEL, IRON, WINE, GORE = (0.2, 0.185, 0.2), (0.115, 0.105, 0.115), (0.4, 0.02, 0.035), (0.72, 0.03, 0.04)
RED, EMBER = (1, 0.07, 0.05), (1, 0.27, 0.06)
S, H, K = "solid", "hot", "dark"


def tube(l, inside, d, color, core, halo, power):
    """Zarzaca sie linia: ciemniejsza i mniej rozowa niz neon z build_neon.py, zeby zostalo duzo czerni."""
    c = np.asarray(color, float)
    l.add(c * 0.8, clip(1 - np.maximum(d, 0) / halo) ** 2 * power)
    l.add(c * 0.9, inside(d - core * 0.7))
    l.add((1, 0.42 + 0.3 * c[1], 0.3), inside(d + core * 0.15) * 0.75 * c[0] ** 3)


def hook(u, v, pts, w0, w1=0.12):
    """Zwezajacy sie rog albo ostrze wzdluz krzywej (Beziera) przez pts."""
    p = np.array(pts, float)
    t = np.linspace(0, 1, 22)[:, None]
    line = (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t ** 2 * p[2] if len(p) == 3 else p[0] + t * (p[1] - p[0])
    out = np.full(np.shape(u), 1e9)
    for (ax, ay), (bx, by), k in zip(line, line[1:], t[:, 0]): out = np.minimum(out, seg(u, v, ax, ay, bx, by, w0 + (w1 - w0) * k ** 1.3))
    return out


def poly(u, v, *pts):
    """Wielokat wypukly, kolejnosc punktow dowolna wzgledem kierunku."""
    p = np.array(pts, float)
    q = np.roll(p, -1, 0)
    if np.sum(p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]) < 0: p = p[::-1]; q = np.roll(p, -1, 0)
    d = np.full(np.shape(u), -1e9)
    for (ax, ay), (bx, by) in zip(p, q): d = np.maximum(d, ((u - ax) * (by - ay) - (v - ay) * (bx - ax)) / np.hypot(bx - ax, by - ay))
    return d


def every(K_, s, step):
    """Odcinki dlugosci step (na kuli dopasowane do obwodu): polozenie od srodka odcinka i jego numer."""
    if K_.loop: step = K_.loop / round(K_.loop / step)
    n = np.floor(s / step)
    return s - (n + 0.5) * step, n.astype(int), step


# ---------------------------------------------------------------------------
# Motywy
# ---------------------------------------------------------------------------
def crimson(u, v):
    out = [(S, hook(u, v, [(1, 3 * k), (-6, 3.4 * k), (-10, 9 * k)], 2.3), STEEL) for k in (-1, 1)]
    return out + [(S, spike(u, v, 2, 0, -15, 0, 4), STEEL), (H, seg(u, v, 0, 0, -8.4, 0) - 0.12, RED)] + [(H, hook(u, v, [(0, 3 * k), (-5.6, 3.4 * k), (-8.4, 7 * k)], 0.2, 0.05), RED) for k in (-1, 1)]


def crimson_rail(k, s, t):
    x, _, step = every(k, s, 24)
    return [(S, np.maximum(np.abs(t) - 1.9, np.abs(x) - 8.2 + t * 0.9), STEEL), (H, np.maximum(np.abs(t - 0.2) - 0.1, np.abs(x) - 5.6), RED)]


def vampire(u, v):
    out = []
    for k in (-1, 1):
        w = v * k
        web = np.maximum.reduce([poly(u, w, (3, 1), (-9.6, 2.6), (-11.4, 7.6), (-4, 11.4), (3, 9)), -disc(u, w, -13.6, 5.4, 2.7), -disc(u, w, -9.4, 11.8, 3.6), -disc(u, w, -1.4, 13, 3.8)])
        out += [(S, web, WINE)] + [(S, hook(u, w, [(1.5, 1.6), *q], 0.95, 0.15), STEEL) for q in ([(-6, 0.6), (-12.4, 3)], [(-6, 3), (-12.4, 8.4)], [(-2, 5), (-5.4, 12)])]
    return out + [(S, gem(u, v, 0, 0, 3.6, 4.4), STEEL), (H, gem(u, v, 0, 0, 1.7, 2.4), RED)]


def vampire_rail(k, s, t):
    x, _, _ = every(k, s, 20)
    fang = union(*[spike(x, t, 3.2 * j, 0.4, -0.5 * j, 5.2, 1.35) for j in (-1, 1)])
    return [(S, fang, (0.34, 0.3, 0.3)), (H, np.maximum(fang + 0.1, 3 - t), GORE)]


def magma(u, v):
    rock = np.maximum.reduce([disc(u, v, -3, 0, 7.6), poly(u, v, (5, -5), (-2, -8.6), (-9.8, -5.4), (-11.6, 1.6), (-7, 8), (2, 7.6), (6, 3))])
    lines = [((3, 1), (-2, -1)), ((-2, -1), (-6, 1.6)), ((-6, 1.6), (-10.6, 0.4)), ((-2, -1), (-3.4, -6.8)), ((-6, 1.6), (-5.2, 7)), ((1, 0.2), (2.4, 5.4))]
    crack = np.minimum.reduce([seg(u, v, *a, *b, 0.12) for a, b in lines])
    return [(S, rock, IRON), (H, np.maximum(crack, rock + 0.7), EMBER)]


def magma_rail(k, s, t):
    n = k.noise
    rock = np.abs(t) - 1 - 2.2 * n * (t > 0)
    x, i, _ = every(k, s, 9)
    return [(S, rock, IRON), (H, np.maximum(np.abs(t - 0.3 - 1.3 * np.sin(s * 0.55) * np.cos(s * 0.21)) - 0.14, np.where(i % 3 == 0, 9, rock + 0.4)), EMBER)]


def ritual(u, v):
    u = u + 4.4
    r, star = np.hypot(u, v), [(6.2 * np.cos(a), 6.2 * np.sin(a)) for a in np.radians(180 + 144 * np.arange(6))]
    out = [(S, r - 8.3, IRON), (K, r - 6.7, None), (H, np.abs(r - 6.5) - 0.12, RED)]
    out += [(S, spike(u, v, 7.6 * np.cos(a), 7.6 * np.sin(a), 3.4 * np.cos(a), 3.4 * np.sin(a), 1.2), STEEL) for a in np.radians((108, 180, 252))]
    return out + [(H, np.minimum.reduce([seg(u, v, *a, *b) for a, b in zip(star, star[1:])]) - 0.14, RED)]


RUNES = [((0, -2, 0, 2), (0, -2, 1.4, -0.7), (1.4, -0.7, 0, 0.5)), ((-1.2, -2, -1.2, 2), (1.2, -2, 1.2, 2), (-1.2, -0.8, 1.2, 0.8)), ((0, -2, 0, 2), (0, -2, -1.4, -0.4), (0, -2, 1.4, -0.4)),
         ((-1.2, -2, 1.2, 2), (1.2, -2, -1.2, 2)), ((-1, -2, 1.1, -0.6), (1.1, -0.6, -1, 0.6), (-1, 0.6, 1.1, 2))]


def ritual_rail(k, s, t):
    x, i, _ = every(k, s, 9)
    runes = np.full(np.shape(s), 9.0)
    for n, lines in enumerate(RUNES): runes = np.where(i * 7 % 5 == n, np.minimum.reduce([seg(x, 2.6 - t, *q) for q in lines]) - 0.12, runes)
    return [(H, runes, RED)]


def reaper(u, v):
    out = []
    for k in (-1, 1):
        w = v * k
        blade = np.maximum(disc(u, w, -3.2, 3.4, 8.2), -disc(u, w, -0.2, 7.4, 8.6))
        out += [(S, blade, STEEL), (H, np.maximum(np.maximum(-disc(u, w, -3.2, 3.4, 7.7), blade), 0.4 - w), RED)]
    return out + [(S, hook(u, v, [(3, 0), (-13.6, 0)], 1.4, 0.5), IRON), (S, disc(u, v, -2, 0, 2.6), STEEL), (H, disc(u, v, -2, 0, 1.1), RED)]


def reaper_rail(k, s, t):
    x, _, _ = every(k, s, 21)
    blade = np.maximum(disc(x, t, 0.6, 0.2, 4.6), -disc(x, t, 2.4, -1.6, 4.9))
    return [(S, np.maximum(blade, -t - 1), STEEL), (H, np.maximum(np.maximum(blade, -disc(x, t, 0.6, 0.2, 4.15)), 0.8 - t), RED)]


def rend(u, v):
    plate = np.maximum(poly(u, v, (4, -7), (-5, -9.6), (-9, -4), (-8, 4), (-11, 9.4), (-1, 8), (4, 7)), 0.9 * np.sin(v * 1.9) - 5 - u * 0.6)
    cuts = [hook(u, v, [(2.4 + x, -10.4 + y), (-3.4 + x, -3), (-5 + x, 9.8 - y)], 0.95, 0.05) for x, y in ((2.4, 1.6), (-1.4, 0), (-5.2, 2.2))]
    return [(S, plate, STEEL)] + [(K, union(*cuts) - 0.75, None)] + [(H, d + 0.25, RED) for d in cuts]


def rend_rail(k, s, t):
    x, i, _ = every(k, s, 26)
    cuts = union(*[hook(x, t, [(2.4 + j, 3.8), (0.6 + j, 1), (-3 + j, -1.6)], 0.62, 0.05) for j in (-2.6, 0.2, 3)])
    return [(S, np.maximum(np.abs(t - 0.4) - 1.8, np.abs(x) - 7.6), STEEL), (K, cuts - 0.5, None), (H, cuts + 0.15, RED)]


def raven(u, v):
    out = []
    for i, a in enumerate(np.radians((68, 46, 24, 0))):
        n = (9.6, 12, 13.4, 14)[i]
        for k in ((-1, 1) if a else (1,)):
            q = (1, 1.4 * k * (a > 0), -n * np.cos(a), n * np.sin(a) * k)
            out += [(S, leaf(u, v, *q, 1.9), STEEL if i % 2 else IRON), (H, seg(u, v, q[0] + q[2] * 0.3, q[1] + q[3] * 0.3, q[0] + q[2] * 0.86, q[1] + q[3] * 0.8) + 0.12, GORE)]
    return out + [(S, disc(u, v, 0.4, 0, 2.7), STEEL), (H, disc(u, v, 0.4, 0, 1.2), RED)]


def raven_rail(k, s, t):
    x, i, step = every(k, s, 7)
    feather = union(*[leaf(x - j * step, t, -4, -0.6, 8.6, 3.8, 1.35) for j in (-1, 0, 1)])
    return [(S, feather, STEEL), (H, np.minimum.reduce([seg(x - j * step, t, -1.4, 0.5, 3.6, 2.7) for j in (-1, 0, 1)]) + 0.14, GORE)]


def barbed(u, v):
    coil = np.minimum.reduce([np.abs(np.hypot(u + 4.6 - a, (v - b) * 1.06) - r) - 0.62 for a, b, r in ((0, 0, 5.6), (0.9, 0.7, 4.3))])
    out = [(S, coil, STEEL)]
    for a in np.radians((95, 140, 180, 220, 265)):
        x, y = -4.6 + 5.4 * np.cos(a), 5.4 * np.sin(a)
        barb = spike(u, v, x - 1.5 * np.cos(a), y - 1.5 * np.sin(a), 6 * np.cos(a), 6 * np.sin(a), 1)
        out += [(S, barb, STEEL), (H, np.maximum(barb + 0.05, 7.6 - np.hypot(u + 4.6, v)), RED)]
    return out + [(H, disc(u, v, -4.2, 0.3, 1.5), RED)]


def barbed_rail(k, s, t):
    w = 2 * np.pi / (k.loop / round(k.loop / 9) if k.loop else 9)
    out = [(S, np.abs(t - 0.4 - 0.85 * j * np.sin(s * w)) * 0.86 - 0.5, STEEL) for j in (-1, 1)]
    x, _, _ = every(k, s, 18)
    barb = union(spike(x, t, 0.8, 0, -2.6, 4.6, 0.8), spike(x, t, -0.8, 0, 2.6, 4.6, 0.8), spike(x, t, 0.8, 0.6, -2.2, -3, 0.7))
    return out + [(S, barb, STEEL), (H, np.maximum(barb + 0.05, 3.1 - t), RED)]


def eclipse(u, v):
    u = u + 4.2
    r, a = np.hypot(u, v), np.arctan2(v, u)
    ray = np.where(r > 5, np.abs(((a / np.pi * 9) % 1) - 0.5) * r * 0.35 - 0.62 * clip((9.8 + 1.3 * np.cos(a * 9) - r) / 4.2) + 0.05, 9)
    ray = np.maximum(ray, r - 11)
    return [(H, ray, RED), (H, np.abs(r - 5.6) - 0.3, EMBER), (K, r - 5.6, None), (H, np.maximum(np.maximum(r - 5.2, -np.hypot(u - 1.2, v - 1.2) + 5.4), 0), GORE)]


def eclipse_rail(k, s, t):
    x, i, _ = every(k, s, 13)
    moon = np.where(i % 2 == 0, 1.75, 1.05)
    r = np.hypot(x, t - 1.8)
    return [(H, np.abs(r - moon) - 0.16, RED), (K, r - moon, None), (H, np.maximum(r - moon + 0.1, moon * 1.02 - np.hypot(x - moon * 0.62, t - 1.8)), RED)]


def gaze(u, v):
    u = u + 4
    lid = np.maximum(np.hypot(u, v - 6.6) - 11, np.hypot(u, v + 6.6) - 11)
    out = [(S, spike(u, v, x, 3.4 * k, -2.4 + x * 0.3, 5 * k, 1.5), STEEL) for x in (-4.4, -0.6, 3.2) for k in (-1, 1)]
    ball = lid + 1.5
    iris = np.hypot(u + 0.2, v) - 3
    return out + [(S, lid, STEEL), (K, ball, None), (H, np.maximum(iris, ball), RED), (H, np.maximum(iris + 1.3, ball), EMBER), (K, np.maximum(leaf(u + 0.2, v, 0, -3.6, 0, 7.2, 0.85), ball), None), (H, np.abs(ball) - 0.02, GORE)]


def gaze_rail(k, s, t):
    x, i, _ = every(k, s, 27)
    t = t - 1.3
    lid = np.maximum(np.hypot(x, t - 3) - 5.2, np.hypot(x, t + 3) - 5.2)
    ball = lid + 0.75
    return [(S, lid, STEEL), (K, ball, None), (H, np.maximum(np.hypot(x, t) - 1.4, ball), RED), (K, np.maximum(np.abs(x) - 0.3, ball), None)]


# motyw: ozdoba, szyna, animacja swiatel, rama, gdzie na luku (ulamki dlugosci), katy na kuli, skala luku, kuli, czatu, czy obrocic na kuli
MOTIFS = {
    "crimson": (crimson, crimson_rail, STEEL, (0,), range(0, 360, 60), 1.35, 0.8, 1.5),
    "vampire": (vampire, vampire_rail, IRON, (-0.5, 0.5), (0, 180), 1.3, 1.1, 1.8),
    "magma": (magma, magma_rail, IRON, (-0.78, 0, 0.78), (45, 135, 225, 315), 1.25, 0.95, 1.7),
    "ritual": (ritual, ritual_rail, IRON, (0,), (0, 120, 240), 1.35, 1.0, 1.6),
    "reaper": (reaper, reaper_rail, STEEL, (-0.55, 0.55), (0, 90, 180, 270), 1.3, 0.95, 1.6),
    "rend": (rend, rend_rail, STEEL, (-0.45, 0.45), (60, 180, 300), 1.3, 1.05, 1.7),
    "raven": (raven, raven_rail, IRON, (0,), (90, 270), 1.35, 0.9, 1.5),
    "barbed": (barbed, barbed_rail, IRON, (-0.6, 0.6), (45, 135, 225, 315), 1.15, 0.85, 1.6),
    "eclipse": (eclipse, eclipse_rail, IRON, (0,), (0,), 1.6, 1.3, 1.9),
    "gaze": (gaze, gaze_rail, STEEL, (-0.5, 0.5), (0, 120, 240), 1.35, 1.0, 1.7),
}


class Kit:
    """Laczy uklady: jednostka = ile jednostek plotna ma jedna jednostka ozdoby."""
    def __init__(self, solid, inside, core, halo, loop=0, noise=0):
        self.solid, self.inside, self.core, self.halo, self.loop, self.noise = solid, inside, core, halo, loop, noise

    def paint(self, l, parts, k, stay):
        for kind, d, color in parts:
            d = np.maximum(d * k, stay)
            if kind == S: self.solid(l, d, color)
            elif kind == K: l.add((0.012, 0.004, 0.006), self.inside(d))
            else: tube(l, self.inside, d, color, self.core, self.halo, 0.36)

    def glow(self, l, parts, k, stay):
        for kind, d, color in parts:
            d = np.maximum(d * k, stay)
            if kind == H: l.add(color, clip(1 - np.maximum(d, 0) / (self.halo * 2.6)) ** 2 * 0.6)
            elif kind == K: l.rgb *= 1 - self.inside(d)[..., None]; l.a *= 1 - self.inside(d)


def outline(sets, stay): return union(*[np.maximum(d * k, stay) for parts, k in sets for kind, d, _ in parts if kind != H])


def bar(key):
    orn, rail, metal = MOTIFS[key][:3]
    X, Y, T = D.X, D.Y, D.T
    fold = np.minimum(X, 120 - X)
    kit = Kit(lambda l, d, c: D.solid(l, d, c, 0.3, 1.9, 0.5), D.inside, 0.26, 1.3, noise=D.noise(60, 4, 1301))
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.6)
    ring = np.maximum(D.box(-1.5, -1.5, 121.5, 13.5, 0.7), -base)
    line = np.abs(D.box(-0.1, -0.1, 120.1, 12.1, 0.7))
    t = np.where(Y < 6, -Y - 1.4, Y - 13.4)
    span = np.where((fold > 11) & (fold <= 60), -9, 9)
    side = [(kind, np.maximum(d, span), c) for kind, d, c in rail(kit, X - 60, t)]
    end = orn(fold, Y - 6)
    sets = [(side, 1), (end, 1)]
    stay = -base - 0.35
    def trim(l):
        kit.solid(l, ring, metal)
        tube(l, D.inside, np.maximum(line, stay), GORE, 0.12, 0.8, 0.4)
        for p, k in sets: kit.paint(l, p, k, stay)
    def glow(l):
        l.add(RED, clip(1 - line / 2.4) ** 2 * 0.3 * (base > -0.4))
        for p, k in sets: kit.glow(l, p, k, stay)
    light = clip((0.56 + 0.44 * (1 - T)) * (0.86 + 0.14 * D.noise(26, 3, 1302)))
    D.make(key, union(ring, base, outline(sets, stay)), base, light, back=0.028, gloss=0.2, rim=0.16, trim=trim, glow=glow)


def side(key):
    orn, rail, metal, spots, _, size = MOTIFS[key][:6]
    c, wide = B.Canvas(256, 512, 128, 256, 2), 11
    q, a, L = c.arc(46, 14)
    end = np.maximum(np.maximum(-c.Y, c.Y - 256), np.abs(a) - L)
    inner = np.maximum(np.maximum(-q, q - wide), end)
    shape = np.maximum(np.maximum(-q - 2.7, q - wide - 2.7), end - 2.7)
    ring = np.maximum(shape, -inner)
    line = np.where(np.abs(a) < L + 1, np.abs(np.maximum(np.maximum(-q - 1, q - wide - 1), np.abs(a) - L - 0.6)), 99)
    kit = Kit(lambda l, d, col: l.solid(d, col, 0.3, 1.9, 1.1), B.inside, 0.55, 2.9, noise=c.noise(7, 60, 1303))
    k = 1.45
    away = np.minimum.reduce([np.abs(np.abs(a) - np.abs(y) * L) for y in spots])
    room = {"ritual": 15, "eclipse": 17}.get(key, 12) * size / 1.3
    edge = [(kind, np.maximum(d, np.where((away > room) & (np.abs(a) < L - 3), -9, 9)), col) for kind, d, col in rail(kit, a / k, (-q - 2.4) / k)]
    sets = [(edge, k)] + [(orn(q / size, (a - y * L) / size * (-1 if y > 0 else 1)), size) for y in spots]
    # konce luku: kolce w kolorze ramy
    tips = [(S, hook(q, a * j - L, [(wide + 1, -2), (4, 3), (-8, 8 if key != "magma" else 3)], 3.6, 0.3), metal) for j in (-1, 1)]
    sets.append((tips, 1))
    stay = -inner - 0.7
    def trim(l):
        l.solid(ring, metal, 0.3, 1.9, 1.1)
        tube(l, B.inside, np.maximum(line, stay), GORE, 0.3, 2, 0.4)
        for p, z in sets: kit.paint(l, p, z, stay)
    def glow(l):
        l.add(RED, clip(1 - line / 5) ** 2 * 0.28)
        for p, z in sets: kit.glow(l, p, z, stay)
    B.make(c, "side" + key, union(shape, outline(sets, stay)), inner, q / wide, clip(B.ramp(q / wide) * (0.84 + 0.18 * c.noise(5, 14, 1304))), trim, None, 0.03, 0.26, glow=glow)


def orb(key):
    orn, rail, metal, _, spots, _, size = MOTIFS[key][:7]
    o = Orb()
    c, R = o.c, o.R
    loop = 2 * np.pi * 66
    k = 1.2
    kit = Kit(lambda l, d, col: l.solid(d, col, 0.3, 1.9, 1.0), B.inside, 0.5, 2.7, loop=loop / k, noise=c.noise(26, 26, 1305))
    ring = np.maximum(R - 68.6, 64 - R)
    line = np.abs(R - 66)
    away = np.minimum.reduce([np.abs((np.degrees(o.ang) + 90 - d + 180) % 360 - 180) for d in spots])
    room = {"eclipse": 13, "raven": 14, "vampire": 14}.get(key, 11) * (size + 0.1)
    edge = [(kind, np.maximum(d, np.where(away > room, -9, 9)), col) for kind, d, col in rail(kit, (o.ang + np.pi) * 66 / k, (R - 68) / k)]
    sets = [(edge, k)]
    for d in spots:
        x, y = o.spin(d)
        sets.append((orn((y + 1) / size, (x - 64) / size), size))
    stay = 63.6 - R
    def trim(l):
        l.solid(ring, metal, 0.3, 1.9, 1.1)
        tube(l, B.inside, line, GORE, 0.3, 2, 0.4)
        for p, z in sets: kit.paint(l, p, z, stay)
    def glow(l):
        l.add(RED, clip(1 - line / 5) ** 2 * 0.28)
        for p, z in sets: kit.glow(l, p, z, stay)
    B.shell(c, "orb" + key, union(R - 68.6, outline(sets, stay)), clip(o.ball * (0.84 + 0.22 * c.noise(6, 6, 1306))), trim, None, glow=glow)


def chat(key):
    orn, rail, metal = MOTIFS[key][:3]
    size = MOTIFS[key][7]
    c, U, V = W.c, W.U, W.V
    frame = W.band(W.rect(-4, 1.5), 7)
    line = np.abs(W.rect(-0.6, 1))
    kit = Kit(lambda l, d, col: l.solid(d, col, 0.3, 1.9, 1.2), B.inside, 0.6, 3.2, noise=c.noise(40, 40, 1307))
    k = 1.7
    far, near = np.maximum(U, V), np.minimum(U, V)
    # ozdoby szyny gasna przed rozciaganym srodkiem krawedzi
    room = np.where((far > 9.5 * size) & (far < 68), -9, 9)
    parts = [(kind, np.maximum(d, room), col) for kind, d, col in rail(kit, (far - 68) / k * (1 if key != "raven" else -1), (-near - 3.4) / k)]
    corner = orn((U + V) / np.sqrt(2) / size, np.where((X_ := W.X < 104) == (W.Y < 104), 1, -1) * (U - V) / np.sqrt(2) / size)
    sets = [(parts, k), (corner, size)]
    stay = -W.rect(9)
    def trim(l):
        l.solid(frame, metal, 0.3, 1.9, 1.3)
        tube(l, B.inside, line, GORE, 0.45, 2.4, 0.4)
        for p, z in sets: kit.paint(l, p, z, stay)
    def glow(l):
        l.add(RED, clip(1 - line / 7) ** 2 * 0.35)
        for p, z in sets: kit.glow(l, p, z, stay)
    W.make(key, W.rect(1), trim, glow, body=union(W.rect(-4, 1.5), outline(sets, stay)))


def draw(job): job[0](job[1])


if __name__ == "__main__":
    keys = sys.argv[1:] or MOTIFS
    with ProcessPoolExecutor(6) as pool: list(pool.map(draw, [(f, k) for k in keys for f in (bar, side, orb, chat)]))
