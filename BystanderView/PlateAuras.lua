-- Odczyt wszystkich aur, niezalezny od filtrow widocznosci nameplate'a.
-- Czas UnitAura ma pierwszenstwo; log daje tylko obserwacje i szacunki.
-- Klucz rozroznia buff/debuff oraz rzucajacego (np. dwa Corruption).
local ADDON, ns = ...
local Tracker = { active = {}, spells = {} }
ns.PlateAuras = Tracker

local periodic, learned, me = {}, {}, nil
local FORGET, PLAYER = 60, 0x400
local DOTS = { 172, 348, 589, 1943, 703, 772, 8921, 5570, 1079, 1822, 8050, 1978, 980, 30108, 34914, 2944, 55078, 55095, 44457, 12654 }
local HOTS = { 139, 774, 8936, 33763, 61295, 48438, 136 }

local function owned(source)
    return source and (source == me or source == UnitGUID("pet") or source == UnitGUID("vehicle")) or false
end

local function keyOf(name, source, helpful, slot)
    return (helpful and "buff:" or "debuff:") .. name .. ":" .. (source or "unknown:" .. (slot or 0))
end

local function put(guid, key)
    if not guid then return end
    local list = Tracker.active[guid]
    if not list then list = {} Tracker.active[guid] = list end
    if not list[key] then list[key] = {} end
    return list[key]
end

local function classify(aura)
    local spell = Tracker.spells[aura.name]
    if spell and spell.kind ~= "use" then return spell.kind end
    if periodic[aura.name] == "dot" and not aura.helpful then return "dot" end
    if periodic[aura.name] == "hot" and aura.helpful then return "hot" end
    return aura.helpful and "buff" or aura.mine and "mine" or "debuff"
end

local function match(list, name, source, helpful, seen)
    if not list then return end
    if source then
        local key = keyOf(name, source, helpful)
        return list[key], key
    end
    local found, key
    for candidate, aura in pairs(list) do
        if aura.kind ~= "use" and aura.name == name and aura.helpful == helpful and not (seen and seen[candidate]) then
            if found then return end
            found, key = aura, candidate
        end
    end
    return found, key
end

function Tracker.Init()
    me = UnitGUID("player")
    for _, spell in ipairs(ns.spells) do
        local name, _, icon = GetSpellInfo(spell[1])
        if name then Tracker.spells[name] = { id = spell[1], kind = spell[2], dur = spell[3], cd = spell[4], icon = ns.SpellIcon(icon, spell[1]) } end
    end
    for _, list in ipairs({ DOTS, HOTS }) do
        for _, id in ipairs(list) do
            local name = GetSpellInfo(id)
            if name then periodic[name] = list == DOTS and "dot" or "hot" end
        end
    end
end

function Tracker.Reset()
    me = UnitGUID("player")
    wipe(Tracker.active)
end

function Tracker.Cast(source, flags, id, name, restart)
    local spell = Tracker.spells[name]
    if not source or not spell or spell.cd <= 0 or bit.band(flags or 0, PLAYER) == 0 then return end
    local list = Tracker.active[source]
    local old = list and list["cd:" .. name]
    if not restart and old and old.limit > GetTime() then return end
    local aura = put(source, "cd:" .. name)
    aura.kind, aura.name, aura.id, aura.icon = "use", name, id, spell.icon
    aura.dur, aura.ends = spell.cd, GetTime() + spell.cd
    aura.limit, aura.base, aura.estimated = aura.ends, name, true
end

function Tracker.Apply(source, sourceName, flags, guid, targetFlags, id, name, auraType, stacks)
    if not guid or not name then return end
    local helpful = auraType ~= "DEBUFF"
    local key = keyOf(name, source, helpful)
    local aura = put(guid, key)
    local spell = Tracker.spells[name]
    local duration = learned[id or name] or spell and (ns.durations[id] or spell.dur) or 0
    if spell and spell.kind == "cc" and bit.band(flags or 0, PLAYER) > 0 and bit.band(targetFlags or 0, PLAYER) > 0 then duration = math.min(duration, 10) end
    aura.name, aura.id, aura.source, aura.sourceName = name, id, source, sourceName
    aura.helpful, aura.mine, aura.stacks = helpful, owned(source), stacks
    aura.icon = spell and spell.icon or ns.SpellIcon(select(3, GetSpellInfo(id or name)), id, name)
    aura.kind = classify(aura)
    aura.dur, aura.ends = duration > 0 and duration or nil, duration > 0 and GetTime() + duration or nil
    aura.limit, aura.estimated = aura.ends or GetTime() + FORGET, true
    aura.unit, aura.permanent = nil, nil
    Tracker.Cast(source, flags, id, name, false)
