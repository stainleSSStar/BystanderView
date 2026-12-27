"""Rysuje style z wersji 1.10.0: piec motywow glitch, kazdy jako pasek, luk, kula i ramka czatu.

    pip install pillow numpy
    python tools/build_glitch.py

Motywy: blad krytyczny, rozpad danych, kaseta VHS, pociety obraz, brak sygnalu.
Strona celu na HUD-zie jest odbiciem lustrzanym, dlatego znaki sa symetryczne.
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import build_chat as W
import build_deep as D
import build_side as B
from build_forge import Orb

clip, WHITE, BLACK = D.clip, D.WHITE, D.BLACK
box, disc, gem, seg, union = B.box, B.disc, B.gem, B.seg, B.union
CYAN, MAGENTA, RED, YELLOW = (0.1, 0.95, 1), (1, 0.12, 0.62), (1, 0.12, 0.14), (1, 0.9, 0.15)
PIXELS = np.array([MAGENTA, CYAN, YELLOW, (0.55, 0.25, 1), (0.95, 0.97, 1), (0.15, 0.3, 1), (0.2, 1, 0.45)])
TV = np.array([(0.85, 0.85, 0.85), (0.85, 0.82, 0.1), (0.1, 0.8, 0.82), (0.12, 0.78, 0.16), (0.8, 0.12, 0.78), (0.82, 0.12, 0.12), (0.12, 0.16, 0.85)])
PLASTIC, LABEL = (0.16, 0.155, 0.2), (0.93, 0.9, 0.82)


def rand(i, j, seed=0.0):
    """Powtarzalna liczba 0-1 dla komorki siatki."""
    return np.abs(np.sin(i * 12.9898 + j * 78.233 + seed * 37.719) * 43758.5453) % 1


def moved(d, px): return np.roll(d, int(round(px)), 1)


def halo(l, d, color, size, power): l.add(color, clip(1 - np.maximum(d, 0) / size) ** 2 * power)


def split(l, inside, d, off, a=MAGENTA, b=CYAN, core=WHITE):
    """Rozjechane kanaly koloru: d to gotowy ksztalt, off przesuniecie w pikselach plotna."""
    l.add(b, inside(moved(d, -off)) * 0.92); l.add(a, inside(moved(d, off)) * 0.92)
    l.add(core, inside(np.maximum(d, np.maximum(moved(d, -off), moved(d, off)))) if core is WHITE else inside(d))


def warning(u, v, k):
    """Trojkat z wykrzyknikiem, k = promien okregu wpisanego."""
    return np.maximum(np.abs(u) * 0.866 - v * 0.5, v) - k, union(seg(u, v, 0, -0.95 * k, 0, 0.05 * k) - 0.17 * k, disc(u, v, 0, 0.58 * k, 0.2 * k))


def reel(u, v, k):
    """Szpula kasety: krazek i szesc zebow w otworze."""
    r, t = np.hypot(u, v), np.arctan2(v, u)
    hole = r - 2.5 * k
    teeth = np.maximum(np.maximum(1.5 * k - r, r - 2.7 * k), np.abs((t / (np.pi / 3)) % 1 - 0.5) * r * np.pi / 3 - 0.42 * k)
    return r - 4.4 * k, np.maximum(hole, -teeth)


def telly(u, v, k):
    """Stary telewizor: obudowa, ekran, antena."""
    return box(u, v, -4.6 * k, -3 * k, 4.6 * k, 4.2 * k, 1.1 * k), box(u, v, -3.6 * k, -2.1 * k, 3.6 * k, 3.3 * k, 0.9 * k), union(seg(u, v, 0, -3 * k, -2.8 * k, -6 * k), seg(u, v, 0, -3 * k, 2.8 * k, -6 * k)) - 0.3 * k


def bars_of(t): return TV[clip(np.floor(t * 7), 0, 6).astype(int)]


def set_tv(l, solid, inside, u, v, k, seed):
    body, screen, horns = telly(u, v, k)
    l.add((0.75, 0.77, 0.82), inside(horns)); solid(l, body, (0.3, 0.29, 0.34))
    l.add(BLACK, inside(screen - 0.25 * k)); l.add(bars_of((u / k + 3.6) / 7.2) * (0.7 + 0.45 * rand(np.floor(u / k * 2.2), np.floor(v / k * 2.2), seed))[..., None], inside(screen))


# ---------------------------------------------------------------------------
# Poziome: uklad 120 x 12
# ---------------------------------------------------------------------------
def bars():
    X, Y, T, inside, solid, noise = D.X, D.Y, D.T, D.inside, D.solid, D.noise
    unit = D.S * 208 / 120                                              # piksele na jednostke
    make = lambda key, *args, **k: D.make(key, *args, **{"back": 0.03, "gloss": 0.14, "rim": 0.1, **k})
    base = D.box(0.9, 0.9, 119.1, 11.1, 0.4)
    ring = lambda m, r=0.4: D.box(-m, -m, 120 + m, 12 + m, r)
    twin = lambda d: np.minimum(d, d[:, ::-1])
    soft = clip(0.52 + 0.48 * (1 - T))
    row, cell = np.floor(Y / 1.5), np.floor(X / 1.5)

    # blad krytyczny
    tri, bang = [twin(d) for d in warning(X + 6.6, Y - 7.4, 3)]
    hole = rand(np.floor(X / 5.5), np.where(Y < 6, 1, 2)) > 0.8
    line = np.where((tri > 0.6) & ~(hole & (np.abs(X - 60) < 58)), np.abs(ring(1.3)) - 0.42, 99)
    chips = union(*[box(X, Y, x, y, x + w, y + 0.9) for x, y, w in ((8, -3.6, 11), (21, -3.6, 3), (92, -4.4, 14), (12, 14.8, 5), (70, 15.2, 16), (89, 15.2, 3), (100, 14.4, 7))])
    make("critical", union(ring(1.8), tri - 0.5, chips - 0.4), base, clip(soft * (0.84 + 0.16 * (rand(row, 3) > 0.35))), trim=lambda l: (split(l, inside, line, 0.55 * unit, RED, CYAN, (1, 0.3, 0.3)), split(l, inside, chips, 0.6 * unit, RED, CYAN, (1, 0.45, 0.4)), split(l, inside, tri, 0.7 * unit, RED, CYAN, (0.09, 0.01, 0.02)), l.add(RED, inside(np.abs(tri + 0.3) - 0.42)), l.add((1, 0.92, 0.88), inside(bang))),
         glow=lambda l: (halo(l, line, RED, 2.2, 0.55), halo(l, np.abs(tri), RED, 2.6, 0.7), halo(l, chips, CYAN, 1.4, 0.5)))

    # rozpad danych: im dalej od paska, tym mniej pikseli
    g = 1.75
    i, j = np.floor(X / g), np.floor(Y / g)
    cx, cy = (i + 0.5) * g, (j + 0.5) * g
    away = np.hypot(np.maximum(np.maximum(-cx, cx - 120), 0), np.maximum(np.maximum(-cy, cy - 12), 0) * 1.9)
    pick = (rand(i, j, 1) > 0.12 + away / 15.5) & (away > 0) & (away < 13.2) & (np.maximum(-cy, cy - 12) < 5.6)
    gap = np.maximum(np.abs(X - cx), np.abs(Y - cy)) - g / 2 + 0.12
    dust = np.where(pick, gap, 1.5)
    tint = PIXELS[(rand(i, j, 2) * 7).astype(int)] * (0.5 + 0.5 * rand(i, j, 3))[..., None]
    make("datamosh", np.minimum(ring(1), np.where(pick, -0.5, 9)), base, clip(soft * (0.78 + 0.3 * rand(np.floor(X / 3.5), np.floor(Y / 3.5), 4))), spread=3, trim=lambda l: (l.add(tint, inside(dust)), l.add((0.95, 0.97, 1), inside(np.abs(base - 0.5) - 0.28) * 0.75)),
         glow=lambda l: l.add(tint, inside(dust) * (rand(i, j, 5) > 0.45) * 0.85))

    # kaseta VHS: szpule na koncach, zaklocenia tasmy, REC
    disc_, eye = [twin(d) for d in reel(X + 6.6, Y - 6, 1.4)]
    shell = union(D.box(-13.2, -1.8, 133.2, 13.8, 2.2))
    tape = np.maximum(np.abs(((Y + 40) % 1.3) - 0.65) - 0.3, np.where(((Y < -2.2) & (Y > -5)) | ((Y > 14.2) & (Y < 17)), 0, 9) - 0.01 + np.where(rand(np.floor(X / 6 + rand(np.floor(Y / 1.3), 7) * 5), np.floor(Y / 1.3), 6) > 0.62, 0, 9))
    rec = disc(X, Y, 5, -3.6, 1.1)
    make("vhs", union(shell, np.where(tape < 1, 0.2, 9), rec - 0.5), base, clip(soft * (0.8 + 0.2 * (rand(np.floor(Y / 1.1), 8) > 0.3)) * (0.94 + 0.12 * noise(40, 4, 1101))), spread=4, frame=(np.asarray(PLASTIC), 0.35, 1.7), trim=lambda l: (split(l, inside, tape, 0.6 * unit), solid(l, disc_, LABEL, 0.5, 1.1), l.add((0.05, 0.05, 0.07), inside(eye)), split(l, inside, np.abs(ring(1)) - 0.24, 0.5 * unit), l.add(RED, inside(rec))),
         glow=lambda l: (halo(l, rec, RED, 2.4, 0.9), halo(l, np.abs(ring(1)), MAGENTA, 1.8, 0.35), l.add(CYAN, inside(moved(tape, -0.6 * unit)) * 0.5), l.add(MAGENTA, inside(moved(tape, 0.6 * unit)) * 0.5)))

    # pociety obraz: cala rama w paskach przesunietych w bok
    band = np.floor((Y + 9) / 2.05)
    jump = (rand(band, 9) - 0.5) * 8 * (rand(band, 10) > 0.3)
    col = np.floor(X / 9.5)
    drop = (rand(col, 11) - 0.5) * 4.4 * (rand(col, 12) > 0.45) * (np.abs(X - 60) < 55)
    U, H = np.abs(X + jump - 60) - 60, np.abs(Y + drop - 6) - 6
    slab = np.maximum(np.maximum(U - 4.4, H - 2.7), (U + H - 4.4) * 0.72)
    cut = np.maximum(np.maximum(slab, -base), 0.18 - np.abs((Y + 9) % 2.05))
    hue = clip(X / 120)[..., None] * np.asarray(MAGENTA) + (1 - clip(X / 120))[..., None] * np.asarray(CYAN)
    make("sliced", union(slab, ring(0.6)), base, clip(soft * (0.72 + 0.28 * rand(band, 13))), trim=lambda l: (l.add(CYAN, inside(np.maximum(moved(cut, -1.1 * unit), -base)) * 0.9), l.add(MAGENTA, inside(np.maximum(moved(cut, 1.1 * unit), -base)) * 0.9), l.add((0.07, 0.06, 0.12), inside(cut + 0.1)), l.add(hue * 0.5 + 0.5, inside(np.maximum(np.abs(slab + 0.5) - 0.34, cut)))),
         glow=lambda l: (l.add(CYAN, inside(np.maximum(moved(cut, -1.1 * unit), -base)) * 0.55), l.add(MAGENTA, inside(np.maximum(moved(cut, 1.1 * unit), -base)) * 0.55), halo(l, np.maximum(np.abs(slab + 0.4), cut), hue, 2, 0.5)))

    # brak sygnalu: pasy kontrolne i snieg
    rim = np.maximum(ring(3.4, 1), -base)
    snow = rand(np.floor(X * 1.3), np.floor(Y * 1.3), 14)
    front = [(X + 7.6, 1), (127.6 - X, 1)]
    sets = [telly(u, Y - 5.6, 1.32) for u, _ in front]
    screens = np.minimum(*[s[1] for s in sets])
    make("nosignal", union(ring(3.4, 1), *[s[0] for s in sets], *[s[2] for s in sets]), base, clip(soft * (0.8 + 0.26 * snow)), trim=lambda l: (l.add(bars_of(X / 120) * (0.55 + 0.6 * snow)[..., None], inside(rim)), l.add(BLACK, inside(np.abs(rim) - 0.2) * 0.7), [set_tv(l, solid, inside, u, Y - 5.6, 1.32, 15) for u, _ in front]),
         glow=lambda l: (l.add(bars_of(X / 120), inside(rim) * (snow > 0.6) * 0.45), l.add((0.8, 0.9, 1), inside(screens) * (0.2 + 0.4 * snow))))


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
    outer = np.maximum(np.maximum(-q - 2.6, q - T - 2.6), end - 2.6)
    edge = np.maximum(np.maximum(-q - 1.5, q - T - 1.5), np.abs(a) - L)
    rail = np.where(np.abs(a) < L + 1.6, np.abs(edge), 99)
    keep = lambda d: np.maximum(d, -inner)
    make = lambda key, outer_, light, trim, glow: B.make(c, key, outer_, inner, q / T, light, trim, None, 0.03, 0.2, glow=glow)

    signs = [warning(q + 8.6, a - y - 1.5, k) for y, k in ((0, 5), (-L * 0.62, 3.4), (L * 0.62, 3.4))]
    tri, bang = [union(*[s[i] for s in signs]) for i in (0, 1)]
    hole = rand(np.floor(a / 11), np.where(q < T / 2, 1, 2), 21) > 0.82
    line = np.where((tri > 1.4) & ~hole, rail - 0.9, 99)
    chips = union(*[box(q, a, -q0 - 2, y, -q0, y + h) for q0, y, h in ((5, -L + 9, 20), (5, -L * 0.62 + 16, 14), (7, -L * 0.62 + 34, 6), (5, 17, 24), (8, 13, 7), (5, L * 0.62 + 13, 18))])
    make("sidecritical", union(outer, tri - 1, chips - 0.8), clip(ramp(q / T) * (0.84 + 0.16 * (rand(np.floor(a / 3), 3) > 0.35))), lambda l: (split(l, inside, line, 1.1 * unit, RED, CYAN, (1, 0.3, 0.3)), split(l, inside, chips, 1.1 * unit, RED, CYAN, (1, 0.45, 0.4)), split(l, inside, tri, 1.4 * unit, RED, CYAN, (0.09, 0.01, 0.02)), l.add(RED, inside(np.abs(tri + 0.6) - 0.9)), l.add((1, 0.92, 0.88), inside(bang))),
         lambda l: (halo(l, line, RED, 5.5, 0.5), halo(l, np.abs(tri), RED, 6, 0.7), halo(l, chips, CYAN, 4, 0.45)))

    g = 3.7
    i, j = np.floor(q / g), np.floor(a / g)
    cq, ca = (i + 0.5) * g, (j + 0.5) * g
    away = np.where(cq < 0, -cq, np.where(cq > T, (cq - T) * 2.4, 0))
    pick = (away > 0) & (rand(i, j, 22) > 0.05 + away / 21) & (away < 19) & (np.abs(ca) < L)
    dust = np.maximum(np.where(pick, np.maximum(np.abs(q - cq), np.abs(a - ca)) - g / 2 + 0.25, 3), flat)
    tint = PIXELS[(rand(i, j, 23) * 7).astype(int)] * (0.5 + 0.5 * rand(i, j, 24))[..., None]
    make("sidedatamosh", union(np.maximum(outer + 1.4, -99), np.maximum(np.where(pick, -1, 20), flat)), clip(ramp(q / T) * (0.8 + 0.28 * rand(np.floor(q / 5.5), np.floor(a / 7), 25))), lambda l: (l.add(tint, inside(dust)), l.add((0.95, 0.97, 1), inside(np.abs(inner - 0.6) - 0.5) * 0.75)),
         lambda l: l.add(tint, inside(dust) * (rand(i, j, 26) > 0.45) * 0.85))

    spots = [(-7, y, k) for y, k in ((0, 2.1), (-L * 0.62, 1.55), (L * 0.62, 1.55))]
    wheels = [reel(q - x, a - y, k) for x, y, k in spots]
    disc_, eye = [union(*[w[n] for w in wheels]) for n in (0, 1)]
    shell = np.maximum(np.maximum(-q - 6.4, q - T - 2.6), np.maximum(np.abs(a) - L - 2, flat))
    lane = np.floor(q / 2.1)
    tape = np.where((q < -7.4) & (q > -14) & (rand(np.floor(a / 13 + rand(lane, 27) * 5), lane, 28) > 0.55) & (np.abs(a) < L - 5) & (disc_ > 2), np.abs((q % 2.1) - 1.05) - 0.55, 3)
    make("sidevhs", union(shell, disc_ - 1, np.where(tape < 1, -0.3, 20)), clip(ramp(q / T) * (0.8 + 0.2 * (rand(np.floor(a / 2.6), 29) > 0.3))), lambda l: (solid(l, keep(shell), PLASTIC, 0.4, 1.7), l.add(CYAN, inside(tape + 0.1) * (rand(lane, np.floor(a / 9), 30) > 0.5)), l.add(MAGENTA, inside(tape + 0.1) * (rand(lane, np.floor(a / 9), 30) <= 0.5)), split(l, inside, rail - 0.55, 0.9 * unit), solid(l, disc_, LABEL, 0.5, 1.1), l.add((0.05, 0.05, 0.07), inside(eye))),
         lambda l: (halo(l, rail, MAGENTA, 5, 0.4), l.add(CYAN, inside(tape + 0.1) * 0.5), halo(l, np.abs(disc_), CYAN, 4, 0.35)))

    band = np.floor((a + 300) / 7.6)
    jump = (rand(band, 31) - 0.5) * 11 * (rand(band, 32) > 0.3)
    q2 = q + jump
    slab = np.maximum(np.maximum(-q2 - 6.5, q2 - T - 4.2), np.maximum(np.abs(a) - L - 1.4, flat))
    cut = np.maximum(keep(slab), 0.55 - np.abs((a + 300) % 7.6))
    t = clip((a + L) / (2 * L))[..., None]
    hue = t * np.asarray(MAGENTA) + (1 - t) * np.asarray(CYAN)
    make("sidesliced", union(slab, outer + 1.4), clip(ramp(q / T) * (0.74 + 0.26 * rand(band, 33))), lambda l: (l.add(CYAN, inside(keep(moved(cut, -2 * unit))) * 0.9), l.add(MAGENTA, inside(keep(moved(cut, 2 * unit))) * 0.9), l.add((0.07, 0.06, 0.12), inside(cut + 0.2)), l.add(hue * 0.5 + 0.5, inside(np.maximum(np.abs(slab + 1.2) - 0.8, cut)))),
         lambda l: (l.add(CYAN, inside(keep(moved(cut, -2 * unit))) * 0.55), l.add(MAGENTA, inside(keep(moved(cut, 2 * unit))) * 0.55), halo(l, np.maximum(np.abs(slab + 1), cut), hue, 5, 0.45)))

    rim = keep(np.maximum(np.maximum(-q - 6, q - T - 3), np.maximum(np.abs(a) - L - 2, flat)))
    snow = rand(np.floor(q / 1.7), np.floor(a / 1.7), 34)
    sets = [(q + 8, a - y, k) for y, k in ((3, 1.95), (-L * 0.62, 1.35), (L * 0.62, 1.35))]
    parts = [telly(*s) for s in sets]
    screens = union(*[p[1] for p in parts])
    make("sidenosignal", union(np.maximum(rim, -99), inner, *[p[0] for p in parts], *[p[2] for p in parts]), clip(ramp(q / T) * (0.82 + 0.24 * snow)), lambda l: (l.add(bars_of((a + L) / (2 * L)) * (0.55 + 0.6 * snow)[..., None], inside(rim)), l.add(BLACK, inside(np.abs(rim) - 0.5) * 0.7), [set_tv(l, solid, inside, *s, 35) for s in sets]),
         lambda l: (l.add(bars_of((a + L) / (2 * L)), inside(rim) * (snow > 0.6) * 0.45), l.add((0.8, 0.9, 1), inside(screens) * (0.2 + 0.4 * snow))))


# ---------------------------------------------------------------------------
# Kule
# ---------------------------------------------------------------------------
def orbs():
    o = Orb()
    c, X, Y, R, ang, ball, spin, inside = o.c, o.X, o.Y, o.R, o.ang, o.ball, o.spin, B.inside
    unit = X.shape[1] / (X.max() - X.min())
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    shell = lambda key, outer, light, trim, glow: B.shell(c, key, outer, light, trim, None, glow=glow)
    rim = np.abs(R - 66)
    turn = lambda n: ((ang + np.pi) / (2 * np.pi) * n)

    signs = [warning(u - 64, v + 5, k) for (u, v), k in ((spin(0), 5), (spin(120), 3.7), (spin(240), 3.7))]
    tri, bang = [union(*[s[i] for s in signs]) for i in (0, 1)]
    line = np.where((tri > 1.4) & (rand(np.floor(turn(40)), 41) < 0.84), rim - 1, 99)
    chips = np.where((tri > 3) & (rand(np.floor(turn(26)), 42) > 0.5), np.abs(R - 71.6 - 2.4 * (rand(np.floor(turn(26)), 43) > 0.6)) - 1, 99)
    shell("orbcritical", union(R - 68, tri - 1, np.where(chips < 1, chips - 0.8, 20)), clip(ball * (0.88 + 0.12 * (rand(np.floor(Y / 3.4), 44) > 0.35))), lambda l: (split(l, inside, line, 1.2 * unit, RED, CYAN, (1, 0.3, 0.3)), split(l, inside, chips, 1.2 * unit, RED, CYAN, (1, 0.45, 0.4)), split(l, inside, tri, 1.5 * unit, RED, CYAN, (0.09, 0.01, 0.02)), l.add(RED, inside(np.abs(tri + 0.6) - 0.9)), l.add((1, 0.92, 0.88), inside(bang))),
          lambda l: (halo(l, line, RED, 7, 0.5), halo(l, np.abs(tri), RED, 6, 0.7), halo(l, chips, CYAN, 4, 0.4)))

    g = 3.6
    i, j = np.floor((X - 64) / g + 0.5), np.floor((Y - 64) / g + 0.5)
    far = np.hypot(i, j) * g
    pick = (far > 63.4) & (far < 79) & (np.maximum(np.abs(i), np.abs(j)) * g < 77) & (rand(i, j, 45) > (far - 64) / 16.5)
    dust = np.where(pick, np.maximum(np.maximum(np.abs(X - 64 - i * g), np.abs(Y - 64 - j * g)) - g / 2 + 0.25, 62.6 - R), 3)
    tint = PIXELS[(rand(i, j, 46) * 7).astype(int)] * (0.5 + 0.5 * rand(i, j, 47))[..., None]
    shell("orbdatamosh", np.minimum(R - 65, np.where(pick, -1, 20)), clip(ball * (0.82 + 0.26 * rand(np.floor(X / 7.2), np.floor(Y / 7.2), 48))), lambda l: (l.add(tint, inside(dust)), l.add((0.95, 0.97, 1), inside(np.abs(R - 64) - 0.5) * 0.7)), lambda l: l.add(tint, inside(dust) * (rand(i, j, 49) > 0.45) * 0.85))

    # cala oprawa to szpula kasety, w poprzek zaklocenia tasmy
    cogs = np.maximum(np.maximum(69 - R, R - 74.5), np.abs(turn(12) % 1 - 0.5) * 2 * np.pi * 72 / 12 - 4.6)
    lane = np.floor(Y / 2.6)
    tape = np.where((R > 77) & (np.abs(X - 64) < 79) & (rand(lane, np.where(X < 64, 1, 2), 50) > 0.6) & (np.abs(X - 64) - 66 < 14 * rand(lane, 51)), np.abs((Y % 2.6) - 1.3) - 0.7, 3)
    shell("orbvhs", union(R - 76, np.where(tape < 1, -0.4, 20)), clip(ball * (0.84 + 0.16 * (rand(np.floor(Y / 2.8), 52) > 0.3))), lambda l: (solid(l, np.maximum(R - 76, 64 - R), LABEL, 0.45, 1.1), l.add((0.06, 0.06, 0.08), inside(cogs)), split(l, inside, rim - 0.8, 1.1 * unit), split(l, inside, tape, 1.2 * unit)),
          lambda l: (halo(l, rim, MAGENTA, 6, 0.4), l.add(CYAN, inside(cogs) * 0.35), l.add(CYAN, inside(moved(tape, -1.2 * unit)) * 0.5)))

    band = np.floor((Y + 50) / 7.4)
    jump = (rand(band, 53) - 0.5) * 17 * (rand(band, 54) > 0.35)
    R2 = np.hypot(X + jump - 64, Y - 64)
    cut = np.maximum(np.maximum(np.abs(R2 - 69) - 4, 59.5 - R), 0.5 - np.abs((Y + 50) % 7.4))
    t = clip(X / 128)[..., None]
    hue = t * np.asarray(MAGENTA) + (1 - t) * np.asarray(CYAN)
    shell("orbsliced", union(R - 66, np.maximum(np.abs(R2 - 69) - 4, 59.5 - R)), clip(ball * (0.74 + 0.28 * rand(band, 55))), lambda l: (l.add(CYAN, inside(moved(cut, -2.4 * unit)) * 0.9), l.add(MAGENTA, inside(moved(cut, 2.4 * unit)) * 0.9), l.add((0.07, 0.06, 0.12), inside(cut + 0.2)), l.add(hue * 0.5 + 0.5, inside(np.maximum(np.abs(np.abs(R2 - 69) - 3) - 0.8, cut)))),
          lambda l: (l.add(CYAN, inside(moved(cut, -2.4 * unit)) * 0.55), l.add(MAGENTA, inside(moved(cut, 2.4 * unit)) * 0.55), halo(l, np.maximum(np.abs(R2 - 72), cut), hue, 6, 0.4)))

    snow = rand(np.floor(X / 1.8), np.floor(Y / 1.8), 56)
    frame = np.maximum(R - 74, 64 - R)
    foot = np.maximum(box(X, Y, 34, 132, 94, 142, 3), 70 - R)
    shell("orbnosignal", union(R - 75.6, foot), clip(ball * (0.84 + 0.24 * rand(np.floor(X / 2.4), np.floor(Y / 2.4), 57))), lambda l: (solid(l, foot, (0.3, 0.29, 0.34)), solid(l, np.maximum(R - 75.6, 64 - R), (0.3, 0.29, 0.34)), l.add(bars_of((X + 10) / 148) * (0.6 + 0.55 * snow)[..., None], inside(np.maximum(R - 73, 66.4 - R)))),
          lambda l: (l.add(bars_of((X + 10) / 148), inside(np.maximum(R - 73, 66.4 - R)) * (snow > 0.55) * 0.55), l.add((0.8, 0.9, 1), inside(R - 63) * (snow > 0.8) * 0.12)))


# ---------------------------------------------------------------------------
# Czat: okno 0-208, ozdoby tylko do 72 jednostek od rogu (reszta jest rozciagana)
# ---------------------------------------------------------------------------
def chats():
    X, Y, U, V, FAR, NEAR, inside = W.X, W.Y, W.U, W.V, W.FAR, W.NEAR, B.inside
    rect, band, make = W.rect, W.band, W.make
    unit = X.shape[1] / 256
    solid = lambda l, d, color, *k: l.solid(d, color, *k)
    edge = np.abs(rect(0, 0)) - 1
    corner4 = lambda f: np.minimum.reduce([f(x, y) for x in (X, 208 - X) for y in (Y, Y - 208)])     # znak w kazdym rogu, zawsze gora do gory
    near = FAR < 66
    which = np.where(U < V, 1, 2)                                       # pionowa albo pozioma krawedz

    tri, bang = [corner4(lambda u, v: warning(u, v - 1, 7)[i]) for i in (0, 1)]
    chips = np.where(near & (FAR > 17) & (rand(np.floor(FAR / 8), which, 61) > 0.42), np.abs(NEAR + 5 + 3 * (rand(np.floor(FAR / 8), which, 62) > 0.6)) - 1, 99)
    line = np.where(tri > 1.6, edge, 99)
    make("critical", rect(), lambda l: (split(l, inside, line, 1.3 * unit, RED, CYAN, (1, 0.3, 0.3)), split(l, inside, chips, 1.3 * unit, RED, CYAN, (1, 0.45, 0.4)), split(l, inside, tri, 1.8 * unit, RED, CYAN, (0.09, 0.01, 0.02)), l.add(RED, inside(np.abs(tri + 0.8) - 1.2)), l.add((1, 0.92, 0.88), inside(bang))),
         lambda l: (halo(l, line, RED, 7, 0.5), halo(l, np.abs(tri), RED, 7, 0.7), halo(l, chips, CYAN, 4, 0.4)))

    g = 4.0
    i, j = np.floor(X / g), np.floor(Y / g)
    cx, cy = (i + 0.5) * g, (j + 0.5) * g
    cu, cv = np.minimum(cx, 208 - cx), np.minimum(cy, 208 - cy)
    out, run = np.maximum(-np.minimum(cu, cv), 0), np.maximum(cu, cv)
    pick = (np.minimum(cu, cv) < 6) & (out < 19) & (run < 66) & (rand(i, j, 63) > 0.02 + np.where(out > 0, out, 9) / 26 + np.maximum(run, 0) / 95)
    dust = np.where(pick, np.maximum(np.abs(X - cx), np.abs(Y - cy)) - g / 2 + 0.3, 4)
    tint = PIXELS[(rand(i, j, 64) * 7).astype(int)] * (0.5 + 0.5 * rand(i, j, 65))[..., None]
    make("datamosh", rect(), lambda l: (l.add(CYAN, inside(moved(edge, -1.2 * unit)) * 0.7), l.add((0.9, 0.93, 1), inside(edge)), l.add(tint, inside(dust))), lambda l: (l.add(tint, inside(dust) * (rand(i, j, 66) > 0.45) * 0.8), halo(l, edge, CYAN, 6, 0.35)), shadow=0.6, spread=10)

    wheels = [corner4(lambda u, v: reel(u, v, 2.3)[n]) for n in (0, 1)]
    lane = np.floor(NEAR / 2.6)
    tape = np.where(near & (NEAR < -6.4) & (NEAR > -14) & (FAR > 14) & (rand(np.floor(FAR / 14 + rand(lane, 67) * 4), lane, which) > 0.5), np.abs((NEAR % 2.6) - 1.3) - 0.7, 3)
    make("vhs", rect(2, 2), lambda l: (l.solid(band(rect(-5, 4), 9), PLASTIC, 0.4, 1.8, 1.3), l.add(CYAN, inside(np.abs(rect(-4, 4)) - 1.1)), l.add(MAGENTA, inside(np.abs(rect(3, 1)) - 1.3)), l.add(WHITE, inside(np.abs(rect(-0.5, 3)) - 0.7) * 0.85), split(l, inside, tape, 1.3 * unit), l.solid(wheels[0], LABEL, 0.5, 1.1, 1.2), l.add((0.05, 0.05, 0.07), inside(wheels[1]))),
         lambda l: (halo(l, np.abs(rect(-4, 4)), CYAN, 6, 0.45), halo(l, np.abs(rect(3, 1)), MAGENTA, 6, 0.5), l.add(CYAN, inside(moved(tape, -1.3 * unit)) * 0.5), l.add(MAGENTA, inside(moved(tape, 1.3 * unit)) * 0.5)), body=rect(-5, 4))

    # pociety: przesuniecia tylko przy rogach, do srodka krawedzi wracaja na miejsce
    rows = lambda t, seed: np.where(t < 66, (rand(np.floor((t + 40) / 8), seed) - 0.5) * 15 * (rand(np.floor((t + 40) / 8), seed + 0.5) > 0.3), 0)
    slab = np.minimum(np.maximum(np.abs(U + rows(V, 68)) - 3.4, -V - 3.4), np.maximum(np.abs(V + rows(U, 69) * 0.8) - 3.4, -U - 3.4))
    cut = np.maximum(slab, np.where(near, 0.6 - np.abs((FAR + 40) % 8), -9))
    flatmix = np.where((FAR < 72)[..., None], np.where((X < 104)[..., None], np.asarray(CYAN), np.asarray(MAGENTA)), np.asarray((0.62, 0.6, 1)))
    make("sliced", rect(), lambda l: (l.add(CYAN, inside(moved(cut, -2.4 * unit)) * 0.9), l.add(MAGENTA, inside(moved(cut, 2.4 * unit)) * 0.9), l.add((0.07, 0.06, 0.12), inside(cut + 0.2)), l.add(flatmix * 0.45 + 0.55, inside(np.maximum(np.abs(slab + 1) - 0.8, cut)))),
         lambda l: (l.add(CYAN, inside(moved(cut, -2.4 * unit)) * 0.5), l.add(MAGENTA, inside(moved(cut, 2.4 * unit)) * 0.5), halo(l, np.maximum(np.abs(slab + 1), cut), (0.6, 0.5, 1), 6, 0.35)), body=rect(-3))

    # brak sygnalu: kolorowe linie, przy rogach snieg, w gornych rogach telewizory
    d = rect(-8)
    rim = band(d, 13)
    snow = np.where(near, 0.55 + 0.6 * rand(np.floor(X / 2), np.floor(Y / 2), 70), 0.85)
    strips = TV[[1, 2, 4]][clip(np.floor(-d / 13 * 3), 0, 2).astype(int)]     # trzy grube, siedem zlewaloby sie w grze
    sets = [(X - 1, Y - 3), (X - 207, Y - 3)]
    screens = union(*[telly(u, v, 2.7)[1] for u, v in sets])
    body = union(d, *[telly(u, v, 2.7)[0] for u, v in sets])
    make("nosignal", rect(3), lambda l: (l.add(strips * snow[..., None], inside(rim)), l.add(BLACK, inside(np.abs(rim) - 0.5) * 0.7), [set_tv(l, solid, inside, u, v, 2.7, 71) for u, v in sets]),
         lambda l: (l.add(strips, inside(rim) * near * (snow > 0.85) * 0.5), l.add((0.8, 0.9, 1), inside(screens) * (0.15 + 0.35 * rand(np.floor(X / 2), np.floor(Y / 2), 72)))), body=body)


def draw(part): part()


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool: list(pool.map(draw, (bars, sides, orbs, chats)))
