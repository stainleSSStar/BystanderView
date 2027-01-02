-- BystanderView - paski akcji: polozenie, liczba przyciskow, rzedy, wielkosc, widocznosc
--
-- Uzywane sa oryginalne przyciski gry, wiec zostaja skroty klawiszowe, makra i zawartosc paskow.
-- Glowny pasek sam wybiera strone (postawy, formy, skradanie, pojazdy) wedlug tych samych zasad co
-- pasek Blizzarda. Klawisze 1-= sa przypiete wprost do przyciskow, bo oryginalna obsluga po
-- schowaniu paska Blizzarda trafialaby w niewidoczny pasek postaw.
local ADDON, ns = ...

local _G, ipairs, max, ceil, floor = _G, ipairs, math.max, math.ceil, math.floor

local PAGES = "[bonusbar:5] 11; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; "
    .. "[bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; 1"
local ON_PAGE = [[
    local page = tonumber(newstate)
    self:SetAttribute("actionpage", page)
    for i = 1, 12 do
        self:GetFrameRef("button" .. i):SetAttribute("actionpage", page)
    end
]]
local MICRO = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton",
    "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "KeyRingButton" }

-- secure: zawiera przyciski, ktorych nie wolno ruszac w walce
local LIST = {
    { key = "main", name = "Pasek glowny", prefix = "ActionButton", n = 12, size = 36, default = { "BOTTOM", 0, 14 } },
    { key = "left", name = "Pasek dolny lewy", prefix = "MultiBarBottomLeftButton", n = 12, size = 36, page = 6, default = { "BOTTOM", 0, 54 } },
    { key = "right", name = "Pasek dolny prawy", prefix = "MultiBarBottomRightButton", n = 12, size = 36, page = 5, default = { "BOTTOM", 0, 94 } },
    { key = "side1", name = "Pasek boczny 1", prefix = "MultiBarRightButton", n = 12, size = 36, page = 3, default = { "RIGHT", -4, 0 } },
    { key = "side2", name = "Pasek boczny 2", prefix = "MultiBarLeftButton", n = 12, size = 36, page = 4, default = { "RIGHT", -44, 0 } },
    { key = "pet", name = "Pasek peta", prefix = "PetActionButton", n = 10, size = 30, default = { "BOTTOM", 420, 94 } },
    { key = "stance", name = "Postawy / formy", prefix = "ShapeshiftButton", n = 10, size = 30, default = { "BOTTOM", -68, 134 } },
    { key = "totem", name = "Pasek totemow", w = 230, h = 38, default = { "BOTTOM", -120, 134 } },
    { key = "vehicle", name = "Pojazd", w = 166, h = 30, default = { "BOTTOM", 340, 60 } },
    { key = "micro", name = "Menu gry", free = true, default = { "BOTTOMRIGHT", 0, 0 } },
    { key = "bags", name = "Torby", free = true, default = { "BOTTOMRIGHT", -4, 42 } },
    { key = "xp", name = "Doswiadczenie", free = true, default = { "BOTTOM", 0, 1 } },
}
ns.barList = LIST

local db
local bars = {}                 -- klucz -> ramka
ns.bars = bars

---------------------------------------------------------------------------
-- Wyglad przyciskow
---------------------------------------------------------------------------
local skinned = {}
local function skin(b, name)
    if skinned[b] then return end
    skinned[b] = true
    local icon = _G[name .. "Icon"]
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    for _, suffix in ipairs({ "NormalTexture", "NormalTexture2" }) do
        local border = _G[name .. suffix]
        if border then          -- gra stale przywraca te teksture, wiec wedruje poza ekran
            border:ClearAllPoints()
            border:SetPoint("TOP", UIParent, "BOTTOM", 0, -3000)
        end
    end
    local back = CreateFrame("Frame", nil, b)
    back:SetAllPoints()
    back:SetFrameLevel(max(0, b:GetFrameLevel() - 1))
    ns.Flat(back, 0.75)
    back:SetBackdropBorderColor(0, 0, 0, 1)
end

local function hotkeyShown(b)
    local hk = _G[b:GetName() .. "HotKey"]
    if not hk then return end
    if db.hotkeys then hk:Show() else hk:Hide() end
