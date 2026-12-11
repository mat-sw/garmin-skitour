# CLAUDE.md

**All instructions for agents are in [`AGENTS.md`](AGENTS.md). Read that file in full
before making your first change in the repo.**

Product scope: [`README.md`](README.md).
Screen layout: [`docs/EKRANY.md`](docs/EKRANY.md).

Four things that are most often forgotten:

1. **Do not guess the API.** Verify every Toybox symbol with `python3 tools/ciq-api.py <symbol>`
   before using it. The FR255 is API level 5.2.0 — not a fēnix.
2. **Commits:** `#<issue-nr> | <description>`, short and substantive, description in English, **no** `Co-Authored-By` trailer.
3. **Iteratively.** Phase by phase, each one compiles (`./tools/build.sh`). No features outside the scope of the README and `docs/`.
4. **No absolute paths** in files tracked by git — the repo is going open source.
   Check with: `./tools/check-privacy.sh`.
