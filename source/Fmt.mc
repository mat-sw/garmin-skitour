import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

//! Formatting values into the form shown on screen.
//!
//! Inside the app we keep SI units (meters, m/s, milliseconds) and convert only here,
//! at draw time. Every Activity.Info field can be null, so every function accepts null
//! and returns PLACEHOLDER — the view doesn't have to check.
module Fmt {

    //! Shown instead of a value the device doesn't know yet.
    const PLACEHOLDER = "--";

    const MS_PER_SECOND = 1000;
    const SECONDS_PER_MINUTE = 60;
    const SECONDS_PER_HOUR = 3600;
    const METERS_PER_KM = 1000.0;
    const MPS_TO_KMH = 3.6;

    //! Duration: "mm:ss" under an hour, "h:mm:ss" above.
    function duration(milliseconds as Number?) as String {
        if (milliseconds == null) {
            return PLACEHOLDER;
        }
        var total = milliseconds / MS_PER_SECOND;
        var hours = total / SECONDS_PER_HOUR;
        var minutes = (total % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE;
        var seconds = total % SECONDS_PER_MINUTE;
        if (hours > 0) {
            return hours.format("%d") + ":" + minutes.format("%02d")
                + ":" + seconds.format("%02d");
        }
        return minutes.format("%02d") + ":" + seconds.format("%02d");
    }

    //! Distance from meters to kilometers with one decimal place.
    function km(meters as Float?) as String {
        if (meters == null) {
            return PLACEHOLDER;
        }
        return (meters / METERS_PER_KM).format("%.1f");
    }

    //! Speed from m/s to km/h with one decimal place.
    function kmh(metersPerSecond as Float?) as String {
        if (metersPerSecond == null) {
            return PLACEHOLDER;
        }
        return (metersPerSecond * MPS_TO_KMH).format("%.1f");
    }

    //! Altitude or elevation gain, whole meters.
    function meters(value as Numeric?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return value.format("%d");
    }

    //! Elevation gain upward: "+624".
    function gain(value as Numeric?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return "+" + value.toNumber().format("%d");
    }

    //! Elevation loss downward: "-482". Activity.Info reports totalDescent as a positive
    //! value, we add the sign here.
    //!
    //! We use a hyphen, not the typographic minus — U+2212 has no glyph in the fr255 font
    //! and renders as an empty rectangle (docs/EKRANY.md).
    function loss(value as Numeric?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return "-" + value.toNumber().abs().format("%d");
    }

    function integer(value as Number?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return value.format("%d");
    }

    //! Wall-clock time of a moment in time, e.g. for the start of the activity.
    function clockAt(moment as Time.Moment?) as String {
        if (moment == null) {
            return PLACEHOLDER;
        }
        var when = Gregorian.info(moment, Time.FORMAT_SHORT);
        return when.hour.format("%02d") + ":" + when.min.format("%02d");
    }

    //! Time as "h:mm" — for values where seconds don't matter,
    //! like the time remaining until dusk.
    function hoursMinutes(totalSeconds as Number?) as String {
        if (totalSeconds == null) {
            return PLACEHOLDER;
        }
        var hours = totalSeconds / SECONDS_PER_HOUR;
        var minutes = (totalSeconds % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE;
        return hours.format("%d") + ":" + minutes.format("%02d");
    }

    //! Polish noun inflection after a numeral: 1 podejście, 2 podejścia,
    //! 5 podejść. Without it the app would write „4 podejść”.
    function plural(count as Number, one as String, few as String,
                    many as String) as String {
        if (count == 1) {
            return one;
        }
        var lastTwo = count % 100;
        var last = count % 10;
        if (last >= 2 && last <= 4 && !(lastTwo >= 12 && lastTwo <= 14)) {
            return few;
        }
        return many;
    }

    function seconds(value as Number) as String {
        return value.format("%d") + " s";
    }
}
