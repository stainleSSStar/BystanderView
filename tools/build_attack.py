"""Rysuje znaki przy potworze, ktory bije gracza. Jasne, bo kolor nadaje gra.

    attack.tga   trzy slady pazurow
    aura.tga     miekka poswiata wokol nameplate'a: 8 pol jak w kazdym edgeFile (lewo, prawo, gora, dol, rogi)

    python tools/build_attack.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

import build_beast as A


def aura(n=64):
    """Najjasniejsza przy pasku, gasnie na zewnatrz. Rog to cwiartka kola, wiec poswiata jest zaokraglona."""
    way = (np.arange(n) + 0.5) / n                              # 0 = na zewnatrz, 1 = przy pasku
    fade = lambda d: np.clip((1 - d) / 0.62, 0, 1) ** 1.5         # przy pasku pelna, potem miekko do zera
    side = np.tile(fade(1 - way), (n, 1))
    x, y = np.meshgrid(1 - way, 1 - way)
    corner = fade(np.hypot(x, y))
    cells = [side, side[:, ::-1], side, side[:, ::-1], corner, corner[:, ::-1], corner[::-1], corner[::-1, ::-1]]
    out = np.full((n, 8 * n, 4), 255, "uint8")
    out[..., 3] = np.hstack(cells) * 255 + 0.5
    Image.fromarray(out, "RGBA").save(Path(__file__).resolve().parent.parent / "BystanderView" / "media" / "aura.tga")


def main():
    p = A.Paint()
    claws = [A.horn(pts, 15, 1.5)[0] for pts in (
        [(36, 5), (27, 34), (19, 60), (6, 84)], [(64, 3), (54, 36), (44, 68), (28, 97)], [(94, 9), (84, 40), (73, 68), (56, 93)])]
    whole = np.maximum.reduce(claws)
    p.add((0, 0, 0), A.clip(A.blur(whole, 3.2) * 1.5) * 0.85)                   # ciemna obwodka, zeby bylo widac na kazdym tle
    p.add((0, 0, 0), A.clip(A.blur(whole, 1.4) * 5))
    for m in claws:
        deep = A.blur(m, 2.2)
        p.add(np.repeat((0.5 + 0.5 * A.clip(deep * 1.5 - 0.35))[..., None], 3, 2), m)
    p.write("attack")
    aura()


if __name__ == "__main__": main()
