"""Regresje zaokraglonych motywow: python tests/test_prism.py."""
import sys
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_prism import MOTIFS, spectrum

MEDIA = ROOT / "BystanderView" / "media"


class PrismTests(unittest.TestCase):
    def test_spectrum_is_continuous_at_wraparound(self):
        phases = np.array((-1e-16, np.nextafter(0, -1), 0, 1e-16, 1, 1 + 1e-15))
        colors = spectrum(phases)
        self.assertTrue(np.isfinite(colors).all())
        self.assertTrue(((colors >= 0) & (colors <= 1)).all())
        np.testing.assert_allclose(colors, np.broadcast_to(spectrum(0), colors.shape), atol=1e-12)
        np.testing.assert_allclose(spectrum(np.linspace(-4, 4, 321)), spectrum(np.linspace(-4, 4, 321) + 1), atol=1e-12)

    def test_chat_and_bars_have_transparent_rounded_corners(self):
        for key in MOTIFS:
            with self.subTest(style=key), Image.open(MEDIA / ("chat_" + key + "_b.tga")) as chat:
                alpha = chat.getchannel("A")
                for corner in ((14, 14), (113, 14), (14, 113), (113, 113)):
                    self.assertEqual(alpha.getpixel(corner), 0)
                self.assertEqual(alpha.getpixel((64, 64)), 255)
            with Image.open(MEDIA / (key + "_f.tga")) as fill:
                alpha = fill.getchannel("A")
                self.assertEqual(alpha.getpixel((27, 18)), 0)
                self.assertGreater(alpha.getpixel((128, 32)), 200)

    def test_five_motifs_have_distinct_geometry_and_no_floating_end_fragments(self):
        for prefix in ("", "side", "orb", "chat_"):
            silhouettes = set()
            for key in MOTIFS:
                with Image.open(MEDIA / (prefix + key + "_r.tga")) as trim:
                    alpha = trim.getchannel("A")
                    silhouettes.add(alpha.tobytes())
                    if prefix == "side":
                        self.assertIsNone(alpha.crop((0, 0, trim.width, 40)).getbbox())
                        self.assertIsNone(alpha.crop((0, trim.height - 40, trim.width, trim.height)).getbbox())
            self.assertEqual(len(silhouettes), 5)


if __name__ == "__main__":
    unittest.main()
