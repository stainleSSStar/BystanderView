-- BystanderView - ustawienia, zdarzenia i kolejka na czas walki (WoW 3.3.5a)
--
-- Klient nie pozwala dodatkom ruszac w walce ramek z klikalnymi przyciskami (paski akcji, pola
-- klikniecia jednostek). Kazda taka zmiana idzie przez ns.Secure i w walce czeka na jej koniec.
local ADDON, ns = ...

local pairs, ipairs, type, GetTime = pairs, ipairs, type, GetTime

ns.MEDIA = "Interface\\AddOns\\BystanderView\\media\\"
ns.FLAT = "Interface\\Buttons\\WHITE8X8"
ns.FONT = "Fonts\\ARIALN.TTF"

ns.defaults = {
    grid = true, minimap = true, minimapAngle = 150, theme = "classic",
    hud = {
        on = true, style = "arc", size = 230, gap = 0, scale = 1,
        combat = 1, target = 0.85, idle = 0.35,
        color = "class", numbers = "both", font = 14, playerName = false,
        cast = true, auras = true, points = true, pet = true, tot = true, focus = true,
        rank = true, rankSize = 1.4, hideBlizzard = true, hideCastBar = true, shadow = 0.8, fx = true,
    },
    plates = {
        on = true, style = "soft", width = 130, height = 14, scale = 1, percent = true, level = true,
        cast = true, classColor = true, threat = true, friendly = false,
        off = true, def = true, cc = true, mine = true, use = false, icon = 24, max = 6, shadow = 0.8, fx = true,
        others = false, debuffs = true, dots = true, buffs = true, support = false, hots = false,
        hideLongBuffs = true, longBuffTime = 300, hidePermanentBuffs = true, perRow = 6,
        cooldownRow = true, cooldownMax = 4, cooldownDuring = false,
    },
    bars = {
        on = true, skin = true, range = true, empty = false, hotkeys = true, names = true,
        -- show: always, combat, hover, never
        main = { perRow = 12, count = 12 },
        left = { perRow = 12, count = 12 },
        right = { perRow = 12, count = 12 },
        side1 = { perRow = 1, count = 12 },
        side2 = { perRow = 1, count = 12 },
        pet = { perRow = 10 }, stance = { perRow = 10 }, totem = {}, vehicle = {},
        micro = { perRow = 10, gap = 0 }, bags = { perRow = 6 },
        xp = { width = 480, height = 10, source = "auto" },
    },
    pos = {},
}
for _, cfg in pairs(ns.defaults.bars) do
    if type(cfg) == "table" then
        cfg.show, cfg.scale, cfg.alpha = "always", 1, 1
        cfg.gap = cfg.gap or 4
    end
end

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "View|r: " .. msg)
end

function ns.Clamp(v, low, high)
    return v < low and low or v > high and high or v
end

function ns.Short(n)
    if n >= 1e6 then return ("%.1fm"):format(n / 1e6) end
    if n >= 1e5 then return ("%.0fk"):format(n / 1e3) end
    if n >= 1e4 then return ("%.1fk"):format(n / 1e3) end
    return ("%d"):format(n)
end

function ns.Time(s)
    if s >= 60 then return ("%d:%02d"):format(s / 60, s % 60) end
    if s >= 10 then return ("%d"):format(s) end
    return ("%.1f"):format(s)
end

local function copy(from)
    if type(from) ~= "table" then return from end
    local t = {}
    for k, v in pairs(from) do t[k] = copy(v) end
    return t
end
ns.Copy = copy

local function fill(t, from)
    for k, v in pairs(from) do
        if type(v) == "table" then
            if type(t[k]) ~= "table" then t[k] = {} end
            fill(t[k], v)
        elseif t[k] == nil or type(t[k]) ~= type(v) or type(v) == "number" and t[k] ~= t[k] then
            t[k] = v                 -- brak, zly typ albo NaN z uszkodzonego zapisu
        end
    end
end
local function valid(db, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" and type(db[k]) ~= "table" then db[k] = {} end
    end
end

----------------------------------------------------------------------------
-- Zdarzenia
---------------------------------------------------------------------------
local handlers = {}
local frame = CreateFrame("Frame")
local function err(err)                    -- pokaz blad jak gra, ale nie przerywaj pozostalych handlerow
    local show = geterrorhandler and geterrorhandler()
    if show then show(err) else ns.Print(tostring(err)) end
end
frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    for i = 1, #list do
        local ok, e = pcall(list[i], ...)
        if not ok then err(e) end
    end
end)

function ns.On(events, func)
    for event in events:gmatch("%S+") do
        if not handlers[event] then
            handlers[event] = {}
            frame:RegisterEvent(event)
        end
        table.insert(handlers[event], func)
    end
end

---------------------------------------------------------------------------
-- Zmiany zabronione w walce
---------------------------------------------------------------------------
local waiting, order = {}, {}

