"""Podglad poswiaty z prawdziwych ramek dodatku: python tools/preview_glow.py plik.png."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from draw import Shot, font, join
from run import start


def preview():
    lua = start()
    lua.execute('''
        for _, frame in ipairs(UIParent.kids) do frame:Hide() end
        for _, frame in ipairs(WorldFrame.kids) do frame:Hide() end
        NS.glowPreview = NS.NewBar(UIParent)
        NS.glowPreview:SetPoint("CENTER", UIParent, "CENTER")
        NS.glowPreview:Level(2, 1)
        NS.glowPreview:Dress(NS.db.plates)
        NS.glowPreview:Tint(0.7, 0.18, 0.12)
    ''')
    rows = []
    for key, width, height in (("hex", 120, 12), ("sword", 120, 12), ("pulsar", 120, 12),
                               ("indmoon", 120, 12), ("sidepulsar", 104, 208), ("orbpulsar", 104, 104)):
        shots = []
        for size in (2, 8, 20):
            lua.execute(f'''
                NS.db.attack.glowSize = {size}
                NS.glowPreview:Shape("{key}", {width}, {height}, {str(height >= width).lower()}, false)
                NS.glowPreview:Tint(0.7, 0.18, 0.12)
                NS.glowPreview:Value(0.65)
                NS.glowPreview:Halo(1, 0.08, 0.18, 0.85, {size})
            ''')
            rect = (572.5, 328, 792.5, 440) if height == 12 else (572.5, 234, 792.5, 534)
            shot = Shot(lua, rect, 2, sky=((0.04, 0.06, 0.08), (0.12, 0.15, 0.17))).save()
            ImageDraw.Draw(shot).text((12, 10), f"{key} / {size} px", font=font(22), fill=(240, 240, 240))
            shots.append(shot)
        rows.append(join(shots, 3))
    result = Image.new("RGB", (rows[0].width, sum(row.height + 6 for row in rows) - 6), (24, 25, 28))
    offset = 0
    for row in rows:
        result.paste(row, (0, offset))
        offset += row.height + 6
    return result


if __name__ == "__main__":
    preview().save(sys.argv[1])
