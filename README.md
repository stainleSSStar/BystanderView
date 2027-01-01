# BystanderView

## Wspolne pryzmatyczne motywy okien

Trzy identyczne motywy sa dostepne we wszystkich osmiu dodatkach Bystander: **Pryzmat: Aurora**, **Pryzmat: Orbity**, **Pryzmat: Fala**. Maja zaokraglone wielokolorowe ramki, gladkie ciemne tlo i pasujace panele konfiguracji, menu, przyciski, pola oraz przelaczniki.

Wybor: `/bview -> Ogolne -> Motyw okna`. Pierwsze trzy klikniecia po klasycznym motywie wybieraja Aurore, Orbity i Fale. Lacznie jest 49 motywow; poprzednie pozostaly dostepne. Kazdy addon zapisuje wybor osobno: ustaw te sama nazwe w pozostalych, aby ujednolicic UI. Po podmianie folderow uruchom klienta gry od nowa, aby wczytal nowe tekstury.

[Podglad trzech motywow okien](docs/prism-windows.png), renderowany poza gra z prawdziwych ramek dodatku. Testy funkcjonalne i `python tests/test_prism_windows.py` sprawdzaja implementacje; wyglad w kliencie gry wymaga jeszcze oceny. `python tools/preview_prism_windows.py` odswieza podglad.

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). HUD w 387 stylach, 185 stylow nameplate'ow z uzytymi umiejetnosciami przeciwnikow, znak elite i rare, okno czatu z godzina wiadomosci w 102 stylach, losowanie lootu i okno lupu w kolorach rzadkosci, jedno okno na torby, bank i bank gildii z sortowaniem, 86 gotowych zestawow, zaznaczanie przeciwnikow, ktorzy cie atakuja, edytor wygladu z podgladem na zywo i paski akcji. Paski, czat, loot, caly HUD i kazda jego czesc mozna przesuwac mysza albo ustawic co do piksela.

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

> **Stan:** wersja 1.7.0 zostala sprawdzona w grze. Poprawki z 1.7.1 (ikony lootu), style z 1.8.0, 1.9.0, 1.10.0, 1.11.0, 1.13.0, 1.14.0, 1.14.1, 1.15.0 i 1.16.0 przeszly na razie tylko testy na atrapie API 3.3.5a. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderView/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Instalacja, obsluga, komendy i ograniczenia: [README.txt](BystanderView/README.txt). Do gry kopiuje sie tylko wewnetrzny folder [BystanderView](BystanderView).

## Zmiany w 1.22.0

- **Aury wszystkich postaci nad nameplate'ami:** osobne filtry wlasnych i cudzych debuffow, DoT-ow, CC, buffow defensywnych i ofensywnych, pozostalych buffow oraz HoT-ow. Przycisk `/bview -> Nameplate'y -> Aury -> Pokaz wszystkie aury oprocz dlugich buffow` wlacza rozszerzony widok. Poprzednie ustawienia sa zachowane do wlaczenia nowych opcji.
- **Mniej zbednych buffow:** prog dlugiego buffa (domyslnie 300 s, np. Fortitude) i osobny filtr buffow bez znanego czasu. Wazne defensywne i ofensywne efekty omijaja te dwa filtry. Ten sam debuff od roznych rzucajacych ma niezalezne ikony, stosy i usuwanie.
- **Historia cooldownow:** `/bview -> Nameplate'y -> Historia` wlacza odbarwione ikony z `~` przed przewidywanym czasem. Osobny limit i opcjonalny rzad nad aktywnymi efektami; mozliwosc pokazywania cooldownu rowniez podczas dzialania efektu. Cooldown liczy sie od uzycia i nalezy do rzucajacego. Obsluguje czary graczy ze znanym bazowym cooldownem; talenty, glify i resety moga zmienic prawdziwy czas.
- **Wiecej miejsca:** do 40 aktywnych efektow, do 12 ikon w rzedzie i do 12 ikon oddzielnej historii. CC i wazne buffy maja pierwszenstwo.
- **Ograniczenia klienta 3.3.5a:** cel, focus, jednostka pod mysza i arena dostarczaja listy aur przez UnitAura. Na pozostalych nameplate'ach widac tylko efekty z logu walki, jezeli mozna rozpoznac jednostke. Nieznany czas nie jest zmyslany; czasy z loga i historia cooldownow sa szacowane. Nierozpoznany jeszcze DoT/HoT moze poczatkowo miec kategorie zwyklego debuffa/buffa.

