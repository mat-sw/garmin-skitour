import Toybox.Activity;
import Toybox.Attention;
import Toybox.ActivityRecording;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

//! Jedyny moduł dotykający Toybox.ActivityRecording i Toybox.Position (AGENTS.md §6).
//!
//! Sesja powstaje już w tej fazie, bo Activity.getActivityInfo() zwraca timerTime
//! i elapsedDistance wyłącznie w trakcie trwającej sesji — bez niej nie ma czego
//! wyświetlać (AGENTS.md §12).
class ActivityManager {

    //! Od tej jakości fixa uznajemy GPS za gotowy do startu.
    const QUALITY_READY = Position.QUALITY_USABLE;

    private var _state as ActivityState;
    private var _stats as StatsManager;
    private var _session as ActivityRecording.Session?;
    private var _timer as Timer.Timer?;

    private var _gpsQuality as Position.Quality = Position.QUALITY_NOT_AVAILABLE;
    private var _gpsAltitude as Float? = null;
    private var _acquiringSeconds as Number = 0;

    function initialize() {
        _state = new ActivityState();
        _stats = new StatsManager();
        _session = null;

        // GPS włączamy od razu, żeby ekran startowy pokazywał realną jakość fixa,
        // a naciśnięcie START nie oznaczało czekania od zera.
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));

        var timer = new Timer.Timer();
        timer.start(method(:onTick), 1000, true);
        _timer = timer;
    }

    function shutdown() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    // ------------------------------------------------------------------ odczyty

    function getState() as ActivityState {
        return _state;
    }

    function getStats() as StatsManager {
        return _stats;
    }

    function getGpsQuality() as Position.Quality {
        return _gpsQuality;
    }

    function getGpsAltitude() as Float? {
        return _gpsAltitude;
    }

    function getAcquiringSeconds() as Number {
        return _acquiringSeconds;
    }

    function isGpsReady() as Boolean {
        return _gpsQuality >= QUALITY_READY;
    }

    // ---------------------------------------------------------------- przejścia

    //! IDLE → STARTING. Jeśli fix już jest, przechodzimy dalej od razu.
    function beginAcquiring() as Void {
        _acquiringSeconds = 0;
        _state.set(STATE_STARTING);
        if (isGpsReady()) {
            beginRecording();
        }
    }

    //! STARTING → RECORDING. Wołane po uzyskaniu fixa albo przez „START MIMO TO”.
    function beginRecording() as Void {
        if (_session == null) {
            _session = ActivityRecording.createSession({
                :name => WatchUi.loadResource(Rez.Strings.AppName) as String,
                :sport => Activity.SPORT_CROSS_COUNTRY_SKIING,
                :subSport => Activity.SUB_SPORT_BACKCOUNTRY
            });
        }
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
        _state.set(STATE_RECORDING);

        // Punkt zerowy pierwszego segmentu; zmiana trybu robi później to samo.
        _state.startActivity();
        _stats.update();
        _stats.resetSegment();
    }

    //! Zmiana trybu ASCENT ⇄ DESCENT.
    //!
    //! Nie kończy sesji, nie wyłącza GPS i nie zeruje statystyk całej aktywności —
    //! zeruje wyłącznie statystyki bieżącego segmentu (AGENTS.md §7).
    //! Lap w pliku FIT dokłada faza 6.
    function changeMode() as Void {
        _state.toggleMode();
        _stats.update();
        _stats.resetSegment();
        vibrateFeedback();
    }

    //! Potwierdzenie akcji wykonanej w rękawicach, gdy użytkownik nie patrzy
    //! na zegarek. Respektujemy ustawienie systemowe.
    private function vibrateFeedback() as Void {
        if (!System.getDeviceSettings().vibrateOn) {
            return;
        }
        if (Attention has :vibrate) {
            Attention.vibrate([ new Attention.VibeProfile(50, 250) ]);
        }
    }

    function cancelAcquiring() as Void {
        _state.set(STATE_IDLE);
    }

    //! START/STOP w trakcie nagrywania: pauza i menu Wznów / Zapisz / Odrzuć.
    //! Pauza idzie przez Session.stop(), żeby czas w pliku FIT był prawdziwy
    //! (AGENTS.md §7, niezmiennik 6).
    function requestFinish() as Void {
        var session = _session;
        if (session != null && session.isRecording()) {
            session.stop();
        }
        _state.set(STATE_FINISHED);
    }

    function resumeRecording() as Void {
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
        _state.set(STATE_RECORDING);
    }

    function saveActivity() as Void {
        var session = _session;
        if (session != null) {
            session.save();
        }
        _session = null;
        _state.set(STATE_IDLE);
    }

    function discardActivity() as Void {
        var session = _session;
        if (session != null) {
            session.discard();
        }
        _session = null;
        _state.set(STATE_IDLE);
    }

    // ------------------------------------------------------------------- zdarzenia

    function onPosition(info as Position.Info) as Void {
        _gpsQuality = info.accuracy;
        _gpsAltitude = info.altitude;
        if (_state.get() == STATE_STARTING && isGpsReady()) {
            beginRecording();
            WatchUi.requestUpdate();
        }
    }

    //! Jedyne miejsce odświeżające dane i ekran. Raz na sekundę — nie częściej
    //! i nie w pętli (AGENTS.md §9).
    function onTick() as Void {
        if (_state.get() == STATE_STARTING) {
            _acquiringSeconds += 1;
        }
        _stats.update();
        WatchUi.requestUpdate();
    }
}
