# Ski Tour — Garmin Connect IQ

Natywna aplikacja **Connect IQ Device App** dla **Garmin Forerunner 255**, napisana w Monkey C,
do rejestrowania wycieczek ski-tourowych.

Jedna aktywność GPS, wiele naprzemiennych faz: **ASCENT** (podejście) ⇄ **DESCENT** (zjazd),
przełączanych ręcznie przyciskiem, bez zatrzymywania nagrywania. Zapis do pliku FIT.

> Status: **w budowie**. Aktualna faza: przygotowanie repozytorium (przed PHASE 1).

---

## Co robi

- rejestruje trasę GPS, czas, dystans, prędkość, wysokość i przewyższenie,
- pozwala przełączyć ASCENT ⇄ DESCENT jednym przyciskiem — bez kończenia aktywności,
- każda zmiana trybu tworzy nowy **lap/segment**,
- statystyki liczone na trzech poziomach: cała aktywność / bieżące podejście / bieżący zjazd,
- **auto-pauza** z histerezą, aktywna wyłącznie na zjazdach,
- kilka ekranów danych przełączanych przyciskami UP/DOWN,
- zapis aktywności jako plik **FIT** czytelny dla Garmin Connect.

Pełne wymagania: [`Ski_Tour-Cel_projektu.md`](Ski_Tour-Cel_projektu.md).

## Model stanów

```
IDLE ──START──► STARTING ──GPS fix──► RECORDING_ASCENT ◄──LAP──► RECORDING_DESCENT
                                              │                          │
                                              └────── PAUSED (auto) ─────┘
                                                          │
                                              STOP ──► FINISHED ──► zapis FIT
```

Zmiana trybu **nie** zatrzymuje GPS, **nie** kończy aktywności i **nie** zeruje statystyk całości.

## Ekrany

| # | Ekran | Zawartość |
|---|---|---|
| 1 | Podstawowy | czas segmentu, dystans, prędkość, wysokość, tętno |
| 2 | Przewyższenie | suma podejść, suma zjazdów, aktualna wysokość |
| 3 | Tętno | HR + strefy z profilu, wspólny dla obu trybów |
| 4 | Stan wyprawy | czas aktywności, kalorie, czas do zmroku |

Godzina i poziom baterii są na stałym pasku u góry **każdego** ekranu.
Zawartość ekranów 1 i 2 różni się między trybem podejścia a zjazdu.

## Urządzenie docelowe

| | |
|---|---|
| Model | Forerunner 255 (`fr255`, `fr255m`, `fr255s`, `fr255sm`) |
| Connect IQ | API level **5.2.0** |
| Ekran | 260 × 260 px, okrągły, MIP, 64 kolory |
| Sterowanie | wyłącznie przyciski fizyczne (brak dotyku) |
| Czujniki | barometr, GNSS wielosystemowy, optyczny HR |

