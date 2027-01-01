"""Piec zaokraglonych motywow pryzmatycznych: paski, luki, kule i czat.

python tools/build_prism.py [prismaurora prismorbit prismwave prismlotus prismpearl]
Wymaga Pillow i numpy. Na koncu odtwarza tez atlasy poswiaty nowych stylow.
"""
from concurrent.futures import ProcessPoolExecutor
import sys

import numpy as np

import build_chat as chat_canvas
import build_deep as bars
import build_side as sides
from build_forge import Orb
from build_glow import draw as draw_halo, styles
from build_neonpack import PRISM, ellip, ringd, tube

MOTIFS = ("prismaurora", "prismorbit", "prismwave", "prismlotus", "prismpearl")
METAL = (0.055, 0.045, 0.105)
PEARL = (0.84, 0.93, 1.0)
clip, union = sides.clip, sides.union


def spectrum(position):
    position = np.asarray(position) % 1 * len(PRISM)
    index = np.floor(position).astype(int)
    blend = (position - index)[..., None]
    colors = np.asarray(PRISM)
    return colors[index % len(PRISM)] * (1 - blend) + colors[(index + 1) % len(PRISM)] * blend


def ornament(key, horizontal, vertical):
    if key == "prismaurora":
        parts = []
        for index in range(3):
            ribbon = ellip(horizontal, vertical, 0, (index - 1) * 1.55, 6.1 - index * 0.6, 2.8, 0.28, 0.35)
            parts.append((ribbon, spectrum(horizontal / 26 + index * 0.17)))
        return parts
    if key == "prismorbit":
        return [(ellip(horizontal, vertical, 0, 0, 6, 2.8, 0.3, angle), spectrum(vertical / 28 + index * 0.22))
                for index, angle in enumerate((-0.72, 0.72))] + [(sides.disc(horizontal, vertical, 0, 0, 1.25), PEARL)]
    if key == "prismwave":
        parts = []
        for index in range(2):
            points = np.linspace(-6, 6, 25)
            wave = 2.5 * np.sin(points / 2.8 + index * np.pi)
            shape = union(*[sides.seg(horizontal, vertical, start, wave[offset], end, wave[offset + 1], 0.34)
                            for offset, (start, end) in enumerate(zip(points, points[1:]))])
            parts.append((shape, spectrum(horizontal / 25 + index * 0.4)))
        return parts
    if key == "prismlotus":
        parts = []
        for index, angle in enumerate((-0.9, -0.45, 0, 0.45, 0.9)):
            rotated_x = horizontal * np.cos(angle) + vertical * np.sin(angle)
            rotated_y = -horizontal * np.sin(angle) + vertical * np.cos(angle)
            petal = ellip(rotated_x, rotated_y, 0, -2.0, 1.7, 4.1, 0.28)
            parts.append((petal, spectrum(vertical / 40 + index * 0.12)))
        return parts + [(sides.disc(horizontal, vertical, 0, 1.6, 1), PEARL)]
    return [(ringd(horizontal, vertical, center_x, center_y, radius, 0.32), spectrum(horizontal / 30 + index * 0.19))
            for index, (center_x, center_y, radius) in enumerate(((-2.2, 0, 3.8), (2.7, -2.1, 2.6), (2.7, 3.2, 1.6)))]


def rail(key, along, outward, period=32):
    phase = along * 2 * np.pi / period
    if key == "prismaurora":
        return [(np.abs(outward - offset - 0.7 * np.sin(phase + index)) - 0.25, spectrum(along / 100 + index * 0.18))
                for index, offset in enumerate((-0.8, 0.8))]
    if key == "prismorbit":
        local = (along + period / 2) % period - period / 2
        return [(ellip(local, outward, 0, 0, 4.5, 1.75, 0.23), spectrum(along / 110)),
                (np.abs(outward) - 0.16, spectrum(along / 100 + 0.3))]
    if key == "prismwave":
        return [(np.abs(outward - 1.3 * np.sin(phase + offset)) - 0.25, spectrum(along / 105 + index * 0.32))
                for index, offset in enumerate((0, np.pi))]
    if key == "prismlotus":
        local = (along + period / 2) % period - period / 2
        return [(ellip(local, outward, -1.6, 0, 2.8, 1.35, 0.22, -0.35), spectrum(along / 100)),
                (ellip(local, outward, 1.6, 0, 2.8, 1.35, 0.22, 0.35), spectrum(along / 100 + 0.22))]
    local = (along + period / 2) % period - period / 2
    return [(ringd(local, outward, -2, 0, 1.6, 0.24), spectrum(along / 100)),
            (sides.disc(local, outward, 2.3, 0, 0.65), PEARL)]


def layers(base, parts, inside, core, spread):
    def trim(layer):
        layer.add(METAL, inside(base))
        for shape, color in parts:
            tube(layer, inside, shape, color, core, spread, 0.34)

    def glow(layer):
        for shape, color in parts:
            layer.add(color, clip(1 - np.maximum(shape, 0) / (spread * 1.3)) ** 2 * 0.3)

    return trim, glow


