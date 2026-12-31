"""Tworzy BystanderView/Rares.lua: nazwy potworow rare i rare elite.

Klient 3.3.5a nie pokazuje na nameplacie, ze potwor jest rare (ma znak tylko dla elite), dlatego
dodatek poznaje je po nazwie. Zrodlo: kolumna rank z tabeli creature_template emulatora AzerothCore
(data/sql/base/db_world/creature_template.sql).

    python tools/build_ranks.py <creature_template.sql>
"""
import collections
import re
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "BystanderView" / "Rares.lua"
RARE, RARE_ELITE = 4, 2


def fields(row):
    """Dzieli wiersz SQL na pola, z uwzglednieniem apostrofow i ukosnikow."""
    out, cur, quoted, i = [], "", False, 0
    while i < len(row):
        ch = row[i]
        if quoted and ch == "\\":
            i += 1
            cur += row[i]
        elif ch == "'":
            if quoted and row[i + 1:i + 2] == "'":
                cur += "'"
                i += 1
            else:
                quoted = not quoted
        elif ch == "," and not quoted:
            out.append(cur)
            cur = ""
        else:
            cur += ch
        i += 1
    return out + [cur]


ranks = collections.defaultdict(set)
for line in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
    if re.match(r"\(\d+,", line):
        row = fields(line.rstrip(",;")[1:-1])
        ranks[row[6]].add(int(row[20]))         # kolumny: 7. name, 21. rank


JUNK = re.compile(r"^(Quest - |\[UNUSED\]|QA )|UNUSED|\s*\(\d+\)$|(?<=[a-z])\d$")


def names(rank):
    # nazwa uzywana tez przez zwyklego potwora niczego nie dowodzi
    found = sorted(n for n, r in ranks.items()
                   if r == {rank} and "|" not in n and not JUNK.search(n)
                   and "]]" not in n and "\\" not in n and "\r" not in n and "\n" not in n)
    lines, cur = [], ""
    for n in found:
        if len(cur) + len(n) > 110:
            lines.append(cur)
            cur = ""
        cur += n + "|"
    return "\n".join(lines + [cur]), len(found)


rare, elite = names(RARE), names(RARE_ELITE)
OUT.write_text(f"""-- BystanderView - nazwy potworow rare i rare elite, plik tworzy tools/build_ranks.py
local ADDON, ns = ...

ns.rares = {{}}
local function add(rank, names)
    for name in names:gmatch("[^|\\n]+") do ns.rares[name] = rank end
end

add("rare", [[
{rare[0]}
]])

add("rareelite", [[
{elite[0]}
]])
""")
print("rare:", rare[1], " rare elite:", elite[1])
