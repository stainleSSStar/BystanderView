-- BystanderView - okno czatu: ramka, tlo, czcionka, rozmiar, polozenie i drobne ulatwienia
--
-- To dalej okna gry: zakladki, kanaly i menu dzialaja jak zawsze, zmienia sie ich wyglad. Glowne okno
-- (ChatFrame1 i wszystkie doczepione do niego) ma polozenie i rozmiar z dodatku. Dopoki gracz ich
-- nie zmieni, zostaja takie jak w grze. Okna odczepione przesuwa sie jak dotad, za zakladke.
local ADDON, ns = ...

local ipairs, pairs, type, floor, max, min = ipairs, pairs, type, math.floor, math.max, math.min

-- glow = swiatla w teksturze _g. Rysuja je tools/build_chat.py, build_hack.py, build_glitch.py, build_crash.py i build_crimson.py.
ns.chatStyles = {
    { key = "soft", name = "Cien" }, { key = "clean", name = "Czysty" }, { key = "glass", name = "Szklo" }, { key = "line", name = "Linia" },
    { key = "gold", name = "Zloto" }, { key = "royal", name = "Krolewski" }, { key = "steel", name = "Stal" }, { key = "stone", name = "Kamien" },
    { key = "wood", name = "Drewno" }, { key = "parchment", name = "Zwoj" }, { key = "rune", name = "Runy", glow = true }, { key = "vine", name = "Kwiaty" },
    { key = "ice", name = "Lod", glow = true }, { key = "fire", name = "Ogien", glow = true }, { key = "dragon", name = "Smok" }, { key = "bone", name = "Kosci" },
    { key = "void", name = "Pustka", glow = true }, { key = "blood", name = "Krew" }, { key = "toxic", name = "Toksyna", glow = true },
    { key = "neon", name = "Neon", glow = true }, { key = "cyber", name = "Cyberpunk", glow = true }, { key = "tron", name = "Siec swiatla", glow = true },
    { key = "holo", name = "Hologram", glow = true }, { key = "circuit", name = "Obwod", glow = true }, { key = "retro", name = "Retrofala", glow = true },
    { key = "laurel", name = "Wawrzyn" }, { key = "filigree", name = "Filigran" }, { key = "goldink", name = "Czarne zloto" }, { key = "sun", name = "Zlote slonce", glow = true },
    { key = "plate", name = "Pancerz" }, { key = "spike", name = "Kolce" }, { key = "darksteel", name = "Ciemna stal", glow = true }, { key = "chrome", name = "Chrom" },
    { key = "chain", name = "Lancuch" }, { key = "samurai", name = "Samuraj", glow = true }, { key = "hazard", name = "Alarm" }, { key = "city", name = "Nocne miasto", glow = true },
    { key = "glitch", name = "Zaklocenie", glow = true }, { key = "target", name = "Celownik", glow = true }, { key = "implant", name = "Implant", glow = true }, { key = "storm", name = "Burza", glow = true },
    { key = "lava", name = "Lawa", glow = true },
    { key = "terminal", name = "Terminal", glow = true }, { key = "binary", name = "Kod binarny", glow = true }, { key = "firewall", name = "Zapora", glow = true }, { key = "aieye", name = "Oko AI", glow = true },
    { key = "hacker", name = "Haker", glow = true },
    { key = "critical", name = "Blad krytyczny", glow = true }, { key = "datamosh", name = "Rozpad danych", glow = true }, { key = "vhs", name = "Kaseta VHS", glow = true },
    { key = "sliced", name = "Pociety obraz", glow = true }, { key = "nosignal", name = "Brak sygnalu", glow = true },
    { key = "bluescreen", name = "Niebieski ekran", glow = true }, { key = "cracked", name = "Peknieta matryca", glow = true }, { key = "waveform", name = "Zaklocona fala", glow = true },
    { key = "badsector", name = "Zly sektor", glow = true }, { key = "frozen", name = "Zawieszone okna", glow = true },
    { key = "crimson", name = "Karmazynowa stal", glow = true }, { key = "vampire", name = "Wampir", glow = true }, { key = "magma", name = "Magma", glow = true }, { key = "ritual", name = "Krwawy rytual", glow = true },
    { key = "reaper", name = "Kosiarz", glow = true }, { key = "rend", name = "Rozdarcie", glow = true }, { key = "raven", name = "Kruk", glow = true }, { key = "barbed", name = "Drut kolczasty", glow = true },
    { key = "eclipse", name = "Zacmienie", glow = true }, { key = "gaze", name = "Slepia bestii", glow = true },
    { key = "voltaic", name = "Neon: Blyskawica", glow = true },
    { key = "pulsar", name = "Neon: Pulsar", glow = true },
    { key = "spectra", name = "Neon: Pryzmat", glow = true },
    { key = "iontrail", name = "Neon: Smuga jonowa", glow = true },
    { key = "blitzen", name = "Neon: Iskry", glow = true },
    { key = "lumen", name = "Neon: Szesciokaty", glow = true },
    { key = "chroma", name = "Neon: Fale", glow = true },
    { key = "radiance", name = "Neon: Korona", glow = true },
    { key = "surge", name = "Neon: Wir", glow = true },
    { key = "quasar", name = "Neon: Kwazar", glow = true },
    { key = "indmoon", name = "Indygo: Ksiezyc", glow = true },
    { key = "inddream", name = "Indygo: Sen", glow = true },
    { key = "indlily", name = "Indygo: Lilia", glow = true },
    { key = "indstar", name = "Indygo: Gwiazda", glow = true },
    { key = "inddrop", name = "Indygo: Kropla", glow = true },
    { key = "indvortex", name = "Indygo: Wir", glow = true },
    { key = "indpeacock", name = "Indygo: Pawie oko", glow = true },
    { key = "indbell", name = "Indygo: Dzwonek", glow = true },
    { key = "indweb", name = "Indygo: Pajeczyna", glow = true },
    { key = "indveil", name = "Indygo: Zaslona", glow = true },
    { key = "indfan", name = "Indygo: Wachlarz", glow = true },
    { key = "indtide", name = "Indygo: Plyw", glow = true },
    { key = "indpetal", name = "Indygo: Platki", glow = true },
    { key = "indrune", name = "Indygo: Runa", glow = true },
    { key = "indmirror", name = "Indygo: Lustro", glow = true },
    { key = "indmask", name = "Indygo: Maska", glow = true },
    { key = "indplume", name = "Indygo: Pioro", glow = true },
    { key = "indspiral", name = "Indygo: Spirala", glow = true },
    { key = "indglyph", name = "Indygo: Glif", glow = true },
    { key = "indmist", name = "Indygo: Mgla", glow = true },
    { key = "prismaurora", name = "Pryzmat: Aurora", glow = true },
    { key = "prismorbit", name = "Pryzmat: Orbity", glow = true },
    { key = "prismwave", name = "Pryzmat: Fala", glow = true },
    { key = "prismlotus", name = "Pryzmat: Lotos", glow = true },
    { key = "prismpearl", name = "Pryzmat: Perly", glow = true },
}

