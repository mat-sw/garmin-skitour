# Ekrany i sterowanie

Tekstowe źródło prawdy dla fazy 2 i dalszych. Wersja wizualna (rendery 260 × 260)
powstała osobno jako makieta — ten plik ma pierwszeństwo przy sporze.

Ekran: **260 × 260 px, okrągły, MIP, 64 kolory, bez dotyku.**
Wszystko, co wychodzi poza okrąg wpisany w kwadrat 260 × 260, jest niewidoczne.

---

## 1. Mapa przycisków

| Klawisz CIQ | Fizyczny | Krótkie | Przytrzymanie |
|---|---|---|---|
| `enter` | START/STOP, prawy górny | start aktywności · potem pauza + menu | — |
| `esc` | BACK/LAP, prawy dolny | **zmiana trybu ASCENT ⇄ DESCENT + lap** | wyjście / anulowanie |
| `up` | lewy środkowy | poprzedni ekran danych | menu systemowe |
| `down` | lewy dolny | następny ekran danych | — |
| — | LIGHT, lewy górny | obsługiwany przez system | — |

Menu pod START/STOP: **Wznów / Zapisz / Odrzuć** — i nic więcej. „Odrzuć” wizualnie
odseparowane od pozostałych, bo kliknięcie go przez pomyłkę w rękawicy kasuje całą wycieczkę.

Świadomie **bez pozycji „Okrążenie”**, którą ma menu natywne: u nas lap powstaje wyłącznie
przy zmianie trybu przyciskiem BACK. Dwa sposoby wywołania tego samego zdarzenia tylko
myliłyby użytkownika. Z tego samego powodu **pauza ręczna nie tworzy lapu**.

BACK w menu **chowa menu, pauza trwa**: wracają zwykłe ekrany danych, UP/DOWN przełącza
między nimi, a obręcz obiega **czerwono-różowy pierścień** (`COLOR_PAUSE = 0xFF0055`,
`r=126`, grubość 7). Pierścień rysowany jest **pod** treścią — tytuł `STAN WYPRAWY`
na `y=22` jest szerszy niż okrąg wewnątrz pierścienia i rysowany pod spodem byłby ucięty. START na tych ekranach wznawia, BACK zmienia tryb (i wznawia).
Kolejne START/STOP pokazuje menu od nowa. Pierścień jest tylko w pauzie ręcznej —
auto-pauza ma własny ekran `PAUSED`, więc obie pauzy nie wyglądają tak samo.

Każda zmiana trybu potwierdzana **wibracją** (`Attention.vibrate`).

---

## 2. Zasady wspólne dla ekranów danych

Od góry:

1. **Pasek górny: `godzina | % baterii`**, a przy utracie fixa w trakcie
   nagrywania doklejona do niego **odwrócona plakietka `GPS` z ukośnym
   przekreśleniem** (biały prostokąt 36 × 19, czarny tekst, kreska grubości 2
   od lewego dołu do prawej góry; tekst i plakietka wyśrodkowane jako grupa,
   odstęp 8). Do tego **dystans szarzeje**, bo przestał rosnąć, a w chwili utraty
   zegarek wibruje **raz**. Bez tego użytkownik dowiaduje się o utracie po
   wycieczce, patrząc na ucięty ślad. Godzina i bateria zostają widoczne.
   Próg: poniżej `QUALITY_POOR` — `QUALITY_POOR` jeszcze podaje pozycję, więc
   ostrzegamy dopiero przy realnej utracie, inaczej w lesie alert świeciłby stale.
   Ostrzeżenie pojawia się tylko w stanie aktywnym; na ekranie startowym stan GPS
   jest i tak pokazany łukiem na obręczy. — drobny, wyszarzony, wyśrodkowany.
   *Poza specyfikacją:* na wielogodzinnej trasie obie te wartości są decyzją
   bezpieczeństwa i nie powinny wymagać szukania po ekranach. Pasek jest obecny
   na **każdym** ekranie, także w `IDLE`, `STARTING` i `PAUSED`.
2. **Nagłówek trybu** (ekrany 1–2) — na samej górze małe szare słowo `ASCENT`/`DESCENT`
   ze strzałką, pod nim **większa** godzina i bateria. Bez koloru i bez tła.
3. **Pole główne** — jedna duża liczba, ta najważniejsza w danym trybie.
4. **Para pól** — dwie kolumny rozdzielone pionową kreską.
5. **Para pól drobnych** — kontekst, w tym tętno.
6. **Wskaźnik stron** — pionowa kolumna kropek przy lewej krawędzi (`x = 12`),
   po stronie przycisków UP/DOWN, które przełączają strony.

