-- BystanderView - HUD wokol postaci: gracz, cel, rzucanie, punkty kombinacji, runy, totemy, male ramki
--
-- Widoczne paski to zwykle ramki, wiec moga sie zmieniac takze w walce. Klikanie obsluguja osobne,
-- niewidoczne przyciski zaczepione o ekran. Nie wolno ich zaczepiac o HUD: stalby sie chroniony.
local ADDON, ns = ...

local GetTime, floor, max, min = GetTime, math.floor, math.max, math.min
local UnitExists, UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = UnitExists, UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax
local UnitAura, UnitCastingInfo, UnitChannelInfo = UnitAura, UnitCastingInfo, UnitChannelInfo

local TICK = 0.05
local MINI_W, MINI_H = 130, 28
local MAX_AURAS = 10
local RUNES = { 1, 2, 5, 6, 3, 4 }         -- krew, mroz, plaga: tak jak na ekranie Blizzarda
local RUNE_COLORS = { { 1, 0.15, 0.15 }, { 0.2, 0.85, 0.2 }, { 0.2, 0.8, 1 }, { 0.8, 0.3, 1 } }
local TOTEM_COLORS = { { 1, 0.4, 0.1 }, { 0.6, 0.85, 0.2 }, { 0.2, 0.6, 1 }, { 0.75, 0.8, 1 } }
local POWER = {
    [0] = { 0.25, 0.5, 1 }, [1] = { 1, 0.2, 0.2 }, [2] = { 1, 0.5, 0.25 }, [3] = { 1, 0.9, 0.3 },
    [4] = { 0, 1, 1 }, [6] = { 0, 0.82, 1 },
}
local HAPPY = { { 1, 0.3, 0.3 }, { 1, 0.85, 0.3 }, { 0.4, 1, 0.4 } }

local cfg, hud, points
local sides = {}                -- player, target
local minis = {}                -- pet, targettarget, focus
local clicks = {}               -- przyciski klikniecia: player, target

---------------------------------------------------------------------------
-- Dane jednostki. W trybie przesuwania i /bview test sa zmyslone, zeby bylo co ustawiac.
---------------------------------------------------------------------------
local FAKE = {
    player = { name = "Ty", class = "PALADIN", hp = 21400, hpmax = 26800, pw = 9100, pwmax = 13000, ptype = 0, level = 80 },
    target = { name = "Przeciwnik", class = "WARLOCK", hp = 13900, hpmax = 24100, pw = 11800, pwmax = 14000, ptype = 0, level = 80 },
    pet = { name = "Pet", hp = 9000, hpmax = 12000, pw = 60, pwmax = 100, ptype = 2, level = 80 },
    targettarget = { name = "Cel celu", class = "PRIEST", hp = 15000, hpmax = 21000, pw = 0, pwmax = 0, ptype = 0, level = 80 },
    focus = { name = "Focus", class = "MAGE", hp = 17000, hpmax = 20000, pw = 0, pwmax = 0, ptype = 0, level = 80 },
}
ns.testing = false
local function fake() return ns.testing or ns.unlocked end

local data = {}
local function read(unit)
    local d = data[unit]
    if not d then
        d = {}
        data[unit] = d
    end
    if fake() then
        for k in pairs(d) do d[k] = nil end
        for k, v in pairs(FAKE[unit]) do d[k] = v end
        d.fake = true
        return d
    end
    d.fake, d.state = nil, nil
    if unit == "player" and UnitHasVehicleUI("player") then unit = "vehicle" end
    if not UnitExists(unit) then return end
    d.unit = unit
    d.name = UnitName(unit)
    local _, class = UnitClass(unit)
    d.class = UnitIsPlayer(unit) and class or nil
    d.hp, d.hpmax = UnitHealth(unit), UnitHealthMax(unit)
    d.ptype = UnitPowerType(unit)
    d.pw, d.pwmax = UnitPower(unit), UnitPowerMax(unit)
    d.level = UnitLevel(unit)
    if not UnitIsConnected(unit) then d.state = "Offline" elseif UnitIsDeadOrGhost(unit) then d.state = "Martwy" end
    return d
