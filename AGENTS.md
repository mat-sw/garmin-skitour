# AGENTS.md — instrukcje dla agentów AI

Ten plik jest kontraktem pracy dla każdego agenta (Claude Code, Opencode, Copilot, Cursor)
działającego w tym repo. Czytaj go w całości **przed** pierwszą zmianą w kodzie.

Zakres produktu opisuje [`README.md`](README.md), układ ekranów [`docs/EKRANY.md`](docs/EKRANY.md).
Ten plik mówi *jak* pracować.

---

## 1. Projekt w jednym zdaniu

Natywna aplikacja Garmin Connect IQ (**Device App**, Monkey C) dla **Forerunner 255**,
rejestrująca wycieczki ski-tourowe jako jedną aktywność GPS podzieloną na naprzemienne
segmenty **ASCENT** (podejście) i **DESCENT** (zjazd), przełączane ręcznie przyciskiem.

---

## 2. Środowisko

Repozytorium jest **wolne od ścieżek bezwzględnych** — patrz §15. Wszystko, co zależy
od maszyny, siedzi w `.env.local` (poza gitem, szablon w `.env.example`).

| Element | Skąd |
|---|---|
| SDK | `CIQ_SDK_HOME` z `.env.local`, inaczej auto-detekcja z `current-sdk.cfg` |
| Urządzenie docelowe | `CIQ_DEVICE` (domyślnie `fr255`; obsługiwany też `fr255m`) |
| Klucz dewelopera | `CIQ_DEVELOPER_KEY` z `.env.local` — plik trzymany **poza** repo |
| Docs API offline | `$CIQ_SDK_HOME/doc/Toybox/**` |

Wersja SDK, na której projekt był weryfikowany: **Connect IQ 9.2.0**.

## 3. Twarde fakty o Forerunner 255

Odczytane z `Devices/fr255/{compiler,simulator}.json` w SDK — nie z pamięci.

- **API level 5.2.0** (`deviceGroup: "API level 5.2"`). API nowsze niż 5.2.0 **nie istnieje** na tym zegarku.
- **Ekran:** 260 × 260 px, okrągły (`round-260x260`), typ **MIP**, **8 bpp = 64 kolory**.
- **Uwaga o wariantach:** `fr255` i `fr255m` mają 260 × 260 (`round-260x260`), ale
  **`fr255s` i `fr255sm` mają 218 × 218** (`round-218x218`). Siatka układu w `docs/EKRANY.md`
  jest wyliczona dla 260 × 260, więc małe warianty są **poza zakresem** — dodanie ich wymaga
  osobnego zestawu współrzędnych. Nie wpisuj ich do `manifest.xml` „na zapas”.
- **Brak ekranu dotykowego.** Cała obsługa wyłącznie przyciskami.
- **Limit pamięci Device App:** 524 288 B (512 KB).
- **Barometr:** obecny (`Activity.Info.ambientPressure` ma `fr255` na liście Supported Devices),
  więc `Activity.Info.altitude`, `totalAscent` i `totalDescent` są barometryczne, nie GPS-owe.
- **GNSS:** GPS L1/L5, GALILEO L1/L5, GLONASS, BEIDOU L1/L5, **SatIQ**.
- **Fonty systemowe:** `xtiny, tiny, small, medium, large` oraz numeryczne
  `numberMild, numberMedium, numberHot, numberThaiHot`. Fontów `FONT_AUX*` **nie ma**.
- **Uprawnienia w `manifest.xml`:** każdy moduł wymagający uprawnienia ma **własny** wpis.
  Aktualnie: `Positioning` (`Toybox.Position`), `Fit` (`Toybox.ActivityRecording`),
  `FitContributor` (własne pola FIT — samo `Fit` **nie wystarcza**), `UserProfile`
  (strefy tętna). Kompilator mówi wprost, którego brakuje: `Permission 'X' required for…`.
  Nie zakładaj, że jedno uprawnienie obsłuży pokrewny moduł.
- **Glify:** polskie znaki diakrytyczne i `Σ` renderują się poprawnie, ale minus
  typograficzny `−` (U+2212) daje **pusty prostokąt**. Do wartości ujemnych używaj
  dywizu `-`. Pełna lista sprawdzonych znaków: `docs/EKRANY.md`.

### Przyciski — zachowanie potwierdzone na fizycznym zegarku

