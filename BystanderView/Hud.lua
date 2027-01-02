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
local POWER = { [0] = "mana", [1] = "rage", [2] = "focus", [3] = "energy", [6] = "runic" }     -- klucze look.colors
local HAPPY = { { 1, 0.3, 0.3 }, { 1, 0.85, 0.3 }, { 0.4, 1, 0.4 } }

local cfg, look, hud, points
local sides = {}                -- player, target
local minis = {}                -- pet, targettarget, focus
local clicks = {}               -- przyciski klikniecia: player, target

-- Czesci, ktore mozna przesuwac osobno: klucz, nazwa, krotka nazwa na uchwycie. "side" to cala strona.
local PARTS = {
    { "health", "zycie", "Zycie" }, { "power", "moc", "Moc" }, { "cast", "pasek rzucania", "Czar" },
    { "castText", "napis rzucania", "Napis czaru" }, { "name", "nazwa", "Nazwa" }, { "hp", "liczba zycia", "Liczba zycia" },
    { "pw", "liczba mocy", "Liczba mocy" }, { "auras", "buffy i debuffy", "Buffy" },
}

---------------------------------------------------------------------------
-- Dane jednostki. W trybie przesuwania i /bview test sa zmyslone, zeby bylo co ustawiac.
---------------------------------------------------------------------------
local FAKE = {
    player = { name = "Ty", class = "PALADIN", hp = 21400, hpmax = 26800, pw = 9100, pwmax = 13000, ptype = 0, level = 80 },
    target = { name = "Przeciwnik", rank = "elite", hp = 13900, hpmax = 24100, pw = 11800, pwmax = 14000, ptype = 0, level = 80 },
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
    d.guid = UnitGUID(unit)
    d.name = UnitName(unit)
    local _, class = UnitClass(unit)
    d.class = UnitIsPlayer(unit) and class or nil
    d.hp, d.hpmax = UnitHealth(unit), UnitHealthMax(unit)
    d.ptype = UnitPowerType(unit)
    d.pw, d.pwmax = UnitPower(unit), UnitPowerMax(unit)
    d.level = UnitLevel(unit)
    d.rank = ns.UnitRank(unit)
    if not UnitIsConnected(unit) then d.state = "Offline" elseif UnitIsDeadOrGhost(unit) then d.state = "Martwy" end
    return d
end

local function healthColor(d)
    if d.state then return 0.5, 0.5, 0.5 end
    local colors = look.colors
    if cfg.color == "green" then return unpack(colors.health) end
    if cfg.color == "percent" then
        local p = d.hpmax > 0 and d.hp / d.hpmax or 0
        return min(1, 2 - 2 * p), min(1, 2 * p), 0.1
    end
    local c = d.class and RAID_CLASS_COLORS[d.class]
    if c then return c.r, c.g, c.b end
    if d.fake or d.unit == "vehicle" or d.unit == "pet" then return unpack(colors.friend) end
    if UnitIsTapped(d.unit) and not UnitIsTappedByPlayer(d.unit) then return 0.55, 0.55, 0.55 end
    local r = UnitReaction(d.unit, "player") or 4
    return unpack(r >= 5 and colors.friend or r == 4 and colors.neutral or colors.enemy)
end

local function powerColor(d) return unpack(look.colors[POWER[d.ptype] or "mana"]) end

local function number(v, top)
    if cfg.numbers == "none" or top <= 0 then return "" end
    local pct = floor(v / top * 100 + 0.5) .. "%"
    if cfg.numbers == "percent" then return pct end
    if cfg.numbers == "value" then return ns.Short(v) end
    return ns.Short(v) .. "  " .. pct
end

local function title(d)
    local level = d.level and (d.level < 0 and "??" or d.level) or ""
    local rank = d.rank
    if rank == "elite" or rank == "rareelite" then level = level .. "+" end
    if rank == "boss" then level = ns.RankText(rank) elseif rank and cfg.rank then level = level .. " " .. ns.RankText(rank) end
    return "|cff999999" .. level .. "|r " .. (d.name or "")
end

---------------------------------------------------------------------------
-- Rzucanie czarow
---------------------------------------------------------------------------
-- Gra daje przepisom ikone wspolna dla calego zawodu (bandaze i jedzenie: ciemna runa). Icons.lua zna wlasciwe.
-- O rzucanym czarze klient mowi tylko nazwe i range, wiec szukamy po nich, a z dziennika walki po id.
local byId, byName, namesReady
local function learnById()
    byId = {}
    for icon, ids in pairs(ns.icons) do
        icon = "Interface\\Icons\\" .. icon
        for id in ids:gmatch("%d+") do byId[tonumber(id)] = icon end
    end
end

-- Nazwy czarow dopiero przy pierwszym szukaniu po nazwie (przy logowaniu wystarczy byId).
-- Id rosna, wiec przy powtorzonych nazwach wybor jest zawsze ten sam.
local function learnNames()
    namesReady = true
    byName = {}
    local ids = {}
    for id in pairs(byId) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local name, rank, own = GetSpellInfo(id)
        if name then
            local v = { byId[id], own }
            byName[name] = byName[name] or v
            if rank and rank ~= "" then byName[name .. "|" .. rank] = byName[name .. "|" .. rank] or v end
        end
    end
end

-- craft: gra mowi, ze to rzemioslo. Inny czar o tej samej nazwie ma inna ikone i zostaje przy swojej.
function ns.SpellIcon(icon, id, name, rank, craft)
    if not byId then learnById() end
    if id and byId[id] then return byId[id] end
    if name then
        if not namesReady then learnNames() end
        local v = byName[name .. "|" .. (rank or "")] or byName[name]
        if v and (craft or v[2] == icon) then return v[1] end
    end
    return icon
end

-- Zwraca nazwe, ikone, postep 0-1, pozostaly czas, czy nie da sie przerwac.
function ns.CastOf(unit)
    local name, rank, _, icon, from, to, craft, _, solid = UnitCastingInfo(unit)
    local channel
    if not name then
        name, rank, _, icon, from, to, craft, solid = UnitChannelInfo(unit)
        channel = true
    end
    if not name or not from or to <= from then return end
    local now = GetTime() * 1000
    local p = ns.Clamp((now - from) / (to - from), 0, 1)
    return name, ns.SpellIcon(icon, nil, name, rank, craft), channel and 1 - p or p, max(0, (to - now) / 1000), solid
end

local function drawCast(s, unit, made)
    local name, icon, p, left, solid
    if made then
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
    s.cast:Tint(unpack(solid and look.colors.solid or look.colors.cast))
    s.castText:SetText(name .. " |cffffffff" .. ns.Time(left) .. "|r")
    ns.SetIcon(s.castIcon, icon)
    s.castIcon:Show()
end

---------------------------------------------------------------------------
-- Uklad
---------------------------------------------------------------------------
-- dir = -1 gracz (lewo), 1 cel (prawo). root: ramka, ktorej srodek jest srodkiem ukladu, h: wysokosc.
-- Zwraca pole klikniecia wzgledem srodka HUD-a. W s.at zostaja miejsca czesci, dla uchwytow.
local function layoutSide(s, dir, style, root, h, gap)
    local flip = dir > 0
    local at = {}
    s.at = at
    -- przesuniecie czesci z trybu przesuwania; podglad (bez s.unit) pokazuje sam styl
    local sx, sy = 0, 0
    if s.unit then
        local _
        _, sx, sy = ns.Pos(s.unit .. ".side")
    end
    local function off(part)
        if not s.unit then return 0, 0 end
        local _, x, y = ns.Pos(s.unit .. "." .. part)
        return sx + x, sy + y
    end
    local ax, ay = off("health")
    local bx, by = off("power")
    local cx, cy = off("cast")
    local nx, ny = off("name")
    local lx, ly = off("hp")
    local mx, my = off("pw")
    local wx, wy = off("castText")
    local ux, uy = off("auras")
    local inner = flip and "LEFT" or "RIGHT"            -- krawedz od strony postaci
    local bars = { s.health, s.power, s.cast }
    local kinds = { style, ns.PartStyle(style, look.power, "power"), ns.PartStyle(style, look.cast, "cast") }
    local tx, ty = dir * look.textX, look.textY         -- przesuniecie napisow z opcji
    for _, b in ipairs(bars) do b:ClearAllPoints() end
    for _, t in ipairs({ s.name, s.hp, s.pw, s.castText, s.castIcon, s.raid }) do t:ClearAllPoints() end
    if style.kind == "side" then s.raid:SetPoint("CENTER", s.health, "CENTER") else s.raid:SetPoint("BOTTOM", s.name, "TOP", 0, 2) end
    s.hp:SetJustifyH("CENTER")
    s.pw:SetJustifyH("CENTER")
    s.name:SetJustifyH("CENTER")
    s.castText:SetJustifyH("CENTER")

    -- duza kula w calosci nad mala: w miejscu styku widac tylko jej oprawe
    local level = root:GetFrameLevel()
    s.power:Level(level + 1)
    s.cast:Level(level + 1)
    s.health:Level(level + (style.kind == "orb" and 4 or 1), level)

    if style.kind == "side" then
        local u = h / 256
        local extra = style.grow and 0 or 55
        local x, wide = gap + extra, 0
        for i, b in ipairs(bars) do
            local st = kinds[i]
            local bh = style.grow and h * (1 + (i - 1) * (st.grow / 124 + 2 * look.space / h)) or h
            local bw = bh * (st.ratio or 0.5)
            b:Shape(st.key, bw, bh, true, flip)
            -- tekstura siega dalej niz rysunek, stad przesuniecie o niewykorzystana czesc
            local ox, oy = off(PARTS[i][1])
            b:SetPoint(inner, root, "CENTER", dir * (x - bw + st.inner * bh / 256) + ox, oy)
            at[PARTS[i][1]] = { dir * (x + st.inner * bh / 256 * 0.8) + ox, (2 - i) * h * 0.2 + oy }
            wide = max(wide, x + st.inner * u + 6)
            if not style.grow then x = x + st.step * u + look.space end
        end
        local reach = style.grow and h * (1 + 2 * style.grow / 124) / 2 + 2 * look.space or h / 2
        if style.deep then reach = reach + h * 0.07 end         -- ozdoby na koncach
        s.reach = style.grow and reach or max(wide, x + 40 * u)            -- dokad siega rysunek, dla podgladu
        x = dir * max(88, gap + extra + 25)
        s.name:SetPoint("TOP", root, "CENTER", x + tx + nx, ty - reach - 6 + ny)
        s.hp:SetPoint("TOP", root, "CENTER", x + tx + lx, ty - reach - 24 + ly)
        s.pw:SetPoint("TOP", root, "CENTER", x + tx + mx, ty - reach - 41 + my)
        s.castText:SetPoint("BOTTOM", root, "CENTER", x + wx, reach + 8 + wy)
        at.name, at.hp, at.pw = { x + tx + nx, ty - reach - 13 + ny }, { x + tx + lx, ty - reach - 31 + ly }, { x + tx + mx, ty - reach - 48 + my }
        at.castText = { x + wx, reach + 15 + wy }
        s.castIcon:SetPoint("BOTTOM", s.castText, "TOP", 0, 3)
        s.auraX, s.auraY = x + ux, -reach - 60 + uy
        return x + tx + lx, ty - reach - 30 + ly, 160, 52
    end

    -- napisy na paskach i kulach ida za nimi, wiec ich wlasne przesuniecie liczy sie od paska
    local function numbers()
        local function hang(t, bar, part, x, y)
            local _, ox, oy = ns.Pos((s.unit or "") .. "." .. part)
            if not s.unit then ox, oy = 0, 0 end
            t:SetPoint("CENTER", s[bar], "CENTER", x + ox, y + oy)
            at[part] = { at[bar][1] + x + ox, at[bar][2] + y + oy }
        end
        hang(s.hp, "health", "hp", tx, ty)
        hang(s.pw, "power", "pw", tx, ty)
        hang(s.castText, "cast", "castText", 0, 0)
    end

    if style.kind == "bar" then
        local w = h * look.length
        local hh, ph, ch = h * 0.115 * look.health, h * 0.07 * look.second, h * 0.085 * look.third
        local x, y = dir * (gap + (style.deep and 98 or 90)), h * -0.12
        local air = (style.deep and h * 0.035 or 1) + look.space        -- miejsce na ramki i cienie
        s.health:Shape(style.key, w, hh, false, false, flip)          -- zawsze ubywa w lewo (jak u gracza)
        s.power:Shape(kinds[2].key, w, ph, false, false, flip)
        s.cast:Shape(kinds[3].key, w, ch, false, false, flip)
        s.health:SetPoint("TOP" .. inner, root, "CENTER", x + ax, y + ay)
        s.power:SetPoint("TOP" .. inner, root, "CENTER", x + bx, y - hh - air + by)
        s.cast:SetPoint("TOP" .. inner, root, "CENTER", x + cx, y - hh - ph - 5 - 2 * air + cy)
        local mid = x + dir * w / 2
        s.name:SetPoint("BOTTOM", root, "CENTER", mid + tx + nx, y + 3 + (style.deep and h * 0.035 or 1) + ty + ny)
        at.health, at.power = { mid + ax, y - hh / 2 + ay }, { mid + bx, y - hh - air - ph / 2 + by }
        at.cast, at.name = { mid + cx, y - hh - ph - 5 - 2 * air - ch / 2 + cy }, { mid + tx + nx, y + 10 + (style.deep and h * 0.035 or 1) + ty + ny }
        numbers()
        s.castIcon:SetPoint("RIGHT", s.cast, "LEFT", kinds[3].trim and -w * 0.115 - 3 or kinds[3].deep and -8 or -3, 0)
        s.reach = w * 0.63
        s.auraX, s.auraY = mid + ux, y - hh - ph - ch - 13 - 3 * air + uy
        return mid + ax, y - (hh + ph) / 2 + 8 + ay, w, hh + ph + 18
    end

    -- kule
    local big, small = h * 0.5 * look.health, h * 0.3 * look.second
    local edge = style.deep and h * 0.04 or 0           -- oprawa kuli
    local x, y = dir * (gap + 70 + edge + big / 2), h * -0.22
    s.health:Shape(style.key, big, big, true, flip)
    s.power:Shape(kinds[2].key, small, small, true, flip)
    s.cast:Shape(kinds[3].key, big * 1.25, 14 * look.third, false, false, flip)
    local px, py = x + dir * (big * 0.5 + small * (style.deep and 0.36 or 0.28) + edge + look.space), y - big * 0.3
    s.health:SetPoint("CENTER", root, "CENTER", x + ax, y + ay)
    s.power:SetPoint("CENTER", root, "CENTER", px + bx, py + by)
    s.cast:SetPoint("TOP", root, "CENTER", x + cx, y - big / 2 - 6 - 1.4 * edge + cy)
    s.name:SetPoint("BOTTOM", root, "CENTER", x + tx + nx, y + big / 2 + 4 + 1.6 * edge + ty + ny)
    at.health, at.power = { x + ax, y + ay }, { px + bx, py + by }
    at.cast, at.name = { x + cx, y - big / 2 - 13 - 1.4 * edge + cy }, { x + tx + nx, y + big / 2 + 11 + 1.6 * edge + ty + ny }
    numbers()
    s.castIcon:SetPoint("RIGHT", s.cast, "LEFT", kinds[3].trim and -big * 0.14 - 3 or kinds[3].deep and -8 or -3, 0)
    s.reach = big * 0.5 + small + 2 * edge + look.space
    s.auraX, s.auraY = x + ux, y - big / 2 - 14 - 14 * look.third - 2 * edge + uy
    return x + ax, y + ay, big, big
end

local function dressSide(s)
    for _, b in ipairs({ s.health, s.power, s.cast }) do b:Dress(cfg) end
    local f = cfg.font
    ns.SetFont(s.name, look, f)
    ns.SetFont(s.hp, look, f + 1)
    ns.SetFont(s.pw, look, max(8, f - 2))
    ns.SetFont(s.castText, look, max(8, f - 2))
    s.name:SetHeight(f + 2)
    s.rank:SetWidth(f * 2 * cfg.rankSize)
    s.rank:SetHeight(f * 2 * cfg.rankSize)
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
    local size, step = look.aura, look.aura + 2
    for i, a in ipairs(s.auras) do
        a:ClearAllPoints()
        local row = i > MAX_AURAS and 1 or 0
        local col = (i - 1) % MAX_AURAS
        a:SetPoint("TOPLEFT", hud, "CENTER", s.auraX - MAX_AURAS * step / 2 + col * step, s.auraY - row * (size + 12))
    end
end

local function dressPip(p)
    p:Dress({ shadow = cfg.shadow, fx = false, look = look })
    p:Shape(look.pip, look.pipSize, look.pipSize, true)
    ns.SetFont(p.text, look, 10)
end

local function layout()
    local style = ns.StyleOf(cfg.style)
    for _, a in ipairs(sides.target.auras) do ns.SizeIcon(a, look.aura, cfg.shadow) end
    for _, p in ipairs(points.pips) do dressPip(p) end
    ns.Place(hud, "hud", cfg.scale)
    hud:SetScale(cfg.scale)
    for unit, s in pairs(sides) do
        dressSide(s)
        s.cx, s.cy, s.cw, s.ch = layoutSide(s, unit == "player" and -1 or 1, style, hud, cfg.size, cfg.gap)
        s.name:SetWidth(s.cw + 30)
    end
    sides.target.at.auras = { sides.target.auraX, sides.target.auraY - look.aura }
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
    ns.Flat(a, 1)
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

local function drawAura(a, icon, count, debuff, mine, index, filter, ends)
    ns.SetIcon(a.icon, icon)
    a.count:SetText(count and count > 1 and count or "")
    a.index, a.filter, a.ends = index, filter, ends
    local left = ends and ends - GetTime()
    a.time:SetText(left and left > 0 and left < 600 and ns.Time(left) or "")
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
                drawAura(a, "Interface\\Icons\\INV_Misc_QuestionMark", i, row == 2, i < 3, nil, nil, GetTime() + i * 14)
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
                        drawAura(a, icon, count, row == 2, mine, i, filter, length and length > 0 and ends or nil)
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
    local inVehicle = UnitHasVehicleUI("player")
    if not cfg.points then
        shown = 0
    elseif not inVehicle and class == "DEATHKNIGHT" then
        shown = 6
        for i, id in ipairs(RUNES) do
            local start, length, ready = GetRuneCooldown(id)
            local c = RUNE_COLORS[GetRuneType(id) or 1] or RUNE_COLORS[1]
            local p = 1
            if not ready and start and length and length > 0 then p = (GetTime() - start) / length end
            pips[i]:Tint(c[1], c[2], c[3], ready and 1 or 0.5)
            pips[i]:Value(p)
        end
    elseif not inVehicle and class == "SHAMAN" then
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
                pips[i]:Tint(unpack(n == 5 and look.colors.comboFull or look.colors.combo))
            end
        end
    end
    if shown ~= points.count then
        points.count = shown
        for i, p in ipairs(pips) do
            if i <= shown then
                p:ClearAllPoints()
                p:SetPoint("CENTER", points, "CENTER", (i - (shown + 1) / 2) * (look.pipSize + look.pipGap), 0)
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
    if unit == "player" then b:SetAttribute("toggleForVehicle", true) end
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "menu")
    b.menu = function() openMenu(unit) end
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnEnter", function(self)
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(unit == "player" and UnitHasVehicleUI("player") and "vehicle" or unit)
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
    local top = CreateFrame("Frame", nil, b.health)     -- nad swiatlami paska
    top:SetAllPoints()
    top:SetFrameLevel(b.health:GetFrameLevel() + 3)
    b.name = ns.Text(top, 12, "LEFT", true)
    b.name:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, 15)
    b.name:SetWidth(MINI_W - 40)
    b.name:SetHeight(13)
    b.hp = ns.Text(top, 11, "RIGHT", true)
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
    ns.SetFont(b.name, look, 12)
    ns.SetFont(b.hp, look, 11)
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
    if not d.fake and ns.UnitFoe(b.unit) then b.health:Halo(ns.FoeGlow()) else b.health:Halo() end
    b.hp:SetText(d.state or d.hpmax > 0 and floor(d.hp / d.hpmax * 100 + 0.5) .. "%" or "")
    if b.power then
        b.power:Value(d.pwmax > 0 and d.pw / d.pwmax or 0)
        b.power:Tint(powerColor(d))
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
        s.rank:Hide()
        ns.ShowFoeBadge(s.claws)
        s.foe = nil
        s.name:SetTextColor(1, 1, 1)
        s.health:Halo()
    end
