#!/usr/bin/env bash
# Wspólna konfiguracja dla skryptów w tools/. Nie uruchamiaj bezpośrednio.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# .env.local jest plikiem WARTOŚCI DOMYŚLNYCH. Zmienne podane w środowisku
# (np. CIQ_AUTOPAUSE=on ./tools/build.sh) mają pierwszeństwo — inaczej wywołanie
# z linii poleceń byłoby po cichu ignorowane, bo plik nadpisywałby środowisko.
_ENV_OVERRIDES=()
for _var in CIQ_AUTOPAUSE CIQ_DEVICE CIQ_SDK_HOME CIQ_DEVELOPER_KEY; do
  if [[ -n "${!_var:-}" ]]; then
    _ENV_OVERRIDES+=("$_var=${!_var}")
  fi
done

if [[ -f "$REPO_ROOT/.env.local" ]]; then
  # shellcheck disable=SC1091
  source "$REPO_ROOT/.env.local"
else
  echo "Brak .env.local — skopiuj szablon:  cp .env.example .env.local" >&2
  exit 1
fi

for _override in ${_ENV_OVERRIDES+"${_ENV_OVERRIDES[@]}"}; do
  declare "${_override%%=*}=${_override#*=}"
done
unset _var _override _ENV_OVERRIDES

CIQ_DEVICE="${CIQ_DEVICE:-fr255}"

# SDK: z .env.local, inaczej z current-sdk.cfg (macOS albo Linux/Windows).
# Pusta wartość CIQ_SDK_HOME w .env.local jest poprawna i oznacza autodetekcję.
CIQ_SDK_HOME_CANDIDATES=""
if [[ -z "${CIQ_SDK_HOME:-}" ]]; then
  for cfg in "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" \
             "$HOME/.Garmin/ConnectIQ/current-sdk.cfg"; do
    CIQ_SDK_HOME_CANDIDATES="${CIQ_SDK_HOME_CANDIDATES}${cfg}; "
    [[ -f "$cfg" ]] && { CIQ_SDK_HOME="$(cat "$cfg")"; break; }
  done
fi
# current-sdk.cfg kończy się ukośnikiem. Bez obcięcia każda złożona ścieżka
# zawiera "//", co psuje dopasowania wzorców (pgrep) i myli komunikaty.
CIQ_SDK_HOME="${CIQ_SDK_HOME%/}"

if [[ -z "${CIQ_SDK_HOME:-}" ]]; then
  echo "Nie znaleziono SDK." >&2
  echo "  Sprawdzono: ${CIQ_SDK_HOME_CANDIDATES}" >&2
  echo "  Ustaw CIQ_SDK_HOME w .env.local na katalog SDK." >&2
  exit 1
fi

if [[ ! -x "$CIQ_SDK_HOME/bin/monkeyc" ]]; then
  echo "CIQ_SDK_HOME wskazuje katalog bez kompilatora:" >&2
  echo "  $CIQ_SDK_HOME" >&2
  echo "  Brak wykonywalnego pliku bin/monkeyc." >&2
  exit 1
fi

export REPO_ROOT CIQ_SDK_HOME CIQ_DEVICE

# Włącz przez CIQ_VERBOSE=1, gdy coś nie działa i trzeba zobaczyć, co skrypt widzi.
if [[ "${CIQ_VERBOSE:-0}" == "1" ]]; then
  echo "SDK    : $CIQ_SDK_HOME" >&2
  echo "Device : $CIQ_DEVICE" >&2
  echo "Klucz  : ${CIQ_DEVELOPER_KEY:-<nieustawiony>}" >&2
fi
