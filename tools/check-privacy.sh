#!/usr/bin/env bash
# Scans GIT-TRACKED files for data we do not want in a public repository:
# absolute paths, the system username, keys.
#
#   ./tools/check-privacy.sh
#
# Install as a pre-commit hook:
#   ln -s ../../tools/check-privacy.sh .git/hooks/pre-commit
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

SELF="tools/check-privacy.sh"
FOUND=0

scan() {
  local label="$1" pattern="$2"
  local hits
  hits="$(git ls-files -z | grep -zZv "^$SELF$" \
          | xargs -0 grep -nIE "$pattern" 2>/dev/null)" || true
  if [[ -n "$hits" ]]; then
    echo "── $label"
    echo "$hits" | sed 's/^/   /'
    echo
    FOUND=1
  fi
}

scan "Absolute path to a home directory" '/Users/[A-Za-z0-9._-]+|/home/[A-Za-z0-9._-]+|[A-Z]:\\\\Users\\\\'
scan "System username (${USER:-?})" "\\b${USER:-__none__}\\b"
scan "Private key material" 'BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY'
scan "Possible key/token" '(gh[pousr]_[A-Za-z0-9]{16,}|AKIA[0-9A-Z]{16})'

if [[ $FOUND -eq 0 ]]; then
  echo "check-privacy: clean — no absolute paths or secrets in tracked files."
else
  echo "check-privacy: FOUND entries to remove before making the repository public." >&2
  exit 1
fi
