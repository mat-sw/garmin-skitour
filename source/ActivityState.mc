import Toybox.Lang;

//! Jak udało się uruchomić odbiornik GNSS. Pozwala odróżnić „szukam sygnału”
//! od „GPS w ogóle nie wystartował”, co na ekranie wygląda tak samo.
enum GnssMode {
    GNSS_UNAVAILABLE,
    GNSS_BASIC,
    GNSS_CONFIGURED
}

//! Stany aplikacji. PAUSED dochodzi w fazie 7, tryby ASCENT/DESCENT w fazie 5.
enum StateId {
    STATE_IDLE,
    STATE_STARTING,
    STATE_RECORDING,
    STATE_PAUSED,
    STATE_FINISHED,
    STATE_AUTOSAVE,
    STATE_SUMMARY
}

//! Maszyna stanów: bieżący stan i tryb aktywności.
//!
//! Klasa celowo nie zna ani sesji, ani GPS — trzyma wyłącznie „gdzie jesteśmy”.
//! Skutki uboczne przejść realizuje ActivityManager.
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

    //! Aktywność trwa — nagrywa albo jest w pauzie. Sesja w obu przypadkach istnieje.
    function isActive() as Boolean {
        return _state == STATE_RECORDING || _state == STATE_PAUSED;
    }

    function getMode() as Config.Mode {
        return _mode;
    }

    //! Zmiana trybu nie dotyka stanu — nie kończy aktywności i nie wyłącza GPS
    //! (AGENTS.md §7, niezmiennik 1).
    function toggleMode() as Void {
        _mode = (_mode == Config.MODE_ASCENT) ? Config.MODE_DESCENT : Config.MODE_ASCENT;
        _segmentNumber += 1;
    }

    function getSegmentNumber() as Number {
        return _segmentNumber;
    }

    //! Nowa aktywność zaczyna się od pierwszego segmentu w trybie ASCENT.
    function startActivity() as Void {
        _mode = Config.MODE_ASCENT;
        _segmentNumber = 1;
    }
}
