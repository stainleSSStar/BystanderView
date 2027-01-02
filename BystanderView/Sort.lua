-- BystanderView - sortowanie toreb, banku i zakladki banku gildii
--
-- Klient nie ma sortowania, wiec przedmioty sa przekladane po kolei, tak jak robi to gracz. Kazdy krok czyta
-- stan od nowa i czeka, az serwer odblokuje pola, wiec zmiana w trakcie (loot, handel) niczego nie psuje.
local ADDON, ns = ...

local ipairs, pairs, min, max, GetTime = ipairs, pairs, math.min, math.max, GetTime
local band = bit.band

local HEARTH = 6948
local job                       -- { read, pick, batch, wait, done, ... }
local ranks                     -- rodzaj przedmiotu -> kolejnosc, w jezyku klienta

local function rankOf(class)
    if not ranks then
        ranks = {}
        for i, name in ipairs({ GetAuctionItemClasses() }) do ranks[name] = i end
    end
    return ranks[class or ""] or 99
end

local known = {}                -- link -> dane do porownania
local function facts(link)
    local f = known[link]
    if f then return f end
    local id = tonumber(link:match("item:(%d+)")) or 0
    local name, _, quality, level, _, class, sub, stack, slot = GetItemInfo(link)
    f = { id = id, name = name or "", quality = quality or 1, level = level or 0, rank = rankOf(class), sub = sub or "",
        stack = stack or 1, slot = slot or "", link = link,
        -- torba w torbie: GetItemFamily podaje, co sie w niej miesci, a nie gdzie ona sama pasuje
        family = slot ~= "INVTYPE_BAG" and slot ~= "INVTYPE_QUIVER" and GetItemFamily(link) or 0 }
    f.same = f.stack > 1 and tostring(id) or link           -- stosy tego samego przedmiotu sa wymienne
    if name then known[link] = f end
    return f
end

local ORDER = {
    type = { "rank", "sub", "slot", "-quality", "-level", "name", "id", "link" },
    quality = { "-quality", "rank", "sub", "slot", "-level", "name", "id", "link" },
    level = { "-level", "-quality", "rank", "sub", "name", "id", "link" },
    name = { "name", "-quality", "id", "link" },
}
ns.SORTS = { { "type", "rodzaj" }, { "quality", "rzadkosc" }, { "level", "poziom przedmiotu" }, { "name", "nazwa" } }

local function comparer(mode)
    local keys = {}
    for i, k in ipairs(ORDER[mode] or ORDER.type) do
        local down = k:sub(1, 1) == "-"
        keys[i] = { down and k:sub(2) or k, down }
    end
    return function(a, b)
        if a == b then return false end
        if (a.id == HEARTH) ~= (b.id == HEARTH) then return a.id == HEARTH end
        if (a.quality == 0) ~= (b.quality == 0) then return b.quality == 0 end     -- smieci na koniec
        for _, k in ipairs(keys) do
            local x, y = a[k[1]], b[k[1]]
            if x ~= y then
                if k[2] then return x > y end
                return x < y
            end
        end
        return false
    end
end

local function move(from, to)
    job.pick(from)
    job.pick(to)
    if CursorHasItem() then ClearCursor() end               -- serwer odmowil: przedmiot wraca na miejsce
    from.used, to.used = true, true
    job.left = job.left - 1
end

-- Dopelnia niepelne stosy, zaczynajac od najwiekszych.
local function merge(slots)
    local parts, moved = {}, false
    for _, s in ipairs(slots) do
        local f = s.item
        if f and f.stack > 1 and s.count < f.stack and not job.stubborn[f.id] then
            parts[f.id] = parts[f.id] or {}
            table.insert(parts[f.id], s)
        end
    end
    for id, list in pairs(parts) do
        table.sort(list, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a.at < b.at
        end)
        local i, j = 1, #list
        while i < j and job.left > 0 do
            move(list[j], list[i])
            job.trying[id], moved = true, true
            i, j = i + 1, j - 1
        end
    end
    return moved
end

-- Ziola do torby na ziola, amunicja do kolczanu i tak dalej, dopoki jest tam miejsce.
local function shelve(slots)
    local moved = false
    for _, to in ipairs(slots) do
        if to.family > 0 and not to.item and not to.used and job.left > 0 then
            for _, from in ipairs(slots) do
                if from.item and from.family == 0 and not from.used and band(from.item.family, to.family) > 0 then
                    move(from, to)
                    moved = true
                    break
                end
            end
        end
    end
    return moved
