BystanderView 1.22.0 - WoW 3.3.5a

PRISM WINDOW THEMES
Pryzmat: Aurora, Pryzmat: Orbity, Pryzmat: Fala: three matching rounded themes
for all eight Bystander addons, including their configuration panels.
Choose the same theme name in each addon. They are the first three choices
after the classic theme. Restart the game after copying the new textures.

INSTALACJA
Skopiuj folder BystanderView do <WoW>\Interface\AddOns\ i uruchom gre od nowa.
Po aktualizacji tez uruchom ja od nowa: /reload nie wczyta nowych tekstur
i style beda puste albo zielone. Nie zmieniaj nazwy folderu.
Wylacz dodatki, ktore robia to samo (IceHUD, Bartender4, Dominos, TidyPlates,
PlateBuffs, Chatter, Prat, XLoot, Bagnon), albo wylacz odpowiedni modul:
/bview, strona Ogolne.

KOMENDY
/bview          opcje (takze lewy klik na przycisku przy minimapie)
/bview ruch     przesuwanie paskow, HUD-a i ramek (prawy klik przy minimapie)
/bview czesci   przesuwanie osobno kazdej czesci HUD-a
/bview styl 4   styl HUD-a po numerze, od 1 do 387
/bview test     przykladowe dane na HUD-zie
/bview kopiuj   tekst z czatu do skopiowania
/bview loot     probne losowanie lootu na ekranie
/bview torby    okno toreb (tak samo klawisz toreb w grze)
/bview bank     okno banku, z daleka zawartosc z ostatniej wizyty
/bview reset    domyslne polozenie elementow

POLOZENIE
Przycisk "Przesuwaj mysza" w oknie opcji albo /bview ruch pokazuje czerwone
pola na paskach akcji, HUD-zie, ramkach, czacie, loocie i otwartych torbach:
  przeciagnij    przesuwa
  kolko myszy    zmienia wielkosc
  klik           wybiera element, panel u gory pokazuje jego X i Y
  prawy klik     opcje elementu
Panel u gory przesuwa wybrany element co piksel (z klawiszem Shift co 10).
Przycisk "Pokaz czesci HUD-a osobno" przelacza na pojedyncze czesci: zycie, moc,
pasek i napis rzucania, nazwe, liczby i buffy, osobno dla ciebie i dla celu.
Pola "Ty" i "Cel" przesuwaja cala strone HUD-a.
To samo bez myszy: strona "Polozenie", suwaki X i Y. Prawy klik na suwaku
pozwala wpisac liczbe. Kazdy element mozna osobno cofnac na miejsce.
Polozenie czesci zostaje takze po zmianie stylu.

HUD
Zycie, mana, rzucanie, aury celu, punkty kombinacji, runy, totemy oraz ramki
peta, celu celu i focusa. Lewy klik na napisach pod paskiem: wybierz jednostke,
prawy: menu. W stylach poziomych i kulach klika sie sam pasek zycia.
Przezroczystosc w walce, z celem i w spoczynku ustawia sie osobno.
Styl wybiera sie z podgladu na stronie "Style HUD-a" (387 do wyboru).
Przycisk "Pokaz" nad stylami wybiera tylko kule, zlote, stalowe, cyberpunk itd.
Nowe zestawy "Pryzmat: Aurora", "Pryzmat: Orbity", "Pryzmat: Fala",
"Pryzmat: Lotos" i "Pryzmat: Perly" sa na stronie "Zestawy". Kazdy ma HUD
z lukami, kulami i paskami oraz pasujacy czat i nameplate'y. Style sa tez
w filtrze "neonowe". Maja zaokraglone konce i plynne teczowe swiatlo.

NAMEPLATE'Y
Poswiata HUD-a i nameplate'ow jest liczona z konturu stylu i ozdob.
Suwak grubosci na stronie "Kto atakuje" zmienia tylko poswiate atakujacych.
Po aktualizacji skopiuj caly folder razem z media i uruchom klienta od nowa.

Nameplate'y wrogow wlacza klawisz V, sojusznikow Shift+V.
Ikony nad nameplate'em pokazuja uzyte umiejetnosci i pozostaly czas:
  niebieska ramka  defensywne       czerwona  ofensywne
  fioletowa        kontrola         zolta     debuffy
  pomaranczowa     DoT-y            zielona   HoT-y
  turkusowa        pozostale buffy  szara     szacowany cooldown gracza