function ns.ChatStyle(key)
    for _, s in ipairs(ns.chatStyles) do
        if s.key == key then return s end
    end
end

ns.defaults.chat = {
    on = true, style = "soft", border = 1, alpha = 0.6, pad = 8, trim = 1, shine = 0.7,
    color = { 0.04, 0.04, 0.05 }, frame = "own", frameColor = { 0.55, 0.75, 1 }, accent = { 1, 0.82, 0.3 },
    sized = false, width = 430, height = 120,                   -- sized: rozmiar ustawil gracz, wczesniej jest z gry
    font = 14, face = "arial", outline = "none",
    tabs = "style", tabFont = 12, tabAlpha = 0.7,               -- style, text; widocznosc bez kursora
    edit = "bottom", recall = true, buttons = false, wheel = true, fade = true, fadeTime = 60,
    time = "%H:%M", short = true, classes = true, links = true, copy = true,
}

local cfg, main, element
local KEEP = 300                -- tyle ostatnich wiadomosci mozna skopiowac
local skins = {}                -- ramka czatu -> { panel, tab, edit, tools }
local history = {}              -- ramka czatu -> ostatnie wiadomosci

---------------------------------------------------------------------------
-- Panel z dziewieciu pol: narozniki zachowuja ksztalt, rozciagaja sie krawedzie i srodek
---------------------------------------------------------------------------
local SIZE, CORNER, EDGE, MARGIN = 128, 48, 80, 12              -- piksele tekstury, patrz build_chat.py
local Panel = {}

