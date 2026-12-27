"""Rysuje ozdobne style boczne i kule HUD-a, punkty combo i znaczniki celu.

    pip install pillow numpy
    python tools/build_side.py

Warstwy jak w build_deep.py: _s cien, _b tlo, _f wypelnienie, _o polysk, _r ramka z ozdobami
(dwa razy gestsza od reszty). Pasek ma 128x256 jednostek, a plotno dodatkowo po 14.8 z bokow i 29.5
z gory i dolu na ozdoby. Wypelnienie musi siegac dokladnie od Y = 0 do Y = 256.

Styl projektuje sie jak prosty pionowy pasek w zmiennych Q (w poprzek, 0 = zewnetrzna krawedz,
rosnie do srodka ekranu) i A (wzdluz, 0 = srodek), a uklad wspolrzednych wygina go w luk.
"""
import numpy as np
from PIL import Image

from build_media import OUT

PAD = 24 / 208                      # margines plotna wzgledem paska
clip = lambda v, a=0, b=1: np.clip(v, a, b)
inside = lambda d, soft=0.7: clip(0.5 - d / soft)
BLACK, WHITE = (0, 0, 0), (1, 1, 1)
GOLD, STEEL, BONE, IRON = (1.0, 0.76, 0.3), (0.78, 0.82, 0.9), (0.96, 0.89, 0.74), (0.5, 0.5, 0.56)


# --- ksztalty: odleglosc ze znakiem, ujemna w srodku ------------------------
def box(u, v, x0, y0, x1, y1, r=0.0):
    qx, qy = np.abs(u - (x0 + x1) / 2) - (x1 - x0) / 2 + r, np.abs(v - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def disc(u, v, x, y, r): return np.hypot(u - x, v - y) - r
def gem(u, v, x, y, w, h): return (np.abs(u - x) / w + np.abs(v - y) / h - 1) * min(w, h) * 0.8


def seg(u, v, ax, ay, bx, by, r=0.0):
    dx, dy = bx - ax, by - ay
    t = clip(((u - ax) * dx + (v - ay) * dy) / (dx * dx + dy * dy))
    return np.hypot(u - ax - t * dx, v - ay - t * dy) - r


def spike(u, v, x, y, dx, dy, w):
    """Kolec o podstawie 2w w (x, y) i czubku w (x + dx, y + dy)."""
    n = np.hypot(dx, dy)
    a, b = ((u - x) * dx + (v - y) * dy) / n, ((u - x) * dy - (v - y) * dx) / n
    return np.where(a > n, np.hypot(a - n, b), np.maximum((np.abs(b) - w * (1 - a / n)) * n / np.hypot(n, w), -a))


def leaf(u, v, x, y, dx, dy, w):
    n = np.hypot(dx, dy)
    a, b = ((u - x) * dx + (v - y) * dy) / n, ((u - x) * dy - (v - y) * dx) / n
    return np.maximum(np.abs(b) - w * np.sin(np.pi * clip(a / n) ** 0.75) ** 0.9, np.maximum(-a, a - n) * 0.6)


def union(*d):
    out = d[0]
    for s in d[1:]: out = np.minimum(out, s)
    return out


class Canvas:
    """Plotno w x h pikseli dla paska W x H jednostek. S: nadprobkowanie wzgledem w x h."""
    def __init__(self, w, h, W, H, S=4):
        self.w, self.h, self.S = w, h, S
        y, x = np.mgrid[0:h * S, 0:w * S]
        self.X = ((x + 0.5) / (w * S) * (1 + 2 * PAD) - PAD) * W
        self.Y = ((y + 0.5) / (h * S) * (1 + 2 * PAD) - PAD) * H
        self.unit = W * (1 + 2 * PAD) / (w * S)
        far = np.minimum(np.minimum(x, w * S - 1 - x), np.minimum(y, h * S - 1 - y)) / S
        self.edge = clip(far / 2)

    def arc(self, sag, ox):
        """Luk '(' od Y = 0 do 256 o strzalce sag, ktorego srodek siega X = ox."""
        R = (128 * 128 + sag * sag) / (2 * sag)
        cx = ox + R
        return R - np.hypot(self.X - cx, self.Y - 128), np.arctan2(self.Y - 128, cx - self.X) * R, np.arcsin(min(1, 128 / R)) * R

    def noise(self, nx, ny, seed, octaves=3):
        rng, out, amp, total = np.random.default_rng(seed), 0, 1.0, 0
        for _ in range(octaves):
            a = Image.fromarray((rng.random((max(2, ny), max(2, nx))) * 255).astype("uint8"))
            out = out + amp * np.asarray(a.resize((self.X.shape[1], self.X.shape[0]), Image.BICUBIC), float) / 255
            total, amp, nx, ny = total + amp, amp * 0.55, nx * 2, ny * 2
        out = out / total
        return clip((out - out.min()) / (out.max() - out.min()))

    def bevel(self, d):
        gy, gx = np.gradient(d)
        return clip(0.5 + 0.5 * (-gx * 0.6 - gy * 0.8) / np.maximum(np.hypot(gx, gy), 1e-6))

    def layer(self): return Layer(self)


class Layer:
    def __init__(self, c): self.c, self.rgb, self.a = c, np.zeros(c.X.shape + (3,)), np.zeros_like(c.X)

    def add(self, color, alpha):
        color = np.asarray(color, float)
        if color.ndim == 2: color = color[..., None]
        alpha = clip(alpha)
        self.rgb = color * alpha[..., None] + self.rgb * (1 - alpha[..., None])
        self.a = alpha + self.a * (1 - alpha)
        return self

    def solid(self, d, color, low=0.22, high=1.12, line=1.0, dome=0.0):
        """Wypukla ozdoba z ciemnym obrysem. color: krotka albo tablica obrazu."""
        color = np.asarray(color, float)
        lit = low + (high - low) * self.c.bevel(d) ** 1.2
        if dome: lit = lit * (1 - dome) + dome * clip(-d / 4) * high + 0.1
        self.add(BLACK, inside(d - line))
        return self.add(clip((color if color.ndim == 3 else color[None, None]) * lit[..., None]), inside(d))

    def jewel(self, u, v, x, y, w, h, color):
        self.solid(gem(u, v, x, y, w, h), color, 0.5, 1.2, 0.8)
        return self.add(WHITE, inside(gem(u, v, x - w * 0.22, y - h * 0.28, w * 0.32, h * 0.3), 1) * 0.8)

    def write(self, name, k=1):
        c, S = self.c, self.c.S * k
        w, h = c.w // k, c.h // k
        small = lambda v: v.reshape(h, S, w, S).mean((1, 3))
        alpha = small(self.a * c.edge)
        rgb = np.stack([small(self.rgb[..., i] * c.edge) for i in range(3)], -1) / np.maximum(alpha, 1e-4)[..., None]
        px = np.zeros((h, w, 4), "uint8")
        px[..., :3] = clip(rgb)[..., ::-1] * 255
        px[..., 3] = clip(alpha) * 255
        head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, 32, 0x28])
        (OUT / f"{name}.tga").write_bytes(head + px.tobytes())


