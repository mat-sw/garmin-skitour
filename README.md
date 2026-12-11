# Ski Tour — Garmin Connect IQ

Natywna aplikacja **Connect IQ Device App** dla zegarków Garmin z pięcioma przyciskami
(na start **Forerunner 255**), napisana w Monkey C, do rejestrowania wycieczek ski-tourowych.

Jedna aktywność GPS, wiele naprzemiennych faz: **ASCENT** (podejście) ⇄ **DESCENT** (zjazd),
przełączanych ręcznie przyciskiem, bez zatrzymywania nagrywania. Zapis do pliku FIT.

---

## Co robi

- rejestruje trasę GPS, czas, dystans, prędkość, wysokość i przewyższenie,
- pozwala przełączyć ASCENT ⇄ DESCENT jednym przyciskiem — bez kończenia aktywności,
- każda zmiana trybu tworzy nowy **lap/segment**,
- statystyki liczone na trzech poziomach: cała aktywność / bieżące podejście / bieżący zjazd,
- **auto-pauza** z histerezą, aktywna wyłącznie na zjazdach,
- kilka ekranów danych przełączanych przyciskami UP/DOWN,
- zapis aktywności jako plik **FIT** czytelny dla Garmin Connect,
- język interfejsu według języka zegarka: polski, a przy każdym innym angielski.

## Model stanów

