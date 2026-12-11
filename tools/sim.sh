#!/usr/bin/env bash
# Starts the Connect IQ simulator (if not running) and loads the app into it.
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "$REPO_ROOT/bin/SkiTour.prg" ]] || "$REPO_ROOT/tools/build.sh"

# Detect by the full path of the SDK binary — the bare name "simulator" appears
# in the command lines of completely unrelated programs.
SIM_BIN="$CIQ_SDK_HOME/bin/ConnectIQ.app/Contents/MacOS/simulator"
[[ -x "$SIM_BIN" ]] || SIM_BIN="$CIQ_SDK_HOME/bin/simulator"

if pgrep -f "$SIM_BIN" >/dev/null 2>&1; then
  echo "Simulator is already running."
else
  echo "Starting the simulator…"
  "$CIQ_SDK_HOME/bin/connectiq" >/dev/null 2>&1 &
  for _ in $(seq 1 30); do
    pgrep -f "$SIM_BIN" >/dev/null 2>&1 && break
    sleep 1
  done
  pgrep -f "$SIM_BIN" >/dev/null 2>&1 || {
    echo "Simulator did not start within 30 s." >&2; exit 1; }
  sleep 3   # the simulator needs a moment to open its control port
fi

echo "Loading bin/SkiTour.prg onto ${CIQ_DEVICE}…"
# monkeydo may stay attached to the simulator and stream System.println output —
# then it does not exit on its own. This is not a hang; press Ctrl+C when done.
#
# Do NOT kill this process from outside (pkill, kill): SIGTERM to monkeydo also stops
# the app in the simulator and the buttons stop responding. Re-running sim.sh
# replaces the app by itself, without cleaning up the previous connection.
"$CIQ_SDK_HOME/bin/monkeydo" "$REPO_ROOT/bin/SkiTour.prg" "$CIQ_DEVICE"