def make(c, key, outer, inner, across, light, trim, frame=None, back=0.07, gloss=0.4, spread=11, hole=None, dense=2, glow=None):
    """across: 0-1 w poprzek wypelnienia, od zewnatrz. c ma gestosc ramki, reszta jest dense razy rzadsza."""
    fill = inside(inner) if hole is None else inside(inner) * hole
    c.layer().add(WHITE, clip(1 - np.maximum(outer, 0) / spread) ** 2.2).write(key + "_s", dense * 2)
    b = c.layer().add((0.01, 0.01, 0.012), inside(outer - 1.6) * np.where(inner < 0, 0.86, 1))
    b.add(clip(back * (0.55 + 0.9 * np.asarray(across))) + np.zeros_like(c.X), inside(inner) * 0.86)
    b.write(key + "_b", dense)
    c.layer().add(clip(light), fill).write(key + "_f", dense)
    o = c.layer()
    o.add(BLACK, inside(inner) * clip(1 + inner / 3.2) * 0.5)
    o.add(BLACK, inside(inner) * clip((across - 0.68) / 0.32) * 0.3)
    o.add(WHITE, inside(inner) * gloss * np.exp(-((across - 0.27) / 0.13) ** 2))
    o.write(key + "_o", dense)
    if glow:
        g = c.layer()
        glow(g)
        g.write(key + "_g", dense)
    r = c.layer()
    if frame is not None:
        ring = np.maximum(outer, -inner)
        r.solid(ring, frame)
        r.add(BLACK, inside(np.abs(inner) - 0.5, 1) * 0.6)
    trim(r)
    r.write(key + "_r")
    if inner.shape[0] == 512 * c.S:                        # miara dla Shapes.lua: dokad siega rysunek od strony postaci
        print(f"{key:12} inner = {c.X[inside(outer) > 0.5].max():.0f}")


def ramp(t, low=0.55): return low + (1 - low) * clip(1 - np.abs(t * 2 - 0.8) ** 1.7)


