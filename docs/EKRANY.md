# Screens and controls

Text source of truth for phase 2 onward. The visual version (260 × 260 renders)
was made separately as a mockup — this file takes precedence in a dispute.

Screen: **260 × 260 px, round, MIP, 64 colors, no touch.**
Anything outside the circle inscribed in the 260 × 260 square is invisible.

---

## 1. Button map

| CIQ key | Physical | Short press | Hold |
|---|---|---|---|
| `enter` | START/STOP, upper right | start activity · then pause + menu | — |
| `esc` | BACK/LAP, lower right | **switch mode ASCENT ⇄ DESCENT + lap** | exit / cancel |
| `up` | middle left | previous data screen | system menu |
| `down` | lower left | next data screen | — |
| — | LIGHT, upper left | handled by the system | — |

Menu under START/STOP: **Resume / Save / Discard** — and nothing else. "Discard" is visually
separated from the others, because pressing it by mistake in a glove deletes the whole trip.

Deliberately **no "Lap" item**, which the native menu has: here a lap is created only
by the mode change on the BACK button. Two ways to trigger the same event would only
confuse the user. For the same reason **a manual pause does not create a lap**.

BACK in the menu **hides the menu, the pause continues**: the regular data screens return, UP/DOWN switches
between them, and a **red-pink ring** runs around the rim (`COLOR_PAUSE = 0xFF0055`,
`r=126`, thickness 7). The ring is drawn **under** the content — the title `TRIP STATUS`
at `y=22` is wider than the circle inside the ring and, drawn underneath, would be clipped. START on these screens resumes, BACK switches mode (and resumes).
The next START/STOP shows the menu again. The ring appears only in a manual pause —
auto-pause has its own `PAUSED` screen, so the two pauses do not look the same.

Every mode change is confirmed by **vibration** (`Attention.vibrate`).

---

## 2. Common rules for data screens

From the top:

1. **Top bar: `time | battery %`**, and when the fix is lost during
   recording, an **inverted `GPS` badge with a diagonal
   strike-through** is attached to it (white rectangle 36 × 19, black text, a 2 px line
   from lower left to upper right; text and badge centered as a group,
   gap 8). In addition the **distance turns gray**, because it stopped growing, and at the moment of loss
   the watch vibrates **once**. Without this the user finds out about the loss
   after the trip, looking at a truncated track. Time and battery stay visible.
   Threshold: below `QUALITY_POOR` — `QUALITY_POOR` still delivers a position, so we warn
   only on real loss, otherwise in the forest the alert would be on constantly.
   The warning appears only in the active state; on the start screen the GPS state
   is shown by the arc on the rim anyway. — small, grayed, centered.
   *Design decision:* on a multi-hour route both of these values are a safety
   decision and should not require searching across screens. The bar is present on
   **every** screen, also in `IDLE` and `PAUSED`.
2. **Mode header** (screens 1–2) — at the very top a small gray word `ASCENT`/`DESCENT`
   with an arrow, below it a **larger** time and battery. No color and no background.
3. **Main field** — one big number, the most important one in the given mode.
4. **Pair of fields** — two columns separated by a vertical line.
5. **Pair of small fields** — context, including heart rate.
6. **Page indicator** — a vertical column of dots at the left edge (`x = 12`),
   on the side of the UP/DOWN buttons, which switch pages.

**The mode is signaled by the word `ASCENT`/`DESCENT` and a thick arrow with a shaft** — small, gray,
at the very top of the dial. A colored band was too loud, and color alone is not enough anyway —
MIP in frosty sun, goggles, color blindness. The mode-change message is also black and white:
a big arrow, the word and vibration.

---

## 2a. Layout grid — coordinates

Reference frame: **260 × 260 px, center (130, 130), radius 130**.
All `y` values are **text baselines**, not top edges.

