import Toybox.Lang;

//! The auto-pause decision. The manager performs no action itself — it returns what
//! should be done, and ActivityManager, the only module touching the session, does it.
enum AutoPauseAction {
    AUTOPAUSE_NONE,
    AUTOPAUSE_PAUSE,
    AUTOPAUSE_RESUME
}

//! Auto-pause with hysteresis, in DESCENT mode only.
//!
//! RESUME_SPEED > PAUSE_SPEED is hysteresis, not a typo — without this gap the app
//! would flicker between RECORDING and PAUSED at the borderline speed.
class AutoPauseManager {

    private var _state as ActivityState;
    private var _stats as StatsManager;

    //! How many consecutive seconds the speed has stayed below the pause threshold.
    private var _secondsBelow as Number = 0;

    function initialize(state as ActivityState, stats as StatsManager) {
        _state = state;
        _stats = stats;
    }

    function reset() as Void {
        _secondsBelow = 0;
    }

    //! Called once per second, from the timer cycle.
    function evaluate() as AutoPauseAction {
        var paused = (_state.get() == STATE_PAUSED);

        if (!appliesToCurrentMode()) {
            _secondsBelow = 0;
            // After switching to a mode without auto-pause there is nothing left to wait for —
            // otherwise the user would be stuck in a pause nothing will pull them out of.
            return paused ? AUTOPAUSE_RESUME : AUTOPAUSE_NONE;
        }

        var speed = _stats.getCurrentSpeed();
        if (speed == null) {
            // A missing speed reading is no reason to change state.
            return AUTOPAUSE_NONE;
        }

        if (paused) {
            // Resume immediately: a delay when starting off loses the first
            // seconds of the descent.
            return (speed >= toMps(Config.RESUME_SPEED_KMH))
                ? AUTOPAUSE_RESUME
                : AUTOPAUSE_NONE;
        }

        if (speed < toMps(Config.PAUSE_SPEED_KMH)) {
            _secondsBelow += 1;
            if (_secondsBelow >= Config.PAUSE_DELAY_SEC) {
                return AUTOPAUSE_PAUSE;
            }
        } else {
            _secondsBelow = 0;
        }
        return AUTOPAUSE_NONE;
    }

    private function appliesToCurrentMode() as Boolean {
        return Config.autoPauseApplies(_state.getMode());
    }

    private function toMps(kmh as Float) as Float {
        return kmh / Fmt.MPS_TO_KMH;
    }
}
