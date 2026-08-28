import Toybox.Activity;
import Toybox.Lang;
import Toybox.Time;

//! Odczyt danych aktywności.
//!
//! Activity.getActivityInfo() wołamy **raz na cykl** i przekazujemy dalej gotowe
//! wartości (AGENTS.md §9). Nic tu nie jest liczone samodzielnie — firmware liczy
//! dystans, prędkość i przewyższenie lepiej, niż zrobiłby to nasz kod (AGENTS.md §4a).
//!
//! Delty segmentów i agregaty per tryb dochodzą w fazach 4 i 8.
class StatsManager {

    private var _info as Activity.Info?;

    // Punkt zerowy bieżącego segmentu. Statystyki segmentu to różnice względem
    // tych wartości — nie prowadzimy własnych liczników obok firmware'u.
    private var _segStartTimerTime as Number = 0;
    private var _segStartDistance as Float = 0.0;
    private var _segStartAscent as Number = 0;
    private var _segStartDescent as Number = 0;

    // Prędkość maksymalna segmentu. Firmware podaje maksimum całej aktywności,
    // o naszym podziale na podejścia i zjazdy nie wie — to musimy śledzić sami.
    private var _segMaxSpeed as Float = 0.0;

    function initialize() {
        _info = null;
    }

    //! Jedyne miejsce wołające getActivityInfo(). Wywoływane z timera co sekundę.
    function update() as Void {
        _info = Activity.getActivityInfo();

        var speed = getCurrentSpeed();
        if (speed != null && speed > _segMaxSpeed) {
            _segMaxSpeed = speed;
        }
    }

    function getTimerTime() as Number? {
        var info = _info;
        return (info == null) ? null : info.timerTime;
    }

    function getElapsedTime() as Number? {
        var info = _info;
        return (info == null) ? null : info.elapsedTime;
    }

    function getDistance() as Float? {
        var info = _info;
        return (info == null) ? null : info.elapsedDistance;
    }

    function getCurrentSpeed() as Float? {
        var info = _info;
        return (info == null) ? null : info.currentSpeed;
    }

    function getAverageSpeed() as Float? {
        var info = _info;
        return (info == null) ? null : info.averageSpeed;
    }

    function getMaxSpeed() as Float? {
        var info = _info;
        return (info == null) ? null : info.maxSpeed;
    }

    function getHeartRate() as Number? {
        var info = _info;
        return (info == null) ? null : info.currentHeartRate;
    }

    function getStartTime() as Time.Moment? {
        var info = _info;
        return (info == null) ? null : info.startTime;
    }

    function getCalories() as Number? {
        var info = _info;
        return (info == null) ? null : info.calories;
    }

    function getAverageHeartRate() as Number? {
        var info = _info;
        return (info == null) ? null : info.averageHeartRate;
    }

    function getAltitude() as Float? {
        var info = _info;
        return (info == null) ? null : info.altitude;
    }

    //! Suma podejść całej aktywności, w metrach. Wartość barometryczna, już
    //! przefiltrowana przez firmware — nie całkujemy różnic wysokości samodzielnie
    //! (AGENTS.md §4a).
    function getTotalAscent() as Number? {
        var info = _info;
        return (info == null) ? null : info.totalAscent;
    }

    //! Suma zjazdów całej aktywności, w metrach. Activity.Info podaje ją jako
    //! wartość dodatnią.
    function getTotalDescent() as Number? {
        var info = _info;
        return (info == null) ? null : info.totalDescent;
    }

    // ------------------------------------------------------ statystyki segmentu

    //! Ustawia punkt zerowy bieżącego segmentu na aktualne wartości.
    //!
    //! Do fazy 5 wołane raz, na starcie aktywności — wtedy „w tym podejściu”
    //! równa się „od startu”. Od fazy 5 woła to każda zmiana trybu.
    function resetSegment() as Void {
        _segStartTimerTime = orZero(getTimerTime());
        _segStartDistance = orZeroFloat(getDistance());
        _segStartAscent = orZero(getTotalAscent());
        _segStartDescent = orZero(getTotalDescent());

        // Bezwarunkowo, niezależnie od kierunku zmiany trybu — MAX ma pokazywać
        // rekord tego segmentu, nie całego dnia (AGENTS.md §7, niezmiennik 4).
        _segMaxSpeed = 0.0;
    }

    function getSegmentMaxSpeed() as Float {
        return _segMaxSpeed;
    }

    function getSegmentTime() as Number? {
        var now = getTimerTime();
        return (now == null) ? null : now - _segStartTimerTime;
    }

    function getSegmentDistance() as Float? {
        var now = getDistance();
        return (now == null) ? null : now - _segStartDistance;
    }

    function getSegmentGain() as Number? {
        var now = getTotalAscent();
        return (now == null) ? null : now - _segStartAscent;
    }

    function getSegmentLoss() as Number? {
        var now = getTotalDescent();
        return (now == null) ? null : now - _segStartDescent;
    }

    //! Średnia prędkość segmentu, w m/s. Liczona z własnych delt, bo firmware nie
    //! wie o naszym podziale na podejścia i zjazdy.
    function getSegmentAverageSpeed() as Float? {
        var time = getSegmentTime();
        var distance = getSegmentDistance();
        if (time == null || distance == null || time <= 0) {
            return null;
        }
        return distance / (time / Fmt.MS_PER_SECOND.toFloat());
    }

    private function orZero(value as Number?) as Number {
        return (value == null) ? 0 : value;
    }

    private function orZeroFloat(value as Float?) as Float {
        return (value == null) ? 0.0 : value;
    }
}
