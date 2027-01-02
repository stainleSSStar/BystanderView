-- BystanderView - rangi potworow: elite (zloty smok), rare (srebrny), rare elite (srebrny ze zlotym skrzydlem), boss
--
-- Nameplate w 3.3.5a zdradza tylko elite i bossa. Rare rozpoznajemy po nazwie: najpierw z tego, co
-- gra powiedziala o jednostce (cel, kursor, focus), potem z listy Rares.lua (nazwy angielskie).
-- Poznane nazwy zostaja w ustawieniach, wiec dzialaja tez w klientach w innych jezykach.
local ADDON, ns = ...

local UnitClassification, UnitName, UnitIsPlayer, UnitExists = UnitClassification, UnitName, UnitIsPlayer, UnitExists

ns.RANKS = {
    elite = { name = "Elite", color = { 1, 0.8, 0.25 } },
    rare = { name = "Rare", color = { 0.8, 0.87, 1 } },
    rareelite = { name = "Rare elite", color = { 0.8, 0.87, 1 } },
    boss = { name = "Boss", color = { 1, 0.35, 0.2 } },
}
local KIND = { elite = "elite", rare = "rare", rareelite = "rareelite", worldboss = "boss" }
local learned

function ns.UnitRank(unit)
    return not UnitIsPlayer(unit) and KIND[UnitClassification(unit)] or nil
end

-- Zapamietuje tylko to, czego nameplate sam nie pokaze, i poprawki do listy.
local function learn(unit)
    if not UnitExists(unit) or UnitIsPlayer(unit) then return end
    if UnitPlayerControlled and UnitPlayerControlled(unit) then return end   -- oswojony pet nie jest potworem z listy
    local name, rank = UnitName(unit), ns.UnitRank(unit) or "normal"
    local unknown = rawget(_G, "UNKNOWNOBJECT")
    if not name or name == "Unknown" or unknown and name == unknown then return end
    if rank == "rare" or rank == "rareelite" or rank == "boss" or learned[name] or ns.rares[name] then
        learned[name] = rank ~= ns.rares[name] and rank or nil
    end
end

-- elite, skull: czy gra pokazuje te znaki na nameplacie. Czaszke ma tez potwor o 10 poziomow wyzszy.
function ns.PlateRank(name, elite, skull)
    local rank = learned[name] or ns.rares[name]
    if rank and rank ~= "normal" then return rank end
    if skull and elite and UnitLevel("player") >= MAX_PLAYER_LEVEL then return "boss" end
    if elite then return "elite" end
end

function ns.RankText(rank)
    local r = ns.RANKS[rank]
    if not r then return "" end
    return ("|cff%02x%02x%02x"):format(r.color[1] * 255, r.color[2] * 255, r.color[3] * 255) .. r.name .. "|r"
end

function ns.InitRanks()
    BystanderViewDB.ranks = BystanderViewDB.ranks or {}
    learned = BystanderViewDB.ranks
    ns.On("PLAYER_TARGET_CHANGED", function() learn("target") end)
    ns.On("PLAYER_FOCUS_CHANGED", function() learn("focus") end)
    ns.On("UPDATE_MOUSEOVER_UNIT", function() learn("mouseover") end)
end