/bview -> Nameplate'y -> Aury: zrodla, debuffy, DoT-y, buffy:
przycisk "Pokaz wszystkie aury oprocz dlugich buffow" wlacza efekty od ciebie
i innych postaci, buffy oraz leczenie w czasie; ustawia limit 24 ikon, po 8
w rzedzie. Kazda kategorie mozna pozniej wylaczyc oddzielnie. CC ma osobny
przelacznik niezalezny od filtrow zrodla i zwyklych debuffow. Buffy maja glowny
przelacznik oraz osobne opcje ofensywnych, defensywnych, pozostalych i HoT-ow.
Domyslnie zachowane sa poprzednie kategorie; nowe efekty wlaczasz w panelu.

Filtr dlugich buffow (domyslnie od 300 sekund) chowa np. Fortitude. Osobno
mozna ukryc buffy bez znanego czasu. Te dwa filtry dotycza pozostalych buffow
i HoT-ow; wazne defensywne i ofensywne umiejetnosci sa wyjatkiem.
Ten sam debuff od dwoch rzucajacych ma dwie niezalezne ikony i liczniki stosow.
DoT-y i HoT-y rozpoznajemy po nazwach znanych czarow i obserwowanych tickach;
efekt bez rozpoznanego ticka moze byc najpierw zwyklym debuffem lub buffem.

/bview -> Nameplate'y -> Historia: szare ikony i cooldowny:
wlacz "Szare ikony z szacowanym cooldownem". Odbarwiona ikona i znak ~ przed
czasem oznaczaja przewidywany czas do ponownego uzycia znanego czaru gracza
(np. trinket, kick, blink, Ice Block). Licznik zaczyna sie przy uzyciu,
a nie dopiero po wygasnieciu efektu. Domyslnie szara ikona jest schowana,
gdy odpowiadajacy jej efekt jeszcze trwa; mozna pokazac oba jednoczesnie.
Historia ma opcjonalny oddzielny rzad nad aktywnymi efektami i limit 1-12.
Bez tego rzedu dzieli z nimi wspolny limit. Talenty, glify, resety i zmiany
serwera moga zmieniac prawdziwy cooldown; dodatek nie odczytuje go od wroga.
Gdy buff rzucil inny gracz, cooldown przypisany jest do niego, nie do odbiorcy.
Historia nie jest pelnym archiwum: po uplywie przewidywanego cooldownu znika.

Ikona ciemnieje od gory, gdy czas sie konczy, a w ostatnich 3 sekundach miga.
Styl wybiera sie na stronie "Style nameplate'ow" (185 do wyboru).

Gra 3.3.5a nie mowi dodatkom, do kogo nalezy nameplate, wiec:
- graczy dodatek rozpoznaje po nazwie, a potwory o tej samej nazwie dopiero,
  gdy wezmiesz je na cel albo najedziesz na nie mysza,
- pelne listy dostepnych aur sa odczytywane dla celu, focusa, jednostki pod
  mysza i jednostek areny. Dokladne czasy sa dostepne tylko, gdy poda je gra;
  w pozostalych przypadkach zostaje szacunek albo ikona bez czasu,
- pozostale nameplate'y pokazuja aury zaobserwowane w dzienniku walki;
  niezidentyfikowanej jednostki ani brakujacego zdarzenia nie mozna odtworzyc,
- aury z loga bez znanego czasu sa usuwane po 60 s bez odswiezenia,
- umiejetnosc uzyta poza zasiegiem dziennika walki sie nie pojawi.

KTO MNIE ATAKUJE
Nameplate przeciwnika, ktory bije ciebie, dostaje kolorowa poswiate dookola.
Kolor (domyslnie purpurowy), grubosc w pikselach, sile i pulsowanie wybierasz na
stronie "Kto atakuje". Obok sa czerwone pazury: wbijaja sie, gdy zaczyna, i
uderzaja przy kazdym jego ciosie. Mozna zostawic samo jedno albo drugie.
Podswietla sie tez jego ramka (cel, cel celu, focus), a lista na ekranie
pokazuje do pieciu atakujacych z ich zyciem. Dziala tez na graczy.
Na wierszu celu na liscie (wroga, ktorego punkty dotyczą) swieci napis
"Combo 1x" ... "Combo 5x" z animacja przy kazdej zmianie (przy piecu punktow
na czerwono). Zastepuje oryginalne punkty kombinacji Blizzarda, ktore sa
ukryte; kulki punktow kombinacji na HUD-zie zostaja bez zmian (czcionka i obrys
ida za ustawieniami HUD-u).
Gra nie mowi, ktory z potworow o tej samej nazwie cie bije. Dodatek ustala to po
celach grupy, dzienniku walki i czerwonej poswiacie zagrozenia samej gry.
Atakujacy zostaje na liscie 6 sekund od ostatniego ciosu, czaru lub debuffu,
ktory cie trafil; czar w trakcie rzucania przedluza ten czas. Nameplate z
czerwona poswiata zagrozenia dopisuje potwora o znanym GUID od razu, wiec lista
nie gubi tych, ktorzy rzucaja czary, ani tych, ktorzy chwilowo celuja w kogos
innego.
Strona "Kto atakuje": kazdy znak osobno, animacja, kolor, wielkosc i polozenie.

