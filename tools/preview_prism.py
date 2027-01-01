"""Podglad pieciu pryzmatycznych zestawow z ramek dodatku: python tools/preview_prism.py."""
from pathlib import Path
import sys

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from build_prism import MOTIFS
from draw import Shot, font
from preview import NOCHAT, SCENE, chat
from run import start


def use_theme(lua, key):
    lua.execute(f'for _, theme in ipairs(NS.themes) do if theme.chat.style == "{key}" then NS.UseSet(theme, "both") break end end')


def hud(key):
    lua = start()
    lua.execute(SCENE)
    use_theme(lua, key)
    lua.execute('step(1.7)')
    return Shot(lua, (447.5, 217, 917.5, 607), 1.1).save()


def plates(key):
    lua = start()
    use_theme(lua, key)
    lua.execute(NOCHAT + '''
        PLAYERS.P1 = "MAGE"
        UNITS.target = { guid = "P1", name = "Frostina", class = "MAGE", player = true, hp = 62, max = 100 }
        newPlate("Frostina", { x = -190, y = 0, hp = 14900, max = 24000 })
        newPlate("Zlodziej", { x = 0, y = 0, hp = 4200, max = 12000, color = { 1, 1, 0 }, alpha = 0.99 })
        newPlate("Lord Marrowgar", { x = 210, y = 8, hp = 88, boss = true, alpha = 0.99 })
        NS.hud:Hide() NS.points:Hide() PlayerFrame:Hide()
        for _, bar in pairs(NS.bars) do bar:Hide() end
        step(0.3)
    ''')
    return Shot(lua, (365, 345, 1000, 450), 1).save()


def preview():
    result = Image.new("RGB", (1185, 470 * len(MOTIFS)), (17, 21, 30))
    painter = ImageDraw.Draw(result)
    for index, key in enumerate(MOTIFS):
        top = index * 470
        lua = start()
        name = lua.eval(f'NS.ChatStyle("{key}").name')
        painter.text((20, top + 8), name, font=font(25), fill=(220, 220, 255))
        result.paste(hud(key), (0, top + 38))
        result.paste(chat(key), (550, top + 55))
        result.paste(plates(key), (535, top + 350))
    return result


if __name__ == "__main__":
    preview().save(ROOT / "docs" / "pryzmat.png")
