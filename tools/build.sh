#!/usr/bin/env bash
# Kompilacja aplikacji na urządzenie docelowe.
#   ./tools/build.sh            # debug
#   ./tools/build.sh --release  # wersja do publikacji
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

[[ -f "${CIQ_DEVELOPER_KEY:-}" ]] || {
  echo "Brak klucza dewelopera. Ustaw CIQ_DEVELOPER_KEY w .env.local." >&2; exit 1; }

RELEASE=0
[[ "${1:-}" == "--release" ]] && RELEASE=1

MODE_FLAGS=(-w -l 2)
[[ $RELEASE -eq 1 ]] && MODE_FLAGS+=(-r)

# Auto-pauza: domyślnie wyłączona w buildzie debug, włączona w release.
# W kodzie istnieją dwa warianty Config.autoPauseApplies() - wykluczamy jeden z nich.
case "${CIQ_AUTOPAUSE:-auto}" in
  on)   AUTOPAUSE_EXCLUDE="autopauseDev";  AUTOPAUSE_STATE="włączona (wymuszona)" ;;
  off)  AUTOPAUSE_EXCLUDE="autopauseProd"; AUTOPAUSE_STATE="WYŁĄCZONA (wymuszona)" ;;
  auto)
    if [[ $RELEASE -eq 1 ]]; then
      AUTOPAUSE_EXCLUDE="autopauseDev";  AUTOPAUSE_STATE="włączona (release)"
    else
      AUTOPAUSE_EXCLUDE="autopauseProd"; AUTOPAUSE_STATE="WYŁĄCZONA (debug)"
    fi
    ;;
  *) echo "CIQ_AUTOPAUSE musi być on, off albo auto — jest: $CIQ_AUTOPAUSE" >&2; exit 1 ;;
esac

# Adnotacje wyklucza się wyłącznie przez plik jungle: opcja -x jest przestarzała
# i niekompatybilna z -f. Generowany plik trafia do bin/, poza repozytorium.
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
echo "Auto-pauza: ${AUTOPAUSE_STATE}"
