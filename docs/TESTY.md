# Testy i pomiary

Dokument fazy 10 (`AGENTS.md` §12). Wypełniany w miarę wykonywania scenariuszy —
**pusty wynik znaczy „nie sprawdzono”, nie „działa”.**

---

## 1. Co zmierzono automatycznie

Wyniki `monkeyc --build-stats 0` dla `fr255`, SDK 9.2.0:

| Metryka | Debug | Release | Limit fr255 |
|---|---|---|---|
| Data (foreground) | 4 587 B | 4 587 B | — |
| Code (foreground) | 17 171 B | 16 997 B | — |
| Extended code | 0 B (0 stron) | 0 B | — |
| Rozmiar `.prg` | 147 676 B | 29 100 B | — |
| **Suma code + data** | **21 758 B** | **21 584 B** | **524 288 B** |

Zajęte **4,1 %** limitu pamięci Device App. Margines: **95,9 %**.

Kryterium z opisu #10 („margines ≥ 20 %”) jest spełnione z ogromnym zapasem.
Różnica między `.prg` debug a release to wyłącznie informacje debugowania — nie
zajmują pamięci na urządzeniu.

> Uwaga: `--build-stats` mierzy **statyczne** zajęcie kodu i danych. Nie obejmuje
> sterty rosnącej w trakcie działania. Szczytowe zużycie trzeba odczytać
> z profilera pamięci symulatora — patrz sekcja 4.

## 2. Audyt częstotliwości odświeżania

| Reguła (`AGENTS.md` §9) | Stan |
|---|---|
| `Activity.getActivityInfo()` raz na cykl | ✅ jedyne wywołanie: `StatsManager.update()` |
| `requestUpdate()` nie częściej niż 1 Hz w tle | ✅ jedno wywołanie w `ActivityManager.onTick()` |
| `requestUpdate()` poza timerem | ✅ tylko w reakcji na przycisk i na zdarzenie pozycji |
| Brak alokacji dających się wyciągnąć z `onUpdate()` | ✅ patrz niżej |

Wyciągnięte do `initialize()`: kolory i nazwy stref tętna, `Timer` komunikatów,
wszystkie zasoby tekstowe oraz trzy teksty składane wyłącznie ze stałych
(`_pauseReason`, `_resumeCondition`, `_segmentWord`).

Pozostałe składanie stringów w `onUpdate()` dotyczy **wartości zmiennych**
(`Fmt.duration`, `Fmt.km`) i jest nieuniknione — formatowanie liczby zawsze
alokuje. Reguła „zero alokacji” z §9 dotyczy tego, co da się wyciągnąć.

## 3. Scenariusze testowe

Wykonać w symulatorze `fr255`. Kolumna „Wynik” zostaje pusta do czasu wykonania.

| # | Scenariusz | Oczekiwane | Wynik |
|---|---|---|---|
| 1 | Aktywność 4 h, 8 zmian trybu | brak crashu, czas i dystans ciągłe, 9 okrążeń w FIT | |
| 2 | Start bez fixa GPS, `START MIMO TO` | aplikacja startuje, dane pojawiają się po fixie | |
| 3 | Utrata fixa w trakcie | brak crashu, pola `--`, nagrywanie trwa | |
| 4 | Oscylacja 3,4–3,6 km/h przez 5 min w DESCENT | stan nie migocze | |
| 5 | `Odrzuć` po 2 h nagrywania | brak pliku FIT, powrót do `IDLE` | |
| 6 | Zmiana trybu w stanie `PAUSED` | wznowienie nagrywania (niezmiennik 9) | |
| 7 | Wszystkie 4 ekrany w obu trybach | żaden tekst nie ucięty przez okrąg | |
| 8 | Tętno niedostępne (brak paska) | ekran tętna bez podświetlonej strefy, wartości `--` | |
| 9 | Zapis i przejście przez 4 strony podsumowania | wartości **zostają**, nie gasną po sekundzie | |

Scenariusze 4 i 6 wymagają buildu z włączoną auto-pauzą:

```bash
CIQ_AUTOPAUSE=on ./tools/build.sh && ./tools/sim.sh
```

### Jak sterować prędkością i wysokością w symulatorze

W trybie **Data Simulation** symulator generuje własny strumień danych i **nie da się
wpisać konkretnej prędkości** — panel „Activity Data” ma tylko sterowanie timerem
i suwak przewijania. Żeby przetestować progi auto-pauzy, trzeba podać plik:

1. `python3 tools/make-test-track.py` — generuje `bin/test-track.gpx`
   i wypisuje harmonogram scenariusza.
2. W symulatorze: okno **Activity Data** → `Data Source` przełącz z `Data Simulation`
   na **`Data Playback`**.
3. **`Load File`** → wskaż `bin/test-track.gpx`.
4. Odtwarzaj i wykonuj akcje z harmonogramu.

Trasa ma 30 minut i przechodzi przez wszystkie progi:

