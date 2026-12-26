-- BystanderView - polozenie elementow i tryb przesuwania
local ADDON, ns = ...

local floor, max, abs = math.floor, math.max, math.abs
local GRID = 5

local elements, byKey = {}, {}
local handles = {}
local panel, lines
ns.unlocked = false

---------------------------------------------------------------------------
-- Polozenie: rog lub krawedz ekranu, do ktorej element ma najblizej, i odstep od niej.
-- Dzieki temu uklad przetrwa zmiane rozdzielczosci i skali interfejsu.
---------------------------------------------------------------------------
function ns.Pos(key)
    local p = ns.db.pos[key] or byKey[key].default
    return p[1], p[2], p[3]
end

function ns.Place(f, key, scale)
    local point, x, y = ns.Pos(key)
    scale = scale or 1
    f:ClearAllPoints()
    f:SetPoint(point, UIParent, point, x / scale, y / scale)
end

local function snap(v)
    return ns.db.grid and floor(v / GRID + 0.5) * GRID or floor(v + 0.5)
end

-- l, b = lewy dolny rog w jednostkach UIParent
local function toPoint(l, b, w, h, center)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local cx, cy = l + w / 2, b + h / 2
    if center then return { "CENTER", snap(cx - W / 2), snap(cy - H / 2) } end
    local v, y = "", cy - H / 2
    if cy < H / 3 then v, y = "BOTTOM", b elseif cy > H * 2 / 3 then v, y = "TOP", b + h - H end
    local s, x = "", cx - W / 2
    if cx < W / 3 then s, x = "LEFT", l elseif cx > W * 2 / 3 then s, x = "RIGHT", l + w - W end
    local point = v .. s
    return { point == "" and "CENTER" or point, snap(x), snap(y) }
end
ns.ToPoint = toPoint

-- e: key, name, default = { punkt, x, y }, size() -> szer., wys. na ekranie, apply(), page, scale(krok), center
function ns.AddElement(e)
    if not byKey[e.key] then elements[#elements + 1] = e end
    byKey[e.key] = e
end

---------------------------------------------------------------------------
-- Uchwyty
---------------------------------------------------------------------------
local function placeHandle(h)
    local w, t = h.e.size()
    h:SetWidth(max(24, w))
    h:SetHeight(max(14, t))
    ns.Place(h, h.e.key)
    h.label:SetWidth(max(24, w) - 2)            -- na waskich paskach nazwa lamie sie na wiersze
    h.label:SetText(h.e.name)
end

local function dragging(h)
    local l, b = h:GetLeft(), h:GetBottom()
    if not l then return end
    local p, old = toPoint(l, b, h:GetWidth(), h:GetHeight(), h.e.center), ns.db.pos[h.e.key]
    if old and old[1] == p[1] and old[2] == p[2] and old[3] == p[3] then return end
    ns.db.pos[h.e.key] = p
    h.e.apply()
end

local function stop(h)
    if not h.moving then return end
    h.moving = nil
    h:SetScript("OnUpdate", nil)
    h:StopMovingOrSizing()
    dragging(h)
    placeHandle(h)
end

local function newHandle()
    local h = CreateFrame("Button", nil, UIParent)
    ns.Skin(h, 0.55)
    h:SetBackdropBorderColor(1, 0.25, 0.25, 0.9)
    h:SetFrameStrata("DIALOG")
    h:SetMovable(true)
    h:SetClampedToScreen(true)
    h:EnableMouse(true)
    h:EnableMouseWheel(true)
    h:RegisterForDrag("LeftButton")
    h:RegisterForClicks("RightButtonUp")
    h.label = ns.Text(h, 12, "CENTER", true)
    h.label:SetPoint("CENTER")
    h:SetScript("OnDragStart", function(self)
        self.moving = true
        self:StartMoving()
        self:SetScript("OnUpdate", dragging)
    end)
    h:SetScript("OnDragStop", stop)
    h:SetScript("OnMouseWheel", function(self, delta)
        if self.e.scale and not self.moving then
            self.e.scale(delta)
            placeHandle(self)
        end
    end)
    h:SetScript("OnClick", function(self) ns.OpenPage(self.e.page, self.e.key) end)
    h:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.35, 0, 0, 0.7)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.e.name)
        GameTooltip:AddLine("Przeciagnij: przesun", 1, 1, 1)
        if self.e.scale then GameTooltip:AddLine("Kolko: wielkosc", 1, 1, 1) end
        GameTooltip:AddLine("Prawy klik: opcje", 1, 1, 1)
        GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0, 0, 0, 0.55)
        GameTooltip:Hide()
    end)
    return h