def sides():
    c = Canvas(256, 512, 128, 256, 2)
    X, Y = c.X, c.Y
    flat = np.maximum(-Y, Y - 256)                         # ciecie na poziomie konca paska

    def band(q, a, half, thick, rim):
        """Wypelnienie i jego obrys: pas o grubosci thick uciety rowno u gory i u dolu."""
        end = np.maximum(flat, np.abs(a) - half)            # koniec prostopadly do luku
        inner = np.maximum(np.maximum(-q, q - thick), end)
        return inner, np.maximum(np.maximum(-q - rim, q - thick - rim), end - rim)

    q, a, L = c.arc(46, 6)

    # --- zloty: klejnoty na koncach i w polowie
    T = 13
    inner, outer = band(q, a, L, T, 2.8)
    caps = [gem(q, a, T / 2, s * (L + 1), 11, 14) for s in (-1, 1)] + [gem(q, a, -2.5, 0, 6.5, 15)]
    def gold(r):
        for d in caps: r.solid(d, GOLD)
        for s in (-1, 1): r.jewel(q, a, T / 2, s * (L + 1), 4.6, 6.6, (0.88, 0.08, 0.12))
        r.jewel(q, a, -2.5, 0, 3, 7.5, (0.88, 0.08, 0.12))
        for s in (-70, 70): r.solid(gem(q, a, -2, s, 4, 8), GOLD)
    make(c, "arcgold", union(outer, *caps), inner, q / T, ramp(q / T), gold, GOLD)

    # --- stalowy: okucia z nitami
    plates = [box(q, a, -5.5, y - 7, T + 5.5, y + 7, 2.5) for y in (-L + 3, L - 3)] + [box(q, a, -4.6, y - 3.4, T + 4.6, y + 3.4, 1.5) for y in (-L / 3, L / 3)]
    clamps = [np.maximum(p, -(inner + 1.2)) if i > 1 else p for i, p in enumerate(plates)]
    def steel(r):
        for d in clamps: r.solid(d, STEEL)
        for y in (-L + 3, L - 3):
            for x in (0, T):
                r.add((0.1, 0.1, 0.12), inside(disc(q, a, x, y, 2.5)))
                r.add((0.95, 0.97, 1), inside(disc(q, a, x - 0.5, y - 0.6, 1.3), 1))
    make(c, "arcsteel", union(outer, *clamps), inner, q / T, ramp(q / T), steel, STEEL)

    # --- lod: szron i sople na zewnatrz
    rng, frost = np.random.default_rng(3), c.noise(20, 40, 5, 4)
    ice = []
    for y in np.arange(-L + 6, L - 2, 6.5):
        n = rng.uniform(5, 14)
        ice.append(spike(q, a, 1.5, y, -n * 0.75, n * 0.75, rng.uniform(1.8, 3.2)))
    ice += [spike(q, a, T / 2 + k, L - 3, k * 0.5, 24 - abs(k) * 2.4, 3) for k in (-5, 0, 5)]
    tint = np.stack([0.62 + 0.32 * frost, 0.84 + 0.16 * frost, np.ones_like(X)], -1)
    def icy(r):
        for d in ice: r.solid(d, tint, 0.5, 1.1, 0.5)
        r.add((0.93, 0.97, 1), inside(np.maximum(np.abs(q + 0.4) - 1.6 - 2.6 * frost, flat - 1), 1.4) * 0.92)
        r.add((0.85, 0.94, 1), inside(np.maximum(np.abs(q - T) - 0.6 - 1.4 * frost, flat - 1), 1.4) * 0.8)
    make(c, "arcice", union(outer, *ice), inner, q / T, 0.6 + 0.4 * frost, icy)

    # --- ogien: jezyki plomieni, wypelnienie jak zar
    rng, heat = np.random.default_rng(11), np.abs(c.noise(10, 26, 13, 4) - 0.5) * 2
    tongues = []
    for y in np.arange(L - 2, -L + 4, -9.5):
        n = rng.uniform(11, 22)
        tongues.append((leaf(q, a, 2, y, -n * 0.52, -n, rng.uniform(3.2, 4.6)), n))
    def fire(r):
        glow = union(*[d for d, _ in tongues])
        r.add((1, 0.3, 0.02), clip(1 - np.maximum(glow, 0) / 6) ** 2 * 0.4 * (q < 1))
        for d, _ in tongues:
            hot = clip(-d / 3.4)
            r.add(np.stack([np.ones_like(X), 0.26 + 0.66 * hot, 0.03 + 0.4 * hot ** 2], -1), inside(d, 1.4) * 0.96)
    make(c, "arcfire", union(outer, *[d for d, _ in tongues]), inner, q / T, clip(1.15 - 1.2 * heat ** 0.75), fire,
         np.array([0.42, 0.3, 0.26])[None, None] * (0.6 + 0.8 * c.noise(40, 80, 14))[..., None], gloss=0.15)

    # --- runy: znaki swieca razem z paskiem
    from build_deep import GLYPHS
    W, glyph, rng = 17, np.full_like(X, 99.0), np.random.default_rng(21)
    for y in np.arange(-L + 7, L - 15, 17.6):
        for ax, ay, bx, by in GLYPHS[rng.integers(len(GLYPHS))]:
            glyph = np.minimum(glyph, seg(q, a, 4.6 + ax * 2, y + ay * 1.5, 4.6 + bx * 2, y + by * 1.5))
    inner2, outer2 = band(q, a, L, W, 3)
    stone = 0.3 + 0.16 * c.noise(30, 60, 22)
    slab = np.array([0.52, 0.54, 0.62])[None, None] * (0.7 + 0.6 * c.noise(50, 100, 23))[..., None]
    ends = [box(q, a, -5, y - 5, W + 5, y + 5, 1.5) for y in (-L + 1, L - 1)]
    def runic(r):
        for d in ends: r.solid(d, slab)
        for s in (-1, 1): r.jewel(q, a, W / 2, s * (L - 1), 6, 3.6, (0.3, 0.75, 1))
    make(c, "arcrune", union(outer2, *ends), inner2, q / W, clip(stone + 0.9 * inside(glyph - 0.9, 1.4) + 0.45 * clip(1 - glyph / 5) ** 2), runic, slab,
         back=0.06 + 0.1 * inside(glyph - 0.8, 1.2), gloss=0.12)

    # --- kregoslup
    pitch = 2 * L / 17
    k = (a + L) / pitch % 1
    disk = np.abs(k - 0.5) * pitch
    bones, tips = [], []
    for i in range(18):
        y = -L + i * pitch
        bones.append(box(q, a, -3.5, y - 2.4, T + 3.5, y + 2.4, 2.2))
        tips.append(spike(q, a, -2, y, -13 + 5 * abs(i - 8.5) / 8.5, 6.5, 2.6))
    old = np.array(BONE)[None, None] * (0.78 + 0.34 * c.noise(40, 90, 31))[..., None]
    def spine(r):
        for d in tips: r.solid(d, old)
        for d in bones: r.solid(d, old)
    make(c, "arcspine", union(outer, *bones, *tips), inner, q / T, ramp(q / T) * (0.72 + 0.28 * clip(1 - disk / pitch * 2)), spine, gloss=0.3)

    # --- smok: luski i grzebien
    u = np.clip(q / 5.2, -1, 9)
    shade = np.full_like(X, 0.42)
    for row in range(int(2 * L / 5.5) + 3):
        cy, off = -L - 6 + row * 5.5, 3.6 * (row % 2)
        d = np.hypot((q - np.round((q - off) / 7.2) * 7.2 - off) / 4.1, (a - cy) / 7)
        shade = np.where((d < 1) & (a >= cy - 1), 0.36 + 0.7 * clip(1 - d ** 2), shade)
    W = 16
    inner2, outer2 = band(q, a, L, W, 2.4)
    crest = [spike(q, a, 0, y, -(7 + 9 * np.cos(y / L * 1.45)), 7, 4.4) for y in np.arange(-L + 9, L - 6, 11.5)]
    claw = [leaf(q, a, W / 2 + s, -L + 4, 9 * s / 5 + 2, -27, 3.6) for s in (-5, 5)] + [leaf(q, a, W / 2, L - 5, 5, 31, 4.6)]
    def dragon(r):
        for d in crest: r.solid(d, (0.66, 0.42, 0.28))
        for d in claw: r.solid(d, (0.9, 0.82, 0.66))
        for s in (-1, 1): r.solid(gem(q, a, W / 2, s * (L - 1), 12, 7), (0.55, 0.4, 0.28)); r.jewel(q, a, W / 2, s * (L - 1), 5, 3.6, (1, 0.45, 0.08))
    make(c, "arcdragon", union(outer2, *crest, *claw), inner2, q / W, shade, dragon, (0.58, 0.42, 0.3), gloss=0.2)

    # --- skrzydlo aniola
    plumes = []
    for y in np.linspace(L - 6, -L + 20, 15):
        n = 15 + 13 * np.cos(y / L * 1.35)
        plumes.append((leaf(q, a, 3, y, -n * 0.74, n * 0.95, 4.4), y, n))
    def angel(r):
        for d, y, n in plumes:
            r.solid(d, (0.96, 0.96, 1.0), 0.5, 1.08, 0.7)
            r.add((0.5, 0.54, 0.68), inside(seg(q, a, 3, y, 3 - n * 0.62, y + n * 0.8, 0.25), 1) * 0.6)
        for s in (-1, 1): r.solid(gem(q, a, T / 2, s * (L + 1), 10, 12), GOLD); r.jewel(q, a, T / 2, s * (L + 1), 4.4, 5.6, (0.3, 0.65, 1))
    make(c, "arcangel", union(outer, *[p[0] for p in plumes]), inner, q / T, ramp(q / T), angel, (1.0, 0.84, 0.5))

    # --- katana: ostrze, jelec i rekojesc pod paskiem
    kq, ka, KL = c.arc(38, 12)
    W = 15
    taper = W * clip((ka + KL) / 46) ** 0.6
    inner2 = np.maximum(np.maximum(-kq, kq - taper), flat)
    outer2 = np.maximum(np.maximum(-kq - 1.4, kq - taper - 1.4), flat - 1.4)
    grip = box(kq, ka, 2.5, KL - 2, W - 2.5, KL + 34, 2)
    guard = box(kq, ka, -8, KL - 6, W + 8, KL + 1.5, 3.2)
    wrap = np.minimum(np.abs((kq + ka * 0.9) % 9 - 4.5), np.abs((kq - ka * 0.9) % 9 - 4.5))
    def katana(r):
        r.solid(grip, (0.62, 0.1, 0.12), 0.4, 1.1)
        r.add((0.95, 0.9, 0.8), inside(grip) * inside(wrap - 0.7, 1) * 0.75)
        r.solid(guard, GOLD)
        r.add(WHITE, inside(np.maximum(np.abs(kq - 0.9) - 0.4, flat), 1) * 0.6)
    wave = taper * 0.42 + 1.5 * np.sin(ka * 0.24) + 0.8 * np.sin(ka * 0.61)
    make(c, "katana", union(outer2, grip, guard), inner2, kq / W, np.where(kq < wave, 1.0 - 0.1 * kq / W, 0.52 + 0.3 * kq / W), katana, gloss=0.1)

    # --- krysztal
    rng = np.random.default_rng(41)
    table = rng.random((64, 64))
    p1, p2 = (q + a * 0.6) / 11, (q * 1.1 - a * 0.7) / 11
    facet = table[np.floor(p1).astype(int) % 64, np.floor(p2).astype(int) % 64]
    near = np.minimum(np.abs(p1 - np.round(p1)), np.abs(p2 - np.round(p2))) * 9
    shards = [spike(q, a, 3, y, -n * 0.8, n * t, w) for y, n, t, w in ((-L + 14, 17, -1.1, 4), (-L + 24, 11, -0.4, 3), (-34, 14, -0.7, 4), (-22, 19, -0.1, 4.4), (-10, 13, 0.5, 3.6), (L - 40, 12, 0.3, 3.4), (L - 28, 19, 0.7, 4.4), (L - 12, 13, 1.2, 3.6))]
    shards += [spike(q, a, T / 2, s * (L - 4), 0, s * 32, 7) for s in (-1, 1)]
    glassy = np.stack([0.62 + 0.38 * facet, 0.72 + 0.28 * facet, np.ones_like(X)], -1)
    def crystal(r):
        for d in shards: r.solid(d, glassy, 0.4, 1.15, 0.6)
        r.add(WHITE, inside(inner) * clip(1 - near / 0.8) * 0.35)
    make(c, "arccrystal", union(outer, *shards), inner, q / T, 0.48 + 0.44 * facet + 0.12 * (q < T * 0.4), crystal, gloss=0.22)

    # --- winorosl
    twist = lambda ph: np.abs(q - T / 2 - (T / 2 + 2.4) * np.sin(a * 0.075 + ph))
    vines = [np.maximum(twist(ph) * 0.9 - 1.5, np.abs(a) - L - 6) for ph in (0, np.pi)]
    foliage = []
    for i, y in enumerate(np.arange(-L, L + 1, 11.5)):
        side = -1 if i % 3 else 1
        x = -1.5 if side < 0 else T + 1.5
        foliage.append(leaf(q, a, x, y, side * 13, -6 + 9 * ((i * 7) % 3) / 2, 3.8))
    def ivy(r):
        for d in vines: r.solid(np.maximum(d, -(inner + 0.4)), (0.42, 0.32, 0.18))
        for i, d in enumerate(foliage): r.solid(d, (0.36, 0.72, 0.24) if i % 3 else (0.58, 0.82, 0.3), 0.42, 1.15, 0.8)
        for s, y in ((-1, -L), (1, L), (-1, 4)):
            x = T / 2 if abs(y) > 9 else -4
            for k in range(5): r.solid(disc(q, a, x + 4.2 * np.cos(k * 1.257), y + 4.2 * np.sin(k * 1.257), 3.1), (0.96, 0.5, 0.7), 0.5, 1.1, 0.5)
            r.solid(disc(q, a, x, y, 2.3), (1, 0.85, 0.3), 0.7, 1.1, 0.3)
    make(c, "arcvine", union(outer, *vines, *foliage), inner, q / T, ramp(q / T), ivy)

    # --- probowka: plyn z babelkami w szkle
    W, rng, foam = 18, np.random.default_rng(51), np.zeros_like(X)
    inner2, outer2 = band(q, a, L, W, 3)
    for _ in range(80):
        x, y, n = rng.uniform(2, W - 2), rng.uniform(-L, L), rng.uniform(0.7, 2.2)
        foam = np.maximum(foam, inside(np.abs(disc(q, a, x, y, n)) - 0.35, 0.8) * 0.5 + inside(disc(q, a, x - n * 0.35, y - n * 0.35, n * 0.35), 0.7) * 0.6)
    swirl = 0.5 + 0.5 * np.sin(a * 0.09 + q * 0.25 + 5 * c.noise(4, 12, 52))
    corks = [box(q, a, -4.5, y - 4.5, W + 4.5, y + 4.5, 3) for y in (-L + 2, L - 2)]
    def tube(r):
        for d in corks: r.solid(d, (0.82, 0.6, 0.34))
        r.add(WHITE, inside(np.maximum(np.abs(q - W * 0.2) - 1.1, np.abs(a) - L * 0.8), 1.6) * 0.5)
        r.add(WHITE, inside(np.maximum(np.abs(q - W * 0.84) - 0.5, np.abs(a) - L * 0.55), 1.2) * 0.28)
    make(c, "arcliquid", union(outer2, *corks), inner2, q / W, clip(0.46 + 0.36 * swirl ** 2 + 0.16 * q / W + foam), tube, (0.72, 0.78, 0.84), gloss=0.1)

    # --- polksiezyc
    W = 30
    lens = W * np.cos(clip(np.abs(a) / L) * np.pi / 2) ** 0.85 + 1.2
    inner2 = np.maximum(np.maximum(-q, q - lens) * 0.95, flat)
    outer2 = np.maximum(np.maximum(-q - 2.4, q - lens - 2.4) * 0.95, flat - 5)
    crater = np.zeros_like(X)
    rng = np.random.default_rng(61)
    for _ in range(26):
        x, y, n = rng.uniform(2, 26), rng.uniform(-L * 0.8, L * 0.8), rng.uniform(1.5, 4.5)
        d = disc(q, a, x, y, n)
        crater = np.maximum(crater, inside(d, 2) * 0.2 + inside(np.abs(d) - 0.4, 1) * 0.12)
    def moon(r):
        for x, y, n in ((T + 26, 0, 7), (T + 17, -62, 4), (T + 17, 62, 4)):
            r.solid(union(gem(q, a, x, y, n * 0.42, n * 1.7), gem(q, a, x, y, n * 1.7, n * 0.42)), (1, 0.88, 0.55), 0.6, 1.15, 0.7)
    make(c, "moon", outer2, inner2, clip(q / lens), clip(0.98 - 0.3 * q / W - crater), moon, (1, 0.86, 0.55), gloss=0.14)

    # --- cyber: lamana klamra z podzialka
    left = 6 + 40 * clip((np.abs(Y - 128) - 58) / 70)
    lean = np.where(np.abs(Y - 128) > 58, 0.87, 1.0)
    q3, a3 = (X - left) * lean, Y - 128
    W = 12
    inner3 = np.maximum(np.maximum(-q3, q3 - W), flat)
    outer3 = np.maximum(np.maximum(-q3 - 1.6, q3 - W - 1.6), flat - 1.6)
    cellk = Y / 256 * 32 % 1
    def cyber(r):
        line = np.maximum(np.abs(q3 + 6.5) - 0.7, np.abs(a3) - 92)
        r.add((0.45, 0.9, 1), clip(1 - np.maximum(line, 0) / 5) ** 2 * 0.35)
        r.add((0.75, 0.97, 1), inside(line, 1))
        for i in range(-10, 11): r.add((0.7, 0.95, 1), inside(box(q3, a3, -14 if i % 5 == 0 else -10.5, i * 9.2 - 0.6, -6.5, i * 9.2 + 0.6), 0.9) * 0.85)
        for s in (-1, 1):
            r.add((0.75, 0.97, 1), inside(union(box(q3, a3, -6, s * 137 - 0.9, W + 9, s * 137 + 0.9), box(q3, a3, W + 7.4, min(s * 137, s * 118), W + 9, max(s * 137, s * 118))), 1))
        r.add((0.5, 0.88, 1), inside(np.abs(outer3 + 0.6) - 0.45, 1) * 0.75)
    make(c, "sidecyber", union(outer3, box(q3, a3, -7.5, -92, 0, 92)), inner3, q3 / W, ramp(q3 / W, 0.7), cyber, hole=clip((cellk - 0.13) * 9) * clip((0.99 - cellk) * 30), gloss=0.2, back=0.05)

    # --- blyskawica: gruby zygzak i dwa cienkie wyladowania wokol
    def zigzag(points):
        rows = np.interp(Y[:, 0], [p[1] for p in points], [p[0] for p in points])[:, None]
        return X - rows, np.hypot(1, np.gradient(rows, axis=0) / c.unit)
    bow = lambda y: 14 + 46 * ((y - 128) / 128) ** 2
    main = [(bow(0) + 4, 0), (bow(34) - 9, 34), (bow(48) + 11, 48), (bow(92) - 8, 92), (bow(106) + 12, 106), (bow(152) - 8, 152), (bow(166) + 12, 166), (bow(208) - 9, 208), (bow(222) + 11, 222), (bow(256) + 2, 256)]
    q4, slope = zigzag(main)
    W = np.maximum(15 * clip(np.minimum(Y + 26, 282 - Y) / 70) ** 0.7, 0.01)
    inner4 = np.maximum(np.maximum(-q4, q4 - W) / slope ** 0.6, flat)
    outer4 = np.maximum(np.maximum(-q4 - 2, q4 - W - 2) / slope ** 0.6, flat - 1.6)
    core = np.abs(q4 / W - 0.5) * 2
    def bolt(r):
        rng = np.random.default_rng(71)
        for shift, y0, y1 in ((-9, 26, 236), (20, 52, 206)):
            ys = np.arange(y0, y1 + 1, 10)
            pts = [(bow(y) + shift + 6 * (-1) ** i * rng.uniform(0.3, 1), y) for i, y in enumerate(ys)]
            d = union(*[seg(X, Y, *a, *b) for a, b in zip(pts, pts[1:])])
            r.add((0.4, 0.65, 1), clip(1 - d / 5) ** 2 * 0.45)
            r.add((0.88, 0.96, 1), inside(d - 0.55, 1))
    make(c, "bolt", outer4, inner4, clip(q4 / W), clip(0.6 + 0.5 * clip(1.1 - core)), bolt, gloss=0.0, back=0.05)


