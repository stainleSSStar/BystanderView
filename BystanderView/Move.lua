-- BystanderView - polozenie elementow i tryb przesuwania
local ADDON, ns = ...

local floor, max, abs = math.floor, math.max, math.abs
local GRID = 5

local elements, byKey = {}, {}
local handles = {}
local panel, lines, chosen
local layer = "main"            -- main: paski akcji, HUD i ramki. parts: czesci HUD-a.
ns.unlocked = false
ns.elements = elements

---------------------------------------------------------------------------
-- Polozenie: rog lub krawedz ekranu, do ktorej element ma najblizej, i odstep od niej.
-- Dzieki temu uklad przetrwa zmiane rozdzielczosci i skali interfejsu.
-- Czesci HUD-a (e.part) zapisuja tylko przesuniecie wzgledem miejsca, ktore daje im styl.
---------------------------------------------------------------------------
function ns.Pos(key)
    local e = byKey[key]
    local p = ns.db.pos[key] or e and e.default
    if not p then return "PART", 0, 0 end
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
-- group: lista w opcjach. part: czesc HUD-a, wtedy at() -> srodek wzgledem srodka ekranu, zoom() -> skala,
-- resize(szer., wys.) -> uchwyt dostaje rog do rozciagania. dir -> w ktora strone odsunac uchwyt, gdy inny juz tam lezy. layer: "parts" albo "main" (domyslnie)
function ns.AddElement(e)
    if not byKey[e.key] then elements[#elements + 1] = e end
    byKey[e.key] = e
end

-- Srodek elementu liczony od srodka ekranu (w prawo i w gore), dla czesci HUD-a przesuniecie.
function ns.Where(key)
    local e = byKey[key]
    local point, x, y = ns.Pos(key)
    if e.part then return x, y end
    local w, h = e.size()
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    if point:find("LEFT") then x = x + (w - W) / 2 elseif point:find("RIGHT") then x = x + (W - w) / 2 end
    if point:find("BOTTOM") then y = y + (h - H) / 2 elseif point:find("TOP") then y = y + (H - h) / 2 end
    return x, y
end

-- Najdalsze polozenie: srodek elementu zostaje na ekranie.
function ns.Reach(key)
    if byKey[key].part then return 700, 500 end
    return floor(UIParent:GetWidth() / 2), floor(UIParent:GetHeight() / 2)
end

-- Przesuwa o cale piksele. Zwraca true, gdy cos sie zmienilo.
function ns.Shift(key, dx, dy)
    local e = byKey[key]
    local x, y = ns.Where(key)
    local far, high = ns.Reach(key)
    dx = floor(ns.Clamp(x + dx, -far, far) - x + 0.5)
    dy = floor(ns.Clamp(y + dy, -high, high) - y + 0.5)
    if dx == 0 and dy == 0 then return end
    local point, px, py = ns.Pos(key)
    ns.db.pos[key] = { point, px + dx, py + dy }
    e.apply()
    ns.RefreshHandles()
    return true
end

function ns.ResetPosition(key)
    ns.db.pos[key] = nil
    byKey[key].apply()
    ns.RefreshHandles()
end

---------------------------------------------------------------------------
-- Uchwyty
---------------------------------------------------------------------------
local function near(h, x, y, w, t)
    return h.x and h.e.part and h:IsShown() and abs(h.x - x) < (h.wide + w) / 2 + 2 and abs(h.y - y) < (h.tall + t) / 2 + 2
end

-- Uchwyt czesci HUD-a lezy na niej, a gdy miejsce jest zajete, odsuwa sie na zewnatrz.
local function placePart(h, w, t)
    local x, y = h.e.at()
    h.x = nil
    for _ = 1, 40 do
        local hit
        for _, o in ipairs(handles) do
            if o ~= h and near(o, x, y, w, t) then hit = o break end
        end
        if not hit then break end
        x = hit.x + h.e.dir * ((hit.wide + w) / 2 + 3)
    end
    h.x, h.y, h.wide, h.tall = x, y, w, t
    h:ClearAllPoints()
    h:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function placeHandle(h)
    local w, t = h.e.size()
    w, t = max(24, w), max(14, t)
    h:SetWidth(w)
    h:SetHeight(t)
    if h.e.part then placePart(h, w, t) else ns.Place(h, h.e.key) end
    h.label:SetWidth(w - 2)                     -- na waskich paskach nazwa lamie sie na wiersze
    h.label:SetText(h.e.short or h.e.name)
    if h.e.resize and not h.grip then h.grip = ns.NewGrip(h) end
    if h.grip then if h.e.resize then h.grip:Show() else h.grip:Hide() end end
end

-- Panel pokazuje wybrany element i jego X, Y.
local function drawPanel()
    if not panel then return end
    if chosen and ((chosen.layer or "main") ~= layer or chosen.off and chosen.off()) then chosen = nil end
    for _, h in ipairs(handles) do
        if h.e == chosen then h:SetBackdropBorderColor(1, 0.85, 0.3, 1) else h:SetBackdropBorderColor(1, 0.25, 0.25, 0.9) end
    end
    panel.which.label:SetText(layer == "main" and "Pokaz czesci HUD-a osobno" or "Pokaz paski akcji i caly HUD")
    panel.grid.label:SetText(ns.db.grid and "Siatka: tak" or "Siatka: nie")
    for _, b in ipairs(panel.tools) do if chosen then b:Show() else b:Hide() end end
    if not chosen then
        panel.name:SetText("Kliknij albo przeciagnij czerwone pole.")
        panel.x:SetText("")
        panel.y:SetText("")
        return
    end
    local x, y = ns.Where(chosen.key)
    panel.name:SetText(chosen.name)
    panel.x:SetText(("X: %d"):format(floor(x + 0.5)))
    panel.y:SetText(("Y: %d"):format(floor(y + 0.5)))
    if not chosen.scale then
        panel.smaller:Hide()
        panel.bigger:Hide()
    end
end

local function choose(e)
    chosen = e
    drawPanel()
end

local function dragPart(h)
    local e, x, y = h.e, h:GetCenter()
    if not x then return end
    local k = e.zoom()
    local nx, ny = snap(h.fromX + (x - h.startX) / k), snap(h.fromY + (y - h.startY) / k)
    local _, ox, oy = ns.Pos(e.key)
    if nx == ox and ny == oy then return end
    ns.db.pos[e.key] = { "PART", nx, ny }
    e.apply()
    drawPanel()
end

local function dragging(h)
    if h.e.part then dragPart(h) return end
    local l, b = h:GetLeft(), h:GetBottom()
    if not l then return end
    local p, old = toPoint(l, b, h:GetWidth(), h:GetHeight(), h.e.center), ns.db.pos[h.e.key]
    if old and old[1] == p[1] and old[2] == p[2] and old[3] == p[3] then return end
    ns.db.pos[h.e.key] = p
    h.e.apply()
    drawPanel()
end

local function stop(h)
    if not h.moving then return end
    h.moving = nil
    h:SetScript("OnUpdate", nil)
    h:StopMovingOrSizing()
    dragging(h)
    ns.RefreshHandles()
end

-- Prawy gorny rog: rozciaga element, lewy dolny zostaje na miejscu.
function ns.NewGrip(h)
    local g = CreateFrame("Button", nil, h)
    g:SetWidth(18)
    g:SetHeight(18)
    g:SetPoint("TOPRIGHT", -1, -1)
    ns.Flat(g, 0.9)
    g:SetBackdropBorderColor(1, 0.85, 0.3, 1)
    g.label = ns.Text(g, 12, "CENTER")
    g.label:SetPoint("CENTER")
    g.label:SetText("+")
    local function drag(self)
        local x, y = GetCursorPosition()
        local k = UIParent:GetEffectiveScale()
        h.e.resize(self.w + (x - self.x) / k, self.h + (y - self.y) / k)
        ns.RefreshHandles()
    end
    local function release(self) self:SetScript("OnUpdate", nil) end
    g:SetScript("OnMouseDown", function(self)
        self.x, self.y = GetCursorPosition()
        self.w, self.h = h.e.size()
        choose(h.e)
        self:SetScript("OnUpdate", drag)
    end)
    g:SetScript("OnMouseUp", release)
    g:SetScript("OnHide", release)
    g:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Przeciagnij: zmien rozmiar")
        GameTooltip:Show()
    end)
    g:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return g
