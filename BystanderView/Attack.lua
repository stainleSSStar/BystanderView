-- BystanderView - kto mnie atakuje: lista oraz znaki na nameplate'ach i ramkach
--
-- Skad wiadomo, ze potwor bije wlasnie ciebie:
--   jednostka   cel, focus, kursor, bossowie i cele grupy mowia wprost, kogo maja za cel i ile maja zagrozenia,
--   dziennik    ciosy i czary, ktore w ciebie trafily albo chybily (takze od potworow, ktorych nikt nie wybral),
--   nameplate   czerwona poswiata zagrozenia, ktora rysuje sama gra (patrz ns.PlateFoe).
local ADDON, ns = ...

local GetTime, pairs, ipairs, wipe, max, min, sin = GetTime, pairs, ipairs, wipe, math.max, math.min, math.sin
local floor = math.floor
local UnitExists, UnitGUID, UnitIsUnit, UnitName, UnitIsPlayer = UnitExists, UnitGUID, UnitIsUnit, UnitName, UnitIsPlayer
local band = bit.band

ns.defaults.attack = {
    on = true, plates = true, frames = true, list = true, anim = true, badge = 1, color = { 1, 0.12, 0.06 },
    claws = true,                                           -- na nameplate'ach: pazury i miekka poswiata wokol paska
    glow = true, glowColor = { 0.66, 0.14, 1 }, glowSize = 8, glowPower = 1, glowBeat = true,
    rows = 5, width = 170, height = 13, scale = 1,
}

local TICK = 0.1
local KEEP = 6                  -- tyle sekund po ostatnim ciosie potwor liczy sie jako atakujacy, gdy nie ma pewniejszych danych
local SEEN = 0.5                -- jednostka, ktora wlasnie widac, jest sprawdzana na nowo co TICK
local PLAYER, FRIEND = 0x400, 0x10          -- flagi dziennika walki
local ROW, HEAD = 17, 16        -- miejsce na nazwe nad paskiem, naglowek

local cfg, list
local foes = {}                 -- guid -> { name, class, unit, hp (0-1), since, ends }
ns.foes = foes

local FAKE = {
    { name = "Ghul", hp = 0.72, target = true }, { name = "Lodowy olbrzym", hp = 0.41 }, { name = "Lotr", class = "ROGUE", hp = 0.9 },
}

---------------------------------------------------------------------------
-- Dane
---------------------------------------------------------------------------
local function add(guid, name, seconds)
    local now = GetTime()
    local f = foes[guid]
    if not f then
        f = { since = now, ends = 0 }
        foes[guid] = f
    end
    f.name = name or f.name
    f.ends = max(f.ends, now + seconds)
    return f
end

