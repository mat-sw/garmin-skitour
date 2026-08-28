import Toybox.Activity;
import Toybox.Lang;

//! Odczyt danych aktywności.
//!
//! Activity.getActivityInfo() wołamy **raz na cykl** i przekazujemy dalej gotowe
//! wartości (AGENTS.md §9). Nic tu nie jest liczone samodzielnie — firmware liczy
//! dystans, prędkość i przewyższenie lepiej, niż zrobiłby to nasz kod (AGENTS.md §4a).
//!
//! Delty segmentów i agregaty per tryb dochodzą w fazach 4 i 8.
class StatsManager {

    private var _info as Activity.Info?;

    function initialize() {
        _info = null;
    }

    //! Jedyne miejsce wołające getActivityInfo(). Wywoływane z timera co sekundę.
    function update() as Void {
        _info = Activity.getActivityInfo();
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

    function getAltitude() as Float? {
        var info = _info;
        return (info == null) ? null : info.altitude;
    }
}