end

local function newHandle()
    local h = CreateFrame("Button", nil, UIParent)
    ns.Flat(h, 0.55)
    h:SetBackdropBorderColor(1, 0.25, 0.25, 0.9)
    h:SetFrameStrata("DIALOG")
    h:SetMovable(true)
    h:SetClampedToScreen(true)
    h:EnableMouse(true)
    h:EnableMouseWheel(true)
    h:RegisterForDrag("LeftButton")
    h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    h.label = ns.Text(h, 12, "CENTER", true)
    h.label:SetPoint("CENTER")
    h:SetScript("OnDragStart", function(self)
        self.moving = true
        choose(self.e)
        self.startX, self.startY = self:GetCenter()
        local _, x, y = ns.Pos(self.e.key)
        self.fromX, self.fromY = x, y
        self:StartMoving()
        self:SetScript("OnUpdate", dragging)
    end)
    h:SetScript("OnDragStop", stop)
    h:SetScript("OnMouseWheel", function(self, delta)
        if self.e.scale and not self.moving then
            self.e.scale(delta)
            choose(self.e)
            ns.RefreshHandles()
        end
    end)
    h:SetScript("OnClick", function(self, click)
        if click == "RightButton" then ns.OpenPage(self.e.page, self.e.key) else choose(self.e) end
    end)
    h:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.35, 0, 0, 0.7)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.e.name)
        GameTooltip:AddLine("Przeciagnij: przesun", 1, 1, 1)
        GameTooltip:AddLine("Klik: X i Y w panelu u gory", 1, 1, 1)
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
        if not h.moving then h.x = nil end
        if (e.layer or "main") ~= layer or e.off and e.off() then h:Hide() else h:Show() end
    end
    for _, h in ipairs(handles) do
        if not h.moving and h:IsShown() then placeHandle(h) end
    end
    drawPanel()