end

function Tracker.Sync(unit)
    local guid = UnitExists(unit) and UnitGUID(unit)
    if not guid then return end
    local seen = {}
    for pass = 1, 2 do
        local helpful = pass == 1
        local filter = helpful and "HELPFUL" or "HARMFUL"
        for slot = 1, 40 do
            local name, _, icon, stacks, _, duration, expires, caster, _, _, id = UnitAura(unit, slot, filter)
            if not name then break end
            local source = caster and UnitGUID(caster)
            local old, oldKey = match(Tracker.active[guid], name, source, helpful, seen)
            local key = oldKey or keyOf(name, source, helpful, slot)
            local aura = put(guid, key)
            local previousDuration, previousEnd = old and old.dur, old and old.ends
            if previousEnd and previousEnd <= GetTime() then previousDuration, previousEnd = nil, nil end
            local mine = caster == "player" or caster == "pet" or caster == "vehicle" or owned(source)
            if not caster and old then mine = old.mine end
            aura.name, aura.id, aura.source = name, id, source or old and old.source
            aura.sourceName = caster and UnitName(caster) or old and old.sourceName
            aura.helpful, aura.mine, aura.icon, aura.stacks = helpful, mine, ns.SpellIcon(icon, id, name), stacks
            aura.kind, aura.unit, aura.index, aura.filter = classify(aura), unit, slot, filter
            aura.permanent = helpful and (duration or 0) <= 0 and not previousEnd
            if duration and duration > 0 and expires and expires > 0 then
                aura.dur, aura.ends, aura.estimated = duration, expires, false
                learned[id or name] = duration
            else
                aura.dur, aura.ends = previousDuration, previousEnd
                aura.estimated = previousEnd and true or false
            end
            aura.limit = aura.ends or GetTime() + FORGET
            seen[key] = true
        end
    end
    local list = Tracker.active[guid]
    if list then
        for key, aura in pairs(list) do if aura.kind ~= "use" and not seen[key] then list[key] = nil end end
    end
    return guid
end

function Tracker.Remove(source, guid, name, auraType, broken)
    local list = Tracker.active[guid]
    if not list then return end
    if broken then
        for key, aura in pairs(list) do if aura.name == name and aura.kind == "cc" then list[key] = nil end end
    else
        local aura, key = match(list, name, source, auraType ~= "DEBUFF")
        if aura then list[key] = nil end
    end
end

function Tracker.Stacks(source, guid, name, auraType, amount)
    local aura = match(Tracker.active[guid], name, source, auraType ~= "DEBUFF")
    if not aura then return end
    amount = tonumber(amount)
    if amount and amount > 0 then aura.stacks = amount
    elseif aura.stacks then aura.stacks = math.max(1, aura.stacks - 1) end
    return true
end

function Tracker.Periodic(source, guid, id, name, kind)
    if not name then return end
    periodic[name] = kind
    local aura = match(Tracker.active[guid], name, source, kind == "hot")
    if aura then aura.kind = classify(aura) end
end

function Tracker.Expired(guid, aura, now)
    if aura.limit > now then return false end
    if aura.permanent and aura.unit and UnitGUID(aura.unit) == guid then aura.limit = now + FORGET return false end
    return true
end

function Tracker.HasAura(guid, name)
    for _, aura in pairs(Tracker.active[guid] or {}) do
        if aura.kind ~= "use" and aura.name == name and not Tracker.Expired(guid, aura, GetTime()) then return true end
    end
end

function Tracker.Visible(aura, options, guid)
    if aura.kind == "use" then return options.use and (options.cooldownDuring or not Tracker.HasAura(guid, aura.base)) end
    if aura.kind == "cc" then return options.cc end
    if aura.helpful or aura.kind == "def" or aura.kind == "off" then
        if not options.buffs then return false end
        if aura.kind == "def" or aura.kind == "off" then return options[aura.kind] end
        if options.hideLongBuffs and aura.dur and aura.dur >= options.longBuffTime then return false end
        if options.hidePermanentBuffs and not aura.dur then return false end
        return aura.kind == "hot" and options.hots or aura.kind == "buff" and options.support
    end
    local mine = aura.mine or aura.kind == "mine"
    if not (mine and options.mine or not mine and options.others) then return false end
    return aura.kind == "dot" and options.dots or aura.kind ~= "dot" and options.debuffs
end
