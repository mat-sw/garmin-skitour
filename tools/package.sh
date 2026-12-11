#!/usr/bin/env bash
# Builds the .iq package for the Connect IQ store: a release build for ALL products
# listed in manifest.xml (monkeyc -e), with the same auto-pause setting as
# `build.sh --release`.
#   ./tools/package.sh          # -> bin/SkiTour.iq
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "${CIQ_DEVELOPER_KEY:-}" ]] || {
  echo "Developer key missing. Set CIQ_DEVELOPER_KEY in .env.local." >&2; exit 1; }

# A store build must ship auto-pause enabled (AGENTS.md §8), whatever .env.local says.
mkdir -p "$REPO_ROOT/bin"
GENERATED_JUNGLE="$REPO_ROOT/bin/autopause.jungle"
printf 'base.excludeAnnotations = autopauseDev\n' > "$GENERATED_JUNGLE"

"$CIQ_SDK_HOME/bin/monkeyc" \
  -e -r -w -l 2 \
  -f "$REPO_ROOT/monkey.jungle;$GENERATED_JUNGLE" \
  -o "$REPO_ROOT/bin/SkiTour.iq" \
  -y "$CIQ_DEVELOPER_KEY"

echo "OK → bin/SkiTour.iq (all products from manifest.xml, release, auto-pause ON)"
echo "Upload it at https://apps.garmin.com/developer/ — keep the same developer key for every update."
