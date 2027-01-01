"""Zestawia osiem podgladow Aurora wygenerowanych przez preview_prism_windows.py."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

from build_prism_windows import FAMILY
from draw import font

ROOT = Path(__file__).resolve().parent.parent


def main():
    result = Image.new("RGB", (1160, 1560), (17, 21, 31))
    painter = ImageDraw.Draw(result)
    for index, name in enumerate(FAMILY):
        path = ROOT.parent / name / "docs" / "prism-windows.png"
        with Image.open(path) as source:
            card = source.crop((0, 36, source.width, (source.height - 16) // 3))
            card = ImageOps.contain(card, (560, 340), Image.Resampling.LANCZOS)
        left, top = (index % 2) * 580, (index // 2) * 390
        painter.text((left + 10, top + 8), name, font=font(23), fill=(220, 225, 255))
        result.paste(card, (left + 10 + (560 - card.width) // 2, top + 42))
    result.save(ROOT / "docs" / "prism-suite.png")


if __name__ == "__main__":
    main()
