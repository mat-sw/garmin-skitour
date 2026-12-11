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

//! The only module touching Toybox.ActivityRecording and Toybox.Position (AGENTS.md §6).
//!
//! The session is created this early because Activity.getActivityInfo() returns timerTime
//! and elapsedDistance only during a running session — without it there is nothing
//! to display (AGENTS.md §12).
class ActivityManager {

    //! From this fix quality on, GPS counts as ready to start.
    const QUALITY_READY = Position.QUALITY_USABLE;

    private var _state as ActivityState;
    private var _stats as StatsManager;
    private var _autoPause as AutoPauseManager;

    //! View that receives full-screen messages. Set after the view is created —
    //! the manager also works without it (e.g. in tests).
    private var _toastSink as SkiTourView?;
    private var _session as ActivityRecording.Session?;
    private var _timer as Timer.Timer?;

    // Custom fields written to every lap in the FIT file.
    private var _fieldSegmentType as FitContributor.Field?;
    private var _fieldSegmentNumber as FitContributor.Field?;

    private var _gpsQuality as Position.Quality = Position.QUALITY_NOT_AVAILABLE;
    private var _gpsLostAlerted as Boolean = false;
    private var _gpsLocation as Position.Location? = null;
    private var _gnssMode as Number = GNSS_UNAVAILABLE;

    //! Sunset is computed once per fix — it is an astronomical calculation from the position,
    //! not a network request, but there is no reason to repeat it every second.
    private var _sunset as Time.Moment? = null;

    //! Snapshot of the stats taken at save time. See ActivitySummary.
    private var _summary as ActivitySummary?;

    //! Seconds spent paused (manual or automatic) and the autosave countdown.
    //! Both are reset on every return to recording.
    private var _pausedSeconds as Number = 0;
    private var _autosaveCountdown as Number = 0;

    //! Seconds since the app started. The view uses them to rotate the summary —
    //! cheaper than a second timer running for the whole trip.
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

    //! Starting GPS in three steps, from best to worst.
    //!
    //! The :configuration variant threw an exception on a physical FR255 (firmware 29.05,
    //! ConnectIQ 6.0.2) and killed the app at startup, even though the constant exists
    //! in the SDK and the device profile declares SatIQ support. The SDK docs are not
    //! enough — firmware can reject a call that the compiler accepts.
    //!
    //! No variant may abort app startup: missing GPS is information to show on screen,
    //! not a reason to die without a trace.
    private function startPositioning() as Void {
        try {
            Position.enableLocationEvents({
                :acquisitionType => Position.LOCATION_CONTINUOUS,
                :configuration => Config.GNSS_CONFIGURATION
            }, method(:onPosition));
            _gnssMode = GNSS_CONFIGURED;
            return;
        } catch (e) {
            // Configuration rejected — trying the basic variant.
        }

        try {
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS,
                method(:onPosition));
            _gnssMode = GNSS_BASIC;
            return;
        } catch (e) {
            // Usually missing Positioning permission or GPS busy.
        }

