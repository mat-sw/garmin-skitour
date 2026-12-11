# Ski Tour — Garmin Connect IQ

A native **Connect IQ Device App** for Garmin watches with five buttons (currently
**Forerunner 255**), written in Monkey C, for recording ski touring trips.

One GPS activity, many alternating phases: **ASCENT** ⇄ **DESCENT**, switched by hand with
a single button, without stopping the recording. The activity is saved as a FIT file.

---

## What it does

- records the GPS track, time, distance, speed, altitude and elevation gain,
- switches ASCENT ⇄ DESCENT with one button — without ending the activity,
- every mode change creates a new **lap/segment**,
- statistics on three levels: whole activity / current ascent / current descent,
- **auto-pause** with hysteresis, active on descents only,
- several data screens, switched with the UP/DOWN buttons,
- saves the activity as a **FIT** file that Garmin Connect can read,
- interface language follows the watch language: Polish, and English for everything else.

## State model

```
IDLE ──START──► RECORDING        BACK switches ASCENT ⇄ DESCENT; the state does not change
                   │  ▲
  auto-pause       ▼  │  > 4 km/h
  (DESCENT only)   PAUSED

RECORDING / PAUSED ──START──► FINISHED (manual pause, menu: Resume / Save / Discard)
FINISHED ──Resume──► RECORDING
FINISHED ──Save────► SUMMARY ──► IDLE        (FIT file saved)
FINISHED ──Discard─► IDLE                    (after confirmation)
PAUSED / FINISHED ──30 min──► AUTOSAVE ──30 s──► FIT saved ──► SUMMARY
```

A mode change does **not** stop GPS, does **not** end the activity and does **not** reset
the whole-activity statistics.

## Screens

| # | Screen | Content |
|---|---|---|
| 1 | Basic | segment time, distance, speed, altitude, heart rate |
| 2 | Elevation | total ascent, total descent, current altitude |
| 3 | Heart rate | HR + zones from the user profile, shared by both modes |
| 4 | Trip status | activity time, calories, time until dark |

The clock and battery level are always shown at the top of **every** screen.
The content of screens 1 and 2 differs between ascent and descent mode.

## Device support

The app is developed for watches that meet **both** conditions:

- **five buttons** (LIGHT, UP, DOWN, START, BACK) — the whole UI is UP/DOWN, START and
  BACK; the touchscreen, where a watch has one, is ignored,
