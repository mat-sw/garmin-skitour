import Toybox.Activity;
import Toybox.Lang;
import Toybox.Position;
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

    // Agregaty per tryb. To jedyne statystyki, które akumulujemy samodzielnie —
    // firmware nie wie o naszym podziale na podejścia i zjazdy (AGENTS.md §4a).
    private var _ascentCount as Number = 0;
    private var _descentCount as Number = 0;
    private var _ascentTime as Number = 0;
    private var _descentTime as Number = 0;
    private var _ascentDistance as Float = 0.0;
    private var _descentDistance as Float = 0.0;
    private var _maxDescentSpeed as Float = 0.0;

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

    function getMaxHeartRate() as Number? {
        var info = _info;
        return (info == null) ? null : info.maxHeartRate;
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

    //! Jakość fixa odświeżana przez firmware co cykl — w odróżnieniu od zdarzeń
    //! Position, które po utracie sygnału po prostu przestają przychodzić.
    function getLocationAccuracy() as Position.Quality? {
        var info = _info;
        return (info == null) ? null : info.currentLocationAccuracy;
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

    //! Średnia prędkość segmentu, w m/s. Liczona z własnych delt, bo firmware
    //! nie wie o naszym podziale na podejścia i zjazdy.
    function getSegmentAverageSpeed() as Float? {
        var time = getSegmentTime();
        var distance = getSegmentDistance();
        if (time == null || distance == null || time <= 0) {
            return null;
        }
        return distance / (time / Fmt.MS_PER_SECOND.toFloat());
    }

    function getSegmentMaxSpeed() as Float {
        return _segMaxSpeed;
    }

    // ------------------------------------------------------- agregaty per tryb

    //! Domyka statystyki kończącego się segmentu. Wołane **przed** zmianą trybu,
    //! bo liczy się tryb segmentu, który właśnie się kończy.
    function closeSegment(mode as Config.Mode) as Void {
        var time = orZero(getSegmentTime());
        var distance = orZeroFloat(getSegmentDistance());

        if (mode == Config.MODE_ASCENT) {
            _ascentCount += 1;
            _ascentTime += time;
            _ascentDistance += distance;
            return;
        }

        _descentCount += 1;
        _descentTime += time;
        _descentDistance += distance;
        if (_segMaxSpeed > _maxDescentSpeed) {
            _maxDescentSpeed = _segMaxSpeed;
        }
    }

    //! Zeruje agregaty. Wołane na starcie nowej aktywności — bez tego druga
    //! wyprawa tego dnia doliczałaby segmenty pierwszej.
    function resetActivity() as Void {
        _ascentCount = 0;
        _descentCount = 0;
        _ascentTime = 0;
        _descentTime = 0;
        _ascentDistance = 0.0;
        _descentDistance = 0.0;
        _maxDescentSpeed = 0.0;
    }

    //! Migawka na potrzeby ekranu podsumowania. Po session.save() Activity.Info
    //! przestaje zwracać dane, więc wartości trzeba przepisać, zanim to nastąpi.
    function snapshot(laps as Number) as ActivitySummary {
        var summary = new ActivitySummary();
        summary.elapsedTime = getElapsedTime();
        summary.movingTime = getTimerTime();
        summary.distance = getDistance();
        summary.totalAscent = getTotalAscent();
        summary.totalDescent = getTotalDescent();
        summary.maxSpeed = getMaxSpeed();
        summary.averageSpeed = getAverageSpeed();
        summary.calories = getCalories();
        summary.averageHeartRate = getAverageHeartRate();
        summary.maxHeartRate = getMaxHeartRate();

        summary.ascentCount = getAscentCount();
        summary.descentCount = getDescentCount();
        summary.ascentTime = getAscentTime();
        summary.descentTime = getDescentTime();
        summary.ascentDistance = getAscentDistance();
        summary.descentDistance = getDescentDistance();
        summary.ascentGain = orZero(getTotalAscent());
        summary.descentLoss = orZero(getTotalDescent());
        summary.maxDescentSpeed = getMaxDescentSpeed();
        summary.laps = laps;
        return summary;
    }

    function getAscentCount() as Number { return _ascentCount; }
    function getDescentCount() as Number { return _descentCount; }
    function getAscentTime() as Number { return _ascentTime; }
    function getDescentTime() as Number { return _descentTime; }
    function getAscentDistance() as Float { return _ascentDistance; }
    function getDescentDistance() as Float { return _descentDistance; }
    function getMaxDescentSpeed() as Float { return _maxDescentSpeed; }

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

    private function orZero(value as Number?) as Number {
        return (value == null) ? 0 : value;
    }

    private function orZeroFloat(value as Float?) as Float {
        return (value == null) ? 0.0 : value;
    }
}
