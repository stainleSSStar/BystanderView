# BystanderView

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 302 stylach, 130 stylow nameplate'ow z uzytymi umiejetnosciami przeciwnikow, znak elite i rare, okno czatu z godzina wiadomosci w 67 stylach, losowanie lootu i okno lupu w kolorach rzadkosci, jedno okno na torby, bank i bank gildii z sortowaniem, 71 gotowych zestawow, zaznaczanie przeciwnikow, ktorzy cie atakuja, edytor wygladu z podgladem na zywo i paski akcji. Paski, czat, loot, caly HUD i kazda jego czesc mozna przesuwac mysza albo ustawic co do piksela.

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderView/releases/latest)** / [Instrukcja](BystanderView/README.txt) / [Kod Lua](BystanderView)

![Gotowe zestawy](docs/zestawy.png)

![Style HUD-a](docs/style.png)

![Nameplate'y](docs/nameplates.png)

![Elite, rare i boss](docs/rangi.png)

![Okno czatu](docs/czat.png)

![Losowanie i okno lupu](docs/loot.png)

![Torby, bank i bank gildii](docs/torby.png)

![Przesuwanie](docs/przesuwanie.png)

![Okno opcji](docs/opcje.png)

*Podglad wygenerowany poza gra z danych testowych, z polami zamiast ikon.*

> **Stan:** wersja 1.7.0 zostala sprawdzona w grze. Poprawki z 1.7.1 (ikony lootu), style z 1.8.0, 1.9.0, 1.10.0, 1.11.0, 1.13.0, 1.14.0, 1.14.1 i 1.15.0 przeszly na razie tylko testy na atrapie API 3.3.5a. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderView/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Instalacja, obsluga, komendy i ograniczenia: [README.txt](BystanderView/README.txt). Do gry kopiuje sie tylko wewnetrzny folder [BystanderView](BystanderView).

## Zmiany w 1.15.0

- Naprawione: lista "Kto mnie atakuje" gubila czesc atakujacych (np. rzucajacych czary albo trafiajacych efektami w czasie) i potrafila zniknac w calosci. Teraz atakujacy zostaje 6 s od ostatniego trafienia, czar w drodze przedluza ten czas, obrazenia okresowe i debuffy sie licza, a czerwona poswiata nameplate'a dopisuje znanego potwora od razu.
- Na wierszu celu na liscie atakujacych jest animowany napis "Combo 1x", "Combo 2x"... "Combo 5x" (piec punktow na czerwono) zamiast oryginalnych punktow kombinacji Blizzarda, ktore sa ukryte. Kulki punktow kombinacji na HUD-zie zostaja bez zmian.

## Zmiany w 1.14.1

- Naprawione: po schowaniu interfejsu (Alt+Z, mapa na caly ekran) znikal podglad w opcjach, a okno toreb gubilo wybrana inna postac.

## Zmiany w 1.14.0

- Nameplate przeciwnika, ktory cie atakuje, swieci dookola w wybranym kolorze (domyslnie purpurowym). W opcjach, na stronie "Kto atakuje": kolor, grubosc w pikselach, sila i pulsowanie.
- Pazury na nameplacie maja osobny wylacznik.

## Zmiany w 1.13.0

- 10 motywow czarno-czerwonych, kazdy jako pasek, luk, kula, nameplate, okno czatu i gotowy zestaw. Filtr "czerwono-czarne" na stronie stylow.
- Kto mnie atakuje: animowane pazury na nameplacie, podswietlone ramki i lista atakujacych na ekranie. Strona "Kto atakuje" w opcjach.
- Losowanie lootu: podglad przedmiotu otwiera sie z calego wiersza po 2 sekundach albo od razu z klawiszem Shift, razem z porownaniem.
- Okna opcji i toreb w ciemnej stali z czerwona krawedzia, jak w pozostalych dodatkach Bystander.

## Testy

```
pip install lupa
python tests/run.py
```

Tekstury tworza `tools/build_media.py`, `tools/build_deep.py`, `tools/build_side.py`, `tools/build_neon.py`, `tools/build_more.py`, `tools/build_forge.py`, `tools/build_volt.py`, `tools/build_hack.py`, `tools/build_glitch.py`, `tools/build_crash.py`, `tools/build_beast.py`, `tools/build_crimson.py`, `tools/build_attack.py`, `tools/build_metal.py` i `tools/build_chat.py` (Pillow, numpy), a obrazy w `docs` rysuje `tools/preview.py` z prawdziwych ramek dodatku uruchomionego na atrapie. `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium. `tools/build_ranks.py` tworzy `Rares.lua` (nazwy potworow rare) z tabeli `creature_template` emulatora [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), a `tools/build_icons.py` plik `Icons.lua` (ikony przepisow) z plikow .dbc klienta i tabeli `item_template`.