end

-- Czerwona ikona poza zasiegiem. Gra sprawdza zasieg co TOOLTIP_UPDATE_TIME, my zaraz po niej.
local far = {}
local function rangeColor(b)
    if db.range and far[b] then _G[b:GetName() .. "Icon"]:SetVertexColor(0.9, 0.2, 0.2) end
end

local function rangeCheck(b)
    if b.rangeTimer ~= TOOLTIP_UPDATE_TIME then return end
    hotkeyShown(b)
    if not db.range then return end
    local now = IsActionInRange(b.action) == 0
    if now == (far[b] or false) then return end
    far[b] = now
    if now then rangeColor(b) else ActionButton_UpdateUsable(b) end
end

---------------------------------------------------------------------------
-- Ukladanie
---------------------------------------------------------------------------
local function gridSize(n, perRow, size, gap)
    local cols = math.min(n, perRow)
    local rows = ceil(n / perRow)
    return cols * size + (cols - 1) * gap, rows * size + (rows - 1) * gap
end

local function layoutButtons(e, cfg)
    local bar = bars[e.key]
    local n = cfg.count or e.n
    for i = 1, e.n do
        local name = e.prefix .. i
        local b = _G[name]
        local col, row = (i - 1) % cfg.perRow, floor((i - 1) / cfg.perRow)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", bar, "TOPLEFT", col * (e.size + cfg.gap), -row * (e.size + cfg.gap))
        if db.skin then skin(b, name) end
        hotkeyShown(b)                                  -- takze pasek peta i form (bez cfg.count)
        if not cfg.count and db.hotkeys and e.key == "pet" and PetActionButton_SetHotkeys then
            PetActionButton_SetHotkeys(b)
        end
        if cfg.count then
            local text = _G[name .. "Name"]
            if db.names then text:Show() else text:Hide() end
            ActionButton_UpdateHotkeys(b, b.buttonType)
            b:SetAttribute("showgrid", db.empty and 1 or 0)
            if i > n then
                b:SetAttribute("statehidden", true)
                b:Hide()
            else
                b:SetAttribute("statehidden", nil)
                if db.empty or HasAction(b.action) then b:Show() else b:Hide() end
            end
        end
    end
    return gridSize(n, cfg.perRow, e.size, cfg.gap)
end

local function layoutMicro(cfg)
    local bar, n = bars.micro, 0
    for _, name in ipairs(MICRO) do
        local b = _G[name]
        if b then
            b:SetParent(bar)
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", (n % cfg.perRow) * (25 + cfg.gap), -36 - floor(n / cfg.perRow) * (36 + cfg.gap))
            n = n + 1
        end
    end
    local cols, rows = math.min(n, cfg.perRow), ceil(n / cfg.perRow)
    return cols * (25 + cfg.gap) + 3, rows * (36 + cfg.gap)
end

local function layoutBags(cfg)
    local bar = bars.bags
    local x, w, row = 0, 0, 0
    local n = ns.BagButtons() or #BAGS          -- przy jednym oknie na torby wystarcza sam plecak
    for i = n + 1, #BAGS do _G[BAGS[i]]:SetParent(ns.hidden) end
    for i = 1, n do                             -- od prawej: plecak, torby, pek kluczy
        local b = _G[BAGS[i]]
        if i > 1 and (i - 1) % cfg.perRow == 0 then x, row = 0, row + 1 end
        b:SetParent(bar)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -x, row * (37 + cfg.gap))
        x = x + b:GetWidth() + cfg.gap
        w = max(w, x - cfg.gap)
    end
    return w, (row + 1) * (37 + cfg.gap) - cfg.gap
end

local function layoutTotem()
    local f = MultiCastActionBarFrame
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", bars.totem, "BOTTOMLEFT", 0, 0)
end