| Czas | Prędkość | Co sprawdza |
|---|---|---|
| 00:00 | 3,0 km/h | podejście, tempo marszowe |
| 05:00 | 0 km/h | **auto-pauza nie może zadziałać na podejściu** |
| 12:00 | 30 km/h | zjazd |
| 17:00 | 3,5 km/h | **histereza — stan nie może migotać** |
| 20:00 | 1,0 km/h | auto-pauza po 3 s |
| 22:00 | 25 km/h | natychmiastowe wznowienie |
| 25:00 | 3,0 km/h | drugie podejście |

Zmiany trybu (BACK) wykonuje człowiek — plik podaje tylko prędkość i wysokość.

> Format pliku wywnioskowany z filtra okna dialogowego symulatora
> (`FIT and GPX files (*.fit;*.gpx)`). Jeśli `Data Playback` nie zasili
> `Activity.Info.currentSpeed`, alternatywą jest nagranie własnej aktywności
> na zegarku i odtworzenie jej pliku FIT.

### Scenariusz 6 — rozstrzygnięcie

Zachowanie **zostało zdefiniowane** przy implementacji #7, bo brak definicji dawał
pułapkę: użytkownik w auto-pauzie na zjeździe, który przełączy się na ASCENT,
zostawał w pauzie, z której nic by go nie wyciągnęło — auto-pauza na podejściu
nie obowiązuje, więc nie miała już czego wznowić.

Reguła: **przejście na tryb bez auto-pauzy wznawia nagrywanie.**
Zapisana jako niezmiennik 9 w `AGENTS.md` §7. Do potwierdzenia w tym scenariuszu.

## 4. Pomiar pamięci w symulatorze

Do wykonania ręcznie: profiler pamięci symulatora w trakcie długiej aktywności.

| Pomiar | Wynik |
|---|---|
| Szczytowe zużycie pamięci | |
| Margines do 524 288 B | |
| Czy rośnie w czasie (wyciek) | |

Wzrost zużycia w czasie byłby poważniejszy niż sama wartość szczytowa — oznaczałby
wyciek, który po kilku godzinach wywróci aplikację w terenie.

## 4a. Awarie zaobserwowane na fizycznym zegarku

| Data | Objaw | Przyczyna | Naprawione |
|---|---|---|---|
| 2026-08-29 | „IQ!” z czerwonym wykrzyknikiem przy starcie aplikacji | `Position.enableLocationEvents()` z `:configuration => CONFIGURATION_SAT_IQ` rzucał wyjątek w konstruktorze `ActivityManager` | tak — łańcuch awaryjny w `startPositioning()` |
| 2026-08-29 | utrata fixa w trakcie nagrywania nie zapalała paska ostrzegawczego | jakość fixa czytana wyłącznie ze zdarzeń `Position`, które po utracie sygnału przestają przychodzić — wartość zamrażała się na ostatnim dobrym odczycie | tak — źródłem jest `Activity.Info.currentLocationAccuracy`, odświeżana przez firmware co cykl |

Log z zegarka: `GARMIN/APPS/LOGS/CIQ_LOG.YML`. Zawiera surowe adresy, bo build
`--release` nie ma symboli. Zamiana adresu na linię kodu:

```bash
./tools/build.sh --release          # odtwórz dokładnie ten build
# potem odszukaj pc w bin/SkiTour.prg.debug.xml
```

Wpisy w `debug.xml` mają postać `<entry pc="…" filename="…" lineNum="…" symbol="…"/>`;
szukamy wpisu o największym `pc` **nie większym** niż adres z logu.

## 5. Weryfikacja pliku FIT

Do wykonania: otworzyć zapisany plik w `fit-graph.jar` z katalogu `bin/` SDK
albo zaimportować do Garmin Connect.

| Sprawdzenie | Wynik |
|---|---|
| Liczba okrążeń = liczba segmentów | |
| `segment_type` przeplata się 1, 2, 1, 2 | |
| Czas sesji nie zawiera czasu auto-pauzy | |
| Aktywność rozpoznana jako narciarstwo backcountry | |

Najważniejsze jest drugie sprawdzenie: kolejność `setData()` względem `addLap()`
została zaimplementowana wg założenia, którego dokumentacja nie potwierdza (#6).
Jeśli `segment_type` okaże się przesunięty o jedno okrążenie, poprawka to
przeniesienie `writeSegmentFields()` przed `closeLap()`.

## 6. Bateria

Symulator nie odda realnego poboru. To, co mierzalne, zostało zmierzone w sekcji 2.

Realny pomiar wymaga wielogodzinnej aktywności na zegarku i jest osobnym zadaniem:
**#11 — Pomiar zużycia baterii na fizycznym zegarku**.

| Pomiar | Wynik |
|---|---|
| Bateria na starcie / na końcu | |
| Czas trwania | |
| Zużycie na godzinę | |
| To samo dla aktywności natywnej | |
| Temperatura otoczenia | |

Największy lewar jest już wybrany: `Position.CONFIGURATION_SAT_IQ` zamiast multibandu
(#9). Dalsze optymalizacje mają sens dopiero po pomiarze w terenie — bez liczby
optymalizowałoby się to, co łatwo zauważyć, zamiast tego, co kosztuje.
