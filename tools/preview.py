"""Rysuje dodatek bez gry: uruchamia go na atrapie z tests/ i sklada obraz z prawdziwych ramek i tekstur.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
from itertools import groupby
import os
import re
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from run import start  # noqa: E402

MEDIA, DOCS = ROOT / "BystanderView" / "media", ROOT / "docs"
STRATA = ["BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG"]
LAYERS = {"BACKGROUND": 0, "BORDER": 1, "ARTWORK": 2, "OVERLAY": 3}
FONTS = ["/System/Library/Fonts/Supplemental/Arial Narrow.ttf", "C:/Windows/Fonts/ARIALN.TTF", "DejaVuSansCondensed.ttf"]


@lru_cache(None)
def font(size):
    for f in FONTS:
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default(size)


def glyph(name):
    """Kostka, moneta, krysztal i krzyzyk w miejscu przyciskow gry."""
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if "Dice" in name:
        d.rounded_rectangle((18, 18, 110, 110), 18, fill=(205, 60, 50), outline=(60, 10, 10), width=6)
        for x, y in ((42, 42), (86, 42), (64, 64), (42, 86), (86, 86)): d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(255, 240, 225))
    elif "Coin" in name:
        d.ellipse((14, 14, 114, 114), fill=(235, 180, 50), outline=(95, 60, 5), width=7)
        d.ellipse((34, 34, 94, 94), outline=(150, 100, 15), width=7)
    elif "DE" in name:
        d.polygon(((64, 8), (100, 52), (64, 120), (28, 52)), fill=(150, 95, 235), outline=(45, 15, 90))
        d.polygon(((64, 8), (64, 120), (28, 52)), fill=(195, 150, 255))
    else:
        for w, c in ((30, (70, 10, 10)), (18, (225, 60, 50))):
            d.line((28, 28, 100, 100), fill=c, width=w)
            d.line((28, 100, 100, 28), fill=c, width=w)
    return np.asarray(im, float) / 255


@lru_cache(None)
def texture(name):
    if name == "Interface\\Buttons\\WHITE8X8": return np.ones((8, 8, 4))
    if "BystanderView\\media\\" in name:
        return np.asarray(Image.open(MEDIA / (name.split("\\")[-1] + ".tga")).convert("RGBA"), float) / 255
    if "UI-GroupLoot-" in name: return glyph(name)
    # ikona gry: kolorowe pole
    h = zlib.crc32(name.encode())
    a = np.ones((16, 16, 4))
    a[..., :3] = np.array([0.3 + (h >> s & 255) / 420 for s in (0, 8, 16)]) * np.linspace(1.15, 0.7, 16)[:, None, None]
    return a.clip(0, 1)


class Shot:
    def __init__(self, lua, rect, k=2, sky=((0.29, 0.34, 0.36), (0.34, 0.32, 0.25))):
        self.lua, self.k, (self.l, self.b, self.r, self.t) = lua, k, rect
        self.w, self.h = round((self.r - self.l) * k), round((self.t - self.b) * k)
        way = np.linspace(0, 1, self.h)[:, None, None]
        self.px = np.array(sky[0]) * (1 - way) + np.array(sky[1]) * way + np.zeros((self.h, self.w, 3))
        self.rect = lua.eval("RECT")
        self.frames = []
        for root in ("WorldFrame", "UIParent"): self.walk(lua.globals()[root], 1.0, 1.0)
        # jak w grze: ramki z tego samego poziomu rysuja sie warstwami na przemian, a nie jedna po drugiej
        self.frames.sort(key=lambda v: v[:3])
        for _, group in groupby(self.frames, key=lambda v: v[:2]):
            group = [v[3:] for v in group]
            for v in group: self.backdrop(*v)
            parts = [(LAYERS[c.layer or "ARTWORK"], c.kind == "FontString", n, c, alpha, scale) for n, (f, alpha, scale) in enumerate(group)
                     for c in f.kids.values() if c.kind in ("Texture", "FontString") and c.shown]
            for _, words, _, c, alpha, scale in sorted(parts, key=lambda v: v[:3]):
                if words: self.text(c, alpha * c.alpha, scale)
                else: self.image(c, alpha * c.alpha)

    def walk(self, f, alpha, scale):
        if not f.shown: return
        alpha, scale = alpha * (f.alpha or 1), scale * (f.scale or 1)
        self.frames.append((STRATA.index(f.strata), f.level, len(self.frames), f, alpha, scale))
        for c in f.kids.values():
            if c.kids and c.kind not in ("Texture", "FontString"): self.walk(c, alpha, scale)

    def backdrop(self, f, alpha, scale):
        if f.bd:
            box = self.rect(f)
            if f.bdc: self.fill(box, list(f.bdc.values()), alpha)
            if f.bdb and f.bd.edgeFile:
                l, b, r, t = box
                for part in ((l, b, r, b + scale), (l, t - scale, r, t), (l, b, l + scale, t), (r - scale, b, r, t)):
                    self.fill(part, list(f.bdb.values()), alpha)

    def span(self, box):
        l, b, r, t = box
        return round((l - self.l) * self.k), round((self.t - t) * self.k), round((r - self.l) * self.k), round((self.t - b) * self.k)

    def put(self, x0, y0, a, add=False):
        h, w = a.shape[:2]
        cx, cy = max(0, -x0), max(0, -y0)
        a = a[cy:max(cy, min(h, self.h - y0)), cx:max(cx, min(w, self.w - x0))]
        if not a.size: return
        spot = self.px[y0 + cy:y0 + cy + a.shape[0], x0 + cx:x0 + cx + a.shape[1]]
        spot[:] = spot + a[..., :3] * a[..., 3:] if add else spot * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]

    def fill(self, box, color, alpha):
        x0, y0, x1, y1 = self.span(box)
        a = np.empty((max(1, y1 - y0), max(1, x1 - x0), 4))
        a[:] = [*color[:3], (color[3] if len(color) > 3 else 1) * alpha]
        self.put(x0, y0, a)

    def image(self, t, alpha):
        if t.rgba: return self.fill(self.rect(t), list(t.rgba.values()), alpha)
        if not t.tex or t.mark: return
        x0, y0, x1, y1 = self.span(self.rect(t))
        if x1 <= x0 or y1 <= y0 or x1 - x0 > 4000: return
        a = texture(t.tex)
        l, r, top, low = t.tc.values() if t.tc else (0, 1, 0, 1)
        H, W = a.shape[:2]
        im = Image.fromarray((a * 255).astype("uint8"))
        if l > r: im, l, r = im.transpose(Image.FLIP_LEFT_RIGHT), 1 - l, 1 - r
        im = im.resize((x1 - x0, y1 - y0), Image.BILINEAR, box=(l * W, top * H, max(r * W, l * W + 0.01), max(low * H, top * H + 0.01)))
        a = np.asarray(im, float) / 255
        if t.grey: a[..., :3] = (a[..., :3] * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
        if t.grad:
            way, *c = t.grad.values()
            c1, c2 = np.array(c[:4]), np.array(c[4:])
            v = np.linspace(1, 0, a.shape[0])[:, None, None] if way == "VERTICAL" else np.linspace(0, 1, a.shape[1])[None, :, None]
            a = a * (c1 * (1 - v) + c2 * v)
        elif t.vc: a = a * np.array(list(t.vc.values()))
        a[..., 3] *= alpha
        self.put(x0, y0, a.clip(0, 1), t.blend == "ADD")

    def text(self, t, alpha, scale):
        if not t.text or not len(t.pts): return
        base = tuple(t.tcol.values()) if t.tcol else (1, 1, 1)
        runs, color = [], base
        for piece in re.split(r"(\|c[0-9a-fA-F]{8}|\|r)", t.text):
            if piece.startswith("|c"): color = tuple(int(piece[i:i + 2], 16) / 255 for i in (4, 6, 8))
            elif piece == "|r": color = base
            elif piece: runs.append((piece, color))
        f = font(max(5, round(t.font * scale * self.k)))
        width = sum(f.getlength(p) for p, _ in runs)
        l, b, r, top = self.rect(t)
        anchor = [p[1] for p in t.pts.values()][:1]
        side = "L" if "LEFT" in anchor[0] else "R" if "RIGHT" in anchor[0] else "C"
        if t.w and t.j: side = {"LEFT": "L", "RIGHT": "R"}.get(t.j, "C")
        x = {"L": (l - self.l) * self.k, "R": (r - self.l) * self.k - width, "C": ((l + r) / 2 - self.l) * self.k - width / 2}[side]
        y = (self.t - (b + top) / 2) * self.k
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        edge = max(1, round(0.8 * self.k * scale)) * (2 if t.outline == "THICKOUTLINE" else 1) if t.outline else 0
        for p, c in runs:
            d.text((x, y), p, font=f, anchor="lm", fill=tuple(int(v * 255) for v in c) + (255,), stroke_width=edge, stroke_fill=(0, 0, 0, 255))
            x += f.getlength(p)
        cut = im.getbbox()
        if cut: self.put(cut[0], cut[1], np.asarray(im.crop(cut), float) / 255 * [1, 1, 1, alpha])

    def save(self): return Image.fromarray((self.px.clip(0, 1) * 255).astype("uint8"))


def crop(lua, name):
    l, b, r, t = lua.eval("RECT")(lua.eval(name))
    return l, b, r, t


def join(images, cols, gap=6, back=(24, 25, 28)):
    w, h = max(i.width for i in images), max(i.height for i in images)
    rows = -(-len(images) // cols)
    out = Image.new("RGB", (cols * (w + gap) - gap, rows * (h + gap) - gap), back)
    for n, i in enumerate(images): out.paste(i, (n % cols * (w + gap), n // cols * (h + gap)))
    return out


NOCHAT = "for _,n in ipairs(CHAT_FRAMES) do _G[n].shown=false _G[n..'Tab'].shown=false end"
SCENE = """
UNITS.player.hp=21400 UNITS.player.max=26800 UNITS.player.pw=9100 UNITS.player.pmax=13000 UNITS.player.combat=true COMBO=3
UNITS.target={guid="T",name="Przeciwnik",class="MAGE",player=true,hp=15200,max=24100,pw=9000,pmax=15000,ptype=0,level=80,react=2}
CASTS.target={name="Kula ognia",from=NOW*1000-900,to=NOW*1000+60000}
AURAS.targetHELPFUL={{name="A",icon="a1"},{name="B",icon="a2"},{name="C",icon="a5"}} AURAS.targetHARMFUL={{name="D",icon="a3",who="player",dur=20,ends=NOW+19},{name="E",icon="a4"}}
%s fire("PLAYER_TARGET_CHANGED") for i=1,10 do _G["ShapeshiftButton"..i].shown=false _G["PetActionButton"..i].shown=false end
""" % NOCHAT


def hud(themes):
    lua = start()
    lua.execute(SCENE)
    shots = []
    keys = lua.eval("#NS.themes") if themes else lua.eval("#NS.styles")
    for i in range(1, keys + 1):
        if themes: lua.execute(f'NS.UseSet(NS.themes[{i}],"both")')
        else: lua.execute(f'NS.db.hud.style=NS.styles[{i}].key NS.ApplyHud()')
        lua.execute('CASTS.target.from=NOW*1000-9000 CASTS.target.to=NOW*1000+6000 step(2.4)')
        # kadr zalezy od ukladu, a kafelek ma zawsze ten sam rozmiar
        kind = lua.eval("NS.StyleOf(NS.db.hud.style).kind")
        w, h, y = (470, 390, 412) if kind == "side" else (650, 540, 330)
        wide = 640 if themes else 330
        im = Shot(lua, (682.5 - w / 2, y - h / 2, 682.5 + w / 2, y + h / 2), wide / w).save()
        label = lua.eval(f"NS.themes[{i}].name" if themes else f"NS.styles[{i}].name")
        ImageDraw.Draw(im).text((8, 5), label if themes else f"{i}. {label}", font=font(26 if themes else 18), fill=(255, 220, 90))
        shots.append(im)
    return shots


def plates(themes):
    lua = start()
    lua.execute(NOCHAT)
    lua.execute("""PLAYERS.P1="MAGE" UNITS.target={guid="P1",name="Frostina",class="MAGE",player=true,hp=62,max=100}
    newPlate("Frostina",{x=-190,y=0,hp=14900,max=24000}) newPlate("Zlodziej",{x=0,y=0,hp=4200,max=12000,color={1,1,0},alpha=0.99}) newPlate("Lord Marrowgar",{x=210,y=8,hp=88,boss=true,alpha=0.99})
    NS.hud.shown=false NS.points.shown=false for _,b in pairs(NS.bars) do b.shown=false end PlayerFrame.shown=false
    CASTS.target=nil step(0.2) log("SPELL_CAST_START","B1","Lord Marrowgar",0x800,nil,nil,0,9001,"Czar9001",1)""")
    shots = []
    keys = [i for i in range(1, lua.eval("#NS.styles") + 1) if lua.eval(f"NS.styles[{i}].kind") == "bar"] if not themes else range(1, lua.eval("#NS.themes") + 1)
    for i in keys:
        if themes: lua.execute(f'NS.UseSet(NS.themes[{i}],"both")')
        else: lua.execute(f'NS.db.plates.style=NS.styles[{i}].key NS.ApplyPlates()')
        lua.execute("""for _,id in ipairs{642,1719,118} do log("SPELL_AURA_APPLIED","P1","Frostina",0x400,"P1","Frostina",0x400,id,"Czar"..id,1,"BUFF") end
        log("SPELL_CAST_START","B1","Lord Marrowgar",0x800,nil,nil,0,9001,"Czar9001",1) step(1)""")
        im = Shot(lua, (365, 345, 1000, 450), 640 / 635 if themes else 1.4).save()
        label = lua.eval(f"NS.themes[{i}].name" if themes else f"NS.styles[{i}].name")
        if not themes: ImageDraw.Draw(im).text((8, 5), label, font=font(22), fill=(255, 220, 90))
        shots.append(im)
    return shots


def ranks():
    """Oznaczenia rang na nameplatach i przy celu, w kilku stylach."""
    shots = []
    for style, look in (("soft", 'rank="dragon"'), ("gold", 'rank="both"'), ("castle", 'rank="dragon" L.rankAt="name"'), ("tron", 'rank="text" L.rankGlow="all"')):
        lua = start()
        lua.execute(NOCHAT)
        lua.execute(f"""local L=NS.db.plates.look L.{look} NS.db.plates.style="{style}" NS.db.plates.scale=1.15 NS.ApplyPlates()
        NS.hud.shown=false NS.points.shown=false for _,b in pairs(NS.bars) do b.shown=false end PlayerFrame.shown=false
        newPlate("Wilk",{{x=-470,hp=80,color={{1,1,0}}}}) newPlate("Ogr",{{x=-240,hp=70,elite=true}}) newPlate("Broken Tooth",{{x=-10,hp=90}}) newPlate("Vyragosa",{{x=220,hp=55,elite=true}}) newPlate("Krol Lisz",{{x=450,hp=88,elite=true,boss=true}}) step(1)""")
        shots.append(Shot(lua, (105, 345, 1270, 418), 1.2).save())
    return join(shots, 1)


CHAT = ["|cffffc0c0[2]|r [|cffff7d0aMruk|r]: szukam grupy do ICC 25, tank i healer", "|cff40ff40[G]|r [|cff69ccf0Liselle|r]: czesc wszystkim!",
        "|cffaaaaff[P]|r [|cfff58cbaTarcza|r]: gotowi?", "|cffaaaaff[P]|r [|cffabd473Lowca|r]: tak", "|cffff80ff[Szept]|r [|cffc79c6eTopor|r]: |cff66ccff[www.warmane.com]|r",
        "|cff40ff40[G]|r [|cffffffffKaplan|r]: rajd o 20:00", "|cff00aa00Otrzymujesz lup:|r |cffa335ee[Miecz z Mrozu]|r"]


def chat(style):
    lua = start()
    lines = "{" + ",".join(f'"{t}"' for t in CHAT) + "}"
    lua.execute(f"""NS.hud.shown=false NS.points.shown=false for _,b in pairs(NS.bars) do b.shown=false end PlayerFrame.shown=false ChatFrame3Tab.shown=false
    ChatFrame1Tab.fs.text="Ogolny" ChatFrame2Tab.fs.text="Walka" for i=1,2 do local t=_G["ChatFrame"..i.."Tab"] t:ClearAllPoints() t:SetPoint("BOTTOMLEFT",GENERAL_CHAT_DOCK,"BOTTOMLEFT",(i-1)*82,-3) t.fs:SetPoint("CENTER",0,-5) t.level=5 end
    ChatFrame1EditBoxHeader.text="|cff40ff40Gildia:|r hej" ChatFrame1EditBoxHeader:SetPoint("LEFT",12,0)
    for _,t in ipairs(NS.themes) do if t.chat.style=="{style}" then NS.UseSet(t,"chat") break end end NS.db.chat.style="{style}" NS.ApplyChat()
    local up for i,text in ipairs({lines}) do local f=ChatFrame1:CreateFontString(nil,"ARTWORK") NS.SetFont(f,NS.db.chat,14) f:SetText("|cff80808020:1"..i.."|r "..text) f:SetPoint("TOPLEFT",0,-(i-1)*17) end step(1)""")
    im = Shot(lua, (6, 50, 488, 262), 1.25).save()
    ImageDraw.Draw(im).text((im.width - 8, 6), lua.eval(f'NS.ChatStyle("{style}").name'), font=font(20), anchor="ra", fill=(255, 220, 90))
    return im


def loot(style):
    """Losowanie i okno lupu w jednym stylu."""
    lua = start()
    lua.execute(NOCHAT)
    lua.execute(f"""NS.hud.shown=false NS.points.shown=false for _,b in pairs(NS.bars) do b.shown=false end PlayerFrame.shown=false
    local c=NS.db.loot c.style="{style}" c.grow="down" c.at="fixed" c.result="all" NS.ApplyLoot() NS.TestRolls()
    click(NS.loot.rows[2].buttons[1]) step(3)
    INFO[1]={{"a","l",4,264,80,"Armor","Plate",1,"INVTYPE_CHEST"}} INFO[2]={{"b","l",2,1,1,"Trade Goods","Cloth",20,""}} UNITS.target={{guid="T",name="Lord Marrowgar",hp=0,max=1,dead=true,level=80}}
    SLOTS={{{{name="38 Gold 20 Silver",coin=true}},{{name="Zbroja z Mrozu",q=4,count=1,link=link(1,"x"),tex="q9"}},{{name="Frostweave Cloth",q=2,count=4,link=link(2,"y"),tex="q12"}}}}
    fire("LOOT_OPENED",0) NS.loot.box:ClearAllPoints() NS.loot.box:SetPoint("TOPLEFT",NS.loot.rows[1],"TOPRIGHT",24,0)""")
    l, b, r, t = crop(lua, "NS.loot.rows[1]")
    im = Shot(lua, (l - 14, t - 200, r + 285, t + 28), 1.4).save()
    ImageDraw.Draw(im).text((8, 5), lua.eval(f'NS.ChatStyle("{style}").name'), font=font(20), fill=(255, 220, 90))
    return im


ITEMS = """for i,v in ipairs{{4,"Armor","Plate"},{4,"Weapon","Sword"},{3,"Armor","Mail"},{3,"Weapon","Axe"},{2,"Armor","Cloth"},{1,"Consumable","Potion",20},{1,"Consumable","Flask",20},{2,"Trade Goods","Herb",20},{1,"Trade Goods","Cloth",20},{3,"Trade Goods","Gem",20},{0,"Miscellaneous","Junk",5},{5,"Weapon","Mace"}} do item(i,"Rzecz "..i,v[1],v[2],v[3],v[4] or 1) end FAMILYOF[8]=32
local function fill(t,n,share,seed) t.n=n for i=1,n do if (i*37+seed*13)%100<share then local id=(i*7+seed*5)%12+1 if (t.kind or 0)>0 then id=8 end t[i]={id,INFO[id][8]>1 and (i*3+seed)%INFO[id][8]+1 or 1} end end end
"""
QUIET = NOCHAT + " NS.hud.shown=false NS.points.shown=false for _,b in pairs(NS.bars) do b.shown=false end PlayerFrame.shown=false "


def bags():
    """Torby z paskiem wymiany, bank i bank gildii."""
    lua = start(ITEMS + """fill(BAGS[0],16,75,1) fill(BAGS[1],22,70,2) fill(BAGS[2],22,60,3) fill(BAGS[3],20,50,4) BAGS[4].kind=32 fill(BAGS[4],28,40,5) for i=20,23 do WEAR[i]=i end
    fill(BAGS[-1],28,80,6) fill(BAGS[5],20,70,7) fill(BAGS[6],20,45,8) WEAR[68]=68 WEAR[69]=69 MONEY=48231507
    GTABS={{"Mikstury",1,1,-1,-1},{"Bron",1,1,5,3},{"Materialy",1,1,-1,-1},{"Oficerowie",nil,nil,0,0}} for i=1,4 do GBANK[i]={} fill(GBANK[i],98,45,i) end GMONEY=1284500000""")
    lua.execute(QUIET + "openBank()")
    def shot(name):
        l, b, r, t = crop(lua, name)
        return Shot(lua, (l - 6, b - 6, r + 6, t + 6), 1.2).save()
    lua.execute("click(NS.bags.inv.change) click(NS.bags.bank.change) step(0.1)")
    swap, bank = shot("BystanderViewInv"), shot("BystanderViewBank")
    lua.execute("local w=NS.bags.inv for _,s in ipairs(w.strip) do if s.bag==2 then s.scripts.OnEnter(s) end end")
    hover = shot("BystanderViewInv")
    lua.execute("NS.bags.bank.frame:Hide() openGuild()")
    guild = shot("BystanderViewGuildBank")
    return join([swap, hover, bank, guild], 2)


def moving(what, style):
    lua = start()
    lua.execute(SCENE)
    lua.execute("ChatFrame1.shown=true")
    lua.execute(f"""NS.db.hud.style="{style}" NS.ApplyHud() NS.SetUnlocked(true,"{what}") step(1.9)
    for _,f in ipairs(FRAMES) do if f.e and f.e.key=="{'target.power' if what == 'parts' else 'target.side'}" then click(f) end end step(0.1)""")
    return Shot(lua, (150, 0, 1215, 768), 1).save()


def window(page, before="", after=""):
    lua = start()
    lua.execute(f'{NOCHAT} step(0.2) for _,b in pairs(NS.bars) do b.shown=false end NS.hud.shown=false {before} NS.OpenPage("{page}") {after} step(2.6)')
    l, b, r, t = crop(lua, "NS.options")
    return Shot(lua, (l - 4, b - 4, r + 268, t + 4), 1.6).save()


def stack(a, b):
    out = Image.new("RGB", (a.width, a.height + b.height))
    out.paste(a, (0, 0))
    out.paste(b, (0, a.height))
    return out


def options():
    wheel = "for _=1,%d do NS.options.scripts.OnMouseWheel(NS.options,-1) end"
    return join([
        window("place", 'NS.ApplyHud()'), window("chat", 'NS.db.chat.style="gold" NS.ApplyChat()'), window("loot"), window("bags"),
        window("hudlook", 'NS.db.hud.style="arcgold" NS.db.hud.look.gradient="color" NS.db.hud.look.color2={1,0.8,0.2} NS.ApplyHud()'),
        window("platestyle", 'NS.db.plates.style="dragon" NS.db.plates.look.mark="mark_blade" NS.db.plates.look.markColor={1,0.5,0.15} NS.ApplyPlates()', wheel % 6)], 1)


IMAGES = {
    "style": lambda: join(hud(False), 9),
    "nameplates": lambda: join(plates(False), 2),
    "zestawy": lambda: join([stack(a, b) for a, b in zip(hud(True), plates(True))], 4),
    "rangi": ranks,
    "czat": lambda: join([chat(s["key"]) for s in start().eval("NS.chatStyles").values()], 4),
    "loot": lambda: join([loot(k) for k in ("soft", "clean", "glass", "steel", "rune", "neon")], 2),
    "torby": bags,
    "przesuwanie": lambda: join([moving("main", "sidemech"), moving("parts", "sidemech")], 2),
    "opcje": options,
}


def draw(name): IMAGES[name]().save(DOCS / f"{name}.png", optimize=True)


if __name__ == "__main__":
    DOCS.mkdir(exist_ok=True)
    if len(sys.argv) > 1:                   # python tools/preview.py strona plik.png [kod Lua]: jedna strona opcji
        window(sys.argv[1], *sys.argv[3:]).save(sys.argv[2])
        sys.exit()
    with ProcessPoolExecutor(max(1, (os.cpu_count() or 2) - 2)) as pool: list(pool.map(draw, IMAGES))