-- show: always, combat, hover, never. W trybie przesuwania wszystko jest widoczne.
local function visibility(bar, cfg)
    bar.hover = nil
    UnregisterStateDriver(bar, "visibility")
    if ns.unlocked then
        bar:Show()
        bar:SetAlpha(1)
        return
    end
    bar:SetAlpha(cfg.alpha)
    if cfg.show == "never" then
        bar:Hide()
    else
        local rule = cfg.show == "combat" and "[combat] show; hide" or nil
        if bar == bars.pet then         -- gra chowa bez peta tylko swoja ramke, nie przyciski
            rule = rule and "[bonusbar:5] hide; [pet,combat] show; hide" or "[bonusbar:5] hide; [pet] show; hide"
        end
        if rule then RegisterStateDriver(bar, "visibility", rule) else bar:Show() end
        if cfg.show == "hover" then
            bar.hover = true
            bar:SetAlpha(0)
        end
    end
end

local function apply(e)
    local bar, cfg = bars[e.key], db[e.key]
    if not bar then return end
    local function run()
        local w, h = e.w, e.h
        if e.prefix then
            w, h = layoutButtons(e, cfg)
        elseif e.key == "micro" then
            w, h = layoutMicro(cfg)
        elseif e.key == "bags" then
            w, h = layoutBags(cfg)
        elseif e.key == "totem" then
            layoutTotem()
        elseif e.key == "xp" then
            w, h = cfg.width, cfg.height
            bar.fill:Shape("flat", w, h, false, false)
            ns.UpdateXP()
        end
        bar:SetWidth(w)
        bar:SetHeight(h)
        bar:SetScale(cfg.scale)
        ns.Place(bar, e.key, cfg.scale)
        ns.Secure("show" .. e.key, function() visibility(bar, db[e.key]) end)
    end
    if e.free then run() else ns.Secure("bar" .. e.key, run) end
end

