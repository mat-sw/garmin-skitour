# Contributing

Thanks for your interest in Ski Tour! This guide explains how to report a problem, suggest
a change or send code.

## Reporting a bug

Open an [issue](../../issues) and include:

- the **watch model** and its **firmware version** (Settings → System → About),
- the **watch language** (the UI is English, or Polish when the watch is set to Polish),
- what you did, what you expected and what happened instead,
- for crashes: the `CIQ_LOG` / `ERA` crash report from the watch, if you have it
  (`GARMIN/APPS/LOGS/CIQ_LOG.YML` on the watch storage),
- a screenshot or a photo of the screen if it is a layout problem (text cut off, overlapping
  elements).

The app is developed against the Forerunner 255. Reports from other watches are welcome, but
please say clearly which one you use — see *Device support* in the [README](README.md).

## Suggesting a feature

Open an issue **before** writing code. Describe the situation on the mountain, not only the
feature ("with gloves on I cannot …"). The app intentionally stays small: a change has to earn
its place on a screen that is read at a glance, in cold and in gloves. Please check
[`docs/EKRANY.md`](docs/EKRANY.md) for the reasoning behind the current screens — many
"missing" things (a separate speed screen, pace in min/km, a lap entry in the menu) were left
out on purpose.

## Sending code

1. Fork the repository and create a branch from `main`.
2. Set up the project following [Development in the README](README.md#development)
   (Connect IQ SDK 9.2+, a developer key kept **outside** the repo, `.env.local`).
3. Read [`AGENTS.md`](AGENTS.md) — it is the working contract for this repository (state
   machine invariants, battery rules, file layout) and applies to humans too.
4. Make the change. Keep it focused: one coherent change per pull request, no drive-by
   refactoring.
5. Check it:
   - `./tools/build.sh` compiles without errors **or warnings**,
   - run the app in the simulator (`./tools/sim.sh`) and go through the screens you touched,
     in **both modes** (ASCENT / DESCENT) and, for text changes, **both languages**
     (*Settings → Language* in the simulator),
   - `./tools/check-privacy.sh` is clean (no absolute paths, user names or keys),
   - scenarios from [`docs/TESTY.md`](docs/TESTY.md) that your change can affect.
6. Open a pull request describing what changed and why, and how you checked it. Screenshots
   from the simulator are very helpful for UI changes.

### Rules worth knowing up front

- **Do not guess the Connect IQ API.** Verify every Toybox symbol with
  `python3 tools/ciq-api.py <symbol>` — the API differs between watch models. The app targets
  API level 5.2.
- **Layout is pixel-exact.** Coordinates live in `source/Config.mc` and are documented in
  `docs/EKRANY.md`; if you change a number, update the document. Never assume a font height —
  measure it.
- **Strings:** every user-visible text goes to `resources/strings/strings.xml` (English,
  default) **and** `resources-pol/strings/strings.xml` (Polish). If you do not speak Polish,
  say so in the pull request and the maintainer will add the translation. Check that new text
  fits the round screen.
- **Battery:** no work in the draw path that is not needed; see `AGENTS.md` §9.
- **No secrets, no machine-specific paths** in tracked files.

### Commit messages

`#<issue-number> | <short description in English>` — for example
`#12 | Reset max speed when entering a DESCENT segment`. Leave the number out if the commit
does not belong to an issue. Say what and why, not "fix" or "update".

## Code of conduct

Be kind and assume good intent. Technical disagreement is fine; personal attacks are not.

## License

By contributing you agree that your contribution is licensed under the [MIT License](LICENSE).