Aplikacja korzysta **wyłącznie** z API dostępnych na FR255 — patrz [Weryfikacja API](#weryfikacja-api).

---

## Wymagania

- **Connect IQ SDK 9.2.0+** (SDK Manager) z pobranym profilem urządzenia `fr255`,
- klucz dewelopera — wygenerowany w SDK Managerze, trzymany **poza repozytorium**,
- Visual Studio Code + rozszerzenie **Monkey C** (opcjonalnie, ale wygodnie),
- Python 3 (dla `tools/ciq-api.py`), Bash (dla skryptów w `tools/`).

## Konfiguracja

Repozytorium nie zawiera żadnych ścieżek bezwzględnych. Po sklonowaniu:

```bash
cp .env.example .env.local
# uzupełnij CIQ_DEVELOPER_KEY (ścieżka do klucza .der)
```

`.env.local` jest w `.gitignore` i nigdy nie trafia do repozytorium.

## Budowanie i symulator

```bash
./tools/build.sh              # kompilacja debug (-w -l 2)
./tools/build.sh --release    # wersja do publikacji
./tools/sim.sh                # symulator + wgranie aplikacji
```

Gdy coś nie działa, uruchom z `CIQ_VERBOSE=1`, żeby zobaczyć, jaką ścieżkę SDK,
urządzenie i klucz widzą skrypty:

```bash
CIQ_VERBOSE=1 ./tools/sim.sh
```

Pusta wartość `CIQ_SDK_HOME` w `.env.local` jest **poprawna** — oznacza autodetekcję
z `current-sdk.cfg`. Wpisuj ją tylko, gdy masz kilka wersji SDK.

`sim.sh` po wgraniu aplikacji bywa **podpięty** do symulatora i strumieniuje wyjście
`System.println` — wtedy nie kończy się sam. To nie jest zawieszenie; przerwij `Ctrl+C`,
gdy skończysz.

**Nie zabijaj `monkeydo` z zewnątrz** (`pkill`, `kill`). SIGTERM dla tego procesu
zatrzymuje także aplikację w symulatorze — ekran zostaje zamrożony i przyciski
przestają reagować. Ponowne `./tools/sim.sh` podmienia aplikację samo.

W symulatorze przydatne: *Simulation → Activity Data* (podanie prędkości/wysokości)
oraz *Simulation → GPS* (wymuszenie fixa).

## Weryfikacja API

Connect IQ różni się między modelami zegarków. Zanim użyjesz dowolnego symbolu Toybox,
sprawdź go w lokalnej dokumentacji SDK:

```bash
python3 tools/ciq-api.py Session.addLap
python3 tools/ciq-api.py ambientPressure
python3 tools/ciq-api.py --list Toybox/ActivityRecording
```

Skrypt raportuje wersję API (`since`) i to, czy Forerunner 255 znajduje się na liście
*Supported Devices*. `BRAK` oznacza, że takiego API po prostu nie ma.

---

## Struktura repozytorium

```
AGENTS.md                  instrukcje dla agentów AI (kontrakt pracy)
CLAUDE.md                  wskaźnik na AGENTS.md
Ski_Tour-Cel_projektu.md   specyfikacja produktowa — źródło prawdy
docs/EKRANY.md             układ ekranów, mapa przycisków, graf przejść
docs/TESTY.md              scenariusze testowe, pomiary pamięci i baterii
source/                    kod Monkey C
resources/                 layouty, stringi, fonty
tools/build.sh sim.sh      kompilacja i uruchomienie w symulatorze
tools/ciq-api.py           weryfikator dostępności API na fr255
tools/make-test-track.py   generator trasy GPX do testów w symulatorze
tools/check-privacy.sh     kontrola przed upublicznieniem repozytorium
.env.example               szablon konfiguracji lokalnej
```

## Konwencje

**Commity:** `#<numer-issue> | <opis>` — np. `#12 | Dodaj przełączanie ASCENT/DESCENT`.
Bez numeru, jeśli commit nie dotyczy issue. Bez stopek generatorów.

**Issues:** samowystarczalne (kontekst + zakres + kryteria akceptacji), zawsze z etykietami —
minimum jedna `phase-*` i jedna typu.

Szczegóły: [`AGENTS.md`](AGENTS.md).

## Plan prac

Fazy 1–10: minimalna aplikacja → UI i przyciski → **sesja + GPS + dystans** → wysokość →
ASCENT/DESCENT → segmenty i pola FIT → auto-pauza → statystyki → GNSS i podsumowanie →
testy i bateria. Po każdej fazie projekt się kompiluje.

Sesja `ActivityRecording` powstaje już w fazie 3 (a nie 9, jak w pierwotnej specyfikacji),
bo `Activity.getActivityInfo()` zwraca dane dopiero w trakcie trwającej sesji.
Szczegóły i Definition of Done: [`AGENTS.md`](AGENTS.md) §12.