end

local function healthColor(d)
    if d.state then return 0.5, 0.5, 0.5 end
    if cfg.color == "green" then return 0.2, 0.85, 0.25 end
    if cfg.color == "percent" then
        local p = d.hpmax > 0 and d.hp / d.hpmax or 0
        return min(1, 2 - 2 * p), min(1, 2 * p), 0.1
    end
    local c = d.class and RAID_CLASS_COLORS[d.class]
    if c then return c.r, c.g, c.b end
    if d.fake or d.unit == "vehicle" or d.unit == "pet" then return 0.2, 0.85, 0.25 end
    if UnitIsTapped(d.unit) and not UnitIsTappedByPlayer(d.unit) then return 0.55, 0.55, 0.55 end
    local r = UnitReaction(d.unit, "player") or 4
    if r >= 5 then return 0.2, 0.85, 0.25 elseif r == 4 then return 1, 0.85, 0.2 end
    return 0.9, 0.2, 0.15
end

local function number(v, top)
    if cfg.numbers == "none" or top <= 0 then return "" end
    local pct = floor(v / top * 100 + 0.5) .. "%"
    if cfg.numbers == "percent" then return pct end
    if cfg.numbers == "value" then return ns.Short(v) end
    return ns.Short(v) .. "  " .. pct
end

local function title(d)
    local level = d.level and (d.level < 0 and "??" or d.level) or ""
    if not d.fake then
        local kind = UnitClassification(d.unit)
        if kind == "worldboss" then level = "Boss" elseif kind == "elite" or kind == "rareelite" then level = level .. "+" end
    end
    return "|cff999999" .. level .. "|r " .. (d.name or "")
end

---------------------------------------------------------------------------
-- Rzucanie czarow
---------------------------------------------------------------------------
-- Zwraca nazwe, ikone, postep 0-1, pozostaly czas, czy nie da sie przerwac.
function ns.CastOf(unit)
    local name, _, _, icon, from, to, _, _, solid = UnitCastingInfo(unit)
    local channel
    if not name then
        name, _, _, icon, from, to, _, solid = UnitChannelInfo(unit)
        channel = true
    end
    if not name or not from or to <= from then return end
    local now = GetTime() * 1000
    local p = ns.Clamp((now - from) / (to - from), 0, 1)
    return name, icon, channel and 1 - p or p, max(0, (to - now) / 1000), solid
end

local function drawCast(s, unit)
    local name, icon, p, left, solid
    if fake() then
        name, icon, p, left = "Testowy czar", "Interface\\Icons\\INV_Misc_QuestionMark", (GetTime() / 3) % 1, 3 - GetTime() % 3
    else
        if unit == "player" and UnitHasVehicleUI("player") then unit = "vehicle" end
        name, icon, p, left, solid = ns.CastOf(unit)
    end
    if not name or not cfg.cast then
        s.cast:Hide()
        s.castText:SetText("")
        s.castIcon:Hide()
        return
    end
    s.cast:Show()
    s.cast:Value(p)
    if solid then s.cast:Tint(0.6, 0.6, 0.65) else s.cast:Tint(1, 0.7, 0.15) end
    s.castText:SetText(name .. " |cffffffff" .. ns.Time(left) .. "|r")
    s.castIcon:SetTexture(icon)
    s.castIcon:Show()
end

