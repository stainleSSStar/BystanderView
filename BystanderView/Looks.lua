-- BystanderView - wyglad do dopracowania: ustawienia wspolne dla HUD-a i nameplate'ow, czcionki i zestawy
local ADDON, ns = ...

local pairs, ipairs, type = pairs, ipairs, type

---------------------------------------------------------------------------
-- Ustawienia wygladu. Kazdy modul ma wlasna kopie w db.<modul>.look.
---------------------------------------------------------------------------
ns.LOOK = {
    gradient = "dark", blend = 0.3, color2 = { 1, 1, 1 },       -- none, dark, light, color
    sat = 1, bright = 1,                                        -- nasycenie i jasnosc kolorow
    gloss = 1, back = 1, tone = 0.12,                           -- polysk, tlo, kolor pustej czesci
    frame = "own", frameColor = { 0.55, 0.75, 1 }, trim = 1,    -- ramka: own, tint, bar
    shine = 1,                                                  -- swiatla ozdob w stylach, ktore je maja
    halo = "style",                                             -- style, shadow, glow
    ghost = true, ghostColor = { 1, 0.86, 0.7 }, spark = 0.5, pulse = true, sweep = 4.5,
    face = "arial", outline = "thin",
    cast = "same",                                              -- osobny styl paska rzucania
}

local function extend(more)
    local t = ns.Copy(ns.LOOK)
    for k, v in pairs(more) do t[k] = v end
    return t
end

ns.defaults.hud.look = extend({
    power = "same",                                             -- osobny styl paska mocy
    length = 0.9, health = 1, second = 1, third = 1,            -- style poziome: dlugosc i grubosc paskow
    space = 0,                                                  -- dodatkowy odstep miedzy paskami
    textX = 0, textY = 0,
    pip = "pip", pipSize = 20, pipGap = 4, aura = 20,
    colors = {
        health = { 0.2, 0.85, 0.25 }, friend = { 0.2, 0.85, 0.25 }, neutral = { 1, 0.85, 0.2 }, enemy = { 0.9, 0.2, 0.15 },
        mana = { 0.25, 0.5, 1 }, rage = { 1, 0.2, 0.2 }, energy = { 1, 0.9, 0.3 }, runic = { 0, 0.82, 1 }, focus = { 1, 0.5, 0.25 },
        cast = { 1, 0.7, 0.15 }, solid = { 0.6, 0.6, 0.65 }, combo = { 1, 0.75, 0.15 }, comboFull = { 1, 0.2, 0.15 },
    },
})

ns.defaults.plates.look = extend({
    third = 0.8,                                                -- grubosc paska rzucania
    name = "top", nameSize = 12, nameY = 4,                     -- top, inside, none
    value = "percent", valueAt = "CENTER",                      -- percent, value, both; CENTER, LEFT, RIGHT
    mark = "none", markColor = { 1, 1, 1 }, markSize = 1,       -- znacznik i poswiata celu
    big = 1, fade = 1,                                          -- skala celu, widocznosc pozostalych
    iconGap = 4, iconY = 0,
    rank = "dragon", rankAt = "right", rankSize = 1,            -- elite i rare: dragon, text, both, none; right, name
    rankGlow = "rare",                                          -- poswiata paska: none, rare, all
    colors = {
        enemy = { 0.9, 0.2, 0.15 }, neutral = { 1, 0.85, 0.2 }, friend = { 0.2, 0.8, 0.25 }, player = { 0.3, 0.5, 1 },
        cast = { 1, 0.7, 0.15 }, solid = { 0.6, 0.6, 0.65 },
    },
})

---------------------------------------------------------------------------
-- Czcionki gry
---------------------------------------------------------------------------
ns.FONTS = {
    { "arial", "Arial Narrow", "Fonts\\ARIALN.TTF" },
    { "friz", "Friz Quadrata", "Fonts\\FRIZQT__.TTF" },
    { "morpheus", "Morpheus", "Fonts\\MORPHEUS.TTF" },
    { "skurri", "Skurri", "Fonts\\SKURRI.TTF" },
}
ns.OUTLINES = { { "thin", "cienki" }, { "thick", "gruby" }, { "none", "brak" } }
local FLAGS = { thin = "OUTLINE", thick = "THICKOUTLINE" }

function ns.SetFont(t, look, size)
    t:SetFont(ns.FONT, size, FLAGS[look.outline])       -- zapas: gdy klient nie ma wybranej, zostaje ta
    for _, f in ipairs(ns.FONTS) do
        if f[1] == look.face and f[3] ~= ns.FONT then t:SetFont(f[3], size, FLAGS[look.outline]) end
    end
end