ELITE I RARE
Obok nameplate'a stoi smok, tak jak na oryginalnej ramce celu:
  zloty smok                      elite
  srebrny smok i srebrna poswiata rare
  srebrny smok, zlote skrzydlo    rare elite
  czaszka z rogami                boss
  bez znaku                       zwykly przeciwnik
To samo widac przy nazwie celu na HUD-zie (wielkosc: strona "HUD").
Na stronie "Wyglad plate'ow" mozna wybrac smoka, napis albo oba, miejsce,
wielkosc i poswiate paska.
Gra 3.3.5a pokazuje na nameplacie tylko elite. Rare dodatek poznaje po nazwie
z listy 512 potworow (nazwy angielskie). Kazdego innego zapamieta, gdy raz
wezmiesz go na cel albo najedziesz na niego mysza.

CZAT
Przed kazda wiadomoscia stoi godzina, o ktorej ja napisano. Na gorze strony
"Czat" mozna dodac sekundy albo ja wylaczyc.
Strona "Style czatu": 57 ramek. Strona "Czat": rozmiar, czcionka, wielkosc
i obrys liter, kolor i krycie tla, ramka, zakladki, pole pisania pod oknem
albo nad nim, znikanie wiadomosci, krotkie nazwy kanalow, kolory klas.
Przesuwanie: /bview ruch, pole "Czat". Zolty rog "+" rozciaga okno, kolko
zmienia rozmiar. Dopoki nic nie zmienisz, okno stoi tam, gdzie w grze.
Strzalka w gore podczas pisania przywraca poprzednia wiadomosc razem z kanalem,
kolejne nacisniecia starsze, strzalka w dol nowsze. Mozna ja poprawic i wyslac
Enterem. Gra pamieta 32 ostatnie wpisy do wyjscia albo /reload.
Kolko myszy przewija (Shift: na poczatek lub koniec, Ctrl: cala strona).
Klik w adres strony i przycisk "Kopiuj" otwieraja okno z tekstem do skopiowania.
Przyciski gry obok czatu sa ukryte, wraca je opcja na dole strony.
Czcionki Morpheus i Skurri moga nie miec polskich liter.

LOOT
Losowanie w grupie i raidzie: kazdy przedmiot ma wlasny wiersz z ikona, nazwa,
czasem i przyciskami need, greed, disenchant i pass. Ramka, nazwa i pasek czasu
maja kolor rzadkosci (zielony, niebieski, fioletowy, pomaranczowy).
Liczba przy przycisku mowi, ile osob to wybralo, a kursor pokazuje kto.
Kursor na dowolnym miejscu wiersza przez 2 sekundy otwiera podglad przedmiotu.
Shift otwiera go od razu i porownuje z tym, co masz na sobie.
Po wybraniu wiersz zostaje, az bedzie znany zwyciezca. Prawy klik go zamyka.
Szary przycisk jest niedostepny, kursor podaje powod.
Liczniki i wynik biora sie z wiadomosci na czacie. Wymagaja wlaczonej opcji gry
"Detailed Loot Information" (szczegolowe informacje o lupach).
Okno lupu z pokonanego wroga ma ten sam wyglad i otwiera sie przy kursorze albo
w stalym miejscu. Pytania o zgode (BoP) i menu master lootera zostaja z gry.
Strona "Loot": styl, rozmiary, czcionka, polozenie. Losowanie i okno lupu mozna
wylaczyc osobno. Probe bez grupy daje /bview loot.