**Tryb sygnalizują słowo `ASCENT`/`DESCENT` i gruba strzałka z trzonem** — małe, szare,
na samej górze tarczy. Kolorowy pas był zbyt krzykliwy, a sam kolor i tak nie wystarcza —
MIP w mroźnym słońcu, gogle, daltonizm. Komunikat zmiany trybu jest też czarno-biały:
duża strzałka, słowo i wibracja.

---

## 2a. Siatka układu — współrzędne

Układ odniesienia: **260 × 260 px, środek (130, 130), promień 130**.
Wszystkie `y` to **linie bazowe tekstu**, nie górne krawędzie.

| Element | Pozycja | Font | Kolor |
|---|---|---|---|
| Pasek górny `HH:MM \| NN%` | `x=130`, `y=22`, wyśrodkowany | `FONT_XTINY` | szary |
| Nagłówek trybu — strzałka + słowo | grupa wyśrodkowana, `y=22`; strzałka 10 × 12 (grot 7, trzon 4), odstęp 5 | `FONT_XTINY` | szary |
| Nagłówek trybu — `HH:MM \| NN%` | `x=130`, `y=51` | `FONT_TINY` | biały |
| Pole główne — etykieta | `x=130`, `y=81` | `FONT_XTINY` | szary |
| Pole główne — wartość | `x=130`, `y=121` | `FONT_NUMBER_*` | biały |
| Kreska pozioma | `y=131` | — | ciemnoszary |
| Para — etykiety | `x=78` i `x=182`, `y=150` | `FONT_XTINY` | szary |
| Para — wartości | `x=78` i `x=182`, `y=179` | `FONT_NUMBER_*` | biały |
| Kreska pionowa | `x=130`, od `y=131` do `y=187` | — | ciemnoszary |
| Kreska pozioma | `y=187` | — | ciemnoszary |
| Para drobna — etykiety | `x=86` i `x=174`, `y=203` | `FONT_XTINY` | szary |
| Para drobna — wartości | `x=86` i `x=174`, `y=224` | `FONT_TINY` | biały |
| Kropki stron | `x=12`, `y = 111, 124, 137, 150` (wyśrodkowane na 130) | r=3 aktywna, r=2 nieaktywna | biały / szary |

Siatka jest **podciągnięta w górę** względem pierwszej wersji (84/126/138/158/188/196/212/234):
dolny rząd kończy się na `y=224`, nie 234 — tam tarcza ma jeszcze ~180 px szerokości,
a pierścień pauzy ręcznej go nie zasłania. Ekran `PAUSED` zostaje na starej siatce
(`Config.PAUSE_*`), bo pod parą stoi warunek wznowienia.

### Glify — co font systemowy fr255 faktycznie ma

Sprawdzone na urządzeniu w symulatorze, nie wywnioskowane z dokumentacji:

| Znak | Kod | Wynik |
|---|---|---|
| `Ę` `Ć` `Ś` i pozostałe polskie | Latin Extended-A | **renderują się** |
| `Σ` | U+03A3 | **renderuje się** |
| `−` minus typograficzny | U+2212 | **pusty prostokąt — nie używać** |
| `-` dywiz | U+002D | renderuje się, to jest znak do wartości ujemnych |
| `·` | U+00B7 | niepotwierdzone |

Wniosek ogólny: font ma szerokie pokrycie alfabetów, ale **nie ma symboli
matematycznych** z bloku U+2200–U+22FF. Znaki spoza ASCII sprawdzaj w symulatorze,
zanim wejdą do `strings.xml`.

Strzałki `↑` `↓` nie są używane w ogóle — rysujemy je wielokątem, patrz niżej.

### Slot nagłówka

Pas `y = 8..64` ma dwa warianty, zależnie od ekranu:

| Wariant | Ekrany | Wygląd |
|---|---|---|
| Nagłówek trybu | 1–2 | `y=22`: szara strzałka + słowo `ASCENT`/`DESCENT` (`FONT_XTINY`); `y=51`: biała godzina i bateria (`FONT_TINY`) |
| Nagłówek ekranu wspólnego | 3–4 | jak nagłówek trybu: `y=22` szary tytuł `TĘTNO` / `STAN WYPRAWY` (`FONT_XTINY`), `y=51` biała godzina i bateria (`FONT_TINY`) |

Ekrany 3 i 4 są wspólne dla obu trybów, więc **nie mają nagłówka trybu** — tytuł
stoi w miejscu słowa trybu. Wszystkie cztery ekrany mają godzinę i baterię na tej
samej wysokości, więc wzrok trafia w to samo miejsce po każdym UP/DOWN.