end

local function glide(bar, to, k)
    local from = bar.value or to
    bar:Value(math.abs(to - from) < 0.004 and to or from + (to - from) * k)
end

local function drawSide(unit, s, k, d)
    setSideShown(s, d and true or false)
    if not d then s.who = nil return end
    local who = d.guid or d.name
    if s.who ~= who then                 -- nowy cel (takze inna jednostka o tej samej nazwie): bez animacji
        s.who = who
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
    local r, g, b = powerColor(d)
    s.power:Tint(r, g, b)
    s.name:SetText((unit == "target" or cfg.playerName) and title(d) or "")
    if unit == "target" and d.rank and cfg.rank then
        s.rank:SetTexture(ns.MEDIA .. "rank_" .. d.rank)
        s.rank:ClearAllPoints()
        s.rank:SetPoint("RIGHT", s.name, "CENTER", -s.name:GetStringWidth() / 2 - 3, 1)
        s.rank:Show()
    else
        s.rank:Hide()
    end
    -- podglad i dane testowe pokazuja, jak wyglada cel, ktory atakuje
    local foe
    if unit == "target" then
        local a = ns.db.attack
        if d.fake then foe = a.on and a.frames else foe = ns.UnitFoe("target") end
    end
    if foe then
        s.health:Halo(ns.FoeGlow())
        if not s.foe then ns.FoeBadge(s.claws, cfg.font * 1.5) end
        s.claws:ClearAllPoints()
        s.claws:SetPoint("CENTER", s.name, "CENTER", s.name:GetStringWidth() / 2 + 6 + s.claws.size / 2, 1)
        ns.ShowFoeBadge(s.claws, true)
        s.name:SetTextColor(1, 0.6, 0.5)
    else
        if s.foe then
            s.health:Halo()
            s.name:SetTextColor(1, 1, 1)
        end
        ns.ShowFoeBadge(s.claws)
    end
    s.foe = foe
    s.hp:SetText(d.state or number(d.hp, d.hpmax))
    s.pw:SetText(number(d.pw, d.pwmax))
    s.pw:SetTextColor(r * 0.5 + 0.5, g * 0.5 + 0.5, b * 0.5 + 0.5)
    local mark = unit == "target" and not d.fake and GetRaidTargetIndex("target")
    if mark then
        SetRaidTargetIconTexture(s.raid, mark)
        s.raid:Show()
    else
        s.raid:Hide()
    end
    drawCast(s, unit, d.fake)
