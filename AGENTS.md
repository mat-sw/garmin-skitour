# AGENTS.md — instructions for AI agents

This file is the working contract for every agent (Claude Code, Opencode, Copilot, Cursor)
operating in this repo. Read it in full **before** making your first code change.

The product scope is described in [`README.md`](README.md), the screen layout in [`docs/EKRANY.md`](docs/EKRANY.md).
This file says *how* to work.

---

## 1. The project in one sentence

A native Garmin Connect IQ app (**Device App**, Monkey C) for the **Forerunner 255**
that records ski-touring trips as a single GPS activity split into alternating
**ASCENT** and **DESCENT** segments, switched manually with a button.

---

## 2. Environment

The repository is **free of absolute paths** — see §15. Everything that depends
on the machine lives in `.env.local` (outside git, template in `.env.example`).

| Item | Source |
|---|---|
| SDK | `CIQ_SDK_HOME` from `.env.local`, otherwise auto-detected from `current-sdk.cfg` |
| Target device | `CIQ_DEVICE` (default `fr255`; `fr255m` is also supported) |
| Developer key | `CIQ_DEVELOPER_KEY` from `.env.local` — the file is kept **outside** the repo |
| Offline API docs | `$CIQ_SDK_HOME/doc/Toybox/**` |

SDK version the project was verified against: **Connect IQ 9.2.0**.

## 3. Hard facts about the Forerunner 255

Read from `Devices/fr255/{compiler,simulator}.json` in the SDK — not from memory.

- **API level 5.2.0** (`deviceGroup: "API level 5.2"`). APIs newer than 5.2.0 **do not exist** on this watch.
- **Display:** 260 × 260 px, round (`round-260x260`), **MIP** type, **8 bpp = 64 colors**.
- **Note on variants:** `fr255` and `fr255m` are 260 × 260 (`round-260x260`), but
  **`fr255s` and `fr255sm` are 218 × 218** (`round-218x218`). The layout grid in `docs/EKRANY.md`
  is computed for 260 × 260, so the small variants are **out of scope** — adding them requires
  a separate set of coordinates. Do not add them to `manifest.xml` "just in case".
- **No touchscreen.** All input is buttons only.
- **Device App memory limit:** 524,288 B (512 KB).
- **Barometer:** present (`fr255` is in the Supported Devices list of `Activity.Info.ambientPressure`),
  so `Activity.Info.altitude`, `totalAscent` and `totalDescent` are barometric, not GPS-based.
- **GNSS:** GPS L1/L5, GALILEO L1/L5, GLONASS, BEIDOU L1/L5, **SatIQ**.
- **System fonts:** `xtiny, tiny, small, medium, large` and the numeric
  `numberMild, numberMedium, numberHot, numberThaiHot`. There are **no** `FONT_AUX*` fonts.
- **Permissions in `manifest.xml`:** every module that needs a permission has its **own** entry.
  Currently: `Positioning` (`Toybox.Position`), `Fit` (`Toybox.ActivityRecording`),
  `FitContributor` (custom FIT fields — `Fit` alone is **not enough**), `UserProfile`
  (heart rate zones). The compiler says outright which one is missing: `Permission 'X' required for…`.
  Do not assume that one permission covers a related module.
- **Glyphs:** Polish diacritics and `Σ` render correctly, but the typographic
  minus `−` (U+2212) produces an **empty rectangle**. Use the hyphen `-` for negative
  values. Full list of verified characters: `docs/EKRANY.md`.

### Buttons — behavior confirmed on a physical watch

| CIQ key | Physical | Native behavior during an activity |
|---|---|---|
| `esc` | BACK, lower right | **adds a lap (LAP)** |
| `enter` | START/STOP, upper right | pause, after a moment a menu: resume / save / lap / back to start / discard |
| `up` | middle left | previous screen (long-press: system menu) |
| `down` | lower left | next screen |
| — | LIGHT, upper left | handled by the system, the app does not see it |

The app **mirrors this same layout**, so the user does not have to learn a second set of reflexes.

---

## 4. RULE #1 — do not guess the API