Wiersz `godzina | bateria` ma **kreskę dokładnie na osi ekranu** (`x=130`): godzina
wyrównana do prawej przed nią, bateria do lewej za nią. Wyśrodkowany cały napis
przesuwał kreskę w bok, bo godzina jest szersza od baterii. Przy utracie GPS ten
wiersz zmienia się w jeden napis wyrównany do lewej z plakietką za nim.

Przy utracie GPS plakietka doklejana jest do wiersza godziny tam, gdzie on stoi:
`y=51` na wszystkich ekranach danych i w pauzie. Górna krawędź plakietki
leży 15 px nad linią bazową wiersza.

Strzałkę rysujemy **wielokątem z trzonem, nie znakiem Unicode** — obecność glifów `↑`/`↓`
w foncie systemowym nie jest gwarantowana, trójkąt jest. Strzałka i słowo tworzą
jedną grupę wyśrodkowaną na tarczy: `szerokość = 10 + 5 + szerokość_tekstu`.

### Współrzędne ekranów wspólnych

Ekran 4 — tętno:

| Element | Pozycja | Font |
|---|---|---|
| wartość | `x=122`, `y=114` | numeryczny |
| `bpm` | `x=178`, `y=114`, do lewej | `FONT_XTINY`, szary |
| pasek stref | `x = 46 + i·34`, szer. 28; aktywna `y=132` h=26 w pełnym kolorze, reszta `y=138` h=20 **przygaszona** | — |
| podpis strefy | `x=130`, `y=182` | `FONT_XTINY`, biały |
| średnia i max | `x=130`, `y=204` | `FONT_XTINY`, szary |

Nieaktywne strefy są **przygaszone** — na MIP to nie przezroczystość, tylko
najbliższy ciemniejszy odcień z 64-kolorowej palety: `0x555555`, `0x0055AA`,
`0x005500`, `0xAA5500`, `0x550000`. W pełnym kolorze aktywna strefa ginęła wśród
pozostałych mimo większej wysokości. Tętno poniżej dolnej granicy strefy 1
(`zones[0]` z `getHeartRateZones`) liczy się jako strefa 1, jak w natywnych
aktywnościach — inaczej w spoczynku nie świeciłoby nic. Przygaszone są wszystkie
tylko wtedy, gdy nie ma tętna albo profilu stref.

Cały blok stoi **32 px wyżej**, niż stał pierwotnie. To jedyny ekran bez wiersza
etykiety, który na standardowej siatce wypełnia pas `y=84` — bez niego pod tytułem
`TĘTNO` zostawało **73 px pustki** (zmierzone na zrzucie z symulatora), a wiersz
`ŚR. · MAX` kończył się na `y=240`, gdzie cięciwa ma tylko 138 px przy napisie
zajmującym około 111. Teraz cyfry zaczynają się na `y=88`, czyli mniej więcej tam,
gdzie na innych ekranach stoi etykieta, a `ŚR. · MAX` kończy się na `y=208`
przy cięciwie 214 px.

Metryki zmierzone na urządzeniu, nie oszacowane: font pary ma **ascent 26 px**
(wysokość 28), `FONT_XTINY` — ascent 11 px, wysokość 14.

Ekran stanu wyprawy: **standardowa siatka z §2a**, bez własnych współrzędnych.
Nagłówek jak na ekranach trybu, z tytułem `STAN WYPRAWY` w miejscu słowa trybu. Slot pola głównego jest **podzielony
na parę**: `CZAS AKTYWNOŚCI` i `DYSTANS`. Niżej para `START` i `DO ZMROKU`,
na dole `KALORIE`.

To jedyne miejsce z **dystansem całej aktywności** — ekrany 1 i 2 pokazują
wyłącznie bieżący segment.

Wielkiej godziny tu **nie ma**: jest na pasku górnym na każdym ekranie, więc
powtarzanie jej zajmowałoby najlepsze miejsce bez żadnej nowej informacji.
Czas aktywności to jedyne miejsce, gdzie widać go w trakcie nagrywania —
ekran 1 pokazuje czas segmentu, ekran 3 czas w ruchu.

### Ile miejsca jest na danej wysokości

Ekran jest okrągły — dostępna szerokość to `2 · √(130² − (y−130)²)`.

| `y` | Maks. szerokość |
|---|---|
| 22 | 144 px |
| 54 | 211 px |
| 126 | 260 px |
| 179 | 240 px |
| 224 | 183 px |

Wniosek praktyczny: **para drobna na `y=224` ma tylko ~183 px na dwie wartości.**
Etykiety w tej strefie muszą być krótkie (`HR`), nie pełne słowa. Dlatego ma też
własne, węższe kolumny (`x=86` / `x=174`) — odstępy z wiersza wyżej wychodziłyby
tam poza tarczę.

