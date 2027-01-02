-- BystanderView - okno opcji, wybor stylu, przycisk przy minimapie i komendy
local ADDON, ns = ...

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local ROW_H, ROWS, TOP = 21, 19, 56
local WIDTH, HEIGHT, LEFT, SIDE = 600, 486, 128, 260     -- SIDE: szerokosc panelu podgladu

local win
local rows, tiles, tabs = {}, {}, {}
local page, offset = "style", 0
local current = "main"          -- pasek na stronie "Paski akcji"
local copyFrom = 1
local part, filter = "style", 1     -- na stronach stylow: ktory pasek zmieniamy i co pokazac
local setFor, setAt = "both", 1     -- na stronie zestawow: dokad wczytac i ktory wlasny
local peek = "hud"                  -- podglad na stronie zestawow
local group, spot = "bars", "main"  -- na stronie polozenia: lista i element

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

-- fmt: true = procenty, funkcja = wlasny zapis wartosci
local function number(t, key, label, low, high, step, after, fmt)
    local v = t[key]
    local item = { label = label, kind = "number", at = (v - low) / (high - low), low = low, high = high,
        text = type(fmt) == "function" and fmt(v) or fmt and ("%d%%"):format(v * 100 + 0.5) or ("%g"):format(v) }
    function item.set(to)
        to = tonumber(to)
        if not to or to ~= to or to == math.huge or to == -math.huge then return end
        to = ns.Clamp(floor(to / step + 0.5) * step, low, high)
        to = floor(to * 1000 + 0.5) / 1000                  -- bez ogonkow zmiennoprzecinkowych w zapisie
        if to == t[key] then return end
        t[key] = to
        if after then after() end
        return true
    end
    function item.func(delta) item.set(t[key] + delta * step) end
    function item.typed(v) item.set(fmt == true and v / 100 or v) end
    return item
end

-- X i Y elementu: srodek elementu wzgledem srodka ekranu, dla czesci HUD-a przesuniecie od miejsca ze stylu.
local function axis(key, up)
    local far, high = ns.Reach(key)
    local x, y = ns.Where(key)
    local v, top = up and y or x, up and high or far
    local item = { label = up and "Y  (w gore)" or "X  (w prawo)", kind = "number", low = -top, high = top,
        at = (v + top) / (2 * top), text = ("%d"):format(floor(v + 0.5)) }
    function item.func(delta) return ns.Shift(key, up and 0 or delta, up and delta or 0) end
    function item.set(to)
        local x, y = ns.Where(key)
        return item.func(to - (up and y or x))
    end
    item.typed = item.set
    return item
end

-- Lewy klik otwiera probnik kolorow gry, prawy przywraca kolor domyslny.
local draw
local function color(t, key, label, base, after)
    local c = t[key]
    local function set(r, g, b)
        c[1], c[2], c[3] = r, g, b
        if after then after() end
        if win:IsShown() then draw() end
    end
    return { label = label, kind = "color", color = c, func = function(delta)
        if delta < 0 then
            local f = ColorPickerFrame                     -- zamknij otwarty probnik, zeby Cancel nie cofnal resetu
            if f then
                f:Hide()
                f.func = function() end
                f.cancelFunc = nil
            end
            set(unpack(base[key]))
            return
        end
        local f, r, g, b = ColorPickerFrame, c[1], c[2], c[3]
        f:Hide()
        f.func = function() end                 -- ustawienie koloru startowego tez wywoluje func
        f.hasOpacity, f.opacityFunc = nil, nil
        f.cancelFunc = function() set(r, g, b) end
        f:SetColorRGB(r, g, b)
        f.func = function() set(f:GetColorRGB()) end
        f:Show()
    end }
end

local RELOAD = "Zmiana modulow dziala po przeladowaniu interfejsu."

---------------------------------------------------------------------------
-- Strony
---------------------------------------------------------------------------
local PAGES = {
    { key = "place", name = "Polozenie" },
    { key = "sets", name = "Zestawy" },
    { key = "style", name = "Style HUD-a" },
    { key = "hudlook", name = "Wyglad HUD-a" },
    { key = "hud", name = "HUD" },
    { key = "platestyle", name = "Style nameplate'ow" },
    { key = "platelook", name = "Wyglad plate'ow" },
    { key = "plates", name = "Nameplate'y" },
    { key = "attack", name = "Kto atakuje" },
    { key = "bars", name = "Paski akcji" },
    { key = "chatstyle", name = "Style czatu" },
    { key = "chat", name = "Czat" },
    { key = "loot", name = "Loot" },
    { key = "bags", name = "Torby i bank" },
    { key = "general", name = "Ogolne" },
}
local build = {}

---------------------------------------------------------------------------
-- Polozenie
---------------------------------------------------------------------------
local function unlock(what)
    ns.SetUnlocked(true, what)
    if ns.unlocked then win:Hide() end
end