This is the most common way an agent breaks this project: it invents a method that exists
on the fēnix 7 but not on the FR255 — or does not exist at all.

**Before using any Toybox symbol, run the verifier:**

```bash
python3 tools/ciq-api.py Session.addLap
python3 tools/ciq-api.py SUB_SPORT_BACKCOUNTRY
python3 tools/ciq-api.py --list Toybox/ActivityRecording
```

Reading the result:

| Result | Meaning |
|---|---|
| `OK (fr255 is in the Supported Devices list)` | Use it. |
| `OK (no device list)` | Use it — an API with no hardware restrictions. |
| `NOT AVAILABLE ON fr255` | **Do not use it.** Find an alternative. |
| `MISSING: ... is not in the SDK documentation` | **The API does not exist.** Do not write code "by feel". |

Additionally:
- check `since` — if it is > `5.2.0`, the API is not available on the FR255 even though it appears in the SDK docs;
- for constants that require hardware (e.g. `CONFIGURATION_SAT_IQ`), also confirm
  in `Devices/fr255/simulator.json`.

If you are still unsure after verification — **say so and ask**.
Reporting uncertainty is cheaper than code that does not compile on the device.

### SDK documentation is not enough — the firmware has the last word

Observed on a physical FR255 (firmware 29.05, ConnectIQ **6.0.2** — newer than the
5.2.0 in the device profile in the SDK): `Position.enableLocationEvents()` with the option
`:configuration => CONFIGURATION_SAT_IQ` **throws an exception**, even though:

- the constant has been in the SDK documentation since API 3.3.6,
- the `fr255` profile declares `SATIQ` in `constellationConfiguration`,
- the compiler accepts the call without complaint,
- it works correctly in the simulator.

Lesson for the future: `tools/ciq-api.py` tells you whether an API **exists**, not whether it
will **work**. Wrap every call to an external module that the app's startup depends on
in `try/catch` with sensible fallback behavior. An exception in a constructor
kills the app before the view is created — the user sees "IQ!" and has nothing
to infer the cause from.

This applies in particular to: `Position`, `Weather`, `UserProfile`, `Attention` — modules
that depend on permissions, hardware, or data that may not be there.

## 4a. RULE #2 — do not reimplement what the firmware does

The FR255 already computes elevation gain, distance, average and maximum speed — with filtering
you cannot reproduce. Integrating altitude differences yourself every second is the classic place
where amateur apps show +2400 m on a route that has 1200 m.

- Read ready-made values from `Activity.Info`: `timerTime`, `elapsedDistance`, `altitude`,
  `totalAscent`, `totalDescent`, `averageSpeed`, `maxSpeed`, `currentHeartRate`.
- Compute **only differences relative to the start of the segment** (`value_now − value_at_lap_start`).
- Do not implement your own altitude filter, speed smoothing, or motion detection
  beyond the auto-pause hysteresis.

---

## 5. Building and running

```bash
cp .env.example .env.local     # once, after cloning — fill in the path to the key

./tools/build.sh               # debug build (-w -l 2)
./tools/build.sh --release     # release build
./tools/sim.sh                 # simulator + app upload
```

The flags `-w` (warnings) and `-l 2` (type check "informative") are built into `build.sh`
and are **mandatory**. A warning in Monkey C is usually a future crash.

**Every phase must compile.** Do not hand over work that does not pass `build.sh`.

---

## 6. Architecture

Structure without sprawl:

```
source/
  SkiTourApp.mc        # AppBase: lifecycle, entry point
  SkiTourView.mc       # drawing the data screens
  SkiTourDelegate.mc   # mapping buttons to actions
  ActivityManager.mc   # Session, GPS, laps, FIT fields — the only place touching ActivityRecording
  ActivityState.mc     # state machine + ASCENT/DESCENT mode
  AutoPauseManager.mc  # auto-pause hysteresis
  StatsManager.mc      # total / ascent / descent statistics
  Fmt.mc               # formatting values into on-screen form
  Config.mc            # ALL tuning constants
resources/
docs/
  EKRANY.md            # screen layout and button map
  TESTY.md             # test scenarios and measurements
tools/
  build.sh sim.sh env.sh
  ciq-api.py           # API verifier
  make-test-track.py   # GPX track for simulator tests
  check-privacy.sh     # check before making the repo public
```

