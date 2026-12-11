import Toybox.Activity;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;

//! Reading activity data.
//!
//! We call Activity.getActivityInfo() **once per cycle** and pass the ready values on
//! (AGENTS.md §9). Nothing is computed here by hand — firmware computes distance, speed
//! and elevation gain better than our code would (AGENTS.md §4a).
//!
//! Segment deltas and per-mode aggregates arrive in phases 4 and 8.
class StatsManager {

    private var _info as Activity.Info?;

    // Zero point of the current segment. Segment stats are differences against
    // these values — we keep no counters of our own alongside the firmware.
    private var _segStartTimerTime as Number = 0;
    private var _segStartDistance as Float = 0.0;
    private var _segStartAscent as Number = 0;
    private var _segStartDescent as Number = 0;

    // Max speed of the segment. Firmware reports the max of the whole activity;
    // it knows nothing about our ascent/descent split — we have to track this ourselves.
    private var _segMaxSpeed as Float = 0.0;

    // Per-mode aggregates. These are the only stats we accumulate ourselves —
    // firmware knows nothing about our ascent/descent split (AGENTS.md §4a).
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

    //! The only place that calls getActivityInfo(). Called from the timer every second.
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

    //! Fix quality refreshed by firmware every cycle — unlike Position events,
    //! which simply stop arriving after signal loss.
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

    //! Total ascent of the whole activity, in meters. A barometric value, already
    //! filtered by firmware — we do not integrate altitude differences ourselves
    //! (AGENTS.md §4a).
    function getTotalAscent() as Number? {
        var info = _info;
        return (info == null) ? null : info.totalAscent;
    }

    //! Total descent of the whole activity, in meters. Activity.Info reports it
    //! as a positive value.
    function getTotalDescent() as Number? {
        var info = _info;
        return (info == null) ? null : info.totalDescent;
    }

    // ------------------------------------------------------ segment stats

    //! Sets the zero point of the current segment to the current values.
    //!
    //! Until phase 5 called once, at activity start — then "in this ascent"
    //! equals "since start". From phase 5 every mode change calls it.
    function resetSegment() as Void {
        _segStartTimerTime = orZero(getTimerTime());
        _segStartDistance = orZeroFloat(getDistance());
        _segStartAscent = orZero(getTotalAscent());
        _segStartDescent = orZero(getTotalDescent());

        // Unconditionally, regardless of the direction of the mode change — MAX should show
        // this segment's record, not the whole day's (AGENTS.md §7, invariant 4).
        _segMaxSpeed = 0.0;
    }

    //! Average speed of the segment, in m/s. Computed from our own deltas, because firmware
    //! knows nothing about our ascent/descent split.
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

    // ------------------------------------------------------- per-mode aggregates

    //! Finalizes the stats of the segment that is ending. Called **before** the mode change,
    //! because what counts is the mode of the segment that is just ending.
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

    //! Resets the aggregates. Called at the start of a new activity — without it a second
    //! trip on the same day would add up the segments of the first.
    function resetActivity() as Void {
        _ascentCount = 0;
        _descentCount = 0;
        _ascentTime = 0;
        _descentTime = 0;
        _ascentDistance = 0.0;
        _descentDistance = 0.0;
        _maxDescentSpeed = 0.0;
    }

    //! Snapshot for the summary screen. After session.save() Activity.Info stops
    //! returning data, so the values must be copied before that happens.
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
