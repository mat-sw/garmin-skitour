import Toybox.Lang;

//! Decyzja auto-pauzy. Manager sam nie wykonuje żadnej akcji — zwraca, co należy
//! zrobić, a wykonaniem zajmuje się ActivityManager, jedyny moduł dotykający sesji.
enum AutoPauseAction {
    AUTOPAUSE_NONE,
    AUTOPAUSE_PAUSE,
    AUTOPAUSE_RESUME
}

//! Auto-pauza z histerezą, wyłącznie w trybie DESCENT.
//!
//! RESUME_SPEED > PAUSE_SPEED to histereza, nie literówka — bez tego odstępu
//! aplikacja migotałaby między RECORDING a PAUSED przy prędkości granicznej.
class AutoPauseManager {

    private var _state as ActivityState;
    private var _stats as StatsManager;

    //! Ile kolejnych sekund prędkość utrzymuje się poniżej progu pauzy.
    private var _secondsBelow as Number = 0;

    function initialize(state as ActivityState, stats as StatsManager) {
        _state = state;
        _stats = stats;
    }

    function reset() as Void {
        _secondsBelow = 0;
    }

    //! Wołane raz na sekundę, z cyklu timera.
    function evaluate() as AutoPauseAction {
        var paused = (_state.get() == STATE_PAUSED);

        if (!appliesToCurrentMode()) {
            _secondsBelow = 0;
            // Po zmianie trybu na taki bez auto-pauzy nie ma już czego czekać —
            // bez tego użytkownik zostałby w pauzie, z której nic go nie wyciągnie.
            return paused ? AUTOPAUSE_RESUME : AUTOPAUSE_NONE;
        }

        var speed = _stats.getCurrentSpeed();
        if (speed == null) {
            // Brak odczytu prędkości to nie jest powód do zmiany stanu.
            return AUTOPAUSE_NONE;
        }

        if (paused) {
            // Wznowienie natychmiastowe: opóźnienie przy ruszaniu gubi pierwsze
            // sekundy zjazdu.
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
        return (_state.getMode() == Config.MODE_ASCENT)
            ? Config.AUTOPAUSE_IN_ASCENT
            : Config.AUTOPAUSE_IN_DESCENT;
    }

    private function toMps(kmh as Float) as Float {
        return kmh / Fmt.MPS_TO_KMH;
    }
}
