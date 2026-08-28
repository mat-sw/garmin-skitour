#!/usr/bin/env bash
# Uruchamia symulator (jeśli nie działa) i wgrywa do niego zbudowaną aplikację.
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "$REPO_ROOT/bin/SkiTour.prg" ]] || "$REPO_ROOT/tools/build.sh"

pgrep -f "ConnectIQ.app|simulator" >/dev/null 2>&1 || {
  echo "Uruchamiam symulator…"
  "$CIQ_SDK_HOME/bin/connectiq" >/dev/null 2>&1 &
  sleep 4
}

"$CIQ_SDK_HOME/bin/monkeydo" "$REPO_ROOT/bin/SkiTour.prg" "$CIQ_DEVICE"