| Klawisz CIQ | Fizyczny | Natywne zachowanie w aktywności |
|---|---|---|
| `esc` | BACK, prawy dolny | **dodaje okrążenie (LAP)** |
| `enter` | START/STOP, prawy górny | pauza, po chwili menu: wznów / zapisz / okrążenie / powrót do startu / odrzuć |
| `up` | lewy środkowy | poprzedni ekran (long-press: menu systemowe) |
| `down` | lewy dolny | następny ekran |
| — | LIGHT, lewy górny | obsługiwany przez system, aplikacja go nie widzi |

Aplikacja **odwzorowuje ten sam układ**, żeby nie uczyć użytkownika drugiego zestawu odruchów.

---

## 4. ZASADA NR 1 — nie zgaduj API

To najczęstszy sposób, w jaki agent psuje ten projekt: wymyśla metodę, która istnieje
na fēnix 7, ale nie na FR255 — albo nie istnieje wcale.

**Przed użyciem dowolnego symbolu Toybox uruchom weryfikator:**

```bash
python3 tools/ciq-api.py Session.addLap
python3 tools/ciq-api.py SUB_SPORT_BACKCOUNTRY
python3 tools/ciq-api.py --list Toybox/ActivityRecording
```

Interpretacja wyniku:

| Wynik | Znaczenie |
|---|---|
| `OK (fr255 na liscie Supported Devices)` | Używaj. |
| `OK (brak listy urzadzen)` | Używaj — API bez ograniczeń sprzętowych. |
| `NIEDOSTEPNE NA fr255` | **Nie używaj.** Znajdź alternatywę. |
| `BRAK: ... nie wystepuje` | **API nie istnieje.** Nie pisz kodu „na wyczucie”. |

Dodatkowo:
- sprawdź `since` — jeśli > `5.2.0`, API nie jest dostępne na FR255 mimo obecności w docach SDK;
- stałe wymagające sprzętu (np. `CONFIGURATION_SAT_IQ`) potwierdź dodatkowo
  w `Devices/fr255/simulator.json`.

Jeżeli po weryfikacji nadal nie masz pewności — **napisz o tym i zapytaj**.
Zgłoszenie niepewności jest tańsze niż kod, który nie kompiluje się na urządzeniu.

### Dokumentacja SDK nie wystarcza — firmware ma ostatnie słowo

Zaobserwowane na fizycznym FR255 (firmware 29.05, ConnectIQ **6.0.2** — nowszy niż
5.2.0 z profilu urządzenia w SDK): `Position.enableLocationEvents()` z opcją
`:configuration => CONFIGURATION_SAT_IQ` **rzuca wyjątek**, mimo że:

- stała istnieje w dokumentacji SDK od API 3.3.6,
- profil `fr255` deklaruje `SATIQ` w `constellationConfiguration`,
- kompilator przyjmuje wywołanie bez zastrzeżeń,
- w symulatorze działa poprawnie.

Wniosek na przyszłość: `tools/ciq-api.py` mówi, czy API **istnieje**, a nie czy
**zadziała**. Każde wywołanie zewnętrznego modułu, od którego zależy start aplikacji,
opakuj w `try/catch` z sensownym zachowaniem awaryjnym. Wyjątek w konstruktorze
zabija aplikację, zanim powstanie widok — użytkownik widzi „IQ!” i nie ma z czego
wywnioskować przyczyny.

Dotyczy w szczególności: `Position`, `Weather`, `UserProfile`, `Attention` — modułów
zależnych od uprawnień, sprzętu albo danych, których może nie być.

## 4a. ZASADA NR 2 — nie przepisuj tego, co robi firmware

FR255 liczy już przewyższenie, dystans, prędkość średnią i maksymalną — z filtracją,
której nie odtworzysz. Własne całkowanie różnic wysokości co sekundę to klasyczne miejsce,
w którym amatorskie aplikacje pokazują +2400 m na trasie mającej 1200 m.

- Czytaj gotowe wartości z `Activity.Info`: `timerTime`, `elapsedDistance`, `altitude`,
  `totalAscent`, `totalDescent`, `averageSpeed`, `maxSpeed`, `currentHeartRate`.
- Sam licz **wyłącznie różnice względem początku segmentu** (`wartość_teraz − wartość_na_starcie_lapu`).
- Nie implementuj własnego filtru wysokości, wygładzania prędkości ani detekcji ruchu
  poza histerezą auto-pauzy.

