"""Uruchamia testy dodatku w Lua 5.1 na atrapie API WoW 3.3.5a.

    pip install lupa
    python tests/run.py
"""
import re
from pathlib import Path

from lupa.lua51 import LuaRuntime

TESTS = Path(__file__).resolve().parent
ADDON = TESTS.parent / "BystanderView"
ALLOWED = """BystanderViewDB SLASH_BYSTANDERVIEW1 SLASH_BYSTANDERVIEW2 BystanderViewHud BystanderViewMovePanel
BystanderViewOptions BystanderViewMinimapButton BystanderView_player BystanderView_target BystanderView_pet
BystanderView_tot BystanderView_focus NS MultiBarButtonNone""".split() + [
    f"BystanderViewBar_{k}" for k in "main left right side1 side2 pet stance totem vehicle micro bags xp".split()]


def start(before=""):
    """Wczytuje dodatek i loguje postac. before: kod Lua wykonany przed zalogowaniem."""
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((TESTS / "mock.lua").read_text())
    # Kazda niespodziewana zmienna globalna (wyciek albo literowka) konczy test bledem.
    # Wzorce to globalne, o ktore dodatek pyta wiedzac, ze moze ich nie byc.
    lua.execute("""
    function guard(names)
        local allow = {}
        for n in names:gmatch("%S+") do allow[n] = true end
        setmetatable(_G, {
            __newindex = function(t, k, v) if not allow[k] then error("wyciek globalnej " .. k, 2) end rawset(t, k, v) end,
            __index = function(_, k)
                if not allow[k] and not k:find("NormalTexture2?$") and not k:find("^SHOW_MULTI_") then error("nieznana globalna " .. tostring(k), 2) end
            end,
        })
    end""")
    load = lua.eval('function(src, name, ns) local f = assert(loadstring(src, "@" .. name)) NS = ns f("BystanderView", ns) end')
    lua.globals().guard(" ".join(ALLOWED))
    ns = lua.table()
    for line in (ADDON / "BystanderView.toc").read_text().splitlines():
        if line.endswith(".lua"):
            load((ADDON / line).read_text(), line, ns)
    lua.execute(before)
    lua.execute('fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") step(0.2)')
    return lua


if __name__ == "__main__":
    media = {p.stem for p in (ADDON / "media").glob("*.tga")}
    # w grze brakujacy plik to zielony kwadrat albo poprzednia tekstura, wiec sprawdzamy kazda nazwe
    for key, rest in re.findall(r'key = "(\w+)",\s+name = "[^"]+",\s+(kind.*)', (ADDON / "Shapes.lua").read_text()):
        ends = ("_f", "_b", "_o", "_s") + (("_r",) if "trim = true" in rest else ())
        assert {key + e for e in ends} <= media, f"brak tekstury {key}"
        assert "trim = true" in rest or key + "_r" not in media, f"nieuzywana ramka {key}"
        assert ("glow = " in rest) == (key + "_g" in media), f"swiatla {key}"
    text = (ADDON / "Options.lua").read_text() + (ADDON / "Looks.lua").read_text()
    for key in set(re.findall(r'"(pip\w*)"', text)) - {"pipSize", "pipGap"}:
        assert {key + e for e in ("_f", "_b", "_o", "_s")} <= media, f"brak tekstury {key}"
    assert set(re.findall(r'"(mark_\w+)"', text)) <= media
    # kazda czesc testow zaczyna od swiezo wczytanego dodatku
    for part in (TESTS / "test.lua").read_text().split("\n--== "):
        title, _, code = part.partition("\n")
        before = re.match(r"-- przed: (.*)", code)
        try:
            start(before.group(1) if before else "").execute(code)
        except Exception:
            print("BLAD w czesci:", title)
            raise
    print("OK, wszystkie testy przeszly")
