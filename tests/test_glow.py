"""Regresje obrazu poswiaty: python tests/test_glow.py (Pillow, numpy)."""
import sys
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
from build_glow import OUT, RADII, SCALE, TILES, distance, profile, styles


class GlowTests(unittest.TestCase):
    def test_distance_matches_euclidean_geometry(self):
        mask = np.zeros((31, 41), dtype=bool)
        mask[6:20, 12:28] = True
        mask[3, 5] = True
        rows, columns = np.indices(mask.shape)
        expected = np.full(mask.shape, np.inf)
        for row, column in np.argwhere(mask):
            expected = np.minimum(expected, np.hypot(rows - row, columns - column) / SCALE)
        np.testing.assert_allclose(distance(mask), expected, atol=1e-6)

    def test_profiles_keep_core_and_expand_smoothly(self):
        distances = np.linspace(0, 40, 1000)
        previous = np.zeros_like(distances)
        for radius in RADII:
            alpha = profile(distances, radius)
            self.assertEqual(alpha[0], 1)
            self.assertEqual(alpha[-1], 0)
            self.assertTrue(np.all(alpha >= previous))
            self.assertTrue(np.all(np.diff(alpha) <= 0))
            previous = alpha

    def test_all_atlases_have_transparent_borders_and_wider_halos(self):
        for key, (kind, _, _) in styles().items():
            with self.subTest(style=key), Image.open(OUT / (key + "_s.tga")) as atlas:
                width, height = TILES[kind]
                self.assertEqual(atlas.size, (width * 2, height * 4))
                self.assertEqual(atlas.mode, "RGBA")
                previous = 0
                for index in range(len(RADII)):
                    left, top = (index % 2) * width, (index // 2) * height
                    alpha = np.asarray(atlas.getchannel("A"))[top:top + height, left:left + width]
                    self.assertFalse(alpha[0].any() or alpha[-1].any() or alpha[:, 0].any() or alpha[:, -1].any())
                    self.assertTrue(np.any((alpha > 0) & (alpha < 255)))
                    energy = int(alpha.sum())
                    self.assertGreaterEqual(energy, previous)
                    previous = energy


if __name__ == "__main__":
    unittest.main()