---------------------------------------------------------------------------
-- Uklad
---------------------------------------------------------------------------
-- dir = -1 gracz (lewo), 1 cel (prawo). Zwraca pole klikniecia wzgledem srodka HUD-a.
local function layoutSide(s, dir, style)
    local flip = dir > 0
    local inner = flip and "LEFT" or "RIGHT"            -- krawedz od strony postaci
    local gap, h = cfg.gap, cfg.size
    local bars = { s.health, s.power, s.cast }
    for _, b in ipairs(bars) do b:ClearAllPoints() end
    for _, t in ipairs({ s.name, s.hp, s.pw, s.castText, s.castIcon, s.raid }) do t:ClearAllPoints() end
    if style.kind == "side" then s.raid:SetPoint("CENTER", s.health, "CENTER") else s.raid:SetPoint("BOTTOM", s.name, "TOP", 0, 2) end
    s.hp:SetJustifyH("CENTER")
    s.pw:SetJustifyH("CENTER")
    s.name:SetJustifyH("CENTER")
    s.castText:SetJustifyH("CENTER")

    if style.kind == "side" then
        local u = h / 256
        local extra = style.grow and 0 or 55
        for i, b in ipairs(bars) do
            local k, x = 1, gap + extra
            if style.grow then k = 1 + (i - 1) * style.grow / 124 else x = x + (i - 1) * style.step * u end
            local bh = h * k
            local bw = bh * (style.ratio or 0.5)
            b:Shape(style.key, bw, bh, true, flip)
            -- tekstura siega dalej niz rysunek, stad przesuniecie o niewykorzystana czesc
            local spare = bw - style.inner * bh / 256
            b:SetPoint(inner, hud, "CENTER", dir * (x - spare), 0)
        end
        local reach = style.grow and h * (1 + 2 * style.grow / 124) / 2 or h / 2
        local x = dir * max(88, gap + extra + 25)
        s.name:SetPoint("TOP", hud, "CENTER", x, -reach - 6)
        s.hp:SetPoint("TOP", hud, "CENTER", x, -reach - 24)
        s.pw:SetPoint("TOP", hud, "CENTER", x, -reach - 41)
        s.castText:SetPoint("BOTTOM", hud, "CENTER", x, reach + 8)
        s.castIcon:SetPoint("BOTTOM", s.castText, "TOP", 0, 3)
        s.auraX, s.auraY = x, -reach - 60
        return x, -reach - 30, 160, 52
    end

    if style.kind == "bar" then
        local w = h * 0.9
        local hh, ph, ch = h * 0.115, h * 0.07, h * 0.085
        local x, y = dir * (gap + (style.deep and 98 or 90)), h * -0.12
        local air = style.deep and h * 0.035 or 1           -- miejsce na ramki i cienie
        s.health:Shape(style.key, w, hh, false, flip)
        s.power:Shape(style.key, w, ph, false, flip)
        s.cast:Shape(style.key, w, ch, false, false)
        s.health:SetPoint("TOP" .. inner, hud, "CENTER", x, y)
        s.power:SetPoint("TOP" .. inner, hud, "CENTER", x, y - hh - air)
        s.cast:SetPoint("TOP" .. inner, hud, "CENTER", x, y - hh - ph - 5 - 2 * air)
        local mid = x + dir * w / 2
        s.name:SetPoint("BOTTOM", hud, "CENTER", mid, y + 3 + air)
        s.hp:SetPoint("CENTER", s.health, "CENTER", 0, 0)
        s.pw:SetPoint("CENTER", s.power, "CENTER", 0, 0)
        s.castText:SetPoint("CENTER", s.cast, "CENTER", 0, 0)
        s.castIcon:SetPoint("RIGHT", s.cast, "LEFT", style.deep and -20 or -3, 0)
        s.auraX, s.auraY = mid, y - hh - ph - ch - 13 - 3 * air
        return mid, y - (hh + ph) / 2 + 8, w, hh + ph + 18
    end

    -- kule
    local big, small = h * 0.5, h * 0.3
    local x, y = dir * (gap + 70 + big / 2), h * -0.22
    s.health:Shape("orb", big, big, true, flip)
    s.power:Shape("orb", small, small, true, flip)
    s.cast:Shape("flat", big * 1.25, 14, false, false)
    s.health:SetPoint("CENTER", hud, "CENTER", x, y)
    s.power:SetPoint("CENTER", hud, "CENTER", x + dir * (big * 0.5 + small * 0.28), y - big * 0.3)
    s.cast:SetPoint("TOP", hud, "CENTER", x, y - big / 2 - 6)
    s.name:SetPoint("BOTTOM", hud, "CENTER", x, y + big / 2 + 4)
    s.hp:SetPoint("CENTER", s.health, "CENTER", 0, 0)
    s.pw:SetPoint("CENTER", s.power, "CENTER", 0, 0)
    s.castText:SetPoint("CENTER", s.cast, "CENTER", 0, 0)
    s.castIcon:SetPoint("RIGHT", s.cast, "LEFT", -3, 0)
    s.auraX, s.auraY = x, y - big / 2 - 28
    return x, y, big, big