Zmiany sprawdzane poza gra na atrapie API 3.3.5a / Lua 5.1; wymagaja sprawdzenia w kliencie gry.

## Zmiany w 1.21.0

- Piec nowych zestawow inspirowanych Neon: Pryzmat: **Pryzmat: Aurora**, **Orbity**, **Fala**, **Lotos** i **Perly**. Kazdy ma wlasne ozdoby z lagodnych krzywych, ciagle przejscia teczowego swiatla, zaokraglone konce paskow i miekkie narozniki czatu.
- Kazdy motyw ma HUD z lukami, kulami i poziomymi paskami oraz pasujace nameplate'y i czat: razem 15 nowych stylow HUD-a, 5 nameplate'ow, 5 czatu i 5 gotowych zestawow. Sa w filtrze "neonowe"; zestawy wybiera sie na stronie "Zestawy". Male ramki i pasek rzucania przy kulach zachowuja ten sam motyw.
- [Podglad pieciu zestawow](docs/pryzmat.png), renderowany poza gra z prawdziwych ramek dodatku. Nowe style przeszly testy Lua 5.1 i tekstur; wymagaja jeszcze oceny w kliencie 3.3.5a.

## Poprawki po 1.20.7

- Nowa poswiata dla wszystkich 372 stylow HUD-a i nameplate'ow: jasny kontur i miekka zewnetrzna luna, zgodne z ksztaltem paska, ozdob, lukow i kul. Grubosc zmienia profil swiatla zamiast rozciagac sylwetke. Dziala tez ponizej 8 px.
- Jedna poswiata konturu zastepuje nakladajace sie podswietlenie paska i prostokatna ramke nameplate'a. Kolor, sila i pulsowanie nadal dzialaja; suwak atakujacych nie zmienia poswiaty HUD-a, celu ani rangi.
- [Podglad grubosci 2, 8 i 20](docs/poswiaty.png), renderowany poza gra z prawdziwych ramek dodatku. Po skopiowaniu aktualizacji nalezy ponownie uruchomic klienta WoW.

## Zmiany w 1.20.7

- Naprawione: paski zdrowia i energii na HUDzie zawsze ubywaja w te sama strone co u gracza (od lewej). Wczesniej pasek celu (prawa strona HUD-a) mial odbita strone wypelnienia i ubywal odwrotnie; teraz odbity jest tylko rysunek stylu, a wypelnienie rosnie od lewej tak samo jak u gracza (takze slad, swiatla i pusta czesc).
- Naprawione: poswiata wokol paskow HUD dla nowych stylow jest miekka i idzie za konturem. Tekstury _s licza dokladna odleglosc euklidesowa od sylwetki (zamiast przyblizenia, ktore rozciagalo skosne konce w kwadrat), wiec poswiata na HUD i nameplate'ach ma ksztalt paska i ozdob przy kazdej grubosci.

## Zmiany w 1.20.6

- Naprawione: poswiata przy maksymalnej grubosci (20) nie jest juz kwadratowa. Tekstury _s maja ciasna sylwetke (spread 0.16, krzywa 1.35), wiec zachowuja skosne i trojkatne konce (np. Hex, Miecz) oraz ozdoby, a rozciaganie pola poswiaty wg suwaka to 0.8 * (grubosc - 8) - przy 20 poswiata nadal idzie za ksztaltem zamiast wypelniac prostokat.

## Zmiany w 1.20.5

