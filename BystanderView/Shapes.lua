-- BystanderView - style i pasek wypelniany przez przycinanie tekstury
local ADDON, ns = ...

-- kind: side  = pionowy ksztalt po bokach postaci
--       bar   = poziome paski
--       orb   = kule
-- Wymiary w pikselach tekstury o wysokosci 256: inner = dokad siega rysunek od strony postaci,
-- step = o ile odsuwa sie kolejny pasek. grow = pierscienie rosna zamiast sie odsuwac.
-- aura = cien przyjmuje kolor paska i swieci. trim = ramka z ozdobami w osobnej teksturze _r.
-- glow = swiatla w teksturze _g: pulse (oddech), flicker (migotanie neonu), run (biegnacy impuls),
-- glitch (swiatla przeskakuja na boki).
-- lit = swiatla widac tylko na wypelnionej czesci.
ns.styles = {
    { key = "arc",        name = "Luk",             kind = "side", inner = 67,  step = 21 },
    { key = "arcthin",    name = "Luk cienki",      kind = "side", inner = 57,  step = 12 },
    { key = "arccell",    name = "Luk segmentowy",  kind = "side", inner = 67,  step = 21 },
    { key = "neon",       name = "Neon",            kind = "side", inner = 62,  step = 14, aura = true },
    { key = "dots",       name = "Kropki",          kind = "side", inner = 62,  step = 16 },
    { key = "blade",      name = "Ostrze",          kind = "side", inner = 54,  step = 28 },
    { key = "claw",       name = "Pazur",           kind = "side", inner = 76,  step = 29 },
    { key = "wing",       name = "Skrzydla",        kind = "side", inner = 62,  step = 33 },
    { key = "ring",       name = "Pierscien",       kind = "side", inner = 128, grow = 16 },
    { key = "ringcell",   name = "Pierscien segm.", kind = "side", inner = 128, grow = 16 },
    { key = "chevron",    name = "Grot",            kind = "side", inner = 65,  step = 22 },
    { key = "clamp",      name = "Klamra",          kind = "side", inner = 53,  step = 19 },
    { key = "ladder",     name = "Drabina",         kind = "side", inner = 50,  step = 49 },
    { key = "pillar",     name = "Slupy",           kind = "side", inner = 28,  step = 28, ratio = 0.125 },
    { key = "pillarcell", name = "Slupy segm.",     kind = "side", inner = 28,  step = 28, ratio = 0.125 },
    { key = "flat",       name = "Paski",           kind = "bar" },
    { key = "glass",      name = "Paski szklane",   kind = "bar" },
    { key = "slant",      name = "Paski skosne",    kind = "bar" },
    { key = "block",      name = "Paski klockowe",  kind = "bar" },
    { key = "orb",        name = "Kule",            kind = "orb" },
    -- deep: warstwowe, z ramka i ozdobami. Tekstury maja wiekszy margines, patrz tools/build_deep.py.
    { key = "soft",       name = "Cien",            kind = "bar", deep = true },
    { key = "gel",        name = "Zel",             kind = "bar", deep = true },
    { key = "clear",      name = "Szklo",           kind = "bar", deep = true },
    { key = "line",       name = "Linia",           kind = "bar", deep = true },
    { key = "onyx",       name = "Onyks",           kind = "bar", deep = true, trim = true },
    { key = "steel",      name = "Stal",            kind = "bar", deep = true, trim = true },
    { key = "gold",       name = "Zloto",           kind = "bar", deep = true, trim = true },
    { key = "royal",      name = "Krolewski",       kind = "bar", deep = true, trim = true },
    { key = "sword",      name = "Miecz",           kind = "bar", deep = true, trim = true },
    { key = "fang",       name = "Kiel",            kind = "bar", deep = true },
    { key = "hex",        name = "Heksagon",        kind = "bar", deep = true, trim = true },
    { key = "crystal",    name = "Krysztal",        kind = "bar", deep = true },
    { key = "laser",      name = "Laser",           kind = "bar", deep = true, aura = true },
    { key = "cells",      name = "Segmenty",        kind = "bar", deep = true },
    { key = "liquid",     name = "Plyn",            kind = "bar", deep = true, trim = true },
    { key = "ember",      name = "Zar",             kind = "bar", deep = true },
    { key = "ice",        name = "Lod",             kind = "bar", deep = true, trim = true },
    { key = "carbon",     name = "Karbon",          kind = "bar", deep = true, trim = true },
    { key = "scales",     name = "Luski",           kind = "bar", deep = true },
    { key = "brush",      name = "Pedzel",          kind = "bar", deep = true },
    { key = "pixel",      name = "Piksel",          kind = "bar", deep = true },
    { key = "mistbar",    name = "Mgla",            kind = "bar", deep = true },
    { key = "slash",      name = "Ciecia",          kind = "bar", deep = true },
    { key = "silk",       name = "Jedwab",          kind = "bar", deep = true, trim = true },
    { key = "marble",     name = "Marmur",          kind = "bar", deep = true, trim = true },
    { key = "nebula",     name = "Kosmos",          kind = "bar", deep = true, trim = true },
    { key = "lava",       name = "Lawa",            kind = "bar", deep = true, trim = true },
    { key = "storm",      name = "Burza",           kind = "bar", deep = true, aura = true },
    { key = "rune",       name = "Runy",            kind = "bar", deep = true, trim = true },
    { key = "wood",       name = "Drewno",          kind = "bar", deep = true, trim = true },
    { key = "bone",       name = "Kosc",            kind = "bar", deep = true, trim = true },
    { key = "skull",      name = "Czaszka",         kind = "bar", deep = true, trim = true },
    { key = "dragon",     name = "Smok",            kind = "bar", deep = true, trim = true },
    { key = "wings",      name = "Skrzydla aniola", kind = "bar", deep = true, trim = true },
    { key = "arrow",      name = "Strzala",         kind = "bar", deep = true, trim = true },
    { key = "thorns",     name = "Ciernie",         kind = "bar", deep = true, trim = true },
    { key = "vine",       name = "Winorosl",        kind = "bar", deep = true, trim = true },
    { key = "gear",       name = "Mechanizm",       kind = "bar", deep = true, trim = true },
    { key = "cyber",      name = "Cyber",           kind = "bar", deep = true, trim = true },
    -- ozdobne luki i kule, patrz tools/build_side.py
    { key = "arcgold",    name = "Zloty luk",       kind = "side", deep = true, trim = true, inner = 67, step = 25 },
    { key = "arcsteel",   name = "Stalowy luk",     kind = "side", deep = true, trim = true, inner = 68, step = 25 },
    { key = "arcice",     name = "Lodowy luk",      kind = "side", deep = true, trim = true, inner = 68, step = 29 },
    { key = "arcfire",    name = "Ognisty luk",     kind = "side", deep = true, trim = true, inner = 66, step = 29 },
    { key = "arcrune",    name = "Runiczny luk",    kind = "side", deep = true, trim = true, inner = 71, step = 28 },
    { key = "arcspine",   name = "Kregoslup",       kind = "side", deep = true, trim = true, inner = 66, step = 30 },
    { key = "arcdragon",  name = "Smoczy luk",      kind = "side", deep = true, trim = true, inner = 72, step = 36 },
    { key = "arcangel",   name = "Anielski luk",    kind = "side", deep = true, trim = true, inner = 67, step = 34 },
    { key = "arccrystal", name = "Krysztalowy luk", kind = "side", deep = true, trim = true, inner = 70, step = 29 },
    { key = "arcvine",    name = "Kwietny luk",     kind = "side", deep = true, trim = true, inner = 70, step = 32 },
    { key = "arcliquid",  name = "Fiolka",          kind = "side", deep = true, trim = true, inner = 71, step = 28 },
    { key = "katana",     name = "Katana",          kind = "side", deep = true, trim = true, inner = 74, step = 25 },
    { key = "moon",       name = "Polksiezyc",      kind = "side", deep = true, trim = true, inner = 61, step = 42 },
    { key = "sidecyber",  name = "Cyber klamra",    kind = "side", deep = true, trim = true, inner = 61, step = 31 },
    { key = "bolt",       name = "Blyskawica",      kind = "side", deep = true, trim = true, inner = 73, step = 38, aura = true },
    { key = "orbgold",    name = "Zlote kule",      kind = "orb", deep = true, trim = true },
    { key = "orbdemon",   name = "Kule demona",     kind = "orb", deep = true, trim = true },
    { key = "orbrune",    name = "Runiczne kule",   kind = "orb", deep = true, trim = true },
    -- 1.3.0: cyberpunk i efektowne, patrz tools/build_neon.py
    { key = "glitch",       name = "Glitch",           kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "circuit",      name = "Obwod",            kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "holo",         name = "Hologram",         kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "hexgrid",      name = "Plaster",          kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "neonsign",     name = "Podwojny neon",    kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "plasma",       name = "Plazma",           kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "reactor",      name = "Reaktor",          kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "data",         name = "Strumien danych",  kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "scope",        name = "Celownik",         kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "saber",        name = "Miecz swietlny",   kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "prism",        name = "Pryzmat",          kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "mech",         name = "Mecha",            kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "vortex",       name = "Wir",              kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "comet",        name = "Kometa",           kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "rail",         name = "Dzialo szynowe",   kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "equalizer",    name = "Korektor",         kind = "bar", deep = true, glow = "pulse", lit = true },
    { key = "spear",        name = "Wlocznia",         kind = "bar", deep = true, trim = true },
    { key = "web",          name = "Pajeczyna",        kind = "bar", deep = true, trim = true },
    { key = "phoenix",      name = "Feniks",           kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "void",         name = "Pustka",           kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sideneon",     name = "Neonowy luk",      kind = "side", deep = true, trim = true, inner = 71, step = 28, glow = "flicker" },
    { key = "sidecircuit",  name = "Luk obwodowy",     kind = "side", deep = true, trim = true, inner = 72, step = 36, glow = "run" },
    { key = "sideholo",     name = "Luk hologram",     kind = "side", deep = true, trim = true, inner = 72, step = 36, glow = "flicker" },
    { key = "sidehex",      name = "Luk plaster",      kind = "side", deep = true, trim = true, inner = 69, step = 26, glow = "pulse", lit = true },
    { key = "sideplasma",   name = "Luk plazmowy",     kind = "side", deep = true, trim = true, inner = 68, step = 27, glow = "pulse", lit = true },
    { key = "sidereactor",  name = "Luk reaktora",     kind = "side", deep = true, trim = true, inner = 69, step = 31, glow = "pulse" },
    { key = "sidedata",     name = "Luk danych",       kind = "side", deep = true, trim = true, inner = 67, step = 28, glow = "run", lit = true },
    { key = "sidesaber",    name = "Miecze swietlne",  kind = "side", deep = true, trim = true, inner = 75, step = 23, glow = "pulse", lit = true },
    { key = "sideprism",    name = "Teczowy luk",      kind = "side", deep = true, trim = true, inner = 70, step = 28, glow = "run" },
    { key = "sidemech",     name = "Luk mecha",        kind = "side", deep = true, trim = true, inner = 77, step = 33, glow = "pulse" },
    { key = "sidevoid",     name = "Luk pustki",       kind = "side", deep = true, trim = true, inner = 74, step = 35, glow = "pulse" },
    { key = "sidephoenix",  name = "Skrzydla feniksa", kind = "side", deep = true, trim = true, inner = 84, step = 38, glow = "pulse" },
    { key = "sidehud",      name = "Interfejs",        kind = "side", deep = true, trim = true, inner = 74, step = 33, glow = "run" },
    { key = "sidegauge",    name = "Zegar",            kind = "side", deep = true, trim = true, inner = 73, step = 34, glow = "pulse" },
    { key = "sidedna",      name = "DNA",              kind = "side", deep = true, trim = true, inner = 72, step = 29, glow = "run" },
    { key = "sidechain",    name = "Lancuch",          kind = "side", deep = true, trim = true, inner = 70, step = 26 },
    { key = "sideglitch",   name = "Luk glitch",       kind = "side", deep = true, trim = true, inner = 72, step = 33, glow = "flicker" },
    { key = "sideequalizer", name = "Luk korektor",     kind = "side", deep = true, trim = true, inner = 73, step = 33, glow = "pulse", lit = true },
    { key = "orbcyber",     name = "Cyber kule",       kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbplasma",    name = "Kule plazmy",      kind = "orb", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "chainbar",       name = "Lancuch",           kind = "bar", deep = true, trim = true },
    { key = "helix",          name = "Helisa",            kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "gaugebar",       name = "Miernik",           kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "katanabar",      name = "Katana",            kind = "bar", deep = true, trim = true },
    { key = "axe",            name = "Topor",             kind = "bar", deep = true, trim = true },
    { key = "staff",          name = "Kostur",            kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "trident",        name = "Trojzab",           kind = "bar", deep = true, trim = true },
    { key = "bat",            name = "Nietoperz",         kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "crown",          name = "Korona",            kind = "bar", deep = true, trim = true },
    { key = "bamboo",         name = "Bambus",            kind = "bar", deep = true, trim = true },
    { key = "honey",          name = "Miod",              kind = "bar", deep = true, trim = true },
    { key = "toxic",          name = "Toksyna",           kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "blood",          name = "Krew",              kind = "bar", deep = true, trim = true },
    { key = "ocean",          name = "Ocean",             kind = "bar", deep = true, trim = true },
    { key = "film",           name = "Film",              kind = "bar", deep = true, trim = true },
    { key = "retrowave",      name = "Retrofala",         kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "tron",           name = "Siec swiatla",      kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "oscillo",        name = "Oscyloskop",        kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "castle",         name = "Zamek",             kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "demon",          name = "Demon",             kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sidetron",       name = "Luk siec swiatla",  kind = "side", deep = true, trim = true, inner = 70, step = 30, glow = "run" },
    { key = "sidetoxic",      name = "Luk toksyna",       kind = "side", deep = true, trim = true, inner = 74, step = 34, glow = "pulse" },
    { key = "sideblood",      name = "Luk krew",          kind = "side", deep = true, trim = true, inner = 74, step = 34 },
    { key = "sideocean",      name = "Luk ocean",         kind = "side", deep = true, trim = true, inner = 81, step = 36 },
    { key = "sidedemon",      name = "Luk demon",         kind = "side", deep = true, trim = true, inner = 79, step = 36, glow = "pulse" },
    { key = "sidebamboo",     name = "Luk bambus",        kind = "side", deep = true, trim = true, inner = 73, step = 34 },
    { key = "sideretro",      name = "Luk retrofala",     kind = "side", deep = true, trim = true, inner = 74, step = 38, glow = "pulse" },
    { key = "sidescorpion",   name = "Luk skorpion",      kind = "side", deep = true, trim = true, inner = 88, step = 36, glow = "pulse" },
    { key = "orbfire",        name = "Kule ognia",        kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbice",         name = "Kule lodu",         kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbvoid",        name = "Kule pustki",       kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbsteel",       name = "Kule stalowe",      kind = "orb", deep = true, trim = true },
    { key = "orbvine",        name = "Kule w kwiatach",   kind = "orb", deep = true, trim = true },
    { key = "orbangel",       name = "Kule aniola",       kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbdragon",      name = "Kule smoka",        kind = "orb", deep = true, trim = true },
    { key = "orbreactor",     name = "Kule reaktor",      kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbholo",        name = "Kule hologram",     kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbtoxic",       name = "Kule toksyny",      kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbgear",        name = "Kule zebate",       kind = "orb", deep = true, trim = true },
    { key = "orbgalaxy",      name = "Kule galaktyka",    kind = "orb", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "goldwing",       name = "Zlote skrzydla",       kind = "bar", deep = true, trim = true },
    { key = "goldsun",        name = "Zlote slonce",         kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "laurel",         name = "Wawrzyn",              kind = "bar", deep = true, trim = true },
    { key = "filigree",       name = "Filigran",             kind = "bar", deep = true, trim = true },
    { key = "goldink",        name = "Czarne zloto",         kind = "bar", deep = true, trim = true },
    { key = "steelblade",     name = "Stalowe ostrza",       kind = "bar", deep = true, trim = true },
    { key = "steelplate",     name = "Pancerz",              kind = "bar", deep = true, trim = true },
    { key = "steelspike",     name = "Kolczasta stal",       kind = "bar", deep = true, trim = true },
    { key = "darksteel",      name = "Ciemna stal",          kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "damascus",       name = "Damast",               kind = "bar", deep = true, trim = true },
    { key = "chrome",         name = "Chrom",                kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "samurai",        name = "Samuraj",              kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "hazard",         name = "Alarm",                kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "city",           name = "Nocne miasto",         kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "implant",        name = "Implant",              kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "chip",           name = "Procesor",             kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "mantis",         name = "Neonowe ostrza",       kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "sidegoldwing",   name = "Zlote skrzydlo",       kind = "side", deep = true, trim = true, inner = 72, step = 40 },
    { key = "sidelaurel",     name = "Luk wawrzyn",          kind = "side", deep = true, trim = true, inner = 72, step = 34 },
    { key = "sidegoldink",    name = "Luk czarne zloto",     kind = "side", deep = true, trim = true, inner = 73, step = 34 },
    { key = "sidesun",        name = "Luk slonca",           kind = "side", deep = true, trim = true, inner = 76, step = 38, glow = "pulse" },
    { key = "sidespike",      name = "Luk kolczasty",        kind = "side", deep = true, trim = true, inner = 73, step = 34 },
    { key = "sideplate",      name = "Luk pancerz",          kind = "side", deep = true, trim = true, inner = 72, step = 28 },
    { key = "sidedarksteel",  name = "Luk ciemna stal",      kind = "side", deep = true, trim = true, inner = 73, step = 34, glow = "pulse" },
    { key = "sidechrome",     name = "Luk chrom",            kind = "side", deep = true, trim = true, inner = 72, step = 28, glow = "pulse" },
    { key = "sidesamurai",    name = "Luk samuraj",          kind = "side", deep = true, trim = true, inner = 74, step = 34, glow = "flicker" },
    { key = "sidecity",       name = "Luk nocne miasto",     kind = "side", deep = true, trim = true, inner = 72, step = 34, glow = "flicker" },
    { key = "sideimplant",    name = "Luk implant",          kind = "side", deep = true, trim = true, inner = 72, step = 34, glow = "pulse" },
    { key = "sidemantis",     name = "Luk neonowe ostrza",   kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "orbsun",         name = "Kule slonca",          kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbcrown",       name = "Kule krolewskie",      kind = "orb", deep = true, trim = true },
    { key = "orblaurel",      name = "Kule wawrzyn",         kind = "orb", deep = true, trim = true },
    { key = "orbgoldink",     name = "Kule czarne zloto",    kind = "orb", deep = true, trim = true },
    { key = "orbfiligree",    name = "Kule filigran",        kind = "orb", deep = true, trim = true },
    { key = "orbserpent",     name = "Kule zlotego weza",    kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbtalon",       name = "Kule zlote szpony",    kind = "orb", deep = true, trim = true },
    { key = "orbspike",       name = "Kule kolczaste",       kind = "orb", deep = true, trim = true },
    { key = "orbdarksteel",   name = "Kule ciemna stal",     kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbchrome",      name = "Kule chrom",           kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbblades",      name = "Kule ostrzy",          kind = "orb", deep = true, trim = true },
    { key = "orbchain",       name = "Kule w lancuchu",      kind = "orb", deep = true, trim = true },
    { key = "orbdamascus",    name = "Kule damast",          kind = "orb", deep = true, trim = true },
    { key = "orbhatch",       name = "Kule wlaz",            kind = "orb", deep = true, trim = true },
    { key = "orbsamurai",     name = "Kule samuraj",         kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbhazard",      name = "Kule alarm",           kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbtarget",      name = "Kule celownik",        kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbcity",        name = "Kule nocne miasto",    kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbchip",        name = "Kule procesor",        kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbimplant",     name = "Kule implant",         kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbneon",        name = "Kule potrojny neon",   kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbskull",       name = "Kule czaszek",         kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbblood",       name = "Kule krwi",            kind = "orb", deep = true, trim = true },
    { key = "orbstorm",       name = "Kule burzy",           kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orblava",        name = "Kule lawy",            kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbocean",       name = "Kule oceanu",          kind = "orb", deep = true, trim = true },
    { key = "neonskull",      name = "Neonowa czaszka",      kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "neonwing",       name = "Neonowe skrzydla",     kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "nitro",          name = "Nitro",                kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "arcade",         name = "Arkada",               kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "neonfire",       name = "Neonowy ogien",        kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "sideneonskull",  name = "Luk neonowa czaszka",  kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "sideneonwing",   name = "Luk neonowe skrzydlo", kind = "side", deep = true, trim = true, inner = 72, step = 40, glow = "pulse" },
    { key = "sidenitro",      name = "Luk nitro",            kind = "side", deep = true, trim = true, inner = 72, step = 34, glow = "run" },
    { key = "sidearcade",     name = "Luk arkada",           kind = "side", deep = true, trim = true, inner = 72, step = 36, glow = "pulse" },
    { key = "sideneonfire",   name = "Luk neonowy ogien",    kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "orbneonskull",   name = "Kule neonowa czaszka", kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbneonwing",    name = "Kule neonowe skrzydla", kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbnitro",       name = "Kule nitro",           kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbarcade",      name = "Kule arkada",          kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbneonfire",    name = "Kule neonowy ogien",   kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "terminal",       name = "Terminal",             kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "binary",         name = "Kod binarny",          kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "firewall",       name = "Zapora",               kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "aieye",          name = "Oko AI",               kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "hacker",         name = "Haker",                kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "sideterminal",   name = "Luk terminal",         kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "sidebinary",     name = "Luk kod binarny",      kind = "side", deep = true, trim = true, inner = 72, step = 34, glow = "run" },
    { key = "sidefirewall",   name = "Luk zapora",           kind = "side", deep = true, trim = true, inner = 72, step = 36, glow = "pulse" },
    { key = "sideaieye",      name = "Luk oko AI",           kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidehacker",     name = "Luk haker",            kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "orbterminal",    name = "Kule terminal",        kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbbinary",      name = "Kule kod binarny",     kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbfirewall",    name = "Kule zapora",          kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbaieye",       name = "Kule oko AI",          kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbhacker",      name = "Kule haker",           kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "critical",       name = "Blad krytyczny",       kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "datamosh",       name = "Rozpad danych",        kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "vhs",            name = "Kaseta VHS",           kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "sliced",         name = "Pociety obraz",        kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "nosignal",       name = "Brak sygnalu",         kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "sidecritical",   name = "Luk blad krytyczny",   kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidedatamosh",   name = "Luk rozpad danych",    kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidevhs",        name = "Luk kaseta VHS",       kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidesliced",     name = "Luk pociety obraz",    kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidenosignal",   name = "Luk brak sygnalu",     kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "orbcritical",    name = "Kule blad krytyczny",  kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbdatamosh",    name = "Kule rozpad danych",   kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbvhs",         name = "Kule kaseta VHS",      kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbsliced",      name = "Kule pociety obraz",   kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbnosignal",    name = "Kule brak sygnalu",    kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "bluescreen",     name = "Niebieski ekran",      kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "cracked",        name = "Peknieta matryca",     kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "waveform",       name = "Zaklocona fala",       kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "badsector",      name = "Zly sektor",           kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "frozen",         name = "Zawieszone okna",      kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "sidebluescreen", name = "Luk niebieski ekran",  kind = "side", deep = true, trim = true, inner = 71, step = 38, glow = "glitch" },
    { key = "sidecracked",    name = "Luk peknieta matryca", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidewaveform",   name = "Luk zaklocona fala",   kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidebadsector",  name = "Luk zly sektor",       kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch" },
    { key = "sidefrozen",     name = "Luk zawieszone okna",  kind = "side", deep = true, trim = true, inner = 71, step = 38, glow = "glitch" },
    { key = "orbbluescreen",  name = "Kule niebieski ekran", kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbcracked",     name = "Kule peknieta matryca", kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbwaveform",    name = "Kule zaklocona fala",  kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbbadsector",   name = "Kule zly sektor",      kind = "orb", deep = true, trim = true, glow = "glitch" },
    { key = "orbfrozen",      name = "Kule zawieszone okna", kind = "orb", deep = true, trim = true, glow = "glitch" },
    -- 1.13.0: czerwono-czarne, tools/build_crimson.py
    { key = "crimson",        name = "Karmazynowa stal",      kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "vampire",        name = "Wampir",                kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "magma",          name = "Magma",                 kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "ritual",         name = "Krwawy rytual",         kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "reaper",         name = "Kosiarz",               kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "rend",           name = "Rozdarcie",             kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "raven",          name = "Kruk",                  kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "barbed",         name = "Drut kolczasty",        kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "eclipse",        name = "Zacmienie",             kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "gaze",           name = "Slepia bestii",         kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "sidecrimson",    name = "Luk karmazynowa stal",  kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidevampire",    name = "Luk wampir",            kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidemagma",      name = "Luk magma",             kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "sideritual",     name = "Luk krwawy rytual",     kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidereaper",     name = "Luk kosiarz",           kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "siderend",       name = "Luk rozdarcie",         kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "sideraven",      name = "Luk kruk",              kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidebarbed",     name = "Luk drut kolczasty",    kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sideeclipse",    name = "Luk zacmienie",         kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "sidegaze",       name = "Luk slepia bestii",     kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "orbcrimson",     name = "Kule karmazynowa stal", kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbvampire",     name = "Kule wampir",           kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbmagma",       name = "Kule magma",            kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbritual",      name = "Kule krwawy rytual",    kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbreaper",      name = "Kule kosiarz",          kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbrend",        name = "Kule rozdarcie",        kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "orbraven",       name = "Kule kruk",             kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbbarbed",      name = "Kule drut kolczasty",   kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbeclipse",     name = "Kule zacmienie",        kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "orbgaze",        name = "Kule slepia bestii",    kind = "orb", deep = true, trim = true, glow = "flicker" },
    -- 1.16.0: neonowe, tools/build_neonpack.py
    { key = "voltaic", name = "Neon: Blyskawica", kind = "bar", deep = true, trim = true, glow = "strobe" },
    { key = "sidevoltaic", name = "Luk neon: Blyskawica", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "strobe" },
    { key = "orbvoltaic", name = "Kule neon: Blyskawica", kind = "orb", deep = true, trim = true, glow = "strobe" },
    { key = "pulsar", name = "Neon: Pulsar", kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "sidepulsar", name = "Luk neon: Pulsar", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse", lit = true },
    { key = "orbpulsar", name = "Kule neon: Pulsar", kind = "orb", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "spectra", name = "Neon: Pryzmat", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "sidespectra", name = "Luk neon: Pryzmat", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "run" },
    { key = "orbspectra", name = "Kule neon: Pryzmat", kind = "orb", deep = true, trim = true, glow = "run" },
    { key = "iontrail", name = "Neon: Smuga jonowa", kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "sideiontrail", name = "Luk neon: Smuga jonowa", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "run", lit = true },
    { key = "orbiontrail", name = "Kule neon: Smuga jonowa", kind = "orb", deep = true, trim = true, glow = "run", lit = true },
    { key = "blitzen", name = "Neon: Iskry", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "sideblitzen", name = "Luk neon: Iskry", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker" },
    { key = "orbblitzen", name = "Kule neon: Iskry", kind = "orb", deep = true, trim = true, glow = "flicker" },
    { key = "lumen", name = "Neon: Szesciokaty", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sidelumen", name = "Luk neon: Szesciokaty", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "pulse" },
    { key = "orblumen", name = "Kule neon: Szesciokaty", kind = "orb", deep = true, trim = true, glow = "pulse" },
    { key = "chroma", name = "Neon: Fale", kind = "bar", deep = true, trim = true, glow = "glitch", lit = true },
    { key = "sidechroma", name = "Luk neon: Fale", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "glitch", lit = true },
    { key = "orbchroma", name = "Kule neon: Fale", kind = "orb", deep = true, trim = true, glow = "glitch", lit = true },
    { key = "radiance", name = "Neon: Korona", kind = "bar", deep = true, trim = true, glow = "spark" },
    { key = "sideradiance", name = "Luk neon: Korona", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "spark" },
    { key = "orbradiance", name = "Kule neon: Korona", kind = "orb", deep = true, trim = true, glow = "spark" },
    { key = "surge", name = "Neon: Wir", kind = "bar", deep = true, trim = true, glow = "spark", lit = true },
    { key = "sidesurge", name = "Luk neon: Wir", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "spark", lit = true },
    { key = "orbsurge", name = "Kule neon: Wir", kind = "orb", deep = true, trim = true, glow = "spark", lit = true },
    { key = "quasar", name = "Neon: Kwazar", kind = "bar", deep = true, trim = true, glow = "flicker", lit = true },
    { key = "sidequasar", name = "Luk neon: Kwazar", kind = "side", deep = true, trim = true, inner = 72, step = 38, glow = "flicker", lit = true },
    { key = "orbquasar", name = "Kule neon: Kwazar", kind = "orb", deep = true, trim = true, glow = "flicker", lit = true },
    -- 1.18.0: 10 neonowych i 10 cyberowych stylow paskow (HUD i nameplate), tools/build_pack20.py
    { key = "neonarc", name = "Neon: Luk", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "neondots", name = "Neon: Kropki", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "neonchev", name = "Neon: Szewrony", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "neonnova", name = "Neon: Nova", kind = "bar", deep = true, trim = true, glow = "spark" },
    { key = "neonorbit", name = "Neon: Orbita", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "neontri", name = "Neon: Trojkaty", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "neonribbon", name = "Neon: Wstega", kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "neoncrystal", name = "Neon: Krysztal", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "neontower", name = "Neon: Wieza", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "neoncomet", name = "Neon: Kometa", kind = "bar", deep = true, trim = true, glow = "spark", lit = true },
    { key = "cybercode", name = "Cyber: Kod", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "cybergrid", name = "Cyber: Siatka", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "cybertrace", name = "Cyber: Sciezka", kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "cyberchip", name = "Cyber: Uklad", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "cyberlaser", name = "Cyber: Laser", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "cyberhex", name = "Cyber: Szesciokat", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "cyberarrow", name = "Cyber: Strzalka", kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "cybercross", name = "Cyber: Krzyz", kind = "bar", deep = true, trim = true, glow = "spark" },
    { key = "cyberdata", name = "Cyber: Dane", kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "cyberpulse", name = "Cyber: Puls", kind = "bar", deep = true, trim = true, glow = "flicker", lit = true },
    -- 1.20.0: 20 oryginalnych stylow indygo (HUD, nameplate), tools/build_indygo.py
    { key = "indmoon", name = "Indygo: Ksiezyc", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "inddream", name = "Indygo: Sen", kind = "bar", deep = true, trim = true, glow = "run", lit = true },
    { key = "indlily", name = "Indygo: Lilia", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "indstar", name = "Indygo: Gwiazda", kind = "bar", deep = true, trim = true, glow = "spark" },
    { key = "inddrop", name = "Indygo: Kropla", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "indvortex", name = "Indygo: Wir", kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "indpeacock", name = "Indygo: Pawie oko", kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "indbell", name = "Indygo: Dzwonek", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "indweb", name = "Indygo: Pajeczyna", kind = "bar", deep = true, trim = true, glow = "flicker" },
    { key = "indveil", name = "Indygo: Zaslona", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "indfan", name = "Indygo: Wachlarz", kind = "bar", deep = true, trim = true, glow = "spark", lit = true },
    { key = "indtide", name = "Indygo: Plyw", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "indpetal", name = "Indygo: Platki", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "indrune", name = "Indygo: Runa", kind = "bar", deep = true, trim = true, glow = "strobe" },
    { key = "indmirror", name = "Indygo: Lustro", kind = "bar", deep = true, trim = true, glow = "glitch" },
    { key = "indmask", name = "Indygo: Maska", kind = "bar", deep = true, trim = true, glow = "spark", lit = true },
    { key = "indplume", name = "Indygo: Pioro", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "indspiral", name = "Indygo: Spirala", kind = "bar", deep = true, trim = true, glow = "pulse", lit = true },
    { key = "indglyph", name = "Indygo: Glif", kind = "bar", deep = true, trim = true, glow = "strobe" },
    { key = "indmist", name = "Indygo: Mgla", kind = "bar", deep = true, trim = true, glow = "flicker", lit = true },
    { key = "prismaurora", name = "Pryzmat: Aurora", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "sideprismaurora", name = "Luk pryzmat: Aurora", kind = "side", deep = true, trim = true, inner = 64, step = 36, glow = "run", flat = "prismaurora" },
    { key = "orbprismaurora", name = "Kule pryzmat: Aurora", kind = "orb", deep = true, trim = true, glow = "run", flat = "prismaurora" },
    { key = "prismorbit", name = "Pryzmat: Orbity", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sideprismorbit", name = "Luk pryzmat: Orbity", kind = "side", deep = true, trim = true, inner = 64, step = 36, glow = "pulse", flat = "prismorbit" },
    { key = "orbprismorbit", name = "Kule pryzmat: Orbity", kind = "orb", deep = true, trim = true, glow = "pulse", flat = "prismorbit" },
    { key = "prismwave", name = "Pryzmat: Fala", kind = "bar", deep = true, trim = true, glow = "run" },
    { key = "sideprismwave", name = "Luk pryzmat: Fala", kind = "side", deep = true, trim = true, inner = 64, step = 36, glow = "run", flat = "prismwave" },
    { key = "orbprismwave", name = "Kule pryzmat: Fala", kind = "orb", deep = true, trim = true, glow = "run", flat = "prismwave" },
    { key = "prismlotus", name = "Pryzmat: Lotos", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sideprismlotus", name = "Luk pryzmat: Lotos", kind = "side", deep = true, trim = true, inner = 64, step = 36, glow = "pulse", flat = "prismlotus" },
    { key = "orbprismlotus", name = "Kule pryzmat: Lotos", kind = "orb", deep = true, trim = true, glow = "pulse", flat = "prismlotus" },
    { key = "prismpearl", name = "Pryzmat: Perly", kind = "bar", deep = true, trim = true, glow = "pulse" },
    { key = "sideprismpearl", name = "Luk pryzmat: Perly", kind = "side", deep = true, trim = true, inner = 64, step = 36, glow = "pulse", flat = "prismpearl" },
    { key = "orbprismpearl", name = "Kule pryzmat: Perly", kind = "orb", deep = true, trim = true, glow = "pulse", flat = "prismpearl" },
}

-- Do filtra na stronach stylow.
local FAMILY = {
    gold = "gold royal crown arcgold orbgold goldwing goldsun laurel filigree goldink sidegoldwing sidelaurel sidegoldink sidesun "
        .. "orbsun orbcrown orblaurel orbgoldink orbfiligree orbserpent orbtalon",
    steel = "steel sword chainbar gear axe katanabar trident arcsteel sidechain orbsteel orbgear steelblade steelplate steelspike darksteel damascus chrome "
        .. "sidespike sideplate sidedarksteel sidechrome orbspike orbdarksteel orbchrome orbblades orbchain orbdamascus orbhatch",
    cyber = "cyber laser glitch circuit holo hexgrid neonsign data scope saber mech rail equalizer tron retrowave oscillo reactor "
        .. "sidecyber sideneon sidecircuit sideholo sidehex sidereactor sidedata sidesaber sidemech sidehud sideglitch sideequalizer sidetron sideretro "
        .. "orbcyber orbholo orbreactor samurai hazard city implant chip mantis sidesamurai sidecity sideimplant sidemantis "
        .. "orbsamurai orbhazard orbtarget orbcity orbchip orbimplant orbneon "
        .. "neonskull neonwing nitro arcade neonfire sideneonskull sideneonwing sidenitro sidearcade sideneonfire "
        .. "orbneonskull orbneonwing orbnitro orbarcade orbneonfire "
        .. "terminal binary firewall aieye hacker sideterminal sidebinary sidefirewall sideaieye sidehacker "
        .. "orbterminal orbbinary orbfirewall orbaieye orbhacker "
        .. "critical datamosh vhs sliced nosignal sidecritical sidedatamosh sidevhs sidesliced sidenosignal "
        .. "orbcritical orbdatamosh orbvhs orbsliced orbnosignal "
        .. "bluescreen cracked waveform badsector frozen sidebluescreen sidecracked sidewaveform sidebadsector sidefrozen "
        .. "orbbluescreen orbcracked orbwaveform orbbadsector orbfrozen "
        .. "cybercode cybergrid cybertrace cyberchip cyberlaser cyberhex cyberarrow cybercross cyberdata cyberpulse",
    crimson = "crimson vampire magma ritual reaper rend raven barbed eclipse gaze "
        .. "sidecrimson sidevampire sidemagma sideritual sidereaper siderend sideraven sidebarbed sideeclipse sidegaze "
        .. "orbcrimson orbvampire orbmagma orbritual orbreaper orbrend orbraven orbbarbed orbeclipse orbgaze",
    neon = "voltaic sidevoltaic orbvoltaic pulsar sidepulsar orbpulsar spectra sidespectra orbspectra iontrail sideiontrail orbiontrail blitzen sideblitzen orbblitzen lumen sidelumen orblumen chroma sidechroma orbchroma radiance sideradiance orbradiance surge sidesurge orbsurge quasar sidequasar orbquasar "
        .. "neonarc neondots neonchev neonnova neonorbit neontri neonribbon neoncrystal neontower neoncomet "
        .. "prismaurora sideprismaurora orbprismaurora prismorbit sideprismorbit orbprismorbit prismwave sideprismwave orbprismwave prismlotus sideprismlotus orbprismlotus prismpearl sideprismpearl orbprismpearl",
    indigo = "indmoon inddream indlily indstar inddrop indvortex indpeacock indbell indweb indveil indfan indtide indpetal indrune indmirror indmask indplume indspiral indglyph indmist ",
}
for family, keys in pairs(FAMILY) do
    for key in keys:gmatch("%S+") do
        for _, s in ipairs(ns.styles) do if s.key == key then s.family = family end end
    end
end

function ns.StyleOf(key)
    for i, s in ipairs(ns.styles) do
        if s.key == key then return s, i end
    end
end

function ns.PlateStyle(key)
    local s = ns.StyleOf(key)
    return s and s.kind == "bar" and s
end

-- Poziomy odpowiednik stylu, dla malych ramek i paska rzucania przy kulach.
function ns.FlatStyle(key)
    local s = ns.StyleOf(key)
    return s and s.flat or s and s.kind == "bar" and key or s and s.deep and "soft" or "flat"
end

-- Styl paska mocy ("power") albo rzucania ("cast") przy stylu glownym main. "same" i style, ktore
-- nie pasuja do ukladu glownego, daja styl glowny.
function ns.Fits(main, s, part)
    if part == "cast" and main.kind == "orb" then return s.kind == "bar" end
    return s.kind == main.kind and not s.grow == not main.grow
end

function ns.PartStyle(main, key, part)
    local s = ns.StyleOf(key)
    if s and ns.Fits(main, s, part) then return s end
    if part == "cast" and main.kind == "orb" then return ns.StyleOf(ns.FlatStyle(main.key)) end
    return main
end

---------------------------------------------------------------------------
-- Pasek
--
-- Warstwy od spodu: cien albo poswiata (halo), tlo (back), pusta czesc w kolorze paska (tone),
-- wypelnienie (fill) i slad po straconym zyciu (ghost), swiatla efektow, polysk (over), ramka (trim).
-- Efekty to wycinki tekstury wypelnienia dodawane do obrazu, wiec ukladaja sie w kazdy ksztalt,
-- takze w luk i pierscien. Slad, tone i wypelnienie nigdy na siebie nie zachodza.
---------------------------------------------------------------------------
local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local HALO = { orb = { 0.125, 0.125 }, pillar = { 0.5, 0.0625 }, pillarcell = { 0.5, 0.0625 } }
local SIDE_HALO, BAR_HALO, PIP_HALO = { 0.125, 0.0625 }, { 0.0625, 0.5 }, { 0.5, 0.5 }
local DEEP_BAR, DEEP_SIDE = { 24 / 208, 0.5 }, { 24 / 208, 24 / 208 }
local SWEEP = { 0.13, 0.11, 0.09, 0.07, 0.05, 0.03, 0.012 }    -- polowy szerokosci nalozonych pasow odblasku
local RUN = { 0.15, 0.125, 0.1, 0.075, 0.05, 0.025 }           -- to samo dla impulsu biegnacego po swiatlach
local LASTS = 1.1                               -- jak dlugo przebiega odblask
local HOLD, DRAIN = 0.35, 0.7                   -- slad po stracie: ile czeka i jak szybko znika
local HALO_RADII = { 0.5, 1, 2, 4, 8, 12, 20, 32 }
local HALO_PADDING = 34

local Bar = {}

-- Wycinek tekstury wypelnienia od a do b (0-1 calej tekstury). dx: przesuniecie calosci w bok.
local function place(f, t, a, b, dx)
    dx = dx or 0
    local W, H = f.w + 2 * f.px, f.h + 2 * f.py
    t:ClearAllPoints()
    if f.up then
        t:SetPoint("BOTTOMLEFT", dx - f.px, a * H - f.py)
        t:SetWidth(W)
        t:SetHeight((b - a) * H)
        t:SetTexCoord(f.art and 1 or 0, f.art and 0 or 1, 1 - b, 1 - a)
    else
        local x = a * W - f.px
        t:SetPoint(f.flip and "TOPRIGHT" or "TOPLEFT", dx + (f.flip and -x or x), f.py)
        t:SetWidth((b - a) * W)
        t:SetHeight(H)
        if f.flip then a, b = 1 - b, 1 - a end          -- od lewej strony paska
        t:SetTexCoord(f.art and 1 - a or a, f.art and 1 - b or b, 0, 1)
    end
end

-- a i b w skali wartosci paska
local function slice(f, t, a, b, alpha)
    if b - a < 0.002 or alpha <= 0.01 then t:Hide() return end
    local k = 1 - 2 * f.inset
    place(f, t, f.inset + a * k, f.inset + b * k)
    t:SetAlpha(min(1, alpha))
    t:Show()
end

-- up: rosnie od dolu, w innym razie w bok. flip: odbicie dla prawej strony razem z kierunkiem
-- wypelniania. mirror: odbity tylko rysunek, pasek dalej rosnie w prawo.
function Bar:Shape(tex, w, h, up, flip, mirror)
    local style = ns.StyleOf(tex)
    local deep, kind = style and style.deep, style and style.kind
    local halo = not style and PIP_HALO or deep and (kind == "bar" and DEEP_BAR or DEEP_SIDE)
        or HALO[tex] or kind == "bar" and BAR_HALO or SIDE_HALO
    self.w, self.h, self.up, self.flip, self.style = w, h, up, flip, style
    self.art = flip or mirror
    self.inset = deep and 24 / 256 or 4 / (tex == "orb" and 128 or not style and 32 or 256)
    self.px, self.py = deep and w * halo[1] or 0, deep and h * halo[2] or 0
    self.hx, self.hy = w * halo[1], h * halo[2]
    self:SetWidth(w)
    self:SetHeight(h)
    local l, r = self.art and 1 or 0, self.art and 0 or 1
    for ending, t in pairs({ _b = self.back, _o = self.over, _r = self.trim }) do
        -- brakujacy plik zostawilby poprzednia teksture, stad jawne czyszczenie
        t:SetTexture(nil)
        if ending ~= "_r" or style and style.trim then t:SetTexture(ns.MEDIA .. tex .. ending) end
        t:SetTexCoord(l, r, 0, 1)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", -self.px, self.py)
        t:SetPoint("BOTTOMRIGHT", self.px, -self.py)
    end
    for _, t in ipairs({ self.halo, self.fill, self.tone }) do t:SetTexture(nil) end
    self.halo:SetTexture(ns.MEDIA .. tex .. "_s")
    self.haloSoft:SetTexture(nil)
    if style then self.haloSoft:SetTexture(ns.MEDIA .. tex .. "_s") end
    self.fill:SetTexture(ns.MEDIA .. tex .. "_f")
    self.tone:SetTexture(ns.MEDIA .. tex .. "_f")
    if self.lights then
        for _, t in ipairs(self.lights) do t:SetTexture(nil) t:SetTexture(ns.MEDIA .. tex .. "_f") end
    end
    self:Lamp(style and style.glow and ns.MEDIA .. tex .. "_g")
    self.mode, self.tint, self.haloSize = nil, nil, nil
    self:Halo()
    self:Paint()
    local p = self.value or 1
    self.value = nil
    self:Value(p)
    self:Settle()
end

function Bar:Empty()
    slice(self, self.tone, max(self.value or 0, self.lit or 0), 1, self.look.tone)
end

function Bar:Value(p)
    p = p ~= p and 0 or p < 0 and 0 or p > 1 and 1 or p
    if p == self.value then return end
    self.value = p
    if p <= 0.001 then
        self.fill:Hide()
    else
        place(self, self.fill, 0, self.inset + p * (1 - 2 * self.inset))
        self.fill:Show()
    end
    self:Empty()
    if not self.fx then self:Shine() end
end

-- Poziom calego paska: cien pod nim, swiatla nad nim. Paski z tego samego poziomu gra rysuje warstwami
-- na przemian, wiec stykajace sie musza miec rozne, inaczej widac obie ramki naraz.
-- low: poziom kolorowej poswiaty, ktora ma swiecic zza sasiada, a nie po nim (cien na niego pada).
function Bar:Level(n, low)
    self.low = low
    self:SetFrameLevel(n)
    self:Sink()
    if self.front then self.front:SetFrameLevel(n + 1) end
end

function Bar:Sink()
    local n = max(0, self:GetFrameLevel() - 1)
    self.under:SetFrameLevel(self.mode ~= "shade" and self.low or n)
end

-- Swiatla ozdob: osobna ramka, bo musza lezec nad ramka paska. Dalsze tekstury to biegnacy impuls.
function Bar:Lamp(file)
    if file and not self.lamps then
        local front = CreateFrame("Frame", nil, self)
        front:SetAllPoints()
        front:SetFrameLevel(self:GetFrameLevel() + 1)
        self.front, self.lamps = front, {}
        for i = 1, 1 + #RUN do
            self.lamps[i] = front:CreateTexture(nil, "ARTWORK")
            self.lamps[i]:SetBlendMode("ADD")
        end
    end
    self.lamp = file
    if not self.lamps then return end
    for _, t in ipairs(self.lamps) do
        t:SetTexture(nil)                                   -- brak pliku nowego stylu nie zostawia starej poswiaty
        if file then t:SetTexture(file) end
        t:Hide()
    end
    self:Lampshade()
end

-- Swiatla ida za kolorem ramki wybranym w opcjach.
function Bar:Lampshade()
    if not self.lamp then return end
    local look = self.look
    local c = look.frameColor
    for _, t in ipairs(self.lamps) do
        t:SetDesaturated(look.frame ~= "own" and 1 or nil)
        if look.frame == "tint" then t:SetVertexColor(c[1], c[2], c[3])
        elseif look.frame == "bar" then t:SetVertexColor(self.r or 1, self.g or 1, self.b or 1)
        else t:SetVertexColor(1, 1, 1) end
    end
    if not self.fx then self:Shine() end                -- po kolorze, bo kolor moze przywrocic pelne krycie
end

-- now: czas dla animacji, bez niego swiatlo jest stale
function Bar:Shine(now)
    if not self.lamp then return end
    local how, power, top = self.style.glow, self.look.shine, 1
    if self.style.lit then top = self.inset + (self.value or 0) * (1 - 2 * self.inset) end
    local a = 0.75
    if now and how == "pulse" then a = 0.65 + 0.35 * sin(now * 2.4)
    elseif now and how == "flicker" then a = sin(now * 23) + sin(now * 37.7) + sin(now * 5.1) > 1.9 and 0.25 or 0.9 + 0.1 * sin(now * 11)
    elseif now and how == "run" then a = 0.4
    elseif now and how == "strobe" then               -- szybkie blyski jak neon z uszkodzonym starterem
        local beat = now % 1.6
        a = beat < 0.14 and 0.2 or beat > 0.32 and beat < 0.44 and 0.45 or 0.86 + 0.14 * sin(now * 19)
    elseif now and how == "spark" then                -- dluga przerwa i krotki, mocny rozblysk
        local beat = now % 2.2
        a = 0.24 + (beat < 0.55 and 0.72 * (1 - beat / 0.55) or 0)
    end
    -- glitch: co kilka sekund swiatla na chwile rozjezdzaja sie na boki, bez gasniecia
    local beat = math.floor((now or 0) * 14)
    local jump = now and how == "glitch" and now % 2.7 < 0.4 and (beat * 3 % 5 - 2) * 1.3 or 0
    local still = self.lamps[1]
    a = a * power
    if a <= 0.01 or top <= self.inset + 0.002 then
        for _, t in ipairs(self.lamps) do t:Hide() end
        return
    end
    place(self, still, 0, top, jump)
    still:SetAlpha(a)
    still:Show()
    local at = now and how == "run" and now * 0.55 % 1.3 - 0.15 or 2
    for i, half in ipairs(RUN) do
        local t, from, to = self.lamps[1 + i], max(0, at - half), min(top, at + half)
        if to - from > 0.002 then
            place(self, t, from, to)
            t:SetAlpha(power * 0.17)
            t:Show()
        else
            t:Hide()
        end
    end
    if jump ~= 0 then                                   -- odbicie w druga strone
        place(self, self.lamps[2], 0, top, -1.6 * jump)
        self.lamps[2]:SetAlpha(a * 0.55)
        self.lamps[2]:Show()
    end
end

-- Nasycenie i jasnosc z opcji.
local function grade(look, r, g, b)
    local grey, k, s = 0.3 * r + 0.59 * g + 0.11 * b, look.bright, look.sat
    return ns.Clamp((grey + (r - grey) * s) * k, 0, 1), ns.Clamp((grey + (g - grey) * s) * k, 0, 1), ns.Clamp((grey + (b - grey) * s) * k, 0, 1)
end

function Bar:Tint(r, g, b, a)
    a = a or 1
    local t = self.tint
    if t and t[1] == r and t[2] == g and t[3] == b and t[4] == a then return end
    if not t then
        t = {}
        self.tint = t
    end
    t[1], t[2], t[3], t[4] = r, g, b, a
    self:Paint()
end

function Bar:Paint()
    local look, t = self.look, self.tint
    local r, g, b = 1, 1, 1
    if t then r, g, b = grade(look, t[1], t[2], t[3]) end
    self.r, self.g, self.b = r, g, b
    local a, k, how = t and t[4] or 1, look.blend, look.gradient
    if how == "none" or k <= 0 then
        self.fill:SetVertexColor(r, g, b, a)
    else
        -- pierwszy kolor lezy u podstawy paska, drugi na koncu wypelnienia
        local r1, g1, b1, r2, g2, b2 = r, g, b, r, g, b
        if how == "dark" then
            r1, g1, b1 = r * (1 - k), g * (1 - k), b * (1 - k)
        elseif how == "light" then
            r2, g2, b2 = r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k
        else
            local c = look.color2
            r2, g2, b2 = r + (c[1] - r) * k, g + (c[2] - g) * k, b + (c[3] - b) * k
        end
        if self.flip and not self.up then r1, g1, b1, r2, g2, b2 = r2, g2, b2, r1, g1, b1 end
        self.fill:SetGradientAlpha(self.up and "VERTICAL" or "HORIZONTAL", r1, g1, b1, a, r2, g2, b2, a)
    end
    self.tone:SetVertexColor(r, g, b)
    self.tone:SetAlpha(look.tone)                       -- po kolorze, bo kolor moze przywrocic pelne krycie
    if look.frame == "bar" then
        self.trim:SetVertexColor(r, g, b)
        self.trim:SetAlpha(look.trim)
        self:Lampshade()
    end
    if self.mode == "aura" then self:HaloColor(r, g, b, 0.85 * self.shade) end
end

function Bar:HaloColor(r, g, b, alpha)
    local mix = self.haloMix or 0
    self.halo:SetVertexColor(r, g, b, alpha)
    self.halo:SetAlpha(alpha * (1 - mix))
    self.haloSoft:SetVertexColor(r, g, b, alpha)
    self.haloSoft:SetAlpha(alpha * mix)
end

function Bar:HaloShape(size, drop)
    local style = self.style
    if not style then
        self.haloMix = 0
        self.haloSoft:Hide()
        self.halo:SetAlpha(1)
        self.halo:SetTexCoord(self.art and 1 or 0, self.art and 0 or 1, 0, 1)
        self.halo:ClearAllPoints()
        self.halo:SetPoint("TOPLEFT", self, "TOPLEFT", -self.hx, self.hy - drop)
        self.halo:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", self.hx, -self.hy - drop)
        return
    end
    local width, height = 120, 12
    if style.kind == "orb" then width, height = 104, 104
    elseif style.kind == "side" then width, height = 208 * (style.ratio or 0.5), 208 end
    local scaleX, scaleY = self.w / width, self.h / height
    local radius = size / math.sqrt(scaleX * scaleY)
    local lower = 1
    while lower < #HALO_RADII - 1 and radius > HALO_RADII[lower + 1] do lower = lower + 1 end
    local mix = ns.Clamp((radius - HALO_RADII[lower]) / (HALO_RADII[lower + 1] - HALO_RADII[lower]), 0, 1)
    self.haloMix = mix
    local px, py = self.px + HALO_PADDING * scaleX, self.py + HALO_PADDING * scaleY
    for index, texture in ipairs({ self.halo, self.haloSoft }) do
        local cell = lower + index - 2
        local left, top = (cell % 2) / 2, math.floor(cell / 2) / 4
        texture:SetTexCoord(self.art and left + 0.5 or left, self.art and left or left + 0.5, top, top + 0.25)
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", self, "TOPLEFT", -px, py - drop)
        texture:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", px, -py - drop)
        texture:SetAlpha(index == 1 and 1 - mix or mix)
    end
    self.haloSoft:Show()
end

-- Kolor daje poswiate. Bez argumentow wraca cien ze stylu: czarny, opuszczony nieco w dol,
-- albo swiecacy w kolorze paska (aura).
function Bar:Halo(r, g, b, a, size)
    local how = self.look.halo
    local aura = how == "glow" or how == "style" and self.style and self.style.aura
    local mode = r and "glow" or aura and "aura" or "shade"
    size = size or max(2, min(6, min(self.w, self.h) * 0.06))
    if mode ~= self.mode or size ~= self.haloSize then
        self.mode, self.haloSize = mode, size
        self:Sink()
        local drop = mode ~= "shade" and 0 or self.up and 2 or max(1, self.h * 0.1)
        local blend = mode == "shade" and "BLEND" or "ADD"
        self.halo:SetBlendMode(blend)
        self.haloSoft:SetBlendMode(blend)
        self:HaloShape(size, drop)
        if mode == "aura" then self:HaloColor(self.r or 1, self.g or 1, self.b or 1, 0.85 * self.shade)
        elseif mode == "shade" then self:HaloColor(0, 0, 0, self.shade) end
    end
    if r then self:HaloColor(r, g, b, a or 1) end
end

-- cfg: ustawienia modulu (shadow = sila cienia, fx = animacje, look = patrz Looks.lua)
function Bar:Dress(cfg)
    local look = cfg.look or ns.LOOK
    self.shade, self.fx, self.look = cfg.shadow, cfg.fx, look
    self.back:SetAlpha(look.back)
    self.over:SetAlpha(look.gloss)
    self.trim:SetDesaturated(look.frame ~= "own" and 1 or nil)
    if look.frame == "tint" then
        self.trim:SetVertexColor(look.frameColor[1], look.frameColor[2], look.frameColor[3])
    elseif look.frame == "own" then
        self.trim:SetVertexColor(1, 1, 1)
    end
    self.trim:SetAlpha(look.trim)
    self:Lampshade()
    if self.fx and not self.lights then
        self.lights = {}
        for i = 1, 3 + #SWEEP do                -- 1 slad, 2 krawedz, 3 puls, dalej odblask
            local t = self:CreateTexture(nil, i == 1 and "BORDER" or "ARTWORK")
            if i > 1 then t:SetBlendMode("ADD") end
            t:Hide()
            self.lights[i] = t
        end
    end
    if self.lights then
        local c = look.ghostColor
        self.lights[1]:SetVertexColor(c[1], c[2], c[3])
        if not self.fx then
            for _, t in ipairs(self.lights) do t:Hide() end
        end
    end
end

-- Nowa postac na pasku: zmiana wartosci nie jest strata zycia.
function Bar:Settle()
    self.ghost, self.lit = self.value, nil
    if self.lights then self.lights[1]:Hide() end
    self:Empty()
end

-- Co klatke. low: puls przy malej ilosci zycia, sweep: przebiegajacy odblask.
function Bar:Animate(now, elapsed, low, sweep)
    if not self.fx then return end
    local v, l, look = self.value or 0, self.lights, self.look
    local g = self.ghost or v
    if v >= g or self.plain or not look.ghost then          -- plain: pasek rzucania, bez sladu po stracie
        if self.lit then
            l[1]:Hide()
            self.lit = nil
            self:Empty()
        end
        self.ghost, self.last = v, v
    else
        if v ~= self.last then self.last, self.wait = v, now + HOLD end
        if now >= (self.wait or 0) then g = max(v, g - elapsed * DRAIN) end
        self.ghost = g
        slice(self, l[1], v, g, 0.8)
        if g ~= self.lit then
            self.lit = g
            self:Empty()
        end
    end
    self:Shine(now)
    slice(self, l[2], max(0, v - 0.022), v, v < 0.995 and look.spark or 0)
    slice(self, l[3], 0, v, low and look.pulse and 0.22 + 0.22 * sin(now * 7) or 0)
    local at = sweep and look.sweep > 0 and (now % look.sweep) / LASTS or 2
    for i, half in ipairs(SWEEP) do
        if at < 1 then
            local c = at * 1.2 - 0.1
            slice(self, l[3 + i], max(0, c - half), min(v, c + half), 0.06 * sin(at * pi))
        else
            l[3 + i]:Hide()
        end
    end
end

function ns.NewBar(parent)
    local f = CreateFrame("Frame", nil, parent)
    local under = CreateFrame("Frame", nil, f)          -- cienie leza pod wszystkimi paskami sasiadow
    under:SetFrameLevel(max(0, f:GetFrameLevel() - 1))
    f.shade, f.look, f.under = 0.8, ns.LOOK, under
    f.halo = under:CreateTexture(nil, "BACKGROUND")
    f.haloSoft = under:CreateTexture(nil, "BACKGROUND")
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.fill = f:CreateTexture(nil, "BORDER")
    f.tone = f:CreateTexture(nil, "BORDER")
    f.over = f:CreateTexture(nil, "ARTWORK")
    f.trim = f:CreateTexture(nil, "OVERLAY")
    for name, func in pairs(Bar) do f[name] = func end
    return f
end

-- Cien pod ikona i polysk na niej. pad: grubosc ramki ikony.
function ns.DressIcon(f, pad)
    f.shadow = f:CreateTexture(nil, "BACKGROUND")
    f.shadow:SetTexture(ns.MEDIA .. "icon_s")
    f.shadow:SetVertexColor(0, 0, 0)
    f.shine = f:CreateTexture(nil, "OVERLAY")
    f.shine:SetTexture(ns.MEDIA .. "icon_o")
    f.shine:SetPoint("TOPLEFT", pad, -pad)
    f.shine:SetPoint("BOTTOMRIGHT", -pad, pad)
end

function ns.SizeIcon(f, size, shadow)
    f:SetWidth(size)
    f:SetHeight(size)
    local out = size * 0.235                    -- w teksturze kwadrat zajmuje srodkowe 68%
    f.shadow:SetPoint("TOPLEFT", -out, out - 1)
    f.shadow:SetPoint("BOTTOMRIGHT", out, -out - 1)
    f.shadow:SetAlpha(shadow)
end
