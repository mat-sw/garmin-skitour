#!/usr/bin/env python3
"""Generates a GPX file with a ski-touring scenario to play back in the simulator.

The Connect IQ simulator in "Data Simulation" mode generates its own data stream
and does not let you enter a specific speed. To test the auto-pause hysteresis
you have to give it a file: Data Source -> Data Playback, Load File button.

    python3 tools/make-test-track.py
    # -> bin/test-track.gpx  + printed schedule

The simulator computes speed from the distance between points and the time
difference, and takes altitude from <ele>. One point per second.
"""
import math
import os
import sys
from datetime import datetime, timedelta, timezone

# (duration in seconds, speed km/h, vertical m/s, description, action)
PHASES = [
    (300, 3.0, 0.167, "ascent 3 km/h, +600 m/h", "BACK -> ASCENT (start)"),
    (120, 0.0, 0.0, "stop during ascent", "nothing - auto-pause must NOT trigger"),
    (300, 3.2, 0.167, "ascent continues", "nothing"),
    (300, 30.0, -1.5, "descent 30 km/h", "BACK -> DESCENT"),
    (180, 3.5, -0.1, "descent 3.5 km/h", "nothing - hysteresis, state must NOT flicker"),
    (120, 1.0, -0.02, "descent 1 km/h", "nothing - auto-pause after 3 s"),
    (180, 25.0, -1.2, "descent 25 km/h", "nothing - immediate resume"),
    (300, 3.0, 0.167, "second ascent", "BACK -> ASCENT"),
]

START_LAT = 49.2320          # Tatras, near Kasprowy Wierch
START_LON = 19.9820
START_ELE = 1000.0
METERS_PER_DEGREE_LAT = 111320.0


def build():
    points = []
    lat = START_LAT
    ele = START_ELE
    when = datetime(2026, 2, 14, 8, 0, 0, tzinfo=timezone.utc)

    for duration, kmh, vertical, _, _ in PHASES:
        step = (kmh / 3.6) / METERS_PER_DEGREE_LAT   # degrees of latitude per second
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
           '  <trk><name>Ski Tour - test scenario</name><trkseg>']
    for lat, lon, ele, when in points:
        out.append('    <trkpt lat="%.7f" lon="%.7f"><ele>%.1f</ele><time>%s</time></trkpt>'
                   % (lat, lon, ele, when.strftime("%Y-%m-%dT%H:%M:%SZ")))
    out.append('  </trkseg></trk>')
    out.append('</gpx>')
    open(path, "w").write("\n".join(out) + "\n")


def schedule():
    print("\nSchedule (time since playback start):\n")
    print("  %-9s %-28s %s" % ("TIME", "WHAT HAPPENS", "ACTION"))
    print("  " + "-" * 76)
    t = 0
    for duration, kmh, _, label, action in PHASES:
        print("  %-9s %-28s %s" % ("%02d:%02d" % (t // 60, t % 60), label, action))
        t += duration
    print("  %-9s %-28s" % ("%02d:%02d" % (t // 60, t % 60), "end"))
    print("\n  Total: %d min\n" % (t // 60))


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, "bin")
    if not os.path.isdir(out_dir):
        os.makedirs(out_dir)
    path = os.path.join(out_dir, "test-track.gpx")

    points = build()
    write_gpx(points, path)
    print("Saved: bin/test-track.gpx  (%d points, %d B)"
          % (len(points), os.path.getsize(path)))
    schedule()