- Naprawione: poswiata stylow z ozdobami jest teraz wyraznie widoczna (takze czerwona i na HUD). Tekstury _s maja szersze, mocniejsze wygaszanie (spread 0.30 wysokosci, lagodniejsza krzywa) i wygaszenie przy krawedzi, a suwak grubosci poswiaty dziala dla nich: przy 20 px poswiata jest wyraznie grubsza niz przy 8 px, bo jej pole rosciaga sie rowno wokol paska i ozdob (bez szpary i bez kwadratu).

## Zmiany w 1.20.4

- Naprawione: nameplate'y celu tez maja poswiate ataku. Wczesniej cel, ktorego bijesz, dostawal tylko kolor znacznika celu zamiast poswiaty ataku (a przy stylach z ozdobami nie mial dodatkowej ramki aura), wiec potwor, ktory cie atakuje i jest twoim celem, w ogole nie swiecil. Teraz cel-wrog swieci poswiata ataku tak samo jak pozostale wrogie nameplate'y.

## Zmiany w 1.20.3

- Naprawione: poswiata stylow z ozdobami (trim) idzie teraz za prawdziwym ksztaltem rysunku - takze za trojkatnymi koncami, skrzydlami i kolami - i nie ma juz kwadratowego obrysu ani odstepu od paska. Tekstury _s sa liczone jak w main/tools/build_deep.py (clip(1 - odleglosc/spread)^2.2 z sylwetki _b, _f i _r) przez tools/build_glow.py. HUD i nameplate'y swieca ta poswiata w kolorze poswiaty; ramka aura zostaje tylko przy zwyklych paskach bez ozdob, jak w main.

## Zmiany w 1.20.2

- Naprawione: poswiata nameplate'ow w stylach z ozdobami wraca do rozwiazania z main: ramka aura (dziewieciopolowa tekstura aura) jest teraz rozciagnieta na caly rysunek stylu (bar.px/bar.py), wiec obejmuje ozdoby, nie zostawia szpar i nie wyglada jak kwadrat takze przy maksymalnej grubosci 20 px. Przywrocone zostaly tez oryginalne tekstury _s (poswiata HUD, celu, rangi i paskow) zamiast rozmytych sylwetek z 1.20.1.

## Zmiany w 1.20.1

- Wycofane w 1.20.2 (rozmyte sylwetki _s wygladaly jak kwadrat przy maksymalnej poswiacie).

## Zmiany w 1.20.0

- Usuniete style indygo z 1.19.0 (bylo to przemalowanie istniejacych motywow) i zastapione 20 nowymi, oryginalnymi motywami indygo: Indygo: Ksiezyc, Sen, Lilia, Gwiazda, Kropla, Wir, Pawie oko, Dzwonek, Pajeczyna, Zaslona, Wachlarz, Plyw, Platki, Runa, Lustro, Maska, Pioro, Spirala, Glif, Mgla. Kazdy ma wlasny rysunek (ksiezyc, spirala, kwiat, krople, pajeczyna, wachlarz, pioro, maska, mgla itd.), wlasna palete indygo i animacje swiatel (puls, bieg, migotanie, iskry, zaklocenie, blysk); dzialaja dla HUD, nameplate'ow, lootu i czatu.

## Zmiany w 1.19.0

- Naprawione: poswiata wokol nameplate'a w stylach z ozdobami (trim) jest znow widoczna. Zamiast ramki aura (ktora znikala pod ozdobami albo wygladala jak poszarpany prostokat) rysuje sie powiekszona tekstura poswiaty _s danego stylu, dodawana swiatlem pod calym paskiem i pulsujaca z ustawiona moca. Zwykle paski maja nadal ramke aura.
- Liczniki: 372 style HUD, 180 stylow nameplate'ow, 97 stylow czatu (style indygo opisane w 1.20.0).

## Zmiany w 1.18.0