- **Connect IQ API 5.2** or newer (`minApiLevel` in `manifest.xml`) — the app uses only
  symbols available at that level, see [API verification](#api-verification).

Support map (compiled from the device profiles in SDK 9.2; screen, API level and keys
come from the SDK):

| Stage | Meaning |
|---|---|
| **Supported** | listed in `manifest.xml`, shipped, verified on a physical watch |
| **Simulator-checked** | 260 × 260 like the FR255, all screens checked in the simulator — **to do: test on a physical watch**, then add to `manifest.xml` |
| **1** | 260 × 260 screen like the FR255 — add the product to the manifest and check |
| **2** | MIP watches with a different screen size — need a layout scaling layer |
| **3** | AMOLED watches (360–466 px) — scaling plus an AMOLED review |

### Supported

| Watch | `id` | Screen | API |
|---|---|---|---|
| Forerunner 255 | `fr255` | 260 × 260, MIP | 5.2 |

The screen layout is computed for a 260 × 260 grid ([`docs/EKRANY.md`](docs/EKRANY.md)).
The FR255 is the only watch verified on a physical watch.

### Simulator-checked — physical test still to do

| Watch | `id` | Screen | API | Status |
|---|---|---|---|---|
| Forerunner 955 / Solar | `fr955` | 260 × 260, MIP | 5.2 | simulator: all screens in both modes, manual pause, save and summary — identical to the FR255 |
| fēnix 7 / quatix 7 | `fenix7` | 260 × 260, MIP | 5.2 | the same checks in the simulator; the touchscreen is ignored and was not exercised |
| Forerunner 255 Music | `fr255m` | 260 × 260, MIP | 5.2 | same screen as the FR255; not checked separately |

These are **not** in `manifest.xml` yet, so the store package does not list them. To add one
after a test on a real watch, add its `id` to `<iq:products>`.

### Stage 1 — 260 × 260 MIP screen

| Watch | `id` | API |
|---|---|---|
| fēnix 7 Pro (also Solar, no Wi-Fi) | `fenix7pro`, `fenix7pronowifi` | 5.2 |
| fēnix 8 Solar 47 mm | `fenix8solar47mm` | 6.0 |
| fēnix 9 Pro Solar 47 mm | `fenix9prosolar47mm` | 6.0 |

### Stage 2 — other MIP screen sizes

| Screen | Watches (`id`) | API |
|---|---|---|
| 218 × 218 | Forerunner 255S and 255S Music (`fr255s`, `fr255sm`) | 5.2 |
| 240 × 240 | fēnix 7S and 7S Pro (`fenix7s`, `fenix7spro`) | 5.2 |
| 280 × 280 | fēnix 7X / tactix 7 / Enduro 2, 7X Pro and Solar no Wi-Fi (`fenix7x`, `fenix7xpro`, `fenix7xpronowifi`) | 5.2 |
| 280 × 280 | Enduro 3 (`enduro3`), fēnix 8 Solar 51 mm (`fenix8solar51mm`), fēnix 9 Pro Solar 51 mm (`fenix9prosolar51mm`) | 6.0 |

### Stage 3 — AMOLED

| Screen | Watches (`id`) | API |
|---|---|---|
| 360 × 360 | Forerunner 265S (`fr265s`) | 5.2 |
| 390 × 390 | Forerunner 165 / 165 Music (`fr165`, `fr165m`), epix Pro (Gen 2) 42 mm (`epix2pro42mm`), MARQ (Gen 2) (`marq2`, `marq2aviator`) | 5.2 |
| 390 × 390 | Forerunner 70 / 170 / 170 Music / 570 42 mm (`fr70`, `fr170`, `fr170m`, `fr57042mm`), Instinct 3 AMOLED 45 mm and Instinct Crossover AMOLED (`instinct3amoled45mm`, `instinctcrossoveramoled`) | 6.0 |
| 416 × 416 | Forerunner 265 (`fr265`), epix (Gen 2) and epix Pro (Gen 2) 47 mm (`epix2`, `epix2pro47mm`), D2 Mach 1 (`d2mach1`) | 5.2 |
| 416 × 416 | fēnix 8 43 mm, fēnix 9 43 mm, fēnix 9 Pro 43 mm, fēnix E, Instinct 3 AMOLED 50 mm (`fenix843mm`, `fenix943mm`, `fenix9pro43mm`, `fenixe`, `instinct3amoled50mm`) | 6.0 |
| 454 × 454 | Forerunner 965 (`fr965`), D2 Mach 2 (`d2mach2`), epix Pro (Gen 2) 51 mm (`epix2pro51mm`) | 5.2 |
| 454 × 454 | Forerunner 570 47 mm / 970 (`fr57047mm`, `fr970`), D2 Mach 2 Pro (`d2mach2pro`), fēnix 8 / 8 Pro 47–51 mm (`fenix847mm`, `fenix8pro47mm`), fēnix 9 47 mm and 9 Pro 47 mm (`fenix947mm`, `fenix9pro47mm`) | 6.0 |
| 466 × 466 | fēnix 9 Pro 51 mm (`fenix9pro51mm`) | 6.0 |

Devices with **API 6.0** compile with `minApiLevel = 5.2.0` (it is a lower bound), but need
separate verification.

### Out of scope

| Group | Reason |
|---|---|
| Venu 3 / 3S / 4, vívoactive 5 / 6, Venu X1 | only 2 buttons and touch-driven — a different control model |
| Edge, GPSMAP, Oregon, Montana | cycling and handheld devices, rectangular screens, different handling |
| Instinct 3 Solar, Instinct E (MIP, 1-bit) | monochrome screen in an octagon and a 128 KB app memory limit |
| Forerunner 245 / 645 / 745 / 945, fēnix 5 / 6, Enduro 1 and others below API 5.2 | the app assumes API 5.2; lowering the bar would need every used symbol re-verified |

Adding a device means adding its `id` to `<iq:products>` in `manifest.xml`; further screen
sizes additionally require scaling the layout.

---

## Development

Contributing guide: [`CONTRIBUTING.md`](CONTRIBUTING.md). Conventions and the working
contract (also for AI agents): [`AGENTS.md`](AGENTS.md). Screen layout:
[`docs/EKRANY.md`](docs/EKRANY.md). Test scenarios: [`docs/TESTY.md`](docs/TESTY.md).

### Requirements

- **Connect IQ SDK 9.2.0+** (SDK Manager) with the profiles of the target devices
  downloaded (to start with, `fr255`),
- a developer key — generated in the SDK Manager and kept **outside the repository**,
- Visual Studio Code with the **Monkey C** extension (optional, but convenient),
- Python 3 (for `tools/ciq-api.py`) and Bash (for the scripts in `tools/`).

### Configuration

The repository contains no absolute paths. After cloning:

```bash
cp .env.example .env.local
# fill in CIQ_DEVELOPER_KEY (path to the .der key)
```

`.env.local` is in `.gitignore` and never ends up in the repository.

### Building and the simulator

```bash
./tools/build.sh              # debug build (-w -l 2)
./tools/build.sh --release    # release build
./tools/package.sh              # .iq package for the Connect IQ store (all products)
./tools/sim.sh                # simulator + deploy the app
```

When something does not work, run with `CIQ_VERBOSE=1` to see which SDK path, device and
key the scripts see:

```bash
CIQ_VERBOSE=1 ./tools/sim.sh
```

An empty `CIQ_SDK_HOME` in `.env.local` is **correct** — it means auto-detection from
`current-sdk.cfg`. Set it only when you have several SDK versions.

After deploying the app, `sim.sh` may stay **attached** to the simulator and stream the
`System.println` output — then it does not exit on its own. That is not a hang; stop it with
`Ctrl+C` when you are done.

**Do not kill `monkeydo` from outside** (`pkill`, `kill`). SIGTERM sent to that process also
stops the app in the simulator — the screen freezes and the buttons stop responding. Running
`./tools/sim.sh` again replaces the app by itself.

Useful in the simulator: *Simulation → Activity Data* (feeding speed/altitude) and
*Simulation → GPS* (forcing a fix).

### API verification

Connect IQ differs between watch models. Before using any Toybox symbol, check it in the
local SDK documentation:

```bash
python3 tools/ciq-api.py Session.addLap
python3 tools/ciq-api.py ambientPressure
python3 tools/ciq-api.py --list Toybox/ActivityRecording
```

The script reports the API version (`since`) and whether the Forerunner 255 is on the
*Supported Devices* list. `MISSING` means the API simply does not exist.

---

## Support the project

The app is free and every feature stays free. If you find it useful and want to support its
development, use the **Sponsor** button of this repository or go to
[github.com/sponsors/mat-sw](https://github.com/sponsors/mat-sw). Never required.

## License

[MIT](LICENSE) © Mateusz Świercz. Garmin, Forerunner, fēnix and Connect IQ are trademarks
of Garmin Ltd.; this project is not affiliated with or endorsed by Garmin.