```
IDLE ──START──► RECORDING        tryb ASCENT ⇄ DESCENT zmienia BACK i nie zmienia stanu
                   │  ▲
  auto-pauza       ▼  │  > 4 km/h
  (tylko DESCENT)  PAUSED

RECORDING / PAUSED ──START──► FINISHED (pauza ręczna, menu: Wznów / Zapisz / Odrzuć)
FINISHED ──Wznów──► RECORDING
FINISHED ──Zapisz──► SUMMARY ──► IDLE        (plik FIT zapisany)
FINISHED ──Odrzuć──► IDLE                    (po potwierdzeniu)
PAUSED / FINISHED ──30 min──► AUTOSAVE ──30 s──► zapis FIT ──► SUMMARY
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

## Obsługiwane urządzenia

Aplikacja jest rozwijana pod zegarki, które spełniają **oba** warunki:

- **pięć przycisków** (LIGHT, UP, DOWN, START, BACK) — całe sterowanie to UP/DOWN, START
  i BACK, bez dotyku; dotyk, jeśli zegarek go ma, jest ignorowany,
- **Connect IQ API 5.2** lub nowsze (`minApiLevel` w `manifest.xml`) — aplikacja używa tylko
  symboli z tego poziomu, patrz [Weryfikacja API](#weryfikacja-api).

Stan wsparcia (zestawienie z profili urządzeń w SDK 9.2; ekran, API i klawisze podaje SDK):

| Etap | Znaczenie |
|---|---|
| **Wspierane** | w `manifest.xml`, układ ekranów dopasowany i sprawdzony |
| **1** | ekran 260 × 260 jak w FR255 — wystarczy dopisać produkt w manifeście i sprawdzić |
| **2** | zegarki z ekranem MIP o innej rozmiarówce — wymagają warstwy skalowania układu |
| **3** | zegarki z ekranem AMOLED (360–466 px) — skalowanie plus przegląd pod AMOLED |

### Wspierane

| Zegarek | `id` | Ekran | API |
|---|---|---|---|
| Forerunner 255 | `fr255` | 260 × 260, MIP | 5.2 |
| Forerunner 255 Music | `fr255m` | 260 × 260, MIP | 5.2 |

Układ ekranów jest policzony pod siatkę 260 × 260 ([`docs/EKRANY.md`](docs/EKRANY.md)).
Zweryfikowany na fizycznym zegarku jest FR255; pozostałe urządzenia z tej tabeli i z kolejnych
sprawdzamy dotąd tylko w symulatorze.

### Etap 1 — ekran 260 × 260 MIP

| Zegarek | `id` | API |
|---|---|---|
| Forerunner 955 / Solar | `fr955` | 5.2 |
| fēnix 7 / quatix 7 | `fenix7` | 5.2 |
| fēnix 7 Pro (także Solar bez Wi-Fi) | `fenix7pro`, `fenix7pronowifi` | 5.2 |
| fēnix 8 Solar 47 mm | `fenix8solar47mm` | 6.0 |
| fēnix 9 Pro Solar 47 mm | `fenix9prosolar47mm` | 6.0 |

### Etap 2 — inne rozmiary ekranu MIP

| Ekran | Zegarki (`id`) | API |
|---|---|---|
| 218 × 218 | Forerunner 255S i 255S Music (`fr255s`, `fr255sm`) | 5.2 |
| 240 × 240 | fēnix 7S i 7S Pro (`fenix7s`, `fenix7spro`) | 5.2 |
| 280 × 280 | fēnix 7X / tactix 7 / Enduro 2 oraz 7X Pro i Solar bez Wi-Fi (`fenix7x`, `fenix7xpro`, `fenix7xpronowifi`) | 5.2 |
| 280 × 280 | Enduro 3 (`enduro3`), fēnix 8 Solar 51 mm (`fenix8solar51mm`), fēnix 9 Pro Solar 51 mm (`fenix9prosolar51mm`) | 6.0 |

### Etap 3 — AMOLED

| Ekran | Zegarki (`id`) | API |
|---|---|---|
| 360 × 360 | Forerunner 265S (`fr265s`) | 5.2 |
| 390 × 390 | Forerunner 165 / 165 Music (`fr165`, `fr165m`), epix Pro (Gen 2) 42 mm (`epix2pro42mm`), MARQ (Gen 2) (`marq2`, `marq2aviator`) | 5.2 |
| 390 × 390 | Forerunner 70 / 170 / 170 Music / 570 42 mm (`fr70`, `fr170`, `fr170m`, `fr57042mm`), Instinct 3 AMOLED 45 mm i Instinct Crossover AMOLED (`instinct3amoled45mm`, `instinctcrossoveramoled`) | 6.0 |
| 416 × 416 | Forerunner 265 (`fr265`), epix (Gen 2) i epix Pro (Gen 2) 47 mm (`epix2`, `epix2pro47mm`), D2 Mach 1 (`d2mach1`) | 5.2 |
| 416 × 416 | fēnix 8 43 mm, fēnix 9 43 mm, fēnix 9 Pro 43 mm, fēnix E, Instinct 3 AMOLED 50 mm (`fenix843mm`, `fenix943mm`, `fenix9pro43mm`, `fenixe`, `instinct3amoled50mm`) | 6.0 |
| 454 × 454 | Forerunner 965 (`fr965`), D2 Mach 2 (`d2mach2`), epix Pro (Gen 2) 51 mm (`epix2pro51mm`) | 5.2 |
| 454 × 454 | Forerunner 570 47 mm / 970 (`fr57047mm`, `fr970`), D2 Mach 2 Pro (`d2mach2pro`), fēnix 8 / 8 Pro 47–51 mm (`fenix847mm`, `fenix8pro47mm`), fēnix 9 47 mm i 9 Pro 47 mm (`fenix947mm`, `fenix9pro47mm`) | 6.0 |
| 466 × 466 | fēnix 9 Pro 51 mm (`fenix9pro51mm`) | 6.0 |

Urządzenia z **API 6.0** kompilują się przy `minApiLevel = 5.2.0` (to dolny próg), ale
wymagają osobnej weryfikacji.

### Poza zakresem

| Grupa | Powód |
|---|---|
| Venu 3 / 3S / 4, vívoactive 5 / 6, Venu X1 | tylko 2 przyciski i obsługa dotykiem — inny model sterowania |
| Edge, GPSMAP, Oregon, Montana | urządzenia rowerowe i turystyczne, prostokątne ekrany, inna obsługa |
| Instinct 3 Solar, Instinct E (MIP, 1 bit) | ekran monochromatyczny w ośmiokącie i limit pamięci aplikacji 128 KB |
| Forerunner 245 / 645 / 745 / 945, fēnix 5 / 6, Enduro 1 i inne z API poniżej 5.2 | aplikacja zakłada API 5.2; obniżenie progu wymagałoby ponownej weryfikacji każdego użytego symbolu |

Dodanie urządzenia to dopisanie jego `id` w `<iq:products>` w `manifest.xml`; kolejne
rozmiarówki ekranu wymagają dodatkowo przeskalowania układu.

---

## Development

Instrukcje dla agentów i konwencje: [`AGENTS.md`](AGENTS.md). Układ ekranów:
[`docs/EKRANY.md`](docs/EKRANY.md). Scenariusze testowe: [`docs/TESTY.md`](docs/TESTY.md).

### Wymagania

- **Connect IQ SDK 9.2.0+** (SDK Manager) z pobranymi profilami docelowych urządzeń (na start `fr255`),
- klucz dewelopera — wygenerowany w SDK Managerze, trzymany **poza repozytorium**,
- Visual Studio Code + rozszerzenie **Monkey C** (opcjonalnie, ale wygodnie),
- Python 3 (dla `tools/ciq-api.py`), Bash (dla skryptów w `tools/`).

### Konfiguracja

Repozytorium nie zawiera żadnych ścieżek bezwzględnych. Po sklonowaniu:

```bash
cp .env.example .env.local
# uzupełnij CIQ_DEVELOPER_KEY (ścieżka do klucza .der)
```

`.env.local` jest w `.gitignore` i nigdy nie trafia do repozytorium.

### Budowanie i symulator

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

### Weryfikacja API

Connect IQ różni się między modelami zegarków. Zanim użyjesz dowolnego symbolu Toybox,
sprawdź go w lokalnej dokumentacji SDK:

```bash
python3 tools/ciq-api.py Session.addLap
python3 tools/ciq-api.py ambientPressure
python3 tools/ciq-api.py --list Toybox/ActivityRecording
```

Skrypt raportuje wersję API (`since`) i to, czy Forerunner 255 znajduje się na liście
*Supported Devices*. `BRAK` oznacza, że takiego API po prostu nie ma.
