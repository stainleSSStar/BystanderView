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
local UnitGUID, UnitName, UnitExists, UnitIsPlayer = UnitGUID, UnitName, UnitExists, UnitIsPlayer
local band = bit.band

local PLAYER, HOSTILE, ALLY = 0x400, 0x40, 0x7        -- flagi combat loga (0x7 = ja/pet/grupa/rajd)
local SYNC = { "target", "focus", "mouseover", "arena1", "arena2", "arena3", "arena4", "arena5" }
local POLL_SYNC = { "pettarget", "targettarget", "focustarget", "boss1", "boss2", "boss3", "boss4" }
local GROUP_LIVE = { "focus", "pettarget", "targettarget", "focustarget", "boss1", "boss2", "boss3", "boss4",
    "arena1", "arena2", "arena3", "arena4", "arena5" }
local PARTY_TARGETS, RAID_TARGETS = {}, {}
for i = 1, 4 do PARTY_TARGETS[i] = "party" .. i .. "target" end
for i = 1, 40 do RAID_TARGETS[i] = "raid" .. i .. "target" end
local COLORS = {
    off = { 1, 0.15, 0.1 }, def = { 0.2, 0.6, 1 }, cc = { 0.75, 0.3, 1 }, mine = { 0.9, 0.8, 0.2 }, use = { 0.5, 0.5, 0.5 },
    debuff = { 1, 0.8, 0.2 }, dot = { 1, 0.45, 0.12 }, buff = { 0.2, 0.9, 0.85 }, hot = { 0.3, 1, 0.4 },
}
local ORDER = { cc = 1, def = 2, off = 3, mine = 4, debuff = 5, dot = 6, hot = 7, buff = 8, use = 9 }

local cfg, look
local plates, count = {}, 0                 -- wszystkie znane nameplate'y
local tracker = ns.PlateAuras
local active = tracker.active
local casts = {}                            -- guid -> { name, icon, from, to }
local guidOf, classOf = {}, {}              -- nazwa gracza -> guid, guid -> klasa
local bossOf = {}                           -- nazwa potwora -> ostatni guid
local npcGuids, npcNameOf = {}, {}          -- nazwa NPC -> { [guid] = true }, guid -> nazwa NPC
local allyNpc, npcDamaged, npcLastAct = {}, {}, {} -- czy NPC dotkniety przez nas/grupe, czy ranny, czas ostatniej akcji
local liveUnits, syncedGuids = {}, {}       -- nazwa -> lista zywych jednostek grupy/celow w tej klatce
local unboundCount, unboundHpCount, boundGuid = {}, {}, {}

---------------------------------------------------------------------------
-- Umiejetnosci
---------------------------------------------------------------------------
local function rememberNpc(guid, name)
    if not guid or not name then return end
    bossOf[name] = guid
    local set = npcGuids[name]
    if not set then
        set = {}
        npcGuids[name] = set
    end
    set[guid] = true
    npcNameOf[guid] = name
end

local function forget(guid)
    active[guid], casts[guid] = nil, nil
    allyNpc[guid], npcDamaged[guid], npcLastAct[guid] = nil, nil, nil
    local name = npcNameOf[guid]
    if name then
        if npcGuids[name] then
            npcGuids[name][guid] = nil
            if not next(npcGuids[name]) then npcGuids[name] = nil end
        end
        if bossOf[name] == guid then bossOf[name] = nil end
        npcNameOf[guid] = nil
    end
end

-- Dokladne dane jednostki zastepuja to, co wyliczyl combat log.
local function sync(unit)
    local guid = UnitExists(unit) and UnitGUID(unit)
    if not guid then return end
    local name = UnitName(unit)
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        classOf[guid] = class
        if name then guidOf[name] = guid end
    elseif name then
        rememberNpc(guid, name)
        allyNpc[guid] = true
        local hp, top = UnitHealth(unit), UnitHealthMax(unit)
        if top and top > 0 then npcDamaged[guid] = hp < top or nil end
    end
    tracker.Sync(unit)
    return guid
end

local function remember(guid, name, flags)
    if not guid or not name or not flags then return end
    if band(flags, PLAYER) > 0 then
        guidOf[name] = guid
        local short = name:match("^([^-]+)%-")
        if short then guidOf[short] = guid end
        if not classOf[guid] then
            local _, class = GetPlayerInfoByGUID(guid)
            classOf[guid] = class
        end
    else
        rememberNpc(guid, name)
    end
end

local function touchNpc(src, sflags, dst, dflags)
    if not dst or band(dflags or 0, PLAYER) > 0 then return end
    if band(sflags or 0, ALLY) > 0 then
        allyNpc[dst] = true
        npcLastAct[dst] = GetTime()
    elseif src == dst and allyNpc[dst] then
        npcLastAct[dst] = GetTime()
    end
end

local LOG = {}

function LOG.SPELL_AURA_APPLIED(src, sname, sflags, dst, _, dflags, id, name, _, auraType, stacks)
    tracker.Apply(src, sname, sflags, dst, dflags, id, name, auraType, stacks)
    touchNpc(src, sflags, dst, dflags)
end
LOG.SPELL_AURA_REFRESH = LOG.SPELL_AURA_APPLIED
function LOG.SPELL_AURA_APPLIED_DOSE(src, sname, sflags, dst, dname, dflags, id, name, school, auraType, stacks)
    if not tracker.Stacks(src, dst, name, auraType, stacks) then
        LOG.SPELL_AURA_APPLIED(src, sname, sflags, dst, dname, dflags, id, name, school, auraType, stacks)
    else
        touchNpc(src, sflags, dst, dflags)
    end
end

function LOG.SPELL_AURA_REMOVED_DOSE(src, _, _, dst, _, _, _, name, _, auraType, amount)
    tracker.Stacks(src, dst, name, auraType, amount)
