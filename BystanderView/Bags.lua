-- BystanderView - jedno okno na wszystkie torby, bank i bank gildii
--
-- Pola toreb i banku to przyciski z szablonu gry, wiec uzywanie, sprzedaz, dzielenie stosow i zaklinanie dzialaja
-- jak zawsze. Zawartosc toreb i banku kazdej postaci jest zapamietywana, wiec mozna ja obejrzec z daleka.
local ADDON, ns = ...

local ipairs, pairs, floor, ceil, max, min = ipairs, pairs, math.floor, math.ceil, math.max, math.min

ns.defaults.bags = {
    on = true, bank = true, guild = true, auto = true, small = true, counts = true,
    style = "same", border = 1, alpha = 0.8, scale = 1, font = 12, face = "arial", outline = "thin",
    cols = 12, bankCols = 16, guildCols = 14, size = 34, gap = 4,
    split = false, quality = true, kinds = true,        -- split: kazda torba osobno; kinds: kolor torb na ziola itp.
    sort = "type", back = false,
    hide = { [-2] = true },                             -- torby schowane w oknie; -2 to pek kluczy
}

local KEYS, BANK, TABSIZE = -2, -1, 98
local cfg, me, realm
local windows = {}
local atBank, atGuild = false, false
local PAD = 10

-- Kolor torby: pasek pod jej ikona i znacznik na kazdym jej polu.
local TINT = { { 0.95, 0.85, 0.35 }, { 0.3, 0.7, 1 }, { 0.4, 0.9, 0.4 }, { 1, 0.45, 0.4 }, { 0.8, 0.5, 1 }, { 1, 0.65, 0.25 }, { 0.3, 0.9, 0.85 }, { 1, 0.55, 0.8 } }
local EMPTY = { 0.2, 0.2, 0.22 }
-- rodzaj torby (bity z GetContainerNumFreeSlots) -> kolor pustego pola
local FAMILY = { { 1 + 2, { 0.55, 0.5, 0.25 } }, { 4, { 0.5, 0.25, 0.6 } }, { 8 + 16 + 32 + 64 + 128 + 512 + 1024, { 0.2, 0.5, 0.25 } }, { 256, { 0.6, 0.5, 0.15 } } }

local function family(bag)
    if bag == KEYS then return 256 end
    if bag <= 0 then return 0 end
    local _, kind = GetContainerNumFreeSlots(bag)
    return kind or 0
end

---------------------------------------------------------------------------
-- Pamiec: co ma ktora postac
---------------------------------------------------------------------------
-- BystanderViewDB.items[krolestwo][postac] = { class, money, bags = { [torba] = { n = pola, icon, name, [pole] = "item:...;ile" } } }
local store, counts = nil, {}

local function inventorySlot(bag)
    return bag > 4 and BankButtonIDToInvSlotID(bag - 4, 1) or ContainerIDToInventoryID(bag)
end

local function bagSize(bag)
    if bag == KEYS then return GetKeyRingSize() end
    return GetContainerNumSlots(bag) or 0
end

local function remember(bag)
    local n = bagSize(bag)
    local t = { n = n }
    if bag > 0 then
        local slot = inventorySlot(bag)
        t.icon, t.link = GetInventoryItemTexture("player", slot), GetInventoryItemLink("player", slot)
    end
    for i = 1, n do
        local link = GetContainerItemLink(bag, i)
        if link then
            local _, count = GetContainerItemInfo(bag, i)
            t[i] = (link:match("item:[%-%d:]+") or "") .. ";" .. (count or 1)
        end
    end
    store[me].bags[bag] = t
    counts[me] = nil
end

-- id przedmiotu -> { w torbach, w banku }
local function countsOf(who)
    local list = counts[who]
    if not list then
        list = {}
        for bag, t in pairs(store[who].bags) do
            local at = (bag == BANK or bag > 4) and 2 or 1
            for i = 1, t.n do
                if t[i] then
                    local id, n = t[i]:match("^item:(%d+).*;(%d+)$")
                    if id then
                        id = tonumber(id)
                        list[id] = list[id] or { 0, 0 }
                        list[id][at] = list[id][at] + n
                    end
                end
            end
        end
        counts[who] = list
    end
    return list
end