### Szerokość kolumny a dobór fontu

Kreska pionowa stoi na `x=130`. Przy odstępie 8 px lewa kolumna kończy się na `x=122`,
więc jej środek wypada na **78**, a dostępna szerokość to **88 px**. Tą samą liczbą
(`Config.PAIR_COLUMN_W`) dobierany jest font numeryczny — inaczej szeroka wartość
wjechałaby na kreskę, mimo że mieści się w tarczy.

Kreski pionowe dochodzą **dokładnie** do poziomych (`y=131` i `y=187`), bez prześwitu.

### Fonty i kolory

Na fr255 dostępne są wyłącznie: `FONT_XTINY`, `FONT_TINY`, `FONT_SMALL`, `FONT_MEDIUM`,
`FONT_LARGE` oraz numeryczne `FONT_NUMBER_MILD`, `FONT_NUMBER_MEDIUM`, `FONT_NUMBER_HOT`,
`FONT_NUMBER_THAI_HOT`. **Fontów `FONT_AUX*` nie ma.**

`FONT_LARGE` ma ok. 25 px — duże liczby muszą korzystać z rodziny `FONT_NUMBER_*`.
**Nie zakładaj wysokości fontu**; zmierz `dc.getFontHeight(font)` i `dc.getTextWidthInPixels()`.
Nazwy fontów Garmina nie odzwierciedlają ich rozmiaru (`numberHot` to w firmware
`NUMBER_FONT_BOLD_SMALL`), więc kolejność ustalaj pomiarem, nie nazwą.

Font dobieraj **raz, pod najszerszą możliwą wartość**, a nie pod tę akurat wyświetlaną —
inaczej rozmiar cyfr skakałby w trakcie aktywności przy przejściu z `9:59` na `10:00`.

| Rola | Stała `Graphics` |
|---|---|
| Tło ekranu | `COLOR_BLACK` |
| Tekst główny | `COLOR_WHITE` |
| Etykiety, wartości drugorzędne | `COLOR_LT_GRAY` |
| Kreski | `COLOR_DK_GRAY` |
| Stan dobry (GPS, zapis) | `COLOR_GREEN` |
| Ostrzeżenie (`GPS NIEDOSTĘPNY`) | `COLOR_RED` |
| Pauza ręczna (pierścień), potwierdzenie odrzucenia | `0xFF0055` (`#F1344E` w artefakcie) |

---

## 3. Ekrany trybu ASCENT

| # | Nazwa | Pole główne | Para | Para drobna |
|---|---|---|---|---|
| 1 | Podstawowy | **czas podejścia** | V-ŚR. · PRĘDKOŚĆ | dystans · tętno |
| 2 | Przewyższenie | **przewyższenie w tym podejściu** | podejścia · zjazdy | wysokość bezwzględna |
| 3 | Tętno | **tętno** + pasek 5 stref z `UserProfile` | — | ŚR. · MAX |
| 4 | Stan wyprawy | **CZAS** · **DYSTANS** całkowity | start · do zmroku | kalorie |

Uzasadnienie ekranu 1: na podejściu liczy się tempo i to, ile jeszcze zostało w górę.
Dlatego czas dostaje najwięcej miejsca, a przewyższenie ma własny, drugi ekran —
z rozdziałem „w tym podejściu” / „od startu”, bo bez tego rozdziału liczba nic nie znaczy.

## 4. Ekrany trybu DESCENT

| # | Nazwa | Pole główne | Para | Para drobna |
|---|---|---|---|---|
| 1 | Podstawowy | **czas zjazdu** | V-MAX · PRĘDKOŚĆ | dystans · tętno |
| 2 | Przewyższenie | **w tym zjeździe** | podejścia · zjazdy | wysokość bezwzględna |
| 3 | Tętno | identycznie jak ASCENT/3 | — | — |
| 4 | Stan wyprawy | identycznie jak ASCENT/4 | — | — |

**Ekran 1 ma identyczny układ w obu trybach**: pole główne to czas segmentu,
lewa kolumna pary to statystyka charakterystyczna dla trybu (`V-ŚR.` pod górę,
`V-MAX` w dół), prawa to prędkość bieżąca, na dole dystans i tętno.

Wzrok trafia w to samo miejsce niezależnie od trybu, a o tym, który tryb jest
aktywny, i tak mówi nagłówek. Rozjechany układ zmuszał do czytania etykiet
za każdym razem po zmianie trybu.