- 20 nowych stylow paskow (HUD i nameplate): 10 neonowych (Neon: Luk, Kropki, Szewrony, Nova, Orbita, Trojkaty, Wstega, Krysztal, Wieza, Kometa) i 10 cyberowych (Cyber: Kod, Siatka, Sciezka, Uklad, Laser, Szesciokat, Strzalka, Krzyz, Dane, Puls). Sa w filtrach "neonowe" i "cyberpunk". HUD ma 372 style, nameplate'y 160.
- Naprawione: poswiata ataku na nameplate'ach w nowych stylach z ozdobami poza paskiem (trim) juz nie jest wielka, poszarpana ramka przecinajaca krazki i rozmazana po nameplate. Takie style swieca teraz wlasna poswiata paska idaca za ksztaltem; zwykle paski maja jak dawniej ramke aura.

## Zmiany w 1.17.0

- Panel opcji BystanderView ma teraz motywy okien jak pozostale dodatki Bystander: w opcjach na stronie "Ogolne" pozycja "Motyw okna" (klik przelacza nastepny). Do wyboru: klasyczna stal z czerwienia, 25 motywow neonowych i 20 cyberowych (m.in. Matrix, Terminal, Glitch, Hologram, VHS, Laser, Chrom, Neon Noir, Firewall, Darknet, Binarny, Arcade). Motyw zmienia okno opcji, menu, przyciski, pola wyboru, kafle stylow, suwaki, belke i kolor prefiksu czatu; wybor zapisuje sie w ustawieniach.
- Wspolny wyglad okien wszystkich dodatkow BystanderX rozszerzony do 46 motywow (stal i ogien + 25 neonowych + 20 cyberowych) i pozbawiony osobnych tekstur dla kazdego motywu: wystarcza jedna neutralna tekstura barwiona kolorem motywu.
- Naprawione: poswiata nameplate'ow przy starcie walki juz nie mruga (gra przywraca wlasne elementy nameplate'a co klatke i sa one ukrywane na biezaco, a nie co 0,05 s).
- Naprawione: potwory, ktore nie atakuja gracza, nie swieca juz jak atakujace: poswiata zagrozenia liczy sie tylko w walce i tylko czysta czerwien (pomaranczowa = wysokie zagrozenie, zolta = walka z kims innym), a bez znanego GUID-u dodatek nie zgaduje po nazwie.

## Zmiany w 1.16.0

- 10 neonowych motywow (Blyskawica, Pulsar, Pryzmat, Smuga jonowa, Iskry, Szesciokaty, Fale, Korona, Wir, Kwazar), kazdy jako pasek HUD/nameplate, luk, kula i ramka czatu: 30 nowych stylow HUD-a i nameplate'ow, 10 stylow czatu oraz 10 gotowych zestawow. Filtr "neonowe" na stronie stylow.
- Nowe animacje swiatel: "strobe" (szybkie blyski) i "spark" (krotki mocny rozblysk po przerwie).
- Naprawione: w banku gildii zawartosc pozostalych zakladek jest pobierana poprawnie (klient pyta tylko o biezaca zakladke); wczesne wiadomosci losowania lootu nie sa juz gubione; anulowane losowanie bez wyborow nie wisi do konca; po wygranej przyciski gasna od razu; anulowane pytanie o BoP nie zostaje jako wybor.
- Naprawione: kolejka zmian w walce (`ns.Secure`) i zdarzenia nie gubia juz pozostalych zadan po bledzie jednego; uszkodzone Ustawienia dodatku (zly typ, NaN, zla liczba wierszy) sa naprawiane przy logowaniu zamiast wywalac dodatek; lista atakujacych zawsze pokazuje cel i napis combo (takze przy dlugiej liscie), a oryginalne punkty kombinacji Blizzarda wracaja, gdy nie ma czym ich zastapic.
- Naprawione: nazwa celu na HUD-zie nie zostaje czerwona; HUD odswieza czcionke listy atakujacych i napisu combo; stan animacji nie przecieka miedzy wrogami w tym samym wierszu; czar leczacy/buffujacy wroga nie przedluza juz jego obecnosci na liscie; aury peta i pojazdu sa liczone jako twoje.
- Naprawione: prawy klik w opcjach nie uruchamia przyciskow ani przelacznikow (poza wyborem opcji), reset koloru zamyka probnik; "Cofnij" cofa tylko moduly zmienione przez zestaw; zakres Undo i podgladu dziala poprawnie przy wylaczonych modulach; liczba na pasku nie pokazuje pickerow bez procentow; zmiana glownego stylu HUD czysci niepasujace style mocy/rzucania; `/bview czesci` poprawnie przelacza warstwy; `ruch`, `czesci` i `styl` maja jasne komunikaty.
- Naprawione: nameplate'y nie gubia skina przy zmianie listy dzieci w tej samej liczbie, czyszcza martwe wpisy, usuwaja sufiks "(*)" z innych realmow, tlumia pasek rzucania po SPELL_CAST_FAILED, obsluguja SPELL_AURA_REMOVED_DOSE i pusta liste dzieci; znak rajdu idzie za alfa celu; `classColor=false` dziala z CVar; cache tekstow zmniejsza prace w OnUpdate; brakujace tekstury stylu nie zostawiaja starej.
- Naprawione: sortowanie toreb konczy sie przy schowaniu okna, Alt+Z nie zamyka banku/banku gildii, okno toreb otwiera sie przy banku takze z wylaczonym oknem banku, bank gildii nie miesza zakladek, przeciagniecie okna dziala przy skali, zmiana zakladki w trakcie sortowania konczy je, klucze sortowania nie koliduja, cache nie rosnie bez konca.
- Naprawione: skroty klawiszowe gasna takze na pasku peta, czerwone ikony poza zasiegiem wracaja po wylaczeniu opcji, bindy w walce nie zostaja stare po zmianie, czat czysci historie kopiowania po wyczyszczeniu okna i przy ponownym uzyciu, kolor REPLY idzie za WHISPER, przyciski kopiowania nie zaslaniaja linkow, ankieta/pet nie zapisze zlej rangi, nieznana ranga nie wywala bledu; dane czarow poprawione pod 3.3.5a (m.in. Stoneform, Invisibility, Elemental Mastery, Anti-Magic Zone), smieciowe nazwy rzadkich potworow i duplikaty ikon usuniete.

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