| Element | Position | Font | Color |
|---|---|---|---|
| Top bar `HH:MM \| NN%` | `x=130`, `y=22`, centered | `FONT_XTINY` | gray |
| Mode header — arrow + word | group centered, `y=22`; arrow 10 × 12 (head 7, shaft 4), gap 5 | `FONT_XTINY` | gray |
| Mode header — `HH:MM \| NN%` | `x=130`, `y=51` | `FONT_TINY` | white |
| Main field — label | `x=130`, `y=81` | `FONT_XTINY` | gray |
| Main field — value | `x=130`, `y=121` | `FONT_NUMBER_*` | white |
| Horizontal line | `y=131` | — | dark gray |
| Pair — labels | `x=78` and `x=182`, `y=150` | `FONT_XTINY` | gray |
| Pair — values | `x=78` and `x=182`, `y=179` | `FONT_NUMBER_*` | white |
| Vertical line | `x=130`, from `y=131` to `y=187` | — | dark gray |
| Horizontal line | `y=187` | — | dark gray |
| Small pair — labels | `x=86` and `x=174`, `y=203` | `FONT_XTINY` | gray |
| Small pair — values | `x=86` and `x=174`, `y=224` | `FONT_TINY` | white |
| Page dots | `x=12`, `y = 111, 124, 137, 150` (centered on 130) | r=3 active, r=2 inactive | white / gray |

The grid is **pulled up** relative to the first version (84/126/138/158/188/196/212/234):
the bottom row ends at `y=224`, not 234 — there the dial is still ~180 px wide,
and the manual-pause ring does not cover it. The `PAUSED` screen stays on the old grid
(`Config.PAUSE_*`), because the resume condition sits below the pair.

### Glyphs — what the fr255 system font actually has

Verified on the device in the simulator, not inferred from the documentation:

| Character | Code | Result |
|---|---|---|
| `Ę` `Ć` `Ś` and the other Polish ones | Latin Extended-A | **render** |
| `Σ` | U+03A3 | **renders** |
| `−` typographic minus | U+2212 | **empty rectangle — do not use** |
| `-` hyphen | U+002D | renders, this is the character for negative values |
| `·` | U+00B7 | unconfirmed |

General conclusion: the font covers many alphabets, but **has no mathematical
symbols** from the U+2200–U+22FF block. Check non-ASCII characters in the simulator
before they go into `strings.xml`.

The arrows `↑` `↓` are not used at all — we draw them as a polygon, see below.

### Header slot

The band `y = 8..64` has two variants, depending on the screen:

| Variant | Screens | Look |
|---|---|---|
| Mode header | 1–2 | `y=22`: gray arrow + the word `ASCENT`/`DESCENT` (`FONT_XTINY`); `y=51`: white time and battery (`FONT_TINY`) |
| Shared screen header | 3–4 | like the mode header: `y=22` gray title `HEART RATE` / `TRIP STATUS` (`FONT_XTINY`), `y=51` white time and battery (`FONT_TINY`) |

Screens 3 and 4 are shared by both modes, so they **have no mode header** — the title
stands in place of the mode word. All four screens have the time and battery at the
same height, so the eye lands in the same place after every UP/DOWN.

The `time | battery` row has its **divider exactly on the screen axis** (`x=130`): the time
is right-aligned before it, the battery left-aligned after it. Centering the whole string
shifted the divider sideways, because the time is wider than the battery. When GPS is lost this
row turns into a single left-aligned string with the badge after it.

When GPS is lost, the badge is attached to the time row where it stands:
`y=51` on all data screens and in the pause. The top edge of the badge
lies 15 px above the baseline of the row.

We draw the arrow as a **polygon with a shaft, not a Unicode character** — the presence of the `↑`/`↓` glyphs
in the system font is not guaranteed, a triangle is. The arrow and the word form
one group centered on the dial: `width = 10 + 5 + text_width`.

### Shared screen coordinates

Screen 4 — heart rate:

| Element | Position | Font |
|---|---|---|
| value | `x=122`, `y=114` | numeric |
| `bpm` | `x=178`, `y=114`, left-aligned | `FONT_XTINY`, gray |
| zone bar | `x = 46 + i·34`, w. 28; active `y=132` h=26 in full color, the rest `y=138` h=20 **dimmed** | — |
| zone caption | `x=130`, `y=182` | `FONT_XTINY`, white |
| average and max | `x=130`, `y=204` | `FONT_XTINY`, gray |