end

function LOG.SPELL_AURA_REMOVED(src, _, _, dst, _, _, _, name, _, auraType)
    tracker.Remove(src, dst, name, auraType)
end

local function broken(src, dst, name)
    tracker.Remove(src, dst, name, "DEBUFF", true)
end
LOG.SPELL_AURA_BROKEN = function(src, _, _, dst, _, _, _, name) broken(src, dst, name) end
LOG.SPELL_AURA_BROKEN_SPELL = LOG.SPELL_AURA_BROKEN

function LOG.SPELL_CAST_START(src, _, sflags, _, _, _, id, name)
    local _, _, icon, _, _, _, length = GetSpellInfo(id)
    if not src or not length or length <= 0 or src == UnitGUID("player") then return end
    local now = GetTime()
    casts[src] = { name = name, icon = ns.SpellIcon(icon, id, name), from = now, to = now + length / 1000 }
    if band(sflags or 0, PLAYER) == 0 and allyNpc[src] then npcLastAct[src] = now end
end

function LOG.SPELL_CAST_FAILED(src) casts[src] = nil end      -- przerwany/nieudany cast gasi pasek od razu
LOG.SPELL_CAST_STOP = LOG.SPELL_CAST_FAILED

function LOG.SPELL_CAST_SUCCESS(src, _, sflags, _, _, _, id, name)
    casts[src] = nil
    tracker.Cast(src, sflags, id, name, true)
end

local function onDamage(src, _, sflags, dst, _, dflags)
    if dst and band(dflags or 0, PLAYER) == 0 then
        npcDamaged[dst] = true
        touchNpc(src, sflags, dst, dflags)
    end
end
LOG.SWING_DAMAGE = onDamage
LOG.RANGE_DAMAGE = onDamage
LOG.SPELL_DAMAGE = onDamage

function LOG.SPELL_PERIODIC_DAMAGE(src, _, sflags, dst, _, dflags, id, name)
    tracker.Periodic(src, dst, id, name, "dot")
    onDamage(src, nil, sflags, dst, nil, dflags)
end
LOG.SPELL_PERIODIC_MISSED = function(src, _, sflags, dst, _, dflags, id, name)
    tracker.Periodic(src, dst, id, name, "dot")
    touchNpc(src, sflags, dst, dflags)
end
function LOG.SPELL_PERIODIC_HEAL(src, _, sflags, dst, _, dflags, id, name)
    tracker.Periodic(src, dst, id, name, "hot")
    touchNpc(src, sflags, dst, dflags)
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
    ns.Flat(f, 1)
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
    ns.SetFont(f.time, look, max(8, floor(cfg.icon * 0.46)))
end

-- Uklad nazwy i liczby. "inside": nazwa na pasku od lewej, wiec liczba ustepuje jej na prawo.
local function shapeText(p, w, h)
    local at = look.name == "inside" and "RIGHT" or look.valueAt
    local edge = max(3, w * 0.03)
    ns.SetFont(p.pct, look, max(8, h - 1))
    p.pct:ClearAllPoints()
    p.pct:SetPoint(at, p, at, at == "LEFT" and edge or at == "RIGHT" and -edge or 0, 0)
    ns.SetFont(p.name, look, look.name == "inside" and max(8, h - 2) or look.nameSize)
    p.name:ClearAllPoints()
    if look.name == "inside" then
        p.name:SetPoint("LEFT", p, "LEFT", edge, 0)
        p.name:SetJustifyH("LEFT")
        p.name:SetWidth(w * 0.68)
        p.name:SetHeight(h)
    else
        p.name:SetPoint("BOTTOM", p, "TOP", 0, look.nameY)
        p.name:SetJustifyH("CENTER")
        p.name:SetWidth(w + 30)
        p.name:SetHeight(look.nameSize + 1)
    end
    if look.name == "none" then p.name:Hide() else p.name:Show() end
    if look.name == "top" then p.mist:Show() else p.mist:Hide() end
    p.top = (look.name == "top" and look.nameY + look.nameSize + 5 or 7) + look.iconY      -- dol ikon
end

-- Ile miejsca po bokach paska zajmuja ozdoby ramki.
local function wings(w)
    local cast = ns.StyleOf(look.cast)
    return w * ((ns.StyleOf(cfg.style).trim or cast and cast.trim) and 0.115 or 0.02)
end

-- Znacznik celu po obu stronach paska. Zwraca miejsce, ktore zajmuje razem z ozdobami.
local function shapeMarks(p, w, h)
    local side = wings(w) + 2
    if look.mark == "none" then return side end
    local size = h * 1.25 * look.markSize
    for i, t in ipairs(p.marks) do
        local left = i == 1
        t:SetTexture(ns.MEDIA .. look.mark)
        t:SetTexCoord(left and 0 or 1, left and 1 or 0, 0, 1)
        t:SetVertexColor(look.markColor[1], look.markColor[2], look.markColor[3])
        t:SetWidth(size)
        t:SetHeight(size * 2)
        t:ClearAllPoints()
        t:SetPoint(left and "RIGHT" or "LEFT", p, left and "LEFT" or "RIGHT", (left and -1 or 1) * side, 0)
    end
    return side + size
end

