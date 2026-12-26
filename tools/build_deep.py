"""Rysuje warstwowe style poziome (nameplate'y i HUD): cztery tekstury na styl.

    *_s  miekki cien wokol ksztaltu (128x32), bialy, kolor nadaje gra (czarny cien, poswiata celu, neon)
    *_b  wklesle tlo i podstawa ramki
    *_f  wypelnienie w odcieniach szarosci, gra mnozy je przez kolor zycia
    *_o  polysk, krawedzie i ozdoby na wierzchu

Pasek zajmuje srodek plotna (208x32), reszta to miejsce na cien i ozdoby. Rysujemy w jednostkach
ekranu dla paska 120x12 (X 0-120, Y 0-12, Y rosnie w dol), wiec ksztalty nie wychodza splaszczone.

    pip install pillow numpy
    python tools/build_deep.py
"""
import numpy as np
from PIL import Image

from build_media import OUT

S = 4
_y, _x = np.mgrid[0:64 * S, 0:256 * S]
X = ((_x + 0.5) / S - 24) / 208 * 120
Y = ((_y + 0.5) / S - 16) / 32 * 12
T, U = np.clip(Y / 12, 0, 1), X / 120
C = np.abs(Y - 6)                       # odleglosc od osi
EDGE = np.clip(np.minimum(np.minimum(X + 13.8, 133.8 - X), np.minimum(Y + 6, 18 - Y)) / 1.5, 0, 1)
clip = lambda v, a=0, b=1: np.clip(v, a, b)
inside = lambda d, soft=0.25: clip(0.5 - d / soft)


# --- ksztalty: odleglosc ze znakiem, ujemna w srodku ------------------------
def box(x0, y0, x1, y1, r=0.0):
    qx = np.abs(X - (x0 + x1) / 2) - (x1 - x0) / 2 + r
    qy = np.abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def poly(*pts):
    """Wielokat wypukly, punkty zgodnie z ruchem wskazowek zegara."""
    d = np.full_like(X, -1e9)
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        n = np.hypot(bx - ax, by - ay)
        d = np.maximum(d, ((X - ax) * (by - ay) - (Y - ay) * (bx - ax)) / n)
    return d


def disc(x, y, r): return np.hypot(X - x, Y - y) - r


def gem(x, y, w, h): return (np.abs(X - x) / w + np.abs(Y - y) / h - 1) * min(w, h) * 0.8


def noise(nx, ny, seed, octaves=3):
    rng, out, amp, total = np.random.default_rng(seed), 0, 1.0, 0
    for _ in range(octaves):
        a = Image.fromarray((rng.random((max(2, ny), max(2, nx))) * 255).astype("uint8"))
        out = out + amp * np.asarray(a.resize((X.shape[1], X.shape[0]), Image.BICUBIC), float) / 255
        total, amp, nx, ny = total + amp, amp * 0.55, nx * 2, ny * 2
    out = out / total
    return clip((out - out.min()) / (out.max() - out.min()))


def bevel(d, soft=1.0):
    """Swiatlo z gory po lewej na wypuklej krawedzi, 0-1."""
    gy, gx = np.gradient(d)
    gx, gy = gx * 208 / 120, gy * 32 / 12
    n = np.maximum(np.hypot(gx, gy), 1e-6)
    return clip(0.5 + 0.5 * soft * (-gx * 0.45 - gy * 0.9) / n)


# --- skladanie --------------------------------------------------------------
class Layer:
    def __init__(self): self.rgb, self.a = np.zeros(X.shape + (3,)), np.zeros_like(X)

    def add(self, color, alpha):
        color = np.asarray(color, float)
        if color.ndim == 1: color = np.broadcast_to(color, X.shape + (3,))
        elif color.ndim == 2: color = color[..., None].repeat(3, 2)
        alpha = clip(alpha)
        self.rgb = color * alpha[..., None] + self.rgb * (1 - alpha[..., None])       # przemnozone przez alfe
        self.a = alpha + self.a * (1 - alpha)
        return self

    def write(self, name, k=1):
        a, w, h = self.a * EDGE, 256 // k, 64 // k
        small = lambda v: v.reshape(h, S * k, w, S * k).mean((1, 3))
        alpha = small(a)
        rgb = np.stack([small(self.rgb[..., i] * EDGE) for i in range(3)], -1) / np.maximum(alpha, 1e-4)[..., None]
        px = np.zeros((h, w, 4), "uint8")
        px[..., :3] = clip(rgb)[..., ::-1] * 255
        px[..., 3] = clip(alpha) * 255
        head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h, 0, 32, 0x28])
        (OUT / f"{name}.tga").write_bytes(head + px.tobytes())


