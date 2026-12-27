-- BystanderView - wyglad do dopracowania: ustawienia wspolne dla HUD-a i nameplate'ow, czcionki i zestawy
local ADDON, ns = ...

local pairs, type = pairs, type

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
    { name = "Domyslny", hud = { style = "arc" }, plates = { style = "soft" } },
    { name = "Korona", hud = { style = "arcgold", look = { pip = "pipgem", face = "friz", power = "arcsteel" } },
      plates = { style = "royal", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 }, face = "friz", nameSize = 11 } } },
    { name = "Cytadela Lodowej Korony", hud = { style = "arcice", look = { gradient = "light", blend = 0.35, sat = 0.85, pip = "pipgem", halo = "glow" } },
      plates = { style = "ice", look = { gradient = "light", blend = 0.3, sat = 0.85, mark = "mark_blade", markColor = { 0.6, 0.88, 1 } } } },
    { name = "Ogniste Czelusci", hud = { style = "arcfire", look = { gradient = "color", color2 = { 1, 0.75, 0.2 }, blend = 0.4, pip = "pipdrop" } },
      plates = { style = "lava", look = { gradient = "color", color2 = { 1, 0.8, 0.25 }, blend = 0.4, halo = "glow", mark = "mark_blade", markColor = { 1, 0.45, 0.1 } } } },
    { name = "Smocze Leze", hud = { style = "arcdragon", look = { pip = "pipdrop", face = "morpheus" } },
      plates = { style = "dragon", height = 13, look = { mark = "mark_blade", markColor = { 1, 0.5, 0.15 } } } },
    { name = "Plaga", hud = { style = "arcspine", look = { sat = 0.8, pip = "pipskull", face = "skurri", colors = { combo = { 0.6, 0.95, 0.3 } } } },
      plates = { style = "skull", look = { sat = 0.8, mark = "mark_chevron", markColor = { 0.6, 1, 0.3 } } } },
    { name = "Cyberpunk", hud = { style = "sidecyber", look = { gradient = "color", color2 = { 0.3, 1, 1 }, blend = 0.35, sat = 1.3, halo = "glow", pip = "pipbar", pipSize = 18, pipGap = 0 } },
      plates = { style = "cyber", look = { gradient = "color", color2 = { 0.4, 1, 1 }, blend = 0.3, sat = 1.3, halo = "glow", mark = "mark_bracket", markColor = { 0.4, 0.95, 1 } } } },
    { name = "Gaj Druidow", hud = { style = "arcvine", look = { gradient = "light", blend = 0.2, pip = "pipdrop", colors = { combo = { 0.95, 0.55, 0.75 } } } },
      plates = { style = "vine", height = 13, look = { mark = "mark_blade", markColor = { 0.55, 1, 0.4 } } } },
    { name = "Swiatlosc", hud = { style = "arcangel", look = { gradient = "light", blend = 0.4, pip = "pipstar", face = "friz" } },
      plates = { style = "wings", look = { gradient = "light", blend = 0.35, mark = "mark_gem", markColor = { 1, 0.9, 0.55 } } } },
    { name = "Otchlan", hud = { style = "moon", look = { gradient = "color", color2 = { 0.65, 0.4, 1 }, blend = 0.45, pip = "pipstar" } },
      plates = { style = "nebula", look = { gradient = "color", color2 = { 0.7, 0.5, 1 }, blend = 0.4, halo = "glow", mark = "mark_gem", markColor = { 0.75, 0.55, 1 } } } },
    { name = "Runy Tytanow", hud = { style = "arcrune", look = { bright = 1.1, halo = "glow", pip = "pipsquare", face = "friz" } },
      plates = { style = "rune", look = { bright = 1.1, halo = "glow", mark = "mark_chevron", markColor = { 0.5, 0.8, 1 } } } },
    { name = "Kule wojownika", hud = { style = "orbgold", size = 260, look = { cast = "gold", pip = "pipgem", face = "friz" } },
      plates = { style = "gold", look = { mark = "mark_gem", markColor = { 1, 0.8, 0.35 } } } },
    { name = "Minimalizm", hud = { style = "pixel", look = { gradient = "none", gloss = 0, sweep = 0, spark = 0.25, health = 0.75, second = 0.6, third = 0.7, pip = "pipsquare", pipSize = 16 } },
      plates = { style = "pixel", height = 9, shadow = 0.5, look = { gradient = "none", gloss = 0, sweep = 0, spark = 0.25, mark = "mark_arrow", nameSize = 11 } } },
    { name = "Neonowa ulica", hud = { style = "sideneon", look = { gradient = "color", color2 = { 1, 0.3, 0.8 }, blend = 0.4, sat = 1.3, halo = "glow", cast = "sideglitch", pip = "pipbar", pipGap = 0 } },
      plates = { style = "neonsign", height = 13, look = { gradient = "color", color2 = { 1, 0.35, 0.8 }, blend = 0.35, sat = 1.3, mark = "mark_chevron", markColor = { 1, 0.3, 0.8 } } } },
    { name = "Haker", hud = { style = "sidedata", look = { gradient = "none", halo = "glow", cast = "sidecircuit", pip = "pipsquare", colors = { combo = { 0.4, 1, 0.55 } } } },
      plates = { style = "data", look = { gradient = "none", halo = "glow", cast = "circuit", mark = "mark_bracket", markColor = { 0.45, 1, 0.6 } } } },
    { name = "Hologram", hud = { style = "sideholo", look = { gradient = "light", blend = 0.3, back = 0.7, halo = "glow", power = "sidehud", pip = "pipbar", pipGap = 0 } },
      plates = { style = "holo", look = { gradient = "light", blend = 0.3, back = 0.7, mark = "mark_bracket", markColor = { 0.4, 0.95, 1 } } } },
    { name = "Mecha", hud = { style = "sidemech", look = { cast = "sidereactor", pip = "pipsquare" } },
      plates = { style = "mech", look = { cast = "reactor", mark = "mark_chevron", markColor = { 1, 0.6, 0.2 } } } },
    { name = "Miecze swietlne", hud = { style = "sidesaber", look = { gradient = "none", sat = 1.3, halo = "glow", pip = "pip" } },
      plates = { style = "saber", look = { gradient = "none", sat = 1.3, halo = "glow", mark = "mark_arrow", markColor = { 0.7, 0.85, 1 } } } },
    { name = "Feniks", hud = { style = "sidephoenix", look = { gradient = "color", color2 = { 1, 0.75, 0.2 }, blend = 0.35, pip = "pipdrop", face = "friz" } },
      plates = { style = "phoenix", look = { gradient = "color", color2 = { 1, 0.8, 0.25 }, blend = 0.35, mark = "mark_blade", markColor = { 1, 0.6, 0.15 } } } },
    { name = "Pustka", hud = { style = "sidevoid", look = { gradient = "color", color2 = { 0.65, 0.3, 1 }, blend = 0.4, halo = "glow", pip = "pipskull", colors = { combo = { 0.75, 0.4, 1 } } } },
      plates = { style = "void", look = { gradient = "color", color2 = { 0.65, 0.3, 1 }, blend = 0.35, halo = "glow", mark = "mark_gem", markColor = { 0.8, 0.4, 1 } } } },
    { name = "Kule plazmy", hud = { style = "orbplasma", size = 260, look = { cast = "plasma", halo = "glow", pip = "pip" } },
      plates = { style = "plasma", look = { halo = "glow", mark = "mark_gem", markColor = { 0.75, 0.55, 1 } } } },
    { name = "Mgla", hud = { style = "mistbar", look = { gradient = "light", blend = 0.25, tone = 0.2 } },
      plates = { style = "mistbar", look = { gradient = "light", blend = 0.25, tone = 0.2, big = 1.1, fade = 0.8 } } },
}

