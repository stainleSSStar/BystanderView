# BystanderView

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 77 stylach, 43 style nameplate'ow z uzytymi umiejetnosciami przeciwnikow, 14 gotowych zestawow, edytor wygladu z podgladem na zywo i paski akcji, ktore mozna przesuwac i ukladac po swojemu.

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderView/releases/latest)** / [Instrukcja](BystanderView/README.txt) / [Kod Lua](BystanderView)

![Gotowe zestawy](docs/zestawy.png)

![Style HUD-a](docs/style.png)

![Nameplate'y](docs/nameplates.png)

![Okno opcji](docs/opcje.png)

*Podglad wygenerowany poza gra z danych testowych, z polami zamiast ikon.*

> **Stan:** dodatek przechodzi testy na atrapie API 3.3.5a, ale nie byl jeszcze sprawdzony w prawdziwym kliencie. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderView/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Instalacja, obsluga, komendy i ograniczenia: [README.txt](BystanderView/README.txt). Do gry kopiuje sie tylko wewnetrzny folder [BystanderView](BystanderView).

## Testy

```
pip install lupa
python tests/run.py
```

Tekstury tworza `tools/build_media.py`, `tools/build_deep.py` i `tools/build_side.py` (Pillow, numpy), a obrazy w `docs` rysuje `tools/preview.py` z prawdziwych ramek dodatku uruchomionego na atrapie. `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium.