-- Smok elite albo rare: przy prawym koncu paska (za znacznikiem celu, gdy jest) albo przed nazwa.
-- Znak rajdowy ustepuje mu miejsca.
local function placeRank(p)
    local on = p.rank and (look.rank == "dragon" or look.rank == "both")
    local named = look.rankAt == "name" and look.name == "top"
    local size = cfg.height * 2 * look.rankSize * (named and 0.67 or 1)     -- przed nazwa jest mniej miejsca
    local x = p.marked and p.side - 2 or wings(cfg.width) - 1
    if on then
        p.dragon:SetTexture(ns.MEDIA .. "rank_" .. p.rank)
        p.dragon:SetWidth(size)
        p.dragon:SetHeight(size)
        p.dragon:ClearAllPoints()
        if named then
            p.dragon:SetPoint("RIGHT", p.name, "CENTER", -p.name:GetStringWidth() / 2 - 2, 1)
        else
            p.dragon:SetPoint("LEFT", p, "RIGHT", x, 1)
        end
        p.dragon:Show()
    else
        p.dragon:Hide()
    end
    if p.raid then p.raid:SetPoint("LEFT", p, "RIGHT", max(12, p.side, on and not named and x + size + 2 or 0), 0) end
end

local function setRank(p, rank)
    if rank == p.rank then return end
    p.rank = rank
    p.said = nil                                        -- nazwa ma zalezec od rangi
end

-- Poziom i slowo rangi przed nazwa.
local function prefix(p, level)
    local text, rank = "", p.rank
    if cfg.level then text = "|cff999999" .. level .. "|r " end
    if rank and (look.rank == "text" or look.rank == "both") then text = text .. ns.RankText(rank) .. " " end
    return text
end

-- Poswiata rangi, gdy pasek nie swieci celem ani zagrozeniem.
local function rankHalo(p)
    local rank = p.rank
    if rank and (look.rankGlow == "all" or look.rankGlow == "rare" and (rank == "rare" or rank == "rareelite")) then
        local r = ns.RANKS[rank]
        if r then local c = r.color p.health:Halo(c[1], c[2], c[3], 0.9) else p.health:Halo() end
    else
        p.health:Halo()
    end
end

local function shape(p)
    local w, h = cfg.width, cfg.height
    p:SetScale(cfg.scale)
    p.zoom = nil
    p:SetWidth(w)
    p:SetHeight(h)
    p.health:Dress(cfg)
    p.cast:Dress(cfg)
    p.health:Shape(cfg.style, w, h, false, false)
    p.cast:Shape(look.cast ~= "same" and look.cast or cfg.style, w, max(6, h * look.third), false, false)
    p.cast:SetPoint("TOP", p, "BOTTOM", 0, -max(3, h * 0.3))
    ns.SizeIcon(p.spellBox, h * 2.1, cfg.shadow)
    p.side = max(6, shapeMarks(p, w, h) + 3)
    p.spellBox:SetPoint("TOPRIGHT", p, "TOPLEFT", -p.side, 1)
    placeRank(p)
    ns.FoeBadge(p.claws, h * 1.9)
    p.clawsAt = nil
    p.mist:SetAlpha(cfg.shadow * 0.6)
    shapeText(p, w, h)
    ns.SetFont(p.spellName, look, max(8, floor(h * look.third * 0.8)))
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
    ns.Flat(box, 1)
    box:SetBackdropBorderColor(0, 0, 0, 1)
    p.spell = box:CreateTexture(nil, "ARTWORK")
    p.spell:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.spell:SetPoint("TOPLEFT", 1, -1)
    p.spell:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.DressIcon(box, 1)
    p.spellBox = box
    local words = CreateFrame("Frame", nil, p.cast)     -- nad swiatlami paska
    words:SetAllPoints()
    words:SetFrameLevel(p.cast:GetFrameLevel() + 3)
    p.spellName = ns.Text(words, 9, "CENTER", true)
    p.spellName:SetPoint("CENTER")
    local top = CreateFrame("Frame", nil, p)
    top:SetAllPoints()
    top:SetFrameLevel(p:GetFrameLevel() + 4)
    p.name = ns.Text(top, 12, "CENTER", true)
    p.mist = top:CreateTexture(nil, "BACKGROUND")       -- miekki cien pod nazwa
    p.mist:SetTexture(ns.MEDIA .. "mist")
    p.mist:SetVertexColor(0, 0, 0)
    p.mist:SetPoint("CENTER", p.name, "CENTER", 0, -1)
    p.mist:SetHeight(20)
    p.pct = ns.Text(top, 10, "CENTER", true)
    p.claws = ns.NewFoeBadge(top)                       -- znak: ten potwor bije ciebie
    p.dragon = top:CreateTexture(nil, "OVERLAY")        -- znak rangi
    p.dragon:Hide()
    p.marks = {}
    for i = 1, 2 do
        p.marks[i] = top:CreateTexture(nil, "ARTWORK")
        p.marks[i]:Hide()
    end
    p.icons = {}
end

local function setName(p, text)
    if text == p.said then return end
    p.said = text
    p.name:SetText(text)
    p.mist:SetWidth(p.name:GetStringWidth() + 26)
    placeRank(p)
end

