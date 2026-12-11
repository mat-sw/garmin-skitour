#!/usr/bin/env bash
# Compiles the app for the target device.
#   ./tools/build.sh            # debug
#   ./tools/build.sh --release  # release build
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "${CIQ_DEVELOPER_KEY:-}" ]] || {
  echo "Developer key missing. Set CIQ_DEVELOPER_KEY in .env.local." >&2; exit 1; }

RELEASE=0
[[ "${1:-}" == "--release" ]] && RELEASE=1

MODE_FLAGS=(-w -l 2)
[[ $RELEASE -eq 1 ]] && MODE_FLAGS+=(-r)

# Auto-pause: off by default in debug builds, on in release.
# The code has two variants of Config.autoPauseApplies() - we exclude one of them.
case "${CIQ_AUTOPAUSE:-auto}" in
  on)   AUTOPAUSE_EXCLUDE="autopauseDev";  AUTOPAUSE_STATE="ON (forced)" ;;
  off)  AUTOPAUSE_EXCLUDE="autopauseProd"; AUTOPAUSE_STATE="OFF (forced)" ;;
  auto)
    if [[ $RELEASE -eq 1 ]]; then
      AUTOPAUSE_EXCLUDE="autopauseDev";  AUTOPAUSE_STATE="ON (release)"
    else
      AUTOPAUSE_EXCLUDE="autopauseProd"; AUTOPAUSE_STATE="OFF (debug)"
    fi
    ;;
  *) echo "CIQ_AUTOPAUSE must be on, off or auto — got: $CIQ_AUTOPAUSE" >&2; exit 1 ;;
esac

# Annotations can only be excluded via a jungle file: the -x option is deprecated
# and incompatible with -f. The generated file goes to bin/, outside the repository.
mkdir -p "$REPO_ROOT/bin"
GENERATED_JUNGLE="$REPO_ROOT/bin/autopause.jungle"
printf 'base.excludeAnnotations = %s\n' "$AUTOPAUSE_EXCLUDE" > "$GENERATED_JUNGLE"
"$CIQ_SDK_HOME/bin/monkeyc" \
  -f "$REPO_ROOT/monkey.jungle;$GENERATED_JUNGLE" \
  -d "$CIQ_DEVICE" \
  -o "$REPO_ROOT/bin/SkiTour.prg" \
  -y "$CIQ_DEVELOPER_KEY" \
  "${MODE_FLAGS[@]}"

echo "OK → bin/SkiTour.prg (${CIQ_DEVICE})"
echo "Auto-pause: ${AUTOPAUSE_STATE}"