end

local function placeClicks()
    local _, cx, cy = ns.Pos("hud")
    local k = cfg.scale
    for unit, b in pairs(clicks) do
        local s = sides[unit]
        b:ClearAllPoints()
        b:SetPoint("CENTER", UIParent, "CENTER", cx + s.cx * k, cy + s.cy * k)
        b:SetWidth(s.cw * k)
        b:SetHeight(s.ch * k)
    end
end

local function placeAuras(s)
    local size, step = 20, 22
    for i, a in ipairs(s.auras) do
        a:ClearAllPoints()
        local row = i > MAX_AURAS and 1 or 0
        local col = (i - 1) % MAX_AURAS
        a:SetPoint("TOPLEFT", hud, "CENTER", s.auraX - MAX_AURAS * step / 2 + col * step, s.auraY - row * (size + 12))
    end
end

local function layout()
    local style = ns.StyleOf(cfg.style)
    for _, s in pairs(sides) do
        s.health:Dress(cfg)
        s.power:Dress(cfg)
        s.cast:Dress(cfg)
    end
    for _, a in ipairs(sides.target.auras) do ns.SizeIcon(a, 20, cfg.shadow) end
    for _, p in ipairs(points.pips) do
        p:Dress(cfg)
        p.mode = nil
        p:Halo()
    end
    ns.Place(hud, "hud", cfg.scale)
    hud:SetScale(cfg.scale)
    for unit, s in pairs(sides) do
        s.cx, s.cy, s.cw, s.ch = layoutSide(s, unit == "player" and -1 or 1, style)
        local f = cfg.font
        s.name:SetFont(ns.FONT, f, "OUTLINE")
        s.hp:SetFont(ns.FONT, f + 1, "OUTLINE")
        s.pw:SetFont(ns.FONT, max(8, f - 2), "OUTLINE")
        s.castText:SetFont(ns.FONT, max(8, f - 2), "OUTLINE")
        s.name:SetWidth(s.cw + 30)
        s.name:SetHeight(f + 2)
    end
    placeAuras(sides.target)
    ns.Secure("clicks", placeClicks)
end

---------------------------------------------------------------------------
-- Aury celu
---------------------------------------------------------------------------
local function auraEnter(self)
    if not self.index then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetUnitAura("target", self.index, self.filter)
    GameTooltip:Show()
end

local function newAura()
    local a = CreateFrame("Frame", nil, hud)
    ns.Skin(a, 1)
    a.icon = a:CreateTexture(nil, "ARTWORK")
    a.icon:SetPoint("TOPLEFT", 1, -1)
    a.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ns.DressIcon(a, 1)
    local top = CreateFrame("Frame", nil, a)
    top:SetAllPoints()
    a.time = ns.Text(top, 10, "CENTER", true)
    a.time:SetPoint("TOP", a, "BOTTOM", 0, 1)
    a.count = ns.Text(top, 10, "RIGHT", true)
    a.count:SetPoint("BOTTOMRIGHT", 1, 0)
    a:EnableMouse(true)
    a:SetScript("OnEnter", auraEnter)
    a:SetScript("OnLeave", function() GameTooltip:Hide() end)
    a:Hide()
    return a
end

