#!/usr/bin/env bash
# Shared configuration for the scripts in tools/. Do not run directly.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# .env.local holds DEFAULT VALUES. Variables set in the environment
# (e.g. CIQ_AUTOPAUSE=on ./tools/build.sh) take precedence — otherwise a command-line
# override would be silently ignored, because the file would overwrite the environment.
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
  echo ".env.local not found — copy the template:  cp .env.example .env.local" >&2
  exit 1
fi

for _override in ${_ENV_OVERRIDES+"${_ENV_OVERRIDES[@]}"}; do
  declare "${_override%%=*}=${_override#*=}"
done
unset _var _override _ENV_OVERRIDES

CIQ_DEVICE="${CIQ_DEVICE:-fr255}"

# SDK: from .env.local, otherwise from current-sdk.cfg (macOS or Linux/Windows).
# An empty CIQ_SDK_HOME in .env.local is valid and means auto-detection.
CIQ_SDK_HOME_CANDIDATES=""
if [[ -z "${CIQ_SDK_HOME:-}" ]]; then
  for cfg in "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" \
             "$HOME/.Garmin/ConnectIQ/current-sdk.cfg"; do
    CIQ_SDK_HOME_CANDIDATES="${CIQ_SDK_HOME_CANDIDATES}${cfg}; "
    [[ -f "$cfg" ]] && { CIQ_SDK_HOME="$(cat "$cfg")"; break; }
  done
fi
# current-sdk.cfg ends with a slash. Without trimming, every composed path
# contains "//", which breaks pattern matching (pgrep) and confuses messages.
CIQ_SDK_HOME="${CIQ_SDK_HOME%/}"

if [[ -z "${CIQ_SDK_HOME:-}" ]]; then
  echo "SDK not found." >&2
  echo "  Checked: ${CIQ_SDK_HOME_CANDIDATES}" >&2
  echo "  Set CIQ_SDK_HOME in .env.local to the SDK directory." >&2
  exit 1
fi

if [[ ! -x "$CIQ_SDK_HOME/bin/monkeyc" ]]; then
  echo "CIQ_SDK_HOME points to a directory without the compiler:" >&2
  echo "  $CIQ_SDK_HOME" >&2
  echo "  No executable bin/monkeyc found." >&2
  exit 1
fi

export REPO_ROOT CIQ_SDK_HOME CIQ_DEVICE

# Enable with CIQ_VERBOSE=1 when something is not working and you need to see what the script sees.
if [[ "${CIQ_VERBOSE:-0}" == "1" ]]; then
  echo "SDK    : $CIQ_SDK_HOME" >&2
  echo "Device : $CIQ_DEVICE" >&2
  echo "Key    : ${CIQ_DEVELOPER_KEY:-<unset>}" >&2
fi