Inactive zones are **dimmed** — on MIP this is not transparency but the
nearest darker shade from the 64-color palette: `0x555555`, `0x0055AA`,
`0x005500`, `0xAA5500`, `0x550000`. In full color the active zone got lost among the
others despite its greater height. Heart rate below the lower bound of zone 1
(`zones[0]` from `getHeartRateZones`) counts as zone 1, as in native
activities — otherwise nothing would light up at rest. All zones are dimmed
only when there is no heart rate or no zone profile.

The whole block stands **32 px higher** than it originally did. This is the only screen without a
label row, which on the standard grid fills the `y=84` band — without it, under the title
`HEART RATE` there were **73 px of emptiness** (measured on a simulator screenshot), and the
`AVG · MAX` row ended at `y=240`, where the chord is only 138 px wide and the text
takes about 111. Now the digits start at `y=88`, roughly where
the label stands on the other screens, and `AVG · MAX` ends at `y=208`
with a chord of 214 px.

Metrics measured on the device, not estimated: the pair font has **ascent 26 px**
(height 28), `FONT_XTINY` — ascent 11 px, height 14.

Trip status screen: **the standard grid from §2a**, with no coordinates of its own.
Header as on the mode screens, with the title `TRIP STATUS` in place of the mode word. The main field slot is **split
into a pair**: `ACTIVITY TIME` and `DISTANCE`. Below it the pair `START` and `UNTIL DARK`,
at the bottom `CALORIES`.

This is the only place with the **distance of the whole activity** — screens 1 and 2 show
only the current segment.

There is **no** big clock here: it is on the top bar on every screen, so
repeating it would take the best spot without any new information.
Activity time is the only place where it is visible during recording —
screen 1 shows segment time, screen 3 moving time.

### How much room there is at a given height

The screen is round — the available width is `2 · √(130² − (y−130)²)`.

| `y` | Max. width |
|---|---|
| 22 | 144 px |
| 54 | 211 px |
| 126 | 260 px |
| 179 | 240 px |
| 224 | 183 px |

Practical conclusion: **the small pair at `y=224` has only ~183 px for two values.**
Labels in this zone must be short (`HR`), not full words. That is why it also has
its own, narrower columns (`x=86` / `x=174`) — the spacing from the row above would go
off the dial there.

### Column width and font choice

The vertical line stands at `x=130`. With a gap of 8 px the left column ends at `x=122`,
so its center falls at **78**, and the available width is **88 px**. The numeric font
is chosen by the same number (`Config.PAIR_COLUMN_W`) — otherwise a wide value
would run onto the line even though it fits on the dial.

Vertical lines reach the horizontal ones **exactly** (`y=131` and `y=187`), with no gap.

### Fonts and colors

On the fr255 only these are available: `FONT_XTINY`, `FONT_TINY`, `FONT_SMALL`, `FONT_MEDIUM`,
`FONT_LARGE` and the numeric `FONT_NUMBER_MILD`, `FONT_NUMBER_MEDIUM`, `FONT_NUMBER_HOT`,
`FONT_NUMBER_THAI_HOT`. **There are no `FONT_AUX*` fonts.**

`FONT_LARGE` is about 25 px — big numbers must use the `FONT_NUMBER_*` family.
**Do not assume a font height**; measure `dc.getFontHeight(font)` and `dc.getTextWidthInPixels()`.
Garmin's font names do not reflect their size (`numberHot` is `NUMBER_FONT_BOLD_SMALL`
in the firmware), so determine the order by measurement, not by name.

Choose the font **once, for the widest possible value**, not the one currently displayed —
otherwise the digit size would jump during the activity when going from `9:59` to `10:00`.

| Role | `Graphics` constant |
|---|---|
| Screen background | `COLOR_BLACK` |
| Primary text | `COLOR_WHITE` |
| Labels, secondary values | `COLOR_LT_GRAY` |
| Lines | `COLOR_DK_GRAY` |
| Good state (GPS, save) | `COLOR_GREEN` |
| Warning (`GPS UNAVAILABLE`) | `COLOR_RED` |
| Manual pause (ring), discard confirmation | `0xFF0055` (`#F1344E` in the artifact) |