---------------------------------------------------------------------------
-- Zestawy
---------------------------------------------------------------------------
-- Zestaw gotowy podaje tylko to, czym rozni sie od wygladu domyslnego.
ns.themes = {
    { name = "Domyslny", hud = { style = "arc" }, plates = { style = "soft" },
      chat = { style = "soft" } },
    { name = "Korona", hud = { style = "arcgold", look = { pip = "pipgem", face = "friz", power = "arcsteel" } },
      plates = { style = "royal", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 }, face = "friz", nameSize = 11 } },
      chat = { style = "gold", accent = { 1, 0.8, 0.35 } } },
    { name = "Cytadela Lodowej Korony", hud = { style = "arcice", look = { gradient = "light", blend = 0.35, sat = 0.85, pip = "pipgem", halo = "glow" } },
      plates = { style = "ice", look = { gradient = "light", blend = 0.3, sat = 0.85, mark = "mark_blade", markColor = { 0.6, 0.88, 1 } } },
      chat = { style = "ice", accent = { 0.6, 0.88, 1 } } },
    { name = "Ogniste Czelusci", hud = { style = "arcfire", look = { gradient = "color", color2 = { 1, 0.75, 0.2 }, blend = 0.4, pip = "pipdrop" } },
      plates = { style = "lava", look = { gradient = "color", color2 = { 1, 0.8, 0.25 }, blend = 0.4, halo = "glow", mark = "mark_blade", markColor = { 1, 0.45, 0.1 } } },
      chat = { style = "fire", accent = { 1, 0.6, 0.2 } } },
    { name = "Smocze Leze", hud = { style = "arcdragon", look = { pip = "pipdrop", face = "morpheus" } },
      plates = { style = "dragon", height = 13, look = { mark = "mark_blade", markColor = { 1, 0.5, 0.15 } } },
      chat = { style = "dragon", accent = { 1, 0.55, 0.3 } } },
    { name = "Plaga", hud = { style = "arcspine", look = { sat = 0.8, pip = "pipskull", face = "skurri", colors = { combo = { 0.6, 0.95, 0.3 } } } },
      plates = { style = "skull", look = { sat = 0.8, mark = "mark_chevron", markColor = { 0.6, 1, 0.3 } } },
      chat = { style = "bone", accent = { 0.7, 1, 0.4 } } },
    { name = "Cyberpunk", hud = { style = "sidecyber", look = { gradient = "color", color2 = { 0.3, 1, 1 }, blend = 0.35, sat = 1.3, halo = "glow", pip = "pipbar", pipSize = 18, pipGap = 0 } },
      plates = { style = "cyber", look = { gradient = "color", color2 = { 0.4, 1, 1 }, blend = 0.3, sat = 1.3, halo = "glow", mark = "mark_bracket", markColor = { 0.4, 0.95, 1 } } },
      chat = { style = "cyber", accent = { 0.98, 0.87, 0.15 } } },
    { name = "Gaj Druidow", hud = { style = "arcvine", look = { gradient = "light", blend = 0.2, pip = "pipdrop", colors = { combo = { 0.95, 0.55, 0.75 } } } },
      plates = { style = "vine", height = 13, look = { mark = "mark_blade", markColor = { 0.55, 1, 0.4 } } },
      chat = { style = "vine", accent = { 0.6, 1, 0.45 } } },
    { name = "Swiatlosc", hud = { style = "arcangel", look = { gradient = "light", blend = 0.4, pip = "pipstar", face = "friz" } },
      plates = { style = "wings", look = { gradient = "light", blend = 0.35, mark = "mark_gem", markColor = { 1, 0.9, 0.55 } } },
      chat = { style = "gold", accent = { 1, 0.8, 0.35 } } },
    { name = "Otchlan", hud = { style = "moon", look = { gradient = "color", color2 = { 0.65, 0.4, 1 }, blend = 0.45, pip = "pipstar" } },
      plates = { style = "nebula", look = { gradient = "color", color2 = { 0.7, 0.5, 1 }, blend = 0.4, halo = "glow", mark = "mark_gem", markColor = { 0.75, 0.55, 1 } } },
      chat = { style = "void", accent = { 0.8, 0.5, 1 } } },
    { name = "Runy Tytanow", hud = { style = "arcrune", look = { bright = 1.1, halo = "glow", pip = "pipsquare", face = "friz" } },
      plates = { style = "rune", look = { bright = 1.1, halo = "glow", mark = "mark_chevron", markColor = { 0.5, 0.8, 1 } } },
      chat = { style = "rune", accent = { 0.55, 0.82, 1 } } },
    { name = "Kule wojownika", hud = { style = "orbgold", size = 260, look = { cast = "gold", pip = "pipgem", face = "friz" } },
      plates = { style = "gold", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 } } },
      chat = { style = "royal" } },
    { name = "Minimalizm", hud = { style = "pixel", look = { gradient = "none", gloss = 0, sweep = 0, spark = 0.25, health = 0.75, second = 0.6, third = 0.7, pip = "pipsquare", pipSize = 16 } },
      plates = { style = "pixel", height = 9, shadow = 0.5, look = { gradient = "none", gloss = 0, sweep = 0, spark = 0.25, mark = "mark_arrow", nameSize = 11 } },
      chat = { style = "clean" } },
    { name = "Neonowa ulica", hud = { style = "sideneon", look = { gradient = "color", color2 = { 1, 0.3, 0.8 }, blend = 0.4, sat = 1.3, halo = "glow", cast = "sideglitch", pip = "pipbar", pipGap = 0 } },
      plates = { style = "neonsign", height = 13, look = { gradient = "color", color2 = { 1, 0.35, 0.8 }, blend = 0.35, sat = 1.3, mark = "mark_chevron", markColor = { 1, 0.3, 0.8 } } },
      chat = { style = "neon", accent = { 1, 0.4, 0.8 } } },
    { name = "Haker", hud = { style = "sidedata", look = { gradient = "none", halo = "glow", cast = "sidecircuit", pip = "pipsquare", colors = { combo = { 0.4, 1, 0.55 } } } },
      plates = { style = "data", look = { gradient = "none", halo = "glow", cast = "circuit", mark = "mark_bracket", markColor = { 0.45, 1, 0.6 } } },
      chat = { style = "circuit", accent = { 0.55, 1, 0.6 } } },
    { name = "Hologram", hud = { style = "sideholo", look = { gradient = "light", blend = 0.3, back = 0.7, halo = "glow", power = "sidehud", pip = "pipbar", pipGap = 0 } },
      plates = { style = "holo", look = { gradient = "light", blend = 0.3, back = 0.7, mark = "mark_bracket", markColor = { 0.4, 0.95, 1 } } },
      chat = { style = "holo", accent = { 0.45, 0.95, 1 } } },
    { name = "Mecha", hud = { style = "sidemech", look = { cast = "sidereactor", pip = "pipsquare" } },
      plates = { style = "mech", look = { cast = "reactor", mark = "mark_chevron", markColor = { 1, 0.6, 0.2 } } },
      chat = { style = "steel", accent = { 0.85, 0.9, 1 } } },
    { name = "Miecze swietlne", hud = { style = "sidesaber", look = { gradient = "none", sat = 1.3, halo = "glow", pip = "pip" } },
      plates = { style = "saber", look = { gradient = "none", sat = 1.3, halo = "glow", mark = "mark_arrow", markColor = { 0.7, 0.85, 1 } } },
      chat = { style = "glass" } },
    { name = "Feniks", hud = { style = "sidephoenix", look = { gradient = "color", color2 = { 1, 0.75, 0.2 }, blend = 0.35, pip = "pipdrop", face = "friz" } },
      plates = { style = "phoenix", look = { gradient = "color", color2 = { 1, 0.8, 0.25 }, blend = 0.35, mark = "mark_blade", markColor = { 1, 0.6, 0.15 } } },
      chat = { style = "fire", accent = { 1, 0.6, 0.2 } } },
    { name = "Pustka", hud = { style = "sidevoid", look = { gradient = "color", color2 = { 0.65, 0.3, 1 }, blend = 0.4, halo = "glow", pip = "pipskull", colors = { combo = { 0.75, 0.4, 1 } } } },
      plates = { style = "void", look = { gradient = "color", color2 = { 0.65, 0.3, 1 }, blend = 0.35, halo = "glow", mark = "mark_gem", markColor = { 0.8, 0.4, 1 } } },
      chat = { style = "void", accent = { 0.8, 0.5, 1 } } },
    { name = "Kule plazmy", hud = { style = "orbplasma", size = 260, look = { cast = "plasma", halo = "glow", pip = "pip" } },
      plates = { style = "plasma", look = { halo = "glow", mark = "mark_gem", markColor = { 0.75, 0.55, 1 } } },
      chat = { style = "neon", accent = { 1, 0.4, 0.8 } } },
    { name = "Mgla", hud = { style = "mistbar", look = { gradient = "light", blend = 0.25, tone = 0.2 } },
      plates = { style = "mistbar", look = { gradient = "light", blend = 0.25, tone = 0.2, big = 1.1, fade = 0.8 } },
      chat = { style = "soft" } },
    { name = "Siec swiatla", hud = { style = "sidetron", look = { gradient = "light", blend = 0.25, sat = 1.2, halo = "glow", pip = "pipbar", pipGap = 0 } },
      plates = { style = "tron", look = { gradient = "light", blend = 0.25, sat = 1.2, mark = "mark_bracket", markColor = { 0.45, 0.95, 1 } } },
      chat = { style = "tron", accent = { 0.45, 0.95, 1 } } },
    { name = "Retrofala", hud = { style = "sideretro", look = { gradient = "color", color2 = { 1, 0.4, 0.8 }, blend = 0.4, sat = 1.2, halo = "glow", pip = "pipbar" } },
      plates = { style = "retrowave", look = { gradient = "color", color2 = { 1, 0.4, 0.8 }, blend = 0.35, sat = 1.2, mark = "mark_chevron", markColor = { 0.4, 0.95, 1 } } },
      chat = { style = "retro", accent = { 1, 0.45, 0.85 } } },
    { name = "Toksyna", hud = { style = "sidetoxic", look = { gradient = "light", blend = 0.25, halo = "glow", pip = "pipdrop", colors = { combo = { 0.5, 1, 0.2 } } } },
      plates = { style = "toxic", look = { gradient = "light", blend = 0.25, mark = "mark_blade", markColor = { 0.55, 1, 0.25 } } },
      chat = { style = "toxic", accent = { 0.6, 1, 0.3 } } },
    { name = "Krwawa lowczyni", hud = { style = "sideblood", look = { bright = 1.05, pip = "pipdrop", colors = { combo = { 1, 0.1, 0.1 } } } },
      plates = { style = "blood", look = { mark = "mark_blade", markColor = { 1, 0.15, 0.1 } } },
      chat = { style = "blood", accent = { 1, 0.3, 0.3 } } },
    { name = "Demon", hud = { style = "sidedemon", look = { pip = "pipskull", face = "morpheus" } },
      plates = { style = "demon", look = { mark = "mark_chevron", markColor = { 1, 0.5, 0.1 } } },
      chat = { style = "dragon", accent = { 1, 0.55, 0.3 } } },
    { name = "Bambusowy gaj", hud = { style = "sidebamboo", look = { gradient = "light", blend = 0.2, pip = "pipdrop", colors = { combo = { 0.55, 1, 0.35 } } } },
      plates = { style = "bamboo", look = { mark = "mark_arrow", markColor = { 0.6, 1, 0.4 } } },
      chat = { style = "wood" } },
    { name = "Ocean", hud = { style = "sideocean", look = { gradient = "light", blend = 0.25, pip = "pip" } },
      plates = { style = "ocean", look = { mark = "mark_gem", markColor = { 0.55, 0.9, 1 } } },
      chat = { style = "ice", accent = { 0.6, 0.88, 1 } } },
    { name = "Kule ognia", hud = { style = "orbfire", size = 260, look = { cast = "staff", pip = "pipdrop" } },
      plates = { style = "staff", look = { mark = "mark_gem", markColor = { 1, 0.6, 0.2 } } },
      chat = { style = "fire", accent = { 1, 0.6, 0.2 } } },
    { name = "Kule smoka", hud = { style = "orbdragon", size = 260, look = { cast = "dragon", pip = "pipdrop", face = "friz" } },
      plates = { style = "castle", look = { mark = "mark_blade", markColor = { 1, 0.6, 0.3 } } },
      chat = { style = "dragon", accent = { 1, 0.55, 0.3 } } },
    { name = "Kule reaktora", hud = { style = "orbreactor", size = 260, look = { cast = "gaugebar", pip = "pipsquare" } },
      plates = { style = "gaugebar", look = { mark = "mark_bracket", markColor = { 1, 0.75, 0.1 } } },
      chat = { style = "steel", accent = { 0.85, 0.9, 1 } } },
    { name = "Zloty wiek", hud = { style = "sidegoldwing", look = { gradient = "light", blend = 0.25, pip = "pipgem", face = "friz" } },
      plates = { style = "goldwing", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 } } },
      chat = { style = "laurel", accent = { 1, 0.85, 0.4 } } },
    { name = "Czarne zloto", hud = { style = "sidegoldink", look = { pip = "pipgem", face = "friz" } },
      plates = { style = "goldink", look = { mark = "mark_bracket", markColor = { 1, 0.8, 0.35 } } },
      chat = { style = "goldink", accent = { 1, 0.8, 0.35 } } },
    { name = "Stalowa twierdza", hud = { style = "sideplate", look = { sat = 0.9, pip = "pipsquare" } },
      plates = { style = "steelplate", look = { sat = 0.9, mark = "mark_chevron", markColor = { 0.8, 0.88, 1 } } },
      chat = { style = "plate", accent = { 0.85, 0.9, 1 } } },
    { name = "Ciemna stal", hud = { style = "sidedarksteel", look = { pip = "pipsquare", colors = { combo = { 1, 0.4, 0.12 } } } },
      plates = { style = "darksteel", look = { mark = "mark_chevron", markColor = { 1, 0.4, 0.12 } } },
      chat = { style = "darksteel", accent = { 1, 0.5, 0.25 } } },
    { name = "Samuraj", hud = { style = "sidesamurai", look = { gradient = "none", sat = 1.2, pip = "pipbar", pipGap = 0, colors = { combo = { 1, 0.15, 0.18 } } } },
      plates = { style = "samurai", look = { gradient = "none", sat = 1.2, mark = "mark_bracket", markColor = { 1, 0.2, 0.22 } } },
      chat = { style = "samurai", accent = { 1, 0.35, 0.35 } } },
    { name = "Nocne miasto", hud = { style = "sidecity", look = { gradient = "color", color2 = { 1, 0.35, 0.8 }, blend = 0.3, sat = 1.2, halo = "glow", pip = "pipbar", pipGap = 0 } },
      plates = { style = "city", look = { gradient = "color", color2 = { 1, 0.35, 0.8 }, blend = 0.3, sat = 1.2, mark = "mark_chevron", markColor = { 0.4, 0.95, 1 } } },
      chat = { style = "city", accent = { 1, 0.45, 0.85 } } },
    { name = "Kule krola", hud = { style = "orbcrown", size = 260, look = { cast = "filigree", pip = "pipgem", face = "friz" } },
      plates = { style = "filigree", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 } } },
      chat = { style = "filigree", accent = { 1, 0.8, 0.35 } } },
    { name = "Kule z chromu", hud = { style = "orbchrome", size = 260, look = { cast = "chrome", pip = "pip" } },
      plates = { style = "chrome", look = { mark = "mark_arrow", markColor = { 0.6, 0.95, 1 } } },
      chat = { style = "chrome", accent = { 0.8, 0.9, 1 } } },
    { name = "Kule alarmowe", hud = { style = "orbhazard", size = 260, look = { cast = "hazard", pip = "pipbar", pipGap = 0 } },
      plates = { style = "hazard", look = { mark = "mark_bracket", markColor = { 1, 0.86, 0.1 } } },
      chat = { style = "hazard", accent = { 1, 0.86, 0.1 } } },
    { name = "Neonowa czaszka", hud = { style = "sideneonskull", look = { sat = 1.2, halo = "glow", pip = "pipskull", colors = { combo = { 0.6, 1, 0.25 } } } },
      plates = { style = "neonskull", look = { sat = 1.2, mark = "mark_chevron", markColor = { 0.6, 1, 0.25 } } },
      chat = { style = "neon", accent = { 0.6, 1, 0.35 } } },
    { name = "Neonowe skrzydla", hud = { style = "sideneonwing", look = { gradient = "light", blend = 0.25, sat = 1.2, halo = "glow", pip = "pipdrop", colors = { combo = { 1, 0.3, 0.8 } } } },
      plates = { style = "neonwing", look = { gradient = "light", blend = 0.25, sat = 1.2, mark = "mark_arrow", markColor = { 0.3, 0.92, 1 } } },
      chat = { style = "neon", accent = { 1, 0.4, 0.8 } } },
    { name = "Nitro", hud = { style = "sidenitro", look = { gradient = "none", sat = 1.2, halo = "glow", pip = "pipbar", pipGap = 0, colors = { combo = { 1, 0.45, 0.08 } } } },
      plates = { style = "nitro", look = { gradient = "none", sat = 1.2, mark = "mark_chevron", markColor = { 1, 0.5, 0.1 } } },
      chat = { style = "glitch", accent = { 1, 0.6, 0.2 } } },
    { name = "Arkada", hud = { style = "orbarcade", size = 260, look = { gradient = "none", sat = 1.2, cast = "arcade", pip = "pipsquare" } },
      plates = { style = "arcade", look = { gradient = "none", sat = 1.2, mark = "mark_arrow", markColor = { 0.6, 1, 0.25 } } },
      chat = { style = "retro", accent = { 0.6, 1, 0.35 } } },
    { name = "Neonowy ogien", hud = { style = "sideneonfire", look = { gradient = "color", color2 = { 1, 0.35, 0.75 }, blend = 0.25, sat = 1.2, halo = "glow", pip = "pipdrop" } },
      plates = { style = "neonfire", look = { gradient = "color", color2 = { 1, 0.7, 0.2 }, blend = 0.25, sat = 1.2, mark = "mark_blade", markColor = { 1, 0.4, 0.75 } } },
      chat = { style = "neon", accent = { 1, 0.65, 0.2 } } },
    { name = "Terminal", hud = { style = "sideterminal", look = { gradient = "none", halo = "glow", pip = "pipbar", pipGap = 0, colors = { combo = { 0.3, 1, 0.45 } } } },
      plates = { style = "terminal", look = { gradient = "none", mark = "mark_bracket", markColor = { 0.3, 1, 0.45 } } },
      chat = { style = "terminal", accent = { 0.4, 1, 0.5 } } },
    { name = "Kod binarny", hud = { style = "sidebinary", look = { gradient = "light", blend = 0.2, halo = "glow", pip = "pipsquare", colors = { combo = { 0.3, 1, 0.45 } } } },
      plates = { style = "binary", look = { gradient = "light", blend = 0.2, mark = "mark_chevron", markColor = { 0.3, 1, 0.45 } } },
      chat = { style = "binary", accent = { 0.4, 1, 0.5 } } },
    { name = "Zapora", hud = { style = "sidefirewall", look = { gradient = "color", color2 = { 1, 0.7, 0.2 }, blend = 0.2, pip = "pipsquare", colors = { combo = { 1, 0.65, 0.15 } } } },
      plates = { style = "firewall", look = { mark = "mark_chevron", markColor = { 1, 0.6, 0.15 } } },
      chat = { style = "firewall", accent = { 1, 0.7, 0.25 } } },
    { name = "Oko AI", hud = { style = "orbaieye", size = 260, look = { cast = "aieye", pip = "pip", colors = { combo = { 1, 0.15, 0.1 } } } },
      plates = { style = "aieye", look = { mark = "mark_arrow", markColor = { 1, 0.25, 0.2 } } },
      chat = { style = "aieye", accent = { 1, 0.4, 0.35 } } },
    { name = "Haker w kapturze", hud = { style = "sidehacker", look = { gradient = "light", blend = 0.2, sat = 1.1, halo = "glow", pip = "pipsquare", colors = { combo = { 0.3, 0.92, 1 } } } },
      plates = { style = "hacker", look = { gradient = "light", blend = 0.2, sat = 1.1, mark = "mark_bracket", markColor = { 0.3, 0.92, 1 } } },
      chat = { style = "hacker", accent = { 0.4, 0.92, 1 } } },
    { name = "Blad krytyczny", hud = { style = "sidecritical", look = { gradient = "none", sat = 1.2, halo = "glow", pip = "pipsquare", colors = { combo = { 1, 0.2, 0.2 } } } },
      plates = { style = "critical", look = { gradient = "none", sat = 1.2, mark = "mark_bracket", markColor = { 1, 0.25, 0.25 } } },
      chat = { style = "critical", accent = { 1, 0.4, 0.4 } } },
    { name = "Rozpad danych", hud = { style = "sidedatamosh", look = { gradient = "color", color2 = { 0.6, 0.35, 1 }, blend = 0.25, sat = 1.2, pip = "pipsquare", colors = { combo = { 0.2, 1, 0.55 } } } },
      plates = { style = "datamosh", look = { gradient = "color", color2 = { 0.6, 0.35, 1 }, blend = 0.25, sat = 1.2, mark = "mark_chevron", markColor = { 0.2, 0.95, 1 } } },
      chat = { style = "datamosh", accent = { 0.3, 0.95, 1 } } },
    { name = "Kaseta VHS", hud = { style = "sidevhs", look = { gradient = "light", blend = 0.2, sat = 0.9, pip = "pip", colors = { combo = { 1, 0.25, 0.65 } } } },
      plates = { style = "vhs", look = { gradient = "light", blend = 0.2, sat = 0.9, mark = "mark_arrow", markColor = { 1, 0.3, 0.65 } } },
      chat = { style = "vhs", accent = { 1, 0.45, 0.75 } } },
    { name = "Pociety obraz", hud = { style = "orbsliced", size = 260, look = { gradient = "none", sat = 1.2, cast = "sliced", pip = "pipbar", pipGap = 0, colors = { combo = { 0.2, 0.95, 1 } } } },
      plates = { style = "sliced", look = { gradient = "none", sat = 1.2, mark = "mark_chevron", markColor = { 1, 0.2, 0.65 } } },
      chat = { style = "sliced", accent = { 0.4, 0.95, 1 } } },
    { name = "Brak sygnalu", hud = { style = "sidenosignal", look = { gradient = "none", pip = "pipsquare" } },
      plates = { style = "nosignal", look = { gradient = "none", mark = "mark_bracket", markColor = { 0.9, 0.9, 0.9 } } },
      chat = { style = "nosignal", accent = { 0.9, 0.9, 0.3 } } },
    { name = "Niebieski ekran", hud = { style = "sidebluescreen", look = { gradient = "none", sat = 1.1, pip = "pipsquare", colors = { combo = { 0.85, 0.93, 1 } } } },
      plates = { style = "bluescreen", look = { gradient = "none", sat = 1.1, mark = "mark_bracket", markColor = { 0.4, 0.65, 1 } } },
      chat = { style = "bluescreen", accent = { 0.6, 0.8, 1 } } },
    { name = "Peknieta matryca", hud = { style = "orbcracked", size = 260, look = { gradient = "light", blend = 0.2, cast = "cracked", pip = "pipgem", colors = { combo = { 0.6, 0.4, 1 } } } },
      plates = { style = "cracked", look = { gradient = "light", blend = 0.2, mark = "mark_blade", markColor = { 0.8, 0.92, 1 } } },
      chat = { style = "cracked", accent = { 0.7, 0.9, 1 } } },
    { name = "Zaklocona fala", hud = { style = "sidewaveform", look = { gradient = "none", sat = 1.2, halo = "glow", pip = "pipbar", pipGap = 0, colors = { combo = { 0.25, 1, 0.45 } } } },
      plates = { style = "waveform", look = { gradient = "none", sat = 1.2, mark = "mark_chevron", markColor = { 0.25, 1, 0.45 } } },
      chat = { style = "waveform", accent = { 0.4, 1, 0.55 } } },
    { name = "Zly sektor", hud = { style = "sidebadsector", look = { gradient = "none", pip = "pipsquare", colors = { combo = { 1, 0.25, 0.25 } } } },
      plates = { style = "badsector", look = { gradient = "none", mark = "mark_arrow", markColor = { 0.2, 0.75, 1 } } },
      chat = { style = "badsector", accent = { 0.35, 0.7, 1 } } },
    { name = "Zawieszone okna", hud = { style = "orbfrozen", size = 260, look = { gradient = "none", cast = "frozen", pip = "pipsquare", colors = { combo = { 1, 0.2, 0.2 } } } },
      plates = { style = "frozen", look = { gradient = "none", mark = "mark_arrow", markColor = { 0.85, 0.88, 0.95 } } },
      chat = { style = "frozen", accent = { 0.6, 0.75, 1 } } },
    { name = "Karmazynowa stal", hud = { style = "sidecrimson", look = { blend = 0.45, pip = "pipgem", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "crimson", look = { blend = 0.45, mark = "mark_blade", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "crimson", accent = { 1, 0.25, 0.2 } } },
    { name = "Wampir", hud = { style = "sidevampire", look = { blend = 0.45, pip = "pipdrop", face = "morpheus", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "vampire", look = { blend = 0.45, mark = "mark_gem", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "vampire", accent = { 1, 0.25, 0.2 } } },
    { name = "Magma", hud = { style = "sidemagma", look = { blend = 0.45, pip = "pipdrop", halo = "glow", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "magma", look = { blend = 0.45, mark = "mark_chevron", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "magma", accent = { 1, 0.25, 0.2 } } },
    { name = "Krwawy rytual", hud = { style = "orbritual", size = 260, look = { blend = 0.45, pip = "pipgem", cast = "ritual", face = "morpheus", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "ritual", look = { blend = 0.45, mark = "mark_gem", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "ritual", accent = { 1, 0.25, 0.2 } } },
    { name = "Kosiarz", hud = { style = "sidereaper", look = { blend = 0.45, pip = "pipskull", face = "friz", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "reaper", look = { blend = 0.45, mark = "mark_blade", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "reaper", accent = { 1, 0.25, 0.2 } } },
    { name = "Rozdarcie", hud = { style = "rend", look = { blend = 0.45, pip = "pipskull", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "rend", look = { blend = 0.45, mark = "mark_chevron", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "rend", accent = { 1, 0.25, 0.2 } } },
    { name = "Kruk", hud = { style = "sideraven", look = { blend = 0.45, pip = "pipgem", face = "friz", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "raven", look = { blend = 0.45, mark = "mark_blade", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "raven", accent = { 1, 0.25, 0.2 } } },
    { name = "Drut kolczasty", hud = { style = "sidebarbed", look = { blend = 0.45, pip = "pipskull", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "barbed", look = { blend = 0.45, mark = "mark_chevron", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "barbed", accent = { 1, 0.25, 0.2 } } },
    { name = "Zacmienie", hud = { style = "orbeclipse", size = 260, look = { blend = 0.45, pip = "pip", cast = "eclipse", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "eclipse", look = { blend = 0.45, mark = "mark_gem", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "eclipse", accent = { 1, 0.25, 0.2 } } },
    { name = "Slepia bestii", hud = { style = "orbgaze", size = 260, look = { blend = 0.45, pip = "pipdrop", cast = "gaze", face = "morpheus", colors = { cast = { 0.9, 0.25, 0.1 }, combo = { 0.9, 0.06, 0.06 } } } },
      plates = { style = "gaze", look = { blend = 0.45, mark = "mark_blade", markColor = { 1, 0.12, 0.08 }, colors = { cast = { 0.9, 0.25, 0.1 } } } },
      chat = { style = "gaze", accent = { 1, 0.25, 0.2 } } },
    -- 1.16.0: neonowe
    { name = "Neon: Blyskawica", hud = { style = "sidevoltaic", look = { gradient = "color", color2 = {0.5, 0.55, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.25, 0.85, 1.0}, combo = {0.25, 0.85, 1.0} } } },
      plates = { style = "voltaic", look = { gradient = "color", color2 = {0.5, 0.55, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.25, 0.85, 1.0}, colors = { cast = {0.25, 0.85, 1.0} } } },
      chat = { style = "voltaic", accent = {0.3, 0.9, 1.0} } },
    { name = "Neon: Pulsar", hud = { style = "sidepulsar", look = { gradient = "color", color2 = {0.55, 0.25, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {1.0, 0.22, 0.78}, combo = {1.0, 0.22, 0.78} } } },
      plates = { style = "pulsar", look = { gradient = "color", color2 = {0.55, 0.25, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {1.0, 0.22, 0.78}, colors = { cast = {1.0, 0.22, 0.78} } } },
      chat = { style = "pulsar", accent = {1.0, 0.3, 0.82} } },
    { name = "Neon: Pryzmat", hud = { style = "sidespectra", look = { gradient = "color", color2 = {0.3, 0.88, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.88, 0.42, 1.0}, combo = {0.88, 0.42, 1.0} } } },
      plates = { style = "spectra", look = { gradient = "color", color2 = {0.3, 0.88, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.88, 0.42, 1.0}, colors = { cast = {0.88, 0.42, 1.0} } } },
      chat = { style = "spectra", accent = {1.0, 0.52, 0.88} } },
    { name = "Neon: Smuga jonowa", hud = { style = "sideiontrail", look = { gradient = "color", color2 = {0.15, 0.6, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.2, 1.0, 0.8}, combo = {0.2, 1.0, 0.8} } } },
      plates = { style = "iontrail", look = { gradient = "color", color2 = {0.15, 0.6, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.2, 1.0, 0.8}, colors = { cast = {0.2, 1.0, 0.8} } } },
      chat = { style = "iontrail", accent = {0.25, 0.95, 0.85} } },
    { name = "Neon: Iskry", hud = { style = "sideblitzen", look = { gradient = "color", color2 = {1.0, 0.45, 0.1}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {1.0, 0.82, 0.25}, combo = {1.0, 0.82, 0.25} } } },
      plates = { style = "blitzen", look = { gradient = "color", color2 = {1.0, 0.45, 0.1}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {1.0, 0.82, 0.25}, colors = { cast = {1.0, 0.82, 0.25} } } },
      chat = { style = "blitzen", accent = {1.0, 0.75, 0.3} } },
    { name = "Neon: Szesciokaty", hud = { style = "sidelumen", look = { gradient = "color", color2 = {0.2, 0.9, 0.55}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.55, 1.0, 0.3}, combo = {0.55, 1.0, 0.3} } } },
      plates = { style = "lumen", look = { gradient = "color", color2 = {0.2, 0.9, 0.55}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.55, 1.0, 0.3}, colors = { cast = {0.55, 1.0, 0.3} } } },
      chat = { style = "lumen", accent = {0.6, 1.0, 0.35} } },
    { name = "Neon: Fale", hud = { style = "sidechroma", look = { gradient = "color", color2 = {1.0, 0.3, 0.75}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.72, 0.35, 1.0}, combo = {0.72, 0.35, 1.0} } } },
      plates = { style = "chroma", look = { gradient = "color", color2 = {1.0, 0.3, 0.75}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.72, 0.35, 1.0}, colors = { cast = {0.72, 0.35, 1.0} } } },
      chat = { style = "chroma", accent = {0.8, 0.45, 1.0} } },
    { name = "Neon: Korona", hud = { style = "sideradiance", look = { gradient = "color", color2 = {1.0, 0.45, 0.1}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {1.0, 0.78, 0.28}, combo = {1.0, 0.78, 0.28} } } },
      plates = { style = "radiance", look = { gradient = "color", color2 = {1.0, 0.45, 0.1}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {1.0, 0.78, 0.28}, colors = { cast = {1.0, 0.78, 0.28} } } },
      chat = { style = "radiance", accent = {1.0, 0.72, 0.3} } },
    { name = "Neon: Wir", hud = { style = "sidesurge", look = { gradient = "color", color2 = {0.65, 0.3, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.25, 0.65, 1.0}, combo = {0.25, 0.65, 1.0} } } },
      plates = { style = "surge", look = { gradient = "color", color2 = {0.65, 0.3, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.25, 0.65, 1.0}, colors = { cast = {0.25, 0.65, 1.0} } } },
      chat = { style = "surge", accent = {0.35, 0.75, 1.0} } },
    { name = "Neon: Kwazar", hud = { style = "sidequasar", look = { gradient = "color", color2 = {0.65, 0.35, 1.0}, blend = 0.35, sat = 1.25, halo = "glow", pip = "pipbar", pipGap = 0, colors = { cast = {0.72, 0.9, 1.0}, combo = {0.72, 0.9, 1.0} } } },
      plates = { style = "quasar", look = { gradient = "color", color2 = {0.65, 0.35, 1.0}, blend = 0.3, sat = 1.25, mark = "mark_chevron", markColor = {0.72, 0.9, 1.0}, colors = { cast = {0.72, 0.9, 1.0} } } },
      chat = { style = "quasar", accent = {0.8, 0.85, 1.0} } },
    { name = "Pryzmat: Aurora", hud = { style = "sideprismaurora", look = { gradient = "color", color2 = { 0.3, 0.92, 1 }, blend = 0.32, sat = 1.1, halo = "glow", pip = "pip", pipGap = 4, colors = { cast = { 0.92, 0.4, 1 }, combo = { 0.92, 0.4, 1 } } } },
      plates = { style = "prismaurora", height = 13, look = { gradient = "color", color2 = { 0.3, 0.92, 1 }, blend = 0.28, sat = 1.1, halo = "glow", mark = "none", markColor = { 0.92, 0.4, 1 }, colors = { cast = { 0.92, 0.4, 1 } } } },
      chat = { style = "prismaurora", border = 1, alpha = 0.7, shine = 0.7, accent = { 0.92, 0.4, 1 } } },
    { name = "Pryzmat: Orbity", hud = { style = "sideprismorbit", look = { gradient = "color", color2 = { 0.94, 0.4, 1 }, blend = 0.32, sat = 1.1, halo = "glow", pip = "pip", pipGap = 4, colors = { cast = { 0.5, 0.85, 1 }, combo = { 0.5, 0.85, 1 } } } },
      plates = { style = "prismorbit", height = 13, look = { gradient = "color", color2 = { 0.94, 0.4, 1 }, blend = 0.28, sat = 1.1, halo = "glow", mark = "none", markColor = { 0.5, 0.85, 1 }, colors = { cast = { 0.5, 0.85, 1 } } } },
      chat = { style = "prismorbit", border = 1, alpha = 0.7, shine = 0.7, accent = { 0.5, 0.85, 1 } } },
    { name = "Pryzmat: Fala", hud = { style = "sideprismwave", look = { gradient = "color", color2 = { 0.7, 0.4, 1 }, blend = 0.32, sat = 1.1, halo = "glow", pip = "pip", pipGap = 4, colors = { cast = { 0.35, 1, 0.85 }, combo = { 0.35, 1, 0.85 } } } },
      plates = { style = "prismwave", height = 13, look = { gradient = "color", color2 = { 0.7, 0.4, 1 }, blend = 0.28, sat = 1.1, halo = "glow", mark = "none", markColor = { 0.35, 1, 0.85 }, colors = { cast = { 0.35, 1, 0.85 } } } },
      chat = { style = "prismwave", border = 1, alpha = 0.7, shine = 0.7, accent = { 0.35, 1, 0.85 } } },
    { name = "Pryzmat: Lotos", hud = { style = "sideprismlotus", look = { gradient = "color", color2 = { 0.45, 0.85, 1 }, blend = 0.32, sat = 1.1, halo = "glow", pip = "pip", pipGap = 4, colors = { cast = { 1, 0.45, 0.75 }, combo = { 1, 0.45, 0.75 } } } },
      plates = { style = "prismlotus", height = 13, look = { gradient = "color", color2 = { 0.45, 0.85, 1 }, blend = 0.28, sat = 1.1, halo = "glow", mark = "none", markColor = { 1, 0.45, 0.75 }, colors = { cast = { 1, 0.45, 0.75 } } } },
      chat = { style = "prismlotus", border = 1, alpha = 0.7, shine = 0.7, accent = { 1, 0.45, 0.75 } } },
    { name = "Pryzmat: Perly", hud = { style = "sideprismpearl", look = { gradient = "color", color2 = { 0.35, 0.95, 1 }, blend = 0.32, sat = 1.1, halo = "glow", pip = "pip", pipGap = 4, colors = { cast = { 0.85, 0.72, 1 }, combo = { 0.85, 0.72, 1 } } } },
      plates = { style = "prismpearl", height = 13, look = { gradient = "color", color2 = { 0.35, 0.95, 1 }, blend = 0.28, sat = 1.1, halo = "glow", mark = "none", markColor = { 0.85, 0.72, 1 }, colors = { cast = { 0.85, 0.72, 1 } } } },
      chat = { style = "prismpearl", border = 1, alpha = 0.7, shine = 0.7, accent = { 0.85, 0.72, 1 } } },
}

-- Co poza look nalezy do wygladu i trafia do wlasnych zestawow.
local PARTS = {
    hud = { "style", "size", "font", "shadow", "fx", "color", "numbers" },
    plates = { "style", "width", "height", "shadow", "fx" },
    chat = { "style", "border", "alpha", "trim", "shine", "color", "frame", "frameColor", "accent", "face", "outline" },
}
local MODULES = { "hud", "plates", "chat" }
ns.undo = nil

local function capture(module)
    local cfg, out = ns.db[module], {}
    for _, k in ipairs(PARTS[module]) do out[k] = ns.Copy(cfg[k]) end
    out.look = ns.Copy(cfg.look)
    return out
end

local function captureAll()
    local out = {}
    for _, m in ipairs(MODULES) do out[m] = capture(m) end
    return out
end

-- Nadpisuje kopie ustawien domyslnych; pol spoza domyslnych (np. z nowszej wersji) nie przenosi.
local function merge(t, from)
    for k, v in pairs(from) do
        if type(t[k]) == "table" and type(v) == "table" then merge(t[k], v)
        elseif t[k] ~= nil and type(t[k]) == type(v) then t[k] = v end
    end
end

local function validValue(v, base)
    if type(v) ~= type(base) then return false end
    if type(base) == "table" then
        if type(base[1]) == "number" then                 -- kolor: trzy skonczone liczby
            for i = 1, 3 do
                if type(v[i]) ~= "number" or v[i] ~= v[i] then return false end
            end
        end
    elseif type(base) == "number" and v ~= v then
        return false
    end
    return true
end

local function apply(module, set)
    local cfg, base = ns.db[module], ns.defaults[module]
    for _, k in ipairs(PARTS[module]) do
        local v = set[k]
        if not validValue(v, base[k]) then v = base[k] end
        cfg[k] = ns.Copy(v)
    end
    if base.look then
        local look = ns.Copy(base.look)
        merge(look, type(set.look) == "table" and set.look or {})
        cfg.look = look
    end
    ns.CheckStyles()
end

local function refresh()
    ns.ApplyHud()
    ns.ApplyPlates()
    ns.ApplyChat()
    ns.RefreshHandles()
end

local function captureMany(which)
    local out = {}
    if which == "both" then
        for _, m in ipairs(MODULES) do out[m] = capture(m) end
    elseif PARTS[which] then
        out[which] = capture(which)
    end
    return out
end

-- which: hud, plates, chat albo both (wszystko, co jest w zestawie)
function ns.UseSet(set, which)
    ns.undo = captureMany(which)
    for _, m in ipairs(MODULES) do
        if set[m] and (which == "both" or which == m) then apply(m, set[m]) end
    end
    refresh()
end

function ns.Undo()
    local last = ns.undo
    if not last then return end
    ns.undo = nil
    for _, m in ipairs(MODULES) do
        if last[m] then apply(m, last[m]) end                 -- tylko moduly, ktore zestaw zmienil
    end
    refresh()
end

function ns.ResetLook(module)
    ns.undo = { [module] = capture(module) }
    ns.db[module].look = ns.Copy(ns.defaults[module].look)
    refresh()
end

-- Wlasne zestawy sa wspolne dla wszystkich postaci na koncie.
function ns.SaveSet(name)
    name = (name or ""):gsub("|", ""):match("^%s*(.-)%s*$")
    if name == "" then return end
    BystanderViewDB.sets[name] = captureAll()
    return name
end

function ns.SetNames()
    local list = {}
    for name in pairs(BystanderViewDB.sets) do list[#list + 1] = name end
    table.sort(list)
    return list
end

-- Styl usuniety, wpisany recznie albo innego rodzaju niz glowny wraca do bezpiecznego.
function ns.CheckStyles()
    local hud, plates = ns.db.hud, ns.db.plates
    if not ns.StyleOf(hud.style) then hud.style = "arc" end
    if not ns.PlateStyle(plates.style) then plates.style = "soft" end
    if not ns.StyleOf(hud.look.power) then hud.look.power = "same" end
    if not ns.StyleOf(hud.look.cast) then hud.look.cast = "same" end
    if not ns.ChatStyle(ns.db.chat.style) then ns.db.chat.style = "soft" end
    if not ns.PlateStyle(plates.look.cast) then plates.look.cast = "same" end
    local pip, mark = hud.look.pip, plates.look.mark
    if not (pip == "pip" or pip == "pipgem" or pip == "pipsquare" or pip == "pipstar" or pip == "pipdrop" or pip == "pipskull" or pip == "pipbar") then
        hud.look.pip = "pip"
    end
    if not (mark == "none" or mark == "mark_arrow" or mark == "mark_chevron" or mark == "mark_bracket" or mark == "mark_blade" or mark == "mark_gem") then
        plates.look.mark = "none"
    end
end
