import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

//! Formatowanie wartości do postaci pokazywanej na ekranie.
//!
//! Wewnątrz aplikacji trzymamy jednostki SI (metry, m/s, milisekundy) i przeliczamy
//! dopiero tutaj, przy rysowaniu. Każde pole Activity.Info może być null, więc każda
//! funkcja przyjmuje null i zwraca PLACEHOLDER — widok nie musi tego sprawdzać.
module Fmt {

    //! Pokazywane zamiast wartości, której urządzenie jeszcze nie zna.
    const PLACEHOLDER = "--";

    const MS_PER_SECOND = 1000;
    const SECONDS_PER_MINUTE = 60;
    const SECONDS_PER_HOUR = 3600;
    const METERS_PER_KM = 1000.0;
    const MPS_TO_KMH = 3.6;

    //! Czas trwania: "mm:ss" poniżej godziny, "h:mm:ss" powyżej.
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

    //! Dystans w metrach na kilometry z jednym miejscem po przecinku.
    function km(meters as Float?) as String {
        if (meters == null) {
            return PLACEHOLDER;
        }
        return (meters / METERS_PER_KM).format("%.1f");
    }

    //! Prędkość w m/s na km/h z jednym miejscem po przecinku.
    function kmh(metersPerSecond as Float?) as String {
        if (metersPerSecond == null) {
            return PLACEHOLDER;
        }
        return (metersPerSecond * MPS_TO_KMH).format("%.1f");
    }

    //! Wysokość albo przewyższenie, pełne metry.
    function meters(value as Numeric?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return value.format("%d");
    }

    //! Przewyższenie w górę: "+624".
    function gain(value as Numeric?) as String {
        if (value == null) {
            return PLACEHOLDER;
        }
        return "+" + value.toNumber().format("%d");
    }

    //! Przewyższenie w dół: "-482". Activity.Info podaje totalDescent jako wartość
    //! dodatnią, znak dokładamy tutaj.
    //!
    //! Używamy dywisu, nie minusa typograficznego — U+2212 nie ma glifu w foncie
    //! fr255 i renderuje się jako pusty prostokąt (docs/EKRANY.md).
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

    //! Godzina zegarowa z momentu w czasie, np. dla początku aktywności.
    function clockAt(moment as Time.Moment?) as String {
        if (moment == null) {
            return PLACEHOLDER;
        }
        var when = Gregorian.info(moment, Time.FORMAT_SHORT);
        return when.hour.format("%02d") + ":" + when.min.format("%02d");
    }

    //! Czas w postaci "h:mm" — dla wartości, przy których sekundy nie mają znaczenia,
    //! jak czas pozostały do zmroku.
    function hoursMinutes(totalSeconds as Number?) as String {
        if (totalSeconds == null) {
            return PLACEHOLDER;
        }
        var hours = totalSeconds / SECONDS_PER_HOUR;
        var minutes = (totalSeconds % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE;
        return hours.format("%d") + ":" + minutes.format("%02d");
    }

    //! Polska odmiana rzeczownika po liczebniku: 1 podejście, 2 podejścia,
    //! 5 podejść. Bez tego aplikacja pisałaby „4 podejść”.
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