**Odstępstwo od specyfikacji (sekcja 6 i 12).** Specyfikacja przewiduje osobny ekran
prędkości z SPEED, AVG SPEED i MAX SPEED. **Tego ekranu nie ma.** Prędkość bieżąca
i V-MAX mieszczą się na ekranie 1, a średnie są ciekawe dopiero w podsumowaniu —
osobna strona dla nich to jedno kliknięcie więcej w rękawicy za liczby, na które
nikt nie patrzy w ruchu.

Z tego samego powodu na podejściu **nie ma tempa (min/km)**: prędkość w km/h wystarcza,
a dwie miary tej samej wielkości obok siebie tylko zajmują miejsce.

`MAX` zeruje się na starcie każdego segmentu DESCENT — to rekord tego zjazdu, nie dnia.

Ekrany 3 i 4 są **wspólne dla obu trybów** i nie mają nagłówka trybu — spójność
jest tu ważniejsza niż konsekwencja kolorystyczna.

---

## 5. Stany poza nagrywaniem

### Ekran `IDLE`

| Element | Pozycja | Font / kolor |
|---|---|---|
| Łuk GPS | `r=121`, od godz. 10 do 2, cztery segmenty po 24°, przerwa 3°, wokół godz. 12 przerwa 18° na napis | grubość 9 |
| `GPS` | `x=130`, `y=15` | `FONT_XTINY`, biały |
| Ikona aktywności | bitmapa `skier.png` 66 × 66 w `(96, 50)` | biała |
| `SKI TOUR` | `x=130`, `y=142` | `FONT_MEDIUM`, biały |
| `HH:MM \| NN%` | `x=130`, `y=165` | `FONT_XTINY`, szary |
| Przycisk `▶ START` | `rect(64, 180, 132, 32)`, play 14 px + odstęp 10 + tekst, grupa wyśrodkowana | `FONT_SMALL`, czarny na białym |
| `BACK - wyjście` | `x=130`, `y=234` | `FONT_XTINY`, szary |

Segmentów łuku wypełnionych jest tyle, ile wynosi `Position.Quality` (0–4),
odcienie od ciemno- do jasnoszarego: `DK_GRAY`, `LT_GRAY`, `LT_GRAY`, `WHITE` —
MIP ma tylko cztery szarości, więc dwa środkowe dzielą jedną. Niewypełnione zostają
cienkim (3 px) ciemnoszarym torem, żeby było widać, ile brakuje. Bez zieleni.

Gdy odbiornika nie udało się uruchomić (`GNSS_UNAVAILABLE`), w miejscu
`BACK - wyjście` stoi czerwone `GPS NIEDOSTĘPNY` — na łuku wygląda to tak samo
jak brak sygnału, a to inna sytuacja i inne działanie użytkownika.

Ikona aktywności to ten sam pictogram co `launcher_icon.png` (40 × 40, przycięty
do sylwetki). Oba PNG są renderowane z jednego SVG — przy zmianie kształtu
wygeneruj je ponownie oba.

### Ikony przycisków — jedna siatka dla wszystkich ekranów

**Środek ikony leży na prostej łączącej fizyczny klawisz ze środkiem tarczy.**
To jedyna reguła; obowiązuje każdą ikonę pomocniczą na każdym ekranie.

Kąty **nie są** „mniej więcej 1:30 i 4:30”. Wynikają z geometrii obudowy zapisanej
w `Devices/fr255/simulator.json`: ekran 260 × 260 stoi w punkcie `(79, 158)`
obrazu urządzenia, a środki klawiszy to `enter (371, 198)`, `esc (366, 379)`,
`down (51, 378)`, `up (27, 287)`. Przyciski siedzą więc pod kątem **±30°**,
nie ±45° — przy ±45° ikony wyraźnie mijały się z klawiszami.

Promień kotwicy: **108 px** (mieści się pod pierścieniem autozapisu, `r=124`).

| Klawisz | Kąt od poziomu | Środek ikony |
|---|---|---|
| START | +29° | `(224, 77)` |
| BACK | −30° | `(224, 184)` |
| DOWN | −150° | `(36, 183)` |
| UP | 180° | `(22, 129)` — zarezerwowane, jeszcze nieużywane |

Rozmiar 18 px. Wszystkie glify rysuje jedna funkcja `drawIcon(kind, cx, cy, size)`
**wokół zadanego środka** — ta sama, której używają pozycje menu `FINISHED`.
Kotwica zawsze znaczy to samo: środek glifu.

Ikona cofnięcia to **strzałka zawracająca** — dolna kreska, półokrąg po prawej,
górna kreska z grotem w lewo. Sam trójkąt czytał się jak „poprzedni”, a chodzi
o „wróć”. Grot wystaje ponad górną kreskę, więc oś zawijasa leży 1 px poniżej
kotwicy; bez tego ikona wisiałaby nad punktem, na którym ma być wyśrodkowana.