BLACK, WHITE = (0, 0, 0), (1, 1, 1)


def make(key, outer, inner, light, back=0.075, back_a=0.88, over=None, frame=None, gloss=0.3, rim=0.35, spread=5.5, hole=None):
    """outer/inner: obrys z ramka i samo wypelnienie. frame: (kolor, jasnosc, sila) metalu miedzy nimi."""
    fill_a = inside(inner) if hole is None else inside(inner) * hole
    Layer().add(WHITE, clip(1 - np.maximum(outer, 0) / spread) ** 2.2).write(key + "_s", 2)

    b = Layer().add((0.01, 0.01, 0.012), inside(outer - 0.7))                          # ciemny obrys
    dent = 1.0 - 0.75 * clip(1 + inner / 2.6) * clip(1.25 - T)                         # cien od gornej krawedzi
    b.a *= np.where(inner < 0, back_a, 1)
    b.rgb *= np.where(inner < 0, back_a, 1)[..., None]
    b.add(np.broadcast_to(back, X.shape) * dent + 0.05 * clip(T - 0.75), inside(inner) * back_a)
    b.write(key + "_b")

    Layer().add(clip(light), fill_a).write(key + "_f")

    o = Layer()
    o.add(BLACK, inside(inner) * clip(1 + inner / 1.5) * 0.42)                         # cien przy krawedzi
    o.add(BLACK, inside(inner) * clip((T - 0.72) / 0.28) * 0.28)
    o.add(WHITE, inside(inner) * np.where(T < 0.46, gloss * (1 - T / 0.62), 0))
    if frame is not None:
        color, low, high = frame
        lit = low + (high - low) * bevel(outer) ** 1.3
        lit = np.where(outer > -0.45, lit * 0.75, lit)
        ring = inside(outer) * (1 - inside(inner))
        o.add(clip(np.asarray(color)[None, None] * lit[..., None]), ring)
        o.add(BLACK, inside(np.abs(inner) - 0.28, 0.5) * 0.7)
    o.add(WHITE, inside(np.abs(inner + 0.75) - 0.22, 0.5) * clip(1 - T * 2.4) * rim)
    if over: over(o)
    o.write(key + "_o")


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    cyl = 0.5 + 0.5 * np.exp(-((T - 0.34) / 0.33) ** 2)
    fade = 1 - 0.48 * T ** 1.25

    make("soft", box(0, 0, 120, 12, 3.4), box(0.9, 0.9, 119.1, 11.1, 2.6), fade, gloss=0.3)

    def gel(o):
        d = box(3.4, 1.6, 116.6, 5.4, 1.9)
        o.add(WHITE, inside(d, 0.8) * (0.62 - 0.1 * Y))
        o.add(WHITE, inside(box(5, 9.2, 115, 10.4, 0.6), 1.2) * 0.2)
    make("gel", box(0, 0, 120, 12, 6), box(0.9, 0.9, 119.1, 11.1, 5.1), 0.45 + 0.5 * T + 0.12 * (C < 2), over=gel, gloss=0.05)

    brushed = 0.85 + 0.3 * noise(6, 60, 3)
    outer = np.minimum(box(-1.4, -1.4, 121.4, 13.4, 1.2), np.minimum(box(-5.5, 0.8, 4, 11.2, 1), box(116, 0.8, 125.5, 11.2, 1)))
    def steel(o):
        for x in (-3, 123):
            o.add((0.12, 0.12, 0.14), inside(disc(x, 6.3, 1.35)))
            o.add((0.95, 0.96, 1), inside(disc(x - 0.25, 5.75, 0.7), 0.6) * 0.9)
    make("steel", outer, box(0.8, 0.8, 119.2, 11.2, 0.5), fade, frame=(np.array([0.78, 0.82, 0.9]), 0.25, 1.1), over=steel, gloss=0.22)
    make("gold", np.minimum(box(-1.2, -1.2, 121.2, 13.2, 0.8), np.minimum(gem(-2.4, 6, 6.6, 8.6), gem(122.4, 6, 6.6, 8.6))),
         box(0.7, 0.7, 119.3, 11.3, 0.4), cyl, frame=(np.array([1.0, 0.76, 0.3]), 0.28, 1.25), gloss=0.2,
         over=lambda o: [o.add((0.75, 0.05, 0.08), inside(gem(x, 6, 2.3, 3.4))) and o.add((1, 0.75, 0.7), inside(gem(x - 0.5, 4.9, 0.8, 1.1), 0.6)) for x in (-3.6, 123.6)])

    make("onyx", box(-1.6, -1.6, 121.6, 13.6, 2.2), box(0.8, 0.8, 119.2, 11.2, 0.9), np.where(T < 0.5, 0.98 - 0.3 * T, 0.56 + 0.12 * T),
         frame=(np.array([0.5, 0.5, 0.56]), 0.06, 0.75), gloss=0.16)

    hexd = lambda k, m: np.maximum(C - 6 + m, (np.abs(X - 60) - 60 + m * 1.3 + C * k) * 0.8)
    rng = np.random.default_rng(5)
    cell = 11.0
    a, b = (X + Y * 0.55) / cell, (X - Y * 0.8) / cell
    table = rng.random((40, 40))
    facet = table[(np.floor(a).astype(int) + 8) % 40, (np.floor(b).astype(int) + 8) % 40]
    near = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))) * cell
    make("crystal", hexd(0.75, 0), hexd(0.75, 1), 0.5 + 0.42 * facet + 0.15 * (1 - T), gloss=0.12, rim=0.7,
         over=lambda o: o.add(WHITE, inside(hexd(0.75, 1)) * clip(1 - near / 0.45) * 0.4))

    make("laser", box(0, 1, 120, 11, 2.2), box(1.2, 2.2, 118.8, 9.8, 1.4), 0.72 + 0.28 * clip(1 - C / 4) ** 0.7, back=0.03, gloss=0, rim=0,
         over=lambda o: o.add(WHITE, inside(C - 0.9, 2.2) * inside(box(2, 2, 118, 10, 1)) * 0.6), spread=6)

    slant = lambda m: poly((-8 + m * 2.4, 12 - m), (5 + m * 0.35, m), (128 - m * 2.4, m), (115 - m * 0.35, 12 - m))
    make("fang", slant(-0.3), slant(0.9), 1 - 0.42 * T, gloss=0.3, rim=0.5)

    guard = np.minimum(box(-3.2, -4, 0.2, 16, 1.4), np.minimum(box(-10, 4, -2, 8, 1), disc(-10, 6, 2.4)))
    edge = lambda m: poly((-0.5 + m, m), (103, m), (127 - m * 3.4, 6), (103, 12 - m), (-0.5 + m, 12 - m))
    def sword(o):
        lit = 0.2 + 0.95 * bevel(guard)
        o.add(BLACK, inside(guard - 0.6))
        o.add(clip(np.array([0.95, 0.78, 0.42])[None, None] * lit[..., None]), inside(guard))
        o.add(WHITE, inside(C - 0.25, 0.5) * inside(edge(1)) * 0.35)
    make("sword", np.minimum(edge(0), guard), edge(0.9), np.where(Y < 6, 0.98 - 0.12 * T, 0.6 + 0.1 * T), over=sword, gloss=0.05, rim=0.6)

    double = lambda o: (o.add((0.55, 0.85, 1), inside(np.abs(hexd(0.9, -2.1)) - 0.35, 0.5) * (0.35 + 0.65 * (np.abs(X - 60) > 44))))
    make("hex", hexd(0.9, -0.4), hexd(0.9, 0.9), fade, over=double, gloss=0.3, rim=0.5)

    k = (X - 0.9) / 118.2 * 12 % 1
    dx = np.minimum(k, 1 - k) * 9.85
    make("cells", box(0, 0, 120, 12, 2), box(0.9, 0.9, 119.1, 11.1, 1.2), clip(0.62 + 0.38 * (1 - T) + 0.25 * clip(1 - k * 5) - 0.3 * clip(k * 4 - 3)),
         hole=inside(0.65 - dx), gloss=0.26, over=lambda o: o.add(BLACK, inside(box(0.9, 0.9, 119.1, 11.1, 1.2)) * inside(dx - 0.6, 0.6) * 0.5))

    waves = noise(14, 3, 11)
    bubbles = np.zeros_like(X)
    for _ in range(46):
        x, y, r = rng.uniform(4, 116), rng.uniform(3, 10.5), rng.uniform(0.35, 1.0)
        d = disc(x, y, r)
        bubbles = np.maximum(bubbles, inside(np.abs(d) - 0.16, 0.35) * 0.55 + inside(disc(x - r * 0.35, y - r * 0.35, r * 0.3), 0.3) * 0.5)
    ripple = 0.5 + 0.5 * np.sin(X * 0.24 + 5 * waves + Y * 0.45)
    make("liquid", box(-0.8, -0.8, 120.8, 12.8, 6.8), box(1, 1, 119, 11, 5), clip(0.5 + 0.35 * T + 0.32 * ripple ** 3 + bubbles), gloss=0.04,
         frame=(np.array([0.7, 0.75, 0.8]), 0.18, 0.95), over=lambda o: o.add(WHITE, inside(box(4, 1.9, 116, 4, 1), 0.9) * 0.6))

    fire = np.abs(noise(22, 4, 21, 4) - 0.5) * 2
    make("ember", box(0, 0, 120, 12, 1.4), box(0.9, 0.9, 119.1, 11.1, 0.7), clip(1.12 - 1.25 * fire ** 0.75 + 0.35 * T), gloss=0.08, rim=0.3)

    frost, teeth = noise(26, 6, 31, 4), np.zeros_like(X)
    ice = box(0, 0, 120, 12, 2.4)
    spikes = np.full_like(X, 99.0)
    for x in np.arange(3, 118, 3.6):
        x, long, wide = x + rng.uniform(-1, 1), rng.uniform(1.2, 5.2), rng.uniform(1.1, 1.9)
        spikes = np.minimum(spikes, poly((x - wide, 11), (x + wide, 11), (x, 12 + long)))
    def icy(o):
        body = inside(spikes)
        o.add(np.stack([0.62 + 0.3 * frost, 0.82 + 0.16 * frost, np.ones_like(X)], -1), body * 0.92)
        snow = inside(Y - 1.5 - 2.4 * noise(30, 2, 33), 0.8) * inside(ice)
        o.add((0.93, 0.97, 1), snow * 0.9)
        o.add((0.8, 0.93, 1), inside(ice + 0.6) * clip(frost - 0.62) * 1.6)
    make("ice", np.minimum(ice, spikes), box(0.9, 0.9, 119.1, 11.1, 1.8), 0.66 + 0.34 * frost, over=icy, gloss=0.15)

    q = 2.6
    weave = np.where((np.floor(X / q) + np.floor(Y / q)) % 2 == 0, 0.62 + 0.38 * (X / q % 1), 0.5 + 0.38 * (Y / q % 1))
    make("carbon", box(-0.7, -0.7, 120.7, 12.7, 1.6), box(0.7, 0.7, 119.3, 11.3, 0.8), weave * (1.1 - 0.35 * T) + 0.12, back=0.05 + 0.07 * weave,
         frame=(np.array([0.62, 0.64, 0.68]), 0.12, 0.9), gloss=0.3)

    best, shade = np.full_like(X, 9.0), np.full_like(X, 0.5)
    for row in range(-1, 4):
        cy, off = row * 3.5, 2.6 * (row % 2)
        cx = np.round((X - off) / 5.2) * 5.2 + off
        d = np.hypot((X - cx) / 2.9, (Y - cy) / 4.4)
        shade = np.where((d < 1) & (Y >= cy - 0.6), 0.42 + 0.62 * clip(1 - d ** 2.2) + 0.1 * (cx > X), shade)
    make("scales", box(0, 0, 120, 12, 2.2), box(0.9, 0.9, 119.1, 11.1, 1.5), shade, gloss=0.16)

    outer = np.minimum(box(-1.3, -1.3, 121.3, 13.3, 2.6), gem(60, -0.6, 9, 4.2))
    for x in (-3, 123):
        outer = np.minimum(outer, np.minimum(disc(x, 6, 3.4), np.minimum(disc(x, 1.6, 2.1), disc(x, 10.4, 2.1))))
    def royal(o):
        for x, y, w, h, c in ((60, -0.6, 4.4, 2.5, (0.2, 0.55, 1)), (-3, 6, 2, 2.3, (0.85, 0.1, 0.2)), (123, 6, 2, 2.3, (0.85, 0.1, 0.2))):
            o.add(BLACK, inside(gem(x, y, w * 1.25, h * 1.3)) * 0.8)
            o.add(c, inside(gem(x, y, w, h)))
            o.add(WHITE, inside(gem(x - w * 0.25, y - h * 0.3, w * 0.35, h * 0.35), 0.6) * 0.8)
    make("royal", outer, box(0.8, 0.8, 119.2, 11.2, 1.6), cyl, frame=(np.array([0.98, 0.95, 0.86]), 0.22, 1.15), over=royal, gloss=0.2)

    make("clear", box(0, 0, 120, 12, 2.6), box(0.6, 0.6, 119.4, 11.4, 2.1), 0.72 + 0.28 * (T < 0.5), back=0.35, back_a=0.35, gloss=0.42,
         over=lambda o: o.add(WHITE, inside(np.abs(box(0.3, 0.3, 119.7, 11.7, 2.4)) - 0.25, 0.5) * 0.6))

    streak, rag = noise(5, 40, 41), noise(2, 26, 43)
    stroke = np.maximum(np.maximum(2.2 + rag * 6 - X, X - 119 + rag[:, ::-1] * 9) * 0.8, C - 5.6 + 1.1 * noise(40, 2, 44))
    make("brush", stroke, stroke + 0.6, 0.55 + 0.45 * streak, gloss=0, rim=0.1, back_a=0.75,
         over=lambda o: o.add(BLACK, inside(stroke) * clip(streak * 2.4 - 1.65) * 0.55))

    make("line", box(0, 3, 120, 9, 3), box(0.9, 3.9, 119.1, 8.1, 2.1), 1 - 0.4 * clip((Y - 3) / 6), gloss=0.1, spread=6,
         over=lambda o: o.add(WHITE, inside(box(2, 4.2, 118, 5.6, 0.7), 0.7) * 0.4))

    # --- wspolne efekty -------------------------------------------------------
    def plain(name, w, h, func):
        y, x = np.mgrid[0:h, 0:w]
        a = clip(func((x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1))
        px = np.full((h, w, 4), 255, "uint8")
        px[..., 3] = a * 255
        head = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, 32, 0x28])
        (OUT / f"{name}.tga").write_bytes(head + px.tobytes())
    plain("mist", 64, 32, lambda x, y: np.clip(1 - (np.abs(x) ** 3 + np.abs(y) ** 2.2), 0, 1) ** 1.4)
    # ikony: cien tylko na zewnatrz (srodek 32 z 64) oraz polysk
    out = lambda x, y: np.hypot(np.maximum(np.abs(x) - 0.62, 0), np.maximum(np.abs(y) - 0.62, 0)) / 0.36
    plain("icon_s", 64, 64, lambda x, y: np.where(np.maximum(np.abs(x), np.abs(y)) < 0.68, 0, np.clip(1 - out(x, y), 0, 1) ** 1.5))
    plain("icon_o", 64, 64, lambda x, y: np.where(y < 0.05 - 0.22 * x * x, 0.34 - 0.16 * (y + 1), 0))


if __name__ == "__main__":
    build()