`python tools/build_prism.py` odtwarza piec pryzmatycznych motywow razem z ich atlasami poswiaty. `python tools/preview_prism.py` generuje podglad `docs/pryzmat.png`.

Po przebudowaniu dowolnych stylow uruchom na koncu `python tools/build_glow.py`, aby odtworzyc atlasy `_s` (wszystkie style albo klucze podane jako argumenty). Potem `python tools/preview_glow.py docs/poswiaty.png` odswieza podglad poswiat. Atlasy zawieraja osiem profili swiatla; dodatek miesza dwa sasiednie, zachowujac stale polozenie i rozmiar sylwetki. Grubosc odnosi sie do skali interfejsu; przy zmienionych proporcjach paska szerokosc swiatla skaluje sie wraz z jego osiami.

```
pip install lupa pillow numpy
python tests/run.py
python tests/test_glow.py
python tests/test_prism.py
```

Tekstury tworza `tools/build_media.py`, `tools/build_deep.py`, `tools/build_side.py`, `tools/build_neon.py`, `tools/build_more.py`, `tools/build_forge.py`, `tools/build_volt.py`, `tools/build_hack.py`, `tools/build_glitch.py`, `tools/build_crash.py`, `tools/build_beast.py`, `tools/build_crimson.py`, `tools/build_neonpack.py`, `tools/build_pack20.py`, `tools/build_indygo.py`, `tools/build_glow.py`, `tools/build_attack.py`, `tools/build_metal.py`, `tools/build_metal_themes.py` i `tools/build_chat.py` (Pillow, numpy), a obrazy w `docs` rysuje `tools/preview.py` z prawdziwych ramek dodatku uruchomionego na atrapie. `tools/build_data.py` tworzy `Data.lua` z tabel zaklec gry, ktorych nie ma w repozytorium. `tools/build_ranks.py` tworzy `Rares.lua` (nazwy potworow rare) z tabeli `creature_template` emulatora [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), a `tools/build_icons.py` plik `Icons.lua` (ikony przepisow) z plikow .dbc klienta i tabeli `item_template`.