---

## 3. ASCENT mode screens

| # | Name | Main field | Pair | Small pair |
|---|---|---|---|---|
| 1 | Basic | **ascent time** | V-AVG · SPEED | distance · heart rate |
| 2 | Elevation | **elevation gain in this ascent** | ascents · descents | absolute altitude |
| 3 | Heart rate | **heart rate** + 5-zone bar from `UserProfile` | — | AVG · MAX |
| 4 | Trip status | **TIME** · total **DISTANCE** | start · until dark | calories |

Rationale for screen 1: on an ascent, pace and how much is still left going up matter.
That is why time gets the most room, and elevation gain has its own, second screen —
with a split into "this ascent" / "since start", because without that split the number means nothing.

## 4. DESCENT mode screens

| # | Name | Main field | Pair | Small pair |
|---|---|---|---|---|
| 1 | Basic | **descent time** | V-MAX · SPEED | distance · heart rate |
| 2 | Elevation | **this descent** | ascents · descents | absolute altitude |
| 3 | Heart rate | identical to ASCENT/3 | — | — |
| 4 | Trip status | identical to ASCENT/4 | — | — |

**Screen 1 has an identical layout in both modes**: the main field is the segment time,
the left column of the pair is the statistic characteristic of the mode (`V-AVG` uphill,
`V-MAX` downhill), the right one is the current speed, at the bottom distance and heart rate.

The eye lands in the same place regardless of the mode, and which mode is
active is told by the header anyway. A diverging layout forced reading the labels
every time after a mode change.

**Decision: no separate speed screen.** A separate speed screen
with SPEED, AVG SPEED and MAX SPEED was originally planned. **This screen does not exist.** Current speed
and V-MAX fit on screen 1, and averages are interesting only in the summary —
a separate page for them is one more click in a glove for numbers that
nobody looks at while moving.

For the same reason there is **no pace (min/km)** on the ascent: speed in km/h is enough,
and two measures of the same quantity side by side only take up room.

`MAX` resets at the start of every DESCENT segment — it is the record of this descent, not of the day.

Screens 3 and 4 are **shared by both modes** and have no mode header — consistency
matters more here than color consistency.

---

## 5. States outside recording

### `IDLE` screen

| Element | Position | Font / color |
|---|---|---|
| GPS arc | `r=121`, from 10 o'clock to 2, four 24° segments, 3° gap, 18° gap around 12 o'clock for the label | thickness 9 |
| `GPS` | `x=130`, `y=15` | `FONT_XTINY`, white |
| Activity icon | bitmap `skier.png` 66 × 66 at `(96, 50)` | white |
| `SKI TOUR` | `x=130`, `y=142` | `FONT_MEDIUM`, white |
| `HH:MM \| NN%` | `x=130`, `y=165` | `FONT_XTINY`, gray |
| Button `▶ START` | outline `rect(65, 181, 130, 30)`, radius 4, 2 px stroke, no fill; play + 10 gap + text, group centered | `FONT_SMALL`, white |
| `BACK - exit` | `x=130`, `y=234` | `FONT_XTINY`, gray |

As many arc segments are filled as `Position.Quality` (0–4) indicates,
shades from dark to light gray: `DK_GRAY`, `LT_GRAY`, `LT_GRAY`, `WHITE` —
MIP has only four grays, so the two middle ones share one. The unfilled ones remain
as a thin (3 px) dark gray track, so it is visible how much is missing. No green.

When the receiver could not be started (`GNSS_UNAVAILABLE`), in place of
`BACK - exit` stands a red `GPS UNAVAILABLE` — on the arc this looks the same
as no signal, yet it is a different situation and a different action for the user.

The activity icon is the same pictogram as `launcher_icon.png` (40 × 40, cropped
to the silhouette). Both PNGs are rendered from one SVG — when the shape changes,
regenerate both.

### Button icons — one grid for all screens

**The icon center lies on the line connecting the physical key to the dial center.**
That is the only rule; it applies to every auxiliary icon on every screen.