def shell(c, key, outer, light, trim, frame, hole=64.0, glow=None):
    """Kula o promieniu hole w srodku plotna 128x128 jednostek."""
    X, Y = c.X, c.Y
    D = np.hypot(X - 64, Y - 64)
    inner = D - hole
    c.layer().add(WHITE, clip(1 - np.maximum(outer, 0) / 9) ** 2.2).write(key + "_s", 4)
    b = c.layer().add((0.01, 0.01, 0.012), inside(outer - 1.4) * np.where(inner < 0, 0.84, 1))
    b.add(0.03 + 0.09 * clip(D / 64) ** 3, inside(inner) * 0.84).write(key + "_b", 2)
    c.layer().add(clip(light), inside(inner)).write(key + "_f", 2)
    o = c.layer().add(BLACK, inside(inner) * clip((D - 40) / 24) ** 2 * 0.62)
    o.add(WHITE, inside(np.hypot((X - 64) / 1.5, (Y - 30) / 0.8) - 23, 26) * clip(1 - (Y - 8) / 48) * 0.5)
    o.add(WHITE, inside(np.hypot((X - 45) / 1.3, Y - 28) - 5, 7) * 0.65)
    o.add(WHITE, clip(1 - np.abs(D - 57) / 4) * clip((Y - 88) / 34) * 0.3)
    o.write(key + "_o", 2)
    if glow:
        g = c.layer()
        glow(g)
        g.write(key + "_g", 2)
    r = c.layer()
    if frame is not None:
        r.solid(np.maximum(outer, -inner), frame)
        r.add(BLACK, inside(np.abs(inner) - 0.6, 1.2) * 0.7)
    trim(r)
    r.write(key + "_r")


