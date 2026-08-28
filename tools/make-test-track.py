#!/usr/bin/env python3
"""Generuje plik GPX ze scenariuszem ski-tourowym do odtworzenia w symulatorze.

Symulator Connect IQ w trybie "Data Simulation" generuje wlasny strumien danych
i nie pozwala wpisac konkretnej predkosci. Zeby przetestowac histereze auto-pauzy
trzeba mu podac plik: Data Source -> Data Playback, przycisk Load File.

    python3 tools/make-test-track.py
    # -> bin/test-track.gpx  + wypisany harmonogram

Predkosc symulator wylicza z odleglosci miedzy punktami i roznicy czasu,
wysokosc bierze z <ele>. Punkty co sekunde.
"""
import math
import os
import sys
from datetime import datetime, timedelta, timezone

# (czas trwania w sekundach, predkosc km/h, pionowo m/s, opis, co zrobic)
PHASES = [
    (300, 3.0, 0.167, "podejscie 3 km/h, +600 m/h", "BACK -> ASCENT (start)"),
    (120, 0.0, 0.0, "postoj na podejsciu", "nic - auto-pauza NIE moze zadzialac"),
    (300, 3.2, 0.167, "podejscie dalej", "nic"),
    (300, 30.0, -1.5, "zjazd 30 km/h", "BACK -> DESCENT"),
    (180, 3.5, -0.1, "zjazd 3,5 km/h", "nic - histereza, stan NIE moze migotac"),
    (120, 1.0, -0.02, "zjazd 1 km/h", "nic - auto-pauza po 3 s"),
    (180, 25.0, -1.2, "zjazd 25 km/h", "nic - natychmiastowe wznowienie"),
    (300, 3.0, 0.167, "podejscie drugie", "BACK -> ASCENT"),
]

START_LAT = 49.2320          # Tatry, okolice Kasprowego
START_LON = 19.9820
START_ELE = 1000.0
METERS_PER_DEGREE_LAT = 111320.0


def build():
    points = []
    lat = START_LAT
    ele = START_ELE
    when = datetime(2026, 2, 14, 8, 0, 0, tzinfo=timezone.utc)

    for duration, kmh, vertical, _, _ in PHASES:
        step = (kmh / 3.6) / METERS_PER_DEGREE_LAT   # stopnie szerokosci na sekunde
        for _ in range(duration):
            points.append((lat, START_LON, ele, when))
            lat += step
            ele += vertical
            when += timedelta(seconds=1)
    return points


def write_gpx(points, path):
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<gpx version="1.1" creator="ski-tour make-test-track"',
           '     xmlns="http://www.topografix.com/GPX/1/1">',
           '  <trk><name>Ski Tour - scenariusz testowy</name><trkseg>']
    for lat, lon, ele, when in points:
        out.append('    <trkpt lat="%.7f" lon="%.7f"><ele>%.1f</ele><time>%s</time></trkpt>'
                   % (lat, lon, ele, when.strftime("%Y-%m-%dT%H:%M:%SZ")))
    out.append('  </trkseg></trk>')
    out.append('</gpx>')
    open(path, "w").write("\n".join(out) + "\n")


def schedule():
    print("\nHarmonogram (czas od startu odtwarzania):\n")
    print("  %-9s %-28s %s" % ("CZAS", "CO SIE DZIEJE", "CO ZROBIC"))
    print("  " + "-" * 76)
    t = 0
    for duration, kmh, _, label, action in PHASES:
        print("  %-9s %-28s %s" % ("%02d:%02d" % (t // 60, t % 60), label, action))
        t += duration
    print("  %-9s %-28s" % ("%02d:%02d" % (t // 60, t % 60), "koniec"))
    print("\n  Lacznie: %d min\n" % (t // 60))


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, "bin")
    if not os.path.isdir(out_dir):
        os.makedirs(out_dir)
    path = os.path.join(out_dir, "test-track.gpx")

    points = build()
    write_gpx(points, path)
    print("Zapisano: bin/test-track.gpx  (%d punktow, %d B)"
          % (len(points), os.path.getsize(path)))
    schedule()