Rules:
- **Do not multiply classes.** If a new class does not remove duplication or isolate an API, do not create it.
- `ActivityManager` is the only module calling `Toybox.ActivityRecording`. The rest of the code does not know it.
- The `View` **does not compute** — it only reads ready-made values from `StatsManager` and draws.
- Inside the app, SI units apply (meters, m/s, milliseconds). Conversion
  to kilometers and km/h happens only in `Fmt`, at draw time.
- Every `Activity.Info` field can be `null`. `Fmt` handles it — it returns `--`.
  The view must not check for `null` on its own.
- A working MVP first, refactoring only afterwards.

## 7. State machine — the contract

States (`StateId`): `IDLE → RECORDING ⇄ PAUSED` (auto-pause); `RECORDING` / `PAUSED → FINISHED`
(manual pause from the menu RESUME / SAVE / DISCARD) `→ SUMMARY → IDLE`; a long pause leads to `AUTOSAVE`.
The ASCENT / DESCENT mode is a separate axis (`Config.Mode`), not a state — BACK changes it without changing the state.

Button actions in the recording state:

| Key | Action |
|---|---|
| `esc` (BACK) | **mode change** ASCENT ⇄ DESCENT + `Session.addLap()` |
| `enter` (START/STOP) | manual pause → menu: **RESUME / SAVE / DISCARD** |
| `up` / `down` | previous / next data screen |

In manual pause (the menu after START/STOP), as in native Garmin activities:

| Key | In the menu | On data screens (menu hidden) |
|---|---|---|
| `esc` (BACK) | hides the menu — the pause continues, data screens show a **red-pink ring** on the bezel | mode change (resumes, invariant 9) |
| `enter` (START/STOP) | confirms the selected item | **resumes** |
| `up` / `down` | item selection | previous / next data screen |

The ring means manual pause only. Auto-pause has its own `PAUSED` screen
— the user must see at once whether the watch is waiting for them or for speed.

Invariants the agent must not break:
1. A mode change **never** ends the session or turns off GPS.
2. A mode change **never** resets whole-activity statistics (time, distance, total elevation gain).
3. A mode change **always** creates a new lap (`Session.addLap()`) and resets the current segment's statistics.
4. `V-MAX` resets at the start of every DESCENT segment.
5. Auto-pause does not change the ASCENT/DESCENT mode and does **not** create a lap.
6. Pause — manual and automatic — is implemented with `Session.stop()` / `Session.start()`,
   so that the time in the FIT file is true. Do not keep your own "moving time" alongside it.
7. The menu under START/STOP contains **only `RESUME / SAVE / DISCARD`**. No
   "Lap" item — a lap is created only on a mode change with the BACK button. Two ways
   to do the same thing would only confuse the user.
8. Manual pause **does not create a lap**, just like in native Garmin activities.
   It also stops the activity timer: the `ACTIVITY TIME` field reads `timerTime`,
   not `elapsedTime`. The latter counts wall-clock time and keeps growing during a pause.
9. A mode change to one in which auto-pause does not apply **resumes recording**.
   Without this rule, a user who switched to ASCENT during an auto-pause
   would stay in a pause that nothing would get them out of. To be confirmed in #10.

## 8. Tuning parameters

All thresholds in **one** file, `source/Config.mc`. Zero magic numbers in logic.

```
// Auto-pause — ONLY in DESCENT mode
AUTOPAUSE_IN_ASCENT   = false   // we pause ascents manually (START/STOP)
AUTOPAUSE_IN_DESCENT  = true

PAUSE_SPEED_KMH       = 3.0     // below this → pause candidate
RESUME_SPEED_KMH      = 4.0     // above this → resume (hysteresis)
PAUSE_DELAY_SEC       = 3       // how long below the threshold before the pause kicks in

// Autosave after a long pause, as in native activities
AUTOSAVE_AFTER_SEC     = 1800   // 30 minutes in pause
AUTOSAVE_COUNTDOWN_SEC = 30     // time to cancel, with vibration at 30/20/10
```