local function drawAura(a, icon, count, debuff, mine, index, filter)
    a.icon:SetTexture(icon)
    a.count:SetText(count and count > 1 and count or "")
    a.index, a.filter = index, filter
    if debuff then a:SetBackdropBorderColor(mine and 1 or 0.55, 0.1, 0.1, 1) else a:SetBackdropBorderColor(0.2, 0.6, 0.2, 1) end
    a:Show()
end

local function updateAuras()
    local list = sides.target.auras
    for row, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        local n = 0
        if cfg.auras and fake() then
            for i = 1, 4 do
                n = n + 1
                local a = list[(row - 1) * MAX_AURAS + n]
                drawAura(a, "Interface\\Icons\\INV_Misc_QuestionMark", i, row == 2, i < 3)
                a.ends = GetTime() + i * 14
            end
        elseif cfg.auras and UnitExists("target") then
            -- najpierw wlasne debuffy, potem reszta
            for pass = 1, 2 do
                for i = 1, 40 do
                    local name, _, icon, count, _, length, ends, who = UnitAura("target", i, filter)
                    if not name or n >= MAX_AURAS then break end
                    local mine = who == "player" or who == "pet" or who == "vehicle"
                    if mine == (pass == 1) then
                        n = n + 1
                        local a = list[(row - 1) * MAX_AURAS + n]
                        drawAura(a, icon, count, row == 2, mine, i, filter)
                        a.ends = length and length > 0 and ends or nil
                    end
                end
            end
        end
        for i = n + 1, MAX_AURAS do list[(row - 1) * MAX_AURAS + i]:Hide() end
    end
end

---------------------------------------------------------------------------
-- Punkty kombinacji, runy, totemy
---------------------------------------------------------------------------
local function drawPoints()
    local pips = points.pips
    local shown, colors = 0, nil
    local class = ns.class
    for _, p in ipairs(pips) do p.text:SetText("") end
    if not cfg.points then
        shown = 0
    elseif class == "DEATHKNIGHT" then
        shown = 6
        for i, id in ipairs(RUNES) do
            local start, length, ready = GetRuneCooldown(id)
            local c = RUNE_COLORS[GetRuneType(id) or 1] or RUNE_COLORS[1]
            local p = 1
            if not ready and start and length and length > 0 then p = (GetTime() - start) / length end
            pips[i]:Tint(c[1], c[2], c[3], ready and 1 or 0.5)
            pips[i]:Value(p)
        end
    elseif class == "SHAMAN" then
        for slot = 1, 4 do
            local have, _, start, length = GetTotemInfo(slot)
            local left = have and length and length > 0 and start + length - GetTime() or 0
            if fake() then left, length = 30 * slot, 120 end
            if left > 0 then
                shown = shown + 1
                local p, c = pips[shown], TOTEM_COLORS[slot]
                p:Tint(c[1], c[2], c[3])
                p:Value(left / length)
                p.text:SetText(ns.Time(left))
            end
        end
    else
        local n = fake() and 3 or GetComboPoints(UnitHasVehicleUI("player") and "vehicle" or "player", "target") or 0
        if n > 0 then
            shown = 5
            for i = 1, 5 do
                pips[i]:Value(i <= n and 1 or 0)
                if n == 5 then pips[i]:Tint(1, 0.2, 0.15) else pips[i]:Tint(1, 0.75, 0.15) end
            end
        end
    end
    if shown ~= points.count then
        points.count = shown
        for i, p in ipairs(pips) do
            if i <= shown then
                p:ClearAllPoints()
                p:SetPoint("CENTER", points, "CENTER", (i - (shown + 1) / 2) * 24, 0)
                p:Show()
            else
                p:Hide()
            end
        end
    end
end