def orbs():
    c = Canvas(256, 256, 128, 128, 2)
    X, Y = c.X, c.Y
    D = np.hypot(X - 64, Y - 64)
    ang = np.arctan2(Y - 64, X - 64)
    ball = lambda: 0.4 + 0.42 * clip(1 - np.hypot(X - 48, Y - 42) / 74) + 0.22 * clip((D - 40) / 24) ** 2
    swirl = 0.5 + 0.5 * np.sin(D * 0.16 + ang * 2 + 6 * c.noise(5, 5, 201))

    polar = lambda t: (np.cos(t), np.sin(t))
    # zlota: cztery klejnoty w oprawach
    spots = [(64 + 68 * polar(t)[0], 64 + 68 * polar(t)[1]) for t in np.radians((0, 90, 180, 270))]
    mounts = [disc(X, Y, x, y, 8.6) for x, y in spots]
    small = [disc(X, Y, 64 + 69 * polar(t)[0], 64 + 69 * polar(t)[1], 4.6) for t in np.radians((45, 135, 225, 315))]
    def gold(r):
        for d in small + mounts: r.solid(d, GOLD, dome=0.25)
        for x, y in spots:
            r.solid(disc(X, Y, x, y, 5.4), (0.88, 0.08, 0.12), 0.4, 1.2, 0.8)
            r.add(WHITE, inside(disc(X, Y, x - 1.6, y - 1.9, 1.5), 1.4) * 0.85)
    shell(c, "orbgold", union(D - 71, *mounts, *small), ball(), gold, GOLD)

    # demona: kolce i rogi
    thorns = [spike(X, Y, 64 + 66 * polar(t)[0], 64 + 66 * polar(t)[1], 12 * polar(t)[0], 12 * polar(t)[1], 5) for t in np.radians(range(15, 166, 25))]
    rogi = [union(leaf(X, Y, 64 + s * 40, 13, s * 25, -14, 7), leaf(X, Y, 64 + s * 56, 6, s * 6, -19, 5)) for s in (-1, 1)]
    def demon(r):
        for d in thorns: r.solid(d, (0.55, 0.5, 0.5))
        for d in rogi: r.solid(d, (0.9, 0.8, 0.64))
        r.solid(gem(X, Y, 64, -4, 11, 9), (0.42, 0.36, 0.38)); r.jewel(X, Y, 64, -4, 5.4, 4.6, (1, 0.2, 0.05))
    shell(c, "orbdemon", union(D - 70.5, *thorns, *rogi), clip(ball() * (0.62 + 0.6 * swirl)), demon,
          np.array([0.46, 0.38, 0.4])[None, None] * (0.7 + 0.6 * c.noise(40, 40, 205))[..., None])

    # runiczna: pierscien ze swiecacymi znakami
    from build_deep import GLYPHS
    rng, marks = np.random.default_rng(207), np.full_like(X, 99.0)
    for i in range(16):
        t = i * np.pi / 8
        ca, sa = polar(t)
        u, v = -(X - 64) * sa + (Y - 64) * ca, (X - 64) * ca + (Y - 64) * sa - 70
        for ax, ay, bx, by in GLYPHS[rng.integers(len(GLYPHS))]:
            marks = np.minimum(marks, seg(u, v, (ax - 2) * 1.5, (4 - ay) * 0.95, (bx - 2) * 1.5, (4 - by) * 0.95))
    def runic(r):
        r.add((0.3, 0.7, 1), clip(1 - marks / 3.4) ** 2 * inside(D - 76) * inside(64 - D) * 0.7)
        r.add((0.82, 0.96, 1), inside(marks - 0.45, 0.9))
    shell(c, "orbrune", D - 77, clip(ball() * (0.7 + 0.45 * swirl)), runic, np.array([0.42, 0.44, 0.54])[None, None] * (0.75 + 0.5 * c.noise(50, 50, 208))[..., None])