---

## 5. Budowanie i uruchamianie

```bash
cp .env.example .env.local     # raz, po sklonowaniu — uzupełnij ścieżkę do klucza

./tools/build.sh               # kompilacja debug (-w -l 2)
./tools/build.sh --release     # wersja do publikacji
./tools/sim.sh                 # symulator + wgranie aplikacji
```

Flagi `-w` (warningi) i `-l 2` (type check „informative”) są wbudowane w `build.sh`
i **obowiązkowe**. Warning w Monkey C to zwykle przyszły crash.

**Każda faza musi się kompilować.** Nie oddawaj pracy, która nie przechodzi `build.sh`.

---

## 6. Architektura

Struktura bez rozrostu:

```
source/
  SkiTourApp.mc        # AppBase: cykl życia, wejście
  SkiTourView.mc       # rysowanie ekranów danych
  SkiTourDelegate.mc   # mapowanie przycisków na akcje
  ActivityManager.mc   # Session, GPS, lapy, pola FIT — jedyne miejsce dotykające ActivityRecording
  ActivityState.mc     # maszyna stanów + tryb ASCENT/DESCENT
  AutoPauseManager.mc  # histereza auto-pauzy
  StatsManager.mc      # statystyki total / ascent / descent
  Fmt.mc               # formatowanie wartości do postaci ekranowej
  Config.mc            # WSZYSTKIE stałe strojeniowe
resources/
docs/
  EKRANY.md            # układ ekranów i mapa przycisków
  TESTY.md             # scenariusze testowe i pomiary
tools/
  build.sh sim.sh env.sh
  ciq-api.py           # weryfikator API
  make-test-track.py   # trasa GPX do testów w symulatorze
  check-privacy.sh     # kontrola przed upublicznieniem repo
```

Reguły:
- **Nie mnóż klas.** Jeśli nowa klasa nie usuwa duplikacji ani nie izoluje API — nie twórz jej.
- `ActivityManager` to jedyny moduł wołający `Toybox.ActivityRecording`. Reszta kodu go nie zna.
- `View` **nie liczy** — tylko czyta gotowe wartości ze `StatsManager` i rysuje.
- Wewnątrz aplikacji obowiązują jednostki SI (metry, m/s, milisekundy). Przeliczenie
  na kilometry i km/h następuje wyłącznie w `Fmt`, przy rysowaniu.
- Każde pole `Activity.Info` może być `null`. Obsługą zajmuje się `Fmt` — zwraca `--`.
  Widok nie ma prawa sprawdzać `null` samodzielnie.
- Najpierw działające MVP, refaktor dopiero potem.

## 7. Maszyna stanów — kontrakt

Stany (`StateId`): `IDLE → RECORDING ⇄ PAUSED` (auto-pauza); `RECORDING` / `PAUSED → FINISHED`
(pauza ręczna z menu Wznów / Zapisz / Odrzuć) `→ SUMMARY → IDLE`; długa pauza prowadzi do `AUTOSAVE`.
Tryb ASCENT / DESCENT to osobna oś (`Config.Mode`), nie stan — zmienia go BACK bez zmiany stanu.

Akcje przycisków w stanie nagrywania:

| Klawisz | Akcja |
|---|---|
| `esc` (BACK) | **zmiana trybu** ASCENT ⇄ DESCENT + `Session.addLap()` |
| `enter` (START/STOP) | pauza ręczna → menu: **Wznów / Zapisz / Odrzuć** |
| `up` / `down` | poprzedni / następny ekran danych |

W pauzie ręcznej (menu po START/STOP), jak w natywnych aktywnościach Garmina:

| Klawisz | W menu | Na ekranach danych (menu schowane) |
|---|---|---|
| `esc` (BACK) | chowa menu — pauza trwa, ekrany danych z **czerwono-różowym pierścieniem** na obręczy | zmiana trybu (wznawia, niezmiennik 9) |
| `enter` (START/STOP) | zatwierdza pozycję | **wznawia** |
| `up` / `down` | wybór pozycji | poprzedni / następny ekran danych |

Pierścień oznacza wyłącznie pauzę ręczną. Auto-pauza ma własny ekran `PAUSED`
— użytkownik musi od razu widzieć, czy zegarek czeka na niego, czy na prędkość.

