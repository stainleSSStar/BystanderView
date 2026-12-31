"""Tworzy BystanderView/Data.lua: umiejetnosci pokazywane nad nameplate'ami.

Pobierz z wago.tools/db2/<Tabela>/csv?build=3.4.3.54261 do jednego katalogu jako <Tabela>.csv:
    SpellName SpellMisc SpellDuration SpellCooldowns

    python tools/build_data.py <katalog>

Dane 3.4.3 roznia sie od 3.3.5a w kilku miejscach: OVERRIDES poprawia czasy trwania,
a MAX_ID odrzuca czary, ktorych w 3.3.5a nie bylo.

Lista ponizej podaje jedno id na umiejetnosc. W grze dodatek rozpoznaje je po nazwie w jezyku
klienta, wiec dziala dla wszystkich rang. Skrypt sprawdza zgodnosc id z nazwa.
"""
import collections
import csv
import re
import sys
from pathlib import Path

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "BystanderView" / "Data.lua"

OVERRIDES = {66: 20, 16166: 15, 7744: 5, 20594: 8}     # czasy 3.3.5a, inne niz w danych 3.4.3
MAX_ID = 80864                                       # najwyzsze id czaru w kliencie 3.3.5a (build 12340)

SPELLS = {
    "off": """1719 Recklessness; 12292 Death Wish; 46924 Bladestorm; 20230 Retaliation; 18499 Berserker Rage; 12328 Sweeping Strikes;
        31884 Avenging Wrath; 31842 Divine Illumination; 54428 Divine Plea; 3045 Rapid Fire; 19574 Bestial Wrath; 34471 The Beast Within;
        13750 Adrenaline Rush; 13877 Blade Flurry; 51690 Killing Spree; 51713 Shadow Dance; 14177 Cold Blood; 10060 Power Infusion;
        14751 Inner Focus; 49028 Dancing Rune Weapon; 49016 Hysteria; 2825 Bloodlust; 32182 Heroism; 16188 Nature's Swiftness;
        16166 Elemental Mastery; 12472 Icy Veins; 12042 Arcane Power; 12043 Presence of Mind; 11129 Combustion; 55342 Mirror Image;
        47241 Metamorphosis; 18708 Fel Domination; 29166 Innervate; 50334 Berserk; 5217 Tiger's Fury; 48505 Starfall;
        20572 Blood Fury; 26297 Berserking""",
    "def": """871 Shield Wall; 12975 Last Stand; 2565 Shield Block; 23920 Spell Reflection; 55694 Enraged Regeneration; 3411 Intervene;
        642 Divine Shield; 498 Divine Protection; 1022 Hand of Protection; 1044 Hand of Freedom; 6940 Hand of Sacrifice;
        1038 Hand of Salvation; 64205 Divine Sacrifice; 31821 Aura Mastery; 53601 Sacred Shield; 19263 Deterrence; 5384 Feign Death;
        53271 Master's Call; 5277 Evasion; 31224 Cloak of Shadows; 2983 Sprint; 45182 Cheating Death; 33206 Pain Suppression;
        47585 Dispersion; 47788 Guardian Spirit; 6346 Fear Ward; 17 Power Word: Shield; 48792 Icebound Fortitude;
        48707 Anti-Magic Shell; 49222 Bone Shield; 55233 Vampiric Blood; 51271 Unbreakable Armor; 49039 Lichborne;
        51052 Anti-Magic Zone; 30823 Shamanistic Rage; 8178 Grounding Totem Effect; 45438 Ice Block; 11426 Ice Barrier;
        66 Invisibility; 12051 Evocation; 1463 Mana Shield; 6229 Shadow Ward; 7812 Sacrifice; 22812 Barkskin;
        61336 Survival Instincts; 22842 Frenzied Regeneration; 16689 Nature's Grasp; 1850 Dash; 20594 Stoneform;
        7744 Will of the Forsaken; 54861 Nitro Boosts""",
    "cc": """118 Polymorph; 3355 Freezing Trap Effect; 19386 Wyvern Sting; 19503 Scatter Shot; 2637 Hibernate; 33786 Cyclone; 6770 Sap;
        2094 Blind; 1776 Gouge; 408 Kidney Shot; 1833 Cheap Shot; 20066 Repentance; 853 Hammer of Justice; 5782 Fear;
        5484 Howl of Terror; 8122 Psychic Scream; 5246 Intimidating Shout; 6789 Death Coil; 605 Mind Control; 9484 Shackle Undead;
        710 Banish; 6358 Seduction; 51514 Hex; 31661 Dragon's Breath; 44572 Deep Freeze; 122 Frost Nova; 33395 Freeze;
        339 Entangling Roots; 5211 Bash; 22570 Maim; 9005 Pounce; 46968 Shockwave; 12809 Concussion Blow; 7922 Charge Stun;
        20253 Intercept; 34490 Silencing Shot; 15487 Silence; 1330 Garrote - Silence; 47476 Strangulate; 24259 Spell Lock;
        18469 Silenced - Improved Counterspell; 18498 Silenced - Gag Order; 64044 Psychic Horror; 30283 Shadowfury; 20549 War Stomp;
        28730 Arcane Torrent; 47481 Gnaw; 676 Disarm; 51722 Dismantle; 10326 Turn Evil; 1513 Scare Beast; 24394 Intimidation;
        12494 Frostbite; 55080 Shattered Barrier; 19185 Entrapment; 51209 Hungering Cold""",
    # bez aury na graczu: widac je tylko przy wlaczonych cooldownach
    "use": """42292 PvP Trinket; 59752 Every Man for Himself; 1766 Kick; 6552 Pummel; 72 Shield Bash; 57994 Wind Shear; 47528 Mind Freeze;
        2139 Counterspell; 1953 Blink; 1856 Vanish; 14185 Preparation; 23989 Readiness; 11958 Cold Snap; 781 Disengage;
        36554 Shadowstep; 633 Lay on Hands; 49206 Summon Gargoyle; 48020 Demonic Circle: Teleport; 49576 Death Grip;
        34433 Shadowfiend; 51533 Feral Spirit; 33831 Force of Nature; 16979 Feral Charge - Bear; 64843 Divine Hymn""",
}
# nazwy zmienione w kliencie Classic; w 3.3.5a te same id nosza stare nazwy
COOLDOWN = {42292: 120}     # ten cooldown jest zapisany przy przedmiocie, nie przy czarze
RENAMED = {49016: "Unholy Frenzy", 59752: "Will to Survive"}


