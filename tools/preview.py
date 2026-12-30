"""Rysuje dodatek bez gry: uruchamia go na atrapie z tests/ i sklada obraz z prawdziwych ramek i tekstur.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from draw import Shot, font, join  # noqa: E402
from run import start  # noqa: E402


def crop(lua, name):
    l, b, r, t = lua.eval("RECT")(lua.eval(name))
    return l, b, r, t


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
        return Shot(lua, (l - 12, b - 12, r + 12, t + 12), 1.2).save()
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
    return Shot(lua, (l - 12, b - 12, r + 288, t + 12), 1.6).save()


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
