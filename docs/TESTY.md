# Tests and measurements

Phase 10 document (`AGENTS.md` §12). Filled in as the scenarios are carried out —
**an empty result means "not checked", not "works".**

---

## 1. What was measured automatically

Results of `monkeyc --build-stats 0` for `fr255`, SDK 9.2.0:

| Metric | Debug | Release | fr255 limit |
|---|---|---|---|
| Data (foreground) | 4,587 B | 4,587 B | — |
| Code (foreground) | 17,171 B | 16,997 B | — |
| Extended code | 0 B (0 pages) | 0 B | — |
| `.prg` size | 147,676 B | 29,100 B | — |
| **Total code + data** | **21,758 B** | **21,584 B** | **524,288 B** |

**4.1 %** of the Device App memory limit is used. Margin: **95.9 %**.

The criterion from issue #10 ("margin ≥ 20 %") is met with a huge reserve.
The difference between the debug and release `.prg` is debug information only — it
does not take up memory on the device.

> Note: `--build-stats` measures the **static** footprint of code and data. It does not
> include the heap, which grows while the app runs. Peak usage has to be read from the
> simulator's memory profiler — see section 4.

## 2. Refresh-rate audit

| Rule (`AGENTS.md` §9) | Status |
|---|---|
| `Activity.getActivityInfo()` once per cycle | ✅ the only call: `StatsManager.update()` |
| `requestUpdate()` no more often than 1 Hz in the background | ✅ one call in `ActivityManager.onTick()` |
| `requestUpdate()` outside the timer | ✅ only in response to a button press and a position event |
| No allocations that could be pulled out of `onUpdate()` | ✅ see below |

Pulled out into `initialize()`: heart-rate zone colors and names, the message `Timer`,
all text resources, and three strings composed solely of constants
(`_pauseReason`, `_resumeCondition`, `_segmentWord`).

The remaining string building in `onUpdate()` involves **variable values**
(`Fmt.duration`, `Fmt.km`) and is unavoidable — formatting a number always
allocates. The "zero allocations" rule from §9 applies to whatever can be pulled out.

## 3. Test scenarios

Run in the `fr255` simulator. The "Result" column stays empty until the scenario is carried out.

| # | Scenario | Expected | Result |
|---|---|---|---|
| 1 | 4 h activity, 8 mode changes | no crash, time and distance continuous, 9 laps in the FIT file | |
| 2 | Start without a GPS fix, `START` pressed despite `GPS UNAVAILABLE` | the app starts, data appears after the fix | |
| 3 | Fix lost mid-activity | no crash, fields show `--`, recording continues | |
| 4 | Oscillation 3.4–3.6 km/h for 5 min in DESCENT | state does not flicker | |
| 5 | `DISCARD` after 2 h of recording | no FIT file, back to `IDLE` | |
| 6 | Mode change in the `PAUSED` state | recording resumes (invariant 9) | |
| 7 | All 4 screens in both modes | no text clipped by the circle | |
| 8 | Heart rate unavailable (no strap) | heart-rate screen with no highlighted zone, values `--` | |
| 9 | Save and page through the 4 summary pages | values **stay**, do not disappear after a second | |

Scenarios 4 and 6 require a build with auto-pause enabled:

```bash
CIQ_AUTOPAUSE=on ./tools/build.sh && ./tools/sim.sh
```

### How to control speed and altitude in the simulator

In **Data Simulation** mode the simulator generates its own data stream and **you cannot
enter a specific speed** — the "Activity Data" panel only has timer controls
and a scrubbing slider. To test the auto-pause thresholds, you have to supply a file:

1. `python3 tools/make-test-track.py` — generates `bin/test-track.gpx`
   and prints the scenario schedule.
2. In the simulator: the **Activity Data** window → switch `Data Source` from
   `Data Simulation` to **`Data Playback`**.
3. **`Load File`** → point to `bin/test-track.gpx`.
4. Play it back and perform the actions from the schedule.

The track is 30 minutes long and goes through all the thresholds:

| Time | Speed | What it checks |
|---|---|---|
| 00:00 | 3.0 km/h | ascent, walking pace |
| 05:00 | 0 km/h | **auto-pause must not trigger on an ascent** |
| 12:00 | 30 km/h | descent |
| 17:00 | 3.5 km/h | **hysteresis — state must not flicker** |
| 20:00 | 1.0 km/h | auto-pause after 3 s |
| 22:00 | 25 km/h | immediate resume |
| 25:00 | 3.0 km/h | second ascent |

Mode changes (BACK) are done by a human — the file supplies only speed and altitude.

> The file format was inferred from the simulator's dialog filter
> (`FIT and GPX files (*.fit;*.gpx)`). If `Data Playback` does not feed
> `Activity.Info.currentSpeed`, the alternative is to record your own activity
> on the watch and play back its FIT file.

### Scenario 6 — resolution

The behavior **was defined** while implementing #7, because leaving it undefined was
a trap: a user in auto-pause on a descent who switched to ASCENT
stayed in a pause that nothing would get them out of — auto-pause does not apply
on an ascent, so it had nothing left to resume.

The rule: **switching to a mode without auto-pause resumes recording.**
Recorded as invariant 9 in `AGENTS.md` §7. To be confirmed in this scenario.

## 4. Memory measurement in the simulator

To be done manually: the simulator's memory profiler during a long activity.

| Measurement | Result |
|---|---|
| Peak memory usage | |
| Margin to 524,288 B | |
| Whether it grows over time (leak) | |

Usage growing over time would be more serious than the peak value itself — it would mean
a leak that crashes the app in the field after a few hours.

## 4a. Failures observed on a physical watch

| Date | Symptom | Cause | Fixed |
|---|---|---|---|
| 2026-08-29 | "IQ!" with a red exclamation mark at app start | `Position.enableLocationEvents()` with `:configuration => CONFIGURATION_SAT_IQ` threw an exception in the `ActivityManager` constructor | yes — fallback chain in `startPositioning()` |
| 2026-08-29 | losing the fix during recording did not light the warning bar | fix quality was read only from `Position` events, which stop arriving once the signal is lost — the value froze at the last good reading | yes — the source is `Activity.Info.currentLocationAccuracy`, refreshed by the firmware every cycle |

Log from the watch: `GARMIN/APPS/LOGS/CIQ_LOG.YML`. It contains raw addresses, because
the `--release` build has no symbols. Converting an address to a line of code:

```bash
./tools/build.sh --release          # reproduce exactly this build
# then look up the pc in bin/SkiTour.prg.debug.xml
```

Entries in `debug.xml` have the form `<entry pc="…" filename="…" lineNum="…" symbol="…"/>`;
look for the entry with the largest `pc` that is **not greater** than the address from the log.

## 5. FIT file verification

To be done: open the saved file in `fit-graph.jar` from the SDK's `bin/` directory
or import it into Garmin Connect.

| Check | Result |
|---|---|
| Number of laps = number of segments | |
| `segment_type` alternates 1, 2, 1, 2 | |
| Session time does not include auto-pause time | |
| Activity recognized as backcountry skiing | |

The second check is the most important: the order of `setData()` relative to `addLap()`
was implemented on an assumption that the documentation does not confirm (#6).
If `segment_type` turns out to be shifted by one lap, the fix is
to move `writeSegmentFields()` before `closeLap()`.

## 6. Battery

The simulator cannot reproduce real power draw. What is measurable was measured in section 2.

A real measurement requires a multi-hour activity on the watch and is a separate task:
**#11 — Battery drain measurement on a physical watch**.

| Measurement | Result |
|---|---|
| Battery at start / at end | |
| Duration | |
| Drain per hour | |
| The same for a native activity | |
| Ambient temperature | |

The biggest lever has already been chosen: `Position.CONFIGURATION_SAT_IQ` instead of multi-band
(#9). Further optimizations make sense only after a measurement in the field — without a number,
you would end up optimizing what is easy to notice instead of what costs the most.
