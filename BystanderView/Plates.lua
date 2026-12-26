-- BystanderView - nameplate'y i umiejetnosci nad nimi
--
-- W 3.3.5a nameplate nie zdradza, czyj jest. Postac rozpoznajemy tak:
--   gracz     po nazwie, ktora combat log laczy z GUID-em,
--   potwor    gdy jest celem albo jest pod kursorem (kilka potworow moze miec te sama nazwe),
--   boss      po nazwie, bo jest jeden.
-- Czas umiejetnosci pochodzi z combat loga i tabeli Data.lua, a gdy postac jest celem, focusem,
-- pod kursorem albo na arenie, z dokladnych danych gry (UnitAura).
local ADDON, ns = ...

local GetTime, pairs, ipairs, wipe, select, max, floor = GetTime, pairs, ipairs, wipe, select, math.max, math.floor
local UnitGUID, UnitName, UnitExists, UnitAura, UnitIsPlayer = UnitGUID, UnitName, UnitExists, UnitAura, UnitIsPlayer
local band = bit.band

local PLAYER, HOSTILE = 0x400, 0x40        -- flagi combat loga
local PVP_CC = 10                           -- kontrola na graczu trwa najwyzej tyle
local FORGET = 60                           -- umiejetnosc bez znanego czasu znika najpozniej po minucie
local SYNC = { "target", "focus", "mouseover", "arena1", "arena2", "arena3", "arena4", "arena5" }
local COLORS = {
    off = { 1, 0.15, 0.1 }, def = { 0.2, 0.6, 1 }, cc = { 0.75, 0.3, 1 }, mine = { 0.9, 0.8, 0.2 }, use = { 0.5, 0.5, 0.5 },
}
local ORDER = { cc = 1, def = 2, off = 3, mine = 4, use = 5 }

local cfg, me
local plates, count = {}, 0                 -- wszystkie znane nameplate'y
local spells = {}                           -- nazwa w jezyku klienta -> { kind, dur, cd, icon }
local learned = {}                          -- id wlasnego debuffa -> czas trwania zmierzony w grze
local active = {}                           -- guid -> { klucz -> aura }
local casts = {}                            -- guid -> { name, icon, from, to }
local guidOf, classOf = {}, {}              -- nazwa gracza -> guid, guid -> klasa
local bossOf = {}                           -- nazwa potwora -> ostatni guid

---------------------------------------------------------------------------
-- Umiejetnosci
---------------------------------------------------------------------------
local function put(guid, key, kind, icon, dur, ends, stacks)
    local list = active[guid]
    if not list then
        list = {}
        active[guid] = list
    end
    local a = list[key]
    if not a then
        a = {}
        list[key] = a
    end
    a.kind, a.icon, a.dur, a.ends, a.stacks = kind, icon, dur, ends, stacks
    a.limit = ends or GetTime() + FORGET
end

local function drop(guid, key)
    local list = active[guid]
    if list then list[key] = nil end
end

local function forget(guid)
    active[guid], casts[guid] = nil, nil
end

-- Dokladne dane jednostki zastepuja to, co wyliczyl combat log.
local seen = {}
local function sync(unit)
    local guid = UnitExists(unit) and UnitGUID(unit)
    if not guid then return end
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        classOf[guid], guidOf[UnitName(unit)] = class, guid
    end
    local list = active[guid]
    wipe(seen)
    for pass = 1, 2 do
        local filter = pass == 1 and "HELPFUL" or "HARMFUL"
        for i = 1, 40 do
            local name, _, icon, stacks, _, dur, ends, who, _, _, id = UnitAura(unit, i, filter)
            if not name then break end
            local s = spells[name]
            local mine = pass == 2 and who == "player"
            if s and s.kind ~= "use" or mine then
                if dur and dur > 0 then
                    if mine and id then learned[id] = dur end
                else
                    dur, ends = nil, nil
                    local old = list and list[name]         -- gra nie podala czasu: zostaje wyliczony
                    if old then dur, ends = old.dur, old.ends end
                end
                put(guid, name, s and s.kind ~= "use" and s.kind or "mine", icon, dur, ends, stacks)
                seen[name] = true
            end
        end
    end
    list = active[guid]
    if list then
        for key, a in pairs(list) do
            if a.kind ~= "use" and not seen[key] then list[key] = nil end
        end
    end