def table(name):
    with open(SRC / f"{name}.csv", newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


names = {int(r["ID"]): r["Name_lang"] for r in table("SpellName")}
length = {r["ID"]: int(r["Duration"]) for r in table("SpellDuration")}
duration = {int(r["SpellID"]): max(0, length.get(r["DurationIndex"], 0)) / 1000 for r in table("SpellMisc") if r["DifficultyID"] == "0"}
cooldown = {int(r["SpellID"]): max(int(r["RecoveryTime"]), int(r["CategoryRecoveryTime"])) / 1000
            for r in table("SpellCooldowns") if r["DifficultyID"] == "0"}
ids = collections.defaultdict(list)
for sid, name in names.items():
    ids[name].append(sid)


def num(v):
    return f"{v:g}"


out, extra, problems = [], [], []
for kind, block in SPELLS.items():
    for item in block.split(";"):
        sid, name = item.split(None, 1)
        sid, name = int(sid), " ".join(name.split())
        if names.get(sid) != RENAMED.get(sid, name):
            problems.append(f"{sid}: {names.get(sid)!r} zamiast {name!r}")
            continue
        dur = OVERRIDES.get(sid, duration.get(sid, 0))
        if kind != "use" and dur > 300:
            dur = 0                 # np. Inner Focus: trwa do uzycia, czas nic nie mowi
        out.append((kind, sid, dur, COOLDOWN.get(sid) or cooldown.get(sid, 0), name))
        if kind != "use":           # rangi i wersje potworow o innym czasie trwania
            for other in ids[name]:
                d = duration.get(other, 0)
                if other != sid and other <= MAX_ID and other not in OVERRIDES and 0 < d <= 300 and d != dur:
                    extra.append((other, d))
if problems:
    sys.exit("Niezgodne id:\n" + "\n".join(problems))

lines = ["-- Wygenerowane przez tools/build_data.py - nie edytuj.",
         "-- Umiejetnosc: { id, rodzaj, czas trwania, cooldown }. 0 = brak lub nieznany.",
         "local ADDON, ns = ...", "ns.spells = {"]
for kind, sid, dur, cd, name in out:
    lines.append(f'    {{ {sid}, "{kind}", {num(dur)}, {num(cd)} }}, -- {name}')
lines.append("}")
lines.append("-- Rangi i odmiany o innym czasie trwania: id = sekundy.")
lines.append("ns.durations = {")
row = "   "
for sid, d in sorted(set(extra)):
    if sid > MAX_ID or sid in OVERRIDES: continue
    part = f" [{sid}]={num(d)},"
    if len(row) + len(part) > 118:
        lines.append(row)
        row = "   "
    row += part
lines += [row, "}"]
OUT.write_text("\n".join(lines) + "\n", encoding="ascii")
print(len(out), "umiejetnosci,", len(set(extra)), "odmian")
