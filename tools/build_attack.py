"""Rysuje attack.tga: trzy slady pazurow, znak przy potworze, ktory bije gracza. Jasny, bo kolor nadaje gra.

    python tools/build_attack.py
"""
import numpy as np

import build_beast as A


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


if __name__ == "__main__": main()