-- Co poza look nalezy do wygladu i trafia do wlasnych zestawow.
local PARTS = {
    hud = { "style", "size", "font", "shadow", "fx", "color", "numbers" },
    plates = { "style", "width", "height", "shadow", "fx" },
}
ns.undo = nil

local function capture(module)
    local cfg, out = ns.db[module], {}
    for _, k in ipairs(PARTS[module]) do out[k] = cfg[k] end
    out.look = ns.Copy(cfg.look)
    return out
end

-- Nadpisuje kopie ustawien domyslnych; pol spoza domyslnych (np. z nowszej wersji) nie przenosi.
local function merge(t, from)
    for k, v in pairs(from) do
        if type(t[k]) == "table" and type(v) == "table" then merge(t[k], v)
        elseif t[k] ~= nil and type(t[k]) == type(v) then t[k] = v end
    end
end

local function apply(module, set)
    local cfg, base = ns.db[module], ns.defaults[module]
    for _, k in ipairs(PARTS[module]) do
        if set[k] ~= nil then cfg[k] = set[k] else cfg[k] = base[k] end
    end
    local look = ns.Copy(base.look)
    merge(look, set.look or {})
    cfg.look = look
    ns.CheckStyles()
end

local function refresh()
    ns.ApplyHud()
    ns.ApplyPlates()
end

-- which: hud, plates albo both
function ns.UseSet(set, which)
    ns.undo = { hud = capture("hud"), plates = capture("plates") }
    if which ~= "plates" and set.hud then apply("hud", set.hud) end
    if which ~= "hud" and set.plates then apply("plates", set.plates) end
    refresh()
end

function ns.Undo()
    local last = ns.undo
    if not last then return end
    ns.undo = nil
    apply("hud", last.hud)
    apply("plates", last.plates)
    refresh()
end

function ns.ResetLook(module)
    ns.undo = { hud = capture("hud"), plates = capture("plates") }
    ns.db[module].look = ns.Copy(ns.defaults[module].look)
    refresh()
end

-- Wlasne zestawy sa wspolne dla wszystkich postaci na koncie.
function ns.SaveSet(name)
    name = (name or ""):gsub("|", ""):match("^%s*(.-)%s*$")
    if name == "" then return end
    BystanderViewDB.sets[name] = { hud = capture("hud"), plates = capture("plates") }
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
    if not ns.PlateStyle(plates.look.cast) then plates.look.cast = "same" end
end