end

-- what: "main" (domyslnie) albo "parts"
function ns.SetUnlocked(on, what)
    if on and InCombatLockdown() then ns.Print("w walce nie mozna przesuwac elementow.") return end
    if on and what == "parts" and not ns.hud then what = nil end
    local same = layer == (what or "main")
    if on then layer = what or "main" end
    if on == ns.unlocked then
        if on and not same then
            ns.unlockedLayer = layer
            ns.RefreshHandles()
            ns.Fire("unlock")
        end
        return
    end
    ns.unlocked = on
    ns.unlockedLayer = on and layer or nil
    if on then
        chosen = nil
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
    if on then ns.RefreshHandles() end          -- HUD ma juz dane testowe i wszystkie elementy
end

function ns.ResetPositions()
    wipe(ns.db.pos)
    local done = {}
    for _, e in ipairs(elements) do             -- czesci HUD-a maja wspolna funkcje
        if not done[e.apply] then e.apply() end
        done[e.apply] = true
    end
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
    panel:SetWidth(620)
    panel:SetHeight(88)
    panel:SetPoint("TOP", 0, -60)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    panel:Hide()
    local t = ns.Text(panel, 14)
    t:SetPoint("TOPLEFT", 10, -11)
    t:SetTextColor(1, 0.3, 0.3)
    t:SetText("Przesuwanie")
    panel.which = ns.Button(panel, 220, "", function() ns.SetUnlocked(true, layer == "main" and "parts" or "main") end)
    panel.which:SetPoint("TOPLEFT", 96, -7)
    if not ns.db.hud.on then panel.which:Hide() end
    panel.grid = ns.Button(panel, 90, "", function()
        ns.db.grid = not ns.db.grid
        drawPanel()
    end)
    panel.grid:SetPoint("TOPLEFT", 322, -7)
    panel.done = ns.Button(panel, 128, "Gotowe", function() ns.SetUnlocked(false) end)
    panel.done:SetPoint("TOPRIGHT", -10, -7)

    panel.name = ns.Text(panel, 13)
    panel.name:SetPoint("TOPLEFT", 10, -41)
    panel.name:SetTextColor(1, 0.85, 0.3)
    panel.x, panel.y = ns.Text(panel, 13, "CENTER"), ns.Text(panel, 13, "CENTER")
    panel.x:SetPoint("CENTER", panel, "TOPLEFT", 227, -47)
    panel.y:SetPoint("CENTER", panel, "TOPLEFT", 339, -47)
    panel.tools = {}
    local function tool(x, width, label, func)
        local b = ns.Button(panel, width, label, func)
        b:SetPoint("TOPLEFT", x, -36)
        panel.tools[#panel.tools + 1] = b
        return b
    end
    local function nudge(x, label, dx, dy)
        return tool(x, 22, label, function()
            local k = IsShiftKeyDown() and 10 or 1
            ns.Shift(chosen.key, dx * k, dy * k)
        end)
    end
    panel.left, panel.right = nudge(174, "<", -1, 0), nudge(258, ">", 1, 0)
    panel.down, panel.up = nudge(286, "-", 0, -1), nudge(370, "+", 0, 1)
    local function size(delta)
        return function()
            chosen.scale(delta)
            ns.RefreshHandles()
        end
    end
    panel.smaller = tool(402, 64, "Mniejsze", size(-1))
    panel.bigger = tool(470, 60, "Wieksze", size(1))
    panel.back = tool(540, 70, "Cofnij", function() ns.ResetPosition(chosen.key) end)
    local info = ns.Text(panel, 12)
    info:SetPoint("TOPLEFT", 10, -67)
    info:SetTextColor(0.6, 0.6, 0.6)
    info:SetText("Przeciagnij: przesun.  Kolko: wielkosc.  Prawy klik: opcje.  Shift i przycisk: co 10 pikseli.")
    ns.On("PLAYER_REGEN_DISABLED", function() ns.SetUnlocked(false) end)
end

function ns.Button(parent, width, label, func)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(width)
    b:SetHeight(22)
    ns.Skin(b, 1)
    b:SetBackdropColor(ns.Metal.FACE[1], ns.Metal.FACE[2], ns.Metal.FACE[3], 1)
    b.label = ns.Text(b, 13, "CENTER")
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(ns.Metal.HOVER[1], ns.Metal.HOVER[2], ns.Metal.HOVER[3], 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(ns.Metal.LINE[1], ns.Metal.LINE[2], ns.Metal.LINE[3], 1) end)
    b:SetScript("OnClick", func)
    return b
end