end

local function wantedAlpha()
    if fake() or UnitAffectingCombat("player") then return cfg.combat end
    if UnitExists("target") then return cfg.target end
    local d = data.player
    if d and d.hp and (d.hp < d.hpmax or (d.ptype == 0 or d.ptype == 3) and d.pw < d.pwmax) then return max(cfg.target, cfg.idle) end
    return cfg.idle
end

local function animate(list, elapsed)
    if not cfg.fx then return end
    local now = GetTime()
    for _, s in pairs(list) do
        if s.on then
            s.health:Animate(now, elapsed, s.low, true)
            s.power:Animate(now, elapsed)
            if s.cast:IsShown() then s.cast:Animate(now, elapsed) end
        end
    end
    for _, b in pairs(minis) do
        if b:IsShown() then b.health:Animate(now, elapsed) end
    end
end

local acc, slow = 0, 0
local function onUpdate(_, elapsed)
    animate(sides, elapsed)
    if sides.target.foe then ns.AnimateFoe(sides.target.claws, GetTime(), UnitGUID("target")) end
    acc = acc + elapsed
    if acc < TICK then return end
    local k = min(1, acc * 9)
    slow = slow + acc
    acc = 0
    drawSide("player", sides.player, k, read("player"))
    drawSide("target", sides.target, k, read("target"))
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
    if ns.SyncComboFrame then ns.SyncComboFrame() end