-- small: zakladki i pole pisania. Ozdoby dalej od naroznika sie nie mieszcza, wiec sa ucinane.
function Panel:Dress(key, opt, scale, small)
    local style = ns.ChatStyle(key)
    local file = ns.MEDIA .. "chat_" .. key
    local c = small and 2 * MARGIN or CORNER
    local cuts = { { 0, c }, { CORNER, EDGE }, { SIZE - c, SIZE } }
    local e, m = c * scale, MARGIN * scale
    for layer, list in pairs(self.layers) do
        for i, t in ipairs(list) do
            local col, row = (i - 1) % 3 + 1, floor((i - 1) / 3) + 1
            t:SetTexture((layer ~= "_g" or style.glow) and file .. layer or nil)
            t:SetTexCoord(cuts[col][1] / SIZE, cuts[col][2] / SIZE, cuts[row][1] / SIZE, cuts[row][2] / SIZE)
            t:ClearAllPoints()
            local l, r = col == 1 and -m or col == 2 and e - m, col == 3 and m or col == 2 and m - e
            local top, bottom = row == 1 and m or row == 2 and m - e, row == 3 and -m or row == 2 and e - m
            local at = self.box
            if col == 2 and row == 2 then
                t:SetPoint("TOPLEFT", at, "TOPLEFT", l, top)
                t:SetPoint("BOTTOMRIGHT", at, "BOTTOMRIGHT", r, bottom)
            elseif col == 2 then
                local v = row == 1 and "TOP" or "BOTTOM"
                t:SetPoint(v .. "LEFT", at, v .. "LEFT", l, top or bottom)
                t:SetPoint(v .. "RIGHT", at, v .. "RIGHT", r, top or bottom)
                t:SetHeight(e)
            elseif row == 2 then
                local h = col == 1 and "LEFT" or "RIGHT"
                t:SetPoint("TOP" .. h, at, "TOP" .. h, l or r, top)
                t:SetPoint("BOTTOM" .. h, at, "BOTTOM" .. h, l or r, bottom)
                t:SetWidth(e)
            else
                local p = (row == 1 and "TOP" or "BOTTOM") .. (col == 1 and "LEFT" or "RIGHT")
                t:SetPoint(p, at, p, l or r, top or bottom)
                t:SetWidth(e)
                t:SetHeight(e)
            end
        end
    end
    self:Paint(opt, 1)
end

-- k: dodatkowe przygaszenie, np. niewybranej zakladki
function Panel:Paint(opt, k)
    local c, f, own = opt.color, opt.frameColor, opt.frame ~= "tint"
    for _, t in ipairs(self.layers._b) do
        t:SetVertexColor(c[1], c[2], c[3])
        t:SetAlpha(opt.alpha * k)
    end
    for layer, a in pairs({ _r = opt.trim, _g = opt.shine }) do
        for _, t in ipairs(self.layers[layer]) do
            t:SetDesaturated(not own and 1 or nil)
            if own then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(f[1], f[2], f[3]) end
            t:SetAlpha(a * k)
        end
    end
end

-- Tekstury naleza do ramki parent, wiec leza zawsze pod jej tekstem.
function ns.NewPanel(parent)
    local p = { layers = {} }
    for k, v in pairs(Panel) do p[k] = v end
    p.box = CreateFrame("Frame", nil, parent)                   -- sam obszar, bez wygladu i myszy
    for _, v in ipairs({ { "_b", "BACKGROUND" }, { "_r", "BORDER" }, { "_g", "BORDER" } }) do
        local list = {}
        for i = 1, 9 do
            list[i] = parent:CreateTexture(nil, v[2])
            if v[1] == "_g" then list[i]:SetBlendMode("ADD") end
        end
        p.layers[v[1]] = list
    end
    return p
end

---------------------------------------------------------------------------
-- Tresc wiadomosci
---------------------------------------------------------------------------
local function initials(label)
    local number = label:match("^(%d+)%.")
    if number then return number end
    local out = ""
    for word in label:gmatch("%S+") do
        out = out .. (word:match("^[%z\1-\127\194-\244][\128-\191]*") or "")
    end
    return out
end

local function shorten(text)
    return (text:gsub("(|Hchannel:[^|]*|h)%[([^%]|]+)%]|h", function(link, label) return link .. "[" .. initials(label) .. "]|h" end))
end