function build.place()
    local out = {
        head("Mysza"),
        button("Przesuwaj paski akcji, HUD i ramki", function() unlock() end),
    }
    local function add(item) out[#out + 1] = item end
    if ns.hud then add(button("Przesuwaj czesci HUD-a osobno", function() unlock("parts") end)) end
    add(check(ns.db, "grid", "Przyciagaj do siatki co 5 pikseli"))
    add(head("Dokladnie, w pikselach"))
    local groups, names = {}, { { "bars", "paski akcji" }, { "main", "HUD, ramki, czat, loot, torby" }, { "player", "HUD: twoja strona" }, { "target", "HUD: strona celu" } }
    local lists = {}
    for _, e in ipairs(ns.elements) do
        if not lists[e.group] then lists[e.group] = {} end
        table.insert(lists[e.group], { e.key, e.name })
    end
    for _, g in ipairs(names) do
        if lists[g[1]] then groups[#groups + 1] = g end
    end
    if #groups == 0 then
        add(note("Wszystkie moduly sa wylaczone, patrz strona Ogolne."))
        return out
    end
    if not lists[group] then group = groups[1][1] end
    local list, found = lists[group], nil
    for _, v in ipairs(list) do found = found or v[1] == spot end
    if not found then spot = list[1][1] end
    local choice = { group = group, spot = spot }
    add(pick(choice, "group", "Pokaz", groups, function() group = choice.group end))
    add(pick(choice, "spot", "Element", list, function() spot = choice.spot end))
    add(axis(spot))
    add(axis(spot, true))
    for _, e in ipairs(ns.elements) do
        if e.key == spot then
            if e.scale then
                add(button("Wieksze", function() e.scale(1) end))
                add(button("Mniejsze", function() e.scale(-1) end))
            end
            if e.off and e.off() then add(note(e.why or "Ten element jest teraz wylaczony.")) end
        end
    end
    add(button("Cofnij polozenie tego elementu", function() ns.ResetPosition(spot) end))
    if group == "player" or group == "target" then
        add(note("Napisy na poziomych paskach i kulach ida razem z paskiem."))
        add(note("Klikanie postaci: na lukach przy liczbie zycia, inaczej na pasku zycia."))
    end
    add(head("Wszystko"))
    add(button("Przywroc polozenie wszystkich elementow", ns.ResetPositions))
    return out
end

---------------------------------------------------------------------------
-- Zestawy
---------------------------------------------------------------------------
function build.sets()
    local out = {}
    local function add(item) out[#out + 1] = item end
    local choice = { which = setFor, own = setAt }
    add(pick(choice, "which", "Wczytuj do", { { "both", "wszystkiego" }, { "hud", "HUD-a" }, { "plates", "nameplate'ow" }, { "chat", "czatu" } }, function()
        setFor = choice.which
        if setFor ~= "both" and ns[setFor] then peek = setFor end     -- wylaczony modul nie blokuje podgladu
    end))
    if ns.undo then add(button("Cofnij ostatnia zmiane zestawu", ns.Undo)) end
    add(head("Moje zestawy"))
    add(button("Zapisz obecny wyglad jako nowy zestaw", function() StaticPopup_Show("BYSTANDERVIEW_SAVE") end))
    local names = ns.SetNames()
    if #names > 0 then
        setAt = ns.Clamp(setAt, 1, #names)
        choice.own = setAt
        local list = {}
        for i, name in ipairs(names) do list[i] = { i, name } end
        add(pick(choice, "own", "Zestaw", list, function() setAt = choice.own end))
        add(button("Wczytaj: " .. names[setAt], function() ns.UseSet(BystanderViewDB.sets[names[setAt]], setFor) end))
        add(button("Zastap obecnym wygladem: " .. names[setAt], function() ns.SaveSet(names[setAt]) end))
        add(button("Usun: " .. names[setAt], function()
            ns.dropping = names[setAt]
            StaticPopup_Show("BYSTANDERVIEW_DROP", ns.dropping)
        end))
    end
    add(head("Gotowe zestawy (klik wczytuje)"))
    for _, t in ipairs(ns.themes) do add(button(t.name, function() ns.UseSet(t, setFor) end)) end
    return out
end

---------------------------------------------------------------------------
-- Wyglad: czesc wspolna i ustawienia modulu
---------------------------------------------------------------------------
local PIPS = { { "pip", "kule" }, { "pipgem", "romby" }, { "pipsquare", "kwadraty" }, { "pipstar", "gwiazdy" }, { "pipdrop", "krople" },
    { "pipskull", "czaszki" }, { "pipbar", "kreski" } }
local MARKS = { { "none", "tylko poswiata" }, { "mark_arrow", "groty" }, { "mark_chevron", "podwojne groty" }, { "mark_bracket", "nawiasy" },
    { "mark_blade", "ostrza" }, { "mark_gem", "romby" } }
local function every(v) return v == 0 and "wylaczony" or ("co %g s"):format(v) end

local function lookRows(module, go)
    local cfg, base = ns.db[module], ns.defaults[module].look
    local t = cfg.look
    local out = {}
    local function add(...)
        for i = 1, select("#", ...) do out[#out + 1] = select(i, ...) end
    end
    local function colors(...)
        for i = 1, select("#", ...), 2 do
            local key, label = select(i, ...)
            add(color(t.colors, key, label, base.colors, go))
        end
    end

    add(head("Wypelnienie paskow"),
        pick(t, "gradient", "Przejscie koloru", { { "none", "brak" }, { "dark", "ciemny poczatek" }, { "light", "jasny koniec" }, { "color", "drugi kolor" } }, go))
    if t.gradient ~= "none" then add(number(t, "blend", "Sila przejscia", 0, 1, 0.05, go, true)) end
    if t.gradient == "color" then add(color(t, "color2", "Drugi kolor", base, go)) end
    add(number(t, "sat", "Nasycenie kolorow", 0, 2, 0.05, go, true),
        number(t, "bright", "Jasnosc kolorow", 0.4, 1.6, 0.05, go, true),
        number(t, "tone", "Kolor w pustej czesci paska", 0, 0.6, 0.02, go, true),
        head("Polysk, tlo i cien"),
        number(t, "gloss", "Polysk", 0, 1, 0.05, go, true),
        number(t, "back", "Krycie tla", 0, 1, 0.05, go, true),
        number(cfg, "shadow", "Sila cienia lub poswiaty", 0, 1, 0.05, go, true),
        pick(t, "halo", "Wokol paska", { { "style", "wedlug stylu" }, { "shadow", "czarny cien" }, { "glow", "poswiata paska" } }, go),
        head("Ramka i ozdoby"))
    local main = ns.StyleOf(cfg.style)
    local trim = main.trim or ns.PartStyle(main, t.cast, "cast").trim or t.power and ns.PartStyle(main, t.power, "power").trim
    if trim then
        add(pick(t, "frame", "Kolor ramki", { { "own", "wedlug stylu" }, { "tint", "wybrany" }, { "bar", "jak pasek" } }, go))
        if t.frame == "tint" then add(color(t, "frameColor", "Wybrany kolor ramki", base, go)) end
        add(number(t, "trim", "Krycie ramki", 0, 1, 0.05, go, true))
        if main.glow or ns.PartStyle(main, t.cast, "cast").glow or t.power and ns.PartStyle(main, t.power, "power").glow then
            add(number(t, "shine", "Swiatla ozdob", 0, 1, 0.05, go, true))
        end
    else
        add(note("Ten styl nie ma osobnej ramki. Maja ja style z filtra \"z ramka\"."))
    end
    add(head("Efekty"), check(cfg, "fx", "Efekty wlaczone", go))
    if cfg.fx then
        add(check(t, "ghost", "Slad po straconym zyciu", go))
        if t.ghost then add(color(t, "ghostColor", "Kolor sladu", base, go)) end
        add(number(t, "spark", "Swiatlo na koncu paska", 0, 1, 0.05, go, true),
            check(t, "pulse", "Puls przy malej ilosci zycia", go),
            number(t, "sweep", "Przebiegajacy odblask", 0, 12, 0.5, go, every))
    end
    local faces = {}
    for i, f in ipairs(ns.FONTS) do faces[i] = { f[1], f[2] } end
    add(head("Napisy"), pick(t, "face", "Czcionka", faces, go), pick(t, "outline", "Obrys liter", ns.OUTLINES, go))
    return out, add, colors, t, base, main
end

function build.hudlook()
    if not ns.hud then return { note("Modul HUD jest wylaczony. Wlacza sie go na stronie HUD.") } end
    local cfg, go = ns.db.hud, ns.ApplyHud
    local out, add, colors, t, base, main = lookRows("hud", go)
    add(number(cfg, "font", "Wielkosc napisow", 8, 24, 1, go),
        number(t, "textX", "Napisy: w bok od postaci", -200, 200, 2, go),
        number(t, "textY", "Napisy: w gore", -200, 200, 2, go),
        head("Proporcje"))
    if main.kind == "bar" then add(number(t, "length", "Dlugosc paskow", 0.4, 1.8, 0.05, go, true)) end
    if main.kind ~= "side" then
        add(number(t, "health", main.kind == "orb" and "Wielkosc kuli zycia" or "Grubosc paska zycia", 0.4, 2, 0.05, go, true),
            number(t, "second", main.kind == "orb" and "Wielkosc kuli mocy" or "Grubosc paska mocy", 0.4, 2, 0.05, go, true),
            number(t, "third", "Grubosc paska rzucania", 0.4, 2, 0.05, go, true))
    end
    add(number(t, "space", "Dodatkowy odstep miedzy paskami", -10, 40, 1, go),
        number(t, "aura", "Wielkosc ikon buffow celu", 12, 40, 1, go),
        head("Punkty kombinacji, runy, totemy"),
        pick(t, "pip", "Ksztalt", PIPS, go),
        number(t, "pipSize", "Wielkosc", 10, 40, 1, go),
        number(t, "pipGap", "Odstep", -8, 20, 1, go),
        head("Kolory (prawy klik: domyslny)"))
    colors("health", "Zycie, gdy wybrany jest jeden kolor", "friend", "Przyjazny", "neutral", "Neutralny", "enemy", "Wrogi",
        "mana", "Mana", "rage", "Szal", "energy", "Energia", "runic", "Moc runiczna", "focus", "Skupienie peta",
        "cast", "Rzucanie", "solid", "Rzucanie, ktorego nie da sie przerwac", "combo", "Punkty kombinacji", "comboFull", "Piec punktow")
    add(button("Przywroc domyslny wyglad HUD-a", function() ns.ResetLook("hud") end))
    return out
end

function build.platelook()
    if not ns.plates then return { note("Modul nameplate'ow jest wylaczony. Wlacza sie go na stronie Nameplate'y.") } end
    local go = ns.ApplyPlates
    local out, add, colors, t, base = lookRows("plates", go)
    add(pick(t, "name", "Nazwa", { { "top", "nad paskiem" }, { "inside", "na pasku" }, { "none", "ukryta" } }, go))
    if t.name == "top" then
        add(number(t, "nameSize", "Wielkosc nazwy", 7, 24, 1, go), number(t, "nameY", "Odstep nazwy od paska", -6, 24, 1, go))
    end
    if ns.db.plates.percent then
        add(pick(t, "value", "Liczba na pasku", { { "percent", "procent" }, { "value", "wartosc" }, { "both", "wartosc i procent" } }, go))
        if t.name ~= "inside" then add(pick(t, "valueAt", "Polozenie liczby", { { "CENTER", "srodek" }, { "LEFT", "lewa" }, { "RIGHT", "prawa" } }, go)) end
    end
    local dragon = t.rank == "dragon" or t.rank == "both"
    add(head("Elite, rare i bossy"),
        pick(t, "rank", "Oznaczenie", { { "dragon", "smok (jak w grze)" }, { "text", "napis" }, { "both", "smok i napis" }, { "none", "brak" } }, go))
    if dragon then
        add(pick(t, "rankAt", "Miejsce smoka", { { "right", "obok paska" }, { "name", "przed nazwa" } }, go),
            number(t, "rankSize", "Wielkosc smoka", 0.5, 2.5, 0.1, go, true))
    end
    add(pick(t, "rankGlow", "Poswiata paska", { { "rare", "tylko rare" }, { "all", "elite, rare i bossy" }, { "none", "brak" } }, go),
        note("Zloty smok: elite.  Srebrny: rare.  Srebrny ze zlotem: rare elite."),
        head("Wyroznienie celu"),
        pick(t, "mark", "Znacznik", MARKS, go),
        color(t, "markColor", "Kolor znacznika i poswiaty", base, go))
    if t.mark ~= "none" then add(number(t, "markSize", "Wielkosc znacznika", 0.5, 2.5, 0.1, go, true)) end
    add(number(t, "big", "Powiekszenie celu", 1, 1.6, 0.05, go, true),
        number(t, "fade", "Widocznosc pozostalych", 0.2, 1, 0.05, go, true),
        head("Proporcje"),
        number(t, "third", "Grubosc paska rzucania", 0.4, 1.6, 0.05, go, true),
        number(t, "iconGap", "Odstep miedzy ikonami", 0, 16, 1, go),
        number(t, "iconY", "Wysokosc ikon nad paskiem", -10, 40, 1, go),
        head("Kolory (prawy klik: domyslny)"))
    colors("enemy", "Wrogi", "neutral", "Neutralny", "friend", "Przyjazny", "player", "Przyjazny gracz",
        "cast", "Rzucanie", "solid", "Rzucanie, ktorego nie da sie przerwac")
    add(button("Przywroc domyslny wyglad nameplate'ow", function() ns.ResetLook("plates") end))
    return out
end

function build.hud()
    local t, go = ns.db.hud, ns.ApplyHud
    if not ns.hud then return { note("Modul HUD jest wylaczony."), check(t, "on", "Wlacz HUD"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    return {
        head("Polozenie calego HUD-a"),
        button("Przesuwaj HUD mysza", function() unlock() end),
        button("Przesuwaj czesci HUD-a osobno: paski, napisy, buffy", function() unlock("parts") end),
        axis("hud"),
        axis("hud", true),
        head("Wyglad"),
        number(t, "size", "Wysokosc", 120, 420, 10, go),
        number(t, "gap", "Odstep od postaci", 0, 300, 5, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        pick(t, "color", "Kolor zycia", { { "class", "klasa / nastawienie" }, { "green", "jeden kolor" }, { "percent", "zalezny od zycia" } }, go),
        pick(t, "numbers", "Liczby", { { "both", "wartosc i procent" }, { "value", "wartosc" }, { "percent", "procent" }, { "none", "brak" } }, go),
        button("Kolory, ramki, czcionki, efekty  (wiecej)", function() ns.OpenPage("hudlook") end),
        head("Widocznosc"),
        number(t, "combat", "W walce", 0, 1, 0.05, go, true),
        number(t, "target", "Z celem lub niepelnym zyciem", 0, 1, 0.05, go, true),
        number(t, "idle", "W spoczynku", 0, 1, 0.05, go, true),
        head("Elementy"),
        check(t, "playerName", "Twoja nazwa pod HUD-em", go),
        check(t, "rank", "Smok i napis przy celu elite i rare", go),
        number(t, "rankSize", "Wielkosc smoka przy celu", 0.5, 2.5, 0.1, go, true),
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
    if not ns.plates then return { note("Modul nameplate'ow jest wylaczony."), check(t, "on", "Wlacz nameplate'y"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    return {
        head("Wyglad"),
        button("Styl: " .. ns.StyleOf(t.style).name .. "  (wybierz)", function() ns.OpenPage("platestyle") end),
        number(t, "width", "Szerokosc", 60, 220, 5, go),
        number(t, "height", "Wysokosc", 5, 30, 1, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        button("Kolory, ramki, czcionki, efekty  (wiecej)", function() ns.OpenPage("platelook") end),
        check(t, "percent", "Liczba na pasku zycia", go),
        check(t, "level", "Poziom", go),
        check(t, "classColor", "Kolor klasy graczy", go),
        check(t, "threat", "Poswiata zagrozenia (aggro)", go),
        check(t, "cast", "Pasek rzucania", go),
        head("Umiejetnosci nad nameplate'em"),
        button("Aury: zrodla, debuffy, DoT-y, buffy  (opcje)", function() ns.OpenPage("plateauras") end),
        button("Historia: szare ikony i cooldowny  (opcje)", function() ns.OpenPage("platecooldowns") end),
        check(t, "friendly", "Takze nad sojusznikami", go),
        number(t, "icon", "Wielkosc ikon", 12, 48, 2, go),
        number(t, "max", "Limit aktywnych efektow", 1, 40, 1, go),
        number(t, "perRow", "Ikon w jednym rzedzie", 1, 12, 1, go),
    }
end

function build.plateauras()
    local t = ns.db.plates
    local function go() ns.RefreshPlateAuras() ns.ApplyPlates() end
    return {
        button("Wroc do nameplate'ow", function() ns.OpenPage("plates") end),
        button("Pokaz wszystkie aury oprocz dlugich buffow", function()
            for _, key in ipairs({ "cc", "mine", "others", "debuffs", "dots", "buffs", "def", "off", "support", "hots", "hideLongBuffs", "hidePermanentBuffs" }) do t[key] = true end
            t.max, t.perRow = 24, 8
            go()
        end),
        head("Kontrola i szkodliwe efekty"),
        check(t, "cc", "Stuny, feary, owce itd. od kazdego (fiolet)", go),
        check(t, "mine", "Debuffy od ciebie, peta i pojazdu", go),
        check(t, "others", "Debuffy od pozostalych postaci", go),
        check(t, "debuffs", "Zwykle debuffy (zolte)", go),
        check(t, "dots", "Obrazenia w czasie: DoT-y (pomaranczowe)", go),
        head("Efekty wspomagajace przeciwnika"),
        check(t, "buffs", "Pokazuj buffy (glowny przelacznik)", go),
        check(t, "def", "Umiejetnosci defensywne (niebieskie)", go),
        check(t, "off", "Umiejetnosci ofensywne (czerwone)", go),
        check(t, "support", "Pozostale buffy wspomagajace (turkus)", go),
        check(t, "hots", "Leczenie w czasie: HoT-y (zielone)", go),
        head("Filtr pozostalych buffow i HoT-ow"),
        check(t, "hideLongBuffs", "Ukryj dlugie buffy, np. Fortitude", go),
        number(t, "longBuffTime", "Dlugie = czas od tylu sekund", 30, 3600, 30, go),
        check(t, "hidePermanentBuffs", "Ukryj buffy bez znanego czasu", go),
        note("CC ma osobny przelacznik. Defensywne i ofensywne omijaja filtr czasu."),
        note("Pelny odczyt: cel, focus, pod mysza, arena. Reszta: log walki."),
    }
end

function build.platecooldowns()
    local t, go = ns.db.plates, ns.ApplyPlates
    return {
        button("Wroc do nameplate'ow", function() ns.OpenPage("plates") end),
        head("Historia uzytych umiejetnosci"),
        check(t, "use", "Szare ikony z szacowanym cooldownem", go),
        check(t, "cooldownRow", "Osobny rzad nad aktywnymi efektami", go),
        number(t, "cooldownMax", "Limit ikon historii w osobnym rzedzie", 1, 12, 1, go),
        check(t, "cooldownDuring", "Pokaz cooldown takze, gdy efekt trwa", go),
        note("Szara ikona i ~ przed czasem oznaczaja przewidywany cooldown."),
        note("Liczymy od uzycia, nie od znikniecia buffa. Tylko znane czary graczy."),
        note("Talenty, glify i resety moga zmienic prawdziwy czas odnowienia."),
        note("Bez osobnego rzedu historia dzieli limit ikon z aktywnymi efektami."),
    }
end

function build.attack()
    local t, base, go = ns.db.attack, ns.defaults.attack, ns.ApplyAttack
    local out = {
        head("Kto mnie atakuje"),
        check(t, "on", "Zaznaczaj tych, ktorzy cie atakuja", go),
    }
    local function add(...) for i = 1, select("#", ...) do out[#out + 1] = select(i, ...) end end
    if not t.on then return out end
    add(check(t, "plates", "Na nameplate'ach", go),
        check(t, "frames", "Na ramkach HUD-a: cel, cel celu, focus", go),
        check(t, "list", "Lista atakujacych na ekranie", go),
        color(t, "color", "Kolor pazurow, ramek i listy", base, go))
    if t.plates then
        add(head("Poswiata wokol nameplate'a"), check(t, "glow", "Podswietlaj caly nameplate", go))
        if t.glow then
            add(color(t, "glowColor", "Kolor poswiaty", base, go),
                number(t, "glowSize", "Grubosc w pikselach", 2, 20, 1, go),
                number(t, "glowPower", "Sila", 0.2, 1, 0.05, go, true),
                check(t, "glowBeat", "Pulsuje", go))
        end
        add(head("Pazury"), check(t, "claws", "Pazury obok nameplate'a", go))
    end
    add(check(t, "anim", "Animacja: pazury uderzaja przy kazdym ciosie", go),
        number(t, "badge", "Wielkosc pazurow", 0.5, 2, 0.1, go, true))
    if t.list then
        add(head("Lista"),
            button("Przesuwaj mysza", function() unlock() end),
            axis("attack"),
            axis("attack", true),
            number(t, "rows", "Najwiecej wierszy", 1, 12, 1, go),
            number(t, "width", "Szerokosc", 90, 320, 10, go),
            number(t, "height", "Wysokosc paska", 5, 24, 1, go),
            number(t, "scale", "Skala", 0.5, 2, 0.05, go, true))
    end
    add(note("Gra mowi wprost tylko o celu, focusie, bossach i celach grupy. Reszte dodatek"),
        note("poznaje po ciosach. Kilku potworow o tej samej nazwie nie zawsze da sie odroznic."))
    return out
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
        button("Przesuwaj paski mysza", function() unlock() end),
        head("Pasek"),
        pick(choice, "key", "Ustawienia dla", list, function() current = choice.key end),
        pick(t, "show", "Widocznosc", { { "always", "zawsze" }, { "combat", "tylko w walce" }, { "hover", "po najechaniu" }, { "never", "ukryty" } }, go),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        number(t, "alpha", "Krycie", 0.1, 1, 0.1, go, true),
    }
    out[#out + 1] = axis(current)
    out[#out + 1] = axis(current, true)
    if t.count and e.n then out[#out + 1] = number(t, "count", "Liczba przyciskow", 1, e.n, 1, go) end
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

local function chatOff()
    if ns.chatRival then return { note("Czatem zajmuje sie dodatek " .. ns.chatRival .. ", wiec ten modul stoi z boku.") } end
    return { note("Modul czatu jest wylaczony."), check(ns.db.chat, "on", "Wlacz okno czatu"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) }
end

function build.chat()
    if not ns.chat then return chatOff() end
    local t, base, go = ns.db.chat, ns.defaults.chat, ns.ApplyChat
    local faces = {}
    for i, f in ipairs(ns.FONTS) do faces[i] = { f[1], f[2] } end
    local out = {
        head("Godzina"),
        pick(t, "time", "Godzina przy wiadomosci", { { "none", "brak" }, { "%H:%M", "12:34" }, { "%H:%M:%S", "12:34:56" } }, go),
        head("Polozenie i rozmiar"),
        button("Przesuwaj i rozciagaj mysza", function() unlock() end),
        axis("chat"),
        axis("chat", true),
        number(t, "width", "Szerokosc", 200, 1000, 10, ns.SizeChat),
        number(t, "height", "Wysokosc", 60, 800, 10, ns.SizeChat),
        head("Czcionka"),
        number(t, "font", "Wielkosc liter", 8, 28, 1, go),
        pick(t, "face", "Czcionka", faces, go),
        pick(t, "outline", "Obrys liter", ns.OUTLINES, go),
        head("Okno"),
        button("Styl: " .. ns.ChatStyle(t.style).name .. "  (wybierz)", function() ns.OpenPage("chatstyle") end),
        number(t, "alpha", "Krycie tla", 0, 1, 0.05, go, true),
        color(t, "color", "Kolor tla", base, go),
        number(t, "trim", "Krycie ramki", 0, 1, 0.05, go, true),
        pick(t, "frame", "Kolor ramki", { { "own", "wedlug stylu" }, { "tint", "wybrany" } }, go),
    }
    local function add(...) for i = 1, select("#", ...) do out[#out + 1] = select(i, ...) end end
    if t.frame == "tint" then add(color(t, "frameColor", "Wybrany kolor ramki", base, go)) end
    if ns.ChatStyle(t.style).glow then add(number(t, "shine", "Swiatla ramki", 0, 1, 0.05, go, true)) end
    add(number(t, "border", "Wielkosc ramki i ozdob", 0.5, 2, 0.1, go, true),
        number(t, "pad", "Odstep tekstu od ramki", 0, 30, 1, go),
        head("Zakladki i pole pisania"),
        pick(t, "tabs", "Zakladki", { { "style", "w stylu okna" }, { "text", "sam napis" } }, go),
        number(t, "tabFont", "Wielkosc nazw zakladek", 8, 20, 1, go),
        number(t, "tabAlpha", "Zakladki bez kursora", 0, 1, 0.05, go, true),
        color(t, "accent", "Kolor wybranej zakladki", base, go),
        pick(t, "edit", "Pole pisania", { { "bottom", "pod oknem" }, { "top", "nad oknem" } }, go),
        check(t, "recall", "Strzalka w gore: poprzednia wiadomosc (wylaczone: Alt+strzalka)", go),
        head("Wiadomosci"),
        check(t, "fade", "Stare wiadomosci znikaja", go))
    if t.fade then add(number(t, "fadeTime", "Po ilu sekundach", 5, 300, 5, go)) end
    add(check(t, "short", "Krotkie nazwy kanalow: [2], [G]", go),
        check(t, "classes", "Nazwy graczy w kolorach klas", go),
        check(t, "links", "Klikalne adresy stron", go),
        check(t, "copy", "Przycisk Kopiuj pod kursorem", go),
        check(t, "wheel", "Przewijanie kolkiem (Shift: na koniec, wylaczenie po /reload)", go),
        check(t, "buttons", "Przyciski gry obok okna", go),
        note("Okna odczepione przesuwa sie jak w grze, za zakladke."))
    return out
end

function build.loot()
    local t, go = ns.db.loot, ns.ApplyLoot
    if ns.lootRival then return { note("Lootem zajmuje sie dodatek " .. ns.lootRival .. ", wiec ten modul stoi z boku.") } end
    if not ns.loot then return { note("Modul lootu jest wylaczony."), check(t, "on", "Wlacz loot"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    local faces, styles = {}, { { "same", "taki jak czat" } }
    for i, f in ipairs(ns.FONTS) do faces[i] = { f[1], f[2] } end
    for _, s in ipairs(ns.chatStyles) do styles[#styles + 1] = { s.key, s.name } end
    local out = {
        head("Losowanie w grupie i raidzie"),
        check(t, "roll", "Wlasne wiersze: need, greed, disenchant, pass", go),
    }
    local function add(...) for i = 1, select("#", ...) do out[#out + 1] = select(i, ...) end end
    if t.roll then
        add(button("Pokaz probne losowanie na ekranie", ns.TestRolls),
            button("Przesuwaj mysza", function() unlock() end),
            axis("rolls"),
            axis("rolls", true),
            number(t, "tipDelay", "Podglad przedmiotu po ilu sekundach", 0, 5, 0.5, go, function(v) return v == 0 and "od razu" or ("%g s"):format(v) end),
            note("Najedz na dowolne miejsce wiersza. Shift otwiera podglad od razu i porownuje z zalozonym."),
            pick(t, "grow", "Kolejne przedmioty", { { "up", "w gore" }, { "down", "w dol" } }, go),
            pick(t, "result", "Po wybraniu zostaw wynik", { { "mine", "gdy nie pasuje" }, { "all", "zawsze" }, { "none", "nigdy" } }, go),
            number(t, "width", "Szerokosc", 260, 600, 10, go),
            number(t, "icon", "Wielkosc ikony", 26, 60, 1, go),
            number(t, "button", "Wielkosc przyciskow", 16, 40, 1, go),
            number(t, "gap", "Odstep miedzy wierszami", 0, 30, 1, go))
    end
    add(head("Okno lupu"), check(t, "window", "Wlasne okno lupu", go))
    if t.window then
        add(pick(t, "at", "Miejsce", { { "cursor", "przy kursorze" }, { "fixed", "stale" } }, go))
        if t.at == "fixed" then add(axis("loot"), axis("loot", true)) end
        add(number(t, "lootWidth", "Szerokosc", 160, 420, 10, go), number(t, "lootIcon", "Wielkosc ikony", 20, 50, 1, go))
    end
    add(head("Wyglad"),
        pick(t, "style", "Styl ramki", styles, go),
        pick(t, "tint", "Kolor ramki", { { "rarity", "rzadkosc przedmiotu" }, { "style", "wedlug stylu" } }, go),
        number(t, "border", "Wielkosc ramki i ozdob", 0.4, 1.2, 0.1, go, true),
        number(t, "glow", "Kolor rzadkosci w tle", 0, 1, 0.05, go, true),
        number(t, "alpha", "Krycie tla", 0, 1, 0.05, go, true),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        check(t, "info", "Poziom i rodzaj przedmiotu pod nazwa", go),
        number(t, "font", "Wielkosc liter", 9, 20, 1, go),
        pick(t, "face", "Czcionka", faces, go),
        pick(t, "outline", "Obrys liter", ns.OUTLINES, go),
        note("Liczniki i wynik wymagaja opcji gry: szczegolowe informacje o lupach."))
    return out
end

function build.bags()
    local t, go = ns.db.bags, ns.ApplyBags
    if ns.bagRival then return { note("Torbami zajmuje sie dodatek " .. ns.bagRival .. ", wiec ten modul stoi z boku.") } end
    if not ns.bags then return { note("Modul toreb jest wylaczony."), check(t, "on", "Wlacz torby, bank i bank gildii"), note(RELOAD), button("Przeladuj interfejs", ReloadUI) } end
    local faces, styles = {}, { { "same", "taki jak czat" } }
    for i, f in ipairs(ns.FONTS) do faces[i] = { f[1], f[2] } end
    for _, s in ipairs(ns.chatStyles) do styles[#styles + 1] = { s.key, s.name } end
    return {
        head("Okna"),
        button("Otworz albo zamknij torby", function() ns.ToggleBags(ns.bags.inv) end),
        check(t, "auto", "Otwieraj same przy banku, sprzedawcy, poczcie, aukcji i handlu"),
        check(t, "split", "Kazda torba osobno, z nazwa", go),
        check(t, "small", "Na ekranie tylko plecak, bez pozostalych toreb", go),
        check(t, "counts", "Ile masz sztuk: torby, bank, inne postacie"),
        number(t, "cols", "Torby: pola w rzedzie", 6, 24, 1, go),
        number(t, "bankCols", "Bank: pola w rzedzie", 6, 30, 1, go),
        number(t, "guildCols", "Bank gildii: pola w rzedzie", 7, 28, 1, go),
        head("Sortowanie"),
        pick(t, "sort", "Kolejnosc", ns.SORTS),
        check(t, "back", "Wolne miejsca na poczatku"),
        head("Wyglad"),
        pick(t, "style", "Styl ramki", styles, go),
        number(t, "border", "Wielkosc ramki i ozdob", 0.4, 1.2, 0.1, go, true),
        number(t, "alpha", "Krycie tla", 0, 1, 0.05, go, true),
        number(t, "scale", "Skala", 0.5, 2, 0.05, go, true),
        number(t, "size", "Wielkosc pola", 22, 56, 1, go),
        number(t, "gap", "Odstep miedzy polami", 0, 12, 1, go),
        number(t, "font", "Wielkosc liczb", 8, 20, 1, go),
        pick(t, "face", "Czcionka", faces, go),
        pick(t, "outline", "Obrys liczb", ns.OUTLINES, go),
        check(t, "quality", "Ramka w kolorze rzadkosci", go),
        check(t, "kinds", "Kolor pustych pol w torbach na ziola, amunicje itp.", go),
        head("Polozenie toreb"),
        axis("inv"),
        axis("inv", true),
        head("Moduly"),
        check(t, "bank", "Wlasne okno banku"),
        check(t, "guild", "Wlasne okno banku gildii"),
        note(RELOAD),
        button("Przeladuj interfejs", ReloadUI),
    }
end

function build.general()
    local db = ns.db
    local out = {
        head("Moduly"),
        check(db.hud, "on", "HUD i ramki jednostek"),
        check(db.plates, "on", "Nameplate'y"),
        check(db.bars, "on", "Paski akcji"),
        check(db.chat, "on", "Okno czatu"),
        check(db.loot, "on", "Loot: losowanie i okno lupu"),
        check(db.bags, "on", "Torby, bank i bank gildii w jednym oknie"),
        note(RELOAD),
        button("Przeladuj interfejs", ReloadUI),
        head("Wyglad okna"),
        button("Motyw okna: " .. ns.Metal.ThemeName() .. "  (klik = nastepny)", function()
            ns.Metal.NextTheme(db)
            ns.OpenPage("general")
        end),
        head("Uklad"),
        button("Polozenie elementow: mysza albo X i Y", function() ns.OpenPage("place") end),
        check(db, "minimap", "Przycisk przy minimapie", ns.UpdateMinimap),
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
local function step(self, delta)
    local item = self:GetParent().item
    item.func(item.kind == "number" and IsShiftKeyDown() and delta * 10 or delta)
    ns.RefreshHandles()
    draw()
end

local function slide(self)
    local item = self:GetParent().item
    if not item or not item.set then self:SetScript("OnUpdate", nil) return end
    local x = GetCursorPosition() / self:GetEffectiveScale() - self:GetLeft()
    if item.set(item.low + ns.Clamp(x / self:GetWidth(), 0, 1) * (item.high - item.low)) then
        ns.RefreshHandles()
        draw()
    end
end

local typing                    -- suwak, do ktorego gracz wpisuje liczbe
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
    -- suwak: klik albo przeciagniecie, przyciski obok zmieniaja o jeden krok
    local s = CreateFrame("Button", nil, r)
    s:SetPoint("CENTER", r, "RIGHT", -92, 0)
    s:SetWidth(128)
    s:SetHeight(17)
    local groove = s:CreateTexture(nil, "BACKGROUND")
    groove:SetAllPoints()
    groove:SetTexture(0, 0, 0, 0.6)
    s.bar = s:CreateTexture(nil, "BORDER")
    s.bar:SetPoint("TOPLEFT")
    s.bar:SetHeight(17)
    s.bar:SetTexture(ns.Metal.LIT[1] + 0.15, ns.Metal.LIT[2] + 0.1, ns.Metal.LIT[3] + 0.1, 0.9)
    s:SetScript("OnMouseDown", function(self, click)
        if click == "RightButton" then
            typing = self:GetParent().item
            StaticPopup_Show("BYSTANDERVIEW_NUMBER", typing.label)
            return
        end
        self:SetScript("OnUpdate", slide)
        slide(self)
    end)
    local function release(self) self:SetScript("OnUpdate", nil) end
    s:SetScript("OnMouseUp", release)
    s:SetScript("OnHide", release)
    r.slider = s
    r.swatch = r:CreateTexture(nil, "ARTWORK")
    r.swatch:SetPoint("RIGHT", -28, 0)
    r.swatch:SetWidth(128)
    r.swatch:SetHeight(13)
    local cap = CreateFrame("Frame", nil, r)            -- wartosc nad suwakiem
    cap:SetAllPoints()
    cap:SetFrameLevel(s:GetFrameLevel() + 2)
    r.value = ns.Text(cap, 13, "CENTER")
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
        if not item or not item.func or item.kind == "number" or item.kind == "head" or item.kind == "note" then return end
        if click == "RightButton" and item.kind ~= "pick" and item.kind ~= "color" then return end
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
        ns.Metal.Box(r.box, item.value)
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
    if kind == "color" then
        r.swatch:SetTexture(item.color[1], item.color[2], item.color[3], 1)
        r.swatch:Show()
    else
        r.swatch:Hide()
    end
    if kind == "number" then
        r.slider.bar:SetWidth(max(1, 128 * ns.Clamp(item.at, 0, 1)))
        r.slider:Show()
    else
        r.slider:Hide()
    end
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
    ns.Flat(b, 0.6)
    b.name = ns.Text(b, 12, "CENTER")
    b.name:SetPoint("BOTTOM", 0, 4)
    b.bars = {}
    for n = 1, 4 do b.bars[n] = ns.NewBar(b) end
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(ns.Metal.LIT[1], ns.Metal.LIT[2], ns.Metal.LIT[3], 0.7) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropColor(ns.Metal.FACE[1] * 0.6, ns.Metal.FACE[2] * 0.6, ns.Metal.FACE[3] * 0.6, 1) end)
    b:SetScript("OnClick", function(self)
        local plate, key = page == "platestyle", self.style.key
        if page == "chatstyle" then
            ns.db.chat.style = key
            ns.ApplyChat()
            draw()
            return
        end
        local cfg = plate and ns.db.plates or ns.db.hud
        if part == "style" then
            cfg.style = key
            if not plate then                       -- styl mocy/rzucania, ktory nie pasuje do nowego glownego, wraca do "same"
                local main = ns.StyleOf(cfg.style)
                for _, p in ipairs({ "power", "cast" }) do
                    local s = ns.StyleOf(cfg.look[p])
                    if s and not ns.Fits(main, s, p) then cfg.look[p] = "same" end
                end
            end
        else
            cfg.look[part] = cfg.look[part] ~= key and key or "same"       -- drugi klik: znow jak zycie
        end
        if plate then ns.ApplyPlates() else ns.ApplyHud() end
        draw()
    end)
    b:SetBackdropColor(ns.Metal.FACE[1] * 0.6, ns.Metal.FACE[2] * 0.6, ns.Metal.FACE[3] * 0.6, 1)   -- jasniejsze tlo, zeby bylo widac cien
    tiles[i] = b
    return b
end

-- Kafelek stylu czatu: mala ramka z trzema wierszami.
local TILE = { alpha = 0.75, trim = 1, shine = 0.7, color = { 0.04, 0.04, 0.05 }, frame = "own", frameColor = { 1, 1, 1 } }
local function drawChatTile(b, style)
    b.name:SetText(style.name)
    if b.style == style then return end
    b.style = style
    for _, bar in ipairs(b.bars) do bar:Hide() end
    local f = b.chat
    if not f then
        f = CreateFrame("Frame", nil, b)
        f:SetWidth(84)
        f:SetHeight(42)
        f:SetPoint("TOP", 0, -10)
        f.panel = ns.NewPanel(f)
        f.panel.box:SetAllPoints()
        for i, w in ipairs({ 56, 40, 48 }) do
            local t = f:CreateTexture(nil, "ARTWORK")
            t:SetTexture(0.75, 0.75, 0.75, 0.55)
            t:SetWidth(w)
            t:SetHeight(2)
            t:SetPoint("TOPLEFT", 13, -5 - i * 8)
        end
        b.chat = f
    end
    f.panel:Dress(style.key, TILE, 0.55)
    f:Show()
end

local function drawTile(b, style, plate)
    b.name:SetText(style.name)
    if b.chat then b.chat:Hide() end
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
            local h = (style.deep and 46 or 50) * (style.grow and 1 - (2 - n) * 0.13 or 1)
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
            bar:Shape(style.key, d, d, true, flip)
            bar:SetPoint("CENTER", b, "CENTER", dir * (n == 1 and 20 or 41), n == 1 and 10 or 2)
        end
        bar:Value(n == 1 and 0.75 or 0.5)
        if plate and n == 1 then bar:Tint(0.9, 0.2, 0.15) elseif plate then bar:Tint(1, 0.7, 0.15)
        elseif n == 1 then bar:Tint(0.2, 0.85, 0.25) else bar:Tint(0.25, 0.5, 1) end
    end
end

-- Nad kafelkami: ktory pasek zmieniamy i co pokazac.
local FILTERS = {
    { "wszystkie", function() return true end },
    { "boczne", function(s) return s.kind == "side" end },
    { "paski", function(s) return s.kind == "bar" end },
    { "kule", function(s) return s.kind == "orb" end },
    { "z ramka", function(s) return s.trim end },
    { "zlote", function(s) return s.family == "gold" end },
    { "stalowe", function(s) return s.family == "steel" end },
    { "cyberpunk", function(s) return s.family == "cyber" end },
    { "czerwono-czarne", function(s) return s.family == "crimson" end },
    { "neonowe", function(s) return s.family == "neon" end },
    { "indygo", function(s) return s.family == "indigo" end },
}
local PLATE_FILTERS = { FILTERS[1], FILTERS[5], { "bez ramki", function(s) return not s.trim end }, FILTERS[6], FILTERS[7], FILTERS[8], FILTERS[9], FILTERS[11] }
local PARTS = { style = { { "style", "Calosc" }, { "power", "Moc" }, { "cast", "Rzucanie" } }, platestyle = { { "style", "Zycie" }, { "cast", "Rzucanie" } } }

local function filters() return page == "platestyle" and PLATE_FILTERS or FILTERS end

local function drawChips()
    local list = PARTS[page]
    for i, b in ipairs(win.chips) do
        local p = list and list[i]
        if p then
            b.key = p[1]
            b.label:SetText(p[2])
            ns.Metal.Lit(b, p[1] == part)
            b:Show()
        else
            b:Hide()
        end
    end
    if list then
        win.filter.label:SetText("Pokaz: " .. filters()[filter][1])
        win.filter:Show()
    else
        win.filter:Hide()
    end
end

local function drawTiles()
    local plate, chat = page == "platestyle", page == "chatstyle"
    local list = {}
    if chat and ns.chat then list = ns.chatStyles end
    if page == "style" and ns.hud or plate and ns.plates then
        local main, wanted = ns.StyleOf(ns.db.hud.style), filters()[filter][2]
        for _, s in ipairs(ns.styles) do
            local fits = plate and s.kind == "bar" or not plate and (part == "style" or ns.Fits(main, s, part))
            if fits and wanted(s) then list[#list + 1] = s end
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
    local cfg = plate and ns.db.plates or ns.db.hud
    local now = chat and ns.db.chat.style or part == "style" and cfg.style or cfg.look[part]
    for i = 1, size do
        local s = list[offset * COLS + i]
        if s then
            local b = tiles[i] or createTile(i)
            if chat then drawChatTile(b, s) else drawTile(b, s, plate) end
            if s.key == now then b:SetBackdropBorderColor(ns.Metal.HOVER[1], ns.Metal.HOVER[2], ns.Metal.HOVER[3], 1) else b:SetBackdropBorderColor(ns.Metal.LINE[1], ns.Metal.LINE[2], ns.Metal.LINE[3], 1) end
            b:Show()
        elseif tiles[i] then
            tiles[i]:Hide()
        end
    end
    win.head:SetText(chat and "Kolory, krycie i czcionka sa na stronie Czat." or "")
    win.hint:SetText(#list == 0 and "Brak stylow do pokazania (inny filtr albo wylaczony modul)."
        or chat and "Kolko myszy przewija liste."
        or part == "style" and "Kolko myszy przewija liste. Moc i rzucanie moga miec wlasny styl."
        or "Zmieniasz tylko ten pasek. Ponowny klik na wybrany styl: znow jak zycie.")
    win.more:SetText(#list > size and ("%d-%d z %d"):format(offset * COLS + 1, min(#list, offset * COLS + size), #list) or "")
end

local PEEK_ORDER = { "hud", "plates", "chat" }
local PEEK_LABELS = { hud = "Pokaz HUD", plates = "Pokaz nameplate'y", chat = "Pokaz czat" }
local function nextPeek(from)
    local at = 1
    for i, key in ipairs(PEEK_ORDER) do if key == from then at = i break end end
    for step = 1, #PEEK_ORDER do
        local key = PEEK_ORDER[(at - 1 + step) % #PEEK_ORDER + 1]
        if ns[key] then return key end
    end
    return from
end

local ABOUT = { attack = "plates", style = "hud", hudlook = "hud", hud = "hud", platestyle = "plates", platelook = "plates", plates = "plates", plateauras = "plates", platecooldowns = "plates", chat = "chat", chatstyle = "chat", loot = "loot", bags = "bags" }
local function drawPreview()
    local what = page == "sets" and peek or ABOUT[page]
    if what and not ns[what] then
        if page == "sets" then                     -- wybrany modul wylaczony: pokaz pierwszy dostepny
            peek = ns.hud and "hud" or ns.plates and "plates" or ns.chat and "chat" or peek
            what = peek and ns[peek] and peek or nil
        else
            what = nil
        end
    end
    if what == "loot" and not ns.db.loot.roll then what = nil end     -- bez wlasnych wierszy losowania nie ma podgladu
    if what then win.preview:Show() else win.preview:Hide() end
    local nextTarget = nextPeek(peek)
    if page == "sets" and nextTarget ~= peek then win.flip:Show() else win.flip:Hide() end
    win.flip.label:SetText(PEEK_LABELS[nextTarget] or "Pokaz HUD")
    if what == "plates" then
        if not (ns.samples[1] and ns.samples[1]:IsShown()) then ns.ShowSamples(win.preview) end
    elseif ns.plates then
        ns.HideSamples()
    end
    if what == "hud" then
        if not (ns.hudPreview and ns.hudPreview:IsShown()) then ns.ShowHudPreview(win.preview) end
    elseif ns.hudPreview then
        ns.hudPreview:Hide()
    end
    if what == "chat" then
        if not (ns.chatPreview and ns.chatPreview:IsShown()) then ns.ShowChatPreview(win.preview) end
    elseif ns.chatPreview then
        ns.chatPreview:Hide()
    end
    if what == "loot" then
        if not (ns.lootStage and ns.lootStage:IsShown()) then ns.ShowLootPreview(win.preview) end
    elseif ns.lootStage then
        ns.lootStage:Hide()
    end
    if what == "bags" then
        if not (ns.bagStage and ns.bagStage:IsShown()) then ns.ShowBagPreview(win.preview) end
    elseif ns.bagStage then
        ns.bagStage:Hide()
    end
end

function draw()
    for _, t in ipairs(tabs) do
        ns.Metal.Lit(t, t.key == page or t.key == "plates" and (page == "plateauras" or page == "platecooldowns"))
    end
    drawChips()
    local list = build[page] and build[page]() or {}
    local shown = min(ROWS, #list)
    if build[page] then
        offset = ns.Clamp(offset, 0, max(0, #list - ROWS))
        win.more:SetText(#list > ROWS and ("%d-%d z %d"):format(offset + 1, offset + shown, #list) or "")
        win.head:SetText(page == "plates" and "Nameplate'y wrogow wlacza i wylacza klawisz V."
            or page == "sets" and "Zestaw zmienia style, kolory, czcionki i rozmiary."
            or page == "place" and "X i Y: suwak, prawy klik na suwaku wpisuje liczbe."
            or "Suwak: przeciagnij, prawy klik wpisuje liczbe.")
        win.hint:SetText(#list > ROWS and "Kolko myszy przewija liste." or "")
        for _, t in ipairs(tiles) do t:Hide() end
    else
        drawTiles()
    end
    for i = 1, shown do drawRow(rows[i] or createRow(i), list[offset + i]) end
    for i = shown + 1, #rows do rows[i]:Hide() end
    drawPreview()
end

-- element: pasek akcji albo element, ktorego polozenie pokazac
function ns.OpenPage(key, element)
    if key == "bars" and element then current = element end
    if key == "place" and element then
        for _, e in ipairs(ns.elements) do
            if e.key == element then group, spot = e.group, element end
        end
    end
    page, offset, part, filter = key, 0, "style", 1
    win:Show()
    draw()
end

local function createWindow()
    win = CreateFrame("Frame", "BystanderViewOptions", UIParent)
    ns.options, ns.optionRows, ns.tiles = win, rows, tiles
    win:Hide()
    ns.Skin(win, 0.93)
    win:SetFrameStrata("HIGH")                          -- pod probnikiem kolorow i pytaniami gry
    win:SetWidth(WIDTH)
    win:SetHeight(HEIGHT)
    win:SetPoint("CENTER", -SIDE / 2, 0)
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
    win:SetScript("OnHide", function(self)
        if self:IsShown() then return end                   -- Alt+Z albo mapa: okno wroci, wiec podglad tez
        if ns.plates then ns.HideSamples() end
        if ns.hudPreview then ns.hudPreview:Hide() end
        if ns.chatPreview then ns.chatPreview:Hide() end
        if ns.lootStage then ns.lootStage:Hide() end
        if ns.bagStage then ns.bagStage:Hide() end
    end)
    table.insert(UISpecialFrames, "BystanderViewOptions")

    local bar = win:CreateTexture(nil, "BORDER")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(21)
    ns.Metal.Head(bar, win)
    local title = ns.Text(win, 14)
    title:SetPoint("TOPLEFT", 8, -5)
    title:SetText("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "View|r")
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

    win.hint = ns.Text(win, 12)
    win.hint:SetPoint("BOTTOMLEFT", LEFT + 12, 9)
    win.hint:SetTextColor(0.6, 0.6, 0.6)
    win.chips = {}
    for i = 1, 3 do
        local b = ns.Button(win, 72, "", function(self)
            part, offset = self.key, 0
            draw()
        end)
        b:SetPoint("TOPLEFT", LEFT + 12 + (i - 1) * 76, -28)
        win.chips[i] = b
    end
    win.filter = ns.Button(win, 124, "", function()
        filter, offset = filter % #filters() + 1, 0
        draw()
    end)
    win.filter:SetPoint("TOPLEFT", LEFT + 12 + 3 * 76, -28)
    ns.chips, ns.filter = win.chips, win.filter

    for i, p in ipairs(PAGES) do
        local b = ns.Button(win, LEFT - 16, p.name, function() ns.OpenPage(p.key) end)
        b:SetPoint("TOPLEFT", 8, -32 - (i - 1) * 26)
        b.key = p.key
        tabs[i] = b
    end
    local move = ns.Button(win, LEFT - 16, "Przesuwaj mysza", function() unlock() end)
    move.label:SetTextColor(1, 0.82, 0.3)
    move:SetPoint("BOTTOMLEFT", 8, 10)
    move:SetHeight(26)

    win.preview = CreateFrame("Frame", nil, win)
    win.preview:SetPoint("TOPLEFT", win, "TOPRIGHT", 16, 0)
    win.preview:SetWidth(SIDE)
    win.preview:SetHeight(HEIGHT)
    ns.Metal.Window(win.preview)
    local function previewColor()
        local p = ns.Metal.PLATE
        local f = 1.45
        win.preview:SetBackdropColor(math.min(1, p[1] * f + 0.05), math.min(1, p[2] * f + 0.05), math.min(1, p[3] * f + 0.05), 0.97)
    end
    previewColor()
    win.preview:EnableMouse(true)
    local caption = ns.Text(win.preview, 12)
    caption:SetPoint("TOPLEFT", 8, -6)
    caption:SetTextColor(0.6, 0.6, 0.6)
    caption:SetText("Podglad")
    win.preview:Hide()
    ns.Metal.OnTheme(function()
        previewColor()
        title:SetText("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "View|r")
        for _, r in ipairs(rows) do
            if r.slider and r.slider.bar then
                r.slider.bar:SetTexture(ns.Metal.LIT[1] + 0.15, ns.Metal.LIT[2] + 0.1, ns.Metal.LIT[3] + 0.1, 0.9)
            end
        end
        for _, b in ipairs(tiles) do
            b:SetBackdropColor(ns.Metal.FACE[1] * 0.6, ns.Metal.FACE[2] * 0.6, ns.Metal.FACE[3] * 0.6, 1)
        end
    end)
    win.flip = ns.Button(win.preview, 130, "", function()
        peek = nextPeek(peek)
        draw()
    end)
    win.flip:SetPoint("TOPRIGHT", -5, -5)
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
        ns.SetUnlocked(not ns.unlocked, "main")
    elseif cmd == "czesci" then
        if not ns.hud then
            ns.Print("HUD jest wylaczony (strona Ogolne), nie ma czesci do przesuwania.")
        elseif ns.unlocked and ns.unlockedLayer == "parts" then
            ns.SetUnlocked(false)
        else
            ns.SetUnlocked(true, "parts")
        end
    elseif cmd == "styl" then
        local s = ns.styles[tonumber(arg) or 0]
        if not ns.hud then
            ns.Print("HUD jest wylaczony (strona Ogolne).")
        elseif s then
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
    elseif cmd == "kopiuj" then
        if ns.chat then ns.CopyChat() else ns.Print("modul czatu jest wylaczony.") end
    elseif cmd == "loot" then
        if ns.loot then ns.TestRolls() else ns.Print("modul lootu jest wylaczony.") end
    elseif cmd == "torby" or cmd == "bank" then
        local w = ns.bags and ns.bags[cmd == "bank" and "bank" or "inv"]
        if w then ns.ToggleBags(w) else ns.Print("to okno jest wylaczone na stronie Torby i bank.") end
    elseif cmd == "reset" then
        ns.ResetPositions()
        ns.Print("przywrocono polozenie elementow.")
    else
        ns.Print("/bview - opcje, /bview ruch - przesuwanie, /bview czesci - przesuwanie czesci HUD-a, /bview styl 1-" .. #ns.styles .. ", /bview test - przykladowe dane, /bview kopiuj - tekst z czatu do skopiowania, /bview loot - probne losowanie, /bview torby, /bview bank - okna, /bview reset - polozenie")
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
    local function save(name)
        name = ns.SaveSet(name)
        if not name then return end
        for i, v in ipairs(ns.SetNames()) do if v == name then setAt = i end end
        if win:IsShown() then draw() end
    end
    StaticPopupDialogs["BYSTANDERVIEW_SAVE"] = {
        text = "Nazwa zestawu (taka sama jak istniejacy: zastapi go):", button1 = ACCEPT, button2 = CANCEL,
        hasEditBox = 1, maxLetters = 30,
        OnShow = function(self) self.editBox:SetText("") end,
        OnAccept = function(self) save(self.editBox:GetText()) end,
        EditBoxOnEnterPressed = function(self)
            save(self:GetText())
            self:GetParent():Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    local function typed(text)
        local v = tonumber((text:gsub(",", "."):gsub("%%", "")))
        if v and typing then typing.typed(v) end
        ns.RefreshHandles()
        if win:IsShown() then draw() end
    end
    StaticPopupDialogs["BYSTANDERVIEW_NUMBER"] = {
        text = "%s", button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, maxLetters = 8,
        OnShow = function(self)
            self.editBox:SetText(typing.text:match("%-?[%d%.]+") or "")
            self.editBox:HighlightText()
        end,
        OnAccept = function(self) typed(self.editBox:GetText()) end,
        EditBoxOnEnterPressed = function(self)
            typed(self:GetText())
            self:GetParent():Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    StaticPopupDialogs["BYSTANDERVIEW_DROP"] = {
        text = "Usunac zestaw \"%s\"?", button1 = YES, button2 = NO,
        OnAccept = function()
            BystanderViewDB.sets[ns.dropping] = nil
            if win:IsShown() then draw() end
        end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    SLASH_BYSTANDERVIEW1, SLASH_BYSTANDERVIEW2 = "/bview", "/bystanderview"
    SlashCmdList["BYSTANDERVIEW"] = slash
end
