# BystanderView

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 157 stylach, 83 style nameplate'ow z uzytymi umiejetnosciami przeciwnikow, znak elite i rare, okno czatu w 25 stylach, losowanie lootu i okno lupu w kolorach rzadkosci, jedno okno na torby, bank i bank gildii z sortowaniem, 32 gotowe zestawy, edytor wygladu z podgladem na zywo i paski akcji. Paski, czat, loot, caly HUD i kazda jego czesc mozna przesuwac mysza albo ustawic co do piksela.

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

> **Stan:** wersja 1.3.0 zostala sprawdzona w grze. Nowosci z 1.4.0 (smoki elite i rare, czat, nowe style), 1.5.0 (loot, ikony rzemiosla) i 1.6.0 (torby, bank, bank gildii) przeszly na razie tylko testy na atrapie API 3.3.5a. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderView/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Instalacja, obsluga, komendy i ograniczenia: [README.txt](BystanderView/README.txt). Do gry kopiuje sie tylko wewnetrzny folder [BystanderView](BystanderView).

## Testy

```
pip install lupa
python tests/run.py
```

Tekstury tworza `tools/build_media.py`, `tools/build_deep.py`, `tools/build_side.py`, `tools/build_neon.py`, `tools/build_more.py` i `tools/build_chat.py` (Pillow, numpy), a obrazy w `docs` rysuje `tools/preview.py` z prawdziwych ramek dodatku uruchomionego na atrapie. `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium. `tools/build_ranks.py` tworzy `Rares.lua` (nazwy potworow rare) z tabeli `creature_template` emulatora [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), a `tools/build_icons.py` plik `Icons.lua` (ikony przepisow) z plikow .dbc klienta i tabeli `item_template`.