local function url(address)
    local tail = address:match("[%.,;:!%?%)]+$") or ""          -- interpunkcja po adresie do niego nie nalezy
    address = address:sub(1, #address - #tail)
    return "|cff66ccff|Hbvurl:" .. address .. "|h[" .. address .. "]|h|r" .. tail
end

local function linkify(text)
    if not text:find("://", 1, true) and not text:find("www.", 1, true) then return text end
    return (text:gsub("(%S+)", function(word)
        if word:find("|", 1, true) then return end              -- linki gry i kolory zostaja nietkniete
        if word:find("^%a+://%w") or word:find("^www%.%w") then return url(word) end
    end))
end

local function plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|Hbvurl:(.-)|h.-|h", "%1"):gsub("|H.-|h(.-)|h", "%1"))
end

-- Godzina przed wiadomoscia. Gdy gracz wlaczyl ja w opcjach gry, zostaje tamta.
local function stamp(text)
    if cfg.time == "none" or CHAT_TIMESTAMP_FORMAT then return text end
    return "|cff808080" .. date(cfg.time) .. "|r " .. text
end

local function rewrite(text)
    if cfg.short then text = shorten(text) end
    if cfg.links then text = linkify(text) end
    return stamp(text)
end

local function wrap(cf)
    local add, lines = cf.AddMessage, {}
    history[cf] = lines
    cf.AddMessage = function(self, text, ...)
        if type(text) == "string" then
            text = rewrite(text)
            lines[#lines + 1] = text
            if #lines > KEEP then table.remove(lines, 1) end
        end
        return add(self, text, ...)
    end
    local clear = cf.Clear                      -- okno tymczasowe po /clear albo ponownym uzyciu nie trzyma starych wpisow
    if clear then
        cf.Clear = function(self, ...)
            local l = history[self]
            if l then wipe(l) end
            return clear(self, ...)
        end
    end
end

-- Gra ma te opcje osobno dla kazdego rodzaju wiadomosci; tu jeden przelacznik, bez zmiany ustawien gry.
local TYPES = { "SAY", "YELL", "EMOTE", "TEXT_EMOTE", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
    "BATTLEGROUND", "BATTLEGROUND_LEADER", "WHISPER", "WHISPER_INFORM", "REPLY", "CHANNEL" }
for i = 1, 10 do TYPES[#TYPES + 1] = "CHANNEL" .. i end
local before = {}
local function classColors()
    for _, key in ipairs(TYPES) do
        local info = ChatTypeInfo[key]
        if info then
            if before[key] == nil then before[key] = info.colorNameByClass or false end
            info.colorNameByClass = cfg.classes or before[key]
        end
    end
end

---------------------------------------------------------------------------
-- Kopiowanie
---------------------------------------------------------------------------
local copier
local function show(text, all)
    if not copier then
        copier = CreateFrame("Frame", "BystanderViewChatCopy", UIParent)
        ns.Skin(copier, 0.95)
        copier:SetFrameStrata("DIALOG")
        copier:SetWidth(560)
        copier:SetHeight(380)
        copier:SetPoint("CENTER")
        copier:EnableMouse(true)
        copier:SetMovable(true)
        copier:SetClampedToScreen(true)
        copier:RegisterForDrag("LeftButton")
        copier:SetScript("OnDragStart", function(self) self:StartMoving() end)
        copier:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        table.insert(UISpecialFrames, "BystanderViewChatCopy")
        local title = ns.Text(copier, 13)
        title:SetPoint("TOPLEFT", 10, -10)
        title:SetText("Zaznacz tekst i nacisnij Ctrl+C (na Macu Cmd+C)")
        copier.done = ns.Button(copier, 90, "Zamknij", function() copier:Hide() end)
        copier.done:SetPoint("TOPRIGHT", -8, -6)
        local scroll = CreateFrame("ScrollFrame", nil, copier)
        scroll:SetPoint("TOPLEFT", 10, -36)
        scroll:SetPoint("BOTTOMRIGHT", -10, 10)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetWidth(540)
        box:SetHeight(330)
        box:SetFont(ns.FONT, 13)
        box:SetScript("OnEscapePressed", function() copier:Hide() end)
        scroll:SetScrollChild(box)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            self:SetVerticalScroll(ns.Clamp(self:GetVerticalScroll() - delta * 45, 0, self:GetVerticalScrollRange()))
        end)
        copier.scroll, copier.box = scroll, box
    end
    copier.box:SetText(text)
    copier:Show()
    copier.box:SetFocus()
    if all then copier.box:HighlightText() end
    ns.After(0.1, function() copier.scroll:SetVerticalScroll(copier.scroll:GetVerticalScrollRange()) end)
end

local function openCopy(cf)
    local out = {}
    for i, line in ipairs(history[cf] or {}) do out[i] = plain(line) end
    show(#out > 0 and table.concat(out, "\n") or "Od zalogowania nie bylo tu zadnej wiadomosci.")
end

function ns.CopyChat()
    if not ns.chat then return end
    openCopy(FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) or main)
end

local function onLink(self, link, text, click)
    local address = link:match("^bvurl:(.+)")
    if address then
        show(address, true)
    else
        ChatFrame_OnHyperlinkShow(self, link, text, click)
    end
end

local function onWheel(self, delta)
    if IsShiftKeyDown() then
        if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
    elseif IsControlKeyDown() then
        if delta > 0 then self:PageUp() else self:PageDown() end
    elseif delta > 0 then
        self:ScrollUp()
    else
        self:ScrollDown()
    end
end

---------------------------------------------------------------------------
-- Ubieranie okien gry
---------------------------------------------------------------------------
local function selected(cf)
    return not cf.isDocked or FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) == cf
end

local function paintTab(s)
    local on = selected(s.cf)
    local text, own = s.tab:GetFontString(), s.tab.selectedColorTable       -- szepty maja wlasny kolor
    ns.SetFont(text, cfg, cfg.tabFont)
    if own then text:SetTextColor(own.r, own.g, own.b)
    elseif on then text:SetTextColor(cfg.accent[1], cfg.accent[2], cfg.accent[3])
    else text:SetTextColor(0.65, 0.65, 0.65) end
    s.tabPanel:Paint(cfg, cfg.tabs == "style" and (on and 1 or 0.6) or 0)
end

local function fadeTab(s)
    local tab, on = s.tab, selected(s.cf)
    if tab.alerting then return end                             -- nowa wiadomosc: gra swieci zakladka
    tab.noMouseAlpha, tab.mouseOverAlpha = cfg.tabAlpha * (on and 1 or 0.75), 1
    tab:SetAlpha(s.cf.hasBeenFaded and 1 or tab.noMouseAlpha)
end

local function placeEdit(s)
    local e, gap = s.edit, cfg.pad + 6
    e:ClearAllPoints()
    e:SetHeight(max(22, cfg.font + 10))
    if cfg.edit == "top" then
        e:SetPoint("BOTTOMLEFT", s.cf, "TOPLEFT", -cfg.pad, gap + 30)
        e:SetPoint("BOTTOMRIGHT", s.cf, "TOPRIGHT", cfg.pad, gap + 30)
    else
        e:SetPoint("TOPLEFT", s.cf, "BOTTOMLEFT", -cfg.pad, -gap)
        e:SetPoint("TOPRIGHT", s.cf, "BOTTOMRIGHT", cfg.pad, -gap)
    end
    ns.SetFont(e, cfg, cfg.font)
    if s.header then ns.SetFont(s.header, cfg, cfg.font) end
end

-- Zakladka odczepionego okna.
local function liftTab(cf, x)
    local tab = _G[cf:GetName() .. "Tab"]
    tab:ClearAllPoints()
    tab:SetPoint("BOTTOMLEFT", cf, "TOPLEFT", x - cfg.pad, cfg.pad + 2)
end

local function dress(s)
    local cf = s.cf
    ns.SetFont(cf, cfg, cfg.font)
    cf:SetFading(cfg.fade and true or false)
    cf:SetTimeVisible(cfg.fadeTime)
    if cfg.wheel then
        cf:EnableMouseWheel(true)
        cf:SetScript("OnMouseWheel", onWheel)
    end
    -- doczepione okna maja wspolna ramke z glownym, takze dziennik walki z wlasnym paskiem u gory
    local box, rel, bar = s.panel.box, cf.isDocked and main or cf, 0
    if not cf.isDocked and cf:GetID() == 2 and CombatLogQuickButtonFrame_Custom then bar = CombatLogQuickButtonFrame_Custom:GetHeight() end
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", rel, "TOPLEFT", -cfg.pad, cfg.pad + bar)
    box:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", cfg.pad, -cfg.pad)
    s.panel:Dress(cfg.style, cfg, cfg.border)
    s.tabPanel:Dress(cfg.style, cfg, 0.8, true)
    paintTab(s)
    fadeTab(s)
    if not cf.isDocked and cf:IsShown() then liftTab(cf, 0) end
    if s.edit then
        placeEdit(s)
        s.editPanel:Dress(cfg.style, cfg, 0.8, true)
        -- Historie wpisow prowadzi gra (razem z kanalem), domyslnie dopiero pod Alt+strzalka. Wlasne SetText
        -- pod strzalka skaziloby pole i gra zablokowalaby przywolane /cast.
        s.edit:SetAltArrowKeyMode(not cfg.recall)
    end
    if cf.buttonFrame then cf.buttonFrame:SetParent(cfg.buttons and cf or ns.hidden) end
end

local function strip(name, ...)
    for i = 1, select("#", ...) do
        local t = _G[name .. select(i, ...)]
        if t and t:GetObjectType() == "Texture" then t:SetTexture(nil) end
    end
end

local function adopt(cf)
    local name = cf:GetName()
    local s = { cf = cf, tab = _G[name .. "Tab"], edit = _G[name .. "EditBox"], header = _G[name .. "EditBoxHeader"] }
    skins[cf] = s
    -- gra zmienia tylko kolor i krycie swoich tekstur, wiec raz zdjete nie wracaja
    strip(name, unpack(CHAT_FRAME_TEXTURES))
    strip(name .. "Tab", "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight", "HighlightLeft", "HighlightMiddle", "HighlightRight")
    for _, side in ipairs({ "left", "middle", "right" }) do
        for _, kind in ipairs({ "SelectedTexture", "HighlightTexture" }) do
            local t = s.tab[side .. kind]
            if t then t:SetTexture(nil) end
        end
    end
    s.panel, s.tabPanel = ns.NewPanel(cf), ns.NewPanel(s.tab)
    s.tabPanel.box:SetPoint("BOTTOMLEFT", 3, 1)
    s.tabPanel.box:SetPoint("BOTTOMRIGHT", -3, 1)
    s.tabPanel.box:SetHeight(21)
    if s.edit then
        strip(name .. "EditBox", "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight")
        for _, k in ipairs({ "focusLeft", "focusMid", "focusRight" }) do
            if s.edit[k] then s.edit[k]:SetTexture(nil) end
        end
        s.editPanel = ns.NewPanel(s.edit)
        s.editPanel.box:SetAllPoints()
    end
    cf:SetClampRectInsets(0, 0, 0, 0)
    cf:SetMinResize(150, 50)
    cf:SetMaxResize(1200, 900)
    cf:SetScript("OnHyperlinkClick", onLink)
    if cf:GetID() ~= 2 then wrap(cf) end                        -- dziennik walki ma osobny format i duzo wpisow
    s.down = ns.Button(cf, 70, "Na dol", function() cf:ScrollToBottom() end)
    s.down:SetPoint("TOPLEFT", cf, "TOPRIGHT", 4, -34)             -- poza tekstem, zeby nie zaslaniac linkow
    s.copy = ns.Button(cf, 70, "Kopiuj", function() openCopy(cf) end)
    s.copy:SetPoint("TOPLEFT", cf, "TOPRIGHT", 4, -60)
    for _, b in ipairs({ s.down, s.copy }) do
        b:SetFrameLevel(cf:GetFrameLevel() + 4)
        b:Hide()
    end
    return s
end

-- Zakladki gry staja nad ramka, a nie na niej.
local function liftTabs()
    GENERAL_CHAT_DOCK:SetPoint("BOTTOMLEFT", main, "TOPLEFT", -cfg.pad, cfg.pad + 5)
    GENERAL_CHAT_DOCK:SetPoint("BOTTOMRIGHT", main, "TOPRIGHT", cfg.pad, cfg.pad + 5)
end

---------------------------------------------------------------------------
-- Polozenie i rozmiar glownego okna
---------------------------------------------------------------------------
local function round(v) return floor(v + 0.5) end

-- Bez wlasnych ustawien opcje i uchwyt pokazuja to, co jest w grze.
local function track()
    if not cfg.sized then cfg.width, cfg.height = round(main:GetWidth()), round(main:GetHeight()) end
    if not ns.db.pos.chat and main:GetLeft() then element.default = { "BOTTOMLEFT", round(main:GetLeft()), round(main:GetBottom()) } end
end

local own, busy                 -- own: stoi tam, gdzie kazal dodatek
local function place()
    if busy then return end
    busy = true
    if ns.db.pos.chat then
        main:SetMovable(true)
        main:SetUserPlaced(true)                                -- gra nie przestawia okna razem z paskami akcji
        ns.Place(main, "chat")
        own = true
    elseif own then
        own = false
        FCF_RestorePositionAndDimensions(main)
        if not main:IsUserPlaced() then
            main:ClearAllPoints()
            main:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 95)
            UIParent_ManageFramePositions()
        end
    end
    if cfg.sized then
        main:SetWidth(cfg.width)
        main:SetHeight(cfg.height)
    end
    track()
    busy = false