Grot ma **6 × 8 px**, nie więcej. Przy 7 × 10 zasłaniał całą górną kreskę
i z „U” zostawał sam trójkąt z haczykiem — czyli dokładnie ten kształt,
który odrzuciliśmy wcześniej, bo czyta się jak „poprzedni”.

W menu `FINISHED` zaznaczoną pozycję wskazuje **pionowy biały znacznik** po lewej,
jak w menu Garmina — bez ramek i bez kolorów.

**`ODRZUĆ` przechodzi przez osobne pytanie**, jak w natywnych aktywnościach.
Zapis i wznowienie wykonują się od razu — obie da się cofnąć, odrzucenia nie.

| Element | Pozycja | Font | Kolor |
|---|---|---|---|
| `ODRZUCIĆ` | `x=122`, `y=100` | `FONT_SMALL` | czerwień pauzy |
| `AKTYWNOŚĆ?` | `x=122`, `y=130` | `FONT_SMALL` | czerwień pauzy |
| czas i dystans | `x=130`, `y=166` | `FONT_TINY` | biały |
| `Tego nie da się cofnąć` | `x=130`, `y=192` | `FONT_XTINY` | szary |
| ikony przycisków | kosz przy START (czerwień pauzy), białe strzałki zawracające przy BACK i DOWN | — | — |

Czerwień ta sama co pierścień pauzy ręcznej. Tytuł stoi 8 px w lewo od środka, żeby
nie wchodził na kosz. BACK i DOWN anulują — oba mają strzałkę powrotu.

Pytanie idzie w **dwóch wierszach**: `ODRZUCIĆ AKTYWNOŚĆ?` w jednym nie mieści się
na tarczy nawet w `FONT_SMALL` i wychodziło poza ekran z obu stron.

Zdania `START - odrzuć` i `DOWN - wróć` zastąpiły **ikony przy samych klawiszach**,
tak samo jak na ekranie autozapisu — kształt mówi, co się stanie, szybciej niż
przeczytane słowo, a w rękawicy i na mrozie to jest różnica między pomyłką a jej brakiem.

### Autozapis po długiej pauzie

Po **30 minutach** w pauzie (ręcznej lub automatycznej) aplikacja rozpoczyna
**30-sekundowe odliczanie do zapisu**, wzorowane na natywnych aktywnościach.
Zapomniana aktywność potrafi zjeść baterię do zera i zapisać ślad, który przez pół
dnia stoi w jednym punkcie.

| Element | Pozycja |
|---|---|
| `AUTOZAPIS ZA` | `x=130`, `y=70`, `FONT_XTINY`, szary |
| pozostałe sekundy | `x=130`, `y=150`, font numeryczny |
| pierścień odliczania | okrąg `r=124`, grubość 7, od godziny 12 zgodnie z ruchem wskazówek |
| ikony przycisków | zapis przy START, strzałka zawracająca przy BACK i przy DOWN |

Ekran **nie ma zdania z instrukcją** — w trzydzieści sekund nikt go nie przeczyta.
Zamiast tego trzy ikony przy krawędziach, na wysokości fizycznych klawiszy.

| Przycisk | Akcja |
|---|---|
| START | **zapisuje natychmiast**, bez czekania na koniec odliczania |
| BACK, DOWN, UP | anulują: powrót do menu i wyzerowanie licznika pauzy |

Wibracja przy **30, 20 i 10** sekundach. Anulowanie zeruje licznik pauzy —
użytkownik właśnie pokazał, że jest przy zegarku.

Kolor pierścienia to zieleń aplikacji, ta sama co przycisk `ZAPISZ`. Connect IQ
**nie udostępnia koloru motywu zegarka** — `DeviceSettings` nie ma takiego pola.

| Stan | Treść ekranu |
|---|---|
| `IDLE` | łuk GPS na obręczy, ikona aktywności, `SKI TOUR`, godzina i bateria, przycisk `▶ START`, `BACK - wyjście` |
| `PAUSED` | nagłówek jak na ekranach trybu: `y=22` biała ikona pauzy (dwie belki 4 × 12 na szerokości 10) + `PAUZA` (`FONT_XTINY`), `y=51` godzina i bateria (`FONT_TINY`, biały); pole główne = czas segmentu, para = `DYSTANS` i `PRĘDKOŚĆ`, wszystko **przygaszone**; zamiast pary drobnej `WZNOWIENIE PRZY` (`y=216`, szary) i `> 4.0 km/h` (`y=240`, biały) |
| `FINISHED` | rotujące podsumowanie u góry, poniżej lista `WZNÓW`, `ZAPISZ`, `ODRZUĆ`; znacznik, ikona, tekst |
| `FINISHED`, menu schowane BACK | zwykłe ekrany danych + czerwono-różowy pierścień na obręczy (`r=126`, grubość 7) |
| Podsumowanie | `ZAPISANO`, czas całkowity, `↑ n podejść / +X m`, `↓ n zjazdów / -Y m`, dystans i V-MAX, liczba okrążeń w FIT |

