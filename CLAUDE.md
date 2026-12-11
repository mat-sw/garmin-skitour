# CLAUDE.md

**Wszystkie instrukcje dla agentów są w [`AGENTS.md`](AGENTS.md). Przeczytaj ten plik w całości
przed pierwszą zmianą w repo.**

Zakres produktu: [`README.md`](README.md).
Układ ekranów: [`docs/EKRANY.md`](docs/EKRANY.md).

Cztery rzeczy, o których zapomina się najczęściej:

1. **Nie zgaduj API.** Każdy symbol Toybox weryfikuj przez `python3 tools/ciq-api.py <symbol>`
   przed użyciem. FR255 to API level 5.2.0 — nie fēnix.
2. **Commity:** `#<nr-issue> | <opis>`, krótko i treściwie, **bez** stopki `Co-Authored-By`.
3. **Iteracyjnie.** Faza po fazie, każda się kompiluje (`./tools/build.sh`). Bez funkcji spoza zakresu z README i `docs/`.
4. **Bez ścieżek bezwzględnych** w plikach śledzonych przez git — repo ma trafić do open source.
   Sprawdzenie: `./tools/check-privacy.sh`.