---------------------------------------------------------------------------
-- Male ramki: pet, cel celu, focus. To przyciski, ktore gra sama pokazuje i chowa.
---------------------------------------------------------------------------
local MINI = {
    { key = "pet", unit = "pet", name = "Pet", default = { "CENTER", -260, -185 } },
    { key = "tot", unit = "targettarget", name = "Cel celu", default = { "CENTER", 260, -185 } },
    { key = "focus", unit = "focus", name = "Focus", default = { "CENTER", -330, 110 } },
}

local function openMenu(unit)
    local drop = unit == "targettarget" and nil
        or unit == "player" and PlayerFrameDropDown or unit == "target" and TargetFrameDropDown
        or unit == "pet" and PetFrameDropDown or unit == "focus" and FocusFrameDropDown
    if drop then ToggleDropDownMenu(1, nil, drop, "cursor", 0, 0) end
end

local function clickable(b, unit)
    b:SetAttribute("unit", unit)
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "menu")
    b.menu = function() openMenu(unit) end
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnEnter", function(self)
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(unit)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function newMini(m)
    local b = CreateFrame("Button", "BystanderView_" .. m.key, UIParent, "SecureUnitButtonTemplate")
    b:SetWidth(MINI_W)
    b:SetHeight(MINI_H)
    clickable(b, m.unit)
    b.health = ns.NewBar(b)
    b.health:SetPoint("BOTTOMLEFT")
    b.name = ns.Text(b.health, 12, "LEFT", true)
    b.name:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, 15)
    b.name:SetWidth(MINI_W - 40)
    b.name:SetHeight(13)
    b.hp = ns.Text(b.health, 11, "RIGHT", true)
    b.hp:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 15)
    if m.key == "pet" then
        b.power = ns.NewBar(b)
        b.power:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1)
    end
    b.unit = m.unit
    return b
end

local function applyMini(m)
    local b = minis[m.key]
    if not b then return end
    ns.Secure("mini" .. m.key, function()
        b:SetScale(cfg.scale)
        ns.Place(b, "unit_" .. m.key, cfg.scale)       -- samo "pet" to pasek akcji peta
        if cfg[m.key] then
            RegisterUnitWatch(b)
        else
            UnregisterUnitWatch(b)
            b:Hide()
        end
    end)
    local tex = ns.FlatStyle(cfg.style)
    for _, bar in ipairs({ b.health, b.power }) do bar:Dress(cfg) end
    b.health:Shape(tex, MINI_W, 13, false, false)
    if b.power then b.power:Shape(tex, MINI_W, 7, false, false) end
end

local function drawMini(b)
    if not b:IsShown() then return end
    local d = read(b.unit)
    if not d then return end
    b.health:Value(d.hpmax > 0 and d.hp / d.hpmax or 0)
    b.health:Tint(healthColor(d))
    b.name:SetText(d.name)
    b.hp:SetText(d.state or d.hpmax > 0 and floor(d.hp / d.hpmax * 100 + 0.5) .. "%" or "")
    if b.power then
        local c = POWER[d.ptype] or POWER[0]
        b.power:Value(d.pwmax > 0 and d.pw / d.pwmax or 0)
        b.power:Tint(c[1], c[2], c[3])
        local mood = not d.fake and ns.class == "HUNTER" and HAPPY[GetPetHappiness() or 3]
        if mood then b.name:SetTextColor(mood[1], mood[2], mood[3]) else b.name:SetTextColor(1, 1, 1) end
    end
end

---------------------------------------------------------------------------
-- Odswiezanie
---------------------------------------------------------------------------
local function setSideShown(s, on)
    if s.on == on then return end
    s.on = on
    if on then s.health:Show() s.power:Show() else
        s.health:Hide()
        s.power:Hide()
        s.cast:Hide()
        s.castIcon:Hide()
        for _, t in ipairs({ s.name, s.hp, s.pw, s.castText }) do t:SetText("") end
        s.raid:Hide()
    end
end

local function glide(bar, to, k)
    local from = bar.value or to
    bar:Value(math.abs(to - from) < 0.004 and to or from + (to - from) * k)
end

