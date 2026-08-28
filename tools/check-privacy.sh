#!/usr/bin/env bash
# Skanuje pliki ŚLEDZONE PRZEZ GIT w poszukiwaniu danych, których nie chcemy
# w publicznym repozytorium: ścieżek bezwzględnych, nazwy użytkownika, kluczy.
#
#   ./tools/check-privacy.sh
#
# Podłączenie jako hook przed commitem:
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

scan "Ścieżka bezwzględna do katalogu domowego" '/Users/[A-Za-z0-9._-]+|/home/[A-Za-z0-9._-]+|[A-Z]:\\\\Users\\\\'
scan "Nazwa użytkownika systemu (${USER:-?})" "\\b${USER:-__none__}\\b"
scan "Materiał klucza prywatnego" 'BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY'
scan "Możliwy klucz/token" '(gh[pousr]_[A-Za-z0-9]{16,}|AKIA[0-9A-Z]{16})'

if [[ $FOUND -eq 0 ]]; then
  echo "check-privacy: czysto — brak ścieżek bezwzględnych i sekretów w plikach śledzonych."
else
  echo "check-privacy: ZNALEZIONO wpisy do usunięcia przed upublicznieniem repozytorium." >&2
  exit 1
fi