end

-- Rozmiar zmieniony uchwytem, kolkiem albo w opcjach. Lewy dolny rog zostaje na miejscu.
local function resize(w, h)
    local l, b = main:GetLeft(), main:GetBottom()
    cfg.sized = true
    cfg.width, cfg.height = round(ns.Clamp(w, 200, 1000)), round(ns.Clamp(h, 60, 800))
    if l then ns.db.pos.chat = ns.ToPoint(l, b, cfg.width, cfg.height) end
    place()
end

-- Gracz przesunal albo rozciagnal okno sposobem z gry.
local function follow(cf)
    if cf ~= main or busy then return end
    cfg.sized = true
    cfg.width, cfg.height = round(cf:GetWidth()), round(cf:GetHeight())
    ns.db.pos.chat = ns.ToPoint(cf:GetLeft(), cf:GetBottom(), cfg.width, cfg.height)
    place()
end

function ns.SizeChat()
    if ns.chat then resize(cfg.width, cfg.height) end
end

---------------------------------------------------------------------------
-- Podglad w opcjach
---------------------------------------------------------------------------
local stage
local SAMPLE = {
    "|cffffc0c0[2]|r [|cffff7d0aMruk|r]: szukam grupy do ICC",
    "|cff40ff40[G]|r [|cff69ccf0Liselle|r]: czesc wszystkim!",
    "|cffaaaaff[P]|r [|cfff58cbaTarcza|r]: gotowi?",
    "|cffff80ff[Szept]|r [|cffabd473Lowca|r]: |cff66ccff[warmane.com]|r",
}
function ns.ShowChatPreview(parent)
    if not ns.chat then return end
    if not stage then
        stage = CreateFrame("Frame", nil, parent)
        ns.chatPreview = stage
        stage:SetWidth(200)
        stage:SetHeight(210)
        stage:SetPoint("CENTER", 0, 10)
        stage.panel = ns.NewPanel(stage)
        stage.tabs, stage.lines = {}, {}
        for i, name in ipairs({ "Ogolny", "Gildia" }) do
            local t = CreateFrame("Frame", nil, stage)
            t:SetWidth(72)
            t:SetHeight(21)
            t.panel = ns.NewPanel(t)
            t.panel.box:SetAllPoints()
            t.text = ns.Text(t, 12, "CENTER")
            t.text:SetPoint("CENTER")
            t.text:SetText(name)
            stage.tabs[i] = t
        end
        for i, text in ipairs(SAMPLE) do
            local t = ns.Text(stage, 12)
            t:SetWidth(200)
            if i == 1 then t:SetPoint("TOPLEFT") else t:SetPoint("TOPLEFT", stage.lines[i - 1], "BOTTOMLEFT", 0, -3) end
            stage.lines[i] = t
        end
        local e = CreateFrame("Frame", nil, stage)
        e.panel = ns.NewPanel(e)
        e.panel.box:SetAllPoints()
        e.text = ns.Text(e, 12)
        e.text:SetPoint("LEFT", 12, 0)
        e.text:SetText("|cff40ff40Gildia:|r hej")
        stage.edit = e
    end
    local pad = min(cfg.pad, 20)
    stage.panel.box:ClearAllPoints()
    stage.panel.box:SetPoint("TOPLEFT", -pad, pad)
    stage.panel.box:SetPoint("BOTTOMRIGHT", pad, -pad)
    stage.panel:Dress(cfg.style, cfg, cfg.border)
    for i, t in ipairs(stage.tabs) do
        t:ClearAllPoints()
        t:SetPoint("BOTTOMLEFT", stage, "TOPLEFT", (i - 1) * 78 - pad + 3, pad + 5)
        t.panel:Dress(cfg.style, cfg, 0.8, true)
        t.panel:Paint(cfg, cfg.tabs == "style" and (i == 1 and 1 or 0.6) or 0)
        ns.SetFont(t.text, cfg, cfg.tabFont)
        if i == 1 then t.text:SetTextColor(cfg.accent[1], cfg.accent[2], cfg.accent[3]) else t.text:SetTextColor(0.65, 0.65, 0.65) end
    end
    for i, t in ipairs(stage.lines) do
        ns.SetFont(t, cfg, cfg.font)
        t:SetText(stamp(SAMPLE[i]))
    end
    local e, height = stage.edit, max(22, cfg.font + 10)
    e:ClearAllPoints()
    e:SetWidth(200 + 2 * pad)
    e:SetHeight(height)
    if cfg.edit == "top" then e:SetPoint("BOTTOM", stage, "TOP", 0, pad + 36) else e:SetPoint("TOP", stage, "BOTTOM", 0, -pad - 6) end
    e.panel:Dress(cfg.style, cfg, 0.8, true)
    ns.SetFont(e.text, cfg, cfg.font)
    stage:Show()
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function ns.ApplyChat()
    if not ns.chat then return end
    cfg = ns.db.chat
    for _, name in ipairs(CHAT_FRAMES) do
        local cf = _G[name]
        dress(skins[cf] or adopt(cf))
    end
    for f, parent in pairs(ns.chat.extras) do f:SetParent(cfg.buttons and parent or ns.hidden) end
    liftTabs()
    classColors()
    place()
    if stage and stage:IsShown() then ns.ShowChatPreview() end
