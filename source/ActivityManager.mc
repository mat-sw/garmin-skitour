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
    private var _gpsLostAlerted as Boolean = false;
    private var _gpsLocation as Position.Location? = null;
    private var _gnssMode as Number = GNSS_UNAVAILABLE;

    //! Zachód słońca liczymy raz na fix — to obliczenie astronomiczne z pozycji,
    //! nie zapytanie sieciowe, ale nie ma powodu powtarzać go co sekundę.
    private var _sunset as Time.Moment? = null;

    //! Migawka statystyk z chwili zapisu. Patrz ActivitySummary.
    private var _summary as ActivitySummary?;

    //! Sekundy spędzone w pauzie (ręcznej lub automatycznej) oraz odliczanie
    //! do autozapisu. Oba zerowane przy każdym powrocie do nagrywania.
    private var _pausedSeconds as Number = 0;
    private var _autosaveCountdown as Number = 0;

    //! Sekundy od uruchomienia aplikacji. Widok używa ich do rotacji podsumowania —
    //! taniej niż drugi timer działający przez całą wyprawę.
    private var _ticks as Number = 0;

    function initialize() {
        _state = new ActivityState();
        _stats = new StatsManager();
        _autoPause = new AutoPauseManager(_state, _stats);
        _session = null;

        startPositioning();

        var timer = new Timer.Timer();
        timer.start(method(:onTick), 1000, true);
        _timer = timer;
    }

    //! Uruchomienie GPS w trzech krokach, od najlepszego do najgorszego.
    //!
    //! Wariant z :configuration rzucał wyjątek na fizycznym FR255 (firmware 29.05,
    //! ConnectIQ 6.0.2) i zabijał aplikację przy starcie, mimo że stała istnieje
    //! w SDK, a profil urządzenia deklaruje wsparcie SatIQ. Dokumentacja SDK nie
    //! wystarcza — firmware może odrzucić wywołanie, które kompilator przyjmuje.
    //!
    //! Żaden z wariantów nie ma prawa przerwać startu aplikacji: brak GPS to
    //! informacja do pokazania na ekranie, nie powód do śmierci bez śladu.
    private function startPositioning() as Void {
        try {
            Position.enableLocationEvents({
                :acquisitionType => Position.LOCATION_CONTINUOUS,
                :configuration => Config.GNSS_CONFIGURATION
            }, method(:onPosition));
            _gnssMode = GNSS_CONFIGURED;
            return;
        } catch (e) {
            // Konfiguracja odrzucona — próbujemy wariantu podstawowego.
        }

        try {
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS,
                method(:onPosition));
            _gnssMode = GNSS_BASIC;
            return;
        } catch (e) {
            // Zwykle brak uprawnienia Positioning albo GPS zajęty.
        }

        _gnssMode = GNSS_UNAVAILABLE;
    }

    function getGnssMode() as Number {
        return _gnssMode;
    }

    //! Utrata fixa w trakcie nagrywania. Poza aktywnością stan GPS i tak
    //! pokazuje łuk na ekranie startowym.
    //!
    //! QUALITY_POOR jeszcze podaje pozycję, tylko niedokładną — ostrzegamy
    //! dopiero przy realnej utracie, inaczej w lesie alert świeciłby bez przerwy.
    function isGpsLost() as Boolean {
        if (!_state.isActive()) {
            return false;
        }
        return _gnssMode == GNSS_UNAVAILABLE || getGpsQuality() < Config.GPS_WARN_BELOW;
    }

    function shutdown() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
        try {
            Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
        } catch (e) {
            // Wyłączanie czegoś, czego nie udało się włączyć, nie jest błędem.
        }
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

    //! Jakość fixa. Kolejność źródeł jest istotna.
    //!
    //! Zdarzenia Position po utracie sygnału **przestają przychodzić**, więc
    //! wartość z listenera zamraża się na ostatnim dobrym odczycie i nigdy nie
    //! spada. Utrata fixa w trakcie nagrywania byłaby wtedy niewykrywalna.
    //! Activity.Info.currentLocationAccuracy odświeża firmware co cykl.
    function getGpsQuality() as Position.Quality {
        var live = _stats.getLocationAccuracy();
        if (live != null) {
            return live;
        }
        // Przed rozpoczęciem sesji Activity.Info nie ma jeszcze tego pola —
        // wtedy jedynym źródłem jest listener.
        return _gpsQuality;
    }

    function getTicks() as Number {
        return _ticks;
    }

    function getAutosaveCountdown() as Number {
        return _autosaveCountdown;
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
        try {
            _sunset = Weather.getSunset(location, Time.now());
        } catch (e) {
            // Brak danych pogodowych nie może przerwać nagrywania — pole pokaże "--".
            _sunset = null;
        }
    }

    function isGpsReady() as Boolean {
        return getGpsQuality() >= QUALITY_READY;
    }

    // ---------------------------------------------------------------- przejścia

    //! IDLE → RECORDING, bez ekranu pośredniego.
    //!
    //! Czekanie na fix było zbędnym krokiem: jakość sygnału widać na ekranie
    //! startowym przed naciśnięciem START, a jego utratę w trakcie sygnalizuje
    //! pasek ostrzegawczy. Ekran „szukam GPS” tylko opóźniał start.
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
        // Zmiana trybu w pauzie i tak wznawia nagrywanie (niezmiennik 9), a lap
        // na zatrzymanej sesji nie powstaje — potwierdzone na zegarku. Wznawiamy
        // więc PRZED addLap(), inaczej granica segmentu nie trafiłaby do pliku FIT,
        // mimo że licznik segmentów na ekranie by się zwiększył.
        resumeIfPaused();

        // Dalsza kolejność też jest istotna: addLap() zamyka okrążenie z wartościami
        // pól ustawionymi w trakcie jego trwania, a closeSegment() liczy tryb sprzed
        // przełączenia — dopiero potem opisujemy nowy segment.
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

    private function resumeIfPaused() as Void {
        if (_state.get() != STATE_PAUSED) {
            return;
        }
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
        _autoPause.reset();
        _pausedSeconds = 0;
        _state.set(STATE_RECORDING);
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
        _pausedSeconds = 0;
        _autosaveCountdown = 0;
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
        _gpsLocation = info.position;
        updateSunset();
    }

    //! Jedyne miejsce odświeżające dane i ekran. Raz na sekundę — nie częściej
    //! i nie w pętli (AGENTS.md §9).
    function onTick() as Void {
        _ticks += 1;
        _stats.update();
        applyAutoPause();
        applyAutosave();
        applyGpsLossAlert();
        WatchUi.requestUpdate();
    }

    //! Jedna wibracja w chwili utraty fixa — plakietka na ekranie nic nie da,
    //! gdy zegarek jest pod rękawem. Odzyskanie sygnału nie wibruje.
    private function applyGpsLossAlert() as Void {
        var lost = isGpsLost();
        if (lost && !_gpsLostAlerted) {
            vibrateFeedback();
        }
        _gpsLostAlerted = lost;
    }

    //! Autozapis po długiej pauzie, wzorowany na natywnych aktywnościach Garmina.
    //!
    //! Zapomniana aktywność potrafi zjeść baterię do zera i zapisać ślad, który
    //! przez pół dnia stoi w jednym punkcie. Trzydzieści sekund odliczania wystarcza,
    //! żeby cofnąć decyzję, gdy zegarek jest akurat na ręce.
    private function applyAutosave() as Void {
        var state = _state.get();

        if (state == STATE_AUTOSAVE) {
            _autosaveCountdown -= 1;
            if (_autosaveCountdown <= 0) {
                saveActivity();
                return;
            }
            if (_autosaveCountdown == Config.AUTOSAVE_VIBE_1
                    || _autosaveCountdown == Config.AUTOSAVE_VIBE_2
                    || _autosaveCountdown == Config.AUTOSAVE_VIBE_3) {
                vibrateFeedback();
            }
            return;
        }

        // Liczy się każda pauza: automatyczna na zjeździe i ręczna z menu.
        if (_session == null || (state != STATE_PAUSED && state != STATE_FINISHED)) {
            _pausedSeconds = 0;
            return;
        }

        _pausedSeconds += 1;
        if (_pausedSeconds >= Config.AUTOSAVE_AFTER_SEC) {
            _autosaveCountdown = Config.AUTOSAVE_COUNTDOWN_SEC;
            _state.set(STATE_AUTOSAVE);
            vibrateFeedback();
        }
    }

    //! Anulowanie odliczania dowolnym przyciskiem. Wracamy do menu, a licznik
    //! pauzy startuje od zera — użytkownik właśnie pokazał, że jest przy zegarku.
    function cancelAutosave() as Void {
        _autosaveCountdown = 0;
        _pausedSeconds = 0;
        _state.set(STATE_FINISHED);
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