local function build(plate)
    local health, cast = plate:GetChildren()
    local threat, border, castBorder, shield, spellIcon, light, name, level, skull, raid, elite = plate:GetRegions()
    if not (health and threat and border and castBorder and shield and light and name and level and skull and raid and elite) then
        return                                                   -- inny uklad nameplate'a: nie ruszamy
    end
    local p = CreateFrame("Frame", nil, plate)
    p.plate, p.bar, p.threat, p.light, p.oldName, p.oldLevel, p.skull, p.elite = plate, health, threat, light, name, level, skull, elite
    p.blizzard = {}
    for _, r in ipairs({ health, cast, threat, border, castBorder, shield, spellIcon, light, name, level, skull, elite }) do
        if r then p.blizzard[#p.blizzard + 1] = r end               -- bez dziur, ipairs nie moze sie zatrzymac
    end
    p:SetPoint("CENTER", plate, "CENTER", 0, -4)
    -- gra koloruje te elementy na biezaco, co przywraca im widocznosc, wiec traca tez teksture
    for _, r in ipairs({ threat, border, castBorder, shield, light, skull, elite }) do
        if r then r:SetTexture(nil) end
    end
    parts(p)
    strata(p, "BACKGROUND")
    -- znak rajdowy zostaje oryginalny, tylko obok paska
    p.raid = raid
    raid:ClearAllPoints()
    raid:SetWidth(20)
    raid:SetHeight(20)
    shape(p)
    plates[plate] = p
    return p
end

-- Co klatke, bo gra przywraca te elementy przy najechaniu, zmianie celu i koloru. Nazwa i poziom
-- sa dodatkowo schowane i zwezone, ale ich tekst dalej mozna odczytac.
local function hideBlizzard(p)
    for _, r in ipairs(p.blizzard) do r:SetAlpha(0) end
    p.oldName:Hide()
    p.oldLevel:Hide()
    p.oldName:SetWidth(0.1)
    p.oldLevel:SetWidth(0.1)
end

---------------------------------------------------------------------------
-- Ikony
---------------------------------------------------------------------------
local sorted, history = {}, {}
local function before(a, b)
    if ORDER[a.kind] ~= ORDER[b.kind] then return ORDER[a.kind] < ORDER[b.kind] end
    if a.limit ~= b.limit then return a.limit < b.limit end
    return a.icon < b.icon
end

local function drawIcons(p, now)
    wipe(sorted)
    wipe(history)
    local guid = p.guid or p.softGuid
    local list = p.fakes or guid and active[guid] or p.sharedAuras
    if list and (cfg.friendly or not p.friend) then
        for key, a in pairs(list) do
            if tracker.Expired(guid, a, now) then
                list[key] = nil
            elseif tracker.Visible(a, cfg, guid) then
                local into = cfg.cooldownRow and a.kind == "use" and history or sorted
                into[#into + 1] = a
            end
        end
        table.sort(sorted, before)
        table.sort(history, before)
    end
    local effects = math.min(#sorted, floor(ns.Clamp(cfg.max, 1, 40)))
    local cooldowns = math.min(#history, floor(ns.Clamp(cfg.cooldownMax, 1, 12)))
    local columns = floor(ns.Clamp(cfg.perRow, 1, 12))
    local effectRows = math.ceil(effects / columns)
    local n = effects + cooldowns
    for i = 1, n do
        local a, f = i <= effects and sorted[i] or history[i - effects], p.icons[i]
        if not f then
            f = newIcon(p)
            p.icons[i] = f
            sizeIcon(f)
        end
        f.aura = a
        ns.SetIcon(f.icon, a.icon)
        local c = COLORS[a.kind]
        f:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        local shade = a.kind == "use" and 0.5 or 1
        f.icon:SetDesaturated(a.kind == "use")
        f.icon:SetVertexColor(shade, shade, shade)
        local left = a.ends and a.ends - now
        f.time:SetText(left and (a.kind == "use" and "~" or "") .. ns.Time(max(0, left)) or "")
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
    local layout = effects .. ":" .. cooldowns .. ":" .. columns
    if p.layout ~= layout then
        p.layout = layout
        for i = 1, n do
            local f = p.icons[i]
            local isHistory = i > effects
            local index = isHistory and i - effects - 1 or i - 1
            local row = floor(index / columns)
            local rowCount = math.min(columns, (isHistory and cooldowns or effects) - row * columns)
            f:ClearAllPoints()
            f:SetPoint("BOTTOM", p, "TOP", (index % columns - (rowCount - 1) / 2) * (cfg.icon + look.iconGap),
                p.top + (row + (isHistory and effectRows or 0)) * (cfg.icon + max(8, look.iconGap, floor(cfg.icon * 0.23) + 1)))
        end
    end
end

---------------------------------------------------------------------------
-- Odswiezanie jednego nameplate'a
---------------------------------------------------------------------------
local function escape(s) return (s:gsub("([^%w])", "%%%1")) end
local foreignPat = FOREIGN_SERVER_LABEL and FOREIGN_SERVER_LABEL ~= "" and escape(FOREIGN_SERVER_LABEL) .. "$" or nil
local function plain(s)
    s = (s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if foreignPat then s = s:gsub(foreignPat, "") end          -- gra dopisuje "(*)" graczom z innego realm
    return s
end

local function plateRaidMark(p)
    if not p.raid or not p.raid:IsShown() or not p.raid.GetTexCoord then return end
    local ulx, uly = p.raid:GetTexCoord()
    if not ulx or not uly then return end
    local col = floor(ulx * 4 + 0.5)
    local row = floor(uly * 2 + 0.5)
    if col >= 0 and col <= 3 and (row == 0 or row == 1) then
        return row * 4 + col + 1
    end
end

local function recordLiveUnit(unit, syncAuras, allowMatch)
    local guid = UnitExists(unit) and UnitGUID(unit)
    if not guid or syncedGuids[guid] then return end
    syncedGuids[guid] = true
    local name = UnitName(unit)
    if not name then return end
    local isPlayer = UnitIsPlayer(unit)
    local hp, top = UnitHealth(unit), UnitHealthMax(unit)
    if syncAuras then
        sync(unit)
    elseif isPlayer then
        local _, class = UnitClass(unit)
        classOf[guid], guidOf[name] = class, guid
    else
        rememberNpc(guid, name)
        allyNpc[guid] = true
        if top and top > 0 then npcDamaged[guid] = hp < top or nil end
    end
    if not allowMatch then return end
    local bucket = liveUnits[name]
    if not bucket then
        bucket = {}
        liveUnits[name] = bucket
    end
    bucket[#bucket + 1] = {
        guid = guid, isPlayer = isPlayer,
        hp = hp, max = top,
        mark = GetRaidTargetIndex(unit),
    }
end

local function prepareMatch(syncAuras, syncAll)
    wipe(liveUnits)
    wipe(syncedGuids)
    -- target i mouseover maja wlasne dokladne rozpoznanie (alfa / light), wiec nie trafiaja do liveUnits
    recordLiveUnit("target", syncAll, false)
    recordLiveUnit("mouseover", syncAll, false)
    for _, unit in ipairs(GROUP_LIVE) do
        local doSync = syncAll or (syncAuras and unit ~= "focus" and not unit:find("^arena"))
        recordLiveUnit(unit, doSync, true)
    end
    local raid = GetNumRaidMembers()
    for i = 1, raid do recordLiveUnit(RAID_TARGETS[i], syncAuras, true) end
    if raid == 0 then
        for i = 1, GetNumPartyMembers() do recordLiveUnit(PARTY_TARGETS[i], syncAuras, true) end
    end
    wipe(unboundCount)
    wipe(unboundHpCount)
    wipe(boundGuid)
    local now = GetTime()
    for plate, p in pairs(plates) do
        if plate:IsShown() then
            local raw = p.oldName:GetText()
            if raw ~= p.raw then
                if p.raw then
                    p.guid, p.softGuid, p.sharedAuras, p.isPlayer, p.target, p.sure = nil, nil, nil, nil, nil, 0
                    p.shownAt = now
                end
                p.raw = raw
                p.label = plain(raw)
            end
            local _, high = p.bar:GetMinMaxValues()
            p.hp, p.maxHp = p.bar:GetValue(), high
            p.raidMark = plateRaidMark(p)
            if p.guid then
                boundGuid[p.guid] = true
            elseif p.label then
                unboundCount[p.label] = (unboundCount[p.label] or 0) + 1
                if p.maxHp and p.maxHp > 0 and p.hp < p.maxHp then
                    local hk = p.label .. ":" .. p.hp .. ":" .. p.maxHp
                    unboundHpCount[hk] = (unboundHpCount[hk] or 0) + 1
                end
            end
        end
    end
end

-- Czy GUID NPC z combat loga pasuje do niezwiazanego nameplate'a p (bez zgadywania z walk obcych osob
-- ani ze starych walk, gdy wlasnie przejezdzamy obok nietknietego moba).
local function npcFitsPlate(p, guid)
    if boundGuid[guid] or not allyNpc[guid] then return false end
    local plateDamaged = p.maxHp and p.maxHp > 0 and p.hp < p.maxHp
    if npcDamaged[guid] and not plateDamaged then return false end
    if not plateDamaged then
        local last = npcLastAct[guid]
        if not last or last < (p.shownAt or 0) - 0.5 then return false end
    end
    return true
end

-- Gdy na ekranie jest kilka niezidentyfikowanych mobow o tej samej nazwie, ale wszystkie
-- otrzymaly ten sam efekt od nas/grupy (np. AoE), pokazujemy tylko wspolne efekty.
local function sharedAurasFor(p, name, needed, now)
    local set = npcGuids[name]
    if not set then return end
    local candidates = {}
    for guid in pairs(set) do
        if npcFitsPlate(p, guid) and active[guid] and next(active[guid]) then
            candidates[#candidates + 1] = guid
        end
    end
    if #candidates < needed then return end
    local counts, sample = {}, {}
    for _, guid in ipairs(candidates) do
        local seen = {}
        for _, a in pairs(active[guid]) do
            if a.kind ~= "use" and not tracker.Expired(guid, a, now) then
                local k = (a.helpful and "b:" or "d:") .. a.name .. ":" .. (a.source or "")
                if not seen[k] then
                    seen[k] = true
                    counts[k] = (counts[k] or 0) + 1
                    sample[k] = a
                end
            end
        end
    end
    local shared
    for k, n in pairs(counts) do
        if n >= needed then
            shared = shared or {}
            shared[k] = sample[k]
        end
    end
    return shared
end

local function matchLiveUnit(p, name)
    local bucket = liveUnits[name]
    if not bucket then return end
    -- 1. Znak rajdowy (czasza, krzyz, gwiazda...) jednoznacznie wskazuje jednostke
    if p.raidMark then
        for _, u in ipairs(bucket) do
            if u.mark == p.raidMark then
                p.guid, p.isPlayer = u.guid, u.isPlayer
                boundGuid[u.guid] = true
                return true
            end
        end
    end
    local plateDamaged = p.maxHp and p.maxHp > 0 and p.hp < p.maxHp
    -- 2. Dokladne HP i MaxHP (tylko dla rannego moba — pelne 100% HP maja wszystkie nietkniete moby tego gatunku)
    if plateDamaged and unboundHpCount[name .. ":" .. p.hp .. ":" .. p.maxHp] == 1 then
        local found, hits = nil, 0
        for _, u in ipairs(bucket) do
            if not boundGuid[u.guid] and u.hp == p.hp and u.max == p.maxHp then
                found, hits = u, hits + 1
            end
        end
        if hits == 1 then
            p.guid, p.isPlayer = found.guid, found.isPlayer
            boundGuid[found.guid] = true
            return true
        end
    end
    -- 3. Jedyny wolny nameplate o tej nazwie i jedyna wolna jednostka z grupy (zgodny stan HP i aktywnosc)
    if unboundCount[name] == 1 then
        local found, hits = nil, 0
        for _, u in ipairs(bucket) do
            if not boundGuid[u.guid] then
                local unitDamaged = u.max and u.max > 0 and u.hp < u.max
                if plateDamaged == unitDamaged and (plateDamaged or (npcLastAct[u.guid] or 0) >= (p.shownAt or 0) - 0.5) then
                    found, hits = u, hits + 1
                end
            end
        end
        if hits == 1 then
            p.softGuid = found.guid
            if found.isPlayer then p.isPlayer = true end
            return true
        end
    end
end

local function identify(p, now)
    local name = p.label
    p.softGuid, p.sharedAuras = nil, nil
    local target = UnitExists("target") and p.plate:GetAlpha() > 0.99 and UnitName("target") == name
    -- przez pierwsza klatke po zmianie celu gra pokazuje stara przezroczystosc, stad drugie sprawdzenie
    p.sure = target and (p.sure or 0) + 1 or 0
    p.target = p.sure >= 2
    if p.target then
        p.guid = UnitGUID("target")
        p.isPlayer = UnitIsPlayer("target")
        if p.guid then boundGuid[p.guid] = true end
    elseif target then
        return                                                  -- czekamy klatke na potwierdzenie celu, nie zgadujemy
    elseif p.light:IsShown() and UnitExists("mouseover") and UnitName("mouseover") == name then
        p.guid = UnitGUID("mouseover")
        p.isPlayer = UnitIsPlayer("mouseover")
        if p.guid then boundGuid[p.guid] = true end
    elseif not p.guid then
        if guidOf[name] then
            p.guid, p.isPlayer = guidOf[name], true
            boundGuid[p.guid] = true
        elseif p.skull:IsShown() and (p.elite:IsShown() or p.rank == "boss") and bossOf[name] then
            p.guid = bossOf[name]
            boundGuid[p.guid] = true
        elseif not matchLiveUnit(p, name) then
            local free = unboundCount[name] or 0
            if free == 1 and npcGuids[name] then
                -- Jedyny wolny nameplate o tej nazwie: szukamy jedynego wolnego GUID-u z naszej/grupowej walki
                local activeGuid, activeHits, anyGuid, anyHits = nil, 0, nil, 0
                for guid in pairs(npcGuids[name]) do
                    if npcFitsPlate(p, guid) then
                        anyGuid, anyHits = guid, anyHits + 1
                        if active[guid] and next(active[guid]) or casts[guid] then
                            activeGuid, activeHits = guid, activeHits + 1
                        end
                    end
                end
                if activeHits == 1 then p.softGuid = activeGuid
                elseif anyHits == 1 then p.softGuid = anyGuid end
            elseif free > 1 then
                p.sharedAuras = sharedAurasFor(p, name, free, now)
            end
        end
    end
end

local function color(p)
    local r, g, b = p.bar:GetStatusBarColor()
    p.friend = g > 0.99 and r < 0.01 and b < 0.01 or b > 0.99 and r < 0.01 and g < 0.01
    local own = look.colors
    if p.isPlayer and not cfg.classColor then                  -- bez kolorow klas gracz = kolor wroga/sojusznika
        if r > 0.99 and g < 0.01 and b < 0.01 then return unpack(own.enemy) end
        if r > 0.99 and g > 0.99 and b < 0.01 then return unpack(own.neutral) end
        if g > 0.99 and r < 0.01 and b < 0.01 then return unpack(own.friend) end
        if b > 0.99 and r < 0.01 and g < 0.01 then return unpack(own.player) end
        return unpack(p.friend and own.friend or own.enemy)
    end
    local class = cfg.classColor and p.isPlayer and p.guid and classOf[p.guid]
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    if r > 0.99 and g < 0.01 and b < 0.01 then return unpack(own.enemy) end
    if r > 0.99 and g > 0.99 and b < 0.01 then return unpack(own.neutral) end
    if g > 0.99 and r < 0.01 and b < 0.01 then return unpack(own.friend) end
    if b > 0.99 and r < 0.01 and g < 0.01 then return unpack(own.player) end
    return r, g, b
end

local function drawCast(p, now)
    if not cfg.cast then p.cast:Hide() return end
    local name, icon, v, solid
    if p.fakes then
        if p.quiet then p.cast:Hide() return end
        name, icon, v = "Testowy czar", "Interface\\Icons\\INV_Misc_QuestionMark", now / 3 % 1
    elseif p.target then
        local _
        name, icon, v, _, solid = ns.CastOf("target")
    else
        local guid = p.guid or p.softGuid
        local c = guid and casts[guid]
        if c and now >= c.to then
            casts[guid] = nil
        elseif c then
            name, icon, v = c.name, c.icon, (now - c.from) / (c.to - c.from)
        end
    end
    if not name then p.cast:Hide() return end
    p.cast:Value(v)
    p.cast:Tint(unpack(solid and look.colors.solid or look.colors.cast))
    ns.SetIcon(p.spell, icon)
    p.spellName:SetText(name)
    p.cast:Show()
end

local function levelText(p)
    if p.skull:IsShown() then return "??" end
    local raw = p.oldLevel:GetText()
    if raw ~= p.levelRaw then
        p.levelRaw = raw
        p.levelPlain = plain(raw)
    end
    return (p.levelPlain or "") .. (p.elite:IsShown() and "+" or "")
end

local function setValue(p, v, hp)
    p.health:Value(v)
    p.low = v < 0.2 and v > 0
    local text = ""
    if cfg.percent then
        local pct = v < 0.995 and floor(v * 100 + 0.5) .. "%" or ""
        text = look.value == "percent" and pct or look.value == "value" and ns.Short(hp) or ns.Short(hp) .. "  " .. pct
    end
    p.pct:SetText(text)
end

-- Cel: wiekszy, ze znacznikami i poswiata. Reszta przygasa, gdy cel jest wybrany.
local function setTarget(p, now, on, others)
    local zoom = cfg.scale * (on and look.big or 1) * (p.fit or 1)
    if zoom ~= p.zoom then
        p.zoom = zoom
        p:SetScale(zoom)
    end
    p:SetAlpha(not on and others and look.fade or 1)
    if p.raid then p.raid:SetAlpha(p:GetAlpha()) end          -- znak rajdu nie jest dzieckiem p, wiec idzie za alfa sam
    local marked = on and look.mark ~= "none"
    if marked ~= p.marked then
        p.marked = marked
        placeRank(p)
        for _, t in ipairs(p.marks) do if marked then t:Show() else t:Hide() end end
    end
    if on then
        local c = look.markColor
        p.health:Halo(c[1], c[2], c[3], cfg.fx and 0.8 + 0.2 * math.sin(now * 4) or 0.9)
    end
end

-- Pazury po lewej stronie paska, a gdy potwor rzuca czar, przed ikona czaru.
local function setFoe(p, on)
    p.foe = on
    ns.ShowFoeBadge(p.claws, on and ns.db.attack.claws)
    if not on then return end
    local x = p.side + (p.cast:IsShown() and cfg.height * 2.1 + 3 or 0)
    if x ~= p.clawsAt then
        p.clawsAt = x
        p.claws:ClearAllPoints()
        p.claws:SetPoint("CENTER", p, "LEFT", -x - p.claws.size / 2 - 2, 0)     -- srodek, bo rosna w animacji
    end
end

local function update(p, now)
    local raw = p.oldName:GetText()
    if raw ~= p.raw then
        p.raw = raw
        p.label = plain(raw)
    end
    identify(p, now)
    local low, high = p.bar:GetMinMaxValues()
    local v = high > low and (p.bar:GetValue() - low) / (high - low) or 0
    setValue(p, v, p.bar:GetValue())
    p.health:Tint(color(p))
    setRank(p, not p.isPlayer and ns.PlateRank(p.label, p.elite:IsShown(), p.skull:IsShown()) or nil)
    setName(p, prefix(p, levelText(p)) .. p.label)
    setTarget(p, now, p.target, UnitExists("target"))
    local foe = ns.PlateFoe(p, v)
    if p.target then
        if foe then p.health:Halo(ns.PlateGlow()) end       -- cel, ktory cie bije, tez ma poswiate ataku
        strata(p, "LOW")
    else
        if foe then
            p.health:Halo(ns.PlateGlow())
        elseif cfg.threat and UnitAffectingCombat("player") and p.threat:IsShown() then
            local r, g, b = p.threat:GetVertexColor()
            p.health:Halo(r, g, b, cfg.fx and 0.8 + 0.2 * math.sin(now * 6) or 1)
        else
            rankHalo(p)
        end
        strata(p, "BACKGROUND")
    end
    if p.light:IsShown() then p.name:SetTextColor(1, 1, 0.4) elseif foe then p.name:SetTextColor(ns.FoeName()) else p.name:SetTextColor(1, 1, 1) end
    drawCast(p, now)
    setFoe(p, foe)
    drawIcons(p, now)
    hideBlizzard(p)
end

local function onShow(plate)
    local p = plates[plate]
    p.guid, p.softGuid, p.sharedAuras, p.isPlayer, p.target, p.sure = nil, nil, nil, nil, nil, 0
    p.shownAt = GetTime()
    setFoe(p, nil)
    p.said = nil
    hideBlizzard(p)
    p.cast:Hide()
    prepareMatch(false)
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
            local p = build(f)
            if p then
                f:HookScript("OnShow", onShow)
                onShow(f)
            end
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

local function animateFoe(p, now)
    p.health:Halo(ns.PlateGlow())
    ns.AnimateFoe(p.claws, now, p.guid)
end

local samples = {}
local acc, clean, sweep, syncAcc = 0, 0, 0, 0
local function onUpdate(_, elapsed)
    local n = WorldFrame:GetNumChildren()
    if n ~= count then
        count = n
        scan(WorldFrame:GetChildren())
    end
    -- Kazda klatka: gra przywraca wlasne elementy nameplate'a (m.in. czerwona poswiate zagrozenia) przy
    -- najechaniu, zmianie celu i starcie walki. Ukrycie tylko co 0,05 s pozwalalo jej mignac.
    for plate, p in pairs(plates) do
        if plate:IsShown() then hideBlizzard(p) end
    end
    local now = GetTime()
    if cfg.fx then
        for plate, p in pairs(plates) do
            if plate:IsShown() then animate(p, now, elapsed) end
        end
        for _, p in ipairs(samples) do
            if p:IsShown() then animate(p, now, elapsed) end
        end
    end
    for plate, p in pairs(plates) do
        if p.foe and plate:IsShown() then animateFoe(p, now) end
    end
    for _, p in ipairs(samples) do
        if p.foe and p:IsShown() then animateFoe(p, now) end
    end
    acc = acc + elapsed
    if acc < 0.05 then return end
    clean = clean + acc
    sweep = sweep + acc
    syncAcc = syncAcc + acc
    acc = 0
    if sweep >= 1 then                              -- podmienione ramki maja te sama liczbe dzieci, wiec skan czasem
        sweep = 0
        local kids = { WorldFrame:GetChildren() }
        local live = {}
        for i = 1, #kids do live[kids[i]] = true end
        for plate in pairs(plates) do
            if not live[plate] then plates[plate] = nil end
        end
        scan(WorldFrame:GetChildren())
    end
    local doSync = syncAcc >= 0.25
    if doSync then syncAcc = 0 end
    prepareMatch(doSync)
    ns.CountFoes(plates)
    for plate, p in pairs(plates) do
        if plate:IsShown() then update(p, now) end
    end
    for _, p in ipairs(samples) do
        if p:IsShown() then
            drawIcons(p, now)
            drawCast(p, now)
            setFoe(p, p.foe)
            if p.target then setTarget(p, now, true, true) end
        end
    end
    if clean > 30 then                      -- wygasle wpisy postaci, ktorych dawno nie widac
        clean = 0
        for guid, list in pairs(active) do
            for key, a in pairs(list) do
                if tracker.Expired(guid, a, now) then list[key] = nil end
            end
            if not next(list) then active[guid] = nil end
        end
        for guid, c in pairs(casts) do
            if now >= c.to then casts[guid] = nil end
        end
        for guid in pairs(npcNameOf) do
            if not active[guid] and not casts[guid] then forget(guid) end
        end
    end
end

---------------------------------------------------------------------------
-- Przyklady w oknie opcji: cel elite, rare, ranny gracz i boss z zagrozeniem
---------------------------------------------------------------------------
local SAMPLES = {
    { name = "Straznik", level = "80+", hp = 0.62, max = 24100, y = 96, target = true, rank = "elite",
      icons = { { "cc", 118, 8 }, { "def", 642, 11 }, { "off", 1719, 9 }, { "mine", 172, 15 }, { "use", 42292, 95 } } },
    { name = "Broken Tooth", level = "37", hp = 0.45, max = 12600, y = 14, quiet = true, rank = "rare", icons = { { "mine", 172, 6 } } },
    { name = "Mag", level = "80", class = "MAGE", hp = 0.17, max = 21000, y = -66, quiet = true, icons = {} },
    { name = "Krol Lisz", level = "??", hp = 0.88, max = 17400000, y = -146, threat = true, rank = "boss", icons = { { "off", 1719, 9 }, { "def", 642, 11 } } },
}

local function drawSample(p, s, room)
    shape(p)
    -- pasek na srodku, po lewej ozdoby, znacznik i ikona czaru: calosc musi sie zmiescic
    local half = cfg.width / 2 + p.side + cfg.height * 2.1 * max(1, look.rankSize) + 6
    local foe = s.threat and ns.db.attack.on and ns.db.attack.plates
    if foe and ns.db.attack.claws then half = max(half, cfg.width / 2 + p.side + cfg.height * (2.1 + 1.9 * ns.db.attack.badge) + 6) end
    if foe and ns.db.attack.glow then half = max(half, cfg.width / 2 + ns.db.attack.glowSize + 2) end
    p.fit = math.min(1, room / 2 / (half * cfg.scale * (s.target and look.big or 1)))
    p.zoom = nil
    setTarget(p, 0, s.target, true)
    local c = s.class and cfg.classColor and RAID_CLASS_COLORS[s.class]
    if c then p.health:Tint(c.r, c.g, c.b) else p.health:Tint(unpack(look.colors.enemy)) end
    setRank(p, s.rank)
    setValue(p, s.hp, s.hp * s.max)
    setFoe(p, foe)
    if foe then p.health:Halo(ns.PlateGlow()) elseif s.threat and cfg.threat then p.health:Halo(1, 0.1, 0.05, 1) elseif not s.target then rankHalo(p) end
    setName(p, prefix(p, s.level) .. s.name)
    local now = GetTime()
    p.fakes = {}
    for i, a in ipairs(s.icons) do
        local icon = select(3, GetSpellInfo(a[2])) or "Interface\\Icons\\INV_Misc_QuestionMark"
        p.fakes[i] = { kind = a[1], icon = icon, dur = a[3] * 1.6, ends = now + a[3], limit = now + 3600 }
    end
    p:ClearAllPoints()
    p:SetPoint("CENTER", p:GetParent(), "CENTER", 0, s.y / p.zoom)
    p:Show()
end

function ns.ShowSamples(panel)
    if not ns.plates then return end
    for i, s in ipairs(SAMPLES) do
        local p = samples[i]
        if not p then
            p = CreateFrame("Frame", nil, panel)
            parts(p)
            p.target, p.quiet = s.target, s.quiet
            samples[i] = p
        end
        drawSample(p, s, panel:GetWidth())
    end
end

function ns.HideSamples()
    for _, p in ipairs(samples) do p:Hide() end
end

function ns.ApplyPlates()
    if not ns.plates then return end
    cfg = ns.db.plates
    look = cfg.look
    for _, p in pairs(plates) do shape(p) end
    if samples[1] and samples[1]:IsShown() then ns.ShowSamples(samples[1]:GetParent()) end
end

function ns.RefreshPlateAuras()
    if not ns.plates then return end
    prepareMatch(true, true)
end

function ns.InitPlates()
    cfg = ns.db.plates
    look = cfg.look
    tracker.Init()
    ns.plates, ns.auras, ns.samples = plates, active, samples
    ns.On("COMBAT_LOG_EVENT_UNFILTERED", onLog)
    ns.On("PLAYER_TARGET_CHANGED", function() sync("target") end)
    ns.On("PLAYER_FOCUS_CHANGED", function() sync("focus") end)
    ns.On("UPDATE_MOUSEOVER_UNIT", function() sync("mouseover") end)
    ns.On("UNIT_TARGET", function(unit)
        if unit and unit ~= "player" then sync(unit .. "target") end
    end)
    ns.On("UNIT_AURA", function(unit)
        for _, u in ipairs(SYNC) do
            if u == unit then sync(u) return end
        end
    end)
    ns.On("PLAYER_ENTERING_WORLD", function()
        tracker.Reset()
        wipe(casts)
        wipe(guidOf)
        wipe(bossOf)
        wipe(npcGuids)
        wipe(npcNameOf)
        wipe(allyNpc)
        wipe(npcDamaged)
        wipe(npcLastAct)
        wipe(classOf)
        for _, p in pairs(plates) do p.guid, p.softGuid, p.sharedAuras, p.isPlayer = nil, nil, nil, nil end
        ns.RefreshPlateAuras()
    end)
    local f = CreateFrame("Frame")          -- bez rodzica: dziala tez przy ukrytym interfejsie
    f:SetScript("OnUpdate", onUpdate)
end
