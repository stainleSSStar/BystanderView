# BystanderView

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 117 stylach, 63 style nameplate'ow z uzytymi umiejetnosciami przeciwnikow, 22 gotowe zestawy, edytor wygladu z podgladem na zywo i paski akcji. Paski, caly HUD i kazda jego czesc mozna przesuwac mysza albo ustawic co do piksela.

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderView/releases/latest)** / [Instrukcja](BystanderView/README.txt) / [Kod Lua](BystanderView)

![Gotowe zestawy](docs/zestawy.png)

![Style HUD-a](docs/style.png)

![Nameplate'y](docs/nameplates.png)

![Przesuwanie](docs/przesuwanie.png)

![Okno opcji](docs/opcje.png)

*Podglad wygenerowany poza gra z danych testowych, z polami zamiast ikon.*

> **Stan:** wersja 1.2.0 zostala sprawdzona w grze. Nowosci z 1.3.0 przeszly na razie tylko testy na atrapie API 3.3.5a. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderView/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Instalacja, obsluga, komendy i ograniczenia: [README.txt](BystanderView/README.txt). Do gry kopiuje sie tylko wewnetrzny folder [BystanderView](BystanderView).

## Testy

```
pip install lupa
python tests/run.py
```

Tekstury tworza `tools/build_media.py`, `tools/build_deep.py`, `tools/build_side.py` i `tools/build_neon.py` (Pillow, numpy), a obrazy w `docs` rysuje `tools/preview.py` z prawdziwych ramek dodatku uruchomionego na atrapie. `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium.
