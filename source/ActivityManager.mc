import Toybox.Activity;
import Toybox.Attention;
import Toybox.FitContributor;
import Toybox.ActivityRecording;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.Weather;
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
    private var _autoPause as AutoPauseManager;

    //! Widok, któremu zgłaszamy komunikaty pełnoekranowe. Ustawiany po utworzeniu
    //! widoku — manager działa też bez niego (np. w testach).
    private var _toastSink as SkiTourView?;
    private var _session as ActivityRecording.Session?;
    private var _timer as Timer.Timer?;

    // Pola własne zapisywane do każdego okrążenia w pliku FIT.
    private var _fieldSegmentType as FitContributor.Field?;
    private var _fieldSegmentNumber as FitContributor.Field?;

    private var _gpsQuality as Position.Quality = Position.QUALITY_NOT_AVAILABLE;
    private var _gpsAltitude as Float? = null;
    private var _gpsLocation as Position.Location? = null;

    //! Zachód słońca liczymy raz na fix — to obliczenie astronomiczne z pozycji,
    //! nie zapytanie sieciowe, ale nie ma powodu powtarzać go co sekundę.
    private var _sunset as Time.Moment? = null;

    //! Migawka statystyk z chwili zapisu. Patrz ActivitySummary.
    private var _summary as ActivitySummary?;
    private var _acquiringSeconds as Number = 0;

    //! Sekundy od uruchomienia aplikacji. Widok używa ich do rotacji podsumowania —
    //! taniej niż drugi timer działający przez całą wyprawę.
    private var _ticks as Number = 0;

    function initialize() {
        _state = new ActivityState();
        _stats = new StatsManager();
        _autoPause = new AutoPauseManager(_state, _stats);
        _session = null;

        // GPS włączamy od razu, żeby ekran startowy pokazywał realną jakość fixa,
        // a naciśnięcie START nie oznaczało czekania od zera.
        //
        // SatIQ dobiera konstelacje sam. To największy pojedynczy lewar na baterię
        // w tej aplikacji — multiband GPS L1+L5 skraca czas pracy kilkukrotnie,
        // a wielogodzinna wycieczka to główny scenariusz (AGENTS.md §9).
        Position.enableLocationEvents({
            :acquisitionType => Position.LOCATION_CONTINUOUS,
            :configuration => Config.GNSS_CONFIGURATION
        }, method(:onPosition));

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

    function setToastSink(view as SkiTourView) as Void {
        _toastSink = view;
    }

    function getState() as ActivityState {
        return _state;
    }

    function getStats() as StatsManager {
        return _stats;
    }

    function getSummary() as ActivitySummary? {
        return _summary;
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

    function getTicks() as Number {
        return _ticks;
    }

    //! Sekundy do zachodu słońca albo null, gdy nie znamy pozycji lub zmrok już zapadł.
    function getSecondsToSunset() as Number? {
        var sunset = _sunset;
        if (sunset == null) {
            return null;
        }
        var remaining = sunset.value() - Time.now().value();
        return (remaining > 0) ? remaining : null;
    }

    private function updateSunset() as Void {
        if (_sunset != null) {
            return;
        }
        var location = _gpsLocation;
        if (location == null) {
            return;
        }
        _sunset = Weather.getSunset(location, Time.now());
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
            var session = ActivityRecording.createSession({
                :name => WatchUi.loadResource(Rez.Strings.AppName) as String,
                :sport => Activity.SPORT_CROSS_COUNTRY_SKIING,
                :subSport => Activity.SUB_SPORT_BACKCOUNTRY
            });
            _session = session;
            createLapFields(session);
        }
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
        _state.set(STATE_RECORDING);

        // Punkt zerowy pierwszego segmentu; zmiana trybu robi później to samo.
        _state.startActivity();
        writeSegmentFields();
        _autoPause.reset();
        _stats.update();
        _stats.resetActivity();
        _stats.resetSegment();
    }

    //! Zmiana trybu ASCENT ⇄ DESCENT.
    //!
    //! Nie kończy sesji, nie wyłącza GPS i nie zeruje statystyk całej aktywności —
    //! zeruje wyłącznie statystyki bieżącego segmentu (AGENTS.md §7).
    //! Lap w pliku FIT dokłada faza 6.
    function changeMode() as Void {
        // Kolejność jest istotna: addLap() zamyka okrążenie z wartościami pól
        // ustawionymi w trakcie jego trwania, dopiero potem opisujemy nowy segment.
        // Domykamy statystyki segmentu, który się kończy — liczy się tryb sprzed
        // przełączenia, więc kolejność jest istotna.
        _stats.update();
        _stats.closeSegment(_state.getMode());
        closeLap();
        _state.toggleMode();
        writeSegmentFields();
        _autoPause.reset();
        _stats.update();
        _stats.resetSegment();
        vibrateFeedback();
    }

    //! Zamyka bieżące okrążenie. Nieudane addLap() **nie blokuje** zmiany trybu —
    //! utrata jednego lapu w pliku nie może zatrzymać użytkownika na stoku.
    private function closeLap() as Void {
        var session = _session;
        if (session == null) {
            return;
        }
        if (!session.addLap()) {
            System.println("addLap() nieudane dla segmentu "
                + _state.getSegmentNumber().format("%d"));
        }
    }

    //! Tworzy pola własne zapisywane do każdego okrążenia.
    private function createLapFields(session as ActivityRecording.Session) as Void {
        _fieldSegmentType = session.createField(
            Config.FIELD_NAME_SEGMENT_TYPE,
            Config.FIELD_ID_SEGMENT_TYPE,
            FitContributor.DATA_TYPE_UINT8,
            { :mesgType => FitContributor.MESG_TYPE_LAP });
        _fieldSegmentNumber = session.createField(
            Config.FIELD_NAME_SEGMENT_NUMBER,
            Config.FIELD_ID_SEGMENT_NUMBER,
            FitContributor.DATA_TYPE_UINT8,
            { :mesgType => FitContributor.MESG_TYPE_LAP });
    }

    //! Opisuje **bieżące, otwarte** okrążenie. Wartość pola lapu trafia do pliku
    //! przy jego zamknięciu, więc musi być ustawiona w trakcie trwania segmentu.
    private function writeSegmentFields() as Void {
        var typeField = _fieldSegmentType;
        if (typeField != null) {
            typeField.setData(_state.getMode() == Config.MODE_ASCENT
                ? Config.SEGMENT_TYPE_ASCENT
                : Config.SEGMENT_TYPE_DESCENT);
        }
        var numberField = _fieldSegmentNumber;
        if (numberField != null) {
            numberField.setData(_state.getSegmentNumber());
        }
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
        _autoPause.reset();
        _state.set(STATE_RECORDING);
    }

    function saveActivity() as Void {
        // Ostatni segment też musi trafić do agregatów, inaczej podsumowanie
        // pokazywałoby o jedno podejście lub zjazd za mało.
        _stats.update();
        _stats.closeSegment(_state.getMode());
        // Migawkę robimy PRZED save(): potem Activity.Info zwraca już zera.
        _summary = _stats.snapshot(_state.getSegmentNumber());

        var session = _session;
        if (session != null) {
            session.save();
        }
        clearSession(STATE_SUMMARY);
    }

    //! Wyjście z podsumowania do ekranu startowego.
    function dismissSummary() as Void {
        _state.set(STATE_IDLE);
    }

    function discardActivity() as Void {
        var session = _session;
        if (session != null) {
            session.discard();
        }
        clearSession(STATE_IDLE);
    }

    //! Pola FIT należą do sesji — po jej zamknięciu referencje muszą zniknąć,
    //! inaczej następna aktywność pisałaby do nieistniejącego pliku.
    private function clearSession(nextState as StateId) as Void {
        _session = null;
        _fieldSegmentType = null;
        _fieldSegmentNumber = null;
        _state.set(nextState);
    }

    // ------------------------------------------------------------------- zdarzenia

    function onPosition(info as Position.Info) as Void {
        _gpsQuality = info.accuracy;
        _gpsAltitude = info.altitude;
        _gpsLocation = info.position;
        updateSunset();
        if (_state.get() == STATE_STARTING && isGpsReady()) {
            beginRecording();
            WatchUi.requestUpdate();
        }
    }

    //! Jedyne miejsce odświeżające dane i ekran. Raz na sekundę — nie częściej
    //! i nie w pętli (AGENTS.md §9).
    function onTick() as Void {
        _ticks += 1;
        if (_state.get() == STATE_STARTING) {
            _acquiringSeconds += 1;
        }
        _stats.update();
        applyAutoPause();
        WatchUi.requestUpdate();
    }

    //! Auto-pauza nie zmienia trybu i nie tworzy lapu (AGENTS.md §7, niezmiennik 5).
    //! Pauza idzie przez Session.stop()/start(), żeby czas w pliku FIT był prawdziwy.
    private function applyAutoPause() as Void {
        if (!_state.isActive()) {
            return;
        }
        switch (_autoPause.evaluate()) {
            case AUTOPAUSE_PAUSE:
                pauseAutomatically();
                break;
            case AUTOPAUSE_RESUME:
                resumeFromAutoPause();
                break;
        }
    }

    private function pauseAutomatically() as Void {
        var session = _session;
        if (session != null && session.isRecording()) {
            session.stop();
        }
        _state.set(STATE_PAUSED);
        _autoPause.reset();
        vibrateFeedback();
        notifyToast(Config.TOAST_PAUSE);
    }

    private function resumeFromAutoPause() as Void {
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
        _state.set(STATE_RECORDING);
        _autoPause.reset();
        vibrateFeedback();
        notifyToast(Config.TOAST_RESUME);
    }

    private function notifyToast(kind as Number) as Void {
        var sink = _toastSink;
        if (sink != null) {
            sink.showToast(kind);
        }
    }
}