function ns.ApplyBars()
    if not bars.main then return end
    db = ns.db.bars
    if not db.range then
        ns.Secure("rangeicon", function()       -- wylaczone czerwone ikony wracaja od razu do normalnych
            local red
            for b in pairs(far) do
                if far[b] then red = red or {} red[#red + 1] = b end
            end
            for b in pairs(far) do far[b] = nil end
            if red then for _, b in ipairs(red) do ActionButton_UpdateUsable(b) end end
        end)
    end
    for _, e in ipairs(LIST) do apply(e) end
end

function ns.ApplyBar(key)
    for _, e in ipairs(LIST) do
        if e.key == key then apply(e) end
    end
end

---------------------------------------------------------------------------
-- Klawisze glownego paska
---------------------------------------------------------------------------
local bound
local bindSign, bindKeys
local function bind()
    local keys = {}
    for i = 1, 12 do
        for _, key in ipairs({ GetBindingKey("ACTIONBUTTON" .. i) }) do keys[#keys + 1] = { key, "ActionButton" .. i } end
    end
    local sign = ""
    for _, k in ipairs(keys) do sign = sign .. k[1] .. "=" .. k[2] .. ";" end
    bindSign, bindKeys = sign, keys                          -- najnowszy stan czyta funkcja po walce
    if sign == bound then return end            -- ustawienie skrotu samo wywoluje UPDATE_BINDINGS
    ns.Secure("bind", function()
        if bindSign == bound then return end    -- w trakcie walki skrot wrocil do poprzedniego
        bound = bindSign
        ClearOverrideBindings(bars.main)
        for _, k in ipairs(bindKeys) do SetOverrideBindingClick(bars.main, false, k[1], k[2]) end
    end)
end

---------------------------------------------------------------------------
-- Pasek doswiadczenia i reputacji
---------------------------------------------------------------------------
function ns.UpdateXP()
    local bar, cfg = bars.xp, db.xp
    if not bar then return end
    local rep, _, low, high, value = GetWatchedFactionInfo()
    local capped = UnitLevel("player") >= MAX_PLAYER_LEVEL or IsXPUserDisabled()
    local source = cfg.source
    if source == "auto" then source = capped and "rep" or "xp" end
    bar.tip = nil
    if source == "xp" and not capped then
        local v, top = UnitXP("player"), max(1, UnitXPMax("player"))
        bar.fill:Value(v / top)
        bar.fill:Tint(0.6, 0.3, 0.9)
        local rest = GetXPExhaustion()
        bar.tip = { "Doswiadczenie", ("%s / %s (%d%%)"):format(ns.Short(v), ns.Short(top), v / top * 100),
            rest and ("Wypoczecie: %s (%d%%)"):format(ns.Short(rest), rest / top * 100) or nil }
    elseif source == "rep" and rep then
        bar.fill:Value((value - low) / max(1, high - low))
        bar.fill:Tint(0.2, 0.65, 0.9)
        bar.tip = { rep, ("%s / %s"):format(ns.Short(value - low), ns.Short(high - low)) }
    end
    if bar.tip or ns.unlocked then bar.fill:Show() else bar.fill:Hide() end
end

local function createXP(bar)
    bar.fill = ns.NewBar(bar)
    bar.fill:SetPoint("CENTER")
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.tip[1])
        for i = 2, 3 do
            if self.tip[i] then GameTooltip:AddLine(self.tip[i], 1, 1, 1) end
        end
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ns.On("PLAYER_XP_UPDATE PLAYER_LEVEL_UP UPDATE_EXHAUSTION UPDATE_FACTION PLAYER_ENTERING_WORLD", ns.UpdateXP)
end

---------------------------------------------------------------------------
-- Pojazd: wysiadanie, celowanie w gore i w dol, przerwanie kontroli umyslu
---------------------------------------------------------------------------
local function vehicleButton(bar, x, icon, tip)
    local b = CreateFrame("Button", nil, bar)
    b:SetWidth(30)
    b:SetHeight(30)
    b:SetPoint("LEFT", x, 0)
    ns.Flat(b, 1)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", 2, -2)
    t:SetPoint("BOTTOMRIGHT", -2, 2)
    t:SetTexture(icon)
    b.icon = t
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:Hide()
    return b
end

local function createVehicle(bar)
    local leave = vehicleButton(bar, 0, "Interface\\Vehicles\\UI-Vehicles-Button-Exit-Up", "Opusc pojazd")
    leave.icon:SetTexCoord(0.140625, 0.859375, 0.140625, 0.859375)
    leave:SetScript("OnClick", function() VehicleExit() end)
    local up = vehicleButton(bar, 34, "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up", "Celuj wyzej")
    up.icon:SetTexCoord(0.25, 0.75, 0.25, 0.75)
    up:SetScript("OnMouseDown", function() VehicleAimUpStart() end)
    up:SetScript("OnMouseUp", function() VehicleAimUpStop() end)
    local down = vehicleButton(bar, 68, "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up", "Celuj nizej")
    down.icon:SetTexCoord(0.25, 0.75, 0.25, 0.75)
    down:SetScript("OnMouseDown", function() VehicleAimDownStart() end)
    down:SetScript("OnMouseUp", function() VehicleAimDownStop() end)
    for i = 1, 2 do             -- przyciski kontroli umyslu, gra sama je pokazuje
        local b = _G["PossessButton" .. i]
        b:SetParent(bar)
        b:ClearAllPoints()
        b:SetPoint("LEFT", bar, "LEFT", 68 + i * 34, 0)
    end
    bar.leave, bar.up, bar.down = leave, up, down
    local possess = rawget(_G, "IsPossessBarVisible")
    local function update()
        if CanExitVehicle() then leave:Show() else leave:Hide() end
        if UnitHasVehicleUI("player") and IsVehicleAimAngleAdjustable() then
            up:Show()
            down:Show()
        else
            up:Hide()
            down:Hide()
        end
        if possess and not possess() then
            for i = 1, 2 do _G["PossessButton" .. i]:Hide() end
        end
    end
    ns.On("UPDATE_BONUS_ACTIONBAR VEHICLE_UPDATE UNIT_ENTERED_VEHICLE UNIT_EXITED_VEHICLE PLAYER_ENTERING_WORLD", update)
    if rawget(_G, "PossessBar_Update") then hooksecurefunc("PossessBar_Update", update) end
    update()
end

---------------------------------------------------------------------------
-- Przejecie paskow Blizzarda
---------------------------------------------------------------------------
local function take(e)
    if e.key == "totem" and ns.shaman ~= true then return end
    local template = not e.free and "SecureHandlerStateTemplate" or nil
    local bar = CreateFrame("Frame", "BystanderViewBar_" .. e.key, UIParent, template)
    bars[e.key] = bar
    bar:SetFrameStrata("LOW")
    if e.page then bar:SetAttribute("actionpage", e.page) end
    if e.prefix then
        for i = 1, e.n do _G[e.prefix .. i]:SetParent(bar) end
    elseif e.key == "totem" then
        local f = MultiCastActionBarFrame
        f:SetParent(bar)
        f:SetMovable(true)
        f:SetUserPlaced(true)           -- gra nie przestawia ramek ustawionych przez gracza
    elseif e.key == "vehicle" then
        createVehicle(bar)
    elseif e.key == "xp" then
        createXP(bar)
    end
    if e.key == "main" then
        for i = 1, 12 do bar:SetFrameRef("button" .. i, _G["ActionButton" .. i]) end
        bar:SetAttribute("_onstate-page", ON_PAGE)
        RegisterStateDriver(bar, "page", PAGES)
    end
    ns.AddElement({
        key = e.key, name = e.name, page = "bars", group = "bars", default = e.default,
        size = function() return bar:GetWidth() * db[e.key].scale, bar:GetHeight() * db[e.key].scale end,
        apply = function() apply(e) end,
        scale = function(delta)
            local cfg = db[e.key]
            cfg.scale = floor(ns.Clamp(cfg.scale + delta * 0.05, 0.5, 2) * 100 + 0.5) / 100
            apply(e)
        end,
    })
end

-- Pierwsze uruchomienie: paski wylaczone w ustawieniach gry zostaja schowane. Klient zna te
-- ustawienia dopiero chwile po wejsciu do swiata.
local function import()
    if db.imported then return end
    db.imported = true
    for key, on in pairs({ left = SHOW_MULTI_ACTIONBAR_1 or false, right = SHOW_MULTI_ACTIONBAR_2 or false,
        side1 = SHOW_MULTI_ACTIONBAR_3 or false, side2 = SHOW_MULTI_ACTIONBAR_3 and SHOW_MULTI_ACTIONBAR_4 or false }) do
        if not on then db[key].show = "never" end
    end
    ns.ApplyBars()
end

function ns.InitBars()
    db = ns.db.bars
    local _, class = UnitClass("player")
    ns.shaman = class == "SHAMAN"
    ns.Secure("barcreate", function()
        for _, e in ipairs(LIST) do take(e) end
        ns.Banish(MainMenuBar, true)
        ns.Banish(VehicleMenuBar, true)
        ns.ApplyBars()
        bind()

        hooksecurefunc("ActionButton_OnUpdate", rangeCheck)
        hooksecurefunc("ActionButton_UpdateUsable", rangeColor)
        hooksecurefunc("ActionButton_UpdateHotkeys", hotkeyShown)
        if PetActionButton_SetHotkeys then             -- gra ustawia skroty peta wlasna funkcja
            hooksecurefunc("PetActionButton_SetHotkeys", function()
                for i = 1, 10 do
                    local b = _G["PetActionButton" .. i]
                    if b and b:GetName() then hotkeyShown(b) end
                end
            end)
        end
        -- gra zmienia zaczepy tych przyciskow, gdy zmienia sie liczba form albo gracz siada na pojazd
        hooksecurefunc("ShapeshiftBar_Update", function() ns.ApplyBar("stance") end)
        hooksecurefunc("VehicleMenuBar_MoveMicroButtons", function() ns.ApplyBar("micro") end)
        if ns.shaman then
            hooksecurefunc("ShowMultiCastActionBar", function()
                ns.After(0.5, function() ns.ApplyBar("totem") end)      -- po animacji wysuwania
            end)
        end
        ns.On("UPDATE_BINDINGS", bind)
        ns.After(3, import)

        local acc = 0
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.05 then return end
            local step = acc * 6
            acc = 0
            for key, bar in pairs(bars) do
                if bar.hover then
                    local want = MouseIsOver(bar) and db[key].alpha or 0
                    local now = bar:GetAlpha()
                    if want > now then bar:SetAlpha(math.min(want, now + step)) elseif want < now then bar:SetAlpha(max(want, now - step)) end
                end
            end
        end)
    end)
    ns.Listen(function(what) if what == "unlock" then ns.ApplyBars() end end)
end