local function classColor(who)
    local c = RAID_CLASS_COLORS[store[who] and store[who].class or ""]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local function owners()
    local list = {}
    for who in pairs(store) do if who ~= me then list[#list + 1] = who end end
    table.sort(list)
    table.insert(list, 1, me)
    return list
end

local function addCounts(tip)
    if tip.bvCounted or not cfg.counts then return end
    local _, link = tip:GetItem()
    local id = link and tonumber(link:match("item:(%d+)"))
    if not id or id == 6948 then return end
    tip.bvCounted = true                        -- przy recepturach gra wola to dwa razy
    local lines, more = {}, false
    for _, who in ipairs(owners()) do
        local n = countsOf(who)[id]
        if n then
            more = more or who ~= me or n[2] > 0
            local text = n[1] > 0 and "torby " .. n[1] or ""
            if n[2] > 0 then text = text .. (text ~= "" and ", " or "") .. "bank " .. n[2] end
            lines[#lines + 1] = { who, text }
        end
    end
    if not more then return end                 -- sama zawartosc wlasnych toreb i tak widac
    for _, l in ipairs(lines) do
        local r, g, b = classColor(l[1])
        tip:AddDoubleLine(l[1], l[2], r, g, b, 0.8, 0.8, 0.8)
    end
    tip:Show()
end

local function money(v)
    local g, s, c = floor(v / 10000), floor(v / 100) % 100, v % 100
    local out = {}
    if g > 0 then out[1] = g .. "|cffffd700g|r" end
    if s > 0 then out[#out + 1] = s .. "|cffc7c7cfs|r" end
    if c > 0 or #out == 0 then out[#out + 1] = c .. "|cffeda55fc|r" end
    return table.concat(out, " ")
end

---------------------------------------------------------------------------
-- Dane pola
---------------------------------------------------------------------------
local function live(w)
    if w.guild then return atGuild end
    return not w.owner and (w.key == "inv" or atBank)
end

local function record(w, bag)
    local who = store[w.owner or me]
    return who and who.bags[bag]
end

local function sizeOf(w, bag)
    if w.guild then return TABSIZE end
    if live(w) then return bagSize(bag) end
    local t = record(w, bag)
    return t and t.n or 0
end

local function qualityOf(link, given)
    local _, _, q = GetItemInfo(link)
    return q or given and given >= 0 and given or 1         -- gra podaje -1, gdy sama jeszcze nie wie
end

-- ikona, ile, zablokowane, rzadkosc, link, do czytania
local function contents(w, bag, slot)
    if w.guild then
        local tex, n, locked = GetGuildBankItemInfo(bag, slot)
        local link = tex and GetGuildBankItemLink(bag, slot)
        return tex, n, locked, link and qualityOf(link), link
    end
    if live(w) then
        local tex, n, locked, q, readable = GetContainerItemInfo(bag, slot)
        local link = tex and GetContainerItemLink(bag, slot)
        return tex, n, locked, link and qualityOf(link, q), link, readable
    end
    local t = record(w, bag)
    local link, n = (t and t[slot] or ""):match("^(.*);(%d+)$")
    if not link then return end
    local icon = GetItemIcon(tonumber(link:match("%d+"))) or "Interface\\Icons\\INV_Misc_QuestionMark"
    return icon, tonumber(n), nil, qualityOf(link), link
end

-- Szukanie: kazde slowo musi pasowac do nazwy, rodzaju, miejsca na postaci albo rzadkosci.
local function matches(link, words)
    if #words == 0 then return true end
    if not link then return false end
    local name, _, q, _, _, class, sub, _, slot = GetItemInfo(link)
    if not name then return false end
    local text = table.concat({ name, class or "", sub or "", slot and slot ~= "" and _G[slot] or "", _G["ITEM_QUALITY" .. (q or 1) .. "_DESC"] or "" }, " "):lower()
    for _, word in ipairs(words) do
        if not text:find(word, 1, true) then return false end
    end
    return true
end

---------------------------------------------------------------------------
-- Pole
---------------------------------------------------------------------------
local made = 0

local function anchorTip(self)
    GameTooltip:SetOwner(self, self:GetRight() >= GetScreenWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
end

local mark
local function onEnter(self)
    local v = self.bv
    mark(v.w, v.bag, true)
    if v.w.guild then
        if v.link then
            anchorTip(self)
            GameTooltip:SetGuildBankItem(v.bag, v.slot)
        elseif GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    elseif not v.live then
        if v.link then
            anchorTip(self)
            GameTooltip:SetHyperlink(v.link)
            GameTooltip:Show()
        elseif GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    elseif v.bag == BANK then                               -- glowne pola banku gra zna tylko jako ekwipunek
        if v.link then
            anchorTip(self)
            GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(v.slot))
            GameTooltip:Show()
            CursorUpdate(self)
        elseif GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    else
        ContainerFrameItemButton_OnEnter(self)
    end
end

local function onLeave(self)
    mark(self.bv.w)
    GameTooltip:Hide()
    ResetCursor()
end

local function onGuildClick(self, click)
    local v = self.bv
    if v.link and IsModifiedClick() and HandleModifiedItemClick(v.link) then return end
    if IsModifiedClick("SPLITSTACK") then
        local _, n, locked = GetGuildBankItemInfo(v.bag, v.slot)
        if not locked and not CursorHasItem() and n and n > 1 then OpenStackSplitFrame(n, self, "BOTTOMLEFT", "TOPLEFT") end
        return
    end
    local kind, amount = GetCursorInfo()
    if kind == "money" then
        DepositGuildBankMoney(amount)
        ClearCursor()
    elseif kind == "guildbankmoney" then
        DropCursorMoney()
        ClearCursor()
    elseif click == "RightButton" then
        AutoStoreGuildBankItem(v.bag, v.slot)
    else
        PickupGuildBankItem(v.bag, v.slot)
    end
end

-- real: przycisk z szablonu gry. Numer torby czyta on z rodzica, a pola z siebie.
local function newCell(w, bag, slot, real)
    made = made + 1
    local name = "BystanderViewItem" .. made
    local b = CreateFrame("Button", name, w.holders[bag], real and "ContainerFrameItemButtonTemplate" or nil)
    b:SetID(slot)
    b.bv = { w = w, bag = bag, slot = slot, live = real }
    local v = b.bv
    v.edge = b:CreateTexture(nil, "BACKGROUND")
    v.edge:SetAllPoints()
    v.edge:SetTexture(ns.FLAT)
    v.hole = b:CreateTexture(nil, "BORDER")
    v.hole:SetPoint("TOPLEFT", 1, -1)
    v.hole:SetPoint("BOTTOMRIGHT", -1, 1)
    v.hole:SetTexture(0.03, 0.03, 0.04, 1)
    if real then
        v.icon, v.count = _G[name .. "IconTexture"], _G[name .. "Count"]
        v.cooldown, v.quest = _G[name .. "Cooldown"], _G[name .. "IconQuestTexture"]
        v.icon:SetDrawLayer("ARTWORK")                      -- w szablonie obie leza nizej, pod tlem pola
        v.count:SetDrawLayer("OVERLAY")
        v.cooldown:ClearAllPoints()
        v.cooldown:SetAllPoints(b)
        v.quest:ClearAllPoints()
        v.quest:SetAllPoints(b)
        local border = b:GetNormalTexture()
        if border then border:SetTexture(nil) end
    else
        v.icon = b:CreateTexture(nil, "ARTWORK")
        v.count = ns.Text(b, 12, "RIGHT", true)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        if w.guild then
            b:RegisterForDrag("LeftButton")
            b:SetScript("OnClick", onGuildClick)
            b:SetScript("OnDragStart", function(self) PickupGuildBankItem(self.bv.bag, self.bv.slot) end)
            b:SetScript("OnReceiveDrag", function(self) PickupGuildBankItem(self.bv.bag, self.bv.slot) end)
            b.SplitStack = function(self, n) SplitGuildBankItem(self.bv.bag, self.bv.slot, n) end
        else
            b:SetScript("OnClick", function(self) if self.bv.link then HandleModifiedItemClick(select(2, GetItemInfo(self.bv.link)) or self.bv.link) end end)
        end
    end
    if not real then
        b:SetScript("OnHide", function(self)               -- szablon robi to sam, komorka bez szablonu musi sama
            if self.hasStackSplit == 1 and StackSplitFrame then StackSplitFrame:Hide() end
        end)
    end
    v.icon:ClearAllPoints()
    v.icon:SetPoint("TOPLEFT", 2, -2)
    v.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    v.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    v.count:ClearAllPoints()
    v.count:SetPoint("BOTTOMRIGHT", -2, 2)
    v.mark = b:CreateTexture(nil, "OVERLAY")                -- kolor torby
    v.mark:SetTexture(ns.FLAT)
    v.mark:SetPoint("TOPLEFT", 1, -1)
    v.mark:SetWidth(8)
    v.mark:SetHeight(8)
    b.UpdateTooltip = onEnter
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    return b
end

local function drawCell(b)
    local v = b.bv
    local w = v.w
    local tex, n, locked, q, link, readable = contents(w, v.bag, v.slot)
    v.link = link
    b.hasItem, b.readable, b.count = tex and 1 or nil, readable, n or 0
    if tex then
        ns.SetIcon(v.icon, tex, link and GetItemIcon(tonumber(link:match("item:(%d+)")) or 0))
        v.icon:Show()
    else
        v.icon:Hide()
    end
    v.icon:SetDesaturated(locked and 1 or nil)
    if n and n > 1 then
        v.count:SetText(n)
        v.count:Show()
    else
        v.count:SetText("")
    end
    local c = EMPTY
    local edge
    if tex then
        if v.live and not w.guild then
            local isQuest, quest, active = GetContainerItemQuestInfo(v.bag, v.slot)
            if quest and not active then
                v.quest:SetTexture(TEXTURE_ITEM_QUEST_BANG)
                v.quest:Show()
            else
                v.quest:Hide()
            end
            if isQuest or quest then edge = { 1, 0.82, 0.1 } end
        end
        if not edge and cfg.quality and q and q ~= 1 then edge = { ns.Rarity(q) } end
    else
        if v.quest then v.quest:Hide() end
        if cfg.kinds and v.kind and v.kind > 0 then
            for _, f in ipairs(FAMILY) do if bit.band(v.kind, f[1]) > 0 then edge = f[2] end end
        end
    end
    c = edge or c
    v.edge:SetVertexColor(c[1], c[2], c[3])
    if v.cooldown then
        if tex then
            CooldownFrame_SetTimer(v.cooldown, GetContainerItemCooldown(v.bag, v.slot))
        else
            v.cooldown:Hide()
        end
    end
    v.found = matches(link, w.words)
    b:SetAlpha((not v.found or w.lit and w.lit ~= v.bag) and 0.2 or 1)
    if GameTooltip:IsOwned(b) then onEnter(b) end
end

---------------------------------------------------------------------------
-- Pasek toreb: wymiana, chowanie i pokazywanie, ktore pola naleza do ktorej
---------------------------------------------------------------------------
local function tint(w, bag)
    for i, id in ipairs(w.list) do if id == bag then return TINT[(i - 1) % #TINT + 1] end end
    return TINT[1]
end

local function eachCell(w, func)
    for _, set in pairs(w.cells) do
        for _, bag in pairs(set) do
            for _, b in pairs(bag) do if b:IsShown() then func(b) end end
        end
    end
end

-- bag: podswietlona torba. soft: tylko jej ikona na pasku, bez przygaszania pozostalych pol.
function mark(w, bag, soft)
    for _, s in ipairs(w.strip) do
        if s.bag == bag then s:SetBackdropBorderColor(1, 0.85, 0.3, 1) else s:SetBackdropBorderColor(0.22, 0.22, 0.24, 1) end
    end
    local lit = not soft and bag or nil
    if lit == w.lit then return end
    w.lit = lit
    eachCell(w, function(b) b:SetAlpha((not b.bv.found or lit and lit ~= b.bv.bag) and 0.2 or 1) end)
end

local function bagName(w, bag)
    if w.guild then
        local name = GetGuildBankTabInfo(bag)
        return name and name ~= "" and name or "Zakladka " .. bag
    end
    if bag == 0 then return "Plecak" elseif bag == KEYS then return "Klucze" elseif bag == BANK then return "Bank" end
    local link = live(w) and GetInventoryItemLink("player", inventorySlot(bag)) or not live(w) and (record(w, bag) or {}).link
    return link and link:match("%[(.-)%]") or "Miejsce na torbe"
end

local function used(w, bag)
    local n, full = sizeOf(w, bag), 0
    for i = 1, n do if contents(w, bag, i) then full = full + 1 end end
    return full, n
end

local function bought(bag) return bag < 5 or bag - 4 <= GetNumBankSlots() end

local function chooseTab(w, tab)
    if ns.Sorting() == w.key then ns.StopSort() end           -- zmiana zakladki w trakcie sortowania konczy je
    w.tab = tab
    SetCurrentGuildBankTab(tab)                             -- tu trafi przedmiot klikniety prawym w torbie
    QueryGuildBankTab(tab)
    ns.DrawBags(w)
end

local function onStrip(self, click)
    local w, bag = self.owner, self.bag
    if w.guild then
        if select(3, GetGuildBankTabInfo(bag)) then chooseTab(w, bag) end
    elseif click == "RightButton" or bag == KEYS then
        cfg.hide[bag] = not cfg.hide[bag]
        ns.DrawBags(w)
    elseif not live(w) or bag == BANK then
        return
    elseif not bought(bag) then
        BankFrame.nextSlotCost = GetBankSlotCost(GetNumBankSlots())
        StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
    elseif bag == 0 then
        PutItemInBackpack()
    elseif CursorHasItem() then
        PutItemInBag(inventorySlot(bag))                    -- torba trafia na to miejsce, inny przedmiot do srodka
    else
        PickupBagFromSlot(inventorySlot(bag))
    end
end

local function stripTip(self)
    local w, bag = self.owner, self.bag
    mark(w, bag)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if w.guild then
        local _, _, view, put, _, left = GetGuildBankTabInfo(bag)
        GameTooltip:SetText(bagName(w, bag))
        if not view then
            GameTooltip:AddLine("Nie masz wgladu do tej zakladki.", 1, 0.3, 0.3)
        else
            GameTooltip:AddLine(put and "Mozesz wkladac." or "Nie mozesz wkladac.", 0.8, 0.8, 0.8)
            GameTooltip:AddLine("Wyjecia na dzis: " .. (left and left < 0 and "bez limitu" or left or 0), 0.8, 0.8, 0.8)
        end
    else
        local own = live(w) and bag > 0
        if own and not bought(bag) then
            GameTooltip:SetText("Niekupione miejsce na torbe")
            GameTooltip:AddLine("Klik: kup", 1, 1, 1)
        else
            GameTooltip:SetText(bagName(w, bag))
            if sizeOf(w, bag) > 0 then
                local full, n = used(w, bag)
                GameTooltip:AddLine(("Wolne: %d z %d"):format(n - full, n), 0.8, 0.8, 0.8)
            end
            if own then GameTooltip:AddLine("Klik z torba na kursorze: zaloz albo wymien. Klik bez niej: zdejmij", 1, 1, 1) end
            GameTooltip:AddLine((bag == KEYS and "Klik" or "Prawy klik") .. (cfg.hide[bag] and ": pokaz w oknie" or ": schowaj w oknie"), 1, 1, 1)
        end
    end
    GameTooltip:Show()
end

local function newStrip(w, i)
    local s = CreateFrame("Button", nil, w.frame)
    s.owner = w
    ns.Flat(s, 0.8)
    s:SetWidth(32)
    s:SetHeight(36)
    s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    s:RegisterForDrag("LeftButton")
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetPoint("TOPLEFT", 2, -2)
    s.icon:SetWidth(28)
    s.icon:SetHeight(28)
    s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    s.bar = s:CreateTexture(nil, "ARTWORK")
    s.bar:SetTexture(ns.FLAT)
    s.bar:SetPoint("BOTTOMLEFT", 2, 2)
    s.bar:SetWidth(28)
    s.bar:SetHeight(3)
    s.n = ns.Text(s, 11, "RIGHT", true)
    s.n:SetPoint("BOTTOMRIGHT", s.icon, "BOTTOMRIGHT", 0, 1)
    s:SetScript("OnClick", onStrip)
    s:SetScript("OnReceiveDrag", function(self) onStrip(self, "LeftButton") end)
    s:SetScript("OnDragStart", function(self) if self.bag > 0 and not w.guild and not CursorHasItem() then onStrip(self, "LeftButton") end end)
    s:SetScript("OnEnter", stripTip)
    s:SetScript("OnLeave", function()
        mark(w)
        GameTooltip:Hide()
    end)
    w.strip[i] = s
    return s
end

local ICONS = { [0] = "Interface\\Buttons\\Button-Backpack-Up", [KEYS] = "Interface\\Icons\\INV_Misc_Key_03", [BANK] = "Interface\\Icons\\INV_Misc_Bag_10" }
local function drawStrip(w, y)
    local on = w.guild or w.swap
    for i, bag in ipairs(w.list) do
        local s = w.strip[i] or newStrip(w, i)
        s.bag = bag
        if on then
            local icon, shut
            if w.guild then
                local _, tex, view = GetGuildBankTabInfo(bag)
                icon, shut = tex, not view or not w.all and w.tab ~= bag
                s.n:SetText("")
            else
                icon = ICONS[bag] or live(w) and GetInventoryItemTexture("player", inventorySlot(bag)) or not live(w) and (record(w, bag) or {}).icon
                shut = cfg.hide[bag] or false
                local full, n = used(w, bag)
                s.n:SetText(n > 0 and n - full or "")
            end
            ns.SetIcon(s.icon, icon or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
            s.icon:SetDesaturated(shut and 1 or nil)
            if live(w) and not w.guild and not bought(bag) then s.icon:SetVertexColor(1, 0.25, 0.25) else s.icon:SetVertexColor(1, 1, 1) end
            s:SetAlpha(shut and 0.55 or 1)
            local c = tint(w, bag)
            s.bar:SetVertexColor(c[1], c[2], c[3])
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", PAD + (i - 1) * 36, y)
            s:Show()
        else
            s:Hide()
        end
    end
    for i = #w.list + 1, #w.strip do w.strip[i]:Hide() end
    return on and #w.list > 0 and y - 42 or y
end

---------------------------------------------------------------------------
-- Uklad okna
---------------------------------------------------------------------------
local function look()
    local key = cfg.style
    if key == "same" or not ns.ChatStyle(key) then key = ns.db.chat.style end
    return key, { color = { 0.04, 0.04, 0.05 }, alpha = cfg.alpha, trim = 1, shine = 0.7, frame = "own", frameColor = { 1, 1, 1 } }
end

local function shownBags(w)
    if not w.guild then
        local out = {}
        for _, bag in ipairs(w.list) do if not cfg.hide[bag] then out[#out + 1] = bag end end
        return out
    end
    if not w.all then return w.tab and select(3, GetGuildBankTabInfo(w.tab)) and { w.tab } or {} end
    local out = {}
    for _, tab in ipairs(w.list) do if select(3, GetGuildBankTabInfo(tab)) then out[#out + 1] = tab end end
    return out
end

local function place(w)
    ns.Place(w.frame, w.key, w.scale)
end

local function sortLabel(w)
    w.sort.label:SetText(ns.Sorting() == w.key and "Stop" or "Sortuj")
    w.sort:SetAlpha(live(w) and 1 or 0.35)
end

local function drawFoot(w)
    local full, total = 0, 0
    for _, bag in ipairs(w.list) do
        if bag ~= KEYS and (not w.guild or w.all or bag == w.tab) then
            local f, n = used(w, bag)
            if not w.guild or select(3, GetGuildBankTabInfo(bag)) then full, total = full + f, total + n end
        end
    end
    w.free:SetText(total > 0 and ("Wolne: %d z %d"):format(total - full, total) or "")
    if w.guild then
        w.money:SetText(money(GetGuildBankMoney() or 0))
    else
        local who = store[w.owner or me]
        w.money:SetText(money(w.owner and who and who.money or GetMoney()))
    end
end

-- Wszystko, od czego zalezy uklad: torby, ich wielkosc, rodzaj i nazwa.
local function signature(w)
    local out = { (w.owner or "") .. ":" .. (live(w) and "1" or "0") }
    for _, bag in ipairs(shownBags(w)) do
        out[#out + 1] = bag .. ":" .. sizeOf(w, bag) .. ":" .. (live(w) and not w.guild and family(bag) or 0) .. ":" .. bagName(w, bag)
    end
    return table.concat(out, ";")
end

function ns.DrawBags(w)
    if not w.frame:IsShown() then return end
    w.dirty = nil
    if w.guild then
        wipe(w.list)
        for i = 1, GetNumGuildBankTabs() do w.list[i] = i end
    end
    local key, opt = look()
    w.panel:Dress(key, opt, cfg.border)
    local y = drawStrip(w, -58)
    local cols = cfg[w.colsKey]
    if w.all then cols = cols * 2 end
    local step = cfg.size + cfg.gap
    local width = max(w.least, cols * step - cfg.gap + 2 * PAD)
    cols = max(cols, floor((width - 2 * PAD + cfg.gap) / step))
    eachCell(w, function(b) b:Hide() end)
    local set = live(w) and "live" or "past"
    w.cells[set] = w.cells[set] or {}
    local n, split = 0, cfg.split or w.all
    local bags = shownBags(w)
    for i, bag in ipairs(bags) do
        local size = sizeOf(w, bag)
        local head = w.heads[i]
        if split and size > 0 then
            y = y - ceil(n / cols) * step
            n = 0
            if not head then
                head = ns.Text(w.frame, 11)
                w.heads[i] = head
            end
            local c = tint(w, bag)
            head:SetTextColor(c[1], c[2], c[3])
            head:SetText(bagName(w, bag))
            head:ClearAllPoints()
            head:SetPoint("TOPLEFT", PAD, y - 1)
            head:Show()
            y = y - 16
        elseif head then
            head:Hide()
        end
        if not w.holders[bag] then
            local h = CreateFrame("Frame", nil, w.frame)
            h:SetAllPoints()
            h:SetID(bag)
            w.holders[bag] = h
        end
        local cells = w.cells[set][bag] or {}
        w.cells[set][bag] = cells
        local kind, c = set == "live" and not w.guild and family(bag) or 0, tint(w, bag)
        for slot = 1, size do
            local b = cells[slot] or newCell(w, bag, slot, set == "live" and not w.guild)
            cells[slot] = b
            b.bv.kind = kind
            b:SetWidth(cfg.size)
            b:SetHeight(cfg.size)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", w.frame, "TOPLEFT", PAD + n % cols * step, y - floor(n / cols) * step)
            ns.SetFont(b.bv.count, cfg, cfg.font)
            b.bv.mark:SetVertexColor(c[1], c[2], c[3])
            if w.swap or w.all then b.bv.mark:Show() else b.bv.mark:Hide() end
            b:Show()
            drawCell(b)
            n = n + 1
        end
    end
    for i, head in pairs(w.heads) do
        if i > #bags then head:Hide() end
    end
    y = y - ceil(n / cols) * step
    w.note:SetText(#bags == 0 and (w.guild and "Brak zakladki z wgladem." or "Wszystkie torby sa schowane.")
        or n == 0 and not split and (w.key == "bank" and "Zawartosc banku bedzie znana po pierwszej wizycie w nim." or "Pusto.") or "")
    if w.note:GetText() ~= "" then y = y - 20 end
    w.frame:SetWidth(width)
    w.frame:SetHeight(-y + 26)
    -- okno wieksze niz ekran jest pomniejszane
    w.scale = min(cfg.scale, UIParent:GetWidth() * 0.95 / width, UIParent:GetHeight() * 0.95 / (-y + 26))
    w.frame:SetScale(w.scale)
    place(w)
    if w.who then
        local r, g, b = classColor(w.owner or me)
        w.who.label:SetText(w.title .. ": " .. (w.owner or me))
        w.who.label:SetTextColor(r, g, b)
    end
    w.sign = signature(w)
    sortLabel(w)
    drawFoot(w)
    ns.RefreshHandles()
end

-- Zmiana przedmiotow nie rusza ukladu, wiec wystarczy odswiezyc pola.
local function refresh(w)
    if not w.frame:IsShown() then return end
    if w.guild and #w.list ~= GetNumGuildBankTabs() or w.sign ~= signature(w) then ns.DrawBags(w) return end
    w.dirty = nil
    drawStrip(w, -58)
    eachCell(w, drawCell)
    sortLabel(w)
    drawFoot(w)
end

---------------------------------------------------------------------------
-- Sortowanie
---------------------------------------------------------------------------
local WHY = { stuck = "sortowanie przerwane: gra nie pozwolila przelozyc przedmiotu.", time = "sortowanie trwalo za dlugo i zostalo przerwane." }

local function sort(w, tab)
    if ns.Sorting() == w.key then ns.StopSort() return end
    if not live(w) then return end
    local o = { key = w.key, mode = cfg.sort, back = cfg.back, batch = 8, wait = 0.1, limit = 60,
        open = function() return live(w) and (w.key ~= "gbank" or atGuild) end,
        done = function(why)
            if WHY[why] then ns.Print(WHY[why]) end
            w.dirty = true
        end }
    if w.guild then
        if not tab then return end
        o.batch, o.wait, o.limit = 1, 0.35, 180             -- kazdy ruch to osobne pytanie do serwera
        function o.read()
            local out = {}
            for i = 1, TABSIZE do
                local tex, n, locked = GetGuildBankItemInfo(tab, i)
                out[i] = { family = 0, slot = i, link = tex and GetGuildBankItemLink(tab, i), count = n or 0, locked = locked }
            end
            return out
        end
        function o.pick(s) PickupGuildBankItem(tab, s.slot) end
    else
        function o.read()
            local out = {}
            for _, bag in ipairs(w.list) do
                if bag ~= KEYS then
                    local kind = family(bag)
                    for i = 1, GetContainerNumSlots(bag) or 0 do
                        local tex, n, locked = GetContainerItemInfo(bag, i)
                        out[#out + 1] = { family = kind, bag = bag, slot = i, link = tex and GetContainerItemLink(bag, i), count = n or 0, locked = locked }
                    end
                end
            end
            return out
        end
        function o.pick(s) PickupContainerItem(s.bag, s.slot) end
    end
    if ns.StartSort(o) then ns.DrawBags(w) end
end

---------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------
local menu
local function openMenu(w)
    if menu and menu:IsShown() then menu:Hide() return end
    if not menu then
        menu = CreateFrame("Frame", nil, UIParent)
        ns.Skin(menu, 0.96)
        menu:SetFrameStrata("DIALOG")
        menu:EnableMouse(true)
        menu.rows = {}
    end
    local list = owners()
    for i, who in ipairs(list) do
        local r = menu.rows[i]
        if not r then
            r = ns.Button(menu, 210, "", function(self, click)
                if click == "RightButton" and self.name_ ~= me then
                    store[self.name_], counts[self.name_] = nil, nil
                    for _, v in ipairs(windows) do if v.owner == self.name_ then v.owner = nil v.dirty = true end end
                else
                    menu.win.owner = self.name_ ~= me and self.name_ or nil
                    ns.DrawBags(menu.win)
                end
                menu:Hide()
            end)
            r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            r:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 23)
            menu.rows[i] = r
        end
        r.name_ = who
        r.label:SetText(who .. "   " .. money(who == me and GetMoney() or store[who].money or 0))
        r.label:SetTextColor(classColor(who))
        r:Show()
    end
    for i = #list + 1, #menu.rows do menu.rows[i]:Hide() end
    menu.win = w
    menu:SetWidth(220)
    menu:SetHeight(#list * 23 + 8)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", w.who, "BOTTOMLEFT", 0, -2)
    menu:Show()
end
ns.BagOwners = function() return menu end

local function show(w, auto)
    if w.frame:IsShown() then return end
    w.auto = auto
    w.frame:Show()
    ns.DrawBags(w)
end

local function toggle(w) if w.frame:IsShown() then w.frame:Hide() else show(w) end end
ns.ToggleBags = toggle

local function tip(b, title, ...)
    local lines = { ... }
    b:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(title)
        for _, l in ipairs(lines) do GameTooltip:AddLine(l, 0.8, 0.8, 0.8) end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function createWindow(w)
    windows[#windows + 1], windows[w.key] = w, w
    w.cells, w.holders, w.strip, w.heads, w.words, w.scale = {}, {}, {}, {}, {}, cfg.scale
    local f = CreateFrame("Frame", w.frameName, UIParent)
    w.frame = f
    f:Hide()
    f:SetFrameStrata("MEDIUM")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ns.db.pos[w.key] = ns.ToPoint(self:GetLeft() * w.scale, self:GetBottom() * w.scale, self:GetWidth() * w.scale, self:GetHeight() * w.scale)
        place(w)
        ns.RefreshHandles()
    end)
    table.insert(UISpecialFrames, w.frameName)              -- Escape zamyka
    w.panel = ns.NewPanel(f)
    w.panel.box:SetAllPoints()
    if w.guild then
        w.name = ns.Text(f, 13)
        w.name:SetPoint("TOPLEFT", PAD, -11)
        w.name:SetTextColor(1, 0.82, 0.3)
    else
        w.who = ns.Button(f, 170, "", function() openMenu(w) end)
        w.who:SetPoint("TOPLEFT", PAD, -8)
        tip(w.who, "Inna postac", "Pokazuje zapamietana zawartosc. Prawy klik na liscie usuwa postac.")
    end
    local close = ns.Button(f, 20, "x", function() f:Hide() end)
    close:SetPoint("TOPRIGHT", -PAD, -8)
    w.close = close

    local x = -PAD
    local function button(width, label, func, ...)
        local b = ns.Button(f, width, label, func)
        b:SetPoint("TOPRIGHT", x, -32)
        x = x - width - 4
        if ... then tip(b, ...) end
        return b
    end
    if w.guild then
        w.log = button(66, "Dziennik", function() ns.GuildBankClassic() end, "Okno banku z gry", "Dziennik, informacje, prawa i kupowanie zakladek.")
        w.every = button(76, "Wszystkie", function()
            w.all = not w.all
            ns.DrawBags(w)
        end, "Wszystkie zakladki naraz albo jedna")
        w.sort = button(54, "Sortuj", function()
            if ns.Sorting() == w.key then ns.StopSort() elseif w.tab then
                w.asked = w.tab                             -- wybor moze sie zmienic, zanim padnie odpowiedz
                StaticPopup_Show("BYSTANDERVIEW_GUILDSORT", bagName(w, w.tab))
            end
        end, "Sortuj wybrana zakladke", "Przeklada przedmioty calej gildii. Najpierw pyta o zgode.")
    else
        w.change = button(92, "Wymien torby", function()
            w.swap = not w.swap
            ns.DrawBags(w)
        end, "Pasek toreb", "Pokazuje torby do wymiany i kolorem zaznacza, ktore pola do ktorej naleza.")
        w.sort = button(54, "Sortuj", function() sort(w) end, "Sortuj", "Laczy stosy i uklada przedmioty. Kolejnosc wybiera sie w opcjach.")
        if w.key == "inv" and cfg.bank then
            w.far = button(44, "Bank", function() toggle(windows.bank) end, "Bank", "Z daleka widac zawartosc z ostatniej wizyty.")
        end
    end
    local box = CreateFrame("EditBox", nil, f)
    w.search = box
    ns.Skin(box, 0.7)
    box:SetPoint("TOPLEFT", PAD, -32)
    box:SetPoint("TOPRIGHT", x, -32)
    box:SetHeight(20)
    box:SetAutoFocus(false)
    box:SetFont(ns.FONT, 13)
    box:SetTextInsets(6, 6, 0, 0)
    local hint = ns.Text(box, 12)
    hint:SetPoint("LEFT", 6, 0)
    hint:SetTextColor(0.5, 0.5, 0.5)
    hint:SetText("Szukaj")
    box:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        if text == "" then hint:Show() else hint:Hide() end
        wipe(w.words)
        for word in text:lower():gmatch("%S+") do w.words[#w.words + 1] = word end
        eachCell(w, drawCell)
    end)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    w.free = ns.Text(f, 12)
    w.free:SetPoint("BOTTOMLEFT", PAD, 8)
    w.free:SetTextColor(0.7, 0.7, 0.7)
    w.money = ns.Text(f, 13, "RIGHT")
    w.money:SetPoint("BOTTOMRIGHT", -PAD, 8)
    w.note = ns.Text(f, 12)
    w.note:SetPoint("BOTTOMLEFT", PAD, 28)
    w.note:SetTextColor(0.6, 0.6, 0.6)
    if w.guild then
        local function cash(label, name, other)
            local b = ns.Button(f, 56, label, function()
                if name == "GUILDBANK_WITHDRAW" and not CanWithdrawGuildBankMoney() then ns.Print("nie masz prawa wyplacac zlota.") return end
                StaticPopup_Hide(other)
                StaticPopup_Show(name)
            end)
            b:SetHeight(18)
            return b
        end
        w.take = cash("Wyplac", "GUILDBANK_WITHDRAW", "GUILDBANK_DEPOSIT")
        w.give = cash("Wplac", "GUILDBANK_DEPOSIT", "GUILDBANK_WITHDRAW")
        w.money:ClearAllPoints()
        w.money:SetPoint("RIGHT", w.give, "LEFT", -8, 0)
        w.take:SetPoint("BOTTOMRIGHT", -PAD, 5)
        w.give:SetPoint("RIGHT", w.take, "LEFT", -4, 0)
    end

    f:SetScript("OnHide", function()
        if f:IsShown() then return end                      -- Alt+Z albo mapa: okno ukryl rodzic, wraca bez zmian
        if menu then menu:Hide() end
        if ns.Sorting() == w.key then ns.StopSort() end
        box:ClearFocus()
        PlaySound(w.guild and "GuildVaultClose" or "igBackPackClose")
        w.owner = nil
        ns.RefreshHandles()
        if w.key == "bank" and atBank then
            StaticPopup_Hide("CONFIRM_BUY_BANK_SLOT")
            CloseBankFrame()
        elseif w.guild and atGuild and not w.handover then
            CloseGuildBankFrame()
        end
    end)
    f:SetScript("OnShow", function() PlaySound(w.guild and "GuildVaultOpen" or "igBackPackOpen") end)
    ns.AddElement({ key = w.key, name = w.label, short = w.short, page = "bags", group = "main", default = w.default,
        size = function() return w.frame:GetWidth() * w.scale, w.frame:GetHeight() * w.scale end,
        apply = function() place(w) end, off = function() return not w.frame:IsShown() end, why = "To okno jest teraz zamkniete, zmiane widac po otwarciu.",
        scale = function(delta)
            cfg.scale = ns.Clamp(cfg.scale + delta * 0.05, 0.5, 2)
            ns.ApplyBags()
        end })
end

-- Okno gry ma dziennik, prawa i kupowanie zakladek. Bank zostaje otwarty, zamyka go dopiero ono.
function ns.GuildBankClassic()
    local w = windows.gbank
    GuildBankFrame_LoadUI()
    if not GuildBankFrame then return end
    w.handover = true
    w.frame:Hide()
    w.handover = nil
    ShowUIPanel(GuildBankFrame)
end

---------------------------------------------------------------------------
-- Podglad w opcjach
---------------------------------------------------------------------------
local stage
local SAMPLE = { { "INV_Sword_39", 4 }, { "INV_Chest_Plate06", 4 }, { "INV_Helmet_08", 3 }, { "INV_Boots_05", 3 }, { "INV_Jewelry_Ring_36", 2 }, { "INV_Potion_54", 1, 20 },
    { "INV_Fabric_Soulcloth", 1, 12 }, { "INV_Misc_Herb_Frostlotus", 2, 5 }, { "INV_Misc_Gem_Diamond_07", 3 }, { "INV_Misc_Bone_01", 0, 3 } }
function ns.ShowBagPreview(parent)
    if not ns.bags then return end
    if not stage then
        stage = CreateFrame("Frame", nil, parent)
        ns.bagStage = stage
        stage:SetPoint("CENTER")
        stage.panel = ns.NewPanel(stage)
        stage.panel.box:SetAllPoints()
        stage.cells = {}
        for i = 1, 20 do
            local b = CreateFrame("Frame", nil, stage)
            b.edge = b:CreateTexture(nil, "BACKGROUND")
            b.edge:SetAllPoints()
            b.edge:SetTexture(ns.FLAT)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.count = ns.Text(b, 12, "RIGHT", true)
            b.count:SetPoint("BOTTOMRIGHT", -2, 2)
            stage.cells[i] = b
        end
    end
    local key, opt = look()
    stage.panel:Dress(key, opt, cfg.border)
    local step = cfg.size + cfg.gap
    stage:SetWidth(5 * step - cfg.gap + 2 * PAD)
    stage:SetHeight(4 * step - cfg.gap + 2 * PAD)
    stage:SetScale(min(1, 228 / (5 * step + 2 * PAD)))
    for i, b in ipairs(stage.cells) do
        local s, c = SAMPLE[i], EMPTY
        b:SetWidth(cfg.size)
        b:SetHeight(cfg.size)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", PAD + (i - 1) % 5 * step, -PAD - floor((i - 1) / 5) * step)
        if s and cfg.quality and s[2] ~= 1 then c = { ns.Rarity(s[2]) } end
        if i > 15 and cfg.kinds then c = FAMILY[3][2] end
        b.edge:SetVertexColor(c[1], c[2], c[3])
        b.icon:ClearAllPoints()
        b.icon:SetPoint("TOPLEFT", s and 2 or 1, s and -2 or -1)
        b.icon:SetPoint("BOTTOMRIGHT", s and -2 or -1, s and 2 or 1)
        if s then b.icon:SetTexture("Interface\\Icons\\" .. s[1]) else b.icon:SetTexture(0.03, 0.03, 0.04, 1) end
        ns.SetFont(b.count, cfg, cfg.font)
        b.count:SetText(s and s[3] or "")
    end
    stage:Show()
end

---------------------------------------------------------------------------
-- Otwieranie: skroty i przyciski gry trafiaja do tego okna
---------------------------------------------------------------------------
local function openAuto() if cfg.auto then show(windows.inv, true) end end
local function closeAuto() if windows.inv.auto then windows.inv.frame:Hide() end end

local function takeOver()
    local inv = windows.inv
    local toggleBag, openBag, closeBag = ToggleBag, OpenBag, CloseBag      -- torby banku, gdy jego okno zostaje z gry
    ToggleBackpack = function() toggle(inv) end
    OpenBackpack = function()
        local was = inv.frame:IsShown()
        openAuto()
        return was
    end
    CloseBackpack = closeAuto
    ToggleBag = function(id) if id > 4 then toggleBag(id) else toggle(inv) end end
    OpenBag = function(id) if id > 4 then openBag(id) else show(inv) end end
    CloseBag = function(id) if id > 4 then closeBag(id) else inv.frame:Hide() end end
    OpenAllBags = function(force) if force then show(inv) else toggle(inv) end end
    CloseAllBags = function()
        inv.frame:Hide()
        if windows.bank then windows.bank.frame:Hide() end
        if windows.gbank then windows.gbank.frame:Hide() end
    end
    ToggleKeyRing = function()
        if inv.frame:IsShown() and not cfg.hide[KEYS] then
            cfg.hide[KEYS] = true
            ns.DrawBags(inv)
        else
            cfg.hide[KEYS] = false
            if inv.frame:IsShown() then ns.DrawBags(inv) else show(inv) end
        end
    end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function ns.ApplyBags()
    if not ns.bags then return end
    cfg = ns.db.bags
    for _, w in ipairs(windows) do ns.DrawBags(w) end
    if ns.bars.bags then ns.ApplyBar("bags") end
    if stage and stage:IsShown() then ns.ShowBagPreview() end
end

function ns.BagButtons() return ns.bags and cfg.small and 1 or nil end      -- ile przyciskow toreb zostaje na ekranie

local OTHERS = { "Bagnon", "Combuctor", "ArkInventory", "AdiBags", "OneBag3", "BaudBag", "cargBags_Nivaya", "ElvUI" }

function ns.InitBags()
    for _, name in ipairs(OTHERS) do
        if IsAddOnLoaded(name) then ns.bagRival = name return end
    end
    cfg = ns.db.bags
    me, realm = UnitName("player"), GetRealmName()
    BystanderViewDB.items = BystanderViewDB.items or {}
    BystanderViewDB.items[realm] = BystanderViewDB.items[realm] or {}
    store = BystanderViewDB.items[realm]
    store[me] = store[me] or { bags = {} }
    store[me].class = select(2, UnitClass("player"))
    ns.bags = windows

    createWindow({ key = "inv", frameName = "BystanderViewInv", title = "Torby", label = "Okno toreb", short = "Torby", colsKey = "cols", least = 330,
        list = { 0, 1, 2, 3, 4, KEYS }, default = { "BOTTOMRIGHT", -90, 130 } })
    if cfg.bank then
        createWindow({ key = "bank", frameName = "BystanderViewBank", title = "Bank", label = "Okno banku", short = "Bank", colsKey = "bankCols", least = 330,
            list = { BANK, 5, 6, 7, 8, 9, 10, 11 }, default = { "TOPLEFT", 20, -110 } })
        BankFrame:UnregisterEvent("BANKFRAME_OPENED")
        BankFrame:UnregisterEvent("BANKFRAME_CLOSED")
    end
    if cfg.guild then
        createWindow({ key = "gbank", frameName = "BystanderViewGuildBank", guild = true, label = "Okno banku gildii", short = "Bank gildii", colsKey = "guildCols", least = 440,
            list = {}, default = { "TOPLEFT", 20, -110 } })
        UIParent:UnregisterEvent("GUILDBANKFRAME_OPENED")
        StaticPopupDialogs["BYSTANDERVIEW_GUILDSORT"] = {
            text = "Posortowac zakladke \"%s\" banku gildii? Przedmioty zmienia miejsce dla wszystkich.", button1 = YES, button2 = NO,
            OnAccept = function() sort(windows.gbank, windows.gbank.asked) end, timeout = 0, whileDead = 1, hideOnEscape = 1,
        }
    end
    takeOver()

    -- Zmiany przychodza seriami, wiec zapis i rysowanie ida raz na klatke.
    local changed, pulse = {}, CreateFrame("Frame")
    pulse:SetScript("OnUpdate", function()
        for bag in pairs(changed) do
            changed[bag] = nil
            if bag <= 4 and bag ~= BANK or atBank then remember(bag) end
        end
        for _, w in ipairs(windows) do if w.dirty then refresh(w) end end
    end)
    local function touch(bag)
        changed[bag] = true
        local w = (bag == BANK or bag > 4) and windows.bank or windows.inv
        if w then w.dirty = true end
    end
    local function all(w) for _, bag in ipairs(w.list) do touch(bag) end end
    ns.On("BAG_UPDATE", touch)
    ns.On("PLAYERBANKSLOTS_CHANGED", function() touch(BANK) if windows.bank then all(windows.bank) end end)
    ns.On("PLAYERBANKBAGSLOTS_CHANGED", function() if windows.bank then all(windows.bank) end end)
    ns.On("ITEM_LOCK_CHANGED BAG_UPDATE_COOLDOWN QUEST_ACCEPTED UNIT_QUEST_LOG_CHANGED", function()
        windows.inv.dirty = true
        if atBank and windows.bank then windows.bank.dirty = true end
    end)
    local function gold()
        store[me].money = GetMoney()
        for _, w in ipairs(windows) do w.dirty = true end
    end
    ns.On("PLAYER_MONEY", gold)
    ns.On("PLAYER_ENTERING_WORLD", function()
        all(windows.inv)
        gold()
    end)
    ns.On("MERCHANT_SHOW MAIL_SHOW AUCTION_HOUSE_SHOW TRADE_SHOW", openAuto)
    ns.On("MERCHANT_CLOSED MAIL_CLOSED AUCTION_HOUSE_CLOSED TRADE_CLOSED", closeAuto)
    ns.On("BANKFRAME_OPENED", function()
        atBank = true
        if windows.bank then
            windows.bank.owner = nil
            all(windows.bank)
            if windows.bank.frame:IsShown() then ns.DrawBags(windows.bank) else show(windows.bank) end
        end
        openAuto()                                          -- takze gdy wlasne okno banku jest wylaczone
    end)
    ns.On("BANKFRAME_CLOSED", function()
        atBank = false
        if windows.bank then windows.bank.frame:Hide() end
        closeAuto()
    end)

    local guild = windows.gbank
    if guild then
        local guildSession = 0
        local function queryGuildTabs()
            guildSession = guildSession + 1
            local token = guildSession
            guild.tab = GetCurrentGuildBankTab()
            if not guild.tab or guild.tab < 1 or not select(3, GetGuildBankTabInfo(guild.tab)) then
                guild.tab = nil
                for i = GetNumGuildBankTabs(), 1, -1 do if select(3, GetGuildBankTabInfo(i)) then guild.tab = i end end
            end
            if guild.tab then SetCurrentGuildBankTab(guild.tab) end
            local n, chosen = GetNumGuildBankTabs(), guild.tab
            for i = 1, n do                             -- zawartosc zakladki klient zna dopiero po zapytaniu,
                ns.After(i == chosen and 0 or i * 0.25, function()  -- a pyta zawsze o biezaca zakladke
                    if not atGuild or guildSession ~= token or guild.tab ~= chosen then return end
                    if GetCurrentGuildBankTab() ~= i then SetCurrentGuildBankTab(i) end
                    QueryGuildBankTab(i)
                end)
            end
            if chosen then
                ns.After(n * 0.25 + 0.15, function()
                    if atGuild and guildSession == token and guild.tab == chosen and GetCurrentGuildBankTab() ~= chosen then SetCurrentGuildBankTab(chosen) end
                end)
            end
        end
        ns.On("GUILDBANKFRAME_OPENED", function()
            atGuild = true
            guild.name:SetText(GetGuildInfo("player") or "Bank gildii")
            queryGuildTabs()
            show(guild)
            openAuto()
        end)
        ns.On("GUILDBANKFRAME_CLOSED", function()
            atGuild = false
            guildSession = guildSession + 1
            guild.frame:Hide()
            closeAuto()
        end)
        ns.On("GUILDBANK_UPDATE_TABS", function()
            if atGuild and not guild.tab and GetNumGuildBankTabs() > 0 then queryGuildTabs() end
            guild.dirty = true
        end)
        ns.On("GUILDBANKBAGSLOTS_CHANGED GUILDBANK_ITEM_LOCK_CHANGED GUILDBANK_UPDATE_MONEY GUILDBANK_UPDATE_WITHDRAWMONEY", function() guild.dirty = true end)
    end
    for _, t in ipairs({ GameTooltip, ItemRefTooltip }) do
        t:HookScript("OnTooltipSetItem", addCounts)
        t:HookScript("OnTooltipCleared", function(self) self.bvCounted = nil end)
    end
    if ns.bars.bags then ns.ApplyBar("bags") end
end
