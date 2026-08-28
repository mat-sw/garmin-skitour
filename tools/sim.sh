#!/usr/bin/env bash
# Uruchamia symulator Connect IQ (jeśli nie działa) i wgrywa do niego aplikację.
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "$REPO_ROOT/bin/SkiTour.prg" ]] || "$REPO_ROOT/tools/build.sh"

# Wykrywanie po pełnej ścieżce binarki SDK — sama nazwa "simulator" występuje
# w wierszach poleceń zupełnie niezwiązanych programów.
SIM_BIN="$CIQ_SDK_HOME/bin/ConnectIQ.app/Contents/MacOS/simulator"
[[ -x "$SIM_BIN" ]] || SIM_BIN="$CIQ_SDK_HOME/bin/simulator"

if pgrep -f "$SIM_BIN" >/dev/null 2>&1; then
  echo "Symulator już działa."
else
  echo "Uruchamiam symulator…"
  "$CIQ_SDK_HOME/bin/connectiq" >/dev/null 2>&1 &
  for _ in $(seq 1 30); do
    pgrep -f "$SIM_BIN" >/dev/null 2>&1 && break
    sleep 1
  done
  pgrep -f "$SIM_BIN" >/dev/null 2>&1 || {
    echo "Symulator nie wystartował w ciągu 30 s." >&2; exit 1; }
  sleep 3   # symulator potrzebuje chwili na otwarcie portu sterującego
fi

# Podpięty monkeydo trzyma połączenie sterujące symulatora. Drugi nie zdoła się
# połączyć, więc przed wgraniem zwalniamy poprzedni.
if pgrep -f "$CIQ_SDK_HOME/bin/monkeydo" >/dev/null 2>&1; then
  echo "Zwalniam poprzednie połączenie monkeydo…"
  pkill -f "$CIQ_SDK_HOME/bin/monkeydo" || true
  sleep 1
fi

echo "Wgrywam bin/SkiTour.prg na ${CIQ_DEVICE}…"
# monkeydo bywa podpięty do symulatora i strumieniuje wyjście System.println —
# wtedy nie kończy się sam. To nie jest zawieszenie; przerwij Ctrl+C, gdy skończysz.
# Aplikacja zostaje w symulatorze także po odpięciu.
"$CIQ_SDK_HOME/bin/monkeydo" "$REPO_ROOT/bin/SkiTour.prg" "$CIQ_DEVICE"
