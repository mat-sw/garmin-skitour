#!/usr/bin/env bash
# Kompilacja aplikacji na urządzenie docelowe.
#   ./tools/build.sh            # debug
#   ./tools/build.sh --release  # wersja do publikacji
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "${CIQ_DEVELOPER_KEY:-}" ]] || {
  echo "Brak klucza dewelopera. Ustaw CIQ_DEVELOPER_KEY w .env.local." >&2; exit 1; }

MODE_FLAGS=(-w -l 2)
[[ "${1:-}" == "--release" ]] && MODE_FLAGS+=(-r)

mkdir -p "$REPO_ROOT/bin"
"$CIQ_SDK_HOME/bin/monkeyc" \
  -f "$REPO_ROOT/monkey.jungle" \
  -d "$CIQ_DEVICE" \
  -o "$REPO_ROOT/bin/SkiTour.prg" \
  -y "$CIQ_DEVELOPER_KEY" \
  "${MODE_FLAGS[@]}"

echo "OK → bin/SkiTour.prg (${CIQ_DEVICE})"