def bar(key):
    horizontal, vertical = bars.X, bars.Y
    inner = bars.box(1, 1, 119, 11, 5)
    outer = bars.box(-1.3, -1.3, 121.3, 13.3, 7.3)
    rim = np.maximum(outer, -inner)
    line = np.abs(bars.box(-0.2, -0.2, 120.2, 12.2, 6.2)) - 0.12
    fold = np.minimum(horizontal, 120 - horizontal)
    end_parts = ornament(key, (fold - 1.8) * 0.85, vertical - 6)
    side_parts = rail(key, horizontal - 60, np.where(vertical < 6, -vertical - 1.6, vertical - 13.6))
    parts = [(line, spectrum(horizontal / 140 + vertical / 100))]
    parts += [(np.maximum(shape, 11 - fold), color) for shape, color in side_parts]
    parts += [(np.maximum(shape, -inner - 0.25), color) for shape, color in end_parts]
    trim, glow = layers(rim, parts, bars.inside, 0.28, 1.8)
    silhouette = union(outer, *[shape - 0.65 for shape, _ in parts])
    bars.make(key, silhouette, inner, clip(0.94 - bars.T * 0.33), back=0.035, gloss=0.25, rim=0.15, trim=trim, glow=glow)


def side(key):
    canvas = sides.Canvas(256, 512, 128, 256, 2)
    across, along, length = canvas.arc(43, 13)
    inner = sides.seg(across, along, 5.2, -length + 8, 5.2, length - 8, 5.2)
    outer = inner - 2.4
    rim = np.maximum(outer, -inner)
    line = np.abs(inner - 0.9) - 0.3
    parts = [(line, spectrum(along / 300 + 0.1))]
    ornaments = (0,) if key in ("prismorbit", "prismlotus") else (-0.5, 0.5)
    clearance = np.minimum.reduce([np.abs(along - spot * length) for spot in ornaments])
    rail_bounds = sides.seg(across, along, -2.3, -length + 14, -2.3, length - 14, 3.8)
    parts += [(np.maximum.reduce((shape, 11 - clearance, rail_bounds)), color)
              for shape, color in rail(key, along, -across - 2.3, 44)]
    for spot in ornaments:
        parts += [(np.maximum(shape, -inner - 0.5), color)
                  for shape, color in ornament(key, (across + 1.6) / 1.45, (along - spot * length) / 1.45)]
    trim, glow = layers(rim, parts, sides.inside, 0.6, 3.2)
    silhouette = union(outer, *[shape - 1 for shape, _ in parts])
    sides.make(canvas, "side" + key, silhouette, inner, across / 10.4,
               sides.ramp(across / 10.4), trim, back=0.03, gloss=0.28, glow=glow)


def orb(key):
    orb_canvas = Orb()
    radius = orb_canvas.R
    rim = np.maximum(radius - 68, 63.8 - radius)
    line = np.abs(radius - 65.9) - 0.3
    along = orb_canvas.ang * 66
    parts = [(line, spectrum(orb_canvas.ang / (2 * np.pi)))]
    parts += rail(key, along, radius - 70, 2 * np.pi * 66 / 12)
    for angle in (0, 180):
        local_x, local_y = orb_canvas.spin(angle)
        parts += [(np.maximum(shape, 63.5 - radius), color)
                  for shape, color in ornament(key, (local_y + 1) / 1.4, (local_x - 64) / 1.4)]
    trim, glow = layers(rim, parts, sides.inside, 0.55, 3.0)
    sides.shell(orb_canvas.c, "orb" + key, union(radius - 68, *[shape - 0.9 for shape, _ in parts]),
                orb_canvas.ball, trim, None, glow=glow)


def chat(key):
    horizontal, vertical = chat_canvas.X, chat_canvas.Y
    inner = chat_canvas.rect(1.2, 29)
    outer = chat_canvas.rect(-3.3, 33.5)
    rim = np.maximum(outer, -inner)
    line = np.abs(chat_canvas.rect(-0.6, 30.8)) - 0.35
    parts = [(line, spectrum((horizontal + vertical) / 390))]
    corner_x = (chat_canvas.U + chat_canvas.V - 24) / np.sqrt(2)
    corner_y = (chat_canvas.U - chat_canvas.V) / np.sqrt(2)
    parts += [(np.maximum(shape, -chat_canvas.rect(5, 27)), color)
              for shape, color in ornament(key, corner_x / 1.7, corner_y / 1.7)]
    distance_from_corner = np.maximum(chat_canvas.U, chat_canvas.V)
    parts += [(np.maximum(shape, np.maximum(24 - distance_from_corner, distance_from_corner - 66)), color)
              for shape, color in rail(key, distance_from_corner - 44, -np.minimum(chat_canvas.U, chat_canvas.V) - 3.5, 28)]
    trim, glow = layers(rim, parts, sides.inside, 0.75, 3.7)
    chat_canvas.make(key, inner, trim, glow, shadow=0.55, body=union(outer, *[shape - 1 for shape, _ in parts]))


def draw(job):
    renderer, key = job
    renderer(key)


def build(keys):
    with ProcessPoolExecutor(min(6, len(keys) * 4)) as pool:
        list(pool.map(draw, ((renderer, key) for key in keys for renderer in (bar, side, orb, chat))))
    available = styles()
    for key in keys:
        for prefix in ("", "side", "orb"):
            name = prefix + key
            draw_halo((name, available[name]))


if __name__ == "__main__":
    build(sys.argv[1:] or MOTIFS)
