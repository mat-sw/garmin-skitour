#!/usr/bin/env python3
"""Sprawdza dostepnosc API Connect IQ na Forerunner 255 w lokalnej dokumentacji SDK.

Uzycie:
    python3 tools/ciq-api.py addLap
    python3 tools/ciq-api.py Session.addLap        # zawez do pliku zawierajacego "Session"
    python3 tools/ciq-api.py SPORT_CROSS_COUNTRY_SKIING
    python3 tools/ciq-api.py --list Toybox/ActivityRecording

Zrodlo prawdy: katalog doc/ zainstalowanego SDK (sekcje "Since" i "Supported Devices").
Sciezke SDK ustala, w kolejnosci:
    1. zmienna srodowiskowa CIQ_SDK_HOME
    2. ~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg   (macOS)
    3. ~/.Garmin/ConnectIQ/current-sdk.cfg                             (Linux/Windows)
"""
import html
import os
import re
import sys

DEVICE = "Forerunner® 255"
CFG_CANDIDATES = [
    "~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg",
    "~/.Garmin/ConnectIQ/current-sdk.cfg",
]


def sdk_doc_root():
    root = os.environ.get("CIQ_SDK_HOME")
    if not root:
        for cand in CFG_CANDIDATES:
            path = os.path.expanduser(cand)
            if os.path.exists(path):
                root = open(path).read().strip()
                break
    if not root:
        sys.exit("Nie znaleziono SDK. Ustaw CIQ_SDK_HOME na katalog SDK.")
    doc = os.path.join(root, "doc")
    if not os.path.isdir(doc):
        sys.exit("Nie znaleziono doc/ w SDK: %s" % root)
    return doc


def strip_tags(s):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s))).strip()


def html_files(doc, cls):
    for dirpath, _, files in os.walk(doc):
        for fn in files:
            if not fn.endswith(".html"):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, doc)
            if cls and cls.lower() not in rel.lower():
                continue
            yield rel, open(path, encoding="utf-8", errors="replace").read()


def scan_members(doc, cls, member):
    """Metody i pola: <h3 class="signature" id="NAME-kind">."""
    pat = re.compile(r'<h3 class="signature" id="(%s)-'
                     r'(instance_function|module_function|var|class)">'
                     % re.escape(member))
    hits = []
    for rel, body in html_files(doc, cls):
        for m in pat.finditer(body):
            nxt = body.find('class="signature"', m.end())
            chunk = body[m.start():nxt if nxt > 0 else len(body)]
            since = re.search(r'class="since"><p>(.*?)</p>', chunk, re.S)
            devs = re.search(r'class="supported_devices"[^>]*>(.*?)</ul>', chunk, re.S)
            sig = re.search(r'class="signature"[^>]*>(.*?)</h3>', chunk, re.S)
            hits.append({
                "file": rel,
                "sig": strip_tags(sig.group(1)) if sig else member,
                "since": strip_tags(since.group(1)) if since else "?",
                "devices": devs.group(1) if devs else None,
                "note": None,
            })
    return hits


def scan_constants(doc, cls, member):
    """Stale enum: <tr class="enumTable..." id="NAME-const"> z komorkami tabeli."""
    pat = re.compile(r'id="(%s)-const">(.*?)</tr>' % re.escape(member), re.S)
    hits = []
    for rel, body in html_files(doc, cls):
        for m in pat.finditer(body):
            cells = [strip_tags(c) for c in
                     re.findall(r'<td class="enumTableCell">(.*?)</td>', m.group(2), re.S)]
            hits.append({
                "file": rel,
                "sig": "%s = %s" % (cells[0], cells[1]) if len(cells) > 1 else member,
                "since": cells[2] if len(cells) > 2 else "?",
                "devices": None,
                "note": cells[3] if len(cells) > 3 and cells[3] else None,
            })
    return hits


def report(hits, symbol):
    if not hits:
        print("BRAK: '%s' nie wystepuje w dokumentacji SDK." % symbol)
        print("      Nie uzywaj tego API. Sprawdz nazwe albo znajdz alternatywe.")
        return 1
    seen = set()
    for h in hits:
        key = (h["file"], h["sig"])
        if key in seen:
            continue
        seen.add(key)
        if h["devices"] is None:
            verdict = "OK (brak listy urzadzen)"
        elif ("<li>%s</li>" % DEVICE) in h["devices"]:
            verdict = "OK (fr255 na liscie Supported Devices)"
        else:
            verdict = "NIEDOSTEPNE NA fr255"
        print(h["sig"])
        print("  plik   : %s" % h["file"])
        print("  since  : %s" % h["since"])
        print("  fr255  : %s" % verdict)
        if h["note"]:
            print("  uwaga  : %s" % h["note"])
            print("           (dla stalych sprzetowych sprawdz tez profil urzadzenia")
            print("            w Devices/fr255/simulator.json)")
        print()
    return 0


def list_module(doc, mod):
    base = os.path.join(doc, mod)
    if os.path.isdir(base):
        for fn in sorted(os.listdir(base)):
            print(os.path.join(mod, fn))
        return 0
    if os.path.exists(base + ".html"):
        body = open(base + ".html", encoding="utf-8", errors="replace").read()
        for i in sorted(set(re.findall(
                r'id="([A-Za-z0-9_]+)-'
                r'(?:instance_function|module_function|var|const|class)"', body))):
            print(i)
        return 0
    sys.exit("Nie znaleziono modulu: %s" % mod)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    doc = sdk_doc_root()
    if sys.argv[1] == "--list":
        sys.exit(list_module(doc, sys.argv[2]))
    symbol = sys.argv[1]
    cls, _, member = symbol.rpartition(".")
    hits = scan_members(doc, cls, member) + scan_constants(doc, cls, member)
    sys.exit(report(hits, symbol))
