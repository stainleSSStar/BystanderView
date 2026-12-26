-- BystanderView - okno opcji, wybor stylu, przycisk przy minimapie i komendy
local ADDON, ns = ...

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local ROW_H, ROWS, TOP = 21, 19, 56
local WIDTH, HEIGHT, LEFT = 600, 474, 128

local win
local rows, tiles, tabs = {}, {}, {}
local page, offset = "style", 0
local current = "main"          -- pasek na stronie "Paski akcji"
local copyFrom = 1

---------------------------------------------------------------------------
-- Opisy wierszy
---------------------------------------------------------------------------
local function head(label) return { label = label, kind = "head" } end
local function note(label) return { label = label, kind = "note" } end
local function button(label, func) return { label = label, kind = "button", func = func } end

local function check(t, key, label, after)
    return { label = label, kind = "check", value = t[key], func = function()
        t[key] = not t[key]
        if after then after() end
    end }
end

-- Wybor z listy { wartosc, nazwa }: lewy klik dalej, prawy wstecz.
local function pick(t, key, label, list, after)
    local at = 1
    for i, v in ipairs(list) do
        if v[1] == t[key] then at = i end
    end
    return { label = label, kind = "pick", text = list[at][2], func = function(delta)
        t[key] = list[(at - 1 + delta) % #list + 1][1]
        if after then after() end
    end }
end

local function number(t, key, label, low, high, step, after, percent)
    return { label = label, kind = "number", text = percent and ("%d%%"):format(t[key] * 100 + 0.5) or ("%g"):format(t[key]),
        func = function(delta)
            t[key] = ns.Clamp(floor((t[key] + delta * step) / step + 0.5) * step, low, high)
            if after then after() end
        end }
end

local RELOAD = "Zmiana modulow dziala po przeladowaniu interfejsu."

---------------------------------------------------------------------------
-- Strony
---------------------------------------------------------------------------
local PAGES = {
    { key = "style", name = "Style HUD-a" },
    { key = "hud", name = "HUD" },
    { key = "platestyle", name = "Style nameplate'ow" },
    { key = "plates", name = "Nameplate'y" },
    { key = "bars", name = "Paski akcji" },
    { key = "general", name = "Ogolne" },
}
local build = {}

function build.hud()
    local t, go = ns.db.hud, ns.ApplyHud
    if not ns.hud then return { note("Modul HUD jest wylaczony."), check(t, "on", "Wlacz HUD"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    return {
        head("Wyglad"),
        number(t, "size", "Wysokosc", 120, 420, 10, go),
        number(t, "gap", "Odstep od postaci", 0, 300, 5, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        number(t, "font", "Wielkosc napisow", 8, 24, 1, go),
        pick(t, "color", "Kolor zycia", { { "class", "klasa / nastawienie" }, { "green", "zielony" }, { "percent", "zalezny od zycia" } }, go),
        pick(t, "numbers", "Liczby", { { "both", "wartosc i procent" }, { "value", "wartosc" }, { "percent", "procent" }, { "none", "brak" } }, go),
        number(t, "shadow", "Cienie", 0, 1, 0.1, go, true),
        check(t, "fx", "Efekty: odblask, slad po stracie, puls przy malym zyciu", go),
        head("Widocznosc"),
        number(t, "combat", "W walce", 0, 1, 0.05, go, true),
        number(t, "target", "Z celem lub niepelnym zyciem", 0, 1, 0.05, go, true),
        number(t, "idle", "W spoczynku", 0, 1, 0.05, go, true),
        head("Elementy"),
        check(t, "playerName", "Twoja nazwa pod HUD-em", go),
        check(t, "cast", "Paski rzucania", go),
        check(t, "auras", "Buffy i debuffy celu", go),
        check(t, "points", "Punkty kombinacji / runy / totemy", go),
        check(t, "pet", "Ramka peta", go),
        check(t, "tot", "Ramka celu celu", go),
        check(t, "focus", "Ramka focusa", go),
        head("Ramki Blizzarda"),
        check(t, "hideBlizzard", "Ukryj ramki gracza, celu i focusa", go),
        check(t, "hideCastBar", "Ukryj pasek rzucania Blizzarda", go),
    }
end

function build.plates()
    local t, go = ns.db.plates, ns.ApplyPlates
    if not ns.samplePlate then return { note("Modul nameplate'ow jest wylaczony."), check(t, "on", "Wlacz nameplate'y"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    return {
        head("Wyglad"),
        button("Styl: " .. ns.StyleOf(t.style).name .. "  (wybierz)", function() ns.OpenPage("platestyle") end),
        number(t, "width", "Szerokosc", 60, 220, 5, go),
        number(t, "height", "Wysokosc", 5, 30, 1, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        number(t, "shadow", "Cienie", 0, 1, 0.1, go, true),
        check(t, "fx", "Efekty: odblask, slad po stracie, puls", go),
        check(t, "percent", "Procent zycia", go),
        check(t, "level", "Poziom", go),
        check(t, "classColor", "Kolor klasy graczy", go),
        check(t, "threat", "Poswiata zagrozenia (aggro)", go),
        check(t, "cast", "Pasek rzucania", go),
        head("Umiejetnosci nad nameplate'em"),
        check(t, "def", "Defensywne (niebieska ramka)", go),
        check(t, "off", "Ofensywne (czerwona ramka)", go),
        check(t, "cc", "Kontrola: stuny, feary, owce (fioletowa)", go),
        check(t, "mine", "Twoje debuffy (zolta)", go),
        check(t, "use", "Cooldowny graczy: trinket, kick, blink (szara)", go),
        check(t, "friendly", "Takze nad sojusznikami", go),
        number(t, "icon", "Wielkosc ikon", 12, 48, 2, go),
        number(t, "max", "Najwiecej ikon", 1, 12, 1, go),
    }
end

function build.bars()
    local all = ns.db.bars
    if not ns.bars.main then return { note("Modul paskow jest wylaczony."), check(all, "on", "Wlacz paski akcji"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    local list, names = {}, {}
    for _, e in ipairs(ns.barList) do
        if ns.bars[e.key] then
            list[#list + 1] = { e.key, e.name }
            names[e.key] = e
        end
    end
    if not names[current] then current = "main" end
    local e, t = names[current], all[current]
    local function go() ns.ApplyBar(current) end
    local choice = { key = current }
    local out = {
        button("Przesuwaj elementy mysza", function() ns.SetUnlocked(true) win:Hide() end),
        head("Pasek"),
        pick(choice, "key", "Ustawienia dla", list, function() current = choice.key end),
        pick(t, "show", "Widocznosc", { { "always", "zawsze" }, { "combat", "tylko w walce" }, { "hover", "po najechaniu" }, { "never", "ukryty" } }, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        number(t, "alpha", "Krycie", 0.1, 1, 0.1, go, true),
    }
    if t.count then out[#out + 1] = number(t, "count", "Liczba przyciskow", 1, e.n, 1, go) end
    if t.perRow then out[#out + 1] = number(t, "perRow", "Przyciskow w rzedzie", 1, e.n or current == "micro" and 10 or 6, 1, go) end
    if t.perRow then out[#out + 1] = number(t, "gap", "Odstep", 0, 20, 1, go) end
    if current == "xp" then
        out[#out + 1] = number(t, "width", "Szerokosc", 100, 1200, 20, go)
        out[#out + 1] = number(t, "height", "Wysokosc", 6, 24, 1, go)
        out[#out + 1] = pick(t, "source", "Pokazuje", { { "auto", "automatycznie" }, { "xp", "doswiadczenie" }, { "rep", "reputacje" } }, go)
    end
    for _, r in ipairs({
        head("Wszystkie paski"),
        check(all, "empty", "Pokazuj puste miejsca", ns.ApplyBars),
        check(all, "hotkeys", "Skroty klawiszowe na przyciskach", ns.ApplyBars),
        check(all, "names", "Nazwy makr", ns.ApplyBars),
        check(all, "range", "Czerwona ikona poza zasiegiem", ns.ApplyBars),
        check(all, "skin", "Czarny wyglad przyciskow (po /reload)"),
    }) do out[#out + 1] = r end
    return out
end

function build.general()
    local db = ns.db
    local out = {
        head("Moduly"),
        check(db.hud, "on", "HUD i ramki jednostek"),
        check(db.plates, "on", "Nameplate'y"),
        check(db.bars, "on", "Paski akcji"),
        note(RELOAD),
        button("Przeladuj interfejs", ReloadUI),
        head("Uklad"),
        button("Przesuwaj elementy mysza", function() ns.SetUnlocked(true) win:Hide() end),
        check(db, "grid", "Przyciagaj do siatki"),
        check(db, "minimap", "Przycisk przy minimapie", ns.UpdateMinimap),
        button("Przywroc polozenie wszystkich elementow", ns.ResetPositions),
        head("Ustawienia postaci"),
    }
    local list = ns.Profiles()
    if #list > 0 then
        copyFrom = min(copyFrom, #list)
        out[#out + 1] = { label = "Kopiuj z", kind = "pick", text = list[copyFrom], func = function(delta) copyFrom = (copyFrom - 1 + delta) % #list + 1 end }
        out[#out + 1] = button("Skopiuj i przeladuj interfejs", function()
            ns.CopyProfile(list[copyFrom])
            ReloadUI()
        end)
    else
        out[#out + 1] = note("Kopiowanie bedzie mozliwe, gdy zalogujesz sie druga postacia.")
    end
    out[#out + 1] = button("Ustawienia domyslne i przeladowanie", function() StaticPopup_Show("BYSTANDERVIEW_RESET") end)
    return out
end

---------------------------------------------------------------------------
-- Rysowanie
---------------------------------------------------------------------------
local draw

local function step(self, delta)
    local item = self:GetParent().item
    item.func(delta)
    ns.RefreshHandles()
    draw()
end

local function createRow(i)
    local r = CreateFrame("Button", nil, win)
    r:SetHeight(ROW_H - 1)
    r:SetPoint("TOPLEFT", LEFT + 10, -TOP - (i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", -10, -TOP - (i - 1) * ROW_H)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.back = r:CreateTexture(nil, "BACKGROUND")
    r.back:SetAllPoints()
    r.back:SetTexture(1, 1, 1, 0.05)
    r.hover = r:CreateTexture(nil, "BORDER")
    r.hover:SetAllPoints()
    r.hover:SetTexture(1, 1, 1, 0.1)
    r.hover:Hide()
    r.box = r:CreateTexture(nil, "ARTWORK")
    r.box:SetWidth(10)
    r.box:SetHeight(10)
    r.box:SetPoint("LEFT", 6, 0)
    r.label = ns.Text(r, 13)
    r.value = ns.Text(r, 13, "CENTER")
    r.value:SetPoint("CENTER", r, "RIGHT", -92, 0)
    for _, side in ipairs({ { "less", "-", -184, -1 }, { "more", "+", -4, 1 } }) do
        local b = ns.Button(r, 22, side[2], function(self) step(self, side[4]) end)
        b:SetHeight(17)
        b:SetPoint(side[4] < 0 and "LEFT" or "RIGHT", r, "RIGHT", side[3], 0)
        r[side[1]] = b
    end
    r:SetScript("OnEnter", function(self) if self.item and self.item.func then self.hover:Show() end end)
    r:SetScript("OnLeave", function(self) self.hover:Hide() end)
    r:SetScript("OnClick", function(self, click)
        local item = self.item
        if not item or not item.func or item.kind == "number" then return end
        item.func(click == "RightButton" and -1 or 1)
        ns.RefreshHandles()
        if win:IsShown() then draw() end
    end)
    rows[i] = r
    return r
end

local function drawRow(r, item)
    r.item = item
    local kind = item.kind
    if kind == "check" then
        if item.value then r.box:SetTexture(1, 0.25, 0.25, 1) else r.box:SetTexture(0.28, 0.28, 0.3, 1) end
        r.box:Show()
    else
        r.box:Hide()
    end
    if kind == "head" or kind == "note" then r.back:Hide() else r.back:Show() end
    r.label:ClearAllPoints()
    r.label:SetPoint("LEFT", kind == "check" and 24 or 6, 0)
    r.label:SetText(item.label)
    if kind == "head" then r.label:SetTextColor(1, 0.3, 0.3) elseif kind == "note" then r.label:SetTextColor(0.6, 0.6, 0.6)
    elseif kind == "button" then r.label:SetTextColor(1, 0.82, 0.3) else r.label:SetTextColor(1, 1, 1) end
    if kind == "number" or kind == "pick" then
        r.value:SetText(item.text)
        r.less.label:SetText(kind == "pick" and "<" or "-")
        r.more.label:SetText(kind == "pick" and ">" or "+")
        r.less:Show()
        r.more:Show()
    else
        r.value:SetText("")
        r.less:Hide()
        r.more:Hide()
    end
    r.hover:Hide()
    r:Show()
end

-- Kafelek pokazuje prawdziwe tekstury stylu, ze swiatlem i cieniem.
local COLS, TROWS = 4, 5
local function createTile(i)
    local b = CreateFrame("Button", nil, win)
    b:SetWidth(108)
    b:SetHeight(76)
    b:SetPoint("TOPLEFT", LEFT + 12 + (i - 1) % COLS * 114, -TOP - floor((i - 1) / COLS) * 80)
    ns.Skin(b, 0.6)
    b.name = ns.Text(b, 12, "CENTER")
    b.name:SetPoint("BOTTOM", 0, 4)
    b.bars = {}
    for n = 1, 4 do b.bars[n] = ns.NewBar(b) end
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(0.25, 0.05, 0.05, 0.8) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropColor(0.13, 0.14, 0.16, 1) end)
    b:SetScript("OnClick", function(self)
        if page == "platestyle" then
            ns.db.plates.style = self.style.key
            ns.ApplyPlates()
        else
            ns.db.hud.style = self.style.key
            ns.ApplyHud()
        end
        draw()
    end)
    b:SetBackdropColor(0.13, 0.14, 0.16, 1)             -- jasniejsze tlo, zeby bylo widac cien
    tiles[i] = b
    return b
end

local function drawTile(b, style, plate)
    b.name:SetText(style.name)
    if b.style == style and b.plate == plate then return end
    b.style, b.plate = style, plate
    for i, bar in ipairs(b.bars) do
        local n, dir = (i - 1) % 2 + 1, i < 3 and -1 or 1       -- n: zycie, moc; dir: lewa, prawa
        local flip = dir > 0
        bar:ClearAllPoints()
        bar:Show()
        if plate then
            if flip then bar:Hide() end
            bar:Shape(style.key, 82, n == 1 and 13 or 8, false, false)
            bar:SetPoint("CENTER", b, "CENTER", 0, n == 1 and 17 or 0)
        elseif style.kind == "side" then
            local h = 50 * (style.grow and 1 - (2 - n) * 0.13 or 1)
            local u = h / 256
            bar:Shape(style.key, h * (style.ratio or 0.5), h, true, flip)
            local spare = h * (style.ratio or 0.5) - style.inner * u
            local x = (style.grow and 0 or 16) + (style.grow and 0 or (n - 1) * style.step * u) - spare
            bar:SetPoint(flip and "LEFT" or "RIGHT", b, "CENTER", dir * x, 8)
        elseif style.kind == "bar" then
            bar:Shape(style.key, style.deep and 38 or 46, n == 1 and 11 or 7, false, flip)
            bar:SetPoint(flip and "LEFT" or "RIGHT", b, "CENTER", dir * (style.deep and 7 or 3), n == 1 and 16 or 1)
        else
            local d = n == 1 and 32 or 19
            bar:Shape("orb", d, d, true, flip)
            bar:SetPoint("CENTER", b, "CENTER", dir * (n == 1 and 20 or 41), n == 1 and 10 or 2)
        end
        bar:Value(n == 1 and 0.75 or 0.5)
        if plate and n == 1 then bar:Tint(0.9, 0.2, 0.15) elseif plate then bar:Tint(1, 0.7, 0.15)
        elseif n == 1 then bar:Tint(0.2, 0.85, 0.25) else bar:Tint(0.25, 0.5, 1) end
    end
end

local function drawTiles()
    local plate = page == "platestyle"
    local list = {}
    if page == "style" and ns.hud or plate and ns.samplePlate then
        for _, s in ipairs(ns.styles) do
            if not plate or s.kind == "bar" then list[#list + 1] = s end
        end
        if plate then                                   -- najpierw style z ramkami i cieniem
            local order = {}
            for pass = 1, 2 do
                for _, s in ipairs(list) do
                    if (pass == 1) == (s.deep or false) then order[#order + 1] = s end
                end
            end
            list = order
        end
    end
    local size = COLS * TROWS
    offset = ns.Clamp(offset, 0, max(0, ceil(#list / COLS) - TROWS))
    local now = plate and ns.db.plates.style or ns.db.hud.style
    for i = 1, size do
        local s = list[offset * COLS + i]
        if s then
            local b = tiles[i] or createTile(i)
            drawTile(b, s, plate)
            if s.key == now then b:SetBackdropBorderColor(1, 0.25, 0.25, 1) else b:SetBackdropBorderColor(0.22, 0.22, 0.24, 1) end
            b:Show()
        elseif tiles[i] then
            tiles[i]:Hide()
        end
    end
    win.head:SetText(#list == 0 and "Ten modul jest wylaczony." or "Kliknij styl. Zmiana widoczna od razu.")
    win.more:SetText(#list > size and ("%d-%d z %d (kolko myszy)"):format(offset * COLS + 1, min(#list, offset * COLS + size), #list) or "")
end

function draw()
    for _, t in ipairs(tabs) do
        if t.key == page then t.label:SetTextColor(1, 0.3, 0.3) else t.label:SetTextColor(0.8, 0.8, 0.8) end
    end
    ns.HideSample()
    local list = build[page] and build[page]() or {}
    local shown = min(ROWS, #list)
    if build[page] then
        offset = ns.Clamp(offset, 0, max(0, #list - ROWS))
        win.more:SetText(#list > ROWS and ("%d-%d z %d (kolko myszy)"):format(offset + 1, offset + shown, #list) or "")
        win.head:SetText(page == "plates" and "Nameplate'y wrogow wlacza i wylacza klawisz V." or "Klik: zmien.  Prawy klik na liscie: wstecz.")
        for _, t in ipairs(tiles) do t:Hide() end
    else
        drawTiles()
    end
    for i = 1, shown do drawRow(rows[i] or createRow(i), list[offset + i]) end
    for i = shown + 1, #rows do rows[i]:Hide() end
    if (page == "plates" or page == "platestyle") and ns.samplePlate then
        win.preview:Show()
        ns.ShowSample(win.preview, 8, -14)
    else
        win.preview:Hide()
    end
end

function ns.OpenPage(key, bar)
    if key == "bars" and bar then current = bar end
    page, offset = key, 0
    win:Show()
    draw()
end

local function createWindow()
    win = CreateFrame("Frame", "BystanderViewOptions", UIParent)
    ns.options, ns.optionRows, ns.tiles = win, rows, tiles
    win:Hide()
    ns.Skin(win, 0.93)
    win:SetFrameStrata("FULLSCREEN")
    win:SetWidth(WIDTH)
    win:SetHeight(HEIGHT)
    win:SetPoint("CENTER")
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:EnableMouseWheel(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * (build[page] and 3 or 1)
        draw()
    end)
    win:SetScript("OnHide", ns.HideSample)
    table.insert(UISpecialFrames, "BystanderViewOptions")

    local bar = win:CreateTexture(nil, "BORDER")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(21)
    bar:SetTexture(ns.FLAT)
    bar:SetGradientAlpha("VERTICAL", 0.05, 0.05, 0.06, 1, 0.19, 0.19, 0.21, 1)
    local title = ns.Text(win, 14)
    title:SetPoint("TOPLEFT", 8, -5)
    title:SetText("Bystander|cffff3333View|r")
    local close = CreateFrame("Button", nil, win)
    close:SetWidth(14)
    close:SetHeight(14)
    close:SetPoint("TOPRIGHT", -5, -5)
    local x = close:CreateTexture(nil, "ARTWORK")
    x:SetAllPoints()
    x:SetTexture(ns.MEDIA .. "close")
    x:SetVertexColor(0.75, 0.75, 0.75)
    close:SetScript("OnEnter", function() x:SetVertexColor(1, 0.3, 0.3) end)
    close:SetScript("OnLeave", function() x:SetVertexColor(0.75, 0.75, 0.75) end)
    close:SetScript("OnClick", function() win:Hide() end)

    win.head = ns.Text(win, 12)
    win.head:SetPoint("TOPLEFT", LEFT + 12, -33)
    win.head:SetTextColor(0.6, 0.6, 0.6)
    win.more = ns.Text(win, 12, "RIGHT")
    win.more:SetPoint("TOPRIGHT", -12, -33)
    win.more:SetTextColor(0.6, 0.6, 0.6)

    for i, p in ipairs(PAGES) do
        local b = ns.Button(win, LEFT - 16, p.name, function() ns.OpenPage(p.key) end)
        b:SetPoint("TOPLEFT", 8, -32 - (i - 1) * 26)
        b.key = p.key
        tabs[i] = b
    end
    local move = ns.Button(win, LEFT - 16, "Przesuwaj", function()
        ns.SetUnlocked(true)
        if ns.unlocked then win:Hide() end
    end)
    move:SetPoint("BOTTOMLEFT", 8, 10)
    move:SetHeight(26)

    win.preview = CreateFrame("Frame", nil, win)
    win.preview:SetPoint("BOTTOM", win, "TOP", 0, 4)
    win.preview:SetWidth(260)
    win.preview:SetHeight(120)
    ns.Skin(win.preview, 0.85)
    win.preview:Hide()
end

---------------------------------------------------------------------------
-- Minimapa
---------------------------------------------------------------------------
local function createMinimap()
    local db = ns.db
    local b = CreateFrame("Button", "BystanderViewMinimapButton", Minimap)
    b:SetWidth(31)
    b:SetHeight(31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("TOPLEFT", 6, -5)
    local ring = b:CreateTexture(nil, "OVERLAY")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetWidth(53)
    ring:SetHeight(53)
    ring:SetPoint("TOPLEFT")
    local function place()
        local a = math.rad(db.minimapAngle)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
    end
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            local mx, my = Minimap:GetCenter()
            db.minimapAngle = math.deg(math.atan2(y / s - my, x / s - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, click)
        if click == "RightButton" then
            ns.SetUnlocked(not ns.unlocked)
        elseif win:IsShown() then
            win:Hide()
        else
            ns.OpenPage(page)
        end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("BystanderView")
        GameTooltip:AddLine("Lewy klik: opcje.  Prawy klik: przesuwanie.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
    function ns.UpdateMinimap()
        if db.minimap then b:Show() else b:Hide() end
    end
    ns.UpdateMinimap()
end

---------------------------------------------------------------------------
-- Komendy
---------------------------------------------------------------------------
local function slash(msg)
    local cmd, arg = msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" or cmd == "opcje" then
        if win:IsShown() then win:Hide() else ns.OpenPage(page) end
    elseif cmd == "ruch" then
        ns.SetUnlocked(not ns.unlocked)
    elseif cmd == "styl" then
        local s = ns.styles[tonumber(arg) or 0]
        if s and ns.hud then
            ns.db.hud.style = s.key
            ns.ApplyHud()
            ns.Print("styl: " .. s.name)
            if win:IsShown() then draw() end
        else
            ns.Print("podaj numer od 1 do " .. #ns.styles .. ", np. /bview styl 4")
        end
    elseif cmd == "test" then
        ns.testing = not ns.testing
        ns.Fire("test")
        ns.Print(ns.testing and "dane testowe wlaczone, /bview test je wylacza." or "dane testowe wylaczone.")
    elseif cmd == "reset" then
        ns.ResetPositions()
        ns.Print("przywrocono polozenie elementow.")
    else
        ns.Print("/bview - opcje, /bview ruch - przesuwanie, /bview styl 1-" .. #ns.styles .. ", /bview test - przykladowe dane, /bview reset - polozenie")
    end
end

function ns.InitOptions()
    createWindow()
    createMinimap()
    StaticPopupDialogs["BYSTANDERVIEW_RESET"] = {
        text = "Przywrocic domyslne ustawienia BystanderView tej postaci?", button1 = YES, button2 = NO,
        OnAccept = function()
            ns.ResetProfile()
            ReloadUI()
        end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    SLASH_BYSTANDERVIEW1, SLASH_BYSTANDERVIEW2 = "/bview", "/bystanderview"
    SlashCmdList["BYSTANDERVIEW"] = slash
end
