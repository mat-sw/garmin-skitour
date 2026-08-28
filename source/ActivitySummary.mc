import Toybox.Lang;

//! Migawka statystyk zrobiona w chwili zapisu aktywności.
//!
//! Ekran podsumowania **nie może** czytać Activity.Info: po session.save() sesja
//! przestaje istnieć i firmware zwraca zera oraz nulle. Bez migawki wartości
//! pokazują się przez ułamek sekundy, po czym gasną.
class ActivitySummary {

    var elapsedTime as Number?;
    var movingTime as Number?;
    var distance as Float?;
    var totalAscent as Number?;
    var totalDescent as Number?;
    var maxSpeed as Float?;
    var averageSpeed as Float?;
    var calories as Number?;
    var averageHeartRate as Number?;
    var maxHeartRate as Number?;

    var ascentCount as Number = 0;
    var descentCount as Number = 0;
    var ascentTime as Number = 0;
    var descentTime as Number = 0;
    var ascentDistance as Float = 0.0;
    var descentDistance as Float = 0.0;
    var ascentGain as Number = 0;
    var descentLoss as Number = 0;
    var maxDescentSpeed as Float = 0.0;
    var laps as Number = 0;

    function initialize() {
    }

    //! Średnia prędkość podejść, w m/s. Liczona z agregatów, bo firmware nie wie
    //! o naszym podziale na podejścia i zjazdy.
    function getAscentAverageSpeed() as Float? {
        return averageOf(ascentDistance, ascentTime);
    }

    function getDescentAverageSpeed() as Float? {
        return averageOf(descentDistance, descentTime);
    }

    private function averageOf(distance as Float, time as Number) as Float? {
        if (time <= 0) {
            return null;
        }
        return distance / (time / 1000.0);
    }
}