def small():
    """Ksztalty punktow combo (32x32, bez marginesu, jak pip) i znaczniki celu (bialy rysunek, kolor nadaje gra)."""
    S = 8
    # plotno 64x64 razem z miejscem na cien, sam punkt to srodkowe 32x32
    y, x = np.mgrid[0:64 * S, 0:64 * S]
    x, y = (x + 0.5) / S - 32, (y + 0.5) / S - 32
    # gwiazda: pole jednego z dziesieciu odbitych trojkatow, od czubka (12, 0) do wciecia
    wedge, far = np.pi / 5, np.hypot(x, y - 0.8)
    fold = np.abs((np.arctan2(y - 0.8, x) + np.pi / 2 + wedge) % (2 * wedge) - wedge)
    ix, iy = 5.6 * np.cos(wedge) - 12, 5.6 * np.sin(wedge)
    star = ((far * np.cos(fold) - 12) * iy - far * np.sin(fold) * ix) / np.hypot(ix, iy)
    shapes = {
        "pipgem": gem(x, y, 0, 0, 10.5, 12),
        "pipsquare": box(x, y, -9, -9, 9, 9, 2),
        "pipstar": star,
        "pipdrop": np.where(y > 2, np.hypot(x, y - 3.6) - 7.6, (np.abs(x) - 7.6 * clip((y + 12) / 14) ** 1.25) * 0.8 + np.maximum(-12 - y, 0)),
        "pipskull": union(disc(x, y, 0, -2, 9), box(x, y, -5, 2, 5, 11, 2)),
        "pipbar": box(x, y, -5, -12, 5, 12, 1.5),
    }
    holes = union(disc(x, y, -3.8, -1, 2.5), disc(x, y, 3.8, -1, 2.5), gem(x, y, 0, 4, 1.4, 2), seg(x, y, -1.8, 8, -1.8, 11, 0.4), seg(x, y, 1.8, 8, 1.8, 11, 0.4))

    def out(name, light, alpha):
        h, w = alpha.shape[0] // S, alpha.shape[1] // S
        cut = lambda v: v.reshape(h, S, w, S).mean((1, 3))
        al = cut(clip(alpha))
        px = np.zeros((h, w, 4), "uint8")
        px[..., :3] = (clip(cut(clip(light) * clip(alpha)) / np.maximum(al, 1e-4)) * 255)[..., None]
        px[..., 3] = al * 255
        (OUT / f"{name}.tga").write_bytes(bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, 32, 0x28]) + px.tobytes())

    pad = 16 * S
    mid = lambda v: v[pad:-pad, pad:-pad]
    for name, d in shapes.items():
        soft = clip(1 - np.maximum(d, 0) / 5) ** 2.2
        out(name + "_s", np.ones((32 * S, 32 * S)), soft.reshape(32 * S, 2, 32 * S, 2).mean((1, 3)))
        gy, gx = np.gradient(d)
        lit = clip(0.5 + 0.5 * (-gx * 0.6 - gy * 0.8) / np.maximum(np.hypot(gx, gy), 1e-6))
        body = inside(d, 0.4) * (1 - (inside(holes, 0.4) if name == "pipskull" else 0))
        out(name + "_b", mid(0.09 * inside(d + 1)), mid(inside(d - 1.6, 0.6) * 0.9))
        out(name + "_f", mid(0.62 + 0.38 * lit), mid(body))
        white, dark = clip(lit - 0.55) * clip(1 + d / 3) * 1.1, clip(0.45 - lit) * clip(1 + d / 3) * 1.1
        white = np.maximum(white, 0.4 * np.exp(-((x + 3) ** 2 / 9 + (y + 4) ** 2 / 5)))
        out(name + "_o", mid(white / np.maximum(white + dark, 1e-3)), mid((white + dark) * inside(d, 0.4)))

    # znaczniki rysowane dla lewej strony, prawa to odbicie
    y, x = np.mgrid[0:64 * S, 0:32 * S]
    x, y = (x + 0.5) / S, (y + 0.5) / S - 32
    chevron = lambda ox: np.maximum(np.maximum(np.abs(np.abs(y) * 0.62 + x - ox) - 2.4, np.abs(y) - 15), 0 * x - 9)
    marks = {
        "mark_arrow": np.maximum(np.maximum(np.abs(y) * 0.86 + (x - 27) * 0.5, 7 - x) , -np.maximum(np.abs(y) * 0.86 + (x - 17) * 0.5, -99)),
        "mark_chevron": union(chevron(26), chevron(17)),
        "mark_bracket": union(box(x, y, 12, -24, 15.4, 24, 0.6), box(x, y, 12, -24, 26, -20.6, 0.6), box(x, y, 12, 20.6, 26, 24, 0.6)),
        "mark_blade": union(leaf(x, y, 4, 0, 25, 0, 3.6), leaf(x, y, 21, 0, -7, -17, 3), leaf(x, y, 21, 0, -7, 17, 3)),
        "mark_gem": union(np.maximum(gem(x, y, 18, 0, 9, 14), -gem(x, y, 18, 0, 6, 9.6)), gem(x, y, 18, 0, 3.6, 5.6)),
    }
    for name, d in marks.items():
        body, glow = inside(d, 0.5), clip(1 - np.maximum(d, 0) / 5.5) ** 2 * 0.5
        rim = np.minimum(np.minimum(x, 32 - x), np.minimum(y + 32, 32 - y))
        out(name, np.where(d < 0.3, 1, 0.75), np.maximum(body, glow) * clip(rim / 3))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sides()
    orbs()
    small()