**Why auto-pause is disabled on ascents:** walking pace on skins in steep
terrain is realistically 2–3 km/h. A 3 km/h threshold would trigger a pause in the middle of a normal ascent.
Do not "fix" this by lowering the threshold globally — the descent thresholds are right and must stay.

**Auto-pause is disabled in the debug build.** `Config.autoPauseApplies()` has two
variants selected by an annotation at compile time: `./tools/build.sh` disables auto-pause,
`./tools/build.sh --release` enables it. Override: `CIQ_AUTOPAUSE=on|off` in `.env.local`.
The script always prints the state, so it is never a surprise.

Annotations are excluded **only through the jungle file** (`base.excludeAnnotations`);
the `-x` option is deprecated and incompatible with `-f`. `build.sh` generates
`bin/autopause.jungle` for this and passes `-f "monkey.jungle;bin/autopause.jungle"`.

The thresholds also end up in the **on-screen text** (`below 3.0 km/h for 3 s`, `> 4.0 km/h`) —
the messages are assembled from these constants, so changing a threshold automatically updates
what the user sees. Do not put threshold values into `strings.xml`.

## 9. Battery — hard rules

The app must survive a multi-hour trip.

**The single biggest lever is the GNSS configuration, not the number of redraws.** The MIP display is lit
all the time regardless of us; a multiband receiver (GPS L1+L5) can cut runtime
several times over. By default we use `Position.CONFIGURATION_SAT_IQ` (adaptive, supported on fr255);
multiband only as a conscious user choice, never as the default.

Beyond that:
- `WatchUi.requestUpdate()` **only** when data has actually changed or once per second of the timer — never in a loop.
- Zero **avoidable** allocations in `onUpdate()`. Create buffers, arrays, text
  resources and strings assembled only from constants once, in `initialize()`.
  Formatting variable values (`Fmt.duration`, `Fmt.km`) allocates by definition
  and is fine — you cannot format a number without creating a string.
- Do heavy computation (averages, conversions) in the data handler, not in drawing.
- Do not poll `Activity.getActivityInfo()` multiple times in one cycle — fetch it once, pass it on.

---

## 10. Commits

Format:

```
#<issue-number> | <short, substantive description in the imperative mood>
```

The description is written in English.

Examples:

```
#12 | Add ASCENT/DESCENT state machine with mode switching on the BACK button
#12 | Reset max speed on entering a DESCENT segment
Fix typo in README
```

Rules:
- Issue number **at the beginning**, when the commit relates to an issue. Without an issue — the description alone.
- Short but substantive: what and why, not "fix", not "update", not "wip".
- **No `Co-Authored-By:` trailer** and no "Generated with…". No agent markers whatsoever.
- One commit = one coherent change. Do not mix refactoring with a new feature.
- Commit only on explicit user request.

## 11. Issues

An issue created by an agent must be **self-contained** — readable without the chat context.
Issues are written in English. Template:

```markdown
## Context
Where this comes from (phase, simulator observation).

## Scope
What exactly is to be built. List of files, if known.

## Acceptance criteria
- [ ] verifiable condition 1
- [ ] verifiable condition 2
- [ ] `./tools/build.sh` passes with no errors or warnings

## API verification
Symbols checked with `tools/ciq-api.py` and their status.

## Out of scope
What is consciously left for later.
```

**Always assign labels.** The repo's label set:

| Label | Meaning |
|---|---|
| `feature` | new functionality |
| `bug` | defect |
| `refactor` | change without a change in behavior |
| `docs` | documentation |
| `ui` | screens, layout, legibility |
| `api-risk` | requires confirming API availability on FR255 |
| `battery` | affects energy consumption |
| `blocked` | waiting for a user decision |

At least one label per issue.

Creating: `gh issue create --title "..." --body-file <file> --label "feature,ui"`.

---

## 12. Phase roadmap

