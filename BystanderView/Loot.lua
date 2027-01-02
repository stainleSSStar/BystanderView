-- BystanderView - loot: losowanie need / greed / disenchant / pass oraz okno lupu
--
-- Kazdy losowany przedmiot ma wlasny wiersz z ikona, nazwa i czasem w kolorze rzadkosci. Kto co wybral,
-- gra 3.3.5a podaje dodatkom tylko w wiadomosciach czatu, wiec liczniki i zwyciezca sa brane stamtad.
local ADDON, ns = ...

local ipairs, pairs, floor, max, min, GetTime = ipairs, pairs, math.floor, math.max, math.min, GetTime

ns.defaults.loot = {
    on = true, roll = true, window = true,
    style = "same", border = 0.8, alpha = 0.75, tint = "rarity", glow = 0.25,       -- style: same = jak czat
    width = 360, icon = 34, button = 24, scale = 1, grow = "up", gap = 6,
    font = 13, face = "arial", outline = "thin", info = true,
    result = "mine",                                                                -- all, mine, none
    tipDelay = 2,                                                                   -- sekundy do podgladu przedmiotu, Shift otwiera od razu
    at = "cursor", lootWidth = 230, lootIcon = 30,                                  -- cursor, fixed
}

local cfg
local PAD, HOLD = 5, 6          -- HOLD: ile sekund widac zwyciezce
local KINDS = {                 -- kolejnosc przyciskow; id: numer dla RollOnLoot
    { id = 1, key = "need", tex = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", color = { 1, 0.35, 0.3 } },
    { id = 2, key = "greed", tex = "Interface\\Buttons\\UI-GroupLoot-Coin-Up", color = { 1, 0.85, 0.3 } },
    { id = 3, key = "de", tex = "Interface\\Buttons\\UI-GroupLoot-DE-Up", color = { 0.75, 0.55, 1 } },
    { id = 0, key = "pass", tex = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", color = { 0.7, 0.7, 0.7 } },
}
local BY_ID = {}
for _, k in ipairs(KINDS) do BY_ID[k.id] = k end
local function title(kind)
    return kind.id == 1 and NEED or kind.id == 2 and GREED or kind.id == 3 and ROLL_DISENCHANT or PASS
end

---------------------------------------------------------------------------
-- Wspolny wyglad wiersza
---------------------------------------------------------------------------
-- W 3.3.5a tabela gry nie ma koloru przedmiotow dziedziczonych (7).
local function rarity(q)
    local c = ITEM_QUALITY_COLORS[q or 1]
    if c then return c.r, c.g, c.b end
    return 0.9, 0.8, 0.5
end
ns.Rarity = rarity

local function styleKey()
    local key = cfg.style
    if key == "same" or not ns.ChatStyle(key) then key = ns.db.chat.style end
    return key
end

local function panelLook(r, g, b)
    return { color = { 0.04, 0.04, 0.05 }, alpha = cfg.alpha, trim = 1, shine = 0.7,
        frame = cfg.tint == "rarity" and "tint" or "own", frameColor = { r, g, b } }
end

local function details(link, bop)
    if not cfg.info then return bop and "|cffff6060BoP|r" or "" end
    local out = { bop and "|cffff6060BoP|r" or nil }
    if link then
        local _, _, _, level, _, _, sub, _, slot = GetItemInfo(link)
        if level and level > 1 then out[#out + 1] = tostring(level) end
        if sub and sub ~= "" then out[#out + 1] = sub end
        local where = slot and slot ~= "" and _G[slot]
        if where and where ~= sub then out[#out + 1] = where end
    end
    return table.concat(out, "  ")
end

local function newItem(parent, name)
    local f = CreateFrame("Button", name, parent)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.panel = ns.NewPanel(f)
    f.panel.box:SetAllPoints()
    f.wash = f:CreateTexture(nil, "BORDER")                     -- kolor rzadkosci gasnacy w prawo
    f.wash:SetTexture(ns.FLAT)
    f.edge = f:CreateTexture(nil, "BORDER")
    f.edge:SetTexture(ns.FLAT)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon:SetPoint("TOPLEFT", f.edge, "TOPLEFT", 2, -2)
    f.icon:SetPoint("BOTTOMRIGHT", f.edge, "BOTTOMRIGHT", -2, 2)
    f.count = ns.Text(f, 12, "RIGHT", true)
    f.count:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", -1, 1)
    f.label = ns.Text(f, 13)
    f.info = ns.Text(f, 11)
    f.info:SetTextColor(0.7, 0.7, 0.7)
    return f
end

local function shapeItem(f, width, icon, right)
    f:SetWidth(width)
    f:SetHeight(icon + 2 * PAD)
    f.edge:ClearAllPoints()
    f.edge:SetPoint("LEFT", PAD, 0)
    f.edge:SetWidth(icon)
    f.edge:SetHeight(icon)
    f.wash:ClearAllPoints()
    f.wash:SetPoint("TOPLEFT", 1, -1)
    f.wash:SetPoint("BOTTOMLEFT", 1, 1)
    f.wash:SetWidth(width * 0.7)
    ns.SetFont(f.label, cfg, cfg.font)
    ns.SetFont(f.info, cfg, max(8, cfg.font - 2))
    f.space = width - icon - 2 * PAD - 8 - right
    for _, t in ipairs({ f.label, f.info }) do                   -- jedna linia; za dluga nazwe gra konczy kropkami
        t:ClearAllPoints()
        t:SetWidth(max(20, f.space))
    end
    f.label:SetHeight(cfg.font + 2)
    f.info:SetHeight(cfg.font)
end

local function fillItem(f, d)
    local r, g, b = rarity(d.quality)
    f.r, f.g, f.b = r, g, b
    f.panel:Dress(styleKey(), panelLook(r, g, b), cfg.border, true)
    f.wash:SetGradientAlpha("HORIZONTAL", r, g, b, cfg.glow, r, g, b, 0)
    f.edge:SetVertexColor(r, g, b)
    local item = d.link and tonumber(d.link:match("item:(%d+)"))
    ns.SetIcon(f.icon, d.tex, item and GetItemIcon(item))
    f.count:SetText(d.count and d.count > 1 and d.count or "")
    f.label:SetText(d.name)
    f.label:SetTextColor(r, g, b)
end

local function hideTip() GameTooltip:Hide() end

---------------------------------------------------------------------------
-- Losowanie: dane
---------------------------------------------------------------------------
-- d: id, key, link, name, tex, count, quality, bop, can[id], why[id], from, ends,
--    picks = { gracz -> id }, dice = { gracz -> wynik }, order, done (juz nie mozna klikac), hide (kiedy znika)
local rolls, rows, passed = {}, {}, {}
local anchor, layout

-- Ten sam przedmiot w wiadomosci i w losowaniu: id i losowa wersja ("of the Bear").
local function itemKey(text)
    local s = text and text:match("|Hitem:([%-%d:]+)")
    if not s then return end
    local id, suffix = s:match("^(%d+):[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:]*)")
    return (id or s:match("^%d+")) .. ":" .. (suffix or "0")
end

local function tally(d, id)
    local n = 0
    for _, v in pairs(d.picks) do if v == id then n = n + 1 end end
    return n
end

local function pick(d, who, id)
    if d.picks[who] == nil then d.order[#d.order + 1] = who end
    d.picks[who] = id
end

local function remove(d)
    for i, v in ipairs(rolls) do
        if v == d then table.remove(rolls, i) break end
    end
    layout()
end

-- Koniec wybierania. Wiersz moze zostac, zeby bylo widac wybory innych i zwyciezce.
local function finish(d)
    if d.done then return end
    d.done = true
    local mine = d.picks[ns.myName]
    if d.confirming and mine == nil then d.clicked = nil end            -- anulowane pytanie BoP to nie wybor
    if mine == nil then mine = d.clicked end
    if d.clicked and d.picks[ns.myName] == nil then
        pick(d, ns.myName, d.clicked)
        d.guessedPick = not d.fake or nil
    end
    if cfg.result == "none" or cfg.result == "mine" and (not mine or mine == 0) then
        if d.key and d.winner == nil then
            passed[d.key] = passed[d.key] or {}
            table.insert(passed[d.key], GetTime())
        end
        remove(d)
        return
    end
    d.hide = d.winner and GetTime() + HOLD or max(d.ends, GetTime()) + HOLD
    layout()
end

local function newRoll(id, name, tex, count, quality, bop, seconds)
    local now = GetTime()
    local d = { id = id, name = name, tex = tex, count = count, quality = quality, bop = bop,
        can = { [0] = true }, why = {}, picks = {}, dice = {}, order = {}, from = now, ends = now + seconds }
    rolls[#rolls + 1] = d
    return d
end

local function reason(n, skill)
    local text = n and _G["LOOT_ROLL_INELIGIBLE_REASON" .. n]
    if text and text:find("%%d") then text = text:format(skill or 0) end
    return text
end

local pending = {}              -- wiadomosci losowania, ktore przyszly przed danymi przedmiotu
local cancelled = {}            -- anulowane losowania: ponowna proba nie moze ich wskrzesic
local replay

local onStart
function onStart(id, ms, tries)
    if cancelled[id] and GetTime() - cancelled[id] < 60 then cancelled[id] = nil return end
    cancelled[id] = nil
    local tex, name, count, quality, bop, need, greed, de, whyNeed, whyGreed, whyDe, skill = GetLootRollItemInfo(id)
    if not name then                                            -- gra jeszcze pobiera dane przedmiotu z serwera
        tries = (tries or 0) + 1
        if tries <= 25 then ns.After(0.2, function() if cfg.roll then onStart(id, max(1000, (ms or 60000) - 200), tries) end end) end
        return
    end
    local d = newRoll(id, name, tex, count, quality, bop, (ms or 60000) / 1000)
    d.link = GetLootRollItemLink(id)
    d.key = itemKey(d.link)
    d.can[1], d.can[2], d.can[3] = need and true, greed and true, de and true
    d.why[1], d.why[2], d.why[3] = reason(not need and whyNeed), reason(not greed and whyGreed), reason(not de and whyDe, skill)
    replay()
    layout()
    ns.DrawRolls()
end

local function onConfirm(id)
    for _, d in ipairs(rolls) do
        if d.id == id and not d.done then d.confirming = true return end
    end
end

local function onConfirmed(id, kind)
    for _, d in ipairs(rolls) do
        if d.id == id and not d.done then
            d.confirming = nil
            if kind then d.clicked = kind end
            return
        end
    end
end

local function onCancel(id)
    cancelled[id] = GetTime()
    for _, d in ipairs(rolls) do
        if d.id == id and not d.done then
            StaticPopup_Hide("CONFIRM_LOOT_ROLL", id)
            -- nikt jeszcze nic nie wybral: anulowane losowanie nie wisi do pierwotnego konca
            if not next(d.picks) and not d.clicked then d.ends = GetTime() end
            finish(d)
            return
        end
    end
end

---------------------------------------------------------------------------
-- Losowanie: wiadomosci z czatu
---------------------------------------------------------------------------
-- Zamienia tekst gry, np. "%1$s won: %3$s", na wzorzec i kolejnosc pol.
local function compile(text)
    local order, n = {}, 0
    text = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    text = text:gsub("%%%%(%d?)(%%?%$?)([sd])", function(at, _, kind)
        n = n + 1
        order[n] = tonumber(at) or n
        return kind == "d" and "(%d+)" or "(.-)"
    end)
    return "^" .. text .. "$", order
end

local patterns
local function addPattern(global, kind, func)
    local text = _G[global]
    if type(text) ~= "string" then return end
    local p, order = compile(text)
    patterns[#patterns + 1] = { p, order, kind, func }
end

local function find(item, fits)
    local key = itemKey(item)
    for _, d in ipairs(rolls) do
        if key and d.key == key and fits(d) then return d end
    end
end

local function onChose(kind, a, b)
    local who, item = b and a or ns.myName, b or a
    if who == ns.myName then
        local d = find(item, function(v) return v.guessedPick end)
        if d then
            d.guessedPick = nil
            pick(d, who, kind)
            return true
        end
    end
    local d = find(item, function(v) return v.picks[who] == nil end)
    if d then pick(d, who, kind) return true end
end
local function onDice(kind, number, item, who)
    local d = find(item, function(v) return not v.winner and v.dice[who] == nil end)
    if d then
        if d.picks[who] == nil then pick(d, who, kind) end
        d.dice[who] = tonumber(number)
        return true
    end
end
local function won(d, who)
    if not d then return end
    d.winner = who
    if d.done then d.hide = GetTime() + HOLD end
    return true
end
local function open(d) return d.winner == nil end
local function openDone(d) return d.winner == nil and d.done end
local function takePassed(item)
    local key = itemKey(item)
    local list = key and passed[key]
    if not list then return end
    local now = GetTime()
    while list[1] and now - list[1] > 90 do table.remove(list, 1) end
    if list[1] then
        table.remove(list, 1)
        if not list[1] then passed[key] = nil end
        return true
    end
    passed[key] = nil
end
local function findForResult(item)
    local d = find(item, openDone)
    if d then return d end
    if takePassed(item) then return false end
    return find(item, open)
end
local function onWon(kind, who, a, b)                   -- (kto, przedmiot) albo (kto, wynik, przedmiot)
    local d = findForResult(b or a)
    if d == false then return true end
    if not d then return end
    if b then d.dice[who] = d.dice[who] or tonumber(a) end
    if kind and d.picks[who] == nil then pick(d, who, kind) end
    won(d, who)
    return true
end
local function onMyWin(kind, a, b) return onWon(kind, ns.myName, a, b) end
local function onNobody(_, item)
    local d = findForResult(item)
    if d == false then return true end
    won(d, false)
    return d and true or nil
end

-- Dokladniejsze teksty najpierw: "You won" pasuje tez do "%s won", a "Everyone passed" do "%s passed".
local function buildPatterns()
    patterns = {}
    addPattern("LOOT_ROLL_ALL_PASSED", nil, onNobody)
    for _, v in ipairs({ { "NEED", 1 }, { "GREED", 2 }, { "DE", 3 } }) do
        addPattern("LOOT_ROLL_ROLLED_" .. v[1], v[2], onDice)
        addPattern("LOOT_ROLL_YOU_WON_NO_SPAM_" .. v[1], v[2], onMyWin)
        addPattern("LOOT_ROLL_WON_NO_SPAM_" .. v[1], v[2], onWon)
    end
    for _, end_ in ipairs({ "_SELF", "" }) do
        for _, v in ipairs({ { "NEED", 1 }, { "GREED", 2 }, { "DISENCHANT", 3 } }) do addPattern("LOOT_ROLL_" .. v[1] .. end_, v[2], onChose) end
    end
    for _, name in ipairs({ "SELF_AUTO", "AUTO", "AUTO_FEMALE", "SELF" }) do addPattern("LOOT_ROLL_PASSED_" .. name, 0, onChose) end
    addPattern("LOOT_ROLL_PASSED", 0, onChose)
    addPattern("LOOT_ROLL_YOU_WON", nil, onMyWin)
    addPattern("LOOT_ROLL_WON", nil, onWon)
end

local function play(text)
    for _, p in ipairs(patterns) do
        local got = { text:match(p[1]) }
        if got[1] then
            local args = {}
            for i, v in ipairs(got) do args[p[2][i]] = v end
            return p[4](p[3], args[1], args[2], args[3]) and true or false
        end
    end
end

replay = function()
    if #pending == 0 then return end
    local now, left = GetTime(), {}
    for _, e in ipairs(pending) do
        if now - e.at <= 12 and not play(e.text) then left[#left + 1] = e end
    end
    pending = left
end

-- Wiadomosc, ktorej nie da sie jeszcze dopasowac (dane losowania plyna z serwera), czeka chwile i jest odtwarzana.
local function onMessage(text)
    if not text then return end
    if #rolls > 0 and play(text) then
        ns.DrawRolls()
        return
    end
    pending[#pending + 1] = { text = text, at = GetTime() }
    if #pending > 80 then table.remove(pending, 1) end
end

---------------------------------------------------------------------------
-- Losowanie: wiersze
---------------------------------------------------------------------------
local function colored(who)
    local _, class = UnitClass(who)
    local c = class and RAID_CLASS_COLORS[class]
    return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, who) or who
end

-- Podpowiedz calego wiersza, takze nad przyciskami. Najpierw widac tylko opis przycisku, a po cfg.tipDelay
-- sekundach albo od razu po wcisnieciu Shift caly przedmiot. Shift dodaje porownanie z zalozonym.
local tip = CreateFrame("Frame")        -- row, d, button, at (kiedy otworzyc), open, shift, gone (mysz wyszla)
tip:Hide()

local function buttonLines(d, kind)
    if not d.can[kind.id] and not d.done then GameTooltip:AddLine(d.why[kind.id] or "Niedostepne dla ciebie.", 1, 0.3, 0.3, 1) end
    for _, who in ipairs(d.order) do
        if d.picks[who] == kind.id then
            GameTooltip:AddLine(colored(who) .. (d.dice[who] and "  " .. d.dice[who] or ""), 1, 1, 1)
        end
    end
end

local function hideCompare()
    for i = 1, 3 do
        local f = _G["ShoppingTooltip" .. i]
        if f then f:Hide() end
    end
end

local function showTip()
    local d, b = tip.d, tip.button
    if tip.open then
        -- obok wiersza, zeby nie zaslaniac pozostalych; po lewej tylko wtedy, gdy z prawej brakuje miejsca
        local scale = tip.row:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local room = UIParent:GetWidth() - (tip.row:GetRight() or 0) * scale
        GameTooltip:SetOwner(tip.row, room > 320 and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
        if d.id and not d.done and not d.winner then GameTooltip:SetLootRollItem(d.id)
        elseif d.link then GameTooltip:SetHyperlink(d.link)
        else GameTooltip:SetText(d.name, rarity(d.quality)) end
        if b then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(title(b.kind), unpack(b.kind.color))
        end
    elseif b then
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:SetText(title(b.kind), unpack(b.kind.color))
    else
        return
    end
    if b then buttonLines(d, b.kind) end
    if tip.open and d.done then GameTooltip:AddLine("Prawy klik: zamknij wiersz", 0.6, 0.6, 0.6) end
    GameTooltip:Show()
    if tip.open and tip.shift and d.link then GameTooltip_ShowCompareItem(GameTooltip, 1) else hideCompare() end
end

local function closeTip()
    if tip.row and (GameTooltip:IsOwned(tip.row) or tip.button and GameTooltip:IsOwned(tip.button)) then hideTip() end
    tip.row, tip.d, tip.button, tip.open = nil, nil, nil, nil
    tip:Hide()
end

local function checkTip()
    local row = tip.row
    -- wiersz zniknal albo dostal inny przedmiot: podglad nie moze zostac po poprzednim
    if tip.gone or not row:IsVisible() or row.d ~= tip.d then closeTip() return end
    local shift = IsShiftKeyDown() and true or false
    local open = tip.open or shift or GetTime() >= tip.at
    if open ~= tip.open or shift ~= tip.shift then
        tip.open, tip.shift = open, shift
        if open then showTip() end
    end
end

local function enterTip(row, button)
    if not row.d then return end
    if tip.row ~= row or tip.d ~= row.d then
        tip.row, tip.d, tip.open, tip.at = row, row.d, false, GetTime() + cfg.tipDelay
    end
    tip.button, tip.gone, tip.shift = button, nil, IsShiftKeyDown() and true or false
    tip.open = tip.open or tip.shift or GetTime() >= tip.at
    tip:Show()
    showTip()
end

-- Przejscie z wiersza na przycisk to tez OnLeave, dlatego o koncu decyduje dopiero nastepna klatka.
local function leaveTip()
    tip.gone = true
    hideTip()
end
tip:SetScript("OnUpdate", checkTip)

local function onPick(self)
    local d = self:GetParent().d
    if not d or d.done or d.winner or not d.can[self.kind.id] then return end
    d.confirming = nil
    d.clicked = self.kind.id
    if d.fake then
        finish(d)
        if d.hide then won(d, d.clicked > 0 and ns.myName or "Mruk") end
        layout()
    else
        RollOnLoot(d.id, self.kind.id)                          -- przy BoP gra najpierw pyta o zgode
    end
end

local function onRow(self, click)
    local d = self.d
    if d and d.link and IsModifiedClick() then
        HandleModifiedItemClick(d.link)                         -- link na czat, przymierzalnia
    elseif d and d.done and click == "RightButton" then
        remove(d)
    end
end

local function newRow(parent)
    local f = newItem(parent)
    f:SetScript("OnEnter", function(self) enterTip(self) end)
    f:SetScript("OnLeave", leaveTip)
    f:SetScript("OnClick", onRow)
    f.groove = f:CreateTexture(nil, "ARTWORK")
    f.groove:SetTexture(0, 0, 0, 0.7)
    f.bar = f:CreateTexture(nil, "OVERLAY")
    f.bar:SetTexture(ns.FLAT)
    f.bar:SetPoint("TOPLEFT", f.groove, "TOPLEFT", 1, -1)
    f.bar:SetPoint("BOTTOMLEFT", f.groove, "BOTTOMLEFT", 1, 1)
    f.time = ns.Text(f, 11, "RIGHT")
    f.buttons = {}
    for i, kind in ipairs(KINDS) do
        local b = CreateFrame("Button", nil, f)
        b.kind = kind
        b.pic = b:CreateTexture(nil, "ARTWORK")
        b.pic:SetAllPoints()
        b.pic:SetTexture(kind.tex)
        b.lit = b:CreateTexture(nil, "BACKGROUND")
        b.lit:SetTexture(ns.FLAT)
        b.lit:SetPoint("TOPLEFT", -1, 1)
        b.lit:SetPoint("BOTTOMRIGHT", 1, -1)
        b.lit:SetVertexColor(kind.color[1], kind.color[2], kind.color[3])
        b.n = ns.Text(b, 12, "RIGHT", true)
        b.n:SetPoint("BOTTOMRIGHT", 3, -3)
        b:SetScript("OnEnter", function(self) self.over = true enterTip(f, self) ns.DrawRolls() end)
        b:SetScript("OnLeave", function(self) self.over = nil leaveTip() ns.DrawRolls() end)
        b:SetScript("OnClick", onPick)
        f.buttons[i] = b
    end
    return f
end

local function shapeRow(f)
    local size = min(cfg.button, cfg.icon + 4)
    local right = #KINDS * (size + 4) + PAD
    shapeItem(f, cfg.width, cfg.icon, right + 6)
    for i, b in ipairs(f.buttons) do
        b:SetWidth(size)
        b:SetHeight(size)
        b:ClearAllPoints()
        b:SetPoint("RIGHT", -PAD - (#KINDS - i) * (size + 4), 0)
    end
    f.label:SetPoint("TOPLEFT", f.edge, "TOPRIGHT", 8, 0)
    f.info:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -1)
    f.info:SetWidth(max(20, f.space - 30))
    f.time:ClearAllPoints()
    f.time:SetPoint("TOPRIGHT", f.label, "BOTTOMRIGHT", 0, -1)
    f.time:SetWidth(30)
    ns.SetFont(f.time, cfg, max(8, cfg.font - 2))
    f.groove:ClearAllPoints()
    f.groove:SetPoint("BOTTOMLEFT", f.edge, "BOTTOMRIGHT", 8, 0)
    f.groove:SetWidth(max(20, f.space))
    f.groove:SetHeight(6)
end

local function drawRow(f)
    local d, now = f.d, GetTime()
    local left = max(0, d.ends - now)
    local mine = d.picks[ns.myName] or d.clicked
    for _, b in ipairs(f.buttons) do
        local id = b.kind.id
        local n, on = tally(d, id), d.done and mine == id
        b.n:SetText(n > 0 and n or "")
        b.pic:SetDesaturated(not d.done and not d.can[id] and 1 or nil)
        b:SetAlpha(d.done and (on and 1 or n > 0 and 0.75 or 0.3) or d.can[id] and 1 or 0.35)
        if on then b.lit:SetAlpha(0.5) elseif b.over and not d.done and d.can[id] then b.lit:SetAlpha(0.35) else b.lit:SetAlpha(0) end
    end
    if d.winner then
        f.info:SetWidth(max(20, f.space))
        f.info:SetText("|cff80ff80Wygrywa:|r " .. colored(d.winner) .. (d.dice[d.winner] and "  " .. d.dice[d.winner] or ""))
    elseif d.winner == false then
        f.info:SetText("Nikt nie chcial.")
    else
        f.info:SetWidth(max(20, f.space - 30))
        f.info:SetText(d.text)
    end
    f.time:SetText(d.winner == nil and left > 0 and ("%d s"):format(left + 0.5) or "")
    local part = d.winner == nil and ns.Clamp(left / max(0.1, d.ends - d.from), 0, 1) or 0
    f.bar:SetWidth(max(1, (max(20, f.space) - 2) * part))
    f.bar:SetAlpha(part > 0 and (left < 10 and not d.done and 0.6 + 0.4 * math.sin(now * 8) or 1) or 0)
    if d.hide then f:SetAlpha(ns.Clamp(d.hide - now, 0, 1)) else f:SetAlpha(1) end
end

local function fillRow(f, d)
    f.d = d
    shapeRow(f)
    fillItem(f, d)
    f.bar:SetGradientAlpha("HORIZONTAL", f.r * 0.45, f.g * 0.45, f.b * 0.45, 1, f.r, f.g, f.b, 1)
    d.text = details(d.link, d.bop) .. (d.extra or "")
    drawRow(f)
    f:Show()
end

function ns.DrawRolls()
    for _, f in ipairs(rows) do if f:IsShown() then drawRow(f) end end
    for _, f in ipairs(ns.lootStage and ns.lootStage.rows or {}) do drawRow(f) end
end

local function rowSize() return cfg.width, cfg.icon + 2 * PAD end

-- Pierwszy wiersz stoi na swoim miejscu, nastepne nad nim albo pod nim. Gdy brakuje ekranu, ida w druga strone.
function layout()
    if not anchor then return end
    local _, high = rowSize()
    local step = high + cfg.gap
    local room = (UIParent:GetHeight() / 2 + select(2, ns.Where("rolls"))) / cfg.scale - high / 2       -- pod pierwszym wierszem
    local above = UIParent:GetHeight() / cfg.scale - room - high
    local up, down = max(0, floor(above / step)), max(0, floor(room / step))
    local first, second, dir = up, down, 1
    if cfg.grow == "down" then first, second, dir = down, up, -1 end
    for i, d in ipairs(rolls) do
        local f = rows[i] or newRow(anchor)
        rows[i] = f
        local n = i - 1
        local at = n <= first and n * dir or -(n - first) * dir
        f:ClearAllPoints()
        f:SetPoint("CENTER", anchor, "CENTER", 0, at * step)
        fillRow(f, d)
        if n > first + second then f:Hide() end                 -- pokaze sie, gdy zwolni sie miejsce
    end
    for i = #rolls + 1, #rows do
        rows[i].d = nil
        rows[i]:Hide()
    end
    if #rolls > 0 then anchor:Show() else anchor:Hide() end
end

local wait = 0
local function tick(_, elapsed)
    wait = wait + elapsed
    if wait < 0.05 then return end
    wait = 0
    local now = GetTime()
    for i = #rolls, 1, -1 do
        local d = rolls[i]
        if not d.done and now > d.ends + 1 then finish(d) elseif d.hide and now >= d.hide then remove(d) end
    end
    ns.DrawRolls()
end

---------------------------------------------------------------------------
-- Przyklady: podglad w opcjach i proba na ekranie
---------------------------------------------------------------------------
local SAMPLES = {
    { "Shadowmourne", "Interface\\Icons\\INV_Axe_113", 5, true, "284  Two-Handed Axes" },
    { "Bryntroll, the Bone Arbiter", "Interface\\Icons\\INV_Axe_120", 4, true, "264  Two-Handed Axes", noDe = true },
    { "Frozen Orb", "Interface\\Icons\\Spell_Frost_FrozenCore", 3, false, "Trade Goods", noNeed = true },
    { "Frostweave Cloth", "Interface\\Icons\\INV_Fabric_Soulcloth", 2, false, "Trade Goods", count = 4 },
}
local function sample(d, s)
    d.fake, d.extra = true, (s[4] and cfg.info and "  " or "") .. (cfg.info and s[5] or "")
    d.can[1], d.can[2], d.can[3] = not s.noNeed, true, not s.noDe
    for who, id in pairs({ Liselle = 1, Mruk = 2, Tarcza = 2, Lowca = 0 }) do pick(d, who, id == 1 and s.noNeed and 3 or id) end
    return d
end

function ns.TestRolls()
    if not ns.loot or not cfg.roll then return end
    for i, s in ipairs(SAMPLES) do sample(newRoll(nil, s[1], s[2], s.count or 1, s[3], s[4], 14 + i * 4), s) end
    layout()
end

function ns.ShowLootPreview(parent)
    if not ns.loot then return end
    local stage = ns.lootStage
    if not stage then
        stage = CreateFrame("Frame", nil, parent)
        stage:SetWidth(10)
        stage:SetHeight(10)
        stage:SetPoint("CENTER")
        stage.rows = {}
        for i, s in ipairs(SAMPLES) do
            local f = newRow(stage)
            f.d = sample({ name = s[1], tex = s[2], count = s.count or 1, quality = s[3], bop = s[4], can = { [0] = true }, why = {},
                picks = {}, dice = {}, order = {} }, s)
            for _, b in ipairs(f.buttons) do b:EnableMouse(false) end
            f:EnableMouse(false)
            stage.rows[i] = f
        end
        ns.lootStage = stage
    end
    local wide, high = rowSize()
    stage:SetScale(min(1, 236 / (wide + 12)))
    for i, f in ipairs(stage.rows) do
        f:ClearAllPoints()
        f:SetPoint("CENTER", 0, (2.5 - i) * (high + cfg.gap))
        local s = SAMPLES[i]
        f.d.from = GetTime() - 8 - i * 7
        f.d.ends = f.d.from + 60
        f.d.extra = (s[4] and cfg.info and "  " or "") .. (cfg.info and s[5] or "")
        fillRow(f, f.d)
    end
    stage:Show()
end

---------------------------------------------------------------------------
-- Okno lupu
---------------------------------------------------------------------------
local box, slots = nil, {}

local function onSlot(self)
    if IsModifiedClick() then
        HandleModifiedItemClick(GetLootSlotLink(self.slot))
        return
    end
    -- te pola czyta menu rozdzielania lupu z gry (master looter)
    StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
    LootFrame.selectedLootButton = self:GetName()
    LootFrame.selectedSlot = self.slot
    LootFrame.selectedQuality = self.quality
    LootFrame.selectedItemName = self.item
    LootSlot(self.slot)
end

local function slotTip(self)
    self.shine:Show()
    if LootSlotIsItem(self.slot) then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetLootItem(self.slot)
        CursorUpdate(self)
    end
end

local function newSlot(i)
    local f = newItem(box, "BystanderViewLoot" .. i)            -- menu gry szuka przycisku po nazwie
    f.shine = f:CreateTexture(nil, "ARTWORK")
    f.shine:SetPoint("TOPLEFT", 1, -1)
    f.shine:SetPoint("BOTTOMRIGHT", -1, 1)
    f.shine:SetTexture(1, 1, 1, 0.08)
    f.shine:Hide()
    f:SetScript("OnClick", onSlot)
    f:SetScript("OnEnter", slotTip)
    f:SetScript("OnLeave", function(self)
        self.shine:Hide()
        GameTooltip:Hide()
        ResetCursor()
    end)
    return f
end

local function drawLoot()
    local y, n = -26, 0
    for slot = 1, GetNumLootItems() do
        if LootSlotIsItem(slot) or LootSlotIsCoin(slot) then
            local tex, item, count, quality, locked = GetLootSlotInfo(slot)
            n = n + 1
            local f = slots[n] or newSlot(n)
            slots[n] = f
            local coin = LootSlotIsCoin(slot)
            f.slot, f.quality, f.item = slot, quality, item
            shapeItem(f, cfg.lootWidth, cfg.lootIcon, PAD)
            local text = coin and "" or details(GetLootSlotLink(slot))
            if text == "" then
                f.label:SetPoint("LEFT", f.edge, "RIGHT", 8, 0)
            else
                f.label:SetPoint("BOTTOMLEFT", f.edge, "RIGHT", 8, 0)
                f.info:SetPoint("TOPLEFT", f.edge, "RIGHT", 8, -1)
            end
            f.info:SetText(text)
            fillItem(f, { tex = tex, link = not coin and GetLootSlotLink(slot) or nil, name = (item or ""):gsub("\n", " "), count = count, quality = quality })
            if locked then f.icon:SetVertexColor(1, 0.3, 0.3) else f.icon:SetVertexColor(1, 1, 1) end
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", 6, y)
            f:Show()
            if GameTooltip:IsOwned(f) then slotTip(f) end
            y = y - f:GetHeight() - 4
        end
    end
    for i = n + 1, #slots do
        if GameTooltip:IsOwned(slots[i]) then GameTooltip:Hide() end
        slots[i]:Hide()
    end
    if n == 0 then
        box.empty:Show()
        y = y - 20
    else
        box.empty:Hide()
    end
    box:SetWidth(cfg.lootWidth + 12)
    box:SetHeight(-y + 4)
end

local function placeLoot()
    if not box then return end
    box:SetScale(cfg.scale)
    if cfg.at == "cursor" then
        local x, y = GetCursorPosition()
        local s = box:GetEffectiveScale()
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 24, y / s + 40)
    else
        ns.Place(box, "loot", cfg.scale)
    end
end

local function dressBox()
    if not box then return end
    box.panel:Dress(styleKey(), { color = { 0.04, 0.04, 0.05 }, alpha = cfg.alpha, trim = 1, shine = 0.7, frame = "own", frameColor = { 1, 1, 1 } }, cfg.border)
    ns.SetFont(box.title, cfg, cfg.font)
end

local function createBox()
    box = CreateFrame("Frame", "BystanderViewLoot", UIParent)
    ns.loot.box, ns.loot.slots = box, slots
    box:Hide()
    box:SetFrameStrata("HIGH")
    box:SetClampedToScreen(true)
    box:EnableMouse(true)
    box.panel = ns.NewPanel(box)
    box.panel.box:SetAllPoints()
    box.title = ns.Text(box, 13)
    box.title:SetPoint("TOPLEFT", 10, -7)
    box.title:SetTextColor(1, 0.82, 0.3)
    box.empty = ns.Text(box, 12)
    box.empty:SetPoint("TOPLEFT", 10, -28)
    box.empty:SetTextColor(0.6, 0.6, 0.6)
    box.empty:SetText("Pusto")
    local close = CreateFrame("Button", nil, box)
    close:SetWidth(14)
    close:SetHeight(14)
    close:SetPoint("TOPRIGHT", -8, -7)
    close.x = close:CreateTexture(nil, "ARTWORK")
    close.x:SetAllPoints()
    close.x:SetTexture(ns.MEDIA .. "close")
    close.x:SetVertexColor(0.75, 0.75, 0.75)
    close:SetScript("OnClick", function() box:Hide() end)
    box.close = close
    table.insert(UISpecialFrames, "BystanderViewLoot")          -- Escape zamyka
    box:SetScript("OnHide", function()
        StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
        CloseLoot()
    end)
end

local function onOpened()
    if not cfg.window then return end
    if not box then createBox() end
    dressBox()
    drawLoot()
    local fish = IsFishingLoot()
    box.title:SetText(fish and "Polow" or UnitExists("target") and UnitIsDead("target") and UnitName("target") or "Lup")
    placeLoot()
    box:Show()
    if GetNumLootItems() == 0 then PlaySound("LOOTWINDOWOPENEMPTY") elseif fish then PlaySound("FISHING REEL IN") end
end

local function onChanged() if box and box:IsShown() then drawLoot() end end

local function onClosed()
    if not cfg.window then return end
    StaticPopup_Hide("LOOT_BIND")
    if box then box:Hide() end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
-- Ramki gry nie sa zmieniane, tylko nie dostaja zdarzen. Pytania o zgode (BoP) i menu master lootera zostaja gry.
local LOOT = { "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_SLOT_CHANGED", "LOOT_CLOSED" }
local taken = {}
local function take(frame, events, on)
    if (taken[frame] or false) == on then return end
    taken[frame] = on
    for _, e in ipairs(events) do
        if on then frame:UnregisterEvent(e) else frame:RegisterEvent(e) end
    end
end

function ns.ApplyLoot()
    if not ns.loot then return end
    cfg = ns.db.loot
    take(UIParent, { "START_LOOT_ROLL" }, cfg.roll and true or false)
    take(LootFrame, LOOT, cfg.window and true or false)
    if not cfg.roll then wipe(rolls) end
    anchor:SetWidth(cfg.width)
    anchor:SetHeight(cfg.icon + 2 * PAD)
    anchor:SetScale(cfg.scale)
    ns.Place(anchor, "rolls", cfg.scale)
    layout()
    if box and box:IsShown() then
        dressBox()
        drawLoot()
        placeLoot()                                 -- takze w trybie kursora: skala i rozmiar zmieniaja sie od razu
    end
    if ns.lootStage and ns.lootStage:IsShown() then ns.ShowLootPreview() end
end

local OTHERS = { "XLoot", "XLootGroup", "XLoot_Group", "XLoot_Frame", "Butsu", "oLoot", "teksLoot", "ElvUI" }

function ns.InitLoot()
    for _, name in ipairs(OTHERS) do
        if IsAddOnLoaded(name) then ns.lootRival = name return end
    end
    cfg = ns.db.loot
    ns.myName = UnitName("player")
    ns.loot = { rolls = rolls, rows = rows }
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetFrameStrata("HIGH")
    anchor:Hide()
    anchor:SetScript("OnUpdate", tick)
    buildPatterns()
    local function zoom(delta)
        cfg.scale = ns.Clamp(cfg.scale + delta * 0.05, 0.5, 2)
        ns.ApplyLoot()
    end
    ns.AddElement({ key = "rolls", name = "Losowanie lootu (need, greed, pass)", short = "Losowanie lootu", page = "loot", group = "main",
        default = { "TOP", 0, -150 }, apply = ns.ApplyLoot, scale = zoom, off = function() return not cfg.roll end,
        size = function() local w, h = rowSize() return w * cfg.scale, h * cfg.scale end })
    ns.AddElement({ key = "loot", name = "Okno lupu", short = "Okno lupu", page = "loot", group = "main",
        default = { "LEFT", 20, -20 }, apply = ns.ApplyLoot, scale = zoom, off = function() return not cfg.window or cfg.at ~= "fixed" end,
        size = function() return (cfg.lootWidth + 12) * cfg.scale, 120 * cfg.scale end })
    ns.On("START_LOOT_ROLL", function(id, ms) if cfg.roll then onStart(id, ms) end end)
    ns.On("CONFIRM_LOOT_ROLL CONFIRM_DISENCHANT_ROLL", onConfirm)
    ns.On("CANCEL_LOOT_ROLL", onCancel)
    if ConfirmLootRoll then hooksecurefunc("ConfirmLootRoll", onConfirmed) end
    ns.On("CHAT_MSG_LOOT", onMessage)
    ns.On("LOOT_OPENED", onOpened)
    ns.On("LOOT_SLOT_CLEARED LOOT_SLOT_CHANGED", onChanged)
    ns.On("LOOT_CLOSED", onClosed)
    ns.ApplyLoot()
end
