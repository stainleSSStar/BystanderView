"""Tworzy BystanderView/Icons.lua: wlasciwe ikony czarow, ktorym gra daje ikone zastepcza.

W 3.3.5a prawie kazdy przepis zawodu ma w Spell.dbc ikone wspolna dla calego zawodu, np. bandaze, jedzenie
i kowalstwo ciemna rune (Spell_Shadow_SealOfKings), a mikstury zebatke. Pasek rzucania dostaje wlasnie ja.
Tutaj czar dostaje ikone przedmiotu, ktory tworzy albo z ktorego jest rzucany.

    python tools/build_icons.py <katalog z plikami .dbc klienta 3.3.5a> <item_template.sql z AzerothCore>

Potrzebne: Spell.dbc SpellIcon.dbc SkillLineAbility.dbc Item.dbc ItemDisplayInfo.dbc
"""
import collections
import re
import struct
import sys
from pathlib import Path

DBC, SQL = Path(sys.argv[1]), Path(sys.argv[2])
OUT = Path(__file__).resolve().parent.parent / "BystanderView" / "Icons.lua"
CRAFTS = {171, 164, 333, 202, 773, 755, 165, 197, 185, 129, 186}
GEAR = "Trade_Engineering"
# ikony calych grup przedmiotow, ktore nic nie mowia o tym konkretnym
GENERIC = {GEAR, "Spell_Fire_SelfDestruct", "Trade_LeatherWorking", "Trade_Alchemy", "INV_Inscription_Tradeskill01"}
OPENING, KEY = ("Opening", "Closing"), "INV_Misc_Key_03"        # te same czynnosci maja w grze takze ikone klucza
EXTRA = {42292: "INV_Jewelry_TrinketPVP_01"}                    # PvP Trinket


def table(name):
    raw = (DBC / f"{name}.dbc").read_bytes()
    magic, count, fields, size, _ = struct.unpack("<4s4I", raw[:20])
    assert magic == b"WDBC" and size == fields * 4, name
    text = raw[20 + count * size:]
    rows = [struct.unpack_from(f"<{fields}I", raw, 20 + i * size) for i in range(count)]
    return rows, lambda at: text[at:text.index(b"\0", at)].decode("utf-8")


rows, text = table("SpellIcon")
short = {r[0]: text(r[1]).split("\\")[-1] for r in rows}
rows, text = table("ItemDisplayInfo")
display = {r[0]: text(r[5]) for r in rows}
picture = {r[0]: display.get(r[5], "") for r in table("Item")[0]}
rows, text = table("Spell")
assert len(rows[0]) == 234
spells = {r[0]: r for r in rows}
name = {i: text(r[136]) for i, r in spells.items()}
rank = {i: text(r[153]) for i, r in spells.items()}
icon = {i: short.get(r[133], "") for i, r in spells.items()}
assert (name[27033], icon[27033]) == ("Heavy Netherweave Bandage", "Spell_Shadow_SealOfKings") and rank[1159] == "Rank 2"


def timed(i): return spells[i][28] > 1 or spells[i][5] & 0x44   # czas rzucania albo kanalowanie


better = {}
for r in table("SkillLineAbility")[0]:
    i = r[2]
    if r[1] not in CRAFTS or i not in spells: continue
    item = next((spells[i][107 + n] for n in range(3) if spells[i][71 + n] in (24, 157) and spells[i][107 + n]), 0)
    if item: better[i] = picture.get(item, "")
    elif icon[i] == "Spell_Holy_GreaterHeal": better[i] = "Trade_Engraving"     # zaklecia nic nie tworza
crafts = len(better)

used = collections.defaultdict(collections.Counter)
line = re.compile(r"^\((\d+),(\d+),(\d+),(-?\d+),'((?:[^'\\]|\\.|'')*)',(.*)\)[,;]\s*$")
for row in SQL.read_text("utf-8").splitlines():
    m = line.match(row)
    if not m: continue
    f = m[6].split(",")
    for n in range(5):
        i, trigger = int(f[60 + 7 * n]), int(f[61 + 7 * n])
        if i in spells and trigger == 0 and timed(i) and i not in better:
            used[i][picture.get(int(m[1]), "")] += 1
assert len(used) > 1000, "zmieniony uklad item_template"
for i, votes in used.items():
    best, n = votes.most_common(1)[0]
    if name[i] == "First Aid" or icon[i] in GENERIC and not name[i].startswith(OPENING) and n * 2 > sum(votes.values()):
        better[i] = best
for i in spells:
    if name[i].startswith(OPENING) and icon[i] == GEAR and timed(i): better[i] = KEY
better.update(EXTRA)

# dodatek szuka po id albo po nazwie, wiec z czarow o tej samej nazwie, randze i ikonach wystarczy jeden
groups, seen = collections.defaultdict(list), set()
for i in sorted(better, reverse=True):
    new = better[i]
    key = (name[i], rank[i], icon[i], new)
    if not re.fullmatch(r"[\w-]+", new) or new.lower() == icon[i].lower() or key in seen: continue
    seen.add(key)
    groups[new].append(i)
total = sum(map(len, groups.values()))
with open(OUT, "w", newline="\n") as f:
    f.write("-- Wygenerowane przez tools/build_icons.py z danych klienta 3.3.5a: ikona = \"id czarow\"\nlocal ADDON, ns = ...\n\nns.icons = {\n")
    merged = {}
    for new in sorted(groups, key=str.lower):           # nazwy rozniace sie tylko wielkoscia liter to ta sama ikona
        canon = merged.setdefault(new.lower(), [new, []])
        canon[1].extend(groups[new])
    for canon, ids in sorted(merged.values(), key=lambda v: v[0].lower()):
        f.write(f'    ["{canon}"] = "{" ".join(map(str, sorted(set(ids))))}",\n')
    f.write("}\n")
print(f"przepisy: {crafts}, razem poprawionych: {total}, ikon: {len(groups)}, bajtow: {OUT.stat().st_size}")