end

-- Przyciski na oknie: kopiowanie pod kursorem, powrot na dol po przewinieciu.
local acc = 0
local function watch(_, elapsed)
    acc = acc + elapsed
    if acc < 0.15 then return end
    acc = 0
    for cf, s in pairs(skins) do
        if cf:IsShown() then
            if cfg.copy and cf:GetID() ~= 2 and (MouseIsOver(cf, 0, 0, 0, 78) or MouseIsOver(s.copy)) then s.copy:Show() else s.copy:Hide() end
            if cf:AtBottom() then s.down:Hide() else s.down:Show() end
        end
    end
end

-- Dwa dodatki ubierajace to samo okno przeszkadzalyby sobie nawzajem.
local OTHERS = { "Chatter", "Prat-3.0", "Prat", "ElvUI", "BasicChatMods" }

function ns.InitChat()
    for _, name in ipairs(OTHERS) do
        if IsAddOnLoaded(name) then ns.chatRival = name return end
    end
    main = ChatFrame1
    cfg = ns.db.chat
    ns.chat = { skins = skins, history = history, extras = {} }
    for _, name in ipairs({ "ChatFrameMenuButton", "FriendsMicroButton" }) do
        local f = _G[name]
        if f then ns.chat.extras[f] = f:GetParent() end
    end
    element = {
        key = "chat", name = "Okno czatu", short = "Czat", page = "chat", group = "main", default = { "BOTTOMLEFT", 32, 95 },
        size = function() return main:GetWidth(), main:GetHeight() end, apply = place, resize = resize,
        scale = function(delta) resize(cfg.width + delta * 20, cfg.height + delta * 8) end,
    }
    ns.AddElement(element)
    ns.ApplyChat()

    local waiting
    local function later()                                      -- gra rozsyla te zdarzenia tez wlasnym ramkom
        if waiting then return end
        waiting = true
        ns.After(0, function()
            waiting = false
            ns.ApplyChat()
        end)
    end
    ns.On("PLAYER_ENTERING_WORLD UPDATE_CHAT_WINDOWS UPDATE_FLOATING_CHAT_WINDOWS", later)
    ns.On("UPDATE_CHAT_COLOR_NAME_BY_CLASS", function(key, on)
        key = key:upper()
        before[key] = on or false
        if key == "WHISPER" then before.REPLY = on or false end    -- gra trzyma REPLY w parze z WHISPER
        ns.After(0, classColors)
    end)
    hooksecurefunc("FCF_OpenTemporaryWindow", function()
        for _, name in ipairs(CHAT_FRAMES) do
            local cf = _G[name]
            if cf and not skins[cf] then adopt(cf) end
        end
        later()
    end)
    hooksecurefunc("FCF_DockFrame", later)
    hooksecurefunc("FCF_UnDockFrame", later)
    hooksecurefunc("FCFDock_SetPrimary", liftTabs)
    hooksecurefunc("FCF_SetTabPosition", function(cf, x) if not cf.isDocked then liftTab(cf, x) end end)
    hooksecurefunc("FCF_SavePositionAndDimensions", follow)
    hooksecurefunc("FCF_RestorePositionAndDimensions", function(cf) if cf == main then place() end end)
    hooksecurefunc("UIParent_ManageFramePositions", function() if ns.db.pos.chat then place() end end)
    -- rozmiar czcionki wybrany w menu gry; bez self wola to sama gra
    hooksecurefunc("FCF_SetChatWindowFontSize", function(self, _, size)
        if not self then later() return end
        cfg.font = size or self.value or cfg.font
        ns.ApplyChat()
    end)
    hooksecurefunc("FCFTab_UpdateColors", function(tab)
        local s = skins[_G["ChatFrame" .. tab:GetID()]]
        if s and s.tab == tab then paintTab(s) end
    end)
    hooksecurefunc("FCFTab_UpdateAlpha", function(cf) if skins[cf] then fadeTab(skins[cf]) end end)
    CreateFrame("Frame"):SetScript("OnUpdate", watch)
end