end

function ns.ApplyHud()
    if not hud then return end
    cfg = ns.db.hud
    look = cfg.look
    layout()
    ns.Place(points, "points", cfg.scale)
    points:SetScale(cfg.scale)
    points.count = nil
    for _, m in ipairs(MINI) do applyMini(m) end
    applyBlizzard()
    sides.player.on, sides.target.on, sides.target.foe = nil, nil, nil
    updateAuras()
    if ns.RefreshAttackLook then ns.RefreshAttackLook() end        -- czcionka i kolory listy ida za wygladem HUD-u
    if ns.hudPreview and ns.hudPreview:IsShown() then ns.ShowHudPreview() end
end

local function newSide(parent, unit)
    local s = { auras = {}, unit = unit }
    s.health, s.power, s.cast = ns.NewBar(parent), ns.NewBar(parent), ns.NewBar(parent)
    s.cast.plain = true
    local top = CreateFrame("Frame", nil, parent)       -- napisy nad paskami
    top:SetAllPoints()
    top:SetFrameLevel(parent:GetFrameLevel() + 8)      -- duza kula ze swiatlami siega 5
    s.name, s.hp, s.pw = ns.Text(top, 14, "CENTER", true), ns.Text(top, 15, "CENTER", true), ns.Text(top, 12, "CENTER", true)
    s.castText = ns.Text(top, 12, "CENTER", true)
    s.castText:SetTextColor(1, 0.8, 0.35)
    s.castIcon = top:CreateTexture(nil, "ARTWORK")
    s.castIcon:SetWidth(18)
    s.castIcon:SetHeight(18)
    s.castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    s.rank = top:CreateTexture(nil, "OVERLAY")          -- smok elite albo rare przed nazwa
    s.rank:Hide()
    s.claws = ns.NewFoeBadge(top)                       -- cel bije ciebie
    s.raid = top:CreateTexture(nil, "OVERLAY")
    s.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    s.raid:SetWidth(18)
    s.raid:SetHeight(18)
    s.raid:Hide()
    return s