**Ekranu oczekiwania na fix nie ma.** START uruchamia nagrywanie od razu: jakość
sygnału widać na ekranie startowym przed naciśnięciem, a jego brak w trakcie
sygnalizuje plakietka GPS i wibracja. Osobny ekran „szukam GPS” tylko opóźniał start
i powtarzał informację, którą użytkownik już miał.

Ekran `IDLE` mówi wprost, co zrobi który klawisz: biały przycisk `▶ START`
i podpis `BACK - wyjście`. Podpis używa dywizu — glif `—` nie jest sprawdzony.

### Ekran podsumowania po zapisie

Pokazywany **po** `session.save()`, przed powrotem do `IDLE`. **Cztery strony**
przewijane UP/DOWN, ze wskaźnikiem kropek. Wyjście przyciskiem START lub BACK.

| # | Strona | Pole główne | Para | Pole drobne |
|---|---|---|---|---|
| 1 | Bilans | czas całkowity | `DYSTANS` · `V-MAX` | liczba okrążeń w FIT |
| 2 | `PODEJŚCIA` | łączny czas podejść | `DYSTANS` · `V-ŚR.` | `PRZEWYŻSZENIE` |
| 3 | `ZJAZDY` | łączny czas zjazdów | `DYSTANS` · `V-MAX` | `SPADEK` |
| 4 | `WYSIŁEK` | `KALORIE` | `ŚR. TĘTNO` · `MAX TĘTNO` | `CZAS CAŁKOWITY` |

Strony 2–4 używają **standardowej siatki z §2a**; nagłówek zajmuje slot paska trybu,
w kolorze odpowiadającym trybowi.

> **Ekran czyta migawkę, nie `Activity.Info`.** Po `session.save()` firmware zwraca
> zera i nulle — bez migawki wartości pokazują się przez ułamek sekundy, po czym gasną.
> Migawkę robi `StatsManager.snapshot()` **przed** wywołaniem `save()`.

Strona 1 ma własny układ:

| Element | Pozycja | Font |
|---|---|---|
| `ZAPISANO` | `x=130`, `y=40` | `FONT_XTINY`, zielony |
| czas całkowity | `x=130`, `y=78` | numeryczny |
| kreska | `y=92` | — |
| wiersz podejść | `y=115`: biała strzałka z trzonem (jak w nagłówku trybu, środek `x=61`), `n podejść` `x=76` do lewej (liczba biała, rzeczownik szary), `+X m` `x=204` do prawej (liczba biała `FONT_TINY`, jednostka szara `FONT_XTINY`) | `FONT_XTINY` / `FONT_TINY` |
| wiersz zjazdów | `y=141`, analogicznie; oba wiersze wyśrodkowane w pasie między kreskami (`y=92`–`154`) i względem osi `x=130`, strzałka w dół | — |
| kreska | `y=154` | — |
| para `DYSTANS` i `V-MAX` | etykiety `y=172`, wartości `y=202`, kreska pionowa `x=130` od `y=154` (dochodzi do dolnej kreski poziomej) do `y=212` | `FONT_XTINY` / numeryczny |
| stopka: liczba okrążeń w FIT | `x=130`, `y=232` | `FONT_XTINY`, szary |

Rozbicie na podejścia i zjazdy to **jedyna rzecz, której nie pokazuje rotujące
podsumowanie** na ekranie `FINISHED`.

Liczebniki są odmieniane: `1 podejście`, `2 podejścia`, `5 podejść`.
Reguła w `Fmt.plural()`; bez niej aplikacja pisałaby „4 podejść”.

### Ekran `FINISHED`

Zamiast pytania „zakończyć?” górne 68 pikseli zajmuje **rotujące podsumowanie** —
pytanie i tak wynika z widocznych opcji, a te liczby nigdzie indziej nie są dostępne.
Kolejna wartość co **3 sekundy**, w pętli:

| # | Etykieta | Źródło |
|---|---|---|
| 1 | `CZAS AKTYWNOŚCI` | `info.elapsedTime` |
| 2 | `DYSTANS` | `info.elapsedDistance` |
| 3 | `ŚREDNIE TĘTNO` | `info.averageHeartRate` |
| 4 | `KALORIE` | `info.calories` |
| 5 | `SUMA PODEJŚĆ` | `info.totalAscent` |
| 6 | `MAX PRĘDKOŚĆ` | `info.maxSpeed` |