Niezmienniki, których agentowi nie wolno złamać:
1. Zmiana trybu **nigdy** nie kończy sesji ani nie wyłącza GPS.
2. Zmiana trybu **nigdy** nie zeruje statystyk całej aktywności (czas, dystans, suma przewyższeń).
3. Zmiana trybu **zawsze** tworzy nowy lap (`Session.addLap()`) i zeruje statystyki bieżącego segmentu.
4. `MAX SPEED` resetuje się na starcie każdego segmentu DESCENT.
5. Auto-pauza nie zmienia trybu ASCENT/DESCENT i **nie** tworzy lapu.
6. Pauza — ręczna i automatyczna — jest realizowana przez `Session.stop()` / `Session.start()`,
   żeby czas w pliku FIT był prawdziwy. Nie prowadź własnego „moving time” obok.
7. Menu pod START/STOP zawiera **wyłącznie `Wznów / Zapisz / Odrzuć`**. Bez pozycji
   „Okrążenie” — lap powstaje wyłącznie przy zmianie trybu przyciskiem BACK. Dwa sposoby
   na to samo zdarzenie tylko myliłyby użytkownika.
8. Pauza ręczna **nie tworzy lapu**, tak jak w natywnych aktywnościach Garmina.
   Zatrzymuje też licznik aktywności: pole `CZAS AKTYWNOŚCI` czyta `timerTime`,
   nie `elapsedTime`. To drugie liczy czas zegarowy i rośnie także w pauzie.
9. Zmiana trybu na taki, w którym auto-pauza nie działa, **wznawia nagrywanie**.
   Bez tej reguły użytkownik, który przełączył się na ASCENT w trakcie auto-pauzy,
   zostałby w pauzie, z której nic by go nie wyciągnęło. Do potwierdzenia w #10.

## 8. Parametry strojeniowe

Wszystkie progi w **jednym** pliku `source/Config.mc`. Zero magicznych liczb w logice.

```
// Auto-pauza — TYLKO w trybie DESCENT
AUTOPAUSE_IN_ASCENT   = false   // podejście pauzujemy ręcznie (START/STOP)
AUTOPAUSE_IN_DESCENT  = true

PAUSE_SPEED_KMH       = 3.0     // poniżej tego → kandydat do pauzy
RESUME_SPEED_KMH      = 4.0     // powyżej tego → wznowienie (histereza)
PAUSE_DELAY_SEC       = 3       // jak długo poniżej progu, zanim pauza zadziała

// Autozapis po długiej pauzie, jak w natywnych aktywnościach
AUTOSAVE_AFTER_SEC     = 1800   // 30 minut w pauzie
AUTOSAVE_COUNTDOWN_SEC = 30     // tyle na anulowanie, z wibracją na 30/20/10
```

**Dlaczego auto-pauza jest wyłączona na podejściu:** marszowe tempo na fokach w stromym
terenie to realnie 2–3 km/h. Próg 3 km/h włączałby pauzę w trakcie normalnego podejścia.
Nie „napraw” tego, obniżając próg globalnie — progi zjazdowe są dobre i mają zostać.

**Auto-pauza w buildzie debug jest wyłączona.** `Config.autoPauseApplies()` ma dwa
warianty wybierane adnotacją przy kompilacji: `./tools/build.sh` wyłącza auto-pauzę,
`./tools/build.sh --release` włącza. Wymuszenie: `CIQ_AUTOPAUSE=on|off` w `.env.local`.
Skrypt zawsze wypisuje stan, żeby to nigdy nie było niespodzianką.

Adnotacje wyklucza się **wyłącznie przez plik jungle** (`base.excludeAnnotations`);
opcja `-x` jest przestarzała i niekompatybilna z `-f`. `build.sh` generuje w tym celu
`bin/autopause.jungle` i przekazuje `-f "monkey.jungle;bin/autopause.jungle"`.

Progi trafiają też do **tekstu na ekranie** (`poniżej 3.0 km/h przez 3 s`, `> 4.0 km/h`) —
komunikaty są składane z tych stałych, więc zmiana progu automatycznie aktualizuje to,
co widzi użytkownik. Nie wpisuj wartości progów do `strings.xml`.

## 9. Bateria — twarde reguły

Aplikacja ma przeżyć wielogodzinną wycieczkę.