function ns.Secure(key, func)
    if InCombatLockdown() then
        if not waiting[key] then order[#order + 1] = key end
        waiting[key] = func
        return false
    end
    waiting[key] = nil
    func()
    return true
end

ns.On("PLAYER_REGEN_ENABLED", function()
    while #order > 0 do
        local key = table.remove(order, 1)
        local func = waiting[key]
        waiting[key] = nil
        if func then
            local ok, e = pcall(func)
            if not ok then err(e) end             -- reszta kolejki i tak sie wykona
        end
    end
end)

---------------------------------------------------------------------------
-- Opoznienia (3.3.5a nie ma C_Timer)
---------------------------------------------------------------------------
local timers = {}
local clock = CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self)
    local now = GetTime()
    for i = #timers, 1, -1 do
        if now >= timers[i].at then table.remove(timers, i).func() end
    end
    if #timers == 0 then self:Hide() end
end)

function ns.After(seconds, func)
    timers[#timers + 1] = { at = GetTime() + seconds, func = func }
    clock:Show()
end

---------------------------------------------------------------------------
-- Klocki wspolne dla wszystkich okien
---------------------------------------------------------------------------
-- Ikona z gry. Gdy pliku nie ma, SetTexture zostawia poprzedni obrazek, a wiersze i pola sa uzywane
-- na zmiane, wiec najpierw czyscimy. spare: druga proba, na koncu znak zapytania.
function ns.SetIcon(t, file, spare)
    local key = (file or "") .. "|" .. (spare or "")       -- wybor ikony zalezy tez od zapasowej
    if t.bvFile == key then return end
    for _, v in ipairs({ file or false, spare or false, "Interface\\Icons\\INV_Misc_QuestionMark" }) do
        if v then
            t:SetTexture(nil)
            t:SetTexture(v)
            if t:GetTexture() then
                t.bvFile = key
                return
            end
        end
    end
end

-- Plaskie pole: ikony i uchwyty w grze. Okna i przyciski dostaja stal z Metal.lua.
ns.Skin = ns.Metal.Skin
function ns.Flat(f, a)
    f:SetBackdrop({ bgFile = ns.FLAT, edgeFile = ns.FLAT, edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    f:SetBackdropColor(0, 0, 0, a)
    f:SetBackdropBorderColor(0.055, 0.045, 0.05, 1)
end

function ns.Text(parent, size, justify, outline)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(ns.FONT, size, outline and "OUTLINE" or nil)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetShadowOffset(1, -1)
    t:SetJustifyH(justify or "LEFT")
    return t
end

-- Ramki Blizzarda trafiaja pod ukrytego rodzica. Dalej dzialaja, tylko ich nie widac, wiec nie
-- trzeba podmieniac funkcji gry (co konczy sie bledami "akcja zablokowana").
ns.hidden = CreateFrame("Frame", nil, UIParent)
ns.hidden:Hide()

function ns.Banish(f, away)
    if f then f:SetParent(away and ns.hidden or UIParent) end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function ns.Profiles()
    local list = {}
    for name in pairs(BystanderViewDB.profiles) do
        if name ~= ns.me then list[#list + 1] = name end
    end
    table.sort(list)
    return list
end

function ns.CopyProfile(name)
    BystanderViewDB.profiles[ns.me] = copy(BystanderViewDB.profiles[name])
end

function ns.ResetProfile()
    BystanderViewDB.profiles[ns.me] = nil
end

ns.On("PLAYER_LOGIN", function()
    if type(BystanderViewDB) ~= "table" then BystanderViewDB = {} end
    if type(BystanderViewDB.profiles) ~= "table" then BystanderViewDB.profiles = {} end
    if type(BystanderViewDB.sets) ~= "table" then BystanderViewDB.sets = {} end
    ns.me = tostring(UnitName("player")) .. " - " .. tostring(GetRealmName())
    local db = BystanderViewDB.profiles[ns.me]
    if type(db) ~= "table" then
        db = {}
        BystanderViewDB.profiles[ns.me] = db
        ns.first = true
    end
    for _, m in ipairs({ "hud", "plates", "chat", "attack", "bars", "loot", "bags" }) do
        if db[m] ~= nil and type(db[m]) ~= "table" then db[m] = nil end
    end
    local old = db.plates
    if old and old.shadow == nil then           -- 1.0.0: plaskie style zastapily warstwowe
        old.style = nil
        if old.width == 120 and old.height == 11 then old.width, old.height = nil, nil end
    end
    if not db.v17 then                          -- 1.7.0: godzina na czacie; zmieniamy tylko dawne ustawienie domyslne
        db.v17 = true
        if type(db.chat) == "table" and db.chat.time == "none" then db.chat.time = nil end
    end
    if not db.v171 then                         -- 1.7.0 powiekszalo smoka na nameplate'ach, wraca dawna wielkosc
        db.v171 = true
        if old and type(old.look) == "table" and old.look.rankSize == 1.5 then old.look.rankSize = nil end
    end
    valid(db, ns.defaults)
    fill(db, ns.defaults)
    ns.db = db
    ns.Metal.UseTheme(db)
    ns.CheckStyles()
    ns.InitMove()
    if db.hud.on then ns.InitHud() end
    ns.InitRanks()
    if db.plates.on then ns.InitPlates() end
    ns.InitAttack()
    if db.bars.on then ns.InitBars() end
    if db.chat.on then ns.InitChat() end
    if db.loot.on then ns.InitLoot() end
    if db.bags.on then ns.InitBags() end
    ns.InitOptions()
    if ns.first then
        ns.Print("dziala. |cffffffff/bview|r - opcje i style, |cffffffff/bview ruch|r - przesuwanie. Nameplate'y wrogow wlacza klawisz V.")
    end
end)
