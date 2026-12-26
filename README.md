# BystanderView

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 40 stylach, 24 style nameplate'ow z cieniami, polyskiem i uzytymi umiejetnosciami przeciwnikow i paski akcji, ktore mozna przesuwac i ukladac po swojemu.

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderView/releases/latest)** / [Instrukcja](BystanderView/README.txt) / [Kod Lua](BystanderView)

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

Tekstury tworza `tools/build_media.py` i `tools/build_deep.py` (Pillow, numpy). `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium.