end

-- Po zmianie opcji uchwyty dostaja nowy rozmiar.
function ns.RefreshHandles()
    if not ns.unlocked then return end
    for i, e in ipairs(elements) do
        local h = handles[i] or newHandle()
        handles[i] = h
        h.e = e
        if not h.moving then placeHandle(h) end
        if e.off and e.off() then h:Hide() else h:Show() end
    end
end

function ns.SetUnlocked(on)
    if on and InCombatLockdown() then ns.Print("w walce nie mozna przesuwac elementow.") return end
    if on == ns.unlocked then return end
    ns.unlocked = on
    if on then
        ns.RefreshHandles()
        panel:Show()
        lines:Show()
    else
        for _, h in ipairs(handles) do
            stop(h)
            h:Hide()
        end
        panel:Hide()
        lines:Hide()
    end
    ns.Fire("unlock")
end

function ns.ResetPositions()
    wipe(ns.db.pos)
    for _, e in ipairs(elements) do e.apply() end
    ns.RefreshHandles()
end

-- Moduly dowiaduja sie o trybie przesuwania i o zmianie opcji.
local listeners = {}
function ns.Listen(func) listeners[#listeners + 1] = func end
function ns.Fire(what)
    for _, func in ipairs(listeners) do func(what) end
end

function ns.InitMove()
    lines = CreateFrame("Frame", nil, UIParent)
    lines:SetAllPoints()
    lines:SetFrameStrata("BACKGROUND")
    lines:Hide()
    for i = 1, 2 do
        local t = lines:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(1, 0.25, 0.25, 0.35)
        if i == 1 then
            t:SetPoint("TOP")
            t:SetPoint("BOTTOM")
            t:SetWidth(1)
        else
            t:SetPoint("LEFT")
            t:SetPoint("RIGHT")
            t:SetHeight(1)
        end
    end

    panel = CreateFrame("Frame", "BystanderViewMovePanel", UIParent)
    ns.Skin(panel, 0.92)
    panel:SetFrameStrata("FULLSCREEN")
    panel:SetWidth(430)
    panel:SetHeight(58)
    panel:SetPoint("TOP", 0, -90)
    panel:EnableMouse(true)
    panel:Hide()
    local t = ns.Text(panel, 14)
    t:SetPoint("TOPLEFT", 10, -9)
    t:SetTextColor(1, 0.3, 0.3)
    t:SetText("Tryb przesuwania")
    local info = ns.Text(panel, 12)
    info:SetPoint("TOPLEFT", 10, -31)
    info:SetText("Przeciagnij: przesun.  Kolko: wielkosc.  Prawy klik: opcje.")
    local b = ns.Button(panel, 80, "Gotowe", function() ns.SetUnlocked(false) end)
    b:SetPoint("RIGHT", -10, 0)
    ns.On("PLAYER_REGEN_DISABLED", function() ns.SetUnlocked(false) end)
end

function ns.Button(parent, width, label, func)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(width)
    b:SetHeight(22)
    ns.Skin(b, 1)
    b:SetBackdropColor(0.12, 0.12, 0.13, 1)
    b.label = ns.Text(b, 13, "CENTER")
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 0.3, 0.3, 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.22, 0.22, 0.24, 1) end)
    b:SetScript("OnClick", func)
    return b
end
