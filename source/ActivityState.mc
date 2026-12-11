import Toybox.Lang;

//! How the GNSS receiver was started. Lets us tell "searching for signal"
//! from "GPS never started at all", which look the same on screen.
enum GnssMode {
    GNSS_UNAVAILABLE,
    GNSS_BASIC,
    GNSS_CONFIGURED
}

//! App states. PAUSED arrives in phase 7, the ASCENT/DESCENT modes in phase 5.
enum StateId {
    STATE_IDLE,
    STATE_RECORDING,
    STATE_PAUSED,
    STATE_FINISHED,
    STATE_AUTOSAVE,
    STATE_SUMMARY
}

//! State machine: the current state and activity mode.
//!
//! The class deliberately knows neither the session nor GPS — it holds only "where we are".
//! The side effects of transitions are carried out by ActivityManager.
class ActivityState {

    private var _state as StateId = STATE_IDLE;
    private var _mode as Config.Mode = Config.MODE_ASCENT;
    private var _segmentNumber as Number = 1;

    function initialize() {
    }

    function get() as StateId {
        return _state;
    }

    function set(state as StateId) as Void {
        _state = state;
    }

    function isRecording() as Boolean {
        return _state == STATE_RECORDING;
    }

    //! The activity is in progress — recording or paused. The session exists in both cases.
    function isActive() as Boolean {
        return _state == STATE_RECORDING || _state == STATE_PAUSED;
    }

    function getMode() as Config.Mode {
        return _mode;
    }

    //! Changing the mode doesn't touch the state — it doesn't end the activity and doesn't
    //! turn GPS off (AGENTS.md §7, invariant 1).
    function toggleMode() as Void {
        _mode = (_mode == Config.MODE_ASCENT) ? Config.MODE_DESCENT : Config.MODE_ASCENT;
        _segmentNumber += 1;
    }

    function getSegmentNumber() as Number {
        return _segmentNumber;
    }

    //! A new activity starts with the first segment in ASCENT mode.
    function startActivity() as Void {
        _mode = Config.MODE_ASCENT;
        _segmentNumber = 1;
    }
}