end

---------------------------------------------------------------------------
-- Podglad w oknie opcji: ten sam uklad, pomniejszony, z danymi testowymi. Zycie co chwile spada,
-- zeby bylo widac slad po stracie i puls. Paski i kule staja jedne pod drugimi.
---------------------------------------------------------------------------
local STEPS = { 0.94, 0.7, 0.45, 0.16 }
local stage

local function stageData(unit, now)
    local d, i = {}, floor(now / 2.2) + (unit == "target" and 2 or 0)
    for k, v in pairs(FAKE[unit]) do d[k] = v end
    d.fake, d.hp = true, floor(d.hpmax * STEPS[i % #STEPS + 1])
    return d
end

local function stageUpdate(self, elapsed)
    animate(self.sides, elapsed)
    if self.sides.target.foe then ns.AnimateFoe(self.sides.target.claws, GetTime()) end
    self.acc = (self.acc or 0) + elapsed
    if self.acc < TICK then return end
    local k, now = min(1, self.acc * 9), GetTime()
    self.acc = 0
    for unit, s in pairs(self.sides) do drawSide(unit, s, k, stageData(unit, now)) end
end

function ns.ShowHudPreview(panel)
    if not hud then return end
    if not stage then
        stage = CreateFrame("Frame", nil, panel)
        stage:SetAllPoints()
        ns.hudPreview, stage.roots, stage.sides, stage.pips = stage, {}, {}, {}
        for _, unit in ipairs({ "player", "target" }) do
            local root = CreateFrame("Frame", nil, stage)
            root:SetWidth(10)
            root:SetHeight(10)
            stage.roots[unit], stage.sides[unit] = root, newSide(root)
        end
        for i = 1, 5 do
            local p = ns.NewBar(stage)
            p.text = ns.Text(p, 10, "CENTER", true)
            p:SetPoint("CENTER")
            stage.pips[i] = p
        end
        stage:SetScript("OnUpdate", stageUpdate)
    end
    local W, H = stage:GetWidth(), stage:GetHeight() - 40
    local style = ns.StyleOf(cfg.style)
    for unit, s in pairs(stage.sides) do
        local dir, root = unit == "player" and -1 or 1, stage.roots[unit]
        dressSide(s)
        local x, y = layoutSide(s, dir, style, root, cfg.size, 0)
        s.name:SetWidth(200)
        s.on, s.foe = nil, nil
        local fit, dx, dy = 1, 0, 0
        if style.kind == "side" then
            fit = min(W / (2 * s.reach + 16), H / (cfg.size * 1.15 + 160))
            dy = 6 / fit
        else
            fit = min(1, (W - 24) / (2 * s.reach))
            dx, dy = -x, -y + -dir * H * 0.25 / fit
        end
        root:SetScale(fit)
        root:ClearAllPoints()
        root:SetPoint("CENTER", stage, "CENTER", dx, dy)
    end
    for i, p in ipairs(stage.pips) do
        dressPip(p)
        p:SetAlpha(cfg.points and 1 or 0)
        p:ClearAllPoints()
        p:SetPoint("BOTTOM", stage, "BOTTOM", (i - 3) * (look.pipSize + look.pipGap), 12)
        p:Value(i < 4 and 1 or 0)
        p:Tint(unpack(look.colors.combo))
    end
    stage:Show()
end

local function scaleHud(delta)
    cfg.size = ns.Clamp(cfg.size + delta * 10, 120, 420)
    ns.ApplyHud()
end

-- Kolko nad uchwytem czesci: to, co w tym stylu ma swoja wielkosc.
local WHEEL = { health = "health", power = "second", cast = "third" }
local function scalePart(part)
    return function(delta)
        local key = WHEEL[part]
        if key and ns.StyleOf(cfg.style).kind ~= "side" then
            look[key] = floor(ns.Clamp(look[key] + delta * 0.05, 0.4, 2) * 100 + 0.5) / 100
        elseif part == "auras" then
            look.aura = ns.Clamp(look.aura + delta, 12, 40)
        elseif key or part == "side" then
            cfg.size = ns.Clamp(cfg.size + delta * 10, 120, 420)
        else
            cfg.font = ns.Clamp(cfg.font + delta, 8, 24)
        end
        ns.ApplyHud()
    end
end

local function addParts(unit, who, dir)
    local s = sides[unit]
    local function add(part, name, short, group, spot)
        ns.AddElement({
            key = unit .. "." .. part, name = who .. ": " .. name, short = short, page = "place", part = true, dir = dir,
            group = group, layer = part ~= "side" and "parts" or nil, apply = ns.ApplyHud, scale = scalePart(part),
            at = function()
                local _, x, y = ns.Pos("hud")
                local p = s.at[spot or part]
                return x + p[1] * cfg.scale, y + p[2] * cfg.scale
            end,
            zoom = function() return cfg.scale end,
            size = function() return #short * 6 + 12, 15 end,
            off = function()
                return part == "name" and unit == "player" and not cfg.playerName or (part == "cast" or part == "castText") and not cfg.cast
                    or part == "auras" and not cfg.auras
            end,
        })
    end
    add("side", "cala strona", who, "main", "health")
    for _, p in ipairs(PARTS) do
        if p[1] ~= "auras" or unit == "target" then add(p[1], p[2], p[3], unit) end
    end
end

function ns.InitHud()
    cfg = ns.db.hud
    look = cfg.look
    local _, class = UnitClass("player")
    ns.class = class

    ns.AddElement({ key = "hud", name = "Caly HUD", page = "hud", group = "main", center = true, default = { "CENTER", 0, 20 },
        size = function() return 110, 40 end, apply = ns.ApplyHud, scale = scaleHud })
    ns.AddElement({ key = "points", name = "Combo / runy", page = "hud", group = "main", center = true, default = { "CENTER", 0, -58 },
        size = function() return 150 * cfg.scale, 24 * cfg.scale end, apply = ns.ApplyHud,
        off = function() return not cfg.points end })
    for _, m in ipairs(MINI) do
        ns.AddElement({ key = "unit_" .. m.key, name = m.name, page = "hud", group = "main", center = true, default = m.default,
            size = function() return MINI_W * cfg.scale, MINI_H * cfg.scale end, apply = function() applyMini(m) end,
            off = function() return not cfg[m.key] end })
    end

    hud = CreateFrame("Frame", "BystanderViewHud", UIParent)
    ns.hud, ns.sides, ns.minis, ns.clicks = hud, sides, minis, clicks
    hud:SetWidth(110)
    hud:SetHeight(40)
    hud:SetFrameStrata("LOW")
    sides.player, sides.target = newSide(hud, "player"), newSide(hud, "target")
    addParts("player", "Ty", -1)
    addParts("target", "Cel", 1)
    for i = 1, MAX_AURAS * 2 do sides.target.auras[i] = newAura() end

    points = CreateFrame("Frame", nil, UIParent)
    ns.points = points
    points:SetWidth(150)
    points:SetHeight(24)
    points:SetFrameStrata("LOW")
    points.pips = {}
    for i = 1, 6 do
        local p = ns.NewBar(points)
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