        _gnssMode = GNSS_UNAVAILABLE;
    }

    function getGnssMode() as Number {
        return _gnssMode;
    }

    //! Fix lost while recording. Outside an activity the GPS state is shown anyway
    //! as an arc on the start screen.
    //!
    //! QUALITY_POOR still reports a position, just an inaccurate one — we warn only
    //! on a real loss, otherwise in a forest the alert would be on constantly.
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
            // Disabling something that failed to enable is not an error.
        }
    }

    // ------------------------------------------------------------------ reads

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

    //! Fix quality. Source order matters.
    //!
    //! Position events **stop arriving** after signal loss, so the listener value
    //! freezes at the last good reading and never drops. Losing the fix while
    //! recording would then be undetectable. Activity.Info.currentLocationAccuracy
    //! is refreshed by firmware every cycle.
    function getGpsQuality() as Position.Quality {
        var live = _stats.getLocationAccuracy();
        if (live != null) {
            return live;
        }
        // Before a session starts Activity.Info does not have this field yet —
        // the listener is then the only source.
        return _gpsQuality;
    }

    function getTicks() as Number {
        return _ticks;
    }

    function getAutosaveCountdown() as Number {
        return _autosaveCountdown;
    }

    //! Seconds to sunset, or null when the position is unknown or dusk has already fallen.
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
            // Missing weather data must not interrupt recording — the field will show "--".
            _sunset = null;
        }
    }

    function isGpsReady() as Boolean {
        return getGpsQuality() >= QUALITY_READY;
    }

    // ---------------------------------------------------------------- transitions

    //! IDLE → RECORDING, with no intermediate screen.
    //!
    //! Waiting for a fix was an unnecessary step: signal quality is visible on the
    //! start screen before pressing START, and losing it mid-activity is signalled by
    //! the warning bar. A "searching for GPS" screen only delayed the start.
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

        // Zero point of the first segment; a mode change later does the same.
        _state.startActivity();
        writeSegmentFields();
        _autoPause.reset();
        _stats.update();
        _stats.resetActivity();
        _stats.resetSegment();
    }

    //! Mode change ASCENT ⇄ DESCENT.
    //!
    //! Does not end the session, disable GPS or reset whole-activity stats —
    //! it resets only the current segment's stats (AGENTS.md §7).
    //! The lap in the FIT file is added in phase 6.
    function changeMode() as Void {
        // A mode change while paused resumes recording anyway (invariant 9), and a lap
        // cannot be created on a stopped session — confirmed on the watch. So we resume
        // BEFORE addLap(), otherwise the segment boundary would not reach the FIT file,
        // even though the on-screen segment counter would increase.
        resumeIfPaused();

        // The remaining order matters too: addLap() closes the lap with the field values
        // set during its run, and closeSegment() counts the mode from before the
        // switch — only then do we describe the new segment.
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

    //! Closes the current lap. A failed addLap() **does not block** the mode change —
    //! losing one lap in the file must not stop the user on the slope.
    private function closeLap() as Void {
        var session = _session;
        if (session == null) {
            return;
        }
        if (!session.addLap()) {
            System.println("addLap() failed for segment "
                + _state.getSegmentNumber().format("%d"));
        }
    }

    //! Creates the custom fields written to every lap.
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

    //! Describes the **current, open** lap. The lap field value goes to the file
    //! when it closes, so it must be set while the segment is running.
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

    //! Confirmation of an action performed in gloves, when the user is not looking
    //! at the watch. We respect the system setting.
    private function vibrateFeedback() as Void {
        if (!System.getDeviceSettings().vibrateOn) {
            return;
        }
        if (Attention has :vibrate) {
            Attention.vibrate([ new Attention.VibeProfile(50, 250) ]);
        }
    }

    //! START/STOP while recording: pause and the Resume / Save / Discard menu.
    //! Pause goes through Session.stop() so that the time in the FIT file is true
    //! (AGENTS.md §7, invariant 6).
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
        // The last segment must also reach the aggregates, otherwise the summary
        // would show one ascent or descent too few.
        _stats.update();
        _stats.closeSegment(_state.getMode());
        // Snapshot taken BEFORE save(): afterwards Activity.Info returns zeros.
        _summary = _stats.snapshot(_state.getSegmentNumber());

        var session = _session;
        if (session != null) {
            session.save();
        }
        clearSession(STATE_SUMMARY);
    }

    //! Exit from the summary to the start screen.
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

    //! FIT fields belong to the session — after it closes the references must go,
    //! otherwise the next activity would write to a nonexistent file.
    private function clearSession(nextState as StateId) as Void {
        _session = null;
        _fieldSegmentType = null;
        _fieldSegmentNumber = null;
        _state.set(nextState);
    }

    // ------------------------------------------------------------------- events

    function onPosition(info as Position.Info) as Void {
        _gpsQuality = info.accuracy;
        _gpsLocation = info.position;
        updateSunset();
    }

    //! The only place that refreshes data and the screen. Once per second — no more often
    //! and not in a loop (AGENTS.md §9).
    function onTick() as Void {
        _ticks += 1;
        _stats.update();
        applyAutoPause();
        applyAutosave();
        applyGpsLossAlert();
        WatchUi.requestUpdate();
    }

    //! One vibration at the moment the fix is lost — an on-screen badge is useless
    //! when the watch is under a sleeve. Regaining the signal does not vibrate.
    private function applyGpsLossAlert() as Void {
        var lost = isGpsLost();
        if (lost && !_gpsLostAlerted) {
            vibrateFeedback();
        }
        _gpsLostAlerted = lost;
    }

    //! Autosave after a long pause, modelled on Garmin's native activities.
    //!
    //! A forgotten activity can drain the battery to zero and save a track that
    //! sits in one spot for half a day. Thirty seconds of countdown is enough
    //! to undo the decision when the watch is on the wrist.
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

        // Every pause counts: automatic on descents and manual from the menu.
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

    //! Cancelling the countdown with any button. We return to the menu and the pause
    //! counter starts from zero — the user just showed they are at the watch.
    function cancelAutosave() as Void {
        _autosaveCountdown = 0;
        _pausedSeconds = 0;
        _state.set(STATE_FINISHED);
    }

    //! Auto-pause does not change the mode and does not create a lap (AGENTS.md §7, invariant 5).
    //! Pause goes through Session.stop()/start() so that the time in the FIT file is true.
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