end

local function lengthOf(s, id, kind, onPlayer, fromPlayer)
    local dur = ns.durations[id] or s and s.dur or 0
    if kind == "cc" and onPlayer and fromPlayer and dur > PVP_CC then dur = PVP_CC end
    return dur > 0 and dur or nil
end

local function remember(guid, name, flags)
    if not guid or not name or not flags then return end
    if band(flags, PLAYER) > 0 then
        guidOf[name] = guid
        if not classOf[guid] then
            local _, class = GetPlayerInfoByGUID(guid)
            classOf[guid] = class
        end
    else
        bossOf[name] = guid
    end
end

local LOG = {}

function LOG.SPELL_AURA_APPLIED(src, _, sflags, dst, _, dflags, id, name, _, auraType, stacks)
    local s = spells[name]
    local now = GetTime()
    if s and s.kind ~= "use" then
        local dur = lengthOf(s, id, s.kind, band(dflags, PLAYER) > 0, band(sflags, PLAYER) > 0)
        put(dst, name, s.kind, s.icon, dur, dur and now + dur, stacks)
    elseif src == me and auraType == "DEBUFF" then
        local dur = learned[id]
        put(dst, name, "mine", select(3, GetSpellInfo(id)), dur, dur and now + dur, stacks)
    end
end
LOG.SPELL_AURA_REFRESH = LOG.SPELL_AURA_APPLIED
LOG.SPELL_AURA_APPLIED_DOSE = LOG.SPELL_AURA_APPLIED

function LOG.SPELL_AURA_REMOVED(src, _, _, dst, _, _, _, name)
    local list = active[dst]
    local a = list and list[name]
    if a and a.kind ~= "use" and (a.kind ~= "mine" or src == me) then list[name] = nil end
end
LOG.SPELL_AURA_BROKEN = function(_, _, _, dst, _, _, _, name) drop(dst, name) end
LOG.SPELL_AURA_BROKEN_SPELL = LOG.SPELL_AURA_BROKEN

function LOG.SPELL_CAST_START(src, _, _, _, _, _, id, name)
    local _, _, icon, _, _, _, length = GetSpellInfo(id)
    if not length or length <= 0 or src == me then return end
    local now = GetTime()
    casts[src] = { name = name, icon = icon, from = now, to = now + length / 1000 }
end

function LOG.SPELL_CAST_SUCCESS(src, _, sflags, _, _, _, _, name)
    casts[src] = nil
    local s = spells[name]
    if s and s.cd > 0 and band(sflags, PLAYER) > 0 then
        put(src, "cd:" .. name, "use", s.icon, s.cd, GetTime() + s.cd)
        active[src]["cd:" .. name].base = name
    end
end

function LOG.SPELL_INTERRUPT(_, _, _, dst) casts[dst] = nil end
function LOG.UNIT_DIED(_, _, _, dst) forget(dst) end
LOG.UNIT_DESTROYED = LOG.UNIT_DIED

-- 3.3.5a: czas, zdarzenie, zrodlo (guid, nazwa, flagi), cel (guid, nazwa, flagi), czar...
local function onLog(_, event, src, sname, sflags, dst, dname, dflags, ...)
    remember(src, sname, sflags)
    remember(dst, dname, dflags)
    local func = LOG[event]
    if func then func(src, sname, sflags, dst, dname, dflags, ...) end
end

---------------------------------------------------------------------------
-- Wyglad
---------------------------------------------------------------------------
local function newIcon(p)
    local f = CreateFrame("Frame", nil, p)
    ns.Skin(f, 1)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 2, -2)
    f.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.dim = f:CreateTexture(nil, "OVERLAY")         -- przyciemnienie rosnace z uplywem czasu
    f.dim:SetTexture(0, 0, 0, 0.55)
    f.dim:SetPoint("TOPLEFT", 2, -2)
    f.dim:SetPoint("TOPRIGHT", -2, -2)
    ns.DressIcon(f, 2)
    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints()
    f.time = ns.Text(top, 11, "CENTER", true)
    f.time:SetPoint("CENTER", f, "BOTTOM", 0, 2)
    f.count = ns.Text(top, 10, "RIGHT", true)
    f.count:SetPoint("TOPRIGHT", 1, 1)
    f:Hide()
    return f