The angles are **not** "roughly 1:30 and 4:30". They result from the case geometry recorded
in `Devices/fr255/simulator.json`: the 260 × 260 screen stands at point `(79, 158)`
of the device image, and the key centers are `enter (371, 198)`, `esc (366, 379)`,
`down (51, 378)`, `up (27, 287)`. So the buttons sit at an angle of **±30°**,
not ±45° — at ±45° the icons clearly missed the keys.

Anchor radius: **108 px** (fits under the autosave ring, `r=124`).

| Key | Angle from horizontal | Icon center |
|---|---|---|
| START | +29° | `(224, 77)` |
| BACK | −30° | `(224, 184)` |
| DOWN | −150° | `(36, 183)` |
| UP | 180° | `(22, 129)` — reserved, not yet used |

Size 18 px. All glyphs are drawn by one function `drawIcon(kind, cx, cy, size)`
**around the given center** — the same one used by the `FINISHED` menu items.
The anchor always means the same thing: the center of the glyph.

The back icon is a **U-turn arrow** — a bottom line, a semicircle on the right,
a top line with an arrowhead pointing left. A bare triangle read as "previous", but what is meant
is "go back". The arrowhead protrudes above the top line, so the axis of the loop lies 1 px below
the anchor; without that the icon would hang above the point it is supposed to be centered on.

The arrowhead is **6 × 8 px**, no more. At 7 × 10 it covered the whole top line
and the "U" was left with just a triangle with a hook — exactly the shape
we had rejected earlier, because it reads as "previous".

In the `FINISHED` menu the selected item is marked by a **vertical white marker** on the left,
as in the Garmin menu — no frames and no colors.

**`DISCARD` goes through a separate question**, as in native activities.
Save and resume execute immediately — both can be undone, discarding cannot.

| Element | Position | Font | Color |
|---|---|---|---|
| `DISCARD` | `x=122`, `y=100` | `FONT_SMALL` | pause red |
| `ACTIVITY?` | `x=122`, `y=130` | `FONT_SMALL` | pause red |
| time and distance | `x=130`, `y=166` | `FONT_TINY` | white |
| `This cannot be undone` | `x=130`, `y=192` | `FONT_XTINY` | gray |
| button icons | trash can at START (pause red), white U-turn arrows at BACK and DOWN | — | — |

The same red as the manual pause ring. The title stands 8 px left of center, so that
it does not run onto the trash can. BACK and DOWN cancel — both have the back arrow.

The question goes on **two lines**: `DISCARD ACTIVITY?` does not fit on one line
on the dial even in `FONT_SMALL` and ran off the screen on both sides
(the Polish `ODRZUCIĆ AKTYWNOŚĆ?` is longer still).

The sentences `START - discard` and `DOWN - back` were replaced by **icons next to the keys themselves**,
just like on the autosave screen — a shape says what will happen faster than a
read word, and in a glove and in the frost that is the difference between a mistake and none.

### Autosave after a long pause

After **30 minutes** in a pause (manual or automatic) the app starts a
**30-second countdown to save**, modeled on native activities.
A forgotten activity can drain the battery to zero and save a track that
stands at one point for half a day.

| Element | Position |
|---|---|
| `AUTOSAVE IN` | `x=130`, `y=70`, `FONT_XTINY`, gray |
| remaining seconds | `x=130`, `y=150`, numeric font |
| countdown ring | circle `r=124`, thickness 7, from 12 o'clock clockwise |
| button icons | save at START, U-turn arrow at BACK and at DOWN |

The screen **has no instruction sentence** — in thirty seconds nobody will read it.
Instead, three icons at the edges, at the height of the physical keys.

| Button | Action |
|---|---|
| START | **saves immediately**, without waiting for the countdown to end |
| BACK, DOWN, UP | cancel: back to the menu and reset of the pause counter |

Vibration at **30, 20 and 10** seconds. Cancelling resets the pause counter —
the user has just shown they are at the watch.

The ring color is the app green, the same as the `SAVE` button. Connect IQ
**does not expose the watch theme color** — `DeviceSettings` has no such field.