local function drawSide(unit, s, k)
    local d = read(unit)
    setSideShown(s, d and true or false)
    if not d then s.who = nil return end
    if s.who ~= d.name then             -- nowy cel: bez animacji od poprzedniego
        s.who = d.name
        k = 1
    end
    local hp = d.hpmax > 0 and d.hp / d.hpmax or 0
    s.low = hp > 0 and hp < 0.25
    glide(s.health, hp, k)
    glide(s.power, d.pwmax > 0 and d.pw / d.pwmax or 0, k)
    if k == 1 then
        s.health:Settle()
        s.power:Settle()
    end
    s.health:Tint(healthColor(d))
    local c = POWER[d.ptype] or POWER[0]
    s.power:Tint(c[1], c[2], c[3])
    s.name:SetText((unit == "target" or cfg.playerName) and title(d) or "")
    s.hp:SetText(d.state or number(d.hp, d.hpmax))
    s.pw:SetText(number(d.pw, d.pwmax))
    s.pw:SetTextColor(c[1] * 0.5 + 0.5, c[2] * 0.5 + 0.5, c[3] * 0.5 + 0.5)
    local mark = unit == "target" and not d.fake and GetRaidTargetIndex("target")
    if mark then
        SetRaidTargetIconTexture(s.raid, mark)
        s.raid:Show()
    else
        s.raid:Hide()
    end
    drawCast(s, unit)
end

local function wantedAlpha()
    if fake() or UnitAffectingCombat("player") then return cfg.combat end
    if UnitExists("target") then return cfg.target end
    local d = data.player
    if d and d.hp and (d.hp < d.hpmax or (d.ptype == 0 or d.ptype == 3) and d.pw < d.pwmax) then return max(cfg.target, cfg.idle) end
    return cfg.idle
end

local acc, slow = 0, 0
local function onUpdate(_, elapsed)
    if cfg.fx then
        local now = GetTime()
        for _, s in pairs(sides) do
            if s.on then
                s.health:Animate(now, elapsed, s.low, true)
                s.power:Animate(now, elapsed)
                if s.cast:IsShown() then s.cast:Animate(now, elapsed) end
            end
        end
    end
    acc = acc + elapsed
    if acc < TICK then return end
    local k = min(1, acc * 9)
    slow = slow + acc
    acc = 0
    drawSide("player", sides.player, k)
    drawSide("target", sides.target, k)
    for _, b in pairs(minis) do drawMini(b) end
    drawPoints()
    local want, now = wantedAlpha(), hud.alpha or 0
    if want ~= now then
        now = math.abs(want - now) < 0.03 and want or now + (want - now) * 0.35
        hud.alpha = now
        hud:SetAlpha(now)
        points:SetAlpha(max(now, 0.6))
    end
    if slow >= 0.2 then
        slow = 0
        local t = GetTime()
        for _, a in ipairs(sides.target.auras) do
            if a:IsShown() then
                local left = a.ends and a.ends - t
                a.time:SetText(left and left > 0 and left < 600 and ns.Time(left) or "")
            end
        end
    end
end

---------------------------------------------------------------------------
-- Ramki Blizzarda
---------------------------------------------------------------------------
local function applyBlizzard()
    ns.Secure("blizzard", function()
        for _, f in ipairs({ PlayerFrame, TargetFrame, FocusFrame }) do ns.Banish(f, cfg.hideBlizzard) end
        ns.Banish(CastingBarFrame, cfg.hideCastBar and cfg.cast)
    end)
end

function ns.ApplyHud()
    if not hud then return end
    cfg = ns.db.hud
    layout()
    ns.Place(points, "points", cfg.scale)
    points:SetScale(cfg.scale)
    points.count = nil
    for _, m in ipairs(MINI) do applyMini(m) end
    applyBlizzard()
    sides.player.on, sides.target.on = nil, nil
    updateAuras()
end