end

local function sizeIcon(f)
    ns.SizeIcon(f, cfg.icon, cfg.shadow)
    f.time:SetFont(ns.FONT, max(8, floor(cfg.icon * 0.46)), "OUTLINE")
end

local function shape(p)
    local w, h = cfg.width, cfg.height
    p:SetScale(cfg.scale)
    p:SetWidth(w)
    p:SetHeight(h)
    p.health:Dress(cfg)
    p.cast:Dress(cfg)
    p.health:Shape(cfg.style, w, h, false, false)
    p.cast:Shape(cfg.style, w, max(8, h * 0.8), false, false)
    p.cast:SetPoint("TOP", p, "BOTTOM", 0, -max(3, h * 0.3))
    ns.SizeIcon(p.spellBox, h * 2.1, cfg.shadow)
    p.spellBox:SetPoint("TOPRIGHT", p, "TOPLEFT", -max(6, w * 0.12), 1)     -- miejsce na ozdoby ramki
    p.mist:SetAlpha(cfg.shadow * 0.6)
    p.pct:SetFont(ns.FONT, max(8, h - 1), "OUTLINE")
    p.name:SetWidth(w + 30)
    p.said = nil
    for _, f in ipairs(p.icons) do sizeIcon(f) end
    p.layout = nil
end

-- Cel lezy nad pozostalymi. Starszy klient nie zawsze przenosi dzieci razem z rodzicem.

local function strata(p, name)
    if p.tier == name then return end
    p.tier = name
    p:SetFrameStrata(name)
    for _, child in ipairs({ p:GetChildren() }) do strata(child, name) end
end

-- Czesci wspolne nameplate'a i przykladu w opcjach.
local function parts(p)
    p.health = ns.NewBar(p)
    p.health:SetPoint("CENTER")
    p.cast = ns.NewBar(p)
    p.cast.plain = true
    p.cast:Hide()
    local box = CreateFrame("Frame", nil, p.cast)
    ns.Skin(box, 1)
    box:SetBackdropBorderColor(0, 0, 0, 1)
    p.spell = box:CreateTexture(nil, "ARTWORK")
    p.spell:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.spell:SetPoint("TOPLEFT", 1, -1)
    p.spell:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.DressIcon(box, 1)
    p.spellBox = box
    p.spellName = ns.Text(p.cast, 9, "CENTER", true)
    p.spellName:SetPoint("CENTER")
    local top = CreateFrame("Frame", nil, p)
    top:SetAllPoints()
    top:SetFrameLevel(p:GetFrameLevel() + 4)
    p.name = ns.Text(top, 12, "CENTER", true)
    p.name:SetPoint("BOTTOM", p, "TOP", 0, 4)
    p.name:SetHeight(13)
    p.mist = top:CreateTexture(nil, "BACKGROUND")       -- miekki cien pod nazwa
    p.mist:SetTexture(ns.MEDIA .. "mist")
    p.mist:SetVertexColor(0, 0, 0)
    p.mist:SetPoint("CENTER", p.name, "CENTER", 0, -1)
    p.mist:SetHeight(20)
    p.pct = ns.Text(top, 10, "CENTER", true)
    p.pct:SetPoint("CENTER")
    p.icons = {}
end

local function setName(p, text)
    if text == p.said then return end
    p.said = text
    p.name:SetText(text)
    p.mist:SetWidth(p.name:GetStringWidth() + 26)
end

local function build(plate)
    local health, cast = plate:GetChildren()
    local threat, border, castBorder, shield, spellIcon, light, name, level, skull, raid, elite = plate:GetRegions()
    local p = CreateFrame("Frame", nil, plate)
    p.plate, p.bar, p.threat, p.light, p.oldName, p.oldLevel, p.skull, p.elite = plate, health, threat, light, name, level, skull, elite
    p.blizzard = { health, cast, threat, border, castBorder, shield, spellIcon, light, name, level, skull, elite }
    p:SetPoint("CENTER", plate, "CENTER", 0, -4)
    -- gra koloruje te elementy na biezaco, co przywraca im widocznosc, wiec traca tez teksture
    for _, r in ipairs({ threat, border, castBorder, shield, light }) do r:SetTexture(nil) end
    parts(p)
    strata(p, "BACKGROUND")
    -- znak rajdowy zostaje oryginalny, tylko obok paska
    raid:ClearAllPoints()
    raid:SetPoint("LEFT", p, "RIGHT", 12, 0)
    raid:SetWidth(20)
    raid:SetHeight(20)
    shape(p)
    plates[plate] = p
    return p
