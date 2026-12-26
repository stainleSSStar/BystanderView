start
local ns = NS
assert(ns.db and #CHAT == 1, "powitanie") assert(#ns.styles == 40)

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
near(t.health.fill.vc[1] * 100, 41) UNITS.target.class = "WARRIOR" UNITS.target.player = nil step(0.1) near(t.health.fill.vc[1] * 100, 90)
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
SlashCmdList.BYSTANDERVIEW("styl 99") eq(cfg.style, "brush") SlashCmdList.BYSTANDERVIEW("styl 1")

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
log("SPELL_CAST_SUCCESS", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 45438, "Czar45438", 16) step(0.1) eq(p.guid, "P1") assert(math.abs(p.health.fill.vc[1] - 0.41) < 0.01)
eq(icons(p), "", "cooldowny domyslnie wylaczone")
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 45438, "Czar45438", 16, "BUFF") step(0.1)
eq(icons(p), "45438") eq(p.icons[1].time.text, "9.9") assert(p.icons[1].bdb[3] == 1, "defensywne na niebiesko")
log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 12472, "Czar12472", 16, "BUFF") step(0.1) eq(icons(p), "45438,12472") step(10) eq(icons(p), "12472")
log("SPELL_AURA_REMOVED", "P1", "Mag", PLAYER + ENEMY, "P1", "Mag", PLAYER + ENEMY, 12472, "Czar12472", 16, "BUFF") step(0.1) eq(icons(p), "")
-- cooldowny: dopiero gdy efekt minie
ns.db.plates.use = true
log("SPELL_CAST_SUCCESS", "P1", "Mag", PLAYER, "P1", "Mag", PLAYER, 45438, "Czar45438", 16) log("SPELL_AURA_APPLIED", "P1", "Mag", PLAYER, "P1", "Mag", PLAYER, 45438, "Czar45438", 16, "BUFF")
step(0.1) eq(icons(p), "45438") eq(p.icons[1].time.text, "9.9") step(11) eq(icons(p), "45438") eq(p.icons[1].time.text, "4:48") ns.db.plates.use = false step(0.1) eq(icons(p), "")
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
-- boss po nazwie, pasek rzucania z combat loga, przerwanie
local b = newPlate("Lich", { boss = true, elite = true }) step(0.1) log("SPELL_CAST_START", "B1", "Lich", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(0.5)
local q = ns.plates[b] eq(q.guid, "B1") assert(q.cast.shown and math.abs(q.cast.value - 0.2) < 0.05) eq(plain(q.name.text), "?? Lich") log("SPELL_INTERRUPT", "ME", "Ja", PLAYER, "B1", "Lich", NPC, 1, "x", 1, 9001) step(0.1) assert(not q.cast.shown)
log("SPELL_CAST_START", "B1", "Lich", NPC, nil, nil, 0, 9001, "Czar9001", 1) step(3) assert(not q.cast.shown)
-- zagrozenie i kolory nastawienia, sojusznik bez ikon
b.threat.shown = true b.threat.vc = { 1, 0, 0, 1 } step(0.1) assert(q.health.mode == "glow") eq(q.health.halo.vc[2], 0)
local f = newPlate("Kolega", { color = { 0, 0, 1 } }) step(0.1) log("SPELL_AURA_APPLIED", "P3", "Kolega", PLAYER, "P3", "Kolega", PLAYER, 642, "Czar642", 1, "BUFF") step(0.1) eq(icons(ns.plates[f]), "") ns.db.plates.friendly = true step(0.1) eq(icons(ns.plates[f]), "642")
-- limit ikon, style, walka
for _, id in ipairs({ 871, 1719, 12292, 2565, 23920, 55694, 853, 408 }) do log("SPELL_AURA_APPLIED", "P3", "Kolega", PLAYER, "P3", "Kolega", PLAYER, id, "Czar" .. id, 1, "BUFF") end
combat(true) step(0.1) eq(#ns.plates[f].icons, 6) assert(icons(ns.plates[f]):find("^853,408,")) for _, s in ipairs(ns.styles) do if s.kind == "bar" then ns.db.plates.style = s.key ns.ApplyPlates() step(0.1) end end combat(false)
-- efekty: slad po stracie czeka i znika, puls przy malym zyciu, odblask tylko na celu, wylacznik gasi wszystko
ns.db.plates.style = "soft" ns.ApplyPlates() a.health.val = 90 step(0.1) a.health.val = 90 step(3) local bar = p.health assert(not bar.lights[1].shown)
a.health.val = 50 step(0.15) assert(bar.lights[1].shown and bar.ghost > 0.85) step(2) assert(not bar.lights[1].shown) eq(bar.ghost, 0.5) assert(not bar.lights[3].shown)
a.health.val = 10 step(0.1) assert(bar.lights[3].shown) local lit = false for _ = 1, 100 do step(0.05) lit = lit or bar.lights[4].shown end assert(not lit, "odblask tylko na celu")
UNITS.target = { guid = "P1", name = "Mag", hp = 1, max = 1 } fire("PLAYER_TARGET_CHANGED") m1.alpha, m2.alpha, b.alpha, f.alpha = 0.5, 0.5, 0.5, 0.5 a.health.val = 80 for _ = 1, 100 do step(0.05) lit = lit or bar.lights[4].shown end assert(lit) assert(#bar.lights == 10)
CHANNELS.target = { name = "Kanal", from = NOW * 1000, to = NOW * 1000 + 3000 } for _ = 1, 40 do step(0.05) assert(not p.cast.lights[1].shown, "pasek rzucania bez sladu") end CHANNELS.target = nil
ns.db.plates.fx = false ns.ApplyPlates() step(0.1) for _, t in ipairs(bar.lights) do assert(not t.shown) end ns.db.plates.fx = true ns.ApplyPlates() UNITS.target = nil fire("PLAYER_TARGET_CHANGED")
a:Hide() a.health.val = 20 a:Show() step(0.1) assert(not bar.lights[1].shown, "nowa postac to nie strata zycia")
-- sprzatanie
step(100) local left = 0 for _ in pairs(ns.auras) do left = left + 1 end eq(left, 0)
fire("PLAYER_ENTERING_WORLD") step(0.1)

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
for k, h in pairs(handles) do for o, i in pairs(handles) do if k ~= o and h.shown and i.shown then local a, b, c, d = RECT(h) local e, f, g, j = RECT(i) assert(c <= e + 2 or a >= g - 2 or d <= f + 2 or b >= j - 2, k .. " zachodzi na " .. o) end end end
-- przeciagniecie glownego paska w lewy gorny rog: zaczepia sie o ten rog
local h = handles.main local sx, sy = RECT(h) local bx, by = RECT(ns.bars.main) assert(math.abs(sx - bx) < 1 and math.abs(sy - by) < 1, "uchwyt lezy na pasku")
h.scripts.OnDragStart(h) h:ClearAllPoints() h:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 52, -33) step(0.1)
local pos = ns.db.pos.main eq(pos[1], "TOPLEFT") eq(pos[2], 50) eq(pos[3], -35) eq((RECT(ns.bars.main)), 50) h.scripts.OnDragStop(h) eq((RECT(h)), 50)
handles.hud.scripts.OnDragStart(handles.hud) handles.hud:ClearAllPoints() handles.hud:SetPoint("CENTER", UIParent, "CENTER", 100, 50) step(0.1) handles.hud.scripts.OnDragStop(handles.hud) eq(ns.db.pos.hud[1], "CENTER") eq(ns.db.pos.hud[2], 100)
h.scripts.OnMouseWheel(h, 1) eq(ns.db.bars.main.scale, 1.05) assert(math.abs(h.w - ns.bars.main.w * 1.05) < 0.1) local size = ns.db.hud.size handles.hud.scripts.OnMouseWheel(handles.hud, -1) eq(ns.db.hud.size, size - 10)
handles.main.scripts.OnClick(handles.main) assert(ns.options.shown)
-- poczatek walki konczy tryb przesuwania
handles.pet.scripts.OnDragStart(handles.pet) combat(true) assert(not ns.unlocked and not handles.main.shown) step(0.2) assert(not ns.bars.right.shown) combat(false) step(0.2) assert(not ns.sides.target.health.shown)
SlashCmdList.BYSTANDERVIEW("reset") eq(next(ns.db.pos), nil) assert(select(2, RECT(ns.bars.main)) < 20)
SlashCmdList.BYSTANDERVIEW("test") step(0.2) assert(ns.sides.target.health.shown) SlashCmdList.BYSTANDERVIEW("test") step(0.2) assert(not ns.sides.target.health.shown)
SlashCmdList.BYSTANDERVIEW("pomoc")

--== Opcje: kazdy przelacznik na kazdej stronie
-- przed: BystanderViewDB = { profiles = { ["Inny - Icecrown"] = { hud = { style = "ring" } }, ["Ja - Icecrown"] = { plates = { style = "slant", width = 120, height = 11 } } } }
local ns = NS
assert(ns.db.plates.style == "soft" and ns.db.plates.width == 130, "ustawienia z 1.0.0")
step(4)
local function sweep()
    for _, page in ipairs({ "style", "platestyle", "hud", "plates", "bars", "general" }) do
        ns.OpenPage(page) step(0.1)
        if page:find("style") then
            local used, n = {}, 0
            for _ = 0, 9 do
                for _, t in ipairs(ns.tiles) do if t.shown then click(t) step(0.05) assert(ns.db[page == "style" and "hud" or "plates"].style == t.style.key) if not used[t.style.key] then used[t.style.key] = true n = n + 1 end end end
                ns.options.scripts.OnMouseWheel(ns.options, -1)
            end
            assert(n == (page == "style" and 40 or 24), page .. n)
        end
        for scroll = 0, 6 do
            for i = 1, #ns.optionRows do
                local r = ns.optionRows[i]
                if r.shown and r.item.func and not r.item.label:find("Przesuwaj") then
                    if r.less.shown then click(r.less) step(0.05) click(r.more) click(r.more) click(r.less) else click(r) step(0.05) if vis(r) then click(r, "RightButton") end end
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
assert(ns.CopyProfile and BystanderViewDB.profiles["Ja - Icecrown"].hud.style == "ring") StaticPopupDialogs[POPUPS[1]].OnAccept() assert(BystanderViewDB.profiles["Ja - Icecrown"] == nil)
click(BystanderViewMinimapButton) assert(not ns.options.shown) click(BystanderViewMinimapButton) assert(ns.options.shown) click(BystanderViewMinimapButton, "RightButton") assert(ns.unlocked) click(BystanderViewMinimapButton, "RightButton") assert(not ns.unlocked)

--== Wylaczone moduly
-- przed: BystanderViewDB = { profiles = { ["Ja - Icecrown"] = { hud = { on = false }, plates = { on = false }, bars = { on = false } } } }
local ns = NS
assert(not ns.hud and not ns.samplePlate and not ns.bars.main) assert(PlayerFrame.parent == UIParent and MainMenuBar.parent == UIParent) assert(#CHAT == 0)
newPlate("X") step(1) for _, page in ipairs({ "style", "platestyle", "hud", "plates", "bars", "general" }) do ns.OpenPage(page) step(0.1) end
SlashCmdList.BYSTANDERVIEW("styl 2") SlashCmdList.BYSTANDERVIEW("ruch") SlashCmdList.BYSTANDERVIEW("test") SlashCmdList.BYSTANDERVIEW("reset")