end

local function arrange(slots, compare, back)
    local groups, moved = {}, false
    for _, s in ipairs(slots) do                            -- torby na to samo tworza jedna grupe
        groups[s.family] = groups[s.family] or {}
        table.insert(groups[s.family], s)
    end
    for _, group in pairs(groups) do
        local items = {}
        for _, s in ipairs(group) do if s.item then items[#items + 1] = s end end
        table.sort(items, function(a, b)
            if a.item.same ~= b.item.same then return compare(a.item, b.item) end
            return a.count > b.count                        -- niepelny stos na koncu swoich
        end)
        local skip = back and #group - #items or 0
        local pool = {}                                     -- przedmiot i liczba -> pola, w ktorych lezy nie na miejscu
        for i, s in ipairs(group) do
            local want, key = items[i - skip], s.item and s.item.same .. ":" .. s.count
            s.want = want and want.item.same .. ":" .. want.count
            s.has = key
            if key and s.want ~= key then
                pool[key] = pool[key] or {}
                table.insert(pool[key], s)
            end
        end
        for _, s in ipairs(group) do
            if s.want and s.want ~= s.has and not s.used and job.left > 0 then
                for _, from in ipairs(pool[s.want] or {}) do
                    if not from.used and from ~= s then
                        move(from, s)
                        moved = true
                        break
                    end
                end
            end
        end
    end
    return moved
end

local runner = CreateFrame("Frame")
runner:Hide()

local function stop(why)
    local done = job and job.done
    job = nil
    runner:Hide()
    if done then done(why) end
end

function ns.StopSort() if job then stop("stop") end end
function ns.Sorting() return job and job.key end

local function step()
    local now = GetTime()
    if now < job.next then return end
    if not job.open() then stop("closed") return end
    if now > job.ends then stop("time") return end
    if CursorHasItem() then job.next = now + 0.3 return end         -- gracz cos trzyma
    local slots, sign = job.read(), {}
    for i, s in ipairs(slots) do
        if s.locked then job.next = now + 0.05 return end
        s.at = i
        sign[i] = s.link and s.link .. s.count or ""
        s.item = s.link and facts(s.link)
    end
    sign = table.concat(sign, ";")
    if sign == job.sign then                                        -- ruch nic nie zmienil
        job.since = job.since or now
        if now - job.since < max(0.9, (job.wait or 0.15) * 4) then   -- moze serwer jeszcze nie odpowiedzial
            job.next = now + 0.15
            return
        end
        job.since = nil
        local merging = next(job.trying)
        for id in pairs(job.trying) do job.stubborn[id] = true end
        if not merging then stop("stuck") return end
    elseif job.seen[sign] and next(job.lastTrying) then             -- ping-pong: dwa stosy zamieniaja sie miejscami bez laczenia
        for id in pairs(job.lastTrying) do job.stubborn[id] = true end
        wipe(job.seen)
        wipe(job.lastTrying)
    end
    job.sign, job.since, job.same, job.left, job.trying = sign, nil, 0, job.batch, {}
    if merge(slots) then
        job.seen[sign] = true
        job.lastTrying = job.trying
        job.next = now + job.wait
    else
        wipe(job.seen)
        wipe(job.lastTrying)
        if shelve(slots) or arrange(slots, job.compare, job.back) then
            job.next = now + job.wait
        else
            stop("ok")
        end
    end
end
runner:SetScript("OnUpdate", step)

-- o: key, read() -> lista { family, link, count, locked, ... } w kolejnosci pol, pick(pole), open() -> czy okno dziala,
--    batch: ruchow naraz, wait: przerwa, mode, back: wolne miejsca na poczatku, done(powod)
function ns.StartSort(o)
    if job then stop("stop") end
    if CursorHasItem() then ns.Print("najpierw odloz trzymany przedmiot.") return end
    job = o
    job.compare = comparer(o.mode)
    job.stubborn, job.trying, job.lastTrying, job.seen, job.same, job.since = {}, {}, {}, {}, 0, nil
    job.next, job.ends = 0, GetTime() + (o.limit or 60)
    for k in pairs(known) do known[k] = nil end                    -- swiezy stan pamieci na kazde sortowanie
    runner:Show()
    return true
end