A note on ordering: **the `ActivityRecording` session
must be created in phase 3**, because `Activity.getActivityInfo()` returns `timerTime` and `elapsedDistance`
only while a session is running. Without it, phase 3 has no data to read.

| Phase | Scope | Definition of Done |
|---|---|---|
| 1 | Minimal Device App | runs in the fr255 simulator |
| 2 | UI + buttons | screen switching, BACK/START/UP/DOWN mapping |
| 3 | **Session** + GPS + time + distance + speed | `Session.start()`, data from `Activity.Info` grows |
| 4 | Altitude + elevation gain | `altitude`, `totalAscent`, `totalDescent` from the barometer |
| 5 | ASCENT / DESCENT | mode switchable with BACK, segment statistics reset |
| 6 | Segments + lap FIT fields | `addLap()` + `createField(:mesgType => MESG_TYPE_LAP)` with the segment type |
| 7 | Auto Pause (DESCENT only) | `Session.stop()`/`start()`, no flicker at the threshold |
| 8 | Statistics | split into total / ascent / descent |
| 9 | GNSS configuration + summary | SatIQ, summary screen after saving |
| 10 | Tests + battery | consumption measured over a long session |

After **every** phase the project compiles and runs in the simulator.

### Phase 6 — why FIT fields

`addLap()` alone gives 8 laps, but neither Garmin Connect nor Strava will know
which of them are ascents. We store the segment type as a lap field:
`Session.createField(..., :mesgType => FitContributor.MESG_TYPE_LAP)` — verified,
available on fr255 since API 1.3.0. Without it, all the segment work stays on the watch.

We save the activity as `SPORT_CROSS_COUNTRY_SKIING` + `SUB_SPORT_BACKCOUNTRY`
(both constants verified, `SUB_SPORT_BACKCOUNTRY` since API 4.1.6 ≤ 5.2.0).

---

## 13. What NOT to do

- ❌ Do not generate the whole project in one shot. Work is iterative, phase by phase.
- ❌ Do not add features outside the scope of the README and `docs/` without agreement (not even "small conveniences").
- ❌ Do not assume an API is available "because it is on the fēnix".
- ❌ Do not compute what the firmware computes (§4a).
- ❌ Do not put absolute paths into files tracked by git (§15).
- ❌ Do not commit the developer key or `bin/`.
- ❌ Do not leave code that does not compile.
- ❌ Do not add `Co-Authored-By` to commits.

## 14. Open questions — require a user decision

An agent that runs into one of these **asks**, and does not decide on its own.

1. ~~**GPS fix loss screen**~~ — done. A struck-through `GPS` badge is appended to the
   clock row, the distance turns gray, one vibration — when quality drops
   below `QUALITY_POOR` while recording (`docs/EKRANY.md`).
2. ~~**How `SUB_SPORT_BACKCOUNTRY` is presented in Garmin Connect**~~ — checked on a real
   recording: Connect shows the correct backcountry skiing icon.
3. ~~**Whether `Session.addLap()` works on a stopped session**~~ — checked: **it does not**.
   That is why `changeMode()` resumes the session **before** `addLap()` — otherwise the segment
   boundary would not make it into the FIT file, even though the segment counter on screen would increase.
4. **The `fr255s` / `fr255sm` variants (218 × 218)** — whether to support them at all. It would require
   a second set of layout coordinates.

## 15. Repository privacy

The repo is private today, but **we design it as if it were public tomorrow**.

- Files tracked by git contain **no absolute paths** or user name.
  Everything local goes into `.env.local` (ignored), template in `.env.example`.
- The developer key lives outside the repo, pointed to by `CIQ_DEVELOPER_KEY`.
- Put machine-specific notes in `AGENTS.local.md` — it is in `.gitignore`.
- Before every commit and **mandatorily before making the repo public**:

```bash
./tools/check-privacy.sh
```

The script scans git-tracked files for `/Users/…` and `/home/…` paths,
the user name, private key material, and tokens. It can be hooked up as a hook:

```bash
ln -s ../../tools/check-privacy.sh .git/hooks/pre-commit
```

Git history is forever — it is easier not to let a path into a commit than to rewrite history later.