Etykieta `y=42` (`FONT_XTINY`, szara), wartość `y=74` (`FONT_TINY`, biała).

Kolejność akcji — od najtańszej do nieodwracalnej, jak w natywnych aktywnościach:

| Pozycja | Ikona | Środek wiersza |
|---|---|---|
| `WZNÓW` | trójkąt play | `y=104` |
| `ZAPISZ` | strzałka w dół nad podstawką | `y=146` |
| `ODRZUĆ` | kosz | `y=188` |

Lista jak w menu Garmina, całość biała: znacznik `4 × 30` na `x=50` przy wybranej
pozycji, ikona 18 px o środku `x=78`, tekst `FONT_SMALL` od `x=100` do lewej.

Domyślnie zaznaczone jest **`WZNÓW`**: START naciska się też przez pomyłkę,
a wtedy najtańszym wyjściem jest powrót do nagrywania.

Ikona mówi, co się stanie, szybciej niż przeczytane słowo — a w rękawicach
i przy mrozie to jest różnica między pomyłką a jej brakiem.

`PAUSED` pokazuje warunek wznowienia wprost. Bez tego użytkownik przy 3,5 km/h
nie wie, czy zegarek się zawiesił, czy działa zgodnie z projektem.

---

## 6. Komunikaty przejść

Pełnoekranowe, ~2 s, potem powrót do ostatnio oglądanego ekranu danych.

| Zdarzenie | Treść |
|---|---|
| → DESCENT | czarne tło, biała strzałka `↓`, `DESCENT`, `SEGMENT n`, `MAX wyzerowany` |
| → ASCENT | czarne tło, biała strzałka `↑`, `ASCENT`, `SEGMENT n`, `Licznik podejścia od zera` |
| Auto-pauza | czarne tło, ikona pauzy, `AUTO-PAUZA` (`y=190`), `poniżej 3.0 km/h przez 3 s` (`y=214`, szary) |
| Wznowienie | czarne tło, biała ikona play, aktualna prędkość **nad ikoną** (`y=54`, szara), `WZNOWIONO` (`y=190`), tryb i numer segmentu (`y=216`, szary) |

Ikona pauzy i wznowienia: okrąg `r=42` o środku `(130, 112)`, grubość obrysu 3.
W pauzie dwa prostokąty `8 × 36` na `x=118` i `x=134`, `y=94`. Przy wznowieniu
trójkąt `(116, 92) → (154, 112) → (116, 132)`, biały.

Strzałka zmiany trybu: grot 48 × 28 i trzon 18 px szerokości, razem 54 px od `y=44`.
Słowo `y=140` (`FONT_MEDIUM`), kreska `y=158` (±58 px, grubość 2, ciemnoszara),
`SEGMENT n` `y=184` (`FONT_SMALL`), notka `y=210` (`FONT_XTINY`, szara).
Tytuł `y=190`, pierwszy wiersz `y=214`, drugi `y=238`.

Teksty progów są **składane ze stałych z `Config.mc`**, nie wpisane na sztywno —
zmiana progu automatycznie zmienia to, co widzi użytkownik.

Komunikat auto-pauzy podaje **powód**. Bez powodu pauza wygląda jak zawieszenie zegarka.

---

## 7. Graf przejść

```
IDLE ──START──► STARTING ──fix──► RECORDING_ASCENT ◄──BACK──► RECORDING_DESCENT
                                                                     │
                                              auto-pauza (tylko DESCENT, < 3 km/h przez 3 s)
                                                                     ▼
                                                                  PAUSED
                                                                     │  > 4 km/h
                                                                     ▼
                                                          (powrót do DESCENT)

dowolny stan RECORDING/PAUSED ──START/STOP──► menu ──► FINISHED ──► zapis FIT
                                               menu ──BACK──► ekrany danych + pierścień pauzy (pauza trwa) ──START──► RECORDING
```

Auto-pauza jest **jedynym** przejściem, którego nie wywołuje człowiek, i działa
**wyłącznie w trybie DESCENT** — patrz `AGENTS.md` §8.

## Języki

Wersje językowe wybiera firmware według języka zegarka — kodu nie dotykamy.
`resources/strings/strings.xml` to wersja domyślna (angielski, dla każdego języka poza polskim),
`resources-pol/strings/strings.xml` — polska. Nowy napis dodajemy do obu plików.
Rzeczowniki z odmianą (podejście/zjazd/okrążenie) mają trzy formy; po angielsku `Few` = `Many`.