-- Jednostki, ktore gra podaje wprost, i ich cele (targettarget itd.). "pettarget" i cele czlonkow
-- grupy nie maja celu w API 3.3.5a, wiec whom = nil i nie pytamy o niepoprawna nazwe jednostki.
local WATCH = {
    { "target", "targettarget" }, { "focus", "focustarget" }, { "mouseover", "mouseovertarget" }, { "pettarget" },
}
for i = 1, 4 do WATCH[#WATCH + 1] = { "boss" .. i, "boss" .. i .. "target" } end
for i = 1, 5 do WATCH[#WATCH + 1] = { "arena" .. i, "arena" .. i .. "target" } end
local PARTY, RAID = {}, {}
for i = 1, 4 do PARTY[i] = "party" .. i .. "target" end
for i = 1, 40 do RAID[i] = "raid" .. i .. "target" end

local function isMe(unit)
    return UnitIsUnit(unit, "player") or UnitHasVehicleUI("player") and UnitIsUnit(unit, "vehicle")
end

local done = {}                 -- w jednym przejsciu kazda jednostka raz, choc wielu graczy ma ten sam cel
local function check(unit, whom)
    local guid = UnitExists(unit) and UnitGUID(unit)
    if not guid or done[guid] then return end
    done[guid] = true
    local f, now = foes[guid], GetTime()
    if UnitIsDeadOrGhost(unit) then foes[guid] = nil return end
    local recent = f and f.hit and now - f.hit < KEEP        -- trafil cie niedawno, wiec bije, nawet gdy celuje w kogos innego
    if not UnitCanAttack("player", unit) and not recent then foes[guid] = nil return end
    local player = UnitIsPlayer(unit)
    if (UnitThreatSituation("player", unit) or 0) >= 2 or whom and isMe(whom) and (player or UnitAffectingCombat(unit)) then
        f = add(guid, UnitName(unit) or "?", SEEN)
    elseif f and not player and whom and UnitExists(whom) and not recent then
        foes[guid] = nil                    -- bije juz kogos innego i od dawna cie nie trafil; gracz moze bic takze tego, kogo nie ma za cel
        return
    end
    if not f then return end
    local top = UnitHealthMax(unit)
    f.hp = top > 0 and UnitHealth(unit) / top or nil
    if player then
        local _, class = UnitClass(unit)
        f.class = class
    end
end

local function scan(now)
    wipe(done)
    for _, w in ipairs(WATCH) do check(w[1], w[2]) end
    local raid = GetNumRaidMembers()
    for i = 1, raid do check(RAID[i]) end
    if raid == 0 then
        for i = 1, GetNumPartyMembers() do check(PARTY[i]) end
    end
    for guid, f in pairs(foes) do
        if f.ends <= now then foes[guid] = nil end
    end
end

-- Ciosy, czary i ich efekty w czasie wymierzone w ciebie. Kazde trafienie lub dzialajacy debuff znaczy,
-- ze potwor cie atakuje. Zdarzenia bez celu (na przyklad SPELL_CAST_START) nie dodaja nikogo nowego,
-- tylko trzymaja na liscie znanego juz atakujacego, az jego czar dojdzie.
local HITS = { SWING_DAMAGE = 1, SWING_MISSED = 1, RANGE_DAMAGE = 1, RANGE_MISSED = 1,
    SPELL_DAMAGE = 1, SPELL_MISSED = 1, SPELL_PERIODIC_DAMAGE = 1, SPELL_PERIODIC_MISSED = 1 }
local AURAS = { SPELL_AURA_APPLIED = 1, SPELL_AURA_REFRESH = 1, SPELL_AURA_APPLIED_DOSE = 1 }
local BUSY = { SPELL_CAST_START = 1, SPELL_CAST_SUCCESS = 1 }

local function onMe(dst)
    return dst == UnitGUID("player") or UnitHasVehicleUI("player") and dst == UnitGUID("vehicle")
end

local function struck(src, sname, sflags)
    local f = add(src, sname, KEEP)
    f.hit = GetTime()
    if not f.class and band(sflags or 0, PLAYER) > 0 then
        local _, class = GetPlayerInfoByGUID(src)
        f.class = class
    end
end

local function onLog(_, event, src, sname, sflags, dst, _, _, _, _, _, auraType)
    if event == "UNIT_DIED" or event == "UNIT_DESTROYED" then
        if src then foes[src] = nil end
        if dst then foes[dst] = nil end
    elseif BUSY[event] and src and band(sflags or 0, FRIEND) == 0 then
        local f = foes[src]
        -- czar w drodze trzyma znanego atakujacego; SPELL_CAST_SUCCESS liczy sie tylko, gdy czar leci w ciebie
        if f and (event == "SPELL_CAST_START" or onMe(dst)) then f.ends = max(f.ends, GetTime() + KEEP) end
    elseif src and sname and src ~= dst and band(sflags or 0, FRIEND) == 0 and onMe(dst) then
        if HITS[event] or AURAS[event] and auraType == "DEBUFF" then
            struck(src, sname, sflags)
        end
    end
end

---------------------------------------------------------------------------
-- Dla pozostalych modulow
---------------------------------------------------------------------------
local function fake() return ns.testing or ns.unlocked end
local function on(what) return cfg and cfg.on and cfg[what] end

-- Uderzenie serca: 1 w chwili uderzenia, potem szybko gasnie.
local BEAT, PING = 0.8, 1.2
local function beat(now) return math.exp(-5 * (now % BEAT) / BEAT) end

local function auraPower(now) return cfg.glowPower * (cfg.glowBeat and 0.6 + 0.4 * beat(now) or 1) end

-- Kolor i sila poswiaty: bije razem z pazurami, wiec odroznia sie od spokojnego pulsu celu.
function ns.FoeGlow()
    local c = cfg.color
    return c[1], c[2], c[3], cfg.anim and 0.55 + 0.45 * beat(GetTime()) or 1
end

-- Miekka poswiata wokol nameplate'a: wystaje o tyle pikseli, ile ustawi gracz, i lezy pod calym paskiem.
function ns.NewFoeAura(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetFrameLevel(p:GetFrameLevel())                      -- pod paskiem, ktory jest o poziom wyzej
    f.tex = f:CreateTexture(nil, "BACKGROUND")              -- miekka poswiata stylow z ozdobami
    f.tex:SetAllPoints(f)
    f.tex:Hide()
    f:Hide()
    return f
end

function ns.ShapeFoeAura(f, bar, height)
    local c, size = cfg.glowColor, cfg.glowSize
    local style = bar.style
    f:ClearAllPoints()
    if style and style.trim then
        -- Style z ozdobami poza paskiem: zamiast prostokatnej ramki (przecinala ozdoby i wygladala jak
        -- rozmazany prostokat) swieci powiekszona tekstura _s tego stylu, wiec poswiata idzie za ksztaltem.
        local px, py = bar.px or 0, bar.py or 0
        f:SetPoint("TOPLEFT", bar, "TOPLEFT", -(px + size), py + size)
        f:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", px + size, -(py + size))
        f:SetBackdrop(nil)
        f.tex:SetTexture(ns.MEDIA .. style.key .. "_s")
        f.tex:SetBlendMode("ADD")
        f.tex:Show()
    else
        local under = min(3, height * 0.25)                 -- wchodzi pod pasek, zeby przy ozdobnych ksztaltach nie bylo szpary
        f:SetPoint("TOPLEFT", bar, "TOPLEFT", -size, size)
        f:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", size, -size)
        f:SetBackdrop({ edgeFile = ns.MEDIA .. "aura", edgeSize = size + under })
        f:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        if f.tex then f.tex:Hide() end
    end
    if f.tex then f.tex:SetVertexColor(c[1], c[2], c[3], 0.6) end
end

function ns.ShowFoeAura(f, on, style)
    if on and cfg.glow then f:Show() else f:Hide() end
end

-- Poswiata samego paska na nameplacie. Przy wlaczonej poswiacie wokol bierze jej kolor: ma ksztalt stylu,
-- a czarny cien pod paskiem przygaszalby wybrany kolor.
function ns.PlateGlow()
    if not cfg.glow then return ns.FoeGlow() end
    local c = cfg.glowColor
    return c[1], c[2], c[3], auraPower(GetTime())
end

-- Kolor nazwy atakujacego: rozjasniony kolor tego, co go zaznacza.
function ns.FoeName()
    local c = cfg.glow and cfg.glowColor or cfg.color
    return 0.5 + c[1] / 2, 0.5 + c[2] / 2, 0.5 + c[3] / 2
end

-- Znak pazurow. size: wysokosc w jednostkach rodzica.
function ns.FoeBadge(t, size)
    local c = cfg.color
    for _, v in ipairs({ t, t.ping }) do
        v:SetVertexColor(c[1], c[2], c[3])
        v:SetWidth(size * cfg.badge)
        v:SetHeight(size * cfg.badge)
    end
    t.size = size * cfg.badge
end

function ns.ShowFoeBadge(t, on)
    if on then
        if not t:IsShown() then t.since = GetTime() end
        t:Show()
    else
        t:Hide()
        t.ping:Hide()
    end
end

-- Co klatke. Pazury spadaja z rozmachem, gdy potwor zaczyna atakowac, potem bija jak serce i rozchodzi sie
-- od nich fala. Kazdy cios, ktory trafil do dziennika walki, dodaje im zamach. guid moze byc nieznany.
function ns.AnimateFoe(t, now, guid)
    if not t:IsShown() then return end
    local k = 1
    if cfg.anim then
        local f = guid and foes[guid]
        local born, hit = now - (t.since or 0), f and f.hit and now - f.hit or 9
        k = 1 + 0.16 * beat(now) + 1.3 * max(0, 1 - born / 0.25) + 0.45 * max(0, 1 - hit / 0.3)
        local way = now % PING / PING
        t.ping:SetWidth(t.size * (1 + way))
        t.ping:SetHeight(t.size * (1 + way))
        t.ping:SetAlpha(0.7 * (1 - way) ^ 2)
        t.ping:Show()
    else
        t.ping:Hide()
    end
    t:SetWidth(t.size * k)
    t:SetHeight(t.size * k)
end

function ns.NewFoeBadge(parent)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetTexture(ns.MEDIA .. "attack")
    t:Hide()
    t.ping = parent:CreateTexture(nil, "ARTWORK")
    t.ping:SetTexture(ns.MEDIA .. "attack")
    t.ping:SetBlendMode("ADD")
    t.ping:SetPoint("CENTER", t, "CENTER")
    t.ping:Hide()
    return t
end

function ns.AnimateFoeAura(f, now)
    if f:IsShown() then f:SetAlpha(auraPower(now)) end
end

-- Czy ramka tej jednostki ma sie swiecic. Cel celu swieci takze wtedy, gdy to ty, a cel cie bije.
function ns.UnitFoe(unit)
    if not on("frames") or not UnitExists(unit) then return end
    if foes[UnitGUID(unit)] then return true end
    return unit == "targettarget" and UnitExists("target") and foes[UnitGUID("target")] and isMe(unit) or nil
end

-- Nameplate'y bez znanego GUID-u: potwory o tej samej nazwie. Zaznaczamy je dopiero, gdy atakuje tyle
-- potworow o tej nazwie, ile widac takich nameplate'ow. Inaczej nie wiadomo, ktory to.
local loose, known = {}, {}     -- nazwa -> nierozpoznani atakujacy bez nierozpoznanych nameplate'ow
function ns.CountFoes(plates)
    if not on("plates") then return end
    wipe(loose)
    wipe(known)
    for plate, p in pairs(plates) do
        if plate:IsShown() and p.label then
            if p.guid then known[p.guid] = true elseif not p.friend then loose[p.label] = (loose[p.label] or 0) - 1 end
        end
    end
    for guid, f in pairs(foes) do
        if not known[guid] and loose[f.name] then loose[f.name] = loose[f.name] + 1 end
    end
end

function ns.PlateFoe(p, hp)
    if not on("plates") or p.friend then return end
    -- 3.3.5a: czerwona poswiata = masz aggro (potwor cie atakuje), pomaranczowa = wysokie zagrozenie,
    -- zolta = walka z kims innym. Poza walka gra potrafi zostawic stara poswiate na nameplacie,
    -- dlatego kolor liczymy tylko w walce i tylko czysta czerwien.
    local red
    if p.threat:IsShown() and UnitAffectingCombat("player") then
        local r, g, b = p.threat:GetVertexColor()
        red = r > 0.9 and g < 0.35 and b < 0.35
    end
    local f = p.guid and foes[p.guid]
    if red and p.guid and p.label then
        f = add(p.guid, p.label, SEEN)      -- gra sama mowi, ze ten nameplate nalezy do kogos, kto cie bije
    end
    if f then
        f.hp = hp                           -- lista zna wtedy zycie potwora, ktorego nikt nie ma za cel
        return true
    end
    if red then return true end             -- nameplate bez znanego GUID-u: znaczymy go, ale nie da sie go dopisac do listy
    return nil                              -- bez GUID-u i bez czerwonej poswiaty nie zgadujemy (obce potwory nie swieca)
end

---------------------------------------------------------------------------
-- Lista
---------------------------------------------------------------------------
local sorted = {}
local function before(a, b)
    if a.since ~= b.since then return a.since < b.since end
    return (a.name or "") < (b.name or "")
end

---------------------------------------------------------------------------
-- Punkty kombinacji na wierszu wroga: swiecacy napis "Combo 1x", "Combo 2x"...
-- Napis jest na wierszu celu (tego, ktorego punkty dotyczą). Oryginalne punkty
-- kombinacji Blizzarda (ComboFrame) sa ukryte, a kulki HUD-a zostaja bez zmian.
---------------------------------------------------------------------------
local COMBO = "Combo %dx"
local POP, FLASH = 0.34, 0.5       -- czas skoku wielkosci i przeblysku po zmianie liczby punktow

local function newComboText(parent, bar)
    local c = CreateFrame("Frame", nil, parent)
    c:SetWidth(150)
    c:SetHeight(24)
    c:SetPoint("CENTER", bar, "CENTER", 0, 0)      -- na pasku wiersza wroga
    c.glow = c:CreateTexture(nil, "ARTWORK")        -- miekka poswiata pod napisem
    c.glow:SetTexture(ns.MEDIA .. "mist")
    c.glow:SetBlendMode("ADD")
    c.glow:SetPoint("CENTER")
    c.text = ns.Text(c, 14, "CENTER", true)         -- kolor i jasnosc ida za liczba punktow i blyskiem
    c.text:SetPoint("CENTER")
    c.shine = ns.Text(c, 14, "CENTER", true)        -- bialy przeblysk na wierzchu
    c.shine:SetPoint("CENTER")
    c.shine:SetTextColor(1, 0.97, 0.8)
    c.shine:SetAlpha(0)
    c.n, c.at = 0, -10
    c:Hide()
    return c
end

-- Czcionka i obrys z wygladu HUD-a, kolor z kolorow punktow kombinacji.
local function sizeCombo(c)
    local w = max(40, c.text:GetStringWidth() * 1.5)
    c.gw, c.gh = w, (c.size or 14) * 1.7
    c.glow:SetWidth(c.gw)
    c.glow:SetHeight(c.gh)
end

local function dressCombo(c)
    local hlook = ns.db.hud.look
    local size = max(11, cfg.height + 1)
    ns.SetFont(c.text, hlook, size)
    ns.SetFont(c.shine, hlook, size)
    c.size = size
    c.glow:SetVertexColor(unpack(c.n == 5 and hlook.colors.comboFull or hlook.colors.combo))
    sizeCombo(c)
end

local function hideCombo(c)
    if c:IsShown() then c:Hide() end
    c.n = 0
    c:SetScale(1)                       -- bez resztek animacji poprzedniego wroga w tym wierszu
    c.shine:SetAlpha(0)
    c.glow:SetAlpha(0)
end

local function setCombo(c, n, now)
    if n <= 0 then hideCombo(c) return end
    if c.n ~= n then
        c.up = n > (c.n or 0)
        c.n, c.at = n, now
        local text = COMBO:format(n)
        c.text:SetText(text)
        c.shine:SetText(text)
        sizeCombo(c)
        if not c:IsShown() then c:Show() end
    end
end

-- Co klatke: skok wielkosci (w gore wiekszy, w dol mniejszy), bialy przeblysk i pulsujaca poswiata.
local function animateCombo(c, now)
    if not c or not c:IsShown() then return end
    local hlook = ns.db.hud.look
    local t = now - (c.at or 0)
    local k = max(0, 1 - t / POP)
    c:SetScale(c.up and 1 + 0.42 * k * k or 1 - 0.16 * sin(k * math.pi))
    local f = max(0, 1 - t / FLASH)
    local flash = f * f
    local col = c.n == 5 and hlook.colors.comboFull or hlook.colors.combo
    local r, g, b = col[1], col[2], col[3]
    c.text:SetTextColor(r + (1 - r) * flash * 0.85, g + (1 - g) * flash * 0.85, b + (1 - b) * flash * 0.85)
    c.shine:SetAlpha(flash * 0.9)
    local pulse = 0.72 + 0.28 * sin(now * 4.2)
    c.glow:SetVertexColor(r, g, b)
    c.glow:SetAlpha(min(1, 0.5 * pulse + 0.62 * flash))
    c.glow:SetWidth((c.gw or 60) * (1 + 0.18 * flash))
    c.glow:SetHeight((c.gh or 28) * (1 + 0.3 * flash))
end

local function newRow()
    local r = CreateFrame("Frame", nil, list)
    r.bar = ns.NewBar(r)
    r.bar:SetPoint("BOTTOMLEFT")
    local top = CreateFrame("Frame", nil, r)
    top:SetAllPoints()
    top:SetFrameLevel(r.bar:GetFrameLevel() + 3)
    r.badge = ns.NewFoeBadge(top)
    r.name = ns.Text(top, 12, "LEFT", true)
    r.hp = ns.Text(top, 11, "RIGHT", true)
    r.combo = newComboText(top, r.bar)              -- napis punktow kombinacji na wierszu celu
    return r
end

local function shapeRow(r, i)
    local w, h, look = cfg.width, cfg.height, ns.db.hud.look
    r:SetWidth(w)
    r:SetHeight(h + ROW)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 0, -HEAD - (i - 1) * (h + ROW + 4))
    r.bar:Dress(ns.db.hud)
    r.bar:Shape(ns.FlatStyle(ns.db.hud.style), w, h, false, false)
    ns.FoeBadge(r.badge, 15)
    r.badge:ClearAllPoints()
    r.badge:SetPoint("CENTER", r, "TOPLEFT", 8, -8)
    ns.SetFont(r.name, look, 12)
    ns.SetFont(r.hp, look, 11)
    dressCombo(r.combo)
    r.name:SetHeight(13)
    r.name:SetWidth(w - 62)
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", 18, -2)
    r.hp:ClearAllPoints()
    r.hp:SetPoint("TOPRIGHT", -2, -2)
end

local function drawRow(r, f)
    local c = f.class and RAID_CLASS_COLORS[f.class]
    if c then r.bar:Tint(c.r, c.g, c.b) else r.bar:Tint(unpack(ns.db.hud.look.colors.enemy)) end
    if r.who ~= f then                              -- inny potwor w tym wierszu: bez sladu po stracie zycia
        r.who = f
        r.bar:Value(f.hp or 1)
        r.bar:Settle()
        hideCombo(r.combo)                          -- napis startuje od nowa dla nowego wroga
    end
    r.bar:Value(f.hp or 1)
    r.bar:SetAlpha(f.hp and 1 or 0.55)              -- zycie nieznane
    r.name:SetText(f.name)
    r.hp:SetText(f.hp and math.floor(f.hp * 100 + 0.5) .. "%" or "")
    if f.target then r.bar:Halo(ns.FoeGlow()) else r.bar:Halo() end
    r.badge:Show()
    r:Show()
end

local function draw()
    wipe(sorted)
    if on("list") then
        if fake() then
            for i, f in ipairs(FAKE) do sorted[i] = f end
        else
            local target = UnitExists("target") and UnitGUID("target")
            for guid, f in pairs(foes) do
                f.target = guid == target
                sorted[#sorted + 1] = f
            end
            table.sort(sorted, before)
        end
    end
    local n = #sorted
    local shown = min(n, cfg.rows)
    if shown > 0 then
        for i = 1, n do
            if sorted[i].target and i > shown then    -- cel zawsze widoczny, nawet przy dlugiej liscie
                sorted[shown] = sorted[i]
                break
            end
        end
    end
    local targetRow
    for i = 1, shown do
        if not list.rows[i] then
            list.rows[i] = newRow()
            shapeRow(list.rows[i], i)
        end
        drawRow(list.rows[i], sorted[i])
        if sorted[i].target then targetRow = list.rows[i] end      -- wiersz, na ktorym pokazuja sie punkty kombinacji
    end
    for i = shown + 1, #list.rows do list.rows[i]:Hide() end
    list.targetRow = targetRow
    list.head:SetText(n > 0 and "Atakuja cie: |cffffffff" .. n .. "|r" or "")
end

local comboRow                     -- wiersz, ktory teraz pokazuje napis punktow kombinacji
local function drawCombo(now)
    local n = fake() and 3 or GetComboPoints(UnitHasVehicleUI("player") and "vehicle" or "player", "target") or 0
    local row = list.targetRow
    if n <= 0 or not row or not row:IsShown() then
        if comboRow then hideCombo(comboRow.combo) comboRow = nil end
        return
    end
    if comboRow ~= row then
        if comboRow then hideCombo(comboRow.combo) end
        comboRow = row
    end
    setCombo(row.combo, n, now)
end

local acc = 0
local function onUpdate(_, elapsed)
    local now = GetTime()
    animateCombo(comboRow and comboRow.combo, now)
    if ns.db.hud.fx then
        for _, r in ipairs(list.rows) do
            if r:IsShown() then r.bar:Animate(now, elapsed) end
        end
    end
    acc = acc + elapsed
    if acc < TICK then return end
    acc = 0
    if cfg.on then scan(now) end
    draw()
    drawCombo(now)
end

local function size() return cfg.width * cfg.scale, (HEAD + cfg.rows * (cfg.height + ROW + 4)) * cfg.scale end

local function num(v, d, low, high)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return d end
    return ns.Clamp(v, low, high)
end

-- Czcionka, kolory i uklad wierszy ida za wygladem HUD-u (wolane z ns.ApplyHud).
function ns.RefreshAttackLook()
    if not list then return end
    for i, r in ipairs(list.rows) do shapeRow(r, i) end
    if comboRow and comboRow.combo then dressCombo(comboRow.combo) end
end

-- Blizzardowe punkty kombinacji sa ukryte tylko wtedy, gdy mamy czym je zastapic:
-- kulkami HUD-u albo napisem na wierszu celu na liscie.
function ns.SyncComboFrame()
    if not ComboFrame then return end
    local hud, a = ns.db.hud, ns.db.attack or cfg
    local hide = hud.on and hud.points or a.on and a.list
    ns.Secure("blizzardcombo", function() if ComboFrame then ns.Banish(ComboFrame, hide) end end)
end

function ns.ApplyAttack()
    cfg = ns.db.attack
    cfg.rows = floor(num(cfg.rows, 5, 1, 12) + 0.5)         -- uszkodzony zapis nie wywala rysowania
    cfg.width = floor(num(cfg.width, 170, 90, 320) + 0.5)
    cfg.height = floor(num(cfg.height, 13, 5, 24) + 0.5)
    cfg.scale = num(cfg.scale, 1, 0.5, 2)
    if not cfg.on then wipe(foes) end
    local w, h = size()
    list:SetWidth(w / cfg.scale)
    list:SetHeight(h / cfg.scale)
    list:SetScale(cfg.scale)
    ns.Place(list, "attack", cfg.scale)
    ns.SetFont(list.head, ns.db.hud.look, 12)
    list.head:SetTextColor(unpack(cfg.color))
    for i, r in ipairs(list.rows) do shapeRow(r, i) end
    draw()
    ns.SyncComboFrame()
    ns.ApplyPlates()
    ns.ApplyHud()
end

function ns.InitAttack()
    cfg = ns.db.attack
    ns.AddElement({ key = "attack", name = "Kto atakuje", page = "attack", group = "main", center = true, default = { "CENTER", -490, 20 },
        size = size, apply = ns.ApplyAttack, off = function() return not (cfg.on and cfg.list) end,
        scale = function(delta)
            cfg.scale = ns.Clamp(cfg.scale + delta * 0.05, 0.5, 2)
            ns.ApplyAttack()
        end })
    list = CreateFrame("Frame", "BystanderViewAttackers", UIParent)
    list:SetFrameStrata("LOW")
    list.rows = {}
    list.head = ns.Text(list, 12, "LEFT", true)
    list.head:SetPoint("TOPLEFT", 2, -1)
    ns.attackers = list
    ns.On("COMBAT_LOG_EVENT_UNFILTERED", function(...) if cfg.on then onLog(...) end end)
    ns.On("PLAYER_ENTERING_WORLD PLAYER_REGEN_ENABLED", function() wipe(foes) end)
    list:SetScript("OnUpdate", onUpdate)
    ns.ApplyAttack()
end
