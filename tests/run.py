"""Uruchamia testy dodatku w Lua 5.1 na atrapie API WoW 3.3.5a.

    pip install lupa
    python tests/run.py
"""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from lupa.lua51 import LuaRuntime

TESTS = Path(__file__).resolve().parent
ADDON = TESTS.parent / "BystanderView"
ALLOWED = """BystanderViewDB SLASH_BYSTANDERVIEW1 SLASH_BYSTANDERVIEW2 BystanderViewHud BystanderViewMovePanel
BystanderViewOptions BystanderViewMinimapButton BystanderView_player BystanderView_target BystanderView_pet
BystanderView_tot BystanderView_focus BystanderViewLoot BystanderViewInv BystanderViewBank BystanderViewGuildBank BystanderViewAttackers BystanderViewChatCopy CHAT_TIMESTAMP_FORMAT FOCUS NS MultiBarButtonNone RUNE""".split() + [f"BystanderViewLoot{i}" for i in range(1, 20)] + [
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
            __newindex = function(t, k, v) if not allow[k] and not k:find("^ChatFrame%d+") and not k:find("^BystanderViewItem%d+") then error("wyciek globalnej " .. k, 2) end rawset(t, k, v) end,
            __index = function(_, k)
                if not allow[k] and not k:find("NormalTexture2?$") and not k:find("^SHOW_MULTI_") and not k:find("^ChatFrame%d+") then error("nieznana globalna " .. tostring(k), 2) end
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


def run_part(part):
    """Jedna czesc testow na swiezo wczytanym dodatku. Zwraca tytul i tresc bledu albo None."""
    title, _, code = part.partition("\n")
    before = re.match(r"-- przed: (.*)", code)
    try:
        start(before.group(1) if before else "").execute(code)
    except Exception as e:
        return title, str(e)
    return title, None


if __name__ == "__main__":
    media = {p.stem for p in (ADDON / "media").glob("*.tga")}
    # w grze brakujacy plik to zielony kwadrat albo poprzednia tekstura, wiec sprawdzamy kazda nazwe
    for key, rest in re.findall(r'key = "(\w+)",\s+name = "[^"]+",\s+(kind.*)', (ADDON / "Shapes.lua").read_text()):
        ends = ("_f", "_b", "_o", "_s") + (("_r",) if "trim = true" in rest else ())
        assert {key + e for e in ends} <= media, f"brak tekstury {key}"
        assert "trim = true" in rest or key + "_r" not in media, f"nieuzywana ramka {key}"
        assert ("glow = " in rest) == (key + "_g" in media), f"swiatla {key}"
    chat = (ADDON / "Chat.lua").read_text()
    styles = re.findall(r'\{ key = "(\w+)", name = "[^"]+"(, glow = true)? \}', chat)
    assert len(styles) == 102 and {k for k, _ in styles} == {m[5:-2] for m in media if m.startswith("chat_")}
    for key, glow in styles:
        assert {f"chat_{key}_b", f"chat_{key}_r"} <= media and bool(glow) == (f"chat_{key}_g" in media), f"czat {key}"
    assert {"rank_elite", "rank_rare", "rank_rareelite", "rank_boss"} <= media
    # nazwy ikon wpisane recznie; kazda sprawdzona w ItemDisplayInfo.dbc albo SpellIcon.dbc klienta 3.3.5a
    known = set("""INV_Axe_113 INV_Axe_120 Spell_Frost_FrozenCore INV_Fabric_Soulcloth INV_Sword_39 INV_Chest_Plate06 INV_Helmet_08 INV_Boots_05 INV_Jewelry_Ring_36
        INV_Potion_54 INV_Misc_Herb_Frostlotus INV_Misc_Gem_Diamond_07 INV_Misc_Bone_01 INV_Misc_Bag_10 INV_Misc_Key_03 INV_Misc_QuestionMark INV_Misc_Spyglass_03 Spell_Shadow_SealOfKings""".split())
    for p in ADDON.glob("*.lua"):
        if p.name != "Icons.lua": assert not (bad := set(re.findall(r"\b(?:INV|Spell|Ability|Trade)_\w+", p.read_text())) - known), f"nieznane ikony {p.name}: {bad}"
    text = (ADDON / "Options.lua").read_text() + (ADDON / "Looks.lua").read_text()
    for key in set(re.findall(r'"(pip\w*)"', text)) - {"pipSize", "pipGap"}:
        assert {key + e for e in ("_f", "_b", "_o", "_s")} <= media, f"brak tekstury {key}"
    assert set(re.findall(r'"(mark_\w+)"', text)) <= media
    # czesci sa niezalezne, wiec ida rownolegle; dwa rdzenie zostaja wolne
    parts = (TESTS / "test.lua").read_text().split("\n--== ")
    with ProcessPoolExecutor(max(1, (os.cpu_count() or 2) - 2)) as pool:
        failed = [r for r in pool.map(run_part, parts) if r[1]]
    for title, error in failed: print("BLAD w czesci:", title, "\n", error)
    if failed: sys.exit(1)
    print(f"OK, wszystkie testy przeszly ({len(parts)} czesci)")