| State | Screen content |
|---|---|
| `IDLE` | GPS arc on the rim, activity icon, `SKI TOUR`, time and battery, `▶ START` button, `BACK - exit` |
| `PAUSED` | header like on the mode screens: `y=22` white pause icon (two bars 4 × 12 at width 10) + `PAUSED` (`FONT_XTINY`), `y=51` time and battery (`FONT_TINY`, white); main field = segment time, pair = `DISTANCE` and `SPEED`, everything **dimmed**; instead of the small pair `RESUMES AT` (`y=216`, gray) and `> 4.0 km/h` (`y=240`, white) |
| `FINISHED` | rotating summary at the top, below it the list `RESUME`, `SAVE`, `DISCARD`; marker, icon, text |
| `FINISHED`, menu hidden with BACK | regular data screens + red-pink ring on the rim (`r=126`, thickness 7) |
| Summary | `SAVED`, total time, `↑ n ascents / +X m`, `↓ n descents / -Y m`, distance and V-MAX, number of laps in the FIT |

**There is no screen waiting for a fix.** START starts recording right away: the signal
quality is visible on the start screen before pressing, and its absence during the trip
is signaled by the GPS badge and vibration. A separate "searching for GPS" screen only delayed the start
and repeated information the user already had.

The `IDLE` screen says outright what each key will do: an outlined `▶ START` button
and the caption `BACK - exit`. The caption uses a hyphen — the `—` glyph is not verified.

### Summary screen after saving

Shown **after** `session.save()`, before returning to `IDLE`. **Four pages**
scrolled with UP/DOWN, with a dot indicator. Exit with the START or BACK button.

| # | Page | Main field | Pair | Small field |
|---|---|---|---|---|
| 1 | Balance | total time | `DISTANCE` · `V-MAX` | number of laps in the FIT |
| 2 | `ASCENTS` | total ascent time | `DISTANCE` · `V-AVG` | `ELEV. GAIN` |
| 3 | `DESCENTS` | total descent time | `DISTANCE` · `V-MAX` | `DOWN` |
| 4 | `EFFORT` | `CALORIES` | `AVG HR` · `MAX HR` | `TOTAL TIME` |

Pages 2–4 use the **standard grid from §2a**; the header takes the mode bar slot,
in the color matching the mode.

> **The screen reads a snapshot, not `Activity.Info`.** After `session.save()` the firmware returns
> zeros and nulls — without a snapshot the values show for a fraction of a second and then vanish.
> The snapshot is taken by `StatsManager.snapshot()` **before** calling `save()`.

Page 1 has its own layout:

| Element | Position | Font |
|---|---|---|
| `SAVED` | `x=130`, `y=40` | `FONT_XTINY`, green |
| total time | `x=130`, `y=78` | numeric |
| line | `y=92` | — |
| ascents row | `y=115`: white arrow with a shaft (as in the mode header, center `x=61`), `n ascents` `x=76` left-aligned (number white, noun gray), `+X m` `x=204` right-aligned (number white `FONT_TINY`, unit gray `FONT_XTINY`) | `FONT_XTINY` / `FONT_TINY` |
| descents row | `y=141`, analogous; both rows centered in the band between the lines (`y=92`–`154`) and relative to the `x=130` axis, arrow pointing down | — |
| line | `y=154` | — |
| pair `DISTANCE` and `V-MAX` | labels `y=172`, values `y=202`, vertical line `x=130` from `y=154` (reaches the lower horizontal line) to `y=212` | `FONT_XTINY` / numeric |
| footer: number of laps in the FIT | `x=130`, `y=232` | `FONT_XTINY`, gray |

The split into ascents and descents is **the one thing the rotating
summary** on the `FINISHED` screen does not show.

Counted nouns are inflected (Polish has three forms): `1 podejście`, `2 podejścia`, `5 podejść`.
The rule is in `Fmt.plural()`; without it the app would write "4 podejść".
English uses two forms (`1 ascent`, `2 ascents`).

### `FINISHED` screen

Instead of the question "finish?" the top 68 pixels are taken by a **rotating summary** —
the question follows from the visible options anyway, and these numbers are not available anywhere else.
The next value every **3 seconds**, in a loop:

| # | Label | Source |
|---|---|---|
| 1 | `ACTIVITY TIME` | `info.timerTime` |
| 2 | `DISTANCE` | `info.elapsedDistance` |
| 3 | `AVG HR` | `info.averageHeartRate` |
| 4 | `CALORIES` | `info.calories` |
| 5 | `ASCENTS` | `info.totalAscent` |
| 6 | `V-MAX` | `info.maxSpeed` |

Label `y=42` (`FONT_XTINY`, gray), value `y=74` (`FONT_TINY`, white).

Order of actions — from the cheapest to the irreversible, as in native activities:

| Item | Icon | Row center |
|---|---|---|
| `RESUME` | play triangle | `y=104` |
| `SAVE` | down arrow over a base | `y=146` |
| `DISCARD` | trash can | `y=188` |

A list like in the Garmin menu, all white: a `4 × 30` marker at `x=50` next to the selected
item, an 18 px icon centered at `x=78`, `FONT_SMALL` text left-aligned from `x=100`.

**`RESUME`** is selected by default: START is also pressed by mistake,
and then the cheapest way out is returning to recording.

The icon says what will happen faster than a read word — and in gloves
and in the frost that is the difference between a mistake and none.

`PAUSED` shows the resume condition outright. Without it, at 3.5 km/h the user
does not know whether the watch has frozen or works as designed.

---

## 6. Transition messages

Full screen, ~2 s, then back to the last viewed data screen.

| Event | Content |
|---|---|
| → DESCENT | black background, white arrow `↓`, `DESCENT`, `SEGMENT n`, `MAX reset` |
| → ASCENT | black background, white arrow `↑`, `ASCENT`, `SEGMENT n`, `Ascent counter reset` |
| Auto-pause | black background, pause icon, `AUTO-PAUSE` (`y=190`), `below 3.0 km/h for 3 s` (`y=214`, gray) |
| Resume | black background, white play icon, current speed **above the icon** (`y=54`, gray), `RESUMED` (`y=190`), mode and segment number (`y=216`, gray) |

Pause and resume icon: circle `r=42` centered at `(130, 112)`, stroke thickness 3.
In the pause two rectangles `8 × 36` at `x=118` and `x=134`, `y=94`. On resume
a triangle `(116, 92) → (154, 112) → (116, 132)`, white.

Mode-change arrow: head 48 × 28 and shaft 18 px wide, together 54 px from `y=44`.
Word `y=140` (`FONT_MEDIUM`), line `y=158` (±58 px, thickness 2, dark gray),
`SEGMENT n` `y=184` (`FONT_SMALL`), note `y=210` (`FONT_XTINY`, gray).
Title `y=190`, first line `y=214`, second line `y=238`.

Threshold texts are **assembled from constants in `Config.mc`**, not hard-coded —
changing a threshold automatically changes what the user sees.

The auto-pause message gives the **reason**. Without a reason the pause looks like the watch freezing.

---

## 7. Transition graph

```
IDLE ──START──► RECORDING        BACK switches ASCENT ⇄ DESCENT; the state does not change
                   │  ▲
  auto-pause       ▼  │  > 4 km/h
  (DESCENT only,   PAUSED
   < 3 km/h for 3 s)

RECORDING / PAUSED ──START──► FINISHED (menu: Resume / Save / Discard)
FINISHED ──Resume──► RECORDING
FINISHED ──BACK──► data screens + pause ring (pause continues) ──START──► RECORDING
FINISHED ──Save────► SUMMARY ──► IDLE        (FIT file saved)
FINISHED ──Discard─► confirmation ──► IDLE
PAUSED / FINISHED ──30 min──► AUTOSAVE ──30 s──► FIT saved ──► SUMMARY
                              AUTOSAVE ──any button──► FINISHED
```

Auto-pause is **the only** transition not triggered by a human, and works
**only in DESCENT mode** — see `AGENTS.md` §8.

## Languages

The firmware selects the language version by the watch language — we do not touch the code.
`resources/strings/strings.xml` is the default version (English, for every language other than Polish),
`resources-pol/strings/strings.xml` — the Polish one. A new string is added to both files.
Nouns with inflection (ascent/descent/lap) have three forms; in English `Few` = `Many`.
