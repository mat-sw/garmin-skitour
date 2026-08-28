#!/usr/bin/env bash
# Wspólna konfiguracja dla skryptów w tools/. Nie uruchamiaj bezpośrednio.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "$REPO_ROOT/.env.local" ]]; then
  # shellcheck disable=SC1091
  source "$REPO_ROOT/.env.local"
else
  echo "Brak .env.local — skopiuj szablon:  cp .env.example .env.local" >&2
  exit 1
fi

CIQ_DEVICE="${CIQ_DEVICE:-fr255}"

# SDK: z .env.local, inaczej z current-sdk.cfg (macOS albo Linux/Windows).
if [[ -z "${CIQ_SDK_HOME:-}" ]]; then
  for cfg in "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" \
             "$HOME/.Garmin/ConnectIQ/current-sdk.cfg"; do
    [[ -f "$cfg" ]] && { CIQ_SDK_HOME="$(cat "$cfg")"; break; }
  done
fi
# current-sdk.cfg kończy się ukośnikiem. Bez obcięcia każda złożona ścieżka
# zawiera "//", co psuje dopasowania wzorców (pgrep) i myli komunikaty.
CIQ_SDK_HOME="${CIQ_SDK_HOME%/}"

[[ -n "${CIQ_SDK_HOME:-}" && -x "$CIQ_SDK_HOME/bin/monkeyc" ]] || {
  echo "Nie znaleziono SDK. Ustaw CIQ_SDK_HOME w .env.local." >&2; exit 1; }

export REPO_ROOT CIQ_SDK_HOME CIQ_DEVICE
