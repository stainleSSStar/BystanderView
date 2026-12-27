"""Maluje znaki rangi: glowa smoka (elite zloty, rare srebrny, rare elite srebrny ze zlotem) i czaszka bossa.

    pip install pillow numpy
    python tools/build_beast.py

Kazda czesc to obrys z gladkiej krzywej. Z rozmytego obrysu powstaje wysokosc, z niej swiatlo z lewej
z gory, odblask i cien rzucany na czesci pod spodem, a kolor nadaje skala od glebokiego cienia do
odblasku. Uklad 100 x 100, znak na ekranie ma 25-60 pikseli, wiec licza sie sylwetka i kontrast.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw

from build_media import OUT

SIZE, K = 128, 8
N = SIZE * K
U = N / 100
ZOOM, PAD = 0.955, 2.25                                     # margines, zeby rogi nie dotykaly krawedzi tekstury
clip = lambda v, a=0.0, b=1.0: np.clip(v, a, b)
_y, _x = ((np.mgrid[0:N, 0:N] + 0.5) / U - PAD) / ZOOM


def blur(a, r):
    """Rozmycie: trzy przejscia srednia ruchoma, promien r w jednostkach obrazu."""
    k = max(1, round(r * U * 0.95))
    out = clip(a).astype("float32")
    for _ in range(3):
        for _ in range(2):
            c = np.cumsum(np.pad(out, ((k + 1, k), (0, 0)), "edge"), 0, dtype="float64")
            out = ((c[2 * k + 1:] - c[:-2 * k - 1]) / (2 * k + 1)).T
    return out


def smooth(pts, sharp=()):
    """Krzywa Catmulla-Roma przez punkty. sharp: numery punktow, w ktorych zostaje ostry rog."""
    out, n = [], len(pts)
    p = np.array(pts, float)
    for i in range(n):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        if i in sharp: a = b
        if (i + 1) % n in sharp: d = c
        t = np.linspace(0, 1, 14, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate(out)


def mask(pts, sharp=(), curve=True):
    im = Image.new("L", (N, N), 0)
    pts = smooth(pts, sharp) if curve else pts
    ImageDraw.Draw(im).polygon([((x * ZOOM + PAD) * U, (y * ZOOM + PAD) * U) for x, y in pts], fill=255)
    return np.asarray(im, float) / 255


def horn(pts, w0, w1=0.0):
    """Rog wzdluz krzywej: grubosc od w0 u nasady do w1 na czubku. Zwraca obrys i polozenie wzdluz."""
    p = np.array(pts, float)
    q = np.concatenate([p[:1] * 2 - p[1:2], p, p[-1:] * 2 - p[-2:-1]])
    line = []
    for i in range(len(p) - 1):
        a, b, c, d = q[i:i + 4]
        t = np.linspace(0, 1, 24, endpoint=i == len(p) - 2)[:, None]
        line.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.concatenate(line)
    way = np.gradient(line, axis=0)
    way /= np.maximum(np.hypot(*way.T), 1e-6)[:, None]
    t = np.linspace(0, 1, len(line))
    half = (w1 + (w0 - w1) * (1 - t) ** 0.85)[:, None] / 2
    side = np.stack([-way[:, 1], way[:, 0]], 1) * half
    return mask(np.concatenate([line + side, (line - side)[::-1]]), curve=False), line


RAMPS = {   # cien, polcien, kolor, swiatlo, odblask
    "gold": ((0.08, 0.035, 0.005), (0.52, 0.27, 0.04), (0.98, 0.67, 0.13), (1.0, 0.88, 0.4), (1.0, 1.0, 0.86)),
    "silver": ((0.04, 0.045, 0.06), (0.34, 0.37, 0.43), (0.72, 0.76, 0.82), (0.94, 0.96, 1.0), (1.0, 1.0, 1.0)),
    "bone": ((0.06, 0.03, 0.02), (0.3, 0.2, 0.13), (0.66, 0.54, 0.39), (0.92, 0.83, 0.66), (1.0, 0.98, 0.9)),
    "horn": ((0.03, 0.02, 0.02), (0.13, 0.08, 0.08), (0.33, 0.21, 0.19), (0.66, 0.48, 0.4), (1.0, 0.86, 0.74)),
    "tooth": ((0.25, 0.17, 0.1), (0.6, 0.5, 0.36), (0.9, 0.84, 0.7), (1.0, 0.98, 0.9), (1.0, 1.0, 1.0)),
}


def ramp(name, v):
    stops = np.array(RAMPS[name])
    return np.stack([np.interp(v, (0, 0.28, 0.55, 0.8, 1), stops[:, i]) for i in range(3)], -1)


def noise(n, seed):
    a = np.random.default_rng(seed).random((n, n)).astype("float32")
    return np.asarray(Image.fromarray(a).resize((N, N), Image.BICUBIC), float) - 0.5


GRIME = 0.14 * noise(9, 1) + 0.12 * noise(24, 2) + 0.08 * noise(60, 3)          # przetarcia i brud


class Paint:
    def __init__(self): self.rgb, self.a = np.zeros((N, N, 3)), np.zeros((N, N))

    def add(self, color, alpha):
        alpha = clip(alpha)[..., None]
        self.rgb = np.asarray(color, float) * alpha + self.rgb * (1 - alpha)
        self.a = alpha[..., 0] + self.a * (1 - alpha[..., 0])

    def part(self, m, color, fat=2.2, light=1.0, texture=0, line=0.9, cast=1.6):
        """m: obrys, fat: jak gruba jest bryla, texture: -1..1 dodane do swiatla (luski, bruzdy)."""
        if cast: self.add((0, 0, 0), blur(m, cast) * 0.75 * (self.a > 0.5))                  # cien na tym, co pod spodem
        self.add((0.015, 0.01, 0.01), clip(blur(m, line * 0.5) * 7))                          # czarny kontur
        h = 0.55 * blur(m, fat) + 0.45 * blur(m, fat * 0.42)
        gy, gx = np.gradient(h * fat * U * 1.9)
        n = np.sqrt(gx ** 2 + gy ** 2 + 1)
        lit = (0.5 * gx + 0.72 * gy + 0.5) / n                                               # swiatlo z lewej z gory
        shine = clip((0.38 * gx + 0.55 * gy + 0.74) / n) ** 26
        v = clip(0.1 + 0.8 * clip(lit) ** 1.5 + texture + GRIME) * light * (0.4 + 0.6 * clip(h * 1.45))
        self.add(ramp(color, clip(v + 0.6 * shine * light)), m)

    def glow(self, m, color, r, power):
        self.add(color, blur(m, r) * power)

    def write(self, name):
        small = lambda v: v.reshape(SIZE, K, SIZE, K).mean((1, 3))
        edge = small(self.a)
        out = clip(np.stack([small(self.rgb[..., i]) for i in range(3)], -1) / np.maximum(edge, 1e-4)[..., None])
        px = np.zeros((SIZE, SIZE, 4), "uint8")
        px[..., :3], px[..., 3] = out[..., ::-1] * 255, clip(edge) * 255
        head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, SIZE, 0, SIZE, 0, 32, 0x28])
        (OUT / f"{name}.tga").write_bytes(head + px.tobytes())


def rings(line, step=2.6, power=0.16):
    """Bruzdy w poprzek rogu."""
    near = np.full((N // 4, N // 4), 1e9); at = np.zeros_like(near)
    x, y = _x[::4, ::4], _y[::4, ::4]
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    for (px, py), s in zip(line[::3], run[::3]):
        d = (x - px) ** 2 + (y - py) ** 2
        at = np.where(d < near, s, at); near = np.minimum(near, d)
    at = np.asarray(Image.fromarray(at).resize((N, N), Image.BICUBIC))
    return -power * (np.sin(at / step * 2 * np.pi) > 0.35)


def scales(size, power=0.2, tilt=0.45):
    """Ostre luski zachodzace na siebie, zwrocone do tylu."""
    u, v = _x - _y * tilt, _y + _x * tilt
    row = np.floor(u / (size * 0.55))
    a, b = np.abs((v + (row % 2) * size / 2) % size - size / 2) / size * 2, (u / (size * 0.55) - row)
    tip = clip((1 - a) - 0.55 * b, -1, 1)
    return power * np.where(tip > 0, 0.55 - 0.9 * b, -1.0)


def noise(n, seed):
    a = np.random.default_rng(seed).random((n, n)).astype("float32")
    return np.asarray(Image.fromarray(a).resize((N, N), Image.BICUBIC), float) - 0.5


GRIME = 0.14 * noise(9, 1) + 0.12 * noise(24, 2) + 0.08 * noise(60, 3)          # przetarcia i brud


class Paint:
    def __init__(self): self.rgb, self.a = np.zeros((N, N, 3)), np.zeros((N, N))

    def add(self, color, alpha):
        alpha = clip(alpha)[..., None]
        self.rgb = np.asarray(color, float) * alpha + self.rgb * (1 - alpha)
        self.a = alpha[..., 0] + self.a * (1 - alpha[..., 0])

    def part(self, m, color, fat=2.2, light=1.0, texture=0, line=0.9, cast=1.6):
        """m: obrys, fat: jak gruba jest bryla, texture: -1..1 dodane do swiatla (luski, bruzdy)."""
        if cast: self.add((0, 0, 0), blur(m, cast) * 0.75 * (self.a > 0.5))                  # cien na tym, co pod spodem
        self.add((0.015, 0.01, 0.01), clip(blur(m, line * 0.5) * 7))                          # czarny kontur
        h = 0.55 * blur(m, fat) + 0.45 * blur(m, fat * 0.42)
        gy, gx = np.gradient(h * fat * U * 1.9)
        n = np.sqrt(gx ** 2 + gy ** 2 + 1)
        lit = (0.5 * gx + 0.72 * gy + 0.5) / n                                               # swiatlo z lewej z gory
        shine = clip((0.38 * gx + 0.55 * gy + 0.74) / n) ** 26
        v = clip(0.1 + 0.8 * clip(lit) ** 1.5 + texture + GRIME) * light * (0.4 + 0.6 * clip(h * 1.45))
        self.add(ramp(color, clip(v + 0.6 * shine * light)), m)

    def glow(self, m, color, r, power):
        self.add(color, blur(m, r) * power)

    def write(self, name):
        small = lambda v: v.reshape(SIZE, K, SIZE, K).mean((1, 3))
        edge = small(self.a)
        out = clip(np.stack([small(self.rgb[..., i]) for i in range(3)], -1) / np.maximum(edge, 1e-4)[..., None])
        px = np.zeros((SIZE, SIZE, 4), "uint8")
        px[..., :3], px[..., 3] = out[..., ::-1] * 255, clip(edge) * 255
        head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, SIZE, 0, SIZE, 0, 32, 0x28])
        (OUT / f"{name}.tga").write_bytes(head + px.tobytes())


def rings(line, step=2.6, power=0.16):
    """Bruzdy w poprzek rogu."""
    near = np.full((N // 4, N // 4), 1e9); at = np.zeros_like(near)
    x, y = _x[::4, ::4], _y[::4, ::4]
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    for (px, py), s in zip(line[::3], run[::3]):
        d = (x - px) ** 2 + (y - py) ** 2
        at = np.where(d < near, s, at); near = np.minimum(near, d)
    at = np.asarray(Image.fromarray(at).resize((N, N), Image.BICUBIC))
    return -power * (np.sin(at / step * 2 * np.pi) > 0.35)


def scales(size, tilt=0.5, power=0.16):
    u, v = _x + _y * tilt, _y - _x * tilt * 0.4
    row = np.floor(v / (size * 0.6))
    a, b = (u + (row % 2) * size / 2) % size - size / 2, v - row * size * 0.6
    return power * (0.5 - clip(np.hypot(a, b) / (size * 0.62)) ** 3 * 1.6)


def dragon(name, body, horns, eye):
    p = Paint()
    # dalszy rog, szyja z kolcami; szyja konczy sie poszarpana, nie rowno
    m, line = horn([(46, 25), (59, 13), (75, 9), (90, 12)], 8); p.part(m, horns, 1.4, 0.45, rings(line))
    for pts, w in (([(70, 46), (84, 37), (99, 37)], 9), ([(77, 58), (90, 52), (100, 55)], 8.5), ([(80, 71), (91, 67), (99, 71)], 8), ([(80, 83), (89, 81), (95, 86)], 7)):
        p.part(horn(pts, w)[0], horns, 1.2, 0.72)
    neck = mask([(54, 30), (68, 34), (79, 49), (84, 68), (82, 84), (76, 99), (72, 90), (66, 98), (62, 88), (55, 94), (52, 82), (54, 68), (50, 56)], (5, 6, 7, 8, 9))
    p.part(neck, body, 4, 0.72, scales(6.4))
    # paszcza: czern, w gardle zar
    p.add((0.03, 0.004, 0.004), mask([(8, 45), (54, 42), (61, 56), (44, 70), (16, 80)], (0, 4)))
    p.glow(mask([(42, 50), (56, 47), (58, 58), (46, 63)]), (0.95, 0.13, 0.02), 3.4, 0.75)
    for x, y, dx, dy, w in ((17, 82, -4, -15, 4.8), (24, 78.5, -2.5, -8, 3.4), (30, 75.5, -2, -9, 3.4), (36, 72, -1.5, -7, 3), (41.5, 68.5, -1, -6, 2.8)):
        p.part(horn([(x, y), (x + dx * 0.3, y + dy * 0.55), (x + dx, y + dy)], w)[0], "tooth", 0.7, 0.95, line=0.5)
    jaw = mask([(9, 83), (16, 80), (30, 74), (45, 64), (55, 49), (66, 50), (66, 62), (56, 75), (42, 83), (28, 88), (16, 90), (11, 88)], (0, 4, 5, 10))
    p.part(jaw, body, 2, 0.72, scales(5, 0.12))
    for pts, w in (([(20, 88), (17, 94), (20, 100)], 5.4), ([(33, 86), (33, 94), (39, 100)], 6), ([(46, 80), (50, 88), (59, 92)], 6.4), ([(57, 72), (64, 78), (74, 79)], 6.6)):
        p.part(horn(pts, w)[0], horns, 1.1, 0.85)
    for x, y, dx, dy, w in ((8, 46, 0.5, 19, 6), (16.5, 47, 0.5, 9, 3.8), (23, 47, 1, 11, 4), (30, 46.5, 0.5, 9, 3.6), (36.5, 45.5, 0, 11, 3.8), (43, 44, -1, 7, 3.2)):
        p.part(horn([(x, y), (x + dx, y + dy * 0.55), (x + dx * 2.4, y + dy)], w)[0], "tooth", 0.7, 1, line=0.5)
    # kolce na policzku
    for pts, w in (([(60, 50), (74, 54), (88, 64)], 8.5), ([(62, 40), (77, 35), (93, 27)], 9.5)):
        m, line = horn(pts, w); p.part(m, horns, 1.4, 0.92, rings(line, 2.4))
    # czaszka: hakowaty dziob, plaski grzbiet nosa, ostre krawedzie
    head = mask([(2.5, 50), (1.5, 41), (6, 34), (13, 31), (17, 33.5), (27, 30), (35, 21), (47, 15), (60, 19), (68, 29), (70, 42), (64, 56), (56, 49), (47, 45), (36, 47.5), (24, 48.5), (12, 47), (6, 46)], (0, 3, 4, 6, 10, 11, 12, 17))
    p.part(head, body, 3, 0.92, scales(5.4, 0.13) * (_x > 32))
    p.part(mask([(5, 41), (16, 39), (30, 39), (46, 42.5), (60, 45), (47, 45.6), (36, 47.8), (24, 48.8), (12, 47.2), (6, 46)], (0, 4)), body, 1.2, 0.78, line=0.35, cast=0)       # warga
    p.add((0.01, 0.005, 0.005), blur(mask([(6.5, 38.5), (12, 34.5), (15, 36), (11, 38.5)], (0,)), 0.35) * 1.5)
    for a in ((15, 41, 24, 34), (20.5, 42, 29, 35.5), (26, 42.5, 33, 38)):                      # zmarszczki warczenia
        p.add((0, 0, 0), horn([(a[0], a[1]), ((a[0] + a[2]) / 2 - 1.4, (a[1] + a[3]) / 2 - 1), (a[2], a[3])], 2, 0.4)[0] * 0.65)
    # oko: waska szczelina zaru w glebokim cieniu
    p.add((0.01, 0.003, 0.003), blur(mask([(27, 37), (36, 32), (55, 28), (53, 37), (43, 42), (33, 41)], (0, 2)), 1.0) * 1.25)
    slit = mask([(33, 38), (41, 35.8), (51, 32), (47.5, 37), (40.5, 39.6)], (0, 2))
    p.glow(slit, eye, 3, 1); p.glow(slit, eye, 1.2, 1); p.add(eye, slit); p.add((1, 0.97, 0.82), blur(mask([(37, 38), (43, 36.2), (48, 34.2), (45, 37.2), (41, 38.6)], (0, 2)), 0.35))
    brow = mask([(21, 37.5), (31, 26), (46, 18), (64, 19), (59, 26.5), (49, 30), (39, 33.5), (30, 36)], (0, 3, 4))
    p.part(brow, body, 1.3, 1.1, line=0.6)
    for x, y, h in ((14, 32, 6), (20.5, 31, 7.5), (27.5, 28, 9)): p.part(horn([(x, y), (x + 2.5, y - h * 0.5), (x + 8, y - h)], 5)[0], horns, 1, 0.95)
    # rogi: wielki blizszy i krotszy nad brwia
    m, line = horn([(36, 22), (41, 11), (52, 4)], 7); p.part(m, horns, 1.2, 0.95, rings(line, 2.2))
    m, line = horn([(50, 23), (62, 18), (75, 21), (88, 17), (99, 0.5)], 13); p.part(m, horns, 2, 1.05, rings(line, 2.8))
    p.write(name)


def skull(name):
    p = Paint()
    sides = (lambda q: q, 1.12), (lambda q: [(100 - x, y) for x, y in q], 0.8)
    for side, light in sides:                                   # rogi: gruba nasada, luk na bok i ostrze do srodka
        m, line = horn(side([(35, 27), (18, 32), (5, 23), (4, 9), (17, 0.5)]), 18); p.part(m, "horn", 2.5, light, rings(line, 3.2, 0.2))
        for pts, w in (([(29, 47), (15, 47), (2, 38)], 9), ([(31, 60), (19, 65), (9, 62)], 7.5)):
            m, line = horn(side(pts), w); p.part(m, "horn", 1.4, light * 0.9, rings(line, 2.4, 0.18))
    # waska zuchwa z klami, opuszczona
    p.add((0.02, 0.004, 0.004), mask([(31, 60), (69, 60), (64, 84), (50, 90), (36, 84)]))
    p.glow(mask([(41, 72), (59, 72), (56, 81), (44, 81)]), (0.95, 0.12, 0.02), 3, 0.6)
    jaw = mask([(28, 63), (33.5, 68), (38, 82), (45, 87), (55, 87), (62, 82), (66.5, 68), (72, 63), (68, 82), (59, 95), (53, 98), (50, 95.5), (47, 98), (41, 95), (32, 82)], (0, 7, 11))
    p.part(jaw, "bone", 2, 0.66)
    for x, h, w in ((40.5, 11, 4.6), (46.6, 6.5, 3.6), (53.4, 6.5, 3.6), (59.5, 11, 4.6)):
        y = 88.5 - abs(x - 50) * 0.3
        p.part(horn([(x, y), (x, y - h * 0.5), (x + (x - 50) * 0.08, y - h)], w)[0], "tooth", 0.7, 0.85, line=0.5)
    # czaszka: ostre kosci policzkowe, zapadniete skronie, waska szczeka
    head = mask([(50, 11), (63, 13), (74, 22), (76, 34), (73, 42), (80, 51), (72, 59), (66, 63), (62, 73), (50, 75), (38, 73), (34, 63), (28, 59), (20, 51), (27, 42), (24, 34), (26, 22), (37, 13)], (5, 7, 11, 13))
    p.part(head, "bone", 4, 0.86)
    for side, light in sides:
        p.add((0, 0, 0), blur(mask(side([(25, 30), (30, 26), (31, 36), (28, 41)])), 1.4) * 0.6)         # skron
        p.add((0, 0, 0), blur(mask(side([(28, 59), (36, 60), (39, 71), (35, 68)])), 1.0) * 0.8)         # policzek
    for x, h, w in ((39.5, 15, 5.6), (45, 8, 4.2), (50, 6.5, 4), (55, 8, 4.2), (60.5, 15, 5.6)):
        p.part(horn([(x, 70.5), (x, 70.5 + h * 0.55), (x + (50 - x) * 0.08, 70.5 + h)], w)[0], "tooth", 0.8, 0.95, line=0.5)
    for side, light in sides:                                   # skosne oczodoly, w glebi waski zar
        p.add((0.01, 0.003, 0.003), blur(mask(side([(24, 37), (34, 39), (47.5, 48.5), (45, 57), (37, 60), (28, 55)]), (0, 2)), 0.7) * 1.4)
        ember = mask(side([(29.5, 46), (37, 48), (44, 53), (38, 54.5), (32.5, 51.5)]), (0, 2))
        p.glow(ember, (1, 0.1, 0.01), 3.4, 1); p.add((1, 0.24, 0.03), blur(ember, 0.5)); p.add((1, 0.93, 0.6), blur(mask(side([(34, 48.6), (38, 49.6), (41, 52), (37, 52.4)]), (0, 2)), 0.45))
        p.part(mask(side([(18, 33), (30, 32), (42, 39), (50, 50), (45.5, 48), (35, 42), (25, 40)]), (0, 3)), "bone", 1.4, light, line=0.5, cast=1.2)
    nose = lambda q: mask(q, (0, 1, 3))
    p.add((0.01, 0.003, 0.003), blur(np.maximum(nose([(50, 53), (45.4, 64.5), (49, 63), (50, 60)]), nose([(50, 53), (54.6, 64.5), (51, 63), (50, 60)])), 0.35) * 1.5)
    for a, w in (([(58, 12), (55, 19), (60, 25), (56, 32), (60, 38)], 2.4), ([(60, 25), (66, 28), (68, 34)], 1.8), ([(36, 14), (40, 21), (36, 27), (38, 32)], 2)):       # pekniecia
        p.add((0.03, 0.012, 0.008), horn(a, w, 0.4)[0])
    p.write(name)


MARKS = {
    "rank_elite": (dragon, "gold", "gold", (1, 0.2, 0.03)),
    "rank_rare": (dragon, "silver", "silver", (0.25, 0.75, 1)),
    "rank_rareelite": (dragon, "silver", "gold", (1, 0.2, 0.03)),
    "rank_boss": (skull,),
}


def draw(name): MARKS[name][0](name, *MARKS[name][1:])


if __name__ == "__main__":
    with ProcessPoolExecutor(len(MARKS)) as pool: list(pool.map(draw, MARKS))        # znaki sa niezalezne