TORBY, BANK I BANK GILDII
Wszystkie torby sa w jednym oknie. Otwieraja je te same klawisze i przyciski co
w grze, a samo otwiera sie tez przy banku, sprzedawcy, poczcie, aukcji i handlu.
Uzywanie, sprzedaz, dzielenie stosow i linki dzialaja jak zawsze.
  Wymien torby   pokazuje pasek zalozonych toreb. Kazda ma swoj kolor, a jej
                 pola taki sam znacznik w rogu. Kursor na torbie przygasza
                 pola pozostalych. Klik z nowa torba na kursorze wymienia,
                 klik bez niej zdejmuje, prawy klik chowa pola torby w oknie.
                 Gra pozwala zdjac tylko pusta torbe. Tu jest tez pek kluczy,
                 a w banku kupowanie miejsc na torby (czerwone pola).
  Sortuj         laczy stosy i uklada przedmioty: rodzaj, rzadkosc, poziom albo
                 nazwa. Smieci ida na koniec, ziola i amunicja do swoich toreb.
                 Ponowny klik przerywa.
  Szukaj         nazwa, rodzaj, miejsce na postaci albo rzadkosc, w jezyku gry
  nazwa postaci  zawartosc toreb i banku innych postaci z tego krolestwa
Podpowiedz przedmiotu mowi, ile sztuk maja twoje postacie. Kazda trzeba raz
zalogowac, a dla banku raz go otworzyc.
Bank gildii ma zakladki, wybor jednej albo wszystkich naraz, wplate i wyplate.
Sortowanie dotyczy wybranej zakladki, pyta o zgode i idzie wolniej, bo kazdy
ruch trafia do dziennika gildii. "Dziennik" otwiera okno z gry: historia,
informacje, prawa i kupowanie zakladek.
Strona "Torby i bank": pola w rzedzie, wielkosc, styl, kazda torba osobno,
kolejnosc sortowania, wylaczenie okna banku albo banku gildii.

IKONY RZEMIOSLA
Gra daje wiekszosci przepisow jedna ikone na caly zawod, np. bandazom, jedzeniu
i kowalstwu ciemna rune. Pasek rzucania pokazuje zamiast niej ikone przedmiotu,
ktory powstaje.

ZESTAWY
Strona "Zestawy" zmienia caly wyglad jednym klikiem: 61 gotowych (Korona,
Cyberpunk, Neonowa ulica, Haker, Feniks, Minimalizm...). Mozna wczytac
zestaw tylko do HUD-a, nameplate'ow albo czatu i cofnac ostatnia zmiane.
"Zapisz obecny wyglad" tworzy wlasny zestaw. Wlasne zestawy widza wszystkie
postacie na koncie.

WLASNY WYGLAD
Strony "Wyglad HUD-a" i "Wyglad plate'ow". Podglad obok okna zmienia
sie od razu.
Suwak: przeciagnij, prawy klik wpisuje liczbe.
Kolor: lewy klik otwiera probnik, prawy przywraca domyslny.
  wypelnienie   przejscie koloru, nasycenie, jasnosc, kolor pustej czesci
  powierzchnia  polysk, krycie tla, sila cienia, poswiata w kolorze paska
  ramka         wlasny kolor, kolor paska albo oryginal (style z ozdobami)
  swiatla       jasnosc swiecacych ozdob w stylach, ktore je maja
  efekty        odblask, slad po stracie i jego kolor, puls, swiatlo na koncu
  napisy        4 czcionki gry, obrys, wielkosc, przesuniecie
  proporcje     dlugosc i grubosc paskow, odstepy, wielkosc ikon
  HUD           7 ksztaltow punktow kombinacji, kolory mocy i zycia
  nameplate'y   nazwa nad paskiem, na nim albo ukryta, procent lub wartosc,
                znacznik celu, powiekszenie celu, przygaszenie pozostalych
Na stronach stylow przyciski "Moc" i "Rzucanie" daja tym paskom osobny styl.
Ponowny klik na wybrany styl wraca do stylu zycia. "Pokaz" filtruje liste.
Na slabszym komputerze efekty mozna wylaczyc.

PASKI AKCJI
To oryginalne przyciski gry, wiec skroty, makra i zawartosc paskow zostaja.
Dla kazdego paska: polozenie, skala, liczba przyciskow, rzedy, odstep, krycie
i widocznosc (zawsze, tylko w walce, po najechaniu, ukryty). Osobno przesuwa
sie tez menu gry, torby, doswiadczenie, totemy i przycisk pojazdu.
Przy pierwszym uruchomieniu paski wylaczone w opcjach gry zostaja ukryte.
W walce gra blokuje ruszanie paskow. Zmiany wejda zaraz po niej.

Ustawienia sa osobne dla kazdej postaci. Mozna je skopiowac na stronie Ogolne.

MOTYW OKNA
W opcjach na stronie Ogolne pozycja "Motyw okna" przelacza wyglad okien dodatku:
klasyczna stal z czerwienia, 25 motywow neonowych i 20 cyberowych.
