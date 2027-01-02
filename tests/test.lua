start
local ns = NS
assert(ns.db and #CHAT == 1, "powitanie") assert(#ns.styles == 387)

--== HUD: dane, uklad kazdego stylu, klikanie
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function near(a, b, m) if math.abs(a - b) > 0.6 then error((m or "") .. " oczekiwano ~" .. b .. ", jest " .. a, 2) end end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local cfg = ns.db.hud
eq(PlayerFrame.parent, ns.hidden) eq(TargetFrame.parent, ns.hidden) eq(CastingBarFrame.parent, ns.hidden)
local p, t = ns.sides.player, ns.sides.target
assert(p.health.shown and not t.health.shown) assert(not PROTECTED(ns.hud), "HUD nie moze byc chroniony")
UNITS.player.hp = 40 step(3) near(p.health.value * 100, 40) eq(plain(p.hp.text), "40  40%")
UNITS.target = { guid = "T1", name = "Wrog", class = "MAGE", player = true, hp = 12345, max = 24690, pw = 10, pmax = 100, level = 80, react = 2 }
fire("PLAYER_TARGET_CHANGED") step(0.1) assert(t.health.shown) near(t.health.value * 100, 50) eq(plain(t.name.text), "80 Wrog") eq(plain(t.hp.text), "12.3k  50%")
assert(ns.clicks.target.shown and ns.clicks.player.shown) eq(ns.clicks.target.attr.unit, "target")
near(t.health.r * 100, 41) UNITS.target.class = "WARRIOR" UNITS.target.player = nil step(0.1) near(t.health.r * 100, 90)
UNITS.target.level = -1 UNITS.target.kind = "worldboss" MARK = 8 step(0.1) eq(plain(t.name.text), "Boss Wrog") eq(t.raid.mark, 8)
UNITS.target.dead = true step(0.1) eq(t.hp.text, "Martwy") UNITS.target.dead = nil
ns.clicks.player.menu() ns.clicks.target.menu() ns.minis.tot.menu() eq(MENUS[1], "PlayerFrameDropDown") eq(MENUS[2], "TargetFrameDropDown") eq(#MENUS, 2)

-- kazdy styl: paski na ekranie, symetrycznie, w dobrej kolejnosci, pole klikniecia pod tekstem lub paskiem
for i, s in ipairs(ns.styles) do
    SlashCmdList.BYSTANDERVIEW("styl " .. i) step(0.1) eq(cfg.style, s.key)
    for _, name in ipairs({ "health", "power" }) do
        local a, b, c, d = RECT(p[name]) local e, f, g, h = RECT(t[name])
        near(a + g, 1365, s.key) near(c + e, 1365, s.key) near(b, f, s.key) near(d, h, s.key)
        assert(a >= 0 and b >= 0 and c <= 1365 and d <= 768, s.key)
        if s.kind ~= "side" then assert(c < 1365 / 2, s.key .. " zachodzi na srodek") end
    end
    -- zapelnienie: 0, polowa, calosc mieszcza sie w pasku
    for _, v in ipairs({ 0, 0.5, 1 }) do
        t.health:Value(v)
        if v == 0 then assert(not t.health.fill.shown) else
            local b, c = t.health, t.health.fill.tc
            local n = b.up and c[4] - c[3] or math.abs(c[2] - c[1])
            n = (n - b.inset) / (1 - 2 * b.inset) assert(math.abs(n - v) < 0.001, s.key .. n)
            -- wycinek tekstury i jego rozmiar musza sie zgadzac, inaczej obraz sie rozciaga
            local full = b.up and b.h + 2 * b.py or b.w + 2 * b.px near((b.up and b.fill.h or b.fill.w) / full * 100, (b.up and c[4] - c[3] or math.abs(c[2] - c[1])) * 100)
        end
    end
    local a, b, c, d = RECT(ns.clicks.target)
    local x, y = (function() local l, u, r, o = RECT(s.kind == "side" and t.hp or t.health) return (l + r) / 2, (u + o) / 2 end)()
    assert(x > a and x < c and y > b and y < d, s.key .. ": klikniecie obok celu")
end
SlashCmdList.BYSTANDERVIEW("styl 372") eq(cfg.style, "indmist") SlashCmdList.BYSTANDERVIEW("styl 387") eq(cfg.style, "orbprismpearl") SlashCmdList.BYSTANDERVIEW("styl 1")

-- skala i przesuniecie: pole klikniecia zostaje pod napisem
cfg.scale, ns.db.pos.hud = 1.3, { "CENTER", 60, 40 } ns.ApplyHud()
do local a, b, c, d = RECT(ns.clicks.target) local l, u, r, o = RECT(t.hp) assert((l + r) / 2 > a and (l + r) / 2 < c and u > b and o < d + 1) end
cfg.scale, ns.db.pos.hud = 1, nil ns.ApplyHud()

-- rzucanie: zwykle i kanalowane
CASTS.target = { name = "Kula ognia", from = NOW * 1000, to = NOW * 1000 + 2000 } step(1) near(t.cast.value * 100, 50, "rzucanie") assert(t.cast.shown) assert(t.castText.text:find("Kula ognia"))
CASTS.target = nil CHANNELS.player = { name = "Kanal", from = NOW * 1000, to = NOW * 1000 + 4000 } step(1) assert(not t.cast.shown) near(p.cast.value * 100, 75, "kanal") CHANNELS.player = nil
cfg.cast = false CASTS.player = { name = "X", from = 0, to = NOW * 2000 } ns.ApplyHud() step(0.1) assert(not p.cast.shown) eq(CastingBarFrame.parent, UIParent) cfg.cast = true CASTS.player = nil ns.ApplyHud()

-- aury celu: wlasne debuffy pierwsze
AURAS.targetHARMFUL = { { name = "Cudzy", who = "party1" }, { name = "Moj", who = "player", dur = 20, ends = NOW + 20, count = 3 } } AURAS.targetHELPFUL = { { name = "Buff" } }
fire("UNIT_AURA", "target") step(0.3) eq(t.auras[11].index, 2) eq(t.auras[11].count.text, "3") eq(t.auras[11].time.text, "19") eq(t.auras[12].index, 1) assert(t.auras[1].shown and not t.auras[2].shown and not t.auras[13].shown)

-- widocznosc
UNITS.target = nil UNITS.player.hp = 100 UNITS.player.pw = 100 fire("PLAYER_TARGET_CHANGED") step(3) near(ns.hud.alpha * 100, 35) assert(not t.health.shown and not t.auras[1].shown)
UNITS.player.combat = true step(3) near(ns.hud.alpha * 100, 100) UNITS.player.combat = nil

-- punkty kombinacji
eq(ns.points.count, 0) COMBO = 3 step(0.1) eq(ns.points.count, 5) assert(ns.points.pips[3].fill.shown and not ns.points.pips[4].fill.shown) COMBO = 0 step(0.1) assert(not ns.points.pips[1].shown)

-- male ramki
UNITS.focus = { guid = "F", name = "Fok", hp = 30, max = 60, react = 2 } step(0.2) assert(ns.minis.focus.shown and not ns.minis.pet.shown) eq(ns.minis.focus.hp.text, "50%") eq(ns.minis.focus.name.text, "Fok")
cfg.focus = false ns.ApplyHud() step(0.2) assert(not ns.minis.focus.shown)

-- walka: zmiana stylu i ruch celu nie wywoluja blokady, klikniecia przesuwaja sie po walce
combat(true) UNITS.target = { guid = "T2", name = "Nowy", hp = 1, max = 2, react = 2 } fire("PLAYER_TARGET_CHANGED") step(0.3) assert(ns.clicks.target.shown and t.health.shown)
local before = ns.clicks.target.w SlashCmdList.BYSTANDERVIEW("styl 16") step(0.3) eq(ns.clicks.target.w, before) combat(false) assert(ns.clicks.target.w ~= before)

-- pojazd: HUD gracza pokazuje pojazd
VEHICLE = true UNITS.vehicle = { guid = "V", name = "Czolg", hp = 5, max = 10, pw = 5, pmax = 10, ptype = 3 } step(3) near(p.health.value * 100, 50) VEHICLE = false

--== HUD: runy, totemy, szczescie peta
-- przed: CLASS = "DEATHKNIGHT" UNITS.player.class = CLASS
RUNEUSED[3] = NOW step(5)
assert(NS.points.count == 6) local pip = NS.points.pips[5] assert(math.abs(pip.value - 0.5) < 0.03, "runa plagi stoi piata") assert(NS.points.pips[1].value == 1)

--== HUD: totemy
-- przed: CLASS = "SHAMAN" UNITS.player.class = CLASS
TOTEMS[2] = { NOW, 60 } TOTEMS[4] = { NOW, 120 } step(6)
assert(NS.points.count == 2) assert(NS.points.pips[1].text.text == "54", NS.points.pips[1].text.text) assert(NS.points.pips[2].text.text == "1:54")
assert(MultiCastActionBarFrame.parent == NS.bars.totem and MultiCastActionBarFrame.placed)
ShowMultiCastActionBar() step(1)

--== /reload w walce: paski HUD-a od razu, reszta po walce
-- przed: UNITS.player.combat = true LOCK = true
assert(NS.sides.player.health.shown) assert(not NS.clicks.player and not NS.bars.main) step(1)
combat(false) step(1) assert(NS.clicks.player and NS.bars.main and NS.minis.pet) assert(ActionButton1.parent == NS.bars.main)

--== Nameplate'y
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function icons(p) local t = {} for _, f in ipairs(p.icons) do if f.shown then t[#t + 1] = f.icon.tex:match("(%d+)$") end end return table.concat(t, ",") end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local PLAYER, NPC, ENEMY = 0x400, 0x800, 0x40
local other = CreateFrame("Frame", nil, WorldFrame) other:CreateTexture() step(0.1) assert(not ns.plates[other], "obca ramka")
local a = newPlate("Mag", { hp = 30 }) step(0.1) local p = ns.plates[a] assert(p)
eq(a.health.alpha, 0) eq(a.nametext.alpha, 0) eq(a.threat.tex, nil) eq(p.pct.text, "30%") eq(plain(p.name.text), "80 Mag") eq(p.guid, nil)

-- gracz rozpoznany po nazwie z combat loga, klasa po GUID
PLAYERS.P1 = "MAGE"
log("SPELL_CAST_SUCCESS", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 45438, "Czar45438", 16) step(0.1) eq(p.guid, "P1") assert(math.abs(p.health.r - 0.41) < 0.01)
eq(icons(p), "", "cooldowny domyslnie wylaczone")
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 45438, "Czar45438", 16, "BUFF") step(0.1)
eq(icons(p), "45438") eq(p.icons[1].time.text, "9.9") assert(p.icons[1].bdb[3] == 1, "defensywne na niebiesko")
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 12472, "Czar12472", 16, "BUFF") step(0.1) eq(icons(p), "45438,12472") step(10) eq(icons(p), "12472")
log("SPELL_AURA_REMOVED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 12472, "Czar12472", 16, "BUFF") step(0.1) eq(icons(p), "")
-- cooldowny: dopiero gdy efekt minie
log("UNIT_DIED", nil, nil, 0, "P1", "Mag", PLAYER) -- nowa historia dla tego scenariusza
ns.db.plates.use = true
log("SPELL_CAST_SUCCESS", "P1", "Mag", PLAYER, "P1", "Mag", PLAYER, 45438, "Czar45438", 16) log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER, "P1", "Mag", PLAYER, 45438, "Czar45438", 16, "BUFF")
step(0.1) eq(icons(p), "45438") eq(p.icons[1].time.text, "9.9") step(11) eq(icons(p), "45438") eq(p.icons[1].time.text, "~4:48") ns.db.plates.use = false step(0.1) eq(icons(p), "")
-- kontrola gracza na graczu najwyzej 10 s, na potworze pelny czas; zwykly cudzy debuff nie jest pokazywany
log("SPELL_AURA_APPLIED", "P2", "Lock", PLAYER, "P1", "Mag", PLAYER, 118, "Czar118", 1, "DEBUFF") step(0.1) eq(p.icons[1].time.text, "9.9")
log("SPELL_AURA_APPLIED", "P2", "Lock", PLAYER, "P1", "Mag", PLAYER, 7777, "Czar7777", 1, "DEBUFF") step(0.1) eq(icons(p), "118") log("SPELL_AURA_BROKEN", "P2", "Lock", PLAYER, "P1", "Mag", PLAYER, 118, "Czar118", 1, "DEBUFF") step(0.1) eq(icons(p), "")
-- wlasny debuff: bez czasu, dopoki gra go nie poda; potem zapamietany
log("SPELL_AURA_APPLIED", "ME", "Ja", PLAYER, "P1", "Mag", PLAYER, 7777, "Czar7777", 1, "DEBUFF") step(0.1) eq(icons(p), "7777") eq(p.icons[1].time.text, "")
UNITS.target = { guid = "P1", name = "Mag", class = "MAGE", player = true, hp = 1, max = 1 }
AURAS.targetHARMFUL = { { name = "Czar7777", icon = "s7777", id = 7777, who = "player", dur = 18, ends = NOW + 12 } } fire("PLAYER_TARGET_CHANGED") step(0.1) eq(p.icons[1].time.text, "11")
AURAS.targetHARMFUL = nil fire("UNIT_AURA", "target") step(0.1) eq(icons(p), "") log("SPELL_AURA_APPLIED", "ME", "Ja", PLAYER, "P1", "Mag", PLAYER, 7777, "Czar7777", 1, "DEBUFF") step(0.1) eq(p.icons[1].time.text, "17")
log("SPELL_AURA_REMOVED", "P2", "Lock", PLAYER, "P1", "Mag", PLAYER, 7777, "Czar7777", 1, "DEBUFF") step(0.1) eq(icons(p), "7777", "cudzy debuff o tej samej nazwie")
log("UNIT_DIED", nil, nil, 0, "P1", "Mag", PLAYER) step(0.1) eq(icons(p), "")

-- cel: podswietlenie, warstwa, dokladny pasek rzucania
assert(p.target and p.health.mode == "glow") eq(p.health.halo.vc[3], 1) eq(p.strata, "LOW") eq(p.health.strata, "LOW") eq(p.health.halo.parent.strata, "LOW")
CASTS.target = { name = "Lodowy", from = NOW * 1000, to = NOW * 1000 + 2000, solid = 1 } step(1) assert(p.cast.shown and math.abs(p.cast.value - 0.5) < 0.05) eq(p.spellName.text, "Lodowy") CASTS.target = nil
UNITS.target = nil a.alpha = 1 fire("PLAYER_TARGET_CHANGED") step(0.1) assert(not p.target and p.health.mode == "shade" and not p.cast.shown) eq(p.health.halo.vc[1], 0) eq(p.health.halo.vc[4], 0.8) eq(p.strata, "BACKGROUND")

-- dwa potwory o tej samej nazwie: aura tylko nad tym, ktory zostal wskazany
local m1, m2 = newPlate("Ghul", { x = 100 }), newPlate("Ghul", { x = 200 }) step(0.1)
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER, "G1", "Ghul", NPC, 118, "Czar118", 1, "DEBUFF") step(0.1) eq(icons(ns.plates[m1]) .. icons(ns.plates[m2]), "")
UNITS.mouseover = { guid = "G1", name = "Ghul", hp = 1, max = 1 } AURAS.mouseoverHARMFUL = { { name = "Czar118", icon = "s118", id = 118 } } m2.light.shown = true fire("UPDATE_MOUSEOVER_UNIT") step(0.1)
eq(icons(ns.plates[m1]), "") eq(icons(ns.plates[m2]), "118") eq(ns.plates[m2].icons[1].time.text, "19", "gra nie podala czasu, zostaje wyliczony") m2.light.shown = false UNITS.mouseover = nil step(0.1) eq(icons(ns.plates[m2]), "118")
-- ten sam nameplate dla innego potwora zaczyna od zera
m2:Hide() m2:Show() step(0.1) eq(icons(ns.plates[m2]), "")
-- pojedynczy potwor bez najechania ani klikniecia dostaje aury z combat loga (od nas/grupy)
local PARTY_FLAG, OUTSIDER_FLAG = 0x2, 0x8
ns.db.plates.others = true
local solo = newPlate("Szkielet", { x = 300, hp = 80, max = 100 }) step(0.1)
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + PARTY_FLAG, "S1", "Szkielet", NPC, 172, "Czar172", 1, "DEBUFF") step(0.1)
eq(icons(ns.plates[solo]), "172")
-- obcy gracz walczacy obok z innym mobem o tej samej nazwie NIE przecieka na naszego moba (ani bez celu, ani jako cel)
local idle = newPlate("Wilk", { x = 400, hp = 100, max = 100 }) step(0.1)
log("SPELL_AURA_APPLIED", "STRANGER", "Obcy", PLAYER + OUTSIDER_FLAG, "W1", "Wilk", NPC, 172, "Czar172", 1, "DEBUFF")
log("SPELL_DAMAGE", "STRANGER", "Obcy", PLAYER + OUTSIDER_FLAG, "W1", "Wilk", NPC, 133, "Fireball", 4, 500)
step(0.1)
eq(icons(ns.plates[idle]), "", "obca walka nie moze pojawiac sie nad nietknietym mobem")
UNITS.target = { guid = "W2", name = "Wilk", hp = 100, max = 100 } fire("PLAYER_TARGET_CHANGED") step(0.2)
eq(icons(ns.plates[idle]), "", "celowany spokojny mob nie dostaje efektow z obcej walki")
UNITS.target = nil fire("PLAYER_TARGET_CHANGED") idle:Hide() step(0.1)
-- przejazd obok nowego nietknietego moba nie pokazuje starych efektow z wczesniejszej walki
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + PARTY_FLAG, "W3", "Wilk", NPC, 172, "Czar172", 1, "DEBUFF")
step(2)
local fresh = newPlate("Wilk", { x = 450, hp = 100, max = 100 }) step(0.1)
eq(icons(ns.plates[fresh]), "", "nowy spokojny mob nie dziedziczy starych aur")
fresh:Hide() step(0.1)
-- dwa identyczne moby: cel czlonka grupy dopasowany po HP dostaje UnitAura bez najechania gracza
PARTYSIZE = 1
m1.health.val = 65
UNITS.party1target = { guid = "G2", name = "Ghul", hp = 65, max = 100 }
AURAS.party1targetHARMFUL = { { name = "Czar172", icon = "s172", id = 172, who = "party1", dur = 18, ends = NOW + 18 } }
step(0.3)
eq(icons(ns.plates[m1]), "172") eq(icons(ns.plates[m2]), "")
-- AoE debuff od grupy na obu identycznych mobach pojawia sie bez najechania
UNITS.party1target = nil AURAS.party1targetHARMFUL = nil PARTYSIZE = 0 m1.health.val = 100 m1:Hide() m1:Show() step(0.1)
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + PARTY_FLAG, "GA1", "Ghul", NPC, 172, "Czar172", 1, "DEBUFF")
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + PARTY_FLAG, "GA2", "Ghul", NPC, 172, "Czar172", 1, "DEBUFF")
step(0.1)
eq(icons(ns.plates[m1]), "172") eq(icons(ns.plates[m2]), "172")
solo:Hide() ns.db.plates.others = false step(0.1)
-- boss po nazwie, pasek rzucania z combat loga, przerwanie
local b = newPlate("Lich", { boss = true, elite = true }) step(0.1) log("SPELL_CAST_START", "B1", "Lich", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(0.5)
local q = ns.plates[b] eq(q.guid, "B1") assert(q.cast.shown and math.abs(q.cast.value - 0.2) < 0.05) eq(plain(q.name.text), "?? Lich") log("SPELL_INTERRUPT", "ME", "Ja", PLAYER, "B1", "Lich", NPC, 1, "x", 1, 9001) step(0.1) assert(not q.cast.shown)
log("SPELL_CAST_START", "B1", "Lich", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(3) assert(not q.cast.shown)
-- zagrozenie i kolory nastawienia, sojusznik bez ikon
b.threat.shown = true b.threat.vc = { 1, 0, 0, 1 } step(0.1) assert(not q.claws.shown, "poza walka stara poswiata nie swieci") combat(true) step(0.1) assert(q.health.mode == "glow" and q.claws.shown) eq(q.health.haloSize, NS.db.attack.glowSize) eq(q.health.halo.vc[2], 0.14, "cien paska w kolorze poswiaty") NS.db.attack.glow = false step(0.1) assert(q.health.mode == "glow" and q.claws.shown) eq(q.health.halo.vc[2], 0.12) NS.db.attack.glow = true NS.db.attack.plates = false step(0.1) assert(q.health.mode == "glow" and not q.claws.shown) eq(q.health.halo.vc[2], 0) NS.db.attack.plates = true combat(false) b.threat.shown = false step(0.1)
local f = newPlate("Kolega", { color = { 0, 0, 1 } }) step(0.1) log("SPELL_AURA_APPLIED", "P3", "Kolega", PLAYER, "P3", "Kolega", PLAYER, 642, "Czar642", 1, "BUFF") step(0.1) eq(icons(ns.plates[f]), "") ns.db.plates.friendly = true step(0.1) eq(icons(ns.plates[f]), "642")
-- limit ikon, style, walka
for _, id in ipairs({ 871, 1719, 12292, 2565, 23920, 55694, 853, 408 }) do log("SPELL_AURA_APPLIED", "P3", "Kolega", PLAYER, "P3", "Kolega", PLAYER, id, "Czar" .. id, 1, "BUFF") end
combat(true) step(0.1) eq(#ns.plates[f].icons, 6) assert(icons(ns.plates[f]):find("^853,408,")) for _, s in ipairs(ns.styles) do if s.kind == "bar" then ns.db.plates.style = s.key ns.ApplyPlates() step(0.1) end end combat(false)
-- efekty: slad po stracie czeka i znika, puls przy malym zyciu, odblask tylko na celu, wylacznik gasi wszystko
ns.db.plates.style = "soft" ns.ApplyPlates() a.health.val = 90 step(0.1) a.health.val = 90 step(3) local bar = p.health assert(not bar.lights[1].shown)
a.health.val = 50 step(0.15) assert(bar.lights[1].shown and bar.ghost > 0.85) step(2) assert(not bar.lights[1].shown) eq(bar.ghost, 0.5) assert(not bar.lights[3].shown)
a.health.val = 10 local pulse, dark = 0, 0 for _ = 1, 40 do step(0.05) if bar.lights[3].shown then pulse = pulse + 1 else dark = dark + 1 end end assert(pulse > 25 and dark < 15, "puls") local lit = false for _ = 1, 100 do step(0.05) lit = lit or bar.lights[4].shown end assert(not lit, "odblask tylko na celu")
UNITS.target = { guid = "P1", name = "Mag", hp = 1, max = 1 } fire("PLAYER_TARGET_CHANGED") m1.alpha, m2.alpha, b.alpha, f.alpha = 0.5, 0.5, 0.5, 0.5 a.health.val = 80 for _ = 1, 100 do step(0.05) lit = lit or bar.lights[4].shown end assert(lit) assert(#bar.lights == 10)
CHANNELS.target = { name = "Kanal", from = NOW * 1000, to = NOW * 1000 + 3000 } for _ = 1, 40 do step(0.05) assert(not p.cast.lights[1].shown, "pasek rzucania bez sladu") end CHANNELS.target = nil
ns.db.plates.fx = false ns.ApplyPlates() step(0.1) for _, t in ipairs(bar.lights) do assert(not t.shown) end ns.db.plates.fx = true ns.ApplyPlates() UNITS.target = nil fire("PLAYER_TARGET_CHANGED")
a:Hide() a.health.val = 20 a:Show() step(0.1) assert(not bar.lights[1].shown, "nowa postac to nie strata zycia")
-- sprzatanie
step(400) local left = 0 for _ in pairs(ns.auras) do left = left + 1 end eq(left, 0)
fire("PLAYER_ENTERING_WORLD") step(0.1)

--== Aury nameplate: kategorie i filtry
local ns, t = NS, NS.db.plates
local function eq(a, b) assert(a == b, tostring(a) .. " ~= " .. tostring(b)) end
local a = newPlate("Mag")
UNITS.target = { guid = "E", name = "Mag", player = true, class = "MAGE", hp = 100, max = 100 }
UNITS.party1 = { guid = "A", name = "Sojusznik", player = true }
local function aura(id, who, dur) return { id = id, name = "Czar" .. id, icon = "s" .. id, who = who, dur = dur, ends = dur and NOW + dur } end
AURAS.targetHELPFUL = { aura(642, "target", 12), aura(1719, "target", 12), aura(9000, "target", 20), aura(21562, "target", 1800), aura(9002, "target"), aura(139, "target", 15) }
AURAS.targetHARMFUL = { aura(118, "party1", 7), aura(172, "party1", 18), aura(7777, "party1", 20), aura(8888, "player", 30) }
fire("PLAYER_TARGET_CHANGED") step(0.2)
local p = ns.plates[a]
local function shown(id) for _, f in ipairs(p.icons) do if f.shown and f.aura.id == id then return f end end end
assert(shown(118) and shown(642) and shown(1719) and shown(8888))
assert(not shown(172) and not shown(7777) and not shown(9000) and not shown(139))
t.others, t.support, t.hots, t.max, t.perRow = true, true, true, 40, 4 step(0.1)
assert(shown(172) and shown(7777) and shown(9000) and shown(139))
assert(not shown(21562) and not shown(9002), "dlugie i nieznane buffy ukryte")
eq(shown(118).aura.dur, 7) eq(shown(172).aura.sourceName, "Sojusznik")
assert(not shown(172).aura.estimated and shown(172).aura.kind == "dot")
eq(shown(139).aura.kind, "hot")
t.dots = false step(0.1) assert(not shown(172) and shown(7777))
t.debuffs = false step(0.1) assert(not shown(7777) and not shown(8888) and shown(118))
t.dots, t.debuffs = true, true
t.mine, t.others = false, false step(0.1) assert(not shown(172) and not shown(7777) and not shown(8888) and shown(118))
t.hideLongBuffs, t.hidePermanentBuffs = false, false step(0.1) assert(shown(21562) and shown(9002))
step(61) assert(shown(9002), "bezterminowy buff celu nie znika po TTL")
t.buffs = false step(0.1) assert(not shown(9002) and not shown(21562))
AURAS.targetHELPFUL = { aura(642, "target", 12), aura(1719, "target", 12) } fire("UNIT_AURA", "target") step(0.1)
assert(not shown(642) and not shown(1719), "glowny przelacznik buffow")
t.buffs, t.def, t.off = true, false, false step(0.1) assert(not shown(642) and not shown(1719))
AURAS.targetHARMFUL = { aura(118, "party1", 7) } fire("UNIT_AURA", "target") step(0.1) assert(shown(118))
t.cc = false step(0.1) assert(not shown(118))

--== Aury nameplate: wielu rzucajacych, stosy, pet i log walki
local ns, t = NS, NS.db.plates
local function eq(a, b) assert(a == b, tostring(a) .. " ~= " .. tostring(b)) end
local a = newPlate("Mag")
UNITS.target = { guid = "E", name = "Mag", player = true, class = "MAGE", hp = 100, max = 100 }
UNITS.party1 = { guid = "A", name = "Pierwszy", player = true }
UNITS.party2 = { guid = "B", name = "Drugi", player = true }
UNITS.pet = { guid = "PET", name = "Zwierzak", hp = 100, max = 100 }
UNITS.vehicle = { guid = "VEH", name = "Pojazd" }
local function aura(id, who, stacks) return { id = id, name = "Czar" .. id, icon = "s" .. id, who = who, count = stacks, dur = 18, ends = NOW + 18 } end
AURAS.targetHARMFUL = { aura(172, "player", 1), aura(172, "party1", 2), aura(172, "party2", 3), aura(7777, "party1"), aura(8888) }
AURAS.targetHELPFUL = { aura(7777, "party1") }
t.others, t.support, t.max = true, true, 40
fire("PLAYER_TARGET_CHANGED") step(0.2)
local p = ns.plates[a]
local function count(id, source, kind)
    local n, last = 0
    for _, f in ipairs(p.icons) do if f.shown and f.aura.id == id and (not source or f.aura.source == source) and (not kind or f.aura.kind == kind) then n, last = n + 1, f.aura end end
    return n, last
end
eq(count(172), 3) eq(count(7777), 2)
local _, dot = count(172, "A") local expiry = dot.ends
log("SPELL_AURA_APPLIED_DOSE", "A", "Pierwszy", 0x400, "E", "Mag", 0x400, 172, "Czar172", 1, "DEBUFF", 4) step(0.1)
eq(dot.stacks, 4) eq(dot.ends, expiry)
log("SPELL_AURA_REMOVED_DOSE", "A", "Pierwszy", 0x400, "E", "Mag", 0x400, 172, "Czar172", 1, "DEBUFF", 3) eq(dot.stacks, 3)
log("SPELL_AURA_REMOVED", "A", "Pierwszy", 0x400, "E", "Mag", 0x400, 172, "Czar172", 1, "DEBUFF") step(0.1)
eq(count(172), 2) eq(count(172, "ME"), 1) eq(count(172, "B"), 1)
log("SPELL_AURA_REMOVED", "A", "Pierwszy", 0x400, "E", "Mag", 0x400, 7777, "Czar7777", 1, "DEBUFF") step(0.1)
eq(count(7777), 1) eq(count(7777, "A", "buff"), 1)
t.others = false step(0.1) eq(count(8888), 0) eq(count(172), 1)
for _, source in ipairs({ "PET", "VEH" }) do log("SPELL_AURA_APPLIED", source, "Moj", 0x800, "E", "Mag", 0x400, 9999, "Czar9999", 1, "DEBUFF") end step(0.1) eq(count(9999), 2)
t.others = true
log("SPELL_AURA_APPLIED", "B", "Drugi", 0x400, "E", "Mag", 0x400, 99005, "Czar99005", 1, "DEBUFF")
log("SPELL_PERIODIC_DAMAGE", "B", "Drugi", 0x400, "E", "Mag", 0x400, 99005, "Czar99005", 1, 25)
log("SPELL_PERIODIC_DAMAGE", "B", "Drugi", 0x400, "E", "Mag", 0x400, 9006, "Czar9006", 1, 25) step(0.1)
eq(count(99005, "B", "dot"), 1) eq(count(9006), 0)
log("SPELL_AURA_APPLIED", "B", "Drugi", 0x400, "E", "Mag", 0x400, 9007, "Czar9007", 1, "BUFF")
log("SPELL_PERIODIC_HEAL", "B", "Drugi", 0x400, "E", "Mag", 0x400, 9007, "Czar9007", 1, 25) step(0.1)
eq(count(9007), 0) t.hots, t.hidePermanentBuffs = true, false step(0.1) eq(count(9007, "B", "hot"), 1)
-- pelny odczyt celu usuwa efekty, ktorych gra juz nie raportuje
AURAS.targetHELPFUL, AURAS.targetHARMFUL = {}, {} fire("UNIT_AURA", "target") step(0.1)
for _, f in ipairs(p.icons) do assert(not f.shown) end
log("SPELL_AURA_APPLIED", "A", "Pierwszy", 0x400, "E", "Mag", 0x400, 172, "Czar172", 1, "DEBUFF") step(0.1)
local _, learned = count(172) eq(learned.dur, 18) assert(learned.estimated)
log("UNIT_DIED", nil, nil, 0, "E", "Mag", 0x400) step(0.1) eq(count(172), 0)

--== Historia cooldownow i uklad ikon
local ns, t = NS, NS.db.plates
local function eq(a, b) assert(a == b, tostring(a) .. " ~= " .. tostring(b)) end
local a = newPlate("Mag") step(0.1)
t.use, t.max, t.perRow, t.cooldownMax = true, 2, 1, 2
local function cast(id) log("SPELL_CAST_SUCCESS", "E", "Mag", 0x400, "ME", "Ja", 0x400, id, "Czar" .. id, 1) end
cast(45438) step(0.1)
local p = ns.plates[a]
local function visible(kind) local r = {} for _, f in ipairs(p.icons) do if f.shown and (not kind or f.aura.kind == kind) then r[#r + 1] = f end end return r end
local cd = visible("use")[1] assert(cd.icon.grey and cd.time.text:sub(1, 1) == "~")
local expiry = cd.aura.ends step(2)
log("SPELL_AURA_APPLIED", "E", "Mag", 0x400, "E", "Mag", 0x400, 45438, "Czar45438", 1, "BUFF") step(0.1)
eq(#visible(), 1) assert(not visible()[1].icon.grey) eq(ns.auras.E["cd:Czar45438"].ends, expiry)
t.cooldownDuring = true step(0.1) eq(#visible(), 2)
assert(visible("use")[1].pts[1][5] > visible("def")[1].pts[1][5])
t.cooldownDuring = false
log("SPELL_AURA_REMOVED", "E", "Mag", 0x400, "E", "Mag", 0x400, 45438, "Czar45438", 1, "BUFF") step(0.1)
eq(#visible("use"), 1) eq(visible()[1].aura.ends, expiry)
-- debuffy na nameplate nie zabieraja oddzielnego limitu historii
for _, id in ipairs({ 118, 853, 408 }) do log("SPELL_AURA_APPLIED", "ME", "Ja", 0x400, "E", "Mag", 0x400, id, "Czar" .. id, 1, "DEBUFF") end
cast(1953) cast(1766) cast(9999) step(0.1)
eq(#visible(), 4) eq(#visible("use"), 2)
assert(visible()[2].pts[1][5] > visible()[1].pts[1][5])
assert(visible("use")[1].pts[1][5] > visible()[2].pts[1][5])
assert(not ns.auras.E["cd:Czar9999"] and not ns.auras.E["cd:Czar853"], "CC uzyte przez ciebie nie jest historia wroga")
t.cooldownRow = false step(0.1) eq(#visible(), 2) eq(#visible("use"), 0)
t.cooldownRow, t.perRow = true, 2 ns.ApplyPlates() step(0.1)
eq(visible()[1].pts[1][5], visible()[2].pts[1][5])
assert(visible()[1].pts[1][4] < visible()[2].pts[1][4])
-- cudzy buff na celu: cooldown nalezy do rzucajacego, nie odbiorcy
log("SPELL_AURA_APPLIED", "HEAL", "Kaplan", 0x400, "E", "Mag", 0x400, 33206, "Czar33206", 1, "BUFF")
assert(ns.auras.HEAL["cd:Czar33206"] and not ns.auras.E["cd:Czar33206"])
local old = ns.auras.HEAL["cd:Czar33206"].ends step(1)
log("SPELL_AURA_REFRESH", "HEAL", "Kaplan", 0x400, "E", "Mag", 0x400, 33206, "Czar33206", 1, "BUFF") eq(ns.auras.HEAL["cd:Czar33206"].ends, old)
step(400) eq(#visible(), 0)
cast(1953) step(0.1) eq(#visible("use"), 1)
fire("PLAYER_ENTERING_WORLD") step(0.1) eq(next(ns.auras), nil)

--== Opcje nowych aur i historii
local ns, t = NS, NS.db.plates
ns.OpenPage("plates")
local function press(label)
    for _, row in ipairs(ns.optionRows) do
        if row.shown and row.item.label == label then row.item.func() return end
    end
    error("brak opcji: " .. label)
end
press("Aury: zrodla, debuffy, DoT-y, buffy  (opcje)")
press("Pokaz wszystkie aury oprocz dlugich buffow")
for _, key in ipairs({ "cc", "mine", "others", "debuffs", "dots", "buffs", "def", "off", "support", "hots", "hideLongBuffs", "hidePermanentBuffs" }) do assert(t[key], key) end
assert(t.max == 24 and t.perRow == 8)
ns.OpenPage("plateauras") press("Wroc do nameplate'ow")
press("Historia: szare ikony i cooldowny  (opcje)")
press("Szare ikony z szacowanym cooldownem") assert(t.use)
ns.OpenPage("platecooldowns") press("Osobny rzad nad aktywnymi efektami") assert(not t.cooldownRow)
ns.OpenPage("platecooldowns")
for _, row in ipairs(ns.optionRows) do if row.shown and row.item.label == "Limit ikon historii w osobnym rzedzie" then row.item.set(100) assert(t.cooldownMax == 12) end end
ns.options:Hide()

--== Aury nameplate: focus i arena bez wybranego celu
local ns, t = NS, NS.db.plates
t.others, t.max = true, 40
local a, b = newPlate("Focus"), newPlate("Arena")
UNITS.focus = { guid = "F", name = "Focus", player = true, class = "MAGE", hp = 100, max = 100 }
UNITS.arena1 = { guid = "AR", name = "Arena", player = true, class = "PRIEST", hp = 100, max = 100 }
AURAS.focusHARMFUL = { { id = 172, name = "Czar172", icon = "s172", dur = 18, ends = NOW + 14 } }
AURAS.arena1HARMFUL = { { id = 118, name = "Czar118", icon = "s118", dur = 5, ends = NOW + 5 } }
fire("PLAYER_FOCUS_CHANGED") fire("UNIT_AURA", "arena1") step(0.2)
local p, q = ns.plates[a], ns.plates[b]
assert(p.guid == "F" and q.guid == "AR" and not UNITS.target)
assert(p.icons[1].shown and p.icons[1].aura.kind == "dot" and not p.icons[1].aura.mine)
assert(q.icons[1].shown and q.icons[1].aura.dur == 5 and not q.icons[1].aura.estimated)
AURAS.focusHARMFUL = {} fire("UNIT_AURA", "focus") step(0.1) assert(not p.icons[1].shown and q.icons[1].shown)
fire("PLAYER_ENTERING_WORLD") step(0.1) assert(q.icons[1].shown, "odczyt aur po zmianie swiata")

--== Paski akcji
-- przed: BINDS.ACTIONBUTTON1 = { "1", "F1" } BINDS.ACTIONBUTTON2 = { "2" } for i = 1, 24 do ACTIONS[i] = true end for i = 25, 144 do ACTIONS[i] = i % 3 == 0 end
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local db, bars = ns.db.bars, ns.bars
eq(MainMenuBar.parent, ns.hidden) eq(VehicleMenuBar.parent, ns.hidden) eq(ActionButton5.parent, bars.main) eq(bars.totem, nil)
eq(OVERRIDE["1"], "ActionButton1") eq(OVERRIDE.F1, "ActionButton1") eq(OVERRIDE["2"], "ActionButton2")
BINDS.ACTIONBUTTON2 = { "Q" } fire("UPDATE_BINDINGS") eq(OVERRIDE.Q, "ActionButton2") eq(OVERRIDE["2"], nil)
-- strony: postawy, przewijanie, pojazd; takze w walce
eq(ActionButton1.action, 1) eq(MultiBarBottomLeftButton3.action, 63) eq(MultiBarRightButton1.action, 25)
combat(true) BONUS = 2 step(0.1) eq(ActionButton1.action, 85) PAGE = 2 step(0.1) eq(ActionButton1.action, 13) PAGE = 1 BONUS = 5 step(0.1) eq(ActionButton12.action, 132) BONUS = 0 step(0.1) eq(ActionButton1.action, 1)
-- w walce zmiany czekaja
db.main.scale = 1.5 ns.ApplyBar("main") eq(bars.main.scale, 1) ns.SetUnlocked(true) eq(ns.unlocked, false) FORMS = 3 trusted(ShapeshiftBar_Update) VehicleMenuBar_MoveMicroButtons() eq(CharacterMicroButton.parent, bars.micro)
combat(false) eq(bars.main.scale, 1.5) db.main.scale = 1 ns.ApplyBar("main")
-- pierwszy import: wylaczone w grze paski znikaja
step(4) eq(db.right.show, "never") eq(db.side2.show, "never") eq(db.left.show, "always") assert(not bars.right.shown and bars.left.shown)
-- liczba, rzedy, odstepy
db.main.count, db.main.perRow, db.main.gap = 8, 4, 2 ns.ApplyBar("main") eq(bars.main.w, 4 * 36 + 6) eq(bars.main.h, 74) assert(ActionButton8.shown and not ActionButton9.shown) eq(ActionButton9.attr.statehidden, true)
do local l, b = RECT(ActionButton5) local x, _, _, y = RECT(bars.main) eq(l, x) eq(b, y - 38 - 36) end
db.main.count, db.main.perRow = 12, 12 ns.ApplyBar("main") assert(ActionButton9.shown) eq(ActionButton9.attr.statehidden, nil)
assert(not MultiBarBottomLeftButton1.shown and MultiBarBottomLeftButton3.shown) db.empty = true ns.ApplyBars() assert(MultiBarBottomLeftButton1.shown) db.empty = false ns.ApplyBars() assert(not MultiBarBottomLeftButton1.shown)
-- skroty, nazwy, zasieg
db.hotkeys, db.names = false, false ns.ApplyBars() assert(not ActionButton1HotKey.shown and not ActionButton1Name.shown) fire("UPDATE_BINDINGS") db.hotkeys, db.names = true, true ns.ApplyBars() assert(ActionButton1HotKey.shown and ActionButton1Name.shown)
RANGE[3] = 0 step(0.5) eq(ActionButton3Icon.vc[2], 0.2) ActionButton_UpdateUsable(ActionButton3) eq(ActionButton3Icon.vc[2], 0.2) RANGE[3] = 1 step(0.5) eq(ActionButton3Icon.vc[2], 1)
-- widocznosc: walka, najechanie
db.left.show = "combat" ns.ApplyBar("left") step(0.1) assert(not bars.left.shown) combat(true) step(0.1) assert(bars.left.shown) combat(false) step(0.1) assert(not bars.left.shown)
db.left.show = "hover" ns.ApplyBar("left") step(0.5) assert(bars.left.shown) eq(bars.left.alpha, 0) HOVER[bars.left] = true step(0.5) eq(bars.left.alpha, 1) HOVER[bars.left] = nil step(0.5) eq(bars.left.alpha, 0) db.left.show = "always" ns.ApplyBar("left") eq(bars.left.alpha, 1)
-- pasek peta tylko z petem, takze gdy pet zniknie w walce
step(0.1) assert(not bars.pet.shown) UNITS.pet = { guid = "PP", name = "Pet", hp = 1, max = 1 } combat(true) step(0.1) assert(bars.pet.shown) UNITS.pet = nil step(0.1) assert(not bars.pet.shown) combat(false)
-- pojazd
assert(not bars.vehicle.leave.shown) CANEXIT, VEHICLE, AIM = true, true, true combat(true) fire("UNIT_ENTERED_VEHICLE", "player") assert(bars.vehicle.leave.shown and bars.vehicle.up.shown) click(bars.vehicle.leave) eq(EXITED, true) CANEXIT, VEHICLE = false, false fire("UNIT_EXITED_VEHICLE", "player") assert(not bars.vehicle.leave.shown and not bars.vehicle.up.shown) combat(false)
-- doswiadczenie i reputacja
assert(not bars.xp.fill.shown) WATCHED = { "Kirin Tor", 6, 9000, 21000, 12000 } fire("UPDATE_FACTION") eq(bars.xp.fill.value, 0.25) assert(bars.xp.fill.shown) eq(bars.xp.tip[1], "Kirin Tor")
LEVEL, XP, REST = 70, { 250, 1000 }, 500 fire("PLAYER_XP_UPDATE") eq(bars.xp.fill.value, 0.25) eq(bars.xp.tip[2], "250 / 1000 (25%)") bars.xp.scripts.OnEnter(bars.xp) eq(TIPOWNER, "Doswiadczenie")
-- paski na ekranie i bez zachodzenia na siebie w ukladzie domyslnym
local seen = {}
for _, e in ipairs(ns.barList) do local bar = bars[e.key] if bar then local l, b, r, t = RECT(bar) assert(l >= 0 and b >= 0 and r <= 1365 and t <= 768, e.key)
    for k, o in pairs(seen) do assert(r <= o[1] + 0.01 or l >= o[3] - 0.01 or t <= o[2] + 0.01 or b >= o[4] - 0.01, e.key .. " zachodzi na " .. k) end seen[e.key] = { l, b, r, t } end end

--== Przesuwanie
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
step(4) local handles = {}
SlashCmdList.BYSTANDERVIEW("ruch") assert(ns.unlocked and BystanderViewMovePanel.shown)
for _, f in ipairs(FRAMES) do if f.e then handles[f.e.key] = f end end
for _, k in ipairs({ "hud", "points", "pet", "unit_pet", "unit_tot", "unit_focus", "main", "left", "micro", "bags", "xp", "vehicle" }) do assert(handles[k] and handles[k].shown, k) end
assert(ns.bars.right.shown, "ukryte paski tez mozna ustawic") step(0.2) assert(ns.sides.target.health.shown, "dane testowe")
for k, h in pairs(handles) do for o, i in pairs(handles) do if k ~= o and k ~= "chat" and o ~= "chat" and h.shown and i.shown then local a, b, c, d = RECT(h) local e, f, g, j = RECT(i) assert(c <= e + 2 or a >= g - 2 or d <= f + 2 or b >= j - 2, k .. " zachodzi na " .. o) end end end
-- przeciagniecie glownego paska w lewy gorny rog: zaczepia sie o ten rog
local h = handles.main local sx, sy = RECT(h) local bx, by = RECT(ns.bars.main) assert(math.abs(sx - bx) < 1 and math.abs(sy - by) < 1, "uchwyt lezy na pasku")
h.scripts.OnDragStart(h) h:ClearAllPoints() h:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 52, -33) step(0.1)
local pos = ns.db.pos.main eq(pos[1], "TOPLEFT") eq(pos[2], 50) eq(pos[3], -35) eq((RECT(ns.bars.main)), 50) h.scripts.OnDragStop(h) eq((RECT(h)), 50)
handles.hud.scripts.OnDragStart(handles.hud) handles.hud:ClearAllPoints() handles.hud:SetPoint("CENTER", UIParent, "CENTER", 100, 50) step(0.1) handles.hud.scripts.OnDragStop(handles.hud) eq(ns.db.pos.hud[1], "CENTER") eq(ns.db.pos.hud[2], 100)
h.scripts.OnMouseWheel(h, 1) eq(ns.db.bars.main.scale, 1.05) assert(math.abs(h.w - ns.bars.main.w * 1.05) < 0.1) local size = ns.db.hud.size handles.hud.scripts.OnMouseWheel(handles.hud, -1) eq(ns.db.hud.size, size - 10)
handles.main.scripts.OnClick(handles.main, "RightButton") assert(ns.options.shown) ns.options:Hide()
-- poczatek walki konczy tryb przesuwania
handles.pet.scripts.OnDragStart(handles.pet) combat(true) assert(not ns.unlocked and not handles.main.shown) step(0.2) assert(not ns.bars.right.shown) combat(false) step(0.2) assert(not ns.sides.target.health.shown)
SlashCmdList.BYSTANDERVIEW("reset") eq(next(ns.db.pos), nil) assert(select(2, RECT(ns.bars.main)) < 20)
SlashCmdList.BYSTANDERVIEW("test") step(0.2) assert(ns.sides.target.health.shown) SlashCmdList.BYSTANDERVIEW("test") step(0.2) assert(not ns.sides.target.health.shown)
SlashCmdList.BYSTANDERVIEW("pomoc")

--== Polozenie: czesci HUD-a, X i Y, panel
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function near(a, b, m) if math.abs(a - b) > 0.6 then error((m or "") .. " oczekiwano ~" .. b .. ", jest " .. a, 2) end end
step(4) local cfg, t, p = ns.db.hud, ns.sides.target, ns.sides.player
local panel = BystanderViewMovePanel
SlashCmdList.BYSTANDERVIEW("czesci") assert(ns.unlocked) step(0.2)
local handles = {} for _, f in ipairs(FRAMES) do if f.e then handles[f.e.key] = f end end
local function apart(m) for k, h in pairs(handles) do for o, i in pairs(handles) do if k ~= o and h.shown and i.shown then local a, b, c, d = RECT(h) local e, f, g, j = RECT(i) assert(c <= e + 0.1 or a >= g - 0.1 or d <= f + 0.1 or b >= j - 0.1, m .. ": " .. k .. " zachodzi na " .. o) end end end end
assert(handles["target.cast"].shown and handles["target.auras"].shown and not handles.main.shown and not handles.hud.shown and not handles["player.name"].shown)
for _, s in ipairs(ns.styles) do cfg.style = s.key ns.ApplyHud() ns.RefreshHandles() apart(s.key) end
-- kazda czesc w kazdym ukladzie idzie za mysza, a pozostale stoja
local spots = { health = "health", power = "power", cast = "cast", castText = "castText", name = "name", hp = "hp", pw = "pw" }
local function places() local r = {} for u, s in pairs(ns.sides) do for k in pairs(spots) do local x, y = s[k]:GetCenter() r[u .. "." .. k] = { x, y } end end return r end
local follows = { health = "hp", power = "pw", cast = "castText" }
ns.db.grid = false
for _, style in ipairs({ "arcgold", "ring", "gold", "orbgold" }) do for _, scale in ipairs({ 1, 1.5 }) do
    cfg.style, cfg.scale = style, scale ns.ApplyHud() ns.RefreshHandles()
    for key in pairs(places()) do
        local h, was = handles[key], places() local x, y = h:GetCenter()
        if h.shown then
            h.scripts.OnDragStart(h) h:ClearAllPoints() h:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x + 30, y - 45) step(0.05) h.scripts.OnDragStop(h)
            local rides = ns.StyleOf(style).kind ~= "side" and follows[key:match("%.(.+)")]
            for k, v in pairs(places()) do local on = k == key or rides and k == key:match("(.+)%.") .. "." .. rides near(v[1] - was[k][1], on and 30 or 0, style .. " " .. key .. " x " .. k) near(v[2] - was[k][2], on and -45 or 0, style .. " " .. key .. " y " .. k) end
            ns.ResetPosition(key) eq(ns.db.pos[key], nil)
        end
    end
end end
cfg.style, cfg.scale = "gold", 1 ns.ApplyHud()
-- cala strona zabiera ze soba wszystko, takze pole klikniecia
local was, cx = places(), ns.clicks.target:GetCenter() ns.Shift("target.side", 80, 10) for k, v in pairs(places()) do near(v[1] - was[k][1], k:find("target") and 80 or 0, k) end near((ns.clicks.target:GetCenter()) - cx, 80) ns.Shift("target.health", 7, 0) near((ns.clicks.target:GetCenter()) - cx, 87)
-- panel: wybor, przyciski, Shift, cofniecie, zmiana warstwy
click(handles["target.power"]) eq(panel.name.text, "Cel: moc") eq(panel.x.text, "X: 0") click(panel.right) SHIFT = true click(panel.up) SHIFT = false eq(panel.x.text, "X: 1") eq(panel.y.text, "Y: 10") eq(ns.db.pos["target.power"][3], 10) click(panel.back) eq(ns.db.pos["target.power"], nil)
click(panel.which) assert(handles.main.shown and handles["target.side"].shown and not handles["target.power"].shown and not panel.right.shown) click(handles.main) local left = RECT(ns.bars.main) click(panel.left) near((RECT(ns.bars.main)) - left, -1) near((RECT(handles.main)) - left, -1) click(panel.grid) eq(ns.db.grid, true)
click(panel.done) assert(not ns.unlocked and not handles.main.shown and not panel.shown)
-- opcje: X i Y od srodka ekranu, takze wpisane z klawiatury
local function find(text) for _ = 1, 9 do ns.options.scripts.OnMouseWheel(ns.options, 1) end for _ = 1, 9 do for _, r in ipairs(ns.optionRows) do if r.shown and r.item.label:find(text, 1, true) then return r end end ns.options.scripts.OnMouseWheel(ns.options, -1) end error("brak wiersza " .. text) end
SlashCmdList.BYSTANDERVIEW("reset") eq(next(ns.db.pos), nil)
for _, e in ipairs(ns.elements) do
    ns.OpenPage("place", e.key) local r = find("X  (") r.slider.scripts.OnMouseDown(r.slider, "RightButton") eq(POPUPS[#POPUPS], "BYSTANDERVIEW_NUMBER") StaticPopupDialogs.BYSTANDERVIEW_NUMBER.OnAccept({ editBox = { GetText = function() return "-120" end } }) near((ns.Where(e.key)), -120, e.key)
    r = find("Y  (") click(r.more) click(r.more) local _, y = ns.Where(e.key) click(r.less) near(select(2, ns.Where(e.key)), y - 1, e.key)
    local f = ns.bars[e.key] if f and e.key ~= "xp" then local l, b, rr = RECT(f) near((l + rr) / 2 - 1365 / 2, -120, e.key) end
end
find("Przywroc polozenie") click(find("Przywroc polozenie")) eq(next(ns.db.pos), nil)
-- walka: zmiana czeka na jej koniec i niczego nie blokuje
do local x = RECT(ns.clicks.target) local _, low = RECT(ns.bars.main) combat(true) ns.Shift("target.side", 50, 0) ns.Shift("main", 0, 50) near((RECT(ns.clicks.target)), x) combat(false) near((RECT(ns.clicks.target)), x + 50) local _, now = RECT(ns.bars.main) near(now, low + 50) end

--== Strzala celu, swiatla i nazwy gry
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local cfg = ns.db.hud local p, t = ns.sides.player, ns.sides.target
UNITS.target = { guid = "T1", name = "Wrog", hp = 50, max = 100, pw = 50, pmax = 100, level = 80, react = 2 } fire("PLAYER_TARGET_CHANGED")
for _, style in ipairs({ "arrow", "orbgold" }) do
    cfg.style, cfg.look.cast = style, "arrow" ns.ApplyHud() step(0.1) p.cast:Value(0.3) t.cast:Value(0.3)
    for _, b in ipairs({ t.cast.trim, t.cast.back, t.cast.over }) do eq(b.tc[1], 1) eq(b.tc[2], 0) end eq(p.cast.trim.tc[1], 0)
    -- oba rosna od lewej, tylko rysunek celu jest odbity
    eq(t.cast.fill.pts[1][1], "TOPLEFT") eq(t.cast.fill.pts[1][4], p.cast.fill.pts[1][4]) eq(t.cast.fill.w, p.cast.fill.w) eq(t.cast.fill.tc[1], 1) eq(t.cast.fill.tc[2], 1 - p.cast.fill.tc[2])
end
cfg.style = "arrow" ns.ApplyHud() eq(t.health.fill.pts[1][1], "TOPLEFT") eq(t.health.fill.pts[1][4], p.health.fill.pts[1][4]) eq(t.health.trim.tc[1], 1)
-- swiatla: na calym pasku albo tylko na wypelnieniu, gasna przy stylu bez nich
cfg.look.cast = "same" cfg.style = "mech" ns.ApplyHud() step(0.1) assert(p.health.lamps[1].shown and p.health.lamps[1].tex:find("mech_g") and p.health.lamps[1].blend == "ADD") eq(p.health.lamps[1].tc[2], 1)
do local a, b, c, d = RECT(p.health.lamps[1]) local e, f, g, h = RECT(p.health.trim) assert(math.abs(a - e) < 0.1 and math.abs(b - f) < 0.1 and math.abs(c - g) < 0.1 and math.abs(d - h) < 0.1, "swiatla nie leza na ramce") end
cfg.style = "saber" ns.ApplyHud() step(3) assert(math.abs(t.health.lamps[1].tc[2] - 0.5) < 0.05, t.health.lamps[1].tc[2]) cfg.look.shine = 0 step(0.1) assert(not t.health.lamps[1].shown) cfg.look.shine = 1
-- glitch: swiatla przeskakuja na chwile i wracaja na ramke, nigdy nie gasna, takze na pasku i na odbitej stronie
-- kule: kazda warstwa duzej nad kazda warstwa malej, napisy nad wszystkim; po innym stylu poziomy wracaja
do local function span(b) local lo, hi = b:GetFrameLevel(), b:GetFrameLevel() if b.mode == "shade" then lo = b.under:GetFrameLevel() eq(lo, hi - 1) else assert(b.under:GetFrameLevel() < hi) end if b.front then hi = math.max(hi, b.front:GetFrameLevel()) end return lo, hi end
    for _, key in ipairs({ "orbneon", "orbneonwing", "orbsliced", "orb", "sidevhs", "critical", "orbneonskull", "orbneon" }) do cfg.style = key cfg.look.halo = _ == 8 and "glow" or "style" ns.ApplyHud() step(0.1)
        for _, side in ipairs({ p, t }) do local lo, hi = span(side.health) local _, small = span(side.power) local orb = ns.StyleOf(key).kind == "orb"
            if orb then assert(lo > small, key) else eq(side.health:GetFrameLevel(), side.power:GetFrameLevel()) end
            assert(side.pw:GetParent():GetFrameLevel() > math.max(hi, small), key)
            if _ == 8 then eq(side.health.mode, "glow") end end
    end cfg.look.halo = "style"
end
for _, key in ipairs({ "critical", "sidevhs", "orbsliced", "frozen", "sidewaveform", "orbcracked" }) do cfg.style = key ns.ApplyHud() step(0.1)
    for _, side in ipairs({ p, t }) do local off, on = 0, 0 local lamp = side.health.lamps[1]
        for _ = 1, 108 do step(0.05) assert(lamp.shown and lamp.alpha > 0.7) local d = (RECT(lamp)) - (RECT(side.health.trim)) assert(math.abs(d) < 3) if math.abs(d) > 0.5 then off = off + 1 assert(side.health.lamps[2].shown) else on = on + 1 assert(not side.health.lamps[2].shown) end end
        assert(off > 4 and on > 80, key .. " " .. off .. " " .. on)
    end
end
cfg.style = "saber" ns.ApplyHud() step(0.1)
cfg.fx = false ns.ApplyHud() step(0.1) assert(t.health.lamps[1].shown and t.health.lamps[1].alpha == 0.75) cfg.fx = true cfg.style = "gold" ns.ApplyHud() step(0.1) assert(not t.health.lamps[1].shown and not t.health.lamp)
for _, s in ipairs(ns.styles) do cfg.style = s.key ns.ApplyHud() step(0.3) end
-- gra co chwile przywraca nazwe, poziom i reszte: maja zniknac w nastepnej klatce, nie tylko u celu
local a, b = newPlate("Wrog"), newPlate("Straznik", { alpha = 0.5 }) step(0.2)
for _, f in ipairs({ a, b }) do
    local q = ns.plates[f] for _, r in ipairs(q.blizzard) do r:SetAlpha(1) end q.oldName:Show() q.oldLevel:Show() q.oldName:SetWidth(100) step(0.05)
    for _, r in ipairs(q.blizzard) do eq(r.alpha, 0) end assert(not q.oldName.shown and not q.oldLevel.shown and q.oldName.w < 1) assert(q.name.text:find(q.label) and #q.label > 3)
end

--== Kto atakuje
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local ME, NPC, MATE = 0x511, 0xa48, 0x512
local list, cfg = ns.attackers, ns.db.attack
local function names() local t = {} for _, r in ipairs(list.rows) do if r.shown then t[#t + 1] = r.name.text end end return table.concat(t, ",") end
local function hit(guid, name, event, dst) log(event or "SWING_DAMAGE", guid, name, NPC, dst or "ME", "Ja", ME, 100) step(0.2) end
eq(names(), "") eq(list.head.text, "")
-- oryginalne punkty kombinacji Blizzarda sa ukryte (kulki HUD-a zostaja nietkniete)
eq(ComboFrame.parent, ns.hidden)
-- ciosy, czary i efekty w czasie z dziennika; sojusznicy, buffy i cudze ciosy sie nie licza
hit("G1", "Ghul") eq(names(), "Ghul") assert(list.head.text:find("1")) eq(list.rows[1].hp.text, "") hit("G2", "Wilk", "SPELL_MISSED") eq(names(), "Ghul,Wilk")
hit("G3", "Pajak", "SPELL_PERIODIC_DAMAGE") eq(names(), "Ghul,Wilk,Pajak")
hit("G4", "Orzel", "SWING_DAMAGE", "INNY") log("SPELL_DAMAGE", "P9", "Kolega", MATE, "ME", "Ja", ME, 1) log("SPELL_DAMAGE", "ME", "Ja", ME, "ME", "Ja", ME, 1) step(0.2) eq(names(), "Ghul,Wilk,Pajak")
-- debuff na tobie tez znaczy, ze potwor cie atakuje; buff nie
log("SPELL_AURA_APPLIED", "G7", "Czarownik", NPC, "ME", "Ja", ME, 7777, "Klatwa", 1, "DEBUFF") step(0.2) eq(names(), "Ghul,Wilk,Pajak,Czarownik")
log("SPELL_AURA_APPLIED", "G8", "Kaplan", NPC, "ME", "Ja", ME, 7778, "Blogoslawienstwo", 1, "BUFF") step(0.2) eq(names(), "Ghul,Wilk,Pajak,Czarownik")
-- smierc usuwa od razu
log("UNIT_DIED", nil, nil, 0, "G2", "Wilk", NPC) step(0.2) eq(names(), "Ghul,Pajak,Czarownik")
-- 6 s bez ciosu usuwa potwora, ale rzucany czar trzyma go na liscie, az czar dojdzie
step(4) eq(names(), "Ghul,Pajak,Czarownik") log("SPELL_CAST_START", "G1", "Ghul", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(3) eq(names(), "Ghul")
step(4) eq(names(), "")
-- cel: ramka HUD-a, znak przy nazwie, lista z zyciem
local t = ns.sides.target
UNITS.target = { guid = "B1", name = "Boss", hp = 30, max = 100, level = 80, react = 2, combat = true, whom = "player" } fire("PLAYER_TARGET_CHANGED") step(0.3)
assert(t.claws.shown and t.health.mode == "glow") eq(names(), "Boss") eq(list.rows[1].hp.text, "30%") eq(list.rows[1].bar.mode, "glow") assert(ns.minis.tot.health.mode == "glow", "cel celu to ja")
-- boss celuje w kogos innego, ale trafil cie czarem: zostaje na liscie az 6 s od ciosu
UNITS.party1 = { guid = "P1", name = "Mruk", class = "DRUID", player = true, hp = 5, max = 10, react = 5 } UNITS.target.whom = "party1" hit("B1", "Boss", "SPELL_DAMAGE") step(0.2) eq(names(), "Boss", "trafil cie, wiec jest na liscie")
step(6) eq(names(), "")
-- zagrozenie: gra mowi wprost, ze ten cel cie atakuje; znika, gdy zagrozenie spadnie
THREAT.target = 3 step(0.3) eq(names(), "Boss") assert(t.claws.shown and t.health.mode == "glow") THREAT.target = 1 step(0.7) eq(names(), "")
cfg.frames = false THREAT.target = 3 step(0.3) eq(names(), "Boss") assert(not t.claws.shown) cfg.frames = true THREAT = {}
-- martwy cel znika od razu
UNITS.target.whom = "player" UNITS.target.combat = true THREAT.target = 3 step(0.3) eq(names(), "Boss") assert(t.claws.shown)
UNITS.target.dead = true THREAT = {} step(0.2) eq(names(), "") assert(not t.claws.shown) UNITS.target = nil fire("PLAYER_TARGET_CHANGED")
-- cel druzyny: liczy sie, gdy gra podaje zagrozenie na graczu; po zniknieciu celu wygasa szybko
PARTYSIZE = 1 UNITS.party1target = { guid = "B2", name = "Lord", hp = 50, max = 100, react = 2, combat = true } THREAT.party1target = 3 step(0.3) eq(names(), "Lord") UNITS.party1target = nil THREAT = {} step(0.7) eq(names(), "") PARTYSIZE = 0
UNITS.focus = { guid = "P7", name = "Lotr", class = "ROGUE", player = true, hp = 50, max = 100, react = 2, whom = "player" } step(0.3) eq(names(), "Lotr") assert(math.abs(list.rows[1].bar.r - 1) < 0.01 and ns.minis.focus.health.mode == "glow") UNITS.focus = nil step(0.8)
-- nameplate: poswiata gry, znany guid, ta sama nazwa
local a, b = newPlate("Ghul", { x = -200 }), newPlate("Ghul", { x = 200 }) step(0.2) local pa, pb = ns.plates[a], ns.plates[b]
a.threat.shown = true a.threat.vc = { 1, 0, 0, 1 } step(0.1) assert(not pa.claws.shown, "poza walka czerwona poswiata nic nie znaczy")
combat(true) step(0.1) assert(pa.claws.shown and pa.health.mode == "glow" and not pb.claws.shown and pb.health.mode ~= "glow")
a.threat.vc = { 1, 0.5, 0.1, 1 } step(0.1) assert(not pa.claws.shown, "pomaranczowy: wysokie zagrozenie, jeszcze nie atakuje ciebie")
a.threat.vc = { 1, 1, 0.47, 1 } step(0.1) assert(not pa.claws.shown, "zolty: jeszcze nie atakuje") a.threat.shown = false step(0.1)
hit("G5", "Ghul") assert(not pa.claws.shown and not pb.claws.shown, "nie wiadomo, ktory z dwoch") hit("G6", "Ghul") assert(not pa.claws.shown and not pb.claws.shown, "bez GUID-u nie zgadujemy")
combat(false)
step(6) assert(not pa.claws.shown) UNITS.mouseover = { guid = "G5", name = "Ghul", hp = 1, max = 1, react = 2 } b.light.shown = true step(0.1) UNITS.mouseover = nil b.light.shown = false b.health.val = 40 hit("G5", "Ghul") assert(pb.claws.shown and not pa.claws.shown) step(0.1) eq(list.rows[1].hp.text, "40%", "zycie z nameplate'a")
log("SPELL_CAST_START", "G5", "Ghul", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(0.2) do local _, _, r = RECT(pb.claws) assert(pb.cast.shown and r <= (RECT(pb.spellBox)) + 4, "pazury na ikonie czaru") end
-- animacja: zamach przy ciosie, fala, a po wylaczeniu stala wielkosc
do local c, low, high = pb.claws, 99, 0 for _ = 1, 30 do step(0.05) low, high = math.min(low, c.w), math.max(high, c.w) end assert(low >= c.size and high > low * 1.08 and high < low * 1.25, low .. " " .. high) assert(c.ping.shown and c.ping.w > c.size)
    hit("G5", "Ghul") log("SWING_DAMAGE", "G5", "Ghul", NPC, "ME", "Ja", ME, 1) step(0.05) assert(c.w > c.size * 1.3, "cios") cfg.anim = false step(0.1) eq(c.w, c.size) assert(not c.ping.shown) cfg.anim = true step(0.05) end
-- poswiata: kolor, grubosc i sila z opcji, pulsowanie, pazury osobno, warstwa pod paskiem
do hit("G5", "Ghul") local h = pb.health local a = h.halo assert(h.mode == "glow") assert(h.under:GetFrameLevel() < h:GetFrameLevel(), "poswiata zaslania pasek")
    cfg.glowColor[1], cfg.glowColor[2], cfg.glowColor[3], cfg.glowSize, cfg.glowPower = 0.2, 0.9, 0.4, 10, 0.5 ns.ApplyAttack() step(0.05) eq(a.vc[2], 0.9) eq(h.haloSize, 10) assert(pb.name.tcol[2] > 0.9)
    local low, high = 9, 0 for _ = 1, 20 do step(0.05) if not pb.foe then hit("G5", "Ghul") end low, high = math.min(low, a.vc[4]), math.max(high, a.vc[4]) end assert(high <= 0.5 and low >= 0.3 and high > low + 0.1, low .. " " .. high) cfg.glowBeat = false step(0.05) eq(a.vc[4], 0.5)
    cfg.claws = false hit("G5", "Ghul") step(0.1) assert(h.mode == "glow" and not pb.claws.shown and not pb.claws.ping.shown) cfg.glow, cfg.claws = false, true step(0.1) assert(h.haloSize ~= 10 and pb.claws.shown) cfg.glow, cfg.glowBeat, cfg.glowPower, cfg.glowSize = true, true, 1, 8 ns.ApplyAttack() step(0.1) end
ns.db.plates.style = "pulsar" ns.ApplyPlates() step(0.1) hit("G5", "Ghul") step(0.1) assert(pb.health.style.trim) assert(pb.health.mode == "glow" and pb.health.halo.tex:find("pulsar_s"), "trim: poswiata stylu _s")
ns.db.plates.style = "soft" ns.ApplyPlates() step(0.1) hit("G5", "Ghul") step(0.1) assert(pb.health.mode == "glow" and pb.health.halo.tex:find("soft_s"), "zwykly pasek z poswiata konturu")
-- cel, ktory cie bije, tez ma poswiate ataku (wczesniej cel ja tracil)
ns.db.plates.style = "pulsar" ns.ApplyPlates() UNITS.target = { guid = "G5", name = "Ghul" } step(0.1) hit("G5", "Ghul") step(0.1) assert(pb.target and pb.health.mode == "glow" and pb.health.halo.tex:find("pulsar_s"), "cel z poswiata ataku") assert(math.abs(pb.health.halo.vc[1] - NS.db.attack.glowColor[1]) < 0.01 and math.abs(pb.health.halo.vc[2] - NS.db.attack.glowColor[2]) < 0.01, "kolor poswiaty na celu") UNITS.target = nil ns.db.plates.style = "soft" ns.ApplyPlates() step(0.1)
cfg.plates = false step(0.1) assert(pb.health.mode ~= "glow") assert(not pb.claws.shown and not pb.claws.ping.shown) cfg.plates = true step(6) assert(not pb.claws.shown and pb.health.mode ~= "glow")
local f = newPlate("Straznik", { color = { 0, 1, 0 } }) hit("G8", "Straznik") assert(not ns.plates[f].claws.shown, "sojusznik")
-- koniec walki czysci liste; limit wierszy, wylacznik, tryb przesuwania
for i = 1, 8 do log("SWING_DAMAGE", "M" .. i, "Mob" .. i, NPC, "ME", "Ja", ME, 1) end step(0.2) local n = 0 for i, r in ipairs(list.rows) do if r.shown then n = n + 1 local _, d, _, u = RECT(r) assert(d >= (select(2, RECT(list))) - 1 and u <= (select(4, RECT(list))) + 1, "wiersz poza lista") if i > 1 then assert(u <= (select(2, RECT(list.rows[i - 1])))) end end end eq(n, 5) assert(list.head.text:find("9")) fire("PLAYER_REGEN_ENABLED") step(0.2) eq(names(), "")
cfg.on = false ns.ApplyAttack() hit("G9", "Ghul") eq(names(), "") cfg.on = true ns.ApplyAttack() combat(true) hit("G9", "Ghul") eq(names(), "Ghul") combat(false)
ns.SetUnlocked(true) step(0.2) eq(names(), "Ghul,Lodowy olbrzym,Lotr") assert(list.rows[1].combo.shown and list.rows[1].combo.text.text == "Combo 3x") ns.SetUnlocked(false) step(0.2) eq(names(), "")
-- nameplate z czerwona poswiata zagrozenia sam dopisuje atakujacego, gdy dodatek zna jego GUID (bez ciosu w dzienniku)
local g = newPlate("Zwiadowca", { x = -150, hp = 50 }) step(0.1) local pg = ns.plates[g]
UNITS.mouseover = { guid = "GZ", name = "Zwiadowca", hp = 50, max = 100, react = 2 } g.light.shown = true step(0.1)
UNITS.mouseover = nil g.light.shown = false g.threat.shown = true g.threat.vc = { 1, 0, 0, 1 } step(0.2)
assert(not pg.claws.shown, "poza walka nameplate nie swieci jak atakujacy") assert(names() == "", "poza walka nie trafia na liste")
combat(true) step(0.2)
eq(names(), "Zwiadowca") eq(list.rows[1].hp.text, "50%") assert(pg.claws.shown)
g.threat.vc = { 1, 1, 0.47, 1 } step(0.8) eq(names(), "") assert(not pg.claws.shown)
-- znow czerwony nameplate znow dopisuje go do listy
g.threat.vc = { 1, 0, 0, 1 } step(0.2) eq(names(), "Zwiadowca")
combat(false)
-- napis "Combo Nx" jest na wierszu wroga (celu), ktorego punkty dotyczą, a nie nad lista
g.threat.shown = false step(0.2)
fire("PLAYER_REGEN_ENABLED") step(0.2) UNITS.target = nil fire("PLAYER_TARGET_CHANGED") COMBO = 0 step(0.1)
local function close(a, b, m) if math.abs(a - b) > 0.02 then error((m or "") .. " oczekiwano ~" .. b .. ", jest " .. a, 2) end end
log("SWING_DAMAGE", "K1", "Ghul", NPC, "ME", "Ja", ME, 100) log("SWING_DAMAGE", "K2", "Wilk", NPC, "ME", "Ja", ME, 100) step(0.2)
UNITS.target = { guid = "K1", name = "Ghul", hp = 50, max = 100, react = 2, combat = true, whom = "player" } fire("PLAYER_TARGET_CHANGED") step(0.2)
local row1, row2 = list.rows[1], list.rows[2]
assert(row1 and row2 and row1.who.name == "Ghul" and row1.who.target and not row2.who.target)
COMBO = 3 step(0.1) local cb = row1.combo
eq(cb.n, 3) eq(cb.text.text, "Combo 3x") eq(cb.shine.text, "Combo 3x") assert(cb.shown) assert(not row2.combo.shown, "tylko wiersz celu")
assert(ns.points.pips[1].shown and ns.points.count == 5, "kulki HUD-a zostaja")
do local _, b, _, t = RECT(row1) local _, tb, _, tt = RECT(cb.text) assert(tb >= b - 1 and tt <= t + 1, "napis poza wierszem wroga") eq(cb:GetParent():GetParent(), row1) end
-- wzrost: napis rosnie, blyszczy i swieci, potem wraca do swojej wielkosci i koloru
COMBO = 4 local high, flash, glow = 1, 0, 0
for _ = 1, 12 do step(0.05) high = math.max(high, cb.scale or 1) flash = math.max(flash, cb.shine.alpha or 0) glow = math.max(glow, cb.glow.alpha or 0) end
eq(cb.text.text, "Combo 4x") assert(high > 1.2, "skok w gore") assert(flash > 0.5, "przeblysk") assert(glow > 0.7, "poswiata")
close(cb.scale or 1, 1) close(cb.shine.alpha or 0, 0)
close(cb.text.tcol[1], 1) close(cb.text.tcol[2], 0.75) close(cb.text.tcol[3], 0.15)
-- piec punktow: czerwony kolor i szersza poswiata
COMBO = 5 step(0.1) eq(cb.text.text, "Combo 5x") step(0.5) close(cb.text.tcol[2], 0.2) close(cb.glow.vc[1], 1) assert(cb.gw > 40)
-- spadek: napis kurczy sie i zmienia, potem wraca
COMBO = 2 local low = 9 for _ = 1, 12 do step(0.05) low = math.min(low, cb.scale or 1) end eq(cb.text.text, "Combo 2x") assert(low < 0.95, "skok w dol")
close(cb.scale or 1, 1)
-- czcionka i obrys z ustawien HUD-u
ns.db.hud.look.face, ns.db.hud.look.outline = "friz", "thick" ns.ApplyAttack() eq(cb.text.face, "Fonts\\FRIZQT__.TTF") eq(cb.text.outline, "THICKOUTLINE")
ns.db.hud.look.face, ns.db.hud.look.outline = "arial", "thin" ns.ApplyAttack()
-- zmiana celu: napis przeskakuje na wiersz nowego celu, stary wiersz go traci
UNITS.target.guid, UNITS.target.name = "K2", "Wilk" fire("PLAYER_TARGET_CHANGED") step(0.3)
assert(row1.who.name == "Ghul" and row2.who.name == "Wilk" and row2.who.target)
assert(not cb.shown and row2.combo.shown and row2.combo.text.text == "Combo 2x", "napis na wierszu nowego celu")
-- bez celu na liscie napisu nie ma, mimo punktow
UNITS.target = nil fire("PLAYER_TARGET_CHANGED") COMBO = 3 step(0.3)
assert(not row1.combo.shown and not row2.combo.shown)
-- zero punktow gasi napis
UNITS.target = { guid = "K1", name = "Ghul", hp = 50, max = 100, react = 2, combat = true, whom = "player" } fire("PLAYER_TARGET_CHANGED") step(0.2)
COMBO = 3 step(0.1) assert(row1.combo.shown) COMBO = 0 step(0.1) assert(not row1.combo.shown) eq(row1.combo.n, 0)

--== Opcje: kazdy przelacznik na kazdej stronie
-- przed: BystanderViewDB = { profiles = { ["Inny - Icecrown"] = { hud = { style = "ring" } }, ["Ja - Icecrown"] = { plates = { style = "slant", width = 120, height = 11, look = { rankSize = 1.5 } }, chat = { time = "none" } } } }
local ns = NS
assert(ns.db.chat.time == "%H:%M" and ns.db.plates.look.rankSize == 1, "nowe ustawienia domyslne w starym profilu")
assert(ns.db.plates.style == "soft" and ns.db.plates.width == 130, "ustawienia z 1.0.0")
step(4)
local function sweep()
    for _, page in ipairs({ "place", "style", "platestyle", "sets", "hudlook", "platelook", "hud", "plates", "attack", "bars", "chat", "general" }) do
        ns.OpenPage(page) step(0.1)
        if page:find("style") then
            local used, n = {}, 0
            for _ = 0, 160 do
                for _, t in ipairs(ns.tiles) do if t.shown then click(t) step(0.05) assert(ns.db[page == "style" and "hud" or "plates"].style == t.style.key) if not used[t.style.key] then used[t.style.key] = true n = n + 1 end end end
                ns.options.scripts.OnMouseWheel(ns.options, -1)
            end
            assert(n == (page == "style" and 387 or 185), page .. n)
        end
        for scroll = 0, 12 do
            for i = 1, #ns.optionRows do
                local r = ns.optionRows[i]
                if r.shown and r.item.func and not r.item.label:find("Przesuwaj") and not r.item.label:find("wiecej") and not r.item.label:find("mysza albo") then
                    if r.less.shown then      -- zmiana moze skrocic liste i przesunac wiersze; wtedy to juz inny wiersz
                        local label = r.item.label
                        for _, b in ipairs({ r.less, r.more, r.more, r.less }) do if vis(r) and r.item.label == label then click(b) step(0.05) end end
                    else click(r) step(0.05) if vis(r) then if r.item.kind == "check" then click(r) else click(r, "RightButton") end end end
                    step(0.05)
                end
            end
            ns.options.scripts.OnMouseWheel(ns.options, -1)
        end
    end
end
sweep()
for _, e in ipairs(ns.barList) do if ns.bars[e.key] then ns.OpenPage("bars", e.key) for i = 1, #ns.optionRows do local r = ns.optionRows[i] if r.shown and r.less.shown and r.item.kind == "number" then for _ = 1, 40 do click(r.less) end for _ = 1, 40 do click(r.more) end step(0.1) end end end end
assert(RELOADS > 0) assert(#POPUPS > 0)
assert(ns.CopyProfile and BystanderViewDB.profiles["Ja - Icecrown"].hud.style == "ring") StaticPopupDialogs.BYSTANDERVIEW_RESET.OnAccept() assert(BystanderViewDB.profiles["Ja - Icecrown"] == nil)
click(BystanderViewMinimapButton) assert(not ns.options.shown) click(BystanderViewMinimapButton) assert(ns.options.shown) click(BystanderViewMinimapButton, "RightButton") assert(ns.unlocked) click(BystanderViewMinimapButton, "RightButton") assert(not ns.unlocked)

--== Wyglad: kolory, przejscia, ramki, czcionki, osobne style paskow
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function near(a, b, m) if math.abs(a - b) > 0.006 then error((m or "") .. " oczekiwano ~" .. b .. ", jest " .. a, 2) end end
local cfg = ns.db.hud local look = cfg.look
UNITS.target = { guid = "T1", name = "Wrog", hp = 50, max = 100, pw = 50, pmax = 100, level = 80, react = 2 } fire("PLAYER_TARGET_CHANGED") step(3)
local p, t = ns.sides.player, ns.sides.target
local function set(k, v) look[k] = v ns.ApplyHud() step(0.1) end
-- pasek celu zawsze ubywa w te sama strone co gracza (od lewej), tylko rysunek jest odbity
eq(t.health.fill.grad[1], "VERTICAL") near(t.health.fill.grad[2], 0.63) near(t.health.fill.grad[6], 0.9)
cfg.style = "gold" ns.ApplyHud() step(0.1) eq(t.health.fill.grad[1], "HORIZONTAL") near(t.health.fill.grad[2], 0.63) near(t.health.fill.grad[6], 0.9)
set("gradient", "light") near(t.health.fill.grad[2], 0.9) near(t.health.fill.grad[6], 0.93) set("gradient", "color") set("color2", { 0, 0, 1 }) set("blend", 1) near(t.health.fill.grad[5], 1) near(t.health.fill.grad[6], 0) near(t.health.fill.grad[8], 1)
set("gradient", "none") eq(t.health.fill.grad, nil) near(t.health.fill.vc[1], 0.9) set("sat", 0) near(t.health.fill.vc[1], t.health.fill.vc[2]) set("sat", 1) set("bright", 1.6) eq(t.health.fill.vc[1], 1) set("bright", 1)
look.colors.enemy[1] = 0.1 ns.ApplyHud() step(0.1) near(t.health.fill.vc[1], 0.1)
-- pusta czesc paska zaczyna sie tam, gdzie konczy sie wypelnienie albo slad
set("tone", 0.2) local c, f = t.health.tone.tc, t.health.fill.tc assert(t.health.tone.shown) near(c[1], f[2]) near(t.health.tone.alpha, 0.2)
UNITS.target.hp = 20 step(0.2) assert(t.health.lights[1].shown) near(t.health.tone.tc[1], t.health.lights[1].tc[2]) set("ghost", false) step(0.2) assert(not t.health.lights[1].shown and t.health.lit == nil)
set("tone", 0) assert(not t.health.tone.shown)
-- ramka: wlasna, wybrana, w kolorze paska; styl bez ramki jej nie zostawia
assert(t.health.trim.tex:find("gold_r")) eq(t.health.trim.grey, nil) set("frame", "tint") eq(t.health.trim.grey, 1) near(t.health.trim.vc[1], 0.55) set("trim", 0.5) set("frame", "bar") near(t.health.trim.vc[1], 0.1) near(t.health.trim.alpha, 0.5)
cfg.style = "soft" ns.ApplyHud() eq(t.health.trim.tex, nil)
-- poswiata w kolorze paska
set("halo", "glow") eq(t.health.mode, "aura") near(t.health.halo.vc[1], 0.1) set("halo", "shadow") eq(t.health.mode, "shade") cfg.style = "laser" ns.ApplyHud() eq(t.health.mode, "shade") set("halo", "style") eq(t.health.mode, "aura")
-- osobne style: pasujace do ukladu dzialaja, inne wracaja do glownego
cfg.style = "arc" look.power, look.cast = "arcgold", "gold" ns.ApplyHud() eq(t.power.style.key, "arcgold") eq(t.cast.style.key, "arc") cfg.style = "gold" ns.ApplyHud() eq(t.power.style.key, "gold") eq(t.cast.style.key, "gold")
cfg.style = "ring" look.power = "arc" ns.ApplyHud() eq(t.power.style.key, "ring") cfg.style = "orbgold" look.cast = "steel" ns.ApplyHud() eq(t.cast.style.key, "steel") look.cast = "arc" ns.ApplyHud() eq(t.cast.style.key, "soft")
-- czcionka, ksztalt punktow, odstep, male ramki
set("face", "friz") set("outline", "thick") eq(t.name.face, "Fonts\\FRIZQT__.TTF") eq(t.name.outline, "THICKOUTLINE") set("face", "nieznana") eq(t.name.face, "Fonts\\ARIALN.TTF")
set("pip", "pipstar") COMBO = 2 step(0.1) assert(ns.points.pips[1].fill.tex:find("pipstar_f")) COMBO = 0
cfg.style = "steel" ns.ApplyHud() eq(ns.minis.pet.health.style.key, "steel")
local _, _, _, top = RECT(t.power) set("space", 20) local _, _, _, low = RECT(t.power) near(top - low, 20)
-- nameplate: znacznik, powiekszenie, przygaszenie, nazwa na pasku, wartosc
local n = ns.db.plates.look
local a, b = newPlate("Wrog", { hp = 5000, max = 20000 }), newPlate("Inny", { alpha = 0.5 }) step(0.2)
local pa, pb = ns.plates[a], ns.plates[b] assert(pa.target and not pb.target and not pa.marks[1].shown)
n.mark, n.big, n.fade, n.markColor = "mark_gem", 1.2, 0.6, { 1, 0.5, 0 } ns.ApplyPlates() step(0.1) assert(pa.marks[1].shown and pa.marks[2].shown and not pb.marks[1].shown) near(pa.scale, 1.2) near(pb.scale, 1) near(pb.alpha, 0.6) near(pa.alpha, 1) eq(pa.health.halo.vc[2], 0.5)
do local l, _, r = RECT(pa) local m, _, k = RECT(pa.marks[1]) assert(k <= l) m, _, k = RECT(pa.marks[2]) assert(m >= r) local _, _, q = RECT(pa.spellBox) assert(q <= (RECT(pa.marks[1])) + 1, "ikona czaru zachodzi na znacznik") end
UNITS.target = nil fire("PLAYER_TARGET_CHANGED") step(0.2) assert(not pa.marks[1].shown) near(pa.scale, 1) near(pb.alpha, 1)
n.value = "value" ns.ApplyPlates() step(0.1) eq(pa.pct.text, "5000") n.value = "both" ns.ApplyPlates() step(0.1) eq(pa.pct.text, "5000  25%")
n.name = "inside" ns.ApplyPlates() assert(not pa.mist.shown and pa.name.shown) do local l, _, r = RECT(pa) local x = RECT(pa.name) assert(x > l and x < r) end n.name = "none" ns.ApplyPlates() assert(not pa.name.shown) n.name = "top" ns.ApplyPlates() assert(pa.name.shown and pa.mist.shown)
n.cast = "gold" ns.ApplyPlates() eq(pa.cast.style.key, "gold") eq(pa.health.style.key, "soft")

--== Zestawy i okno wygladu
-- przed: BystanderViewDB = { profiles = { ["Ja - Icecrown"] = { hud = { style = "nieistniejacy", look = { power = "brak", colors = { mana = { 0, 0, 0.5 } } } } } }, sets = { Stary = { hud = { style = "wing", look = { gloss = 0.3, dawne = 1, blend = "x" } } } } }
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local hud, plates = ns.db.hud, ns.db.plates
eq(hud.style, "arc") eq(hud.look.power, "same") eq(hud.look.colors.mana[3], 0.5) eq(hud.look.colors.rage[1], 1)
local function find(text) for _ = 1, 20 do ns.options.scripts.OnMouseWheel(ns.options, 1) end for _ = 1, 20 do for _, r in ipairs(ns.optionRows) do if r.shown and r.item.label:find(text, 1, true) then return r end end ns.options.scripts.OnMouseWheel(ns.options, -1) end error("brak wiersza " .. text) end
-- kazdy gotowy zestaw odwoluje sie do istniejacych stylow i ustawien
for _, t in ipairs(ns.themes) do for _, m in ipairs({ "hud", "plates" }) do
    assert(m == "hud" and ns.StyleOf(t[m].style) or ns.PlateStyle(t[m].style), t.name) for k in pairs(t[m].look or {}) do assert(ns.defaults[m].look[k] ~= nil, t.name .. " " .. k) end
    ns.UseSet(t, "both") step(0.1) eq(ns.db[m].style, t[m].style) for k, v in pairs(t[m].look or {}) do if type(v) ~= "table" then eq(ns.db[m].look[k], v, t.name .. " " .. k) end end
end end
assert(ns.defaults.hud.look.colors.combo[1] == 1 and ns.LOOK.color2[2] == 1, "zestaw nie moze zmieniac ustawien domyslnych")
-- zapis, zmiana, wczytanie, cofniecie; tylko wybrany modul
hud.style, hud.size, hud.look.gloss, plates.style = "katana", 300, 0.4, "bone" ns.ApplyHud() ns.ApplyPlates()
ns.OpenPage("chat") click(find("Strzalka w gore")) eq(ns.db.chat.recall, false) eq(ChatFrame1.editBox.altArrows, true) click(find("Strzalka w gore")) eq(ns.db.chat.recall, true) eq(ChatFrame1.editBox.altArrows, false)
ns.OpenPage("sets") click(find("Zapisz obecny")) eq(POPUPS[#POPUPS], "BYSTANDERVIEW_SAVE") StaticPopupDialogs.BYSTANDERVIEW_SAVE.OnAccept({ editBox = { GetText = function() return "  Moj |zestaw " end } })
assert(BystanderViewDB.sets["Moj zestaw"]) hud.look.gloss = 1 eq(BystanderViewDB.sets["Moj zestaw"].hud.look.gloss, 0.4)
click(find("Minimalizm")) eq(hud.style, "pixel") eq(hud.size, 230) eq(plates.style, "pixel") click(find("Cofnij")) eq(hud.style, "katana") eq(plates.style, "bone") assert(ns.undo == nil)
ns.OpenPage("sets") click(find("Wczytuj do")) click(find("Korona")) eq(hud.style, "arcgold") eq(plates.style, "bone") click(find("Wczytaj: Moj")) eq(hud.style, "katana") eq(hud.size, 300) eq(hud.look.gloss, 0.4)
click(find("Usun: Moj")) StaticPopupDialogs.BYSTANDERVIEW_DROP.OnAccept() eq(BystanderViewDB.sets["Moj zestaw"], nil) click(find("Wczytaj: Stary")) eq(hud.style, "wing") eq(hud.look.gloss, 0.3) eq(hud.look.dawne, nil) eq(hud.look.blend, 0.3) StaticPopupDialogs.BYSTANDERVIEW_SAVE.OnAccept({ editBox = { GetText = function() return " " end } })
-- suwak: poczatek, koniec, krok
ns.OpenPage("hudlook") local r = find("Nasycenie") local l, _, right = RECT(r.slider) CURSOR = right + 50 r.slider.scripts.OnMouseDown(r.slider) eq(hud.look.sat, 2) CURSOR = l + (right - l) * 0.26 step(0.1) assert(math.abs(hud.look.sat - 0.5) < 0.001) eq(r.value.text, "50%") r.slider.scripts.OnMouseUp(r.slider) CURSOR = 0 step(0.1) assert(hud.look.sat > 0.4)
-- probnik kolorow: wybor, anulowanie, prawy klik przywraca domyslny
local c = hud.look.colors.mana local before = c[1] r = find("Mana") click(r) assert(ColorPickerFrame.shown) eq(c[1], before) ColorPickerFrame:SetColorRGB(0.1, 0.9, 0.2) eq(hud.look.colors.mana[2], 0.9) ColorPickerFrame.cancelFunc() eq(hud.look.colors.mana[1], before) click(find("Mana"), "RightButton") eq(hud.look.colors.mana[2], 0.5)
click(find("Przywroc domyslny")) eq(hud.look.gloss, 1) eq(hud.style, "wing")
-- strona stylow: osobny styl mocy, ponowny klik, filtr
ns.OpenPage("style") click(ns.chips[2]) for _, t in ipairs(ns.tiles) do if t.shown then eq(t.style.kind, "side") end end click(ns.tiles[2]) eq(hud.look.power, ns.tiles[2].style.key) eq(hud.style, "wing") click(ns.tiles[2]) eq(hud.look.power, "same")
click(ns.chips[1]) for _ = 1, 3 do click(ns.filter) end local n = 0 for _, t in ipairs(ns.tiles) do if t.shown then n = n + 1 eq(t.style.kind, "orb") end end eq(n, 20)
for _, w in ipairs({ { 2, "gold" }, { 1, "steel" }, { 1, "cyber" }, { 1, "crimson" } }) do for _ = 1, w[1] do click(ns.filter) end for _, t in ipairs(ns.tiles) do if t.shown then eq(t.style.family, w[2]) end end end
-- podglad: wlasciwy dla strony, gasnie razem z oknem, miesci sie w panelu
local function fits(f) local a, b, c, d = RECT(f) local e, g, h, i = RECT(ns.options.preview) assert(a >= e - 1 and b >= g - 1 and c <= h + 1 and d <= i + 1, "podglad wystaje") end
for _, s in ipairs(ns.styles) do hud.style = s.key ns.ApplyHud() step(0.05) for _, u in pairs(ns.hudPreview.sides) do fits(u.health) fits(u.power) fits(u.cast) end end
assert(vis(ns.hudPreview)) ns.OpenPage("platelook") step(0.1) assert(not ns.hudPreview.shown and vis(ns.samples[1]) and vis(ns.samples[3])) plates.width, plates.scale = 220, 2 ns.ApplyPlates() step(0.1) for _, p in ipairs(ns.samples) do fits(p) end
ns.options.scripts.OnHide(ns.options) assert(ns.samples[1].shown, "po Alt+Z podglad zostaje") ns.options:Hide() assert(not ns.samples[1].shown) ns.ApplyPlates() step(1) assert(not ns.samples[1].shown)

--== Rangi: elite, rare, boss
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local look = ns.db.plates.look
local function rank(p) return p.dragon.shown and p.dragon.tex:match("rank_(%a+)") or nil end
local function add(name, o) local f = newPlate(name, o) step(0.1) return ns.plates[f] end
local mob, elite, rare, both, boss = add("Wilk"), add("Ogr", { elite = true }), add("Broken Tooth"), add("Dirkee", {}), add("Krol Lisz", { elite = true, boss = true })
eq(rank(mob), nil) eq(rank(elite), "elite") eq(rank(rare), "rare") eq(rank(boss), "boss") assert(ns.rares["Dirkee"] and rank(both) == ns.rares["Dirkee"])
-- rare elite: gra pokazuje znak elite, nazwa rozstrzyga
local name for k, v in pairs(ns.rares) do if v == "rareelite" then name = k break end end eq(rank(add(name, { elite = true })), "rareelite")
-- srebrna poswiata tylko przy rare, w trybie all takze przy elite
local function glow(p) return p.health.mode ~= nil and p.health.halo.vc end
eq(rare.health.halo.vc[3], 1) assert(elite.health.halo.vc[3] ~= 0.25) look.rankGlow = "all" ns.ApplyPlates() step(0.1) eq(elite.health.halo.vc[3], 0.25)
look.rankGlow = "none" ns.ApplyPlates() step(0.1) assert(rare.health.halo.vc[3] ~= 1 or rare.health.halo.vc[1] ~= 0.8) look.rankGlow = "rare"
-- nieznana nazwa: poznana na celu, zapamietana, dziala dalej bez celu; lista moze sie mylic
local new = add("Rzadki Potwor") eq(rank(new), nil) UNITS.target = { guid = "R1", name = "Rzadki Potwor", hp = 1, max = 1, react = 2, level = 80, kind = "rare" } fire("PLAYER_TARGET_CHANGED") step(0.2) eq(rank(new), "rare") eq(BystanderViewDB.ranks["Rzadki Potwor"], "rare")
assert(ns.sides.target.rank.shown and ns.sides.target.rank.tex:find("rank_rare$") and ns.sides.target.name.text:find("Rare")) ns.db.hud.rank = false step(0.1) assert(not ns.sides.target.rank.shown and not ns.sides.target.name.text:find("Rare")) ns.db.hud.rank = true
UNITS.target = { guid = "R2", name = "Broken Tooth", hp = 1, max = 1, react = 2, level = 80 } fire("PLAYER_TARGET_CHANGED") step(0.2) eq(rank(rare), nil) eq(rank(new), "rare") eq(BystanderViewDB.ranks["Broken Tooth"], "normal") assert(not ns.sides.target.rank.shown)
UNITS.target = { guid = "R3", name = "Ogr", hp = 1, max = 1, react = 2, level = 80, kind = "elite" } fire("PLAYER_TARGET_CHANGED") step(0.2) eq(BystanderViewDB.ranks.Ogr, nil) assert(ns.sides.target.name.text:find("80+", 1, true))
-- gracz o nazwie rzadkiego potwora
UNITS.mouseover = { guid = "PL", name = "Brack", player = true, class = "MAGE", hp = 1, max = 1, react = 2, level = 80, kind = "normal" } fire("UPDATE_MOUSEOVER_UNIT") eq(BystanderViewDB.ranks.Brack, nil) eq(rank(add("Brack")), nil) UNITS.mouseover = nil UNITS.target = nil fire("PLAYER_TARGET_CHANGED") step(0.1)
-- nizszy poziom gracza: czaszka z elite to jeszcze nie boss
LEVEL = 40 eq(ns.PlateRank("Ktos", true, true), "elite") eq(ns.PlateRank("Ktos", nil, true), nil) LEVEL = 80 eq(ns.PlateRank("Ktos", true, true), "boss")
-- napis, miejsce, brak; znak rajdowy i znacznik celu nie zachodza na smoka
look.rank = "text" ns.ApplyPlates() step(0.1) eq(rank(elite), nil) assert(elite.name.text:find("Elite|r Ogr")) look.rank = "both" ns.ApplyPlates() step(0.1) eq(rank(elite), "elite") assert(elite.name.text:find("Elite"))
look.rank, look.rankAt = "dragon", "name" ns.ApplyPlates() step(0.1) assert(not elite.name.text:find("Elite")) do local _, _, r = RECT(elite.dragon) local l, _, q = RECT(elite.name) assert(r <= (l + q) / 2 - elite.name:GetStringWidth() / 2) end
look.rankAt, look.mark = "right", "mark_gem" UNITS.target = { guid = "R3", name = "Ogr", hp = 1, max = 1, react = 2, level = 80, kind = "elite" } ns.ApplyPlates() step(0.3) assert(elite.target)
for _, w in ipairs({ 60, 130, 220 }) do for _, k in ipairs({ 0.5, 1, 2.5 }) do ns.db.plates.width, look.rankSize = w, k ns.ApplyPlates() step(0.1)
    local _, _, bar = RECT(elite) local _, _, mark = RECT(elite.marks[2]) local l, _, r = RECT(elite.dragon) local raid = RECT(elite.raid) assert(l >= bar - 1 and l >= mark - 1 and raid >= r - 1, w .. " " .. k) end end
look.rank = "none" ns.ApplyPlates() step(0.1) eq(rank(elite), nil) eq(rank(boss), nil)

--== Czat
-- przed: SAVED[1] = { 380, 150, "BOTTOMLEFT", 10, 60 } FCF_RestorePositionAndDimensions(ChatFrame1)
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local cfg, one = ns.db.chat, ChatFrame1 step(0.2)
-- bez zmian gracza okno zostaje tam, gdzie bylo; stare tekstury i przyciski znikaja
local l, b, r, t = RECT(one) eq(l, 10) eq(b, 60) eq(r, 390) eq(cfg.width, 380) eq(cfg.height, 150) assert(not ns.db.pos.chat and not cfg.sized) eq(ns.Where("chat"), 200 - 1365 / 2)
eq(ChatFrame1Background.tex, nil) eq(ChatFrame1TabSelectedLeft.tex, nil) eq(ChatFrame1Tab.leftHighlightTexture.tex, nil) eq(ChatFrame1EditBoxFocusMid.tex, nil) assert(not vis(ChatFrame1ButtonFrame) and not vis(FriendsMicroButton))
cfg.buttons = true ns.ApplyChat() assert(vis(ChatFrame1ButtonFrame) and FriendsMicroButton.parent == UIParent) cfg.buttons = false ns.ApplyChat()
-- ramka obejmuje tekst z odstepem, dziewiec pol sklada sie w calosc bez dziur
local s = ns.chat.skins[one] local a, d, c, e = RECT(s.panel.box) eq(a, l - 8) eq(d, b - 8) eq(c, r + 8) eq(e, t + 8)
for _, st in ipairs(ns.chatStyles) do for _, k in ipairs({ 0.5, 1, 2 }) do cfg.style, cfg.border = st.key, k ns.ApplyChat()
    for _, p in ipairs({ s.panel, s.tabPanel, s.editPanel }) do local q = p.layers._r local function R(i) return { RECT(q[i]) } end local x, m = R(1), R(5)
        assert(q[1].tex:find("chat_" .. st.key .. "_r")) eq(p.layers._g[1].tex ~= nil, st.glow or false)
        for _, v in ipairs({ { 2, 1, 1, 3 }, { 3, 1, 2, 3 }, { 5, 1, 4, 3 }, { 6, 1, 5, 3 }, { 1, 2, 4, 4 }, { 5, 2, 8, 4 }, { 6, 2, 9, 4 } }) do assert(math.abs(R(v[1])[v[2]] - R(v[3])[v[4]]) < 0.01, st.key .. v[1]) end
        assert(m[3] > m[1], "za maly panel") end end end cfg.style, cfg.border = "soft", 1 ns.ApplyChat()
assert(math.abs(s.panel.layers._b[1].alpha - 0.6) < 0.01) assert(ChatFrame1Tab.fs.tcol[3] < 0.5 and ChatFrame2Tab.fs.tcol[1] == 0.65)
-- zakladki nad ramka, pole pisania pod nia albo nad zakladkami
do local _, y = RECT(GENERAL_CHAT_DOCK) assert(y >= e) local _, _, _, top = RECT(one.editBox) assert(top <= d) cfg.edit = "top" ns.ApplyChat() local _, low = RECT(one.editBox) assert(low >= y + 26) cfg.edit = "bottom" ns.ApplyChat() end
-- strzalka w gore przywraca wpisy z historii gry, opcja oddaje zachowanie z gry (Alt+strzalka)
do local e = one.editBox e:AddHistoryLine("/g pierwsza") e:AddHistoryLine("/2 druga")
    ARROW(e, "UP") eq(e.text, "/2 druga") ARROW(e, "UP") eq(e.text, "/g pierwsza") ARROW(e, "DOWN") eq(e.text, "/2 druga")
    cfg.recall = false ns.ApplyChat() e:SetText("") ARROW(e, "UP") eq(e.text, "") ARROW(e, "UP", true) assert(e.text ~= "")
    cfg.recall = true ns.ApplyChat() for _, f in ipairs({ one, ChatFrame2, ChatFrame3 }) do eq(f.editBox.altArrows, false) end e:SetText("")
end
-- czcionka, rozmiar liter z menu gry, zdarzenia gry nie cofaja ustawien
cfg.font, cfg.face, cfg.outline = 18, "friz", "thick" ns.ApplyChat() for _, f in ipairs({ one, ChatFrame2, ChatFrame3, one.editBox, ChatFrame1EditBoxHeader }) do eq(f.font, 18) eq(f.face, "Fonts\\FRIZQT__.TTF") eq(f.outline, "THICKOUTLINE") end
one.font = 14 fire("UPDATE_CHAT_WINDOWS") step(0.1) eq(one.font, 18) FCF_SetChatWindowFontSize({ value = 12 }, one) eq(cfg.font, 12) FCF_SetChatWindowFontSize(nil, one, 16) step(0.1) eq(cfg.font, 12) eq(one.font, 12)
-- X, Y, rozmiar: lewy dolny rog stoi, gra nie przestawia okna, cofniecie wraca do polozenia z gry
ns.db.grid = false assert(ns.Shift("chat", 25, 40)) eq(one:GetLeft(), 35) eq(one:GetBottom(), 100) UIParent_ManageFramePositions() eq(one:GetLeft(), 35) FCF_RestorePositionAndDimensions(one) eq(one:GetLeft(), 35)
cfg.width = 500 ns.SizeChat() eq(one.w, 500) eq(one.h, 150) eq(one:GetLeft(), 35) assert(cfg.sized) FCF_RestorePositionAndDimensions(one) eq(one.w, 500)
SlashCmdList.BYSTANDERVIEW("ruch") local h for _, f in ipairs(FRAMES) do if f.e and f.e.key == "chat" then h = f end end assert(vis(h) and vis(h.grip)) for _, f in ipairs(FRAMES) do if f.e and f.e.key ~= "chat" then assert(not f.grip) end end
CURSOR = 100 h.grip.scripts.OnMouseDown(h.grip) CURSOR = 160 step(0.1) h.grip.scripts.OnMouseUp(h.grip) CURSOR = 5 eq(one.w, 560) eq(one:GetLeft(), 35) h.scripts.OnMouseWheel(h, -1) eq(one.w, 540) eq(h.w, 540)
click(h, "RightButton") eq(BystanderViewOptions.shown, true) SlashCmdList.BYSTANDERVIEW("ruch") ns.ResetPosition("chat") eq(one:GetLeft(), 10) eq(one:GetBottom(), 60) eq(one.w, 540)
-- gracz przeciagnal okno sposobem z gry
one:ClearAllPoints() one:SetPoint("BOTTOMLEFT", 300, 200) one.w = 420 FCF_SavePositionAndDimensions(one) eq(cfg.width, 420) assert(math.abs(one:GetLeft() - 300) < 1) assert(ns.db.pos.chat)
-- wiadomosci; godzina jest domyslnie
local function say(text, frame) (frame or one):AddMessage(text, 1, 0.5, 0.2, 7) return (frame or one).last end
eq(cfg.time, "%H:%M") eq(say("a"), "|cff80808012:34|r a") cfg.time = "none"
eq(say("|Hchannel:channel:2|h[2. Handel - Miasto]|h |Hplayer:Ktos|h[Ktos]|h: hej"), "|Hchannel:channel:2|h[2]|h |Hplayer:Ktos|h[Ktos]|h: hej") eq(one.args[4], 7) eq(say("|Hchannel:raid|h[Raid Leader]|h x"), "|Hchannel:raid|h[RL]|h x")
eq(say("|Hchannel:Guild|h[\197\129owcy]|h x"), "|Hchannel:Guild|h[\197\129]|h x") eq(say("wejdz na https://a.pl/x?y=1%20z, ok"), "wejdz na |cff66ccff|Hbvurl:https://a.pl/x?y=1%20z|h[https://a.pl/x?y=1%20z]|h|r, ok")
eq(say("bez adresu: 1.5 www. |cffffffff|Hitem:1|h[Miecz]|h|r"), "bez adresu: 1.5 www. |cffffffff|Hitem:1|h[Miecz]|h|r") eq(say(nil), nil)
cfg.time = "%H:%M" eq(say("a"), "|cff80808012:34|r a") cfg.time, cfg.short, cfg.links = "none", false, false eq(say("|Hchannel:raid|h[Raid]|h www.x.pl"), "|Hchannel:raid|h[Raid]|h www.x.pl") cfg.short, cfg.links = true, true eq(say("[Combat] www.x.pl", ChatFrame2), "[Combat] www.x.pl")
-- klik w adres, zwykly link, kopiowanie, przewijanie
one.scripts.OnHyperlinkClick(one, "bvurl:www.x.pl", "t", "LeftButton") eq(FOCUS.text, "www.x.pl") assert(BystanderViewChatCopy.shown and FOCUS.lit) one.scripts.OnHyperlinkClick(one, "item:5", "t", "LeftButton") eq(LINKS[1], "item:5")
SlashCmdList.BYSTANDERVIEW("kopiuj") step(0.2) assert(FOCUS.text:find("[2] [Ktos]: hej", 1, true) and FOCUS.text:find("[Miecz]", 1, true) and not FOCUS.text:find("|", 1, true)) for i = 1, 400 do say("w" .. i) end eq(#ns.chat.history[one], 300) click(select(1, BystanderViewChatCopy).done) assert(not BystanderViewChatCopy.shown)
HOVER[one] = true step(0.3) assert(vis(s.copy) and not s.down.shown) HOVER[one] = nil HOVER[s.copy] = true step(0.3) assert(vis(s.copy), "przycisk Kopiuj zostaje pod kursorem") HOVER[s.copy] = nil HOVER[one] = true one.scripts.OnMouseWheel(one, 1) step(0.3) assert(vis(s.down)) click(s.down) step(0.3) assert(not s.down.shown) SHIFT = true one.scripts.OnMouseWheel(one, 1) eq(one.at, 99) one.scripts.OnMouseWheel(one, -1) SHIFT = false eq(one.at, 0) HOVER[one] = nil step(0.3) assert(not s.copy.shown)
-- kolory klas nadpisane i przywrocone
eq(ChatTypeInfo.SAY.colorNameByClass, true) cfg.classes = false ns.ApplyChat() eq(ChatTypeInfo.SAY.colorNameByClass, false) eq(ChatTypeInfo.GUILD.colorNameByClass, true)
-- okno szeptu dostaje wyglad, zostaje przy swoim kolorze; odczepione okno ma wlasna ramke
local w = FCF_OpenTemporaryWindow() step(0.1) assert(ns.chat.skins[w]) eq(w.editBox.altArrows, false) eq(w.font, cfg.font) eq(ChatFrame4Tab.fs.tcol[2], 0.5) say("x", w) eq(#ns.chat.history[w], 1)
FCF_UnDockFrame(ChatFrame2) ChatFrame2:ClearAllPoints() ChatFrame2:SetPoint("BOTTOMLEFT", 700, 300) ChatFrame2:Show() step(0.1) eq((RECT(ns.chat.skins[ChatFrame2].panel.box)), 692) eq(select(4, RECT(ns.chat.skins[ChatFrame2].panel.box)), 300 + 120 + 8 + 24) assert(select(2, RECT(ChatFrame2Tab)) >= 300 + 120 + 8)
-- walka niczego nie blokuje, strona stylow i podglad, zestaw i cofniecie
combat(true) cfg.style = "gold" ns.ApplyChat() UIParent_ManageFramePositions() ns.Shift("chat", 5, 5) combat(false)
ns.OpenPage("chatstyle") step(0.1) assert(vis(ns.chatPreview)) eq(ns.chatPreview.lines[3].text:sub(1, 8), "|cffaaaa") cfg.time = "%H:%M" ns.ShowChatPreview() eq(ns.chatPreview.lines[3].text:sub(1, 18), "|cff80808012:34|r ") local n = 0 for _ = 0, 15 do for _, x in ipairs(ns.tiles) do if x.shown then click(x) n = n + 1 eq(cfg.style, x.style.key) assert(vis(x.chat) and not x.bars[1].shown) end end ns.options.scripts.OnMouseWheel(ns.options, -1) end assert(n >= 57) ns.OpenPage("style") assert(not ns.tiles[1].chat.shown and ns.tiles[1].bars[1].shown and not ns.chatPreview.shown)
local own, pos = cfg.style, ns.db.pos.chat ns.UseSet(ns.themes[2], "both") eq(cfg.style, "gold") eq(cfg.font, 12) eq(ns.db.pos.chat, pos) cfg.accent[1] = 0.1 eq(ns.themes[2].chat.accent[1], 1) ns.Undo() eq(cfg.style, own) ns.UseSet(ns.themes[3], "hud") eq(cfg.style, own) ns.UseSet(ns.themes[3], "chat") eq(cfg.style, "ice") eq(ns.db.plates.style, "soft") ns.UseSet({ hud = { style = "arc" } }, "both") eq(cfg.style, "ice") ns.options:Hide() assert(not ns.chatPreview.shown)
for _, x in ipairs(ns.themes) do assert(ns.ChatStyle(x.chat.style), x.name) end

--== Czat: inny dodatek juz go ubiera
-- przed: ADDONS.Chatter = 1
local ns = NS assert(not ns.chat and ChatFrame1Background.tex) ns.OpenPage("chat") step(0.1) assert(ns.optionRows[1].item.label:find("Chatter")) ns.OpenPage("chatstyle") step(0.1)

--== Wylaczone moduly
-- przed: BystanderViewDB = { profiles = { ["Ja - Icecrown"] = { hud = { on = false }, plates = { on = false }, bars = { on = false }, chat = { on = false }, loot = { on = false }, bags = { on = false } } } }
local ns = NS
assert(not ns.hud and not ns.plates and not ns.bars.main and not ns.chat and not ns.loot and not ns.bags and ChatFrame1Background.tex) assert(PlayerFrame.parent == UIParent and MainMenuBar.parent == UIParent) assert(#CHAT == 0)
newPlate("X") step(1) for _, page in ipairs({ "place", "sets", "style", "platestyle", "hudlook", "platelook", "hud", "plates", "bars", "chatstyle", "chat", "loot", "bags", "general" }) do ns.OpenPage(page) step(0.1) end
SlashCmdList.BYSTANDERVIEW("styl 2") SlashCmdList.BYSTANDERVIEW("ruch") SlashCmdList.BYSTANDERVIEW("test") SlashCmdList.BYSTANDERVIEW("reset")

--== Ikony rzemiosla
-- przed: RUNE = "Interface\\Icons\\Spell_Shadow_SealOfKings" NAMES[27033] = "Heavy Netherweave Bandage" NAMES[45544] = "First Aid" NAMES[746] = "First Aid" RANKS = { [746] = "Rank 1", [45544] = "Rank 15" } OWNICON = { [27033] = RUNE, [45544] = "heal", [746] = "heal" }
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local function I(n) return "Interface\\Icons\\" .. n end
-- robienie bandaza: przedmiot zamiast runy, takze na nameplacie celu i z dziennika walki
CASTS.player = { name = "Heavy Netherweave Bandage", icon = RUNE, craft = 1, from = NOW * 1000, to = NOW * 1000 + 5000 } step(0.1) eq(ns.sides.player.castIcon.tex, I("INV_Misc_Bandage_Netherweave_Heavy"))
CASTS.player.craft = nil step(0.1) eq(ns.sides.player.castIcon.tex, I("INV_Misc_Bandage_Netherweave_Heavy")) CASTS.player = nil
-- uzywanie bandaza: ranga rozstrzyga
CHANNELS.player = { name = "First Aid", rank = "Rank 1", icon = "heal", from = NOW * 1000, to = NOW * 1000 + 8000 } step(0.1) eq(ns.sides.player.castIcon.tex, I("INV_Misc_Bandage_15")) CHANNELS.player.rank = "Rank 15" step(0.1) eq(ns.sides.player.castIcon.tex, I("INV_Misc_Bandage_Frostweave_Heavy")) CHANNELS.player = nil
-- inny czar o tej samej nazwie i zwykle czary zostaja przy swojej ikonie
eq(ns.SpellIcon("inna", nil, "Heavy Netherweave Bandage"), "inna") eq(ns.SpellIcon("kula", 133, "Fireball", "Rank 1"), "kula") eq(ns.SpellIcon("x", 42292), I("INV_Jewelry_TrinketPVP_01"))
newPlate("Krawiec") step(0.1) for _, p in pairs(ns.plates) do p.guid = "K1" end log("SPELL_CAST_START", "K1", "Krawiec", 0x400, nil, nil, 0, 9001, "Czar9001", 1) step(0.2)

--== Loot: losowanie
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local cfg, rolls, rows = ns.db.loot, ns.loot.rolls, ns.loot.rows
local function start(id, name, q, o) o = o or {} o.name, o.q, o.link = name, q, link(id, name, q, o.suffix) if o.need == nil then o.need = 1 end if o.greed == nil then o.greed = 1 end ROLLS[id] = o fire("START_LOOT_ROLL", id, 60000) return o.link end
local function stop(id) ROLLS[id] = nil fire("CANCEL_LOOT_ROLL", id) step(0.1) end
local function say(t) fire("CHAT_MSG_LOOT", t) step(0.1) end
local function B(row, id) for _, b in ipairs(row.buttons) do if b.kind.id == id then return b end end end
UNITS.party1 = { guid = "P1", name = "Mruk", class = "DRUID", player = true }
INFO[1] = { "Zbroja", "l", 4, 264, 80, "Armor", "Plate", 1, "INVTYPE_CHEST" }
-- kazdy przedmiot ma wiersz, ikone, nazwe i kolor rzadkosci; ramka gry sie nie pokazuje
local a, b, c = start(1, "Zbroja", 4, { bop = 1, count = 1 }), start(2, "Miecz", 3, { need = false }), start(3, "Material", 2, { count = 5, de = 1 }) step(0.1)
eq(STARTED, 0) eq(#rolls, 3) for i, q in ipairs({ 4, 3, 2 }) do local f, col = rows[i], ITEM_QUALITY_COLORS[q] assert(vis(f)) eq(f.label.tcol[1], col.r) eq(f.edge.vc[2], col.g) eq(f.panel.layers._r[1].vc[3], col.b) eq(f.bar.grad[8], col.b) eq(f.icon.tex, "i" .. i) end
eq(rows[1].label.text, "Zbroja") eq(rows[1].info.text, "|cffff6060BoP|r  264  Plate  Chest") eq(rows[3].count.text, "5") eq(rows[1].count.text, "") eq(rows[1].time.text, "60 s")
-- wiersze sie nie nakladaja, przyciski i napisy mieszcza sie w wierszu
local function inside(f) local l, d, r, t = RECT(f) for _, v in ipairs(f.buttons) do local x, y, z, w = RECT(v) assert(x >= l and z <= r and y >= d and w <= t) end local _, _, nr = RECT(f.label) assert(nr <= (RECT(f.buttons[1])), "nazwa pod przyciskiem") local _, gy, _, gt = RECT(f.groove) local _, iy = RECT(f.info) assert(gy >= d and gt <= iy + 1.5, "pasek na napisie") end
for _, v in ipairs({ { 360, 34, 24, 13 }, { 260, 34, 40, 13 }, { 600, 60, 16, 20 } }) do cfg.width, cfg.icon, cfg.button, cfg.font = unpack(v) for _, g in ipairs({ "up", "down" }) do cfg.grow = g ns.ApplyLoot() for i = 1, 3 do inside(rows[i]) end
    local _, y1, _, t1 = RECT(rows[1]) local _, y2, _, t2 = RECT(rows[2]) assert(g == "up" and y2 >= t1 or g == "down" and t2 <= y1) end end cfg.width, cfg.icon, cfg.button, cfg.font, cfg.grow = 360, 34, 24, 13, "up" ns.ApplyLoot()
-- niedostepne need: przygaszone, z powodem, klik nic nie robi
local need = B(rows[2], 1) assert(need.pic.grey and need.alpha < 0.5) need.scripts.OnEnter(need) eq(TIP[1], LOOT_ROLL_INELIGIBLE_REASON1) need.scripts.OnLeave(need) click(need) eq(#ROLLED, 0) local de = B(rows[2], 3) de.scripts.OnEnter(de) eq(TIP[1], "You do not have an Enchanter of skill 375 in your group.") de.scripts.OnLeave(de)
-- liczniki z wiadomosci, zwykle i samoczynne pass, lista w podpowiedzi
say("Mruk has selected Need for: " .. a) say("Liselle has selected Greed for: " .. a) say("Tarcza passed on: " .. a) say("Lowca automatically passed on: " .. a .. " because he cannot loot that item.") say("Mruk has selected Disenchant for: " .. c) say("You receive loot: " .. a .. ".")
eq(B(rows[1], 1).n.text, "1") eq(B(rows[1], 2).n.text, "1") eq(B(rows[1], 0).n.text, "2") eq(B(rows[3], 3).n.text, "1") eq(rolls[1].picks.Lowca, 0) B(rows[1], 1).scripts.OnEnter(B(rows[1], 1)) eq(TIP[1], "|cffff7c0aMruk|r") B(rows[1], 1).scripts.OnLeave(B(rows[1], 1))
-- klik wysyla wybor; wiersz czeka na gre (BoP pyta o zgode), potem pokazuje wynik
click(B(rows[1], 1)) eq(ROLLED[1], "1:1") assert(not rolls[1].done) click(B(rows[2], 2)) eq(ROLLED[2], "2:2") click(B(rows[3], 0)) eq(ROLLED[3], "3:0")
say("You have selected Need for: " .. a) stop(1) assert(rolls[1].done and rows[1].d == rolls[1]) eq(HIDDEN[#HIDDEN], "CONFIRM_LOOT_ROLL") eq(B(rows[1], 1).n.text, "2") eq(B(rows[1], 1).alpha, 1) click(B(rows[1], 2)) eq(#ROLLED, 3)
-- podglad przedmiotu: caly wiersz razem z przyciskami, po dwoch sekundach albo od razu z Shiftem, ktory dodaje porownanie
do local f, g = rows[1], rows[2] local need, pass = B(g, 1), B(g, 0) local function to(from, x) if from then from.scripts.OnLeave(from) end if x then x.scripts.OnEnter(x) end step(0.05) end
    to(nil, f) eq(TIPFRAME, false) step(1.8) eq(TIPFRAME, false) step(0.2) eq(TIPFRAME, f) assert(not ShoppingTooltip1.shown) to(f) eq(TIPFRAME, false)
    to(nil, g) step(1) to(g, need) eq(TIPFRAME, need) step(0.8) eq(TIPFRAME, need, "licznik nie moze zaczynac sie od nowa na przycisku") step(0.3) eq(TIPFRAME, g) to(need, pass) eq(TIPFRAME, g, "raz otwarty zostaje na calym wierszu") to(pass, f) eq(TIPFRAME, false, "inny wiersz liczy od nowa") to(f)
    SHIFT = true to(nil, pass) eq(TIPFRAME, g) assert(ShoppingTooltip1.shown) SHIFT = false step(0.05) eq(TIPFRAME, g) assert(not ShoppingTooltip1.shown) SHIFT = true step(0.05) assert(ShoppingTooltip1.shown) SHIFT = false to(pass) eq(TIPFRAME, false)
    to(nil, f) step(1) SHIFT = true step(0.05) eq(TIPFRAME, f) SHIFT = false to(f) cfg.tipDelay = 0 to(nil, f) eq(TIPFRAME, f) to(f) cfg.tipDelay = 2 end
-- pass znika od razu, wynik zostaje na chwile
stop(3) eq(#rolls, 2) say("Need Roll - 87 for " .. a .. " by Mruk") say("Need Roll - 12 for " .. a .. " by Ja") say("Mruk won: " .. a) eq(rolls[1].winner, "Mruk") assert(rows[1].info.text:find("Mruk") and rows[1].info.text:find("87")) step(7) eq(#rolls, 1) eq(rows[1].d.name, "Miecz")
-- krotkie teksty zwyciezcy, wlasna wygrana, wszyscy pass, prawy klik zamyka
say("You have selected Greed for: " .. b) stop(2) say("You won: " .. b .. " |cff818181(Greed - 55)|r") eq(rolls[1].winner, "Ja") eq(rolls[1].dice.Ja, 55) click(rows[1], "RightButton") eq(#rolls, 0) assert(not rows[1].shown)
b = start(4, "Tarcza", 4) say("Liselle won: " .. b .. " |cff818181(Need - 99)|r") eq(rolls[1].winner, "Liselle") eq(rolls[1].dice.Liselle, 99) eq(rolls[1].picks.Liselle, 1) stop(4) eq(#rolls, 0)
cfg.result = "all" b = start(5, "Helm", 4) stop(5) say("Everyone passed on: " .. b) eq(rolls[1].winner, false) eq(rows[1].info.text, "Nikt nie chcial.") step(7) eq(#rolls, 0) cfg.result = "none" start(6, "Pas", 4) click(B(rows[1], 1)) stop(6) eq(#rolls, 0) cfg.result = "mine"
-- dwa takie same przedmioty: drugi wybor tego samego gracza idzie do drugiego wiersza; inna losowa wersja to inny przedmiot
b = start(7, "Kula", 4) ROLLS[8] = { name = "Kula", q = 4, need = 1, greed = 1, link = b } fire("START_LOOT_ROLL", 8, 60000) c = start(7, "Kula", 4, { suffix = -12 }) say("Mruk has selected Greed for: " .. b) say("Mruk has selected Need for: " .. b) eq(rolls[1].picks.Mruk, 2) eq(rolls[2].picks.Mruk, 1) eq(rolls[3].picks.Mruk, nil) say("Mruk has selected Need for: " .. c) eq(rolls[3].picks.Mruk, 1)
-- czas mija bez wiadomosci od gry, link na czat
MODIFIED = true click(rows[1]) eq(HANDLED[1], b) MODIFIED = false step(62) eq(#rolls, 0) ROLLS = {}
-- przedmiot dziedziczony (7) nie ma koloru w tabeli gry; duzo naraz miesci sie na ekranie
start(18, "Pierwszy", 4) start(19, "Drugi", 4) step(0.1) rows[1].scripts.OnEnter(rows[1]) step(2.1) eq(TIPFRAME, rows[1]) stop(18) eq(rows[1].d.name, "Drugi") eq(TIPFRAME, false, "podglad po poprzednim przedmiocie") rows[1].scripts.OnLeave(rows[1]) stop(19) ROLLS = {}
start(20, "Dziedzic", 7) eq(rows[1].label.tcol[1], 0.9) for i = 21, 40 do start(i, "P" .. i, 2) end step(0.1) local seen = 0 for i, f in ipairs(rows) do if f.shown then seen = seen + 1 local _, d, _, t = RECT(f) assert(d >= 0 and t <= 768, "poza ekranem " .. i) end end assert(seen >= 14) step(62) eq(#rolls, 0) ROLLS = {}
-- wiersz po innym przedmiocie nie moze zostawic jego ikony: zly plik daje ikone z danych przedmiotu, a bez nich znak zapytania
start(60, "Topor", 4, { tex = "topor" }) start(61, "Kamien", 3, { tex = "BRAK" }) ROLLS[62] = { name = "Nic", q = 2, need = 1, greed = 1, tex = "BRAK2", link = "x" } fire("START_LOOT_ROLL", 62, 60000) step(0.1) eq(rows[1].icon.tex, "topor") eq(rows[2].icon.tex, "i61") stop(60) eq(rows[1].d.name, "Kamien") eq(rows[1].icon.tex, "i61") stop(61) eq(rows[1].d.name, "Nic") assert(rows[1].icon.tex:find("QuestionMark")) stop(62) eq(#rolls, 0) ROLLS = {}
-- dane przedmiotu przychodza z opoznieniem
fire("START_LOOT_ROLL", 63, 60000) step(0.5) eq(#rolls, 0) ROLLS[63] = { name = "Pozny", q = 3, need = 1, greed = 1, link = link(63, "Pozny", 3) } step(0.5) eq(#rolls, 1) eq(rows[1].label.text, "Pozny") assert(rolls[1].ends - GetTime() < 60) stop(63) fire("START_LOOT_ROLL", 64, 60000) step(10) eq(#rolls, 0) ROLLS = {}
-- proba na ekranie, kazdy styl, przesuwanie, walka
SlashCmdList.BYSTANDERVIEW("loot") eq(#rolls, 4) click(B(rows[1], 1)) eq(#ROLLED, 4) eq(rolls[1].winner, "Ja") combat(true) for _, s in ipairs(ns.chatStyles) do cfg.style = s.key ns.ApplyLoot() assert(rows[1].panel.layers._r[1].tex:find("chat_" .. s.key .. "_r")) end combat(false) cfg.style = "same" step(40) eq(#rolls, 0)
SlashCmdList.BYSTANDERVIEW("ruch") local h for _, f in ipairs(FRAMES) do if f.e and f.e.key == "rolls" then h = f end end assert(vis(h)) h.scripts.OnMouseWheel(h, 1) assert(math.abs(cfg.scale - 1.05) < 0.001) click(h, "RightButton") step(0.1) assert(vis(ns.lootStage) and vis(ns.lootStage.rows[4])) local l, d, r, t = RECT(ns.options.preview) for _, f in ipairs(ns.lootStage.rows) do local x, y, z, w = RECT(f) assert(x >= l and z <= r and y >= d and w <= t, "podglad wystaje") end SlashCmdList.BYSTANDERVIEW("ruch")
for _ = 1, 20 do for _, x in ipairs(ns.optionRows) do if x.shown and x.item.func and x.item.kind ~= "button" and x.item.kind ~= "color" then x.item.func(1) x.item.func(-1) end end ns.options.scripts.OnMouseWheel(ns.options, -1) end ns.options:Hide() assert(not ns.lootStage.shown)
-- wylaczenie oddaje losowanie grze
-- CANCEL_LOOT_ROLL przed CHAT_MSG_LOOT (albo bez szczegolowego czatu): wiersz zostaje i pokazuje zwyciezce
cfg.result = "mine"
b = start(41, "Krysztal", 4) click(B(rows[1], 1)) stop(41)
eq(#rolls, 1) assert(rolls[1].done and rolls[1].picks.Ja == 1)
say("You have selected Need for: " .. b) say("Mruk won: " .. b)
eq(rolls[1].winner, "Mruk") assert(rows[1].info.text:find("Mruk")) step(7) eq(#rolls, 0)
-- dwa takie same przedmioty: opozniony CHAT_MSG_LOOT z pierwszego nie przechodzi na drugi
b = start(42, "Krysztal", 4) ROLLS[43] = { name = "Krysztal", q = 4, need = 1, greed = 1, link = b } fire("START_LOOT_ROLL", 43, 60000)
click(B(rows[1], 2)) stop(42) say("You have selected Greed for: " .. b)
eq(rolls[1].picks.Ja, 2) eq(rolls[2].picks.Ja, nil)
stop(43) click(rows[1], "RightButton") eq(#rolls, 0)
-- BoP: anulowane pytanie znika, potwierdzone zostaje (takze CONFIRM_DISENCHANT_ROLL)
b = start(44, "BoP1", 4, { bop = true }) click(B(rows[1], 1)) fire("CONFIRM_LOOT_ROLL", 44, 1) stop(44) eq(#rolls, 0)
b = start(45, "BoP2", 4, { bop = true }) click(B(rows[1], 1)) fire("CONFIRM_LOOT_ROLL", 45, 1) ConfirmLootRoll(45, 1) stop(45)
eq(#rolls, 1) assert(rolls[1].done and rolls[1].picks.Ja == 1) click(rows[1], "RightButton") eq(#rolls, 0)
b = start(46, "BoP3", 4, { bop = true, de = 1 }) click(B(rows[1], 3)) fire("CONFIRM_DISENCHANT_ROLL", 46, 3) stop(46) eq(#rolls, 0)
-- dwa identyczne przedmioty: pass na pierwszym i wygrana kogos innego nie blokuja przyciskow drugiego
b = start(47, "Orb", 3) ROLLS[48] = { name = "Orb", q = 3, need = 1, greed = 1, link = b } fire("START_LOOT_ROLL", 48, 60000)
click(B(rows[1], 0)) stop(47) eq(#rolls, 1)
say("Mruk won: " .. b)
eq(rolls[1].winner, nil, "wygrana z pierwszego po pass nie blokuje drugiego")
click(B(rows[1], 1)) stop(48) eq(#rolls, 1) click(rows[1], "RightButton") eq(#rolls, 0)
cfg.roll = false ns.ApplyLoot() start(50, "X", 4) eq(STARTED, 1) eq(#rolls, 0) cfg.roll = true ns.ApplyLoot() start(51, "X", 4) eq(STARTED, 1) eq(#rolls, 1)

--== Loot: okno lupu
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local cfg = ns.db.loot
SLOTS = { { name = "3 Gold\n20 Silver", coin = true }, { name = "Zbroja", q = 4, count = 1, link = link(1, "Zbroja") }, { name = "Material", q = 2, count = 7, link = link(3, "Material"), locked = true } } INFO[1] = { "Zbroja", "l", 4, 264, 80, "Armor", "Plate", 1, "INVTYPE_CHEST" }
UNITS.target = { guid = "T", name = "Lord Marrowgar", hp = 0, max = 100, dead = true, level = 80 } CURSOR = 700 fire("LOOT_OPENED", 0) eq(BLIZZLOOT, 0)
local box, s = BystanderViewLoot, ns.loot.slots assert(vis(box) and vis(s[3])) eq(box.title.text, "Lord Marrowgar") eq(s[1].label.text, "3 Gold 20 Silver") eq(s[2].label.tcol[1], ITEM_QUALITY_COLORS[4].r) eq(s[2].info.text, "264  Plate  Chest") eq(s[3].count.text, "7") eq(s[3].icon.vc[2], 0.3) eq(s[1].count.text, "")
local l, d, r, t = RECT(box) for i, f in ipairs(s) do local x, y, z, w = RECT(f) assert(x >= l and z <= r and y >= d and w <= t) if i > 1 then assert(w <= (select(2, RECT(s[i - 1])))) end end
-- klik bierze przedmiot i podaje dane menu master lootera
click(s[2]) eq(TAKEN[1], 2) eq(LootFrame.selectedLootButton, "BystanderViewLoot2") eq(LootFrame.selectedQuality, 4) eq(LootFrame.selectedItemName, "Zbroja") eq(LootFrame.selectedSlot, 2) assert(LootFrame.ev.OPEN_MASTER_LOOT_LIST) MODIFIED = true click(s[3]) eq(HANDLED[1], SLOTS[3].link) MODIFIED = false s[2].scripts.OnEnter(s[2]) s[2].scripts.OnLeave(s[2])
SLOTS[2].gone = true fire("LOOT_SLOT_CLEARED", 2) eq(s[2].slot, 3) assert(not s[3].shown) click(s[2]) eq(TAKEN[2], 3)
fire("LOOT_CLOSED") assert(not box.shown) assert(CLOSED >= 1) local n = CLOSED fire("LOOT_OPENED", 0) click(box.close) eq(CLOSED, n + 1) assert(not box.shown)
-- polow, puste zwloki, stale miejsce, wylaczenie
FISH = true fire("LOOT_OPENED", 0) eq(box.title.text, "Polow") eq(SOUNDS[#SOUNDS], "FISHING REEL IN") fire("LOOT_CLOSED") FISH = false SLOTS = {} fire("LOOT_OPENED", 0) assert(vis(box.empty)) fire("LOOT_CLOSED")
cfg.at = "fixed" ns.ApplyLoot() fire("LOOT_OPENED", 0) eq((RECT(box)), 20) ns.db.grid = false assert(ns.Shift("loot", 30, 0)) eq((RECT(box)), 50) fire("LOOT_CLOSED") cfg.window = false ns.ApplyLoot() fire("LOOT_OPENED", 0) eq(BLIZZLOOT, 1) assert(not box.shown)

--== Loot: inny dodatek juz to robi
-- przed: ADDONS.XLoot = 1
local ns = NS assert(not ns.loot) fire("START_LOOT_ROLL", 1, 60000) fire("LOOT_OPENED") assert(STARTED == 1 and BLIZZLOOT == 1) ns.OpenPage("loot") step(0.1) assert(ns.optionRows[1].item.label:find("XLoot")) SlashCmdList.BYSTANDERVIEW("loot")

--== Torby: jedno okno
-- przed: BAGS[1] = { n = 12 } BAGS[2] = { n = 8, kind = 32 } WEAR[20] = 901 WEAR[21] = 902 item(1, "Miecz", 4, "Weapon", "Sword") item(2, "Mikstura", 1, "Consumable", "Potion", 20) item(3, "Ziolo", 2, "Trade Goods", "Herb", 20) FAMILYOF[3] = 32 item(4, "List", 1, "Quest") QUESTS[4] = { 1, 77, nil } BAGS[0][1] = { 1, 1 } BAGS[0][2] = { 2, 7 } BAGS[1][3] = { 4, 1 } BAGS[2][1] = { 3, 5 } BAGS[-2][1] = { 1, 1 }
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local w, cfg, f = ns.bags.inv, ns.db.bags, BystanderViewInv
local function C(bag, slot, set) return w.cells[set or "live"][bag][slot] end
local function strip(bag, of) for _, s in ipairs((of or w).strip) do if s.bag == bag then return s end end end
local function count() local n = 0 for _, set in pairs(w.cells) do for _, bag in pairs(set) do for _, b in pairs(bag) do if vis(b) then n = n + 1 end end end end return n end
assert(not f.shown) ToggleBackpack() assert(vis(f)) eq(count(), 36) eq(w.free.text, "Wolne: 32 z 36") eq(w.money.text, "1|cffffd700g|r 23|cffc7c7cfs|r 45|cffeda55fc|r") eq(CharacterBag0Slot.parent, ns.hidden) assert(MainMenuBarBackpackButton.parent == ns.bars.bags)
-- pola: ikona, liczba, kolory; numer torby i pola dla kodu gry; wszystko w oknie i bez nakladania
eq(C(0, 1).bv.icon.tex, "i1") eq(C(0, 1).bv.icon.layer, "ARTWORK") eq(C(0, 1).bv.count.layer, "OVERLAY") eq(C(0, 1).bv.edge.vc[1], ITEM_QUALITY_COLORS[4].r) eq(C(0, 2).bv.count.text, "7") eq(C(1, 3):GetParent():GetID(), 1) eq(C(1, 3):GetID(), 3) eq(C(1, 3).bv.quest.tex, "bang") assert(vis(C(1, 3).bv.quest)) assert(C(2, 2).bv.edge.vc[2] > C(1, 1).bv.edge.vc[2], "kolor torby na ziola")
local function check() local l, d, r, t = RECT(f) assert(r - l <= 1366 and t - d <= 769, "okno wieksze niz ekran") local spots = {} for _, bag in pairs(w.cells.live) do for _, b in pairs(bag) do if vis(b) then local x, y, z, q = RECT(b) assert(x >= l and z <= r + 0.1 and y >= d + 20 * w.scale and q <= t - 52 * w.scale, "pole poza oknem") local key = math.floor(x + 0.5) .. ":" .. math.floor(y + 0.5) assert(not spots[key], "pola na sobie") spots[key] = true end end end end check()
click(C(1, 3), "RightButton") eq(USED[1], "1:3") C(0, 1).scripts.OnEnter(C(0, 1)) eq(TIPSET, "SetBagItem:0:1") C(0, 1).scripts.OnLeave(C(0, 1))
-- pasek toreb dopiero po kliknieciu; torba pod kursorem podswietla swoje pola, a kazde pole ma jej kolor
assert(not strip(0) or not strip(0).shown) assert(not C(0, 1).bv.mark.shown) click(w.change) assert(vis(strip(4)) and vis(C(0, 1).bv.mark)) check() eq(strip(0).bar.vc[1], C(0, 1).bv.mark.vc[1]) assert(C(1, 1).bv.mark.vc[1] ~= C(0, 1).bv.mark.vc[1]) eq(strip(1).icon.tex, "w901") eq(strip(2).n.text, "7")
strip(1).scripts.OnEnter(strip(1)) eq(C(1, 1).alpha, 1) eq(C(0, 1).alpha, 0.2) eq(TIP[1], "Wolne: 11 z 12") strip(1).scripts.OnLeave(strip(1)) eq(C(0, 1).alpha, 1) C(2, 1).scripts.OnEnter(C(2, 1)) eq(strip(2).bdb[1], 1) eq(C(0, 1).alpha, 1) C(2, 1).scripts.OnLeave(C(2, 1)) assert(strip(2).bdb[1] < 0.5)
-- wymiana: z kursora na miejsce torby, bez niczego zdejmuje; prawy klik chowa, klik na kluczach pokazuje
HELD = { BAGS[0], 1 } click(strip(1)) eq(PUT[1], 20) click(strip(2)) eq(PUT[2], "z21") HELD = { BAGS[0], 1 } strip(3).scripts.OnReceiveDrag(strip(3)) eq(PUT[3], 22) click(strip(1), "RightButton") eq(count(), 24) click(strip(1), "RightButton") click(strip(-2)) eq(count(), 44) eq(w.free.text, "Wolne: 32 z 36") click(strip(-2))
-- wieksza torba na miejscu mniejszej
BAGS[1].n = 20 fire("BAG_UPDATE", 1) step(0.1) eq(count(), 44) check() BAGS[1].n = 12 fire("BAG_UPDATE", 1) step(0.1) eq(count(), 36) click(w.change) assert(not strip(0).shown and not C(0, 1).bv.mark.shown)
-- szukanie po nazwie, rodzaju i rzadkosci
local function find(t) w.search:SetText(t) w.search.scripts.OnTextChanged(w.search) end find("mie") eq(C(0, 1).alpha, 1) eq(C(0, 2).alpha, 0.2) find("trade her") eq(C(2, 1).alpha, 1) eq(C(0, 1).alpha, 0.2) find("epic") eq(C(0, 1).alpha, 1) w.search.scripts.OnEscapePressed(w.search) find("") eq(C(0, 2).alpha, 1)
-- kazda torba osobno, rozmiary, kazdy styl, walka
combat(true) cfg.split = true for _, v in ipairs({ { 6, 56, 12 }, { 24, 22, 0 }, { 24, 56, 12 }, { 12, 34, 4 } }) do cfg.cols, cfg.size, cfg.gap = unpack(v) ns.ApplyBags() check() eq(count(), 36) end eq(w.heads[2].text, "Torba 901") cfg.split = false for _, s in ipairs(ns.chatStyles) do cfg.style = s.key ns.ApplyBags() end cfg.style = "same" combat(false) step(0.1)
-- skroty i przyciski gry, Escape, sprzedawca
CloseAllBags() assert(not f.shown) OpenAllBags() assert(f.shown) OpenAllBags() assert(not f.shown) ToggleBag(2) assert(f.shown) ToggleBag(2) assert(not f.shown) ToggleKeyRing() assert(f.shown) eq(count(), 44) ToggleKeyRing() eq(count(), 36) f:Hide() local esc for _, n in ipairs(UISpecialFrames) do esc = esc or n == "BystanderViewInv" end assert(esc) eq(#OPENED, 0)
fire("MERCHANT_SHOW") assert(f.shown) fire("MERCHANT_CLOSED") assert(not f.shown) ToggleBackpack() fire("MERCHANT_SHOW") fire("MERCHANT_CLOSED") assert(f.shown) cfg.auto = false f:Hide() fire("MAIL_SHOW") assert(not f.shown) cfg.auto = true
-- zdarzenia odswiezaja, dwie zmiany naraz tez
ToggleBackpack() BAGS[0][5] = { 2, 3 } fire("BAG_UPDATE", 0) step(0.1) eq(C(0, 5).bv.count.text, "3") MONEY = 5 fire("PLAYER_MONEY") step(0.1) eq(w.money.text, "5|cffeda55fc|r") BAGS[0][5] = nil fire("BAG_UPDATE", 0) step(0.1) assert(not C(0, 5).bv.icon.shown)
-- przesuwanie i opcje
f.scripts.OnDragStop(f) check() SlashCmdList.BYSTANDERVIEW("ruch") local h for _, x in ipairs(FRAMES) do if x.e and x.e.key == "inv" then h = x end end assert(vis(h)) h.scripts.OnMouseWheel(h, 1) assert(math.abs(cfg.scale - 1.05) < 0.001) click(h, "RightButton") step(0.1) assert(vis(ns.bagStage)) local l, d, r, t = RECT(ns.options.preview) local x, y, z, q = RECT(ns.bagStage) assert(x >= l and z <= r and y >= d and q <= t) SlashCmdList.BYSTANDERVIEW("ruch")
for _ = 1, 20 do for _, x in ipairs(ns.optionRows) do if x.shown and x.item.func and x.item.kind ~= "button" and x.item.kind ~= "color" then x.item.func(1) x.item.func(-1) end end ns.options.scripts.OnMouseWheel(ns.options, -1) end ns.options:Hide() assert(not ns.bagStage.shown) check() SlashCmdList.BYSTANDERVIEW("torby") SlashCmdList.BYSTANDERVIEW("bank") cfg.small = false ns.ApplyBags() assert(CharacterBag0Slot.parent == ns.bars.bags)

--== Torby: sortowanie
-- przed: BAGS[1] = { n = 12 } BAGS[2] = { n = 8, kind = 32 } item(1, "Miecz", 4, "Weapon", "Sword", 1, 264) item(2, "Mikstura", 1, "Consumable", "Potion", 20) item(3, "Ziolo", 2, "Trade Goods", "Herb", 20) FAMILYOF[3] = 32 item(5, "Zlom", 0, "Weapon", "Sword") item(6, "Topor", 3, "Weapon", "Axe", 1, 200) item(6948, "Hearthstone", 1) item(7, "Tarcza", 4, "Armor", "Shield", 1, 245)
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local w, cfg = ns.bags.inv, ns.db.bags ToggleBackpack()
local function put(t) for _, b in ipairs({ 0, 1, 2 }) do for i = 1, BAGS[b].n do BAGS[b][i] = nil end end for _, v in ipairs(t) do BAGS[v[1]][v[2]] = { v[3], v[4] or 1 } end end
local function has(b) local out = {} for i = 1, BAGS[b].n do local s = BAGS[b][i] out[i] = s and s[1] .. (s[2] > 1 and "x" .. s[2] or "") or "-" end return (table.concat(out, " "):gsub("[ %-]+$", "")) end
local function total() local n = {} for b = 0, 2 do for i = 1, BAGS[b].n do local s = BAGS[b][i] if s then n[s[1]] = (n[s[1]] or 0) + s[2] end end end local out = {} for id, c in pairs(n) do out[#out + 1] = id .. "=" .. c end table.sort(out) return table.concat(out, " ") end
local function run(t) put(t) local was, n = total(), MOVES click(w.sort) eq(ns.Sorting(), "inv") step(0.05) eq(w.sort.label.text, "Stop") for _ = 1, 600 do if not ns.Sorting() then break end step(0.05) end assert(not ns.Sorting(), "sortowanie sie nie konczy") step(0.3) eq(total(), was, "zgubione przedmioty") assert(not HELD) eq(w.sort.label.text, "Sortuj") return MOVES - n end
local mess = { { 0, 3, 5 }, { 0, 4, 2, 12 }, { 0, 7, 7 }, { 0, 9, 3, 15 }, { 0, 16, 6 }, { 1, 1, 2, 15 }, { 1, 5, 6948 }, { 1, 8, 1 }, { 1, 12, 3, 10 }, { 1, 11, 2, 3 } }
local n = run(mess) eq(has(0), "6948 6 1 7 2x20 2x10 5") eq(has(1), "") eq(has(2), "3x20 3x5") assert(n < 25, "za duzo ruchow: " .. n) n = MOVES click(w.sort) step(2) eq(MOVES, n, "posortowane nie rusza sie")
cfg.sort = "quality" run(mess) eq(has(0), "6948 1 7 6 2x20 2x10 5") cfg.sort = "level" run(mess) eq(has(0), "6948 1 7 6 2x20 2x10 5") cfg.sort = "name" run(mess) eq(has(0), "6948 1 2x20 2x10 7 6 5") cfg.back = true cfg.sort = "type" run(mess) eq(has(0), "") eq(has(1), "- - - - - 6948 6 1 7 2x20 2x10 5") cfg.back = false
-- losowe ulozenia, wolny serwer, pelne torby
math.randomseed(7) local ids = { 1, 2, 3, 5, 6, 7 } for round = 1, 12 do LAG = round % 3 * 0.2 + 0.05 local t = {} for b = 0, 1 do for i = 1, BAGS[b].n do if math.random() < (round > 9 and 1 or 0.6) then local id = ids[math.random(#ids)] t[#t + 1] = { b, i, id, INFO[id][8] > 1 and math.random(20) or 1 } end end end run(t) local a = has(0) .. "|" .. has(1) .. "|" .. has(2) local m = MOVES click(w.sort) step(3) eq(has(0) .. "|" .. has(1) .. "|" .. has(2), a) eq(MOVES, m) end LAG = 0.1
-- gra odmawia: koniec z komunikatem, nic na kursorze; przerwanie; przedmiot trzymany przez gracza
REFUSE = true local said = #CHAT run(mess) assert(CHAT[#CHAT]:find("nie pozwolila") and #CHAT == said + 1) REFUSE = false put(mess) click(w.sort) step(0.1) click(w.sort) assert(not ns.Sorting()) step(1) HELD = { BAGS[0], 3 } BAGS[0][3] = { 1, 1 } click(w.sort) assert(not ns.Sorting()) HELD = false
-- w trakcie dochodzi loot
put(mess) click(w.sort) step(0.15) for i = 1, 16 do if not BAGS[0][i] then BAGS[0][i] = { 7, 1 } fire("BAG_UPDATE", 0) break end end for _ = 1, 400 do step(0.05) end assert(not ns.Sorting()) eq(has(0), "6948 6 1 7 7 2x20 2x10 5")

--== Torby: bank i inne postacie
-- przed: item(1, "Miecz", 4, "Weapon", "Sword") item(2, "Mikstura", 1, "Consumable", "Potion", 20) BAGS[5] = { n = 10 } WEAR[68] = 905 BAGS[-1][3] = { 2, 9 } BAGS[5][2] = { 1, 1 } BAGS[0][1] = { 2, 4 } BystanderViewDB = { items = { Icecrown = { Bankier = { class = "MAGE", money = 990000, bags = { [0] = { n = 16, [2] = "item:2:0:0:0:0:0:0:0;11" }, [-1] = { n = 28, [1] = "item:2:0:0:0:0:0:0:0;30" } } } } } }
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local inv, w = ns.bags.inv, ns.bags.bank
local function C(v, bag, slot, set) return v.cells[set or "live"][bag][slot] end
local function strip(bag) for _, s in ipairs(w.strip) do if s.bag == bag then return s end end end
-- przed pierwsza wizyta
ToggleBackpack() click(inv.far) assert(vis(BystanderViewBank)) assert(w.note.text:find("pierwszej wizycie")) click(w.sort) assert(not ns.Sorting()) click(w.close)
-- przy bankierze: okno gry sie nie otwiera, oba okna obok siebie
inv.frame:Hide() openBank() assert(not BankFrame.shown and vis(w.frame) and vis(inv.frame)) eq(C(w, -1, 3).bv.count.text, "9") eq(C(w, 5, 2).bv.icon.tex, "i1") eq(w.free.text, "Wolne: 36 z 38") local _, _, r = RECT(w.frame) assert(r <= (RECT(inv.frame)), "okna na sobie")
C(w, -1, 3).scripts.OnEnter(C(w, -1, 3)) eq(TIPSET, "SetInventoryItem:player:42") click(C(w, -1, 3), "RightButton") eq(USED[1], "-1:3") click(C(w, 5, 2), "RightButton") eq(USED[2], "5:2")
click(w.change) eq(strip(5).icon.tex, "w905") click(strip(7)) eq(POPUPS[#POPUPS], "CONFIRM_BUY_BANK_SLOT") eq(BankFrame.nextSlotCost, 1000) HELD = { BAGS[0], 1 } click(strip(6)) eq(PUT[1], 69) click(strip(-1)) BAGS[-1][20] = { 2, 5 } fire("PLAYERBANKSLOTS_CHANGED", 20) step(0.1) eq(C(w, -1, 20).bv.count.text, "5")
click(w.sort) eq(ns.Sorting(), "bank") for _ = 1, 200 do step(0.05) end eq(BAGS[-1][1][1], 1) eq(BAGS[-1][2][2], 14) eq(BAGS[5][2], nil)
-- zamkniecie okna konczy rozmowe z bankierem, a zawartosc zostaje w pamieci
click(w.close) eq(BANKOPEN, false) assert(not inv.frame.shown) step(0.1) SlashCmdList.BYSTANDERVIEW("bank") eq(C(w, -1, 2, "past").bv.count.text, "14") eq(C(w, -1, 1, "past").bv.icon.tex, "i1") C(w, -1, 1, "past").scripts.OnEnter(C(w, -1, 1, "past")) assert(TIPSET:find("SetHyperlink:item:1")) MODIFIED = true click(C(w, -1, 1, "past")) eq(HANDLED[1], INFO[1][2]) MODIFIED = false click(w.close)
-- inna postac, tez w podpowiedzi
ToggleBackpack() click(inv.who) local m = ns.BagOwners() assert(vis(m)) eq(m.rows[2].name_, "Bankier") assert(m.rows[2].label.text:find("99")) click(m.rows[2]) assert(not m.shown) eq(inv.who.label.text, "Torby: Bankier") inv.frame.scripts.OnHide(inv.frame) eq(inv.owner, "Bankier") eq(C(inv, 0, 2, "past").bv.count.text, "11") assert(not vis(C(inv, 0, 1))) eq(inv.money.text, "99|cffffd700g|r") click(inv.sort) assert(not ns.Sorting())
TIPLINK = INFO[2][2] TIP = {} TIPHOOK.OnTooltipSetItem(setmetatable({ bvCounted = false }, { __index = GameTooltip })) eq(TIP[1], "Ja: torby 4, bank 14") eq(TIP[2], "Bankier: torby 11, bank 30") inv.frame:Hide() ToggleBackpack() eq(inv.who.label.text, "Torby: Ja") click(inv.who) click(m.rows[2], "RightButton") eq(BystanderViewDB.items.Icecrown.Bankier, nil)

--== Torby: bank gildii
-- przed: item(1, "Miecz", 4, "Weapon", "Sword") item(2, "Mikstura", 1, "Consumable", "Potion", 20) GTABS = { { "Mikstury", 1, 1, -1, -1 }, { "Bron", 1, nil, 5, 3 }, { "Oficerowie", nil, nil, 0, 0 } } for i = 1, 3 do GBANK[i] = { n = 98 } end GBANK[1][5] = { 2, 6 } GBANK[1][98] = { 1, 1 } GBANK[1][40] = { 2, 9 } GBANK[2][1] = { 1, 1 } GMONEY = 50000
local ns = NS
local function eq(a, b, m) if a ~= b then error((m or "") .. " oczekiwano " .. tostring(b) .. ", jest " .. tostring(a), 2) end end
local w = ns.bags.gbank local function C(tab, slot) return w.cells.live[tab][slot] end
assert(not UIParent.ev.GUILDBANKFRAME_OPENED) openGuild() assert(vis(w.frame) and vis(ns.bags.inv.frame) and not GuildBankFrame.shown) eq(w.name.text, "Nocna Straz") eq(w.money.text, "5|cffffd700g|r") eq(C(1, 5).bv.count.text, "6") eq(w.free.text, "Wolne: 95 z 98") step(1) eq(#GQUERY, 3)
C(1, 5).scripts.OnEnter(C(1, 5)) eq(TIPSET, "SetGuildBankItem:1:5") C(1, 5).scripts.OnLeave(C(1, 5)) click(C(1, 5), "RightButton") eq(USED[1], "g1:5") MODIFIED = true click(C(1, 5)) eq(#HANDLED, 1) MODIFIED = false
-- zakladki: wybor, brak wgladu, wszystkie naraz
click(w.strip[2]) eq(GTAB, 2) assert(vis(C(2, 1)) and not vis(C(1, 5))) click(w.strip[3]) eq(GTAB, 2) w.strip[2].scripts.OnEnter(w.strip[2]) eq(TIP[2], "Wyjecia na dzis: 3") w.strip[3].scripts.OnEnter(w.strip[3]) assert(TIP[1]:find("wgladu")) w.strip[3].scripts.OnLeave(w.strip[3])
click(w.every) assert(vis(C(1, 5)) and vis(C(2, 1)) and not w.cells.live[3]) eq(w.heads[2].text, "Bron") local l, d, r, t = RECT(w.frame) assert(l >= -1 and d >= -1 and r <= 1366 and t <= 769) click(w.every) click(w.strip[1])
-- sortowanie pyta, dotyczy zakladki z pytania i nie przyspiesza
click(w.sort) eq(POPUPS[#POPUPS], "BYSTANDERVIEW_GUILDSORT") assert(not ns.Sorting()) click(w.strip[2]) StaticPopupDialogs.BYSTANDERVIEW_GUILDSORT.OnAccept() eq(ns.Sorting(), "gbank") for _ = 1, 200 do step(0.05) end assert(not ns.Sorting()) eq(GBANK[1][1][1], 1) eq(GBANK[1][2][2], 15) eq(GBANK[1][98], nil) eq(GBANK[2][1][1], 1)
click(w.take) eq(POPUPS[#POPUPS], "GUILDBANK_WITHDRAW") click(w.give) eq(POPUPS[#POPUPS], "GUILDBANK_DEPOSIT")
-- okno gry z dziennikiem nie zamyka banku; nasze zamyka
click(w.log) assert(GuildBankFrame.shown and GOPEN and not w.frame.shown) GuildBankFrame:Hide() CloseGuildBankFrame() openGuild() click(w.close) eq(GOPEN, false) assert(not ns.bags.inv.frame.shown) GTABS = {} openGuild() assert(w.note.text:find("Brak")) click(w.sort) assert(not ns.Sorting())

--== Torby: okna banku z gry
-- przed: BystanderViewDB = { profiles = { ["Ja - Icecrown"] = { v17 = true, chat = { time = "none" }, bags = { bank = false, guild = false } } } }
local ns = NS assert(not ns.bags.bank and not ns.bags.gbank and not ns.bags.inv.far) openBank() assert(BankFrame.shown) ToggleBag(6) assert(OPENED[1] == "ToggleBag:6") ToggleBag(1) assert(#OPENED == 1 and UIParent.ev.GUILDBANKFRAME_OPENED == nil) SlashCmdList.BYSTANDERVIEW("bank")
assert(NS.db.chat.time == "none", "wylaczona recznie godzina zostaje wylaczona")

--== Torby: inny dodatek juz to robi
-- przed: ADDONS.Bagnon = 1
local ns = NS assert(not ns.bags) ToggleBackpack() assert(OPENED[1] == "ToggleBackpack:nil") openBank() assert(BankFrame.shown and CharacterBag0Slot.parent == ns.bars.bags) ns.OpenPage("bags") step(0.1) assert(ns.optionRows[1].item.label:find("Bagnon")) SlashCmdList.BYSTANDERVIEW("torby")

--== Pryzmat: piec spojnych zestawow i pasujace male ramki oraz rzucanie
local ns = NS
UNITS.target = { guid = "PRISM", name = "Pryzmat", hp = 60, max = 100, react = 2 }
UNITS.pet = { guid = "PET", name = "Pet", hp = 80, max = 100 }
local raw = newPlate("Pryzmat") step(0.2)
local count = 0
for _, theme in ipairs(ns.themes) do
    local key = theme.chat and theme.chat.style
    if key and key:find("^prism") then
        count = count + 1
        ns.UseSet(theme, "both") step(0.1)
        assert(ns.db.hud.style == "side" .. key and ns.db.plates.style == key and ns.db.chat.style == key)
        assert(ns.plates[raw].health.style.key == key and ns.minis.pet.health.style.key == key)
        for _, prefix in ipairs({ "", "side", "orb" }) do
            local style = prefix .. key
            assert(ns.StyleOf(style).family == "neon" and ns.FlatStyle(style) == key)
            ns.db.hud.style = style ns.ApplyHud() step(0.1)
            assert(ns.sides.player.health.style.key == style and ns.sides.target.health.style.key == style)
            assert(ns.minis.pet.health.style.key == key)
            if prefix == "orb" then assert(ns.sides.player.cast.style.key == key) end
        end
        ns.OpenPage("chat") step(0.1)
        assert(ns.ChatStyle(key).glow)
    end
end
assert(count == 5)

--== Poswiata: grubosc bez skalowania sylwetki, odbicie i niezaleznosc HUD-a
local ns = NS
local function close(actual, expected) assert(math.abs(actual - expected) < 0.00001, actual .. " ~= " .. expected) end
local bar = ns.NewBar(UIParent)
bar.look = {} for field, value in pairs(ns.LOOK) do bar.look[field] = value end
bar:Level(2, 1)
bar:SetPoint("CENTER", UIParent, "CENTER")
for _, style in ipairs(ns.styles) do
    local width, height = 120, 12
    if style.kind == "side" then width, height = 208 * (style.ratio or 0.5), 208
    elseif style.kind == "orb" then width, height = 104, 104 end
    for _, mirrored in ipairs({ false, true }) do
        bar:Shape(style.key, width, height, style.kind ~= "bar", false, mirrored)
        bar:Tint(0.2, 0.6, 0.9)
        local bounds
        for _, size in ipairs({ 2, 3, 8, 10, 20, 2 }) do
            bar:Halo(0.9, 0.1, 0.4, 0.7, size)
            local current = { RECT(bar.halo) }
            if bounds then for index = 1, 4 do close(current[index], bounds[index]) end else bounds = current end
            close(bar.halo.alpha + bar.haloSoft.alpha, 0.7)
            for _, texture in ipairs({ bar.halo, bar.haloSoft }) do
                assert(texture.blend == "ADD" and texture.vc[4] == 0.7)
                assert(texture.tc[1] >= 0 and texture.tc[1] <= 1 and texture.tc[2] >= 0 and texture.tc[2] <= 1)
                assert((texture.tc[1] > texture.tc[2]) == mirrored)
                close(math.abs(texture.tc[2] - texture.tc[1]), 0.5)
                close(texture.tc[4] - texture.tc[3], 0.25)
            end
        end
        ns.db.attack.glowSize = 2 bar:Halo(1, 0, 0) local default = bar.haloSize
        ns.db.attack.glowSize = 20 bar:Halo(1, 0, 0) close(bar.haloSize, default)
        bar.look.halo = "shadow" bar:Halo()
        assert(bar.halo.blend == "BLEND" and bar.haloSoft.blend == "BLEND" and bar.halo.vc[1] == 0)
        bar.look.halo = "glow" bar:Halo() bar:Tint(0.3, 0.4, 0.5)
        close(bar.halo.vc[2], bar.haloSoft.vc[2])
    end
end
bar:Shape("pip", 20, 20, true, true)
assert(not bar.haloSoft.shown and bar.halo.tc[1] == 1 and bar.halo.tc[2] == 0)
bar:Shape("hex", 240, 24)
bar:Halo(1, 0, 0, 1, 16)
local scaled = { unpack(bar.halo.tc) } local scaledAlpha = bar.halo.alpha
bar:Shape("hex", 120, 12) bar:Halo(1, 0, 0, 1, 8)
for index = 1, 4 do close(bar.halo.tc[index], scaled[index]) end close(bar.halo.alpha, scaledAlpha)