**Największy pojedynczy lewar to konfiguracja GNSS, nie liczba odrysowań.** Ekran MIP świeci
cały czas niezależnie od nas; odbiornik multiband (GPS L1+L5) potrafi skrócić czas pracy
kilkukrotnie. Domyślnie używamy `Position.CONFIGURATION_SAT_IQ` (adaptacyjny, wspierany na fr255);
multiband wyłącznie jako świadomy wybór użytkownika, nigdy jako domyślny.

Poza tym:
- `WatchUi.requestUpdate()` **wyłącznie** gdy dane faktycznie się zmieniły albo raz na sekundę timera — nigdy w pętli.
- Zero **dających się wyciągnąć** alokacji w `onUpdate()`. Bufory, tablice, zasoby
  tekstowe i stringi składane wyłącznie ze stałych twórz raz, w `initialize()`.
  Formatowanie zmiennych wartości (`Fmt.duration`, `Fmt.km`) alokuje z definicji
  i jest w porządku — nie da się sformatować liczby bez utworzenia stringa.
- Ciężkie obliczenia (średnie, konwersje) rób w handlerze danych, nie w rysowaniu.
- Nie odpytuj `Activity.getActivityInfo()` wielokrotnie w jednym cyklu — pobierz raz, przekaż dalej.

---

## 10. Commity

Format:

```
#<numer-issue> | <krótki, treściwy opis w trybie rozkazującym>
```

Przykłady:

```
#12 | Dodaj maszynę stanów ASCENT/DESCENT z przełączaniem przyciskiem BACK
#12 | Zeruj max speed przy wejściu w segment DESCENT
Popraw literówkę w README
```

Zasady:
- Numer issue **na początku**, gdy commit odnosi się do issue. Bez issue — sam opis.
- Krótko, ale treściwie: co i po co, nie „fix”, nie „update”, nie „wip”.
- **Bez stopki `Co-Authored-By:`** i bez „Generated with…”. Żadnych znaczników agenta.
- Jeden commit = jedna spójna zmiana. Nie mieszaj refaktoru z nową funkcją.
- Commituj tylko na wyraźną prośbę użytkownika.

## 11. Issues

Issue tworzone przez agenta musi być **samowystarczalne** — czytelne bez kontekstu czatu.
Szablon:

```markdown
## Kontekst
Skąd to wynika (faza, obserwacja z symulatora).

## Zakres
Co konkretnie ma powstać. Lista plików, jeśli znana.

## Kryteria akceptacji
- [ ] weryfikowalny warunek 1
- [ ] weryfikowalny warunek 2
- [ ] `./tools/build.sh` przechodzi bez błędów i warningów

## Weryfikacja API
Symbole sprawdzone przez `tools/ciq-api.py` i ich status.

## Poza zakresem
Co świadomie zostaje na później.
```

**Zawsze nadawaj etykiety.** Zestaw etykiet repo:

| Etykieta | Znaczenie |
|---|---|
| `feature` | nowa funkcjonalność |
| `bug` | błąd |
| `refactor` | zmiana bez zmiany zachowania |
| `docs` | dokumentacja |
| `ui` | ekrany, layout, czytelność |
| `api-risk` | wymaga potwierdzenia dostępności API na FR255 |
| `battery` | wpływ na zużycie energii |
| `blocked` | czeka na decyzję użytkownika |

Minimum jedna etykieta per issue.

Tworzenie: `gh issue create --title "..." --body-file <plik> --label "feature,ui"`.

---

## 12. Roadmapa faz

Uwaga do kolejności: **sesja `ActivityRecording`
musi powstać w fazie 3**, bo `Activity.getActivityInfo()` zwraca `timerTime` i `elapsedDistance`
dopiero, gdy sesja trwa. Bez niej faza 3 nie ma z czego czytać danych.

| Faza | Zakres | Definition of Done |
|---|---|---|
| 1 | Minimalna Device App | uruchamia się w symulatorze fr255 |
| 2 | UI + przyciski | przełączanie ekranów, mapowanie BACK/START/UP/DOWN |
| 3 | **Session** + GPS + czas + dystans + prędkość | `Session.start()`, dane z `Activity.Info` rosną |
| 4 | Wysokość + przewyższenie | `altitude`, `totalAscent`, `totalDescent` z barometru |
| 5 | ASCENT / DESCENT | tryb przełączalny BACK, statystyki segmentu zerowane |
| 6 | Segmenty + pola FIT lapu | `addLap()` + `createField(:mesgType => MESG_TYPE_LAP)` z typem segmentu |
| 7 | Auto Pause (tylko DESCENT) | `Session.stop()`/`start()`, brak migotania na progu |
| 8 | Statystyki | rozdział total / ascent / descent |
| 9 | Konfiguracja GNSS + podsumowanie | SatIQ, ekran podsumowania po zapisie |
| 10 | Testy + bateria | pomiar zużycia w długiej sesji |