local function newSide()
    local s = { auras = {} }
    s.health, s.power, s.cast = ns.NewBar(hud), ns.NewBar(hud), ns.NewBar(hud)
    s.cast.plain = true
    local top = CreateFrame("Frame", nil, hud)         -- napisy nad paskami
    top:SetAllPoints()
    top:SetFrameLevel(hud:GetFrameLevel() + 5)
    s.name, s.hp, s.pw = ns.Text(top, 14, "CENTER", true), ns.Text(top, 15, "CENTER", true), ns.Text(top, 12, "CENTER", true)
    s.castText = ns.Text(top, 12, "CENTER", true)
    s.castText:SetTextColor(1, 0.8, 0.35)
    s.castIcon = top:CreateTexture(nil, "ARTWORK")
    s.castIcon:SetWidth(18)
    s.castIcon:SetHeight(18)
    s.castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    s.raid = top:CreateTexture(nil, "OVERLAY")
    s.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    s.raid:SetWidth(18)
    s.raid:SetHeight(18)
    s.raid:Hide()
    return s
end

local function scaleHud(delta)
    cfg.size = ns.Clamp(cfg.size + delta * 10, 120, 420)
    ns.ApplyHud()
end

function ns.InitHud()
    cfg = ns.db.hud
    local _, class = UnitClass("player")
    ns.class = class

    ns.AddElement({ key = "hud", name = "HUD", page = "hud", center = true, default = { "CENTER", 0, 20 },
        size = function() return 110, 40 end, apply = ns.ApplyHud, scale = scaleHud })
    ns.AddElement({ key = "points", name = "Combo / runy", page = "hud", center = true, default = { "CENTER", 0, -58 },
        size = function() return 150 * cfg.scale, 24 * cfg.scale end, apply = ns.ApplyHud,
        off = function() return not cfg.points end })
    for _, m in ipairs(MINI) do
        ns.AddElement({ key = "unit_" .. m.key, name = m.name, page = "hud", center = true, default = m.default,
            size = function() return MINI_W * cfg.scale, MINI_H * cfg.scale end, apply = function() applyMini(m) end,
            off = function() return not cfg[m.key] end })
    end

    hud = CreateFrame("Frame", "BystanderViewHud", UIParent)
    ns.hud, ns.sides, ns.minis, ns.clicks = hud, sides, minis, clicks
    hud:SetWidth(110)
    hud:SetHeight(40)
    hud:SetFrameStrata("LOW")
    sides.player, sides.target = newSide(), newSide()
    for i = 1, MAX_AURAS * 2 do sides.target.auras[i] = newAura() end

    points = CreateFrame("Frame", nil, UIParent)
    ns.points = points
    points:SetWidth(150)
    points:SetHeight(24)
    points:SetFrameStrata("LOW")
    points.pips = {}
    for i = 1, 6 do
        local p = ns.NewBar(points)
        p:Dress({ shadow = 0, fx = false })
        p:Shape("pip", 20, 20, true)
        p.text = ns.Text(p, 10, "CENTER", true)
        p.text:SetPoint("TOP", p, "BOTTOM", 0, 2)
        points.pips[i] = p
    end

    ns.Secure("hudcreate", function()
        for _, unit in ipairs({ "player", "target" }) do
            local b = CreateFrame("Button", "BystanderView_" .. unit, UIParent, "SecureUnitButtonTemplate")
            clickable(b, unit)
            clicks[unit] = b
            if unit == "target" then RegisterUnitWatch(b) end
        end
        for _, m in ipairs(MINI) do minis[m.key] = newMini(m) end
        ns.ApplyHud()
    end)
    if not minis.pet then ns.ApplyHud() end     -- /reload w walce: przyciski po walce, paski od razu
    hud:SetScript("OnUpdate", onUpdate)
    ns.On("PLAYER_TARGET_CHANGED", updateAuras)
    ns.On("UNIT_AURA", function(unit) if unit == "target" then updateAuras() end end)
    ns.Listen(function(what)
        if what == "unlock" or what == "test" then ns.ApplyHud() end
    end)
end