end

local function hideBlizzard(p)
    for _, r in ipairs(p.blizzard) do r:SetAlpha(0) end
end

---------------------------------------------------------------------------
-- Ikony
---------------------------------------------------------------------------
local sorted = {}
local function before(a, b)
    if ORDER[a.kind] ~= ORDER[b.kind] then return ORDER[a.kind] < ORDER[b.kind] end
    if a.limit ~= b.limit then return a.limit < b.limit end
    return a.icon < b.icon
end

local function drawIcons(p, now)
    wipe(sorted)
    local list = p.fakes or p.guid and active[p.guid]
    if list and (cfg.friendly or not p.friend) then
        for key, a in pairs(list) do
            if a.limit <= now then
                list[key] = nil
            elseif cfg[a.kind] and not (a.base and list[a.base]) then    -- cooldown dopiero, gdy efekt minie
                sorted[#sorted + 1] = a
            end
        end
        table.sort(sorted, before)
    end
    local n = math.min(#sorted, cfg.max)
    for i = 1, n do
        local a, f = sorted[i], p.icons[i]
        if not f then
            f = newIcon(p)
            p.icons[i] = f
            sizeIcon(f)
        end
        f.icon:SetTexture(a.icon)
        local c = COLORS[a.kind]
        f:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        local shade = a.kind == "use" and 0.5 or 1
        f.icon:SetVertexColor(shade, shade, shade)
        local left = a.ends and a.ends - now
        f.time:SetText(left and ns.Time(max(0, left)) or "")
        local ending = left and left < 3
        if ending then f.time:SetTextColor(1, 0.3, 0.2) else f.time:SetTextColor(1, 1, 1) end
        f:SetAlpha(ending and cfg.fx and 0.75 + 0.25 * math.sin(now * 9) or 1)
        local gone = left and a.dur and a.dur > 0 and ns.Clamp(1 - left / a.dur, 0, 1) or 0
        if gone > 0.02 then
            f.dim:SetHeight((cfg.icon - 4) * gone)
            f.dim:Show()
        else
            f.dim:Hide()
        end
        f.count:SetText(a.stacks and a.stacks > 1 and a.stacks or "")
        f:Show()
    end
    for i = n + 1, #p.icons do p.icons[i]:Hide() end
    if p.layout ~= n then
        p.layout = n
        for i = 1, n do
            local f = p.icons[i]
            f:ClearAllPoints()
            f:SetPoint("BOTTOM", p, "TOP", (i - (n + 1) / 2) * (cfg.icon + 4), 21)
        end
    end
end

---------------------------------------------------------------------------
-- Odswiezanie jednego nameplate'a
---------------------------------------------------------------------------
local function plain(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function identify(p)
    local name = p.label
    local target = UnitExists("target") and p.plate:GetAlpha() > 0.99 and UnitName("target") == name
    -- przez pierwsza klatke po zmianie celu gra pokazuje stara przezroczystosc, stad drugie sprawdzenie
    p.sure = target and (p.sure or 0) + 1 or 0
    p.target = p.sure >= 2
    if p.target then
        p.guid = UnitGUID("target")
        p.isPlayer = UnitIsPlayer("target")
    elseif p.light:IsShown() and UnitExists("mouseover") and UnitName("mouseover") == name then
        p.guid = UnitGUID("mouseover")
        p.isPlayer = UnitIsPlayer("mouseover")
    elseif not p.guid then
        if guidOf[name] then
            p.guid, p.isPlayer = guidOf[name], true
        elseif p.skull:IsShown() then
            p.guid = bossOf[name]
        end
    end
end

local function color(p)
    local r, g, b = p.bar:GetStatusBarColor()
    p.friend = g > 0.99 and r < 0.01 and b < 0.01 or b > 0.99 and r < 0.01 and g < 0.01
    local class = cfg.classColor and p.isPlayer and p.guid and classOf[p.guid]
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    if r > 0.99 and g < 0.01 and b < 0.01 then return 0.9, 0.2, 0.15 end
    if r > 0.99 and g > 0.99 and b < 0.01 then return 1, 0.85, 0.2 end
    if g > 0.99 and r < 0.01 and b < 0.01 then return 0.2, 0.8, 0.25 end
    if b > 0.99 and r < 0.01 and g < 0.01 then return 0.3, 0.5, 1 end
    return r, g, b
end

local function drawCast(p, now)
    if not cfg.cast then p.cast:Hide() return end
    local name, icon, v, solid
    if p.fakes then
        name, icon, v = "Testowy czar", "Interface\\Icons\\INV_Misc_QuestionMark", now / 3 % 1
    elseif p.target then
        local _
        name, icon, v, _, solid = ns.CastOf("target")
    elseif p.guid then
        local c = casts[p.guid]
        if c and now >= c.to then
            casts[p.guid] = nil
        elseif c then
            name, icon, v = c.name, c.icon, (now - c.from) / (c.to - c.from)
        end
    end
    if not name then p.cast:Hide() return end
    p.cast:Value(v)
    if solid then p.cast:Tint(0.6, 0.6, 0.65) else p.cast:Tint(1, 0.7, 0.15) end
    p.spell:SetTexture(icon)
    p.spellName:SetText(name)
    p.cast:Show()
end

local function levelText(p)
    if p.skull:IsShown() then return "??" end
    return plain(p.oldLevel:GetText()) .. (p.elite:IsShown() and "+" or "")
end

local function update(p, now)
    p.label = plain(p.oldName:GetText())
    identify(p)
    local low, high = p.bar:GetMinMaxValues()
    local v = high > low and (p.bar:GetValue() - low) / (high - low) or 0
    p.health:Value(v)
    p.health:Tint(color(p))
    p.pct:SetText(cfg.percent and v < 0.995 and floor(v * 100 + 0.5) .. "%" or "")
    p.low = v < 0.2 and v > 0
    setName(p, (cfg.level and "|cff999999" .. levelText(p) .. "|r " or "") .. p.label)
    if p.target then
        p.health:Halo(1, 1, 1, cfg.fx and 0.8 + 0.2 * math.sin(now * 4) or 0.9)
        strata(p, "LOW")
        hideBlizzard(p)                     -- gra pokazuje wlasny pasek rzucania celu
    else
        if cfg.threat and p.threat:IsShown() then
            local r, g, b = p.threat:GetVertexColor()
            p.health:Halo(r, g, b, cfg.fx and 0.8 + 0.2 * math.sin(now * 6) or 1)
        else
            p.health:Halo()
        end
        strata(p, "BACKGROUND")
    end
    if p.light:IsShown() then p.name:SetTextColor(1, 1, 0.4) else p.name:SetTextColor(1, 1, 1) end
    drawCast(p, now)
    drawIcons(p, now)
end

local function onShow(plate)
    local p = plates[plate]
    p.guid, p.isPlayer, p.target, p.sure = nil, nil, nil, 0
    hideBlizzard(p)
    p.cast:Hide()
    update(p, GetTime())
    p.health:Settle()
end

---------------------------------------------------------------------------
-- Wyszukiwanie nowych nameplate'ow
---------------------------------------------------------------------------
local function isPlate(f)
    if plates[f] or f:GetName() or f:GetObjectType() ~= "Frame" then return false end
    local region = f:GetRegions()
    return region and region:GetObjectType() == "Texture"
        and region:GetTexture() == "Interface\\TargetingFrame\\UI-TargetingFrame-Flash"
end

local function scan(...)
    for i = 1, select("#", ...) do
        local f = select(i, ...)
        if isPlate(f) then
            build(f)
            f:HookScript("OnShow", onShow)
            onShow(f)
        end
    end
end

-- Co klatke: efekty i plynny pasek rzucania.
local function animate(p, now, elapsed)
    p.health:Animate(now, elapsed, p.low, p.target)
    if p.cast:IsShown() then
        drawCast(p, now)
        p.cast:Animate(now, elapsed)
    end
end

local acc, clean = 0, 0
local function onUpdate(_, elapsed)
    local n = WorldFrame:GetNumChildren()
    if n ~= count then
        count = n
        scan(WorldFrame:GetChildren())
    end
    local now = GetTime()
    if cfg.fx then
        for plate, p in pairs(plates) do
            if plate:IsShown() then animate(p, now, elapsed) end
        end
        if ns.samplePlate:IsShown() then animate(ns.samplePlate, now, elapsed) end
    end
    acc = acc + elapsed
    if acc < 0.05 then return end
    clean = clean + acc
    acc = 0
    for plate, p in pairs(plates) do
        if plate:IsShown() then update(p, now) end
    end
    if ns.samplePlate:IsShown() then drawIcons(ns.samplePlate, now) drawCast(ns.samplePlate, now) end
    if clean > 30 then                      -- wygasle wpisy postaci, ktorych dawno nie widac
        clean = 0
        for guid, list in pairs(active) do
            for key, a in pairs(list) do
                if a.limit <= now then list[key] = nil end
            end
            if not next(list) then active[guid] = nil end
        end
        for guid, c in pairs(casts) do
            if now >= c.to then casts[guid] = nil end
        end
    end
end

---------------------------------------------------------------------------
-- Przyklad do trybu testowego i strony opcji
---------------------------------------------------------------------------
local function sample()
    local p = CreateFrame("Frame", nil, UIParent)
    parts(p)
    p.target = true
    strata(p, "FULLSCREEN_DIALOG")
    p:Hide()
    return p
end

local function drawSample()
    local p = ns.samplePlate
    shape(p)
    local c = RAID_CLASS_COLORS.WARLOCK
    p.health:Value(0.62)
    if cfg.classColor then p.health:Tint(c.r, c.g, c.b) else p.health:Tint(0.9, 0.2, 0.15) end
    p.pct:SetText(cfg.percent and "62%" or "")
    p.health:Halo(1, 1, 1, 0.9)
    setName(p, (cfg.level and "|cff99999980|r " or "") .. "Przeciwnik")
    local now = GetTime()
    p.fakes = {}
    for i, s in ipairs({ { "cc", 118, 8 }, { "def", 642, 11 }, { "off", 1719, 9 }, { "mine", 172, 15 }, { "use", 42292, 95 } }) do
        local icon = select(3, GetSpellInfo(s[2])) or "Interface\\Icons\\INV_Misc_QuestionMark"
        p.fakes[i] = { kind = s[1], icon = icon, dur = s[3] * 1.6, ends = now + s[3], limit = now + 3600 }
    end
end

function ns.ShowSample(parent, x, y)
    if not ns.samplePlate then return end
    ns.samplePlate:ClearAllPoints()
    ns.samplePlate:SetPoint("CENTER", parent, "CENTER", x / cfg.scale, y / cfg.scale)
    drawSample()
    ns.samplePlate:Show()
end

function ns.HideSample()
    if ns.samplePlate then ns.samplePlate:Hide() end
end

function ns.ApplyPlates()
    if not ns.samplePlate then return end
    cfg = ns.db.plates
    for _, p in pairs(plates) do shape(p) end
    if ns.samplePlate:IsShown() then drawSample() end
end

function ns.InitPlates()
    cfg, me = ns.db.plates, UnitGUID("player")
    for _, s in ipairs(ns.spells) do
        local name, _, icon = GetSpellInfo(s[1])
        if name then spells[name] = { kind = s[2], dur = s[3], cd = s[4], icon = icon } end
    end
    ns.samplePlate = sample()
    ns.plates, ns.auras = plates, active
    ns.On("COMBAT_LOG_EVENT_UNFILTERED", onLog)
    ns.On("PLAYER_TARGET_CHANGED", function() sync("target") end)
    ns.On("PLAYER_FOCUS_CHANGED", function() sync("focus") end)
    ns.On("UPDATE_MOUSEOVER_UNIT", function() sync("mouseover") end)
    ns.On("UNIT_AURA", function(unit)
        for _, u in ipairs(SYNC) do
            if u == unit then sync(u) return end
        end
    end)
    ns.On("PLAYER_ENTERING_WORLD", function()
        me = UnitGUID("player")
        wipe(active)
        wipe(casts)
        wipe(guidOf)
        wipe(bossOf)
    end)
    local f = CreateFrame("Frame")          -- bez rodzica: dziala tez przy ukrytym interfejsie
    f:SetScript("OnUpdate", onUpdate)
end
