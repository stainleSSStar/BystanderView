"""Rysuje 20 stylow indygo dla BystanderView: paski HUD i nameplate oraz ramki czatu (i lootu).

    pip install pillow numpy
    python tools/build_indygo.py [klucz ...]

Ksztalty pochodza z tools/build_pack20.py, kolory sa przemalowane na odcienie indygo.
Kazdy styl dostaje tekstury paska (key_f/b/o/s/r/g) i czatu (chat_key_b/r/g).
"""
from concurrent.futures import ProcessPoolExecutor
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import build_neonpack as N
import build_pack20 as P

OUT = TOOLS.parent / "BystanderView" / "media"
N.D.OUT = OUT
N.B.OUT = OUT
N.OUT = OUT

S, H, G = N.S, N.H, N.G
PALE = (0.86, 0.86, 1.0)

ACCENTS = [
    (0.36, 0.27, 0.95), (0.45, 0.30, 1.00), (0.30, 0.24, 0.85), (0.50, 0.35, 1.00),
    (0.33, 0.22, 0.78), (0.42, 0.34, 0.98), (0.55, 0.40, 1.00), (0.28, 0.20, 0.72),
    (0.47, 0.28, 0.92), (0.60, 0.44, 1.00), (0.38, 0.30, 0.88), (0.52, 0.36, 0.96),
    (0.26, 0.22, 0.80), (0.44, 0.26, 0.86), (0.58, 0.38, 1.00), (0.32, 0.28, 0.92),
    (0.40, 0.32, 1.00), (0.48, 0.24, 0.82), (0.35, 0.25, 0.90), (0.62, 0.48, 1.00),
]
METALS = [
    (0.075, 0.062, 0.16), (0.085, 0.070, 0.19), (0.065, 0.055, 0.14), (0.10, 0.08, 0.22),
]
MODES = ["pulse", "flicker", "run", "spark", "glitch", "strobe",
         "pulse", "run", "flicker", "spark"]

# nasz klucz: (motyw z build_pack20, nazwa, tryb swiatla, lit)
STYLES = [
    ("indarc", "neonarc", "Indygo: Luk", "pulse", 0),
    ("inddots", "neondots", "Indygo: Gwiezdny pyl", "flicker", 0),
    ("indchev", "neonchev", "Indygo: Szewrony", "run", 0),
    ("indnova", "neonnova", "Indygo: Nova", "spark", 1),
    ("indorbit", "neonorbit", "Indygo: Orbita", "pulse", 0),
    ("indtri", "neontri", "Indygo: Trojkaty", "run", 0),
    ("indribbon", "neonribbon", "Indygo: Wstega", "run", 1),
    ("indcrystal", "neoncrystal", "Indygo: Krysztal", "flicker", 0),
    ("indtower", "neontower", "Indygo: Wieza", "glitch", 0),
    ("indcomet", "neoncomet", "Indygo: Kometa", "spark", 1),
    ("indcode", "cybercode", "Indygo: Kod", "pulse", 0),
    ("indgrid", "cybergrid", "Indygo: Siatka", "run", 0),
    ("indtrace", "cybertrace", "Indygo: Sciezka", "run", 1),
    ("indchip", "cyberchip", "Indygo: Uklad", "pulse", 0),
    ("indlaser", "cyberlaser", "Indygo: Laser", "strobe", 0),
    ("indhex", "cyberhex", "Indygo: Szesciokat", "glitch", 0),
    ("indarrow", "cyberarrow", "Indygo: Strzalka", "run", 1),
    ("indcross", "cybercross", "Indygo: Krzyz", "spark", 0),
    ("inddata", "cyberdata", "Indygo: Dane", "glitch", 0),
    ("indpulse", "cyberpulse", "Indygo: Puls", "flicker", 1),
]


def recolor(fn, accent, metal):
    def wrap(*a):
        out = []
        for kind, d, col in fn(*a):
            if kind == S:
                out.append((S, d, metal))
            elif kind == G:
                out.append((G, d, PALE))
            else:
                out.append((H, d, accent))
        return out
    return wrap


for i, (key, src, name, mode, lit) in enumerate(STYLES):
    orn, rail, _col = P.MOTIFS[src]
    accent, metal = ACCENTS[i], METALS[i % len(METALS)]
    N.MOTIFS[key] = (recolor(orn, accent, metal), recolor(rail, accent, metal), metal, accent,
                     (0,), (0, 180), 1.3, 1.0, 1.6)
    N.INFO[key] = (name, mode, lit, accent, accent, accent)


def draw(job):
    N.D.OUT = OUT
    N.B.OUT = OUT
    N.OUT = OUT
    fn, key = job
    fn(key)


def main():
    keys = sys.argv[1:] or [s[0] for s in STYLES]
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(fn, k) for k in keys for fn in (N.bar, N.chat)]
    with ProcessPoolExecutor(min(6, len(jobs))) as pool:
        list(pool.map(draw, jobs))
    print("gotowe:", len(keys), "stylow indygo (paski + czat)")


if __name__ == "__main__":
    main()