Po **każdej** fazie projekt się kompiluje i uruchamia w symulatorze.

### Faza 6 — dlaczego pola FIT

Sam `addLap()` da 8 okrążeń, ale ani Garmin Connect, ani Strava nie będą wiedzieć,
które z nich to podejścia. Typ segmentu zapisujemy jako pole lapu:
`Session.createField(..., :mesgType => FitContributor.MESG_TYPE_LAP)` — zweryfikowane,
dostępne na fr255 od API 1.3.0. Bez tego cała praca z segmentami zostaje w zegarku.

Aktywność zapisujemy jako `SPORT_CROSS_COUNTRY_SKIING` + `SUB_SPORT_BACKCOUNTRY`
(obie stałe zweryfikowane, `SUB_SPORT_BACKCOUNTRY` od API 4.1.6 ≤ 5.2.0).

---

## 13. Czego NIE robić

- ❌ Nie generuj całego projektu jednym strzałem. Praca jest iteracyjna, faza po fazie.
- ❌ Nie dodawaj funkcji spoza zakresu z README i `docs/` bez uzgodnienia (nawet „drobnych ułatwień”).
- ❌ Nie zakładaj dostępności API „bo jest na fēnix”.
- ❌ Nie licz sam tego, co liczy firmware (§4a).
- ❌ Nie wpisuj ścieżek bezwzględnych do plików śledzonych przez git (§15).
- ❌ Nie commituj klucza dewelopera ani `bin/`.
- ❌ Nie zostawiaj kodu, który się nie kompiluje.
- ❌ Nie dopisuj `Co-Authored-By` do commitów.

## 14. Kwestie otwarte — wymagają decyzji użytkownika

Agent, który natrafi na jedną z nich, **pyta**, nie decyduje sam.

1. ~~**Ekran utraty fixa GPS**~~ — zrobione. Do wiersza godziny doklejana jest
   przekreślona plakietka `GPS`, dystans szarzeje, jedna wibracja — przy jakości
   poniżej `QUALITY_POOR` w trakcie nagrywania (`docs/EKRANY.md`).
2. ~~**Prezentacja `SUB_SPORT_BACKCOUNTRY` w Garmin Connect**~~ — sprawdzone na realnym
   zapisie: Connect pokazuje właściwą ikonę narciarstwa backcountry.
3. ~~**Czy `Session.addLap()` działa na zatrzymanej sesji**~~ — sprawdzone: **nie**.
   Dlatego `changeMode()` wznawia sesję **przed** `addLap()` — inaczej granica segmentu
   nie trafiłaby do pliku FIT, mimo że licznik segmentów na ekranie by się zwiększył.
4. **Warianty `fr255s` / `fr255sm` (218 × 218)** — czy w ogóle je wspierać. Wymagałoby
   drugiego zestawu współrzędnych układu.

## 15. Prywatność repozytorium

Repo jest dziś prywatne, ale **projektujemy je tak, jakby jutro było publiczne**.

- W plikach śledzonych przez git **nie ma ścieżek bezwzględnych** ani nazwy użytkownika.
  Wszystko lokalne idzie do `.env.local` (ignorowanego), szablon w `.env.example`.
- Klucz dewelopera leży poza repo, wskazywany przez `CIQ_DEVELOPER_KEY`.
- Notatki specyficzne dla maszyny wpisuj do `AGENTS.local.md` — jest w `.gitignore`.
- Przed każdym commitem i **obowiązkowo przed upublicznieniem**:

```bash
./tools/check-privacy.sh
```

Skrypt skanuje pliki śledzone przez git pod kątem ścieżek `/Users/…`, `/home/…`,
nazwy użytkownika, materiału klucza prywatnego i tokenów. Można go podpiąć jako hook:

```bash
ln -s ../../tools/check-privacy.sh .git/hooks/pre-commit
```

Historia gita jest wieczna — łatwiej nie wpuścić ścieżki do commita, niż potem przepisywać historię.
