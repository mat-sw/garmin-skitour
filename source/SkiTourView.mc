import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Timer;
import Toybox.UserProfile;
import Toybox.WatchUi;

//! Silnik pięciu ekranów danych.
//!
//! Widok wyłącznie rysuje — nie liczy niczego poza formatowaniem (AGENTS.md §6).
//! Wszystkie współrzędne pochodzą z Config, który odzwierciedla docs/EKRANY.md §2a.
//!
//! Wszystkie wartości pochodzą z Activity.Info przez StatsManager. Widok nigdy
//! nie sprawdza null — dostaje gotowe "--" z modułu Fmt.
class SkiTourView extends WatchUi.View {

    private var _manager as ActivityManager;
    private var _page as Number = Config.PAGE_MAIN;
    private var _menuIndex as Number = Config.MENU_RESUME;
    private var _summaryPage as Number = Config.SUMMARY_PAGE_BALANCE;
    private var _confirmingDiscard as Boolean = false;

    // Komunikaty pełnoekranowe. Jeden timer tworzony raz — restartowany, nie
    // alokowany ponownie przy każdym komunikacie.
    private var _toastTimer as Timer.Timer;
    private var _toastKind as Number = Config.TOAST_NONE;

    // Fonty dobrane raz, w onLayout — patrz Config.SAMPLE_*.
    private var _fontPrimary as FontType = Graphics.FONT_NUMBER_MILD;
    private var _fontPair as FontType = Graphics.FONT_NUMBER_MILD;
    private var _fontHalf as FontType = Graphics.FONT_NUMBER_MILD;

    // Teksty wczytane raz — onUpdate nie może alokować (AGENTS.md §9).
    private var _modeAscent as String = "";
    private var _modeDescent as String = "";
    private var _titleHr as String = "";
    private var _titleStatus as String = "";

    private var _lblAscentTime as String = "";
    private var _lblDistance as String = "";
    private var _lblHrShort as String = "";
    private var _lblSegmentGain as String = "";
    private var _lblDescents as String = "";
    private var _lblAltitude as String = "";
    private var _lblSpeed as String = "";
    private var _lblVAvg as String = "";
    private var _lblElevationGain as String = "";
    private var _lblHrAvg as String = "";
    private var _lblHrMax as String = "";
    private var _titleEffort as String = "";
    private var _lblVMax as String = "";
    private var _unitBpm as String = "";
    private var _lblCalories as String = "";
    private var _lblSunset as String = "";
    private var _lblStart as String = "";
    private var _lblZone as String = "";
    private var _titleSaved as String = "";
    private var _lblTotalTime as String = "";
    private var _lblTimeShort as String = "";
    private var _confirmDiscard as String = "";
    private var _confirmIrreversible as String = "";
    private var _hintConfirm as String = "";
    private var _hintCancelDown as String = "";
    private var _autosaveLabel as String = "";
    private var _ascentOne as String = "";
    private var _ascentFew as String = "";
    private var _ascentMany as String = "";
    private var _descentOne as String = "";
    private var _descentFew as String = "";
    private var _descentMany as String = "";
    private var _lapOne as String = "";
    private var _lapFew as String = "";
    private var _lapMany as String = "";
    private var _lblAvgShort as String = "";
    private var _lblMaxShort as String = "";

    // Strefy tętna i ich kolory pobierane raz — nie zmieniają się w trakcie
    // aktywności, a onUpdate nie może alokować (AGENTS.md §9).
    private var _hrZones as Array<Number>?;
    private var _zoneNames as Array<String> = [];
    private var _zoneColors as Array<Graphics.ColorType> = [];

    private var _titleAcquiring as String = "";
    private var _actionStartAnyway as String = "";
    private var _hintCancel as String = "";
    private var _gpsReady as String = "";
    private var _gpsUsable as String = "";
    private var _gpsPoor as String = "";
    private var _gpsLastKnown as String = "";
    private var _gpsNone as String = "";
    private var _gpsUnavailable as String = "";
    private var _gpsLost as String = "";
    private var _appName as String = "";
    private var _menuSave as String = "";
    private var _menuResume as String = "";
    private var _menuDiscard as String = "";

    private var _lblDrop as String = "";

    // Teksty składane ze stałych, a nie z danych — budowane raz, bo onUpdate
    // nie ma powodu ich odtwarzać co sekundę przez całą wyprawę (AGENTS.md §9).
    private var _pauseReason as String = "";
    private var _resumeCondition as String = "";
    private var _segmentWord as String = "";
    private var _lblDescentDrop as String = "";
    private var _lblAscents as String = "";
    private var _lblDescentTime as String = "";
    private var _lblSegment as String = "";
    private var _toastAscentNote as String = "";
    private var _toastDescentNote as String = "";

    private var _titlePause as String = "";
    private var _toastAutoPause as String = "";
    private var _toastOnlyDescent as String = "";
    private var _toastRecording as String = "";
    private var _lblResumeAt as String = "";
    private var _wordBelow as String = "";
    private var _wordFor as String = "";
    private var _unitKmh as String = "";
    private var _unitSec as String = "";
    private var _unitKm as String = "";
    private var _unitKcal as String = "";
    private var _unitMeters as String = "";

    private var _statTime as String = "";

    function initialize(manager as ActivityManager) {
        View.initialize();
        _manager = manager;
        _toastTimer = new Timer.Timer();
        loadStrings();
        buildConstantStrings();
    }

    //! Teksty, które nie zależą od danych — składane raz zamiast co klatkę.
    private function buildConstantStrings() as Void {
        _pauseReason = _wordBelow + " " + Config.PAUSE_SPEED_KMH.format("%.1f") + " "
            + _unitKmh + " " + _wordFor + " "
            + Config.PAUSE_DELAY_SEC.format("%d") + " " + _unitSec;
        _resumeCondition = "> " + Config.RESUME_SPEED_KMH.format("%.1f") + " " + _unitKmh;
        _segmentWord = _lblSegment.toLower();
    }

    //! Dobór fontów pod najszerszą możliwą wartość. Robimy to raz — rozmiar cyfr
    //! nie może skakać w trakcie aktywności przy przejściu z 9:59 na 10:00.
    function onLayout(dc as Dc) as Void {
        _fontPrimary = pickNumberFont(dc, Config.SAMPLE_PRIMARY_LONG,
            usableWidth(Config.PRIMARY_VALUE_Y));
        _fontPair = pickNumberFont(dc, Config.SAMPLE_PAIR, Config.PAIR_COLUMN_W);
        // Górny wiersz ekranu stanu: pełny czas aktywności w połowie szerokości.
        _fontHalf = pickNumberFont(dc, Config.SAMPLE_PRIMARY_LONG,
            Config.PAIR_COLUMN_W);
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Config.COLOR_VALUE, Config.COLOR_BG);
        dc.clear();

        // Komunikat pokazujemy wyłącznie w trakcie trwającej aktywności — gdyby
        // użytkownik w tym czasie nacisnął START, menu nie może zostać zasłonięte.
        if (_toastKind != Config.TOAST_NONE && _manager.getState().isActive()) {
            drawToast(dc);
            return;
        }

        switch (_manager.getState().get()) {
            case STATE_IDLE:      drawIdle(dc);      return;
            case STATE_STARTING:  drawAcquiring(dc); return;
            case STATE_PAUSED:    drawPaused(dc);    return;
            case STATE_FINISHED:  drawFinish(dc);    return;
            case STATE_AUTOSAVE:  drawAutosave(dc);  return;
            case STATE_SUMMARY:   drawSummary(dc);   return;
        }

        switch (_page) {
            case Config.PAGE_MAIN:      drawMain(dc);      break;
            case Config.PAGE_ELEVATION: drawElevation(dc); break;
            case Config.PAGE_HR:        drawHeartRate(dc); break;
            case Config.PAGE_STATUS:    drawStatus(dc);    break;
        }

        drawPageDots(dc, _page, Config.PAGE_COUNT);
    }

    // ---------------------------------------------------------------- nawigacja

    function nextPage() as Void {
        _page = (_page + 1) % Config.PAGE_COUNT;
    }

    function previousPage() as Void {
        _page = (_page + Config.PAGE_COUNT - 1) % Config.PAGE_COUNT;
    }

    function nextSummaryPage() as Void {
        _summaryPage = (_summaryPage + 1) % Config.SUMMARY_PAGE_COUNT;
    }

    function previousSummaryPage() as Void {
        _summaryPage = (_summaryPage + Config.SUMMARY_PAGE_COUNT - 1)
            % Config.SUMMARY_PAGE_COUNT;
    }

    function resetSummary() as Void {
        _summaryPage = Config.SUMMARY_PAGE_BALANCE;
    }

    function nextMenuItem() as Void {
        _menuIndex = (_menuIndex + 1) % Config.MENU_ITEM_COUNT;
    }

    function previousMenuItem() as Void {
        _menuIndex = (_menuIndex + Config.MENU_ITEM_COUNT - 1) % Config.MENU_ITEM_COUNT;
    }

    function getMenuIndex() as Number {
        return _menuIndex;
    }

    //! Domyślnie zaznaczone „Wznów”, jak w natywnych aktywnościach — START naciska
    //! się też przez pomyłkę, a wtedy najtańszym wyjściem jest powrót do nagrywania.
    function resetMenu() as Void {
        _menuIndex = Config.MENU_RESUME;
        _confirmingDiscard = false;
    }

    function isConfirmingDiscard() as Boolean {
        return _confirmingDiscard;
    }

    function beginConfirmDiscard() as Void {
        _confirmingDiscard = true;
    }

    function cancelConfirmDiscard() as Void {
        _confirmingDiscard = false;
    }

    //! Pokazuje komunikat pełnoekranowy. Po jego zniknięciu wracamy do **tego
    //! samego** ekranu danych, który był oglądany — _page nie jest ruszane.
    function showToast(kind as Number) as Void {
        _toastKind = kind;
        _toastTimer.stop();
        _toastTimer.start(method(:hideToast), Config.TOAST_MS, false);
    }

    function hideToast() as Void {
        _toastKind = Config.TOAST_NONE;
        WatchUi.requestUpdate();
    }

    // ------------------------------------------------------------------- ekrany

    //! Ten sam układ w obu trybach: czas segmentu jako pole główne, po lewej
    //! statystyka charakterystyczna dla trybu (średnia pod górę, maksymalna w dół),
    //! po prawej prędkość bieżąca. Wzrok trafia w to samo miejsce niezależnie
    //! od trybu — a tryb i tak sygnalizuje pasek.
    private function drawMain(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawTopBar(dc);
        drawModeBanner(dc);
        if (isAscent()) {
            // Wysokość bezwzględna jest na ekranie 2 — powtarzanie jej tutaj
            // zajmowało miejsce bez nowej informacji.
            drawPrimary(dc, _lblAscentTime, Fmt.duration(stats.getSegmentTime()));
            drawPair(dc,
                _lblVAvg, Fmt.kmh(stats.getSegmentAverageSpeed()),
                _lblSpeed, Fmt.kmh(stats.getCurrentSpeed()));
            drawMiniPair(dc,
                _lblDistance, Fmt.km(stats.getSegmentDistance()),
                _lblHrShort, Fmt.integer(stats.getHeartRate()));
        } else {
            drawPrimary(dc, _lblDescentTime, Fmt.duration(stats.getSegmentTime()));
            drawPair(dc,
                _lblVMax, Fmt.kmh(stats.getSegmentMaxSpeed()),
                _lblSpeed, Fmt.kmh(stats.getCurrentSpeed()));
            drawMiniPair(dc,
                _lblDistance, Fmt.km(stats.getSegmentDistance()),
                _lblHrShort, Fmt.integer(stats.getHeartRate()));
        }
    }

    //! Ten sam układ w obu trybach, odwrócone priorytety: na podejściu na górze
    //! jest przyrost, na zjeździe spadek.
    private function drawElevation(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawTopBar(dc);
        drawModeBanner(dc);
        if (isAscent()) {
            drawPrimary(dc, _lblSegmentGain, Fmt.gain(stats.getSegmentGain()));
            drawPair(dc,
                _lblAscents, Fmt.gain(stats.getTotalAscent()),
                _lblDescents, Fmt.loss(stats.getTotalDescent()));
        } else {
            drawPrimary(dc, _lblDescentDrop, Fmt.loss(stats.getSegmentLoss()));
            drawPair(dc,
                _lblAscents, Fmt.gain(stats.getTotalAscent()),
                _lblDescents, Fmt.loss(stats.getTotalDescent()));
        }
        drawMiniSingle(dc, _lblAltitude, Fmt.meters(stats.getAltitude()));
    }

    //! Ekran wspólny dla obu trybów — bez paska trybu i bez koloru trybu.
    //!
    //! Strefy pochodzą z profilu użytkownika, nie z zaślepki. Gdy tętna nie ma
    //! albo profil nie zwróci kompletu granic, pasek rysuje się bez podświetlenia.
    private function drawHeartRate(dc as Dc) as Void {
        var stats = _manager.getStats();
        var heartRate = stats.getHeartRate();
        var zone = zoneFor(heartRate);

        drawTopBar(dc);
        drawPlainTitle(dc, _titleHr);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.HR_VALUE_X, Config.HR_VALUE_Y, _fontPair,
            Fmt.integer(heartRate), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.HR_UNIT_X, Config.HR_VALUE_Y, Graphics.FONT_XTINY, _unitBpm,
            Graphics.TEXT_JUSTIFY_LEFT);

        for (var i = 0; i < Config.HR_ZONE_COUNT; i++) {
            var active = (i == zone);
            dc.setColor(_zoneColors[i] as Graphics.ColorType, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(
                Config.HR_ZONE_FIRST_X + i * Config.HR_ZONE_STEP,
                active ? Config.HR_ZONE_ACTIVE_TOP : Config.HR_ZONE_IDLE_TOP,
                Config.HR_ZONE_W,
                active ? Config.HR_ZONE_ACTIVE_H : Config.HR_ZONE_IDLE_H);
        }

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        var caption = (zone == Config.HR_ZONE_NONE)
            ? Fmt.PLACEHOLDER
            : _lblZone + " " + (zone + 1).format("%d") + " · " + _zoneNames[zone];
        drawAt(dc, Config.CENTER_X, Config.HR_CAPTION_Y, Graphics.FONT_XTINY, caption,
            Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.HR_STATS_Y, Graphics.FONT_XTINY,
            _lblAvgShort + " " + Fmt.integer(stats.getAverageHeartRate()) + " · "
                + _lblMaxShort + " " + Fmt.integer(stats.getMaxHeartRate()),
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Indeks strefy 0-4 dla danego tętna albo HR_ZONE_NONE.
    private function zoneFor(heartRate as Number?) as Number {
        var zones = _hrZones;
        if (heartRate == null || zones == null
                || zones.size() < Config.HR_BOUNDARY_COUNT) {
            return Config.HR_ZONE_NONE;
        }
        for (var i = Config.HR_ZONE_COUNT; i > 0; i--) {
            if (heartRate >= (zones[i - 1] as Number)) {
                return i - 1;
            }
        }
        return Config.HR_ZONE_NONE;
    }

    //! Ekran wspólny dla obu trybów.
    //!
    //! Wielka godzina zniknęła: jest na pasku górnym na każdym ekranie, więc
    //! powtarzanie jej tutaj było marnowaniem najlepszego miejsca. Pole główne
    //! dostał **całkowity czas aktywności** — jedyne miejsce, gdzie widać go
    //! w trakcie nagrywania (ekran 1 pokazuje czas segmentu, ekran 3 czas w ruchu).
    private function drawStatus(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawTopBar(dc);
        drawPlainTitle(dc, _titleStatus);

        // Górny wiersz w układzie pary: dystans **całej aktywności** nie był
        // dostępny nigdzie indziej — ekrany 1 i 2 pokazują wyłącznie segment.
        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.PRIMARY_LABEL_Y,
            Config.PRIMARY_VALUE_Y, _lblTimeShort, Fmt.duration(stats.getTimerTime()),
            _fontHalf);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.PRIMARY_LABEL_Y,
            Config.PRIMARY_VALUE_Y, _lblDistance, Fmt.km(stats.getDistance()),
            _fontHalf);
        drawDivider(dc, Config.PRIMARY_LABEL_Y - 18, Config.RULE_TOP_Y);

        drawPair(dc,
            _lblStart, Fmt.clockAt(stats.getStartTime()),
            _lblSunset, Fmt.hoursMinutes(_manager.getSecondsToSunset()));
        drawMiniSingle(dc, _lblCalories, Fmt.integer(stats.getCalories()));
    }

    //! Podsumowanie po zapisie: cztery strony przewijane UP/DOWN.
    //!
    //! Czyta **migawkę**, nie Activity.Info — po session.save() firmware zwraca zera
    //! i ekran gasł po ułamku sekundy (patrz ActivitySummary).
    private function drawSummary(dc as Dc) as Void {
        var summary = _manager.getSummary();
        if (summary == null) {
            return;
        }
        switch (_summaryPage) {
            case Config.SUMMARY_PAGE_ASCENTS:  drawSummaryAscents(dc, summary);  break;
            case Config.SUMMARY_PAGE_DESCENTS: drawSummaryDescents(dc, summary); break;
            case Config.SUMMARY_PAGE_EFFORT:   drawSummaryEffort(dc, summary);   break;
            default:                           drawSummaryBalance(dc, summary);  break;
        }
        drawPageDots(dc, _summaryPage, Config.SUMMARY_PAGE_COUNT);
    }

    //! Strona 1 — rozbicie na podejścia i zjazdy. Jedyna rzecz, której nie pokazuje
    //! rotujące podsumowanie na ekranie zakończenia.
    private function drawSummaryBalance(dc as Dc, summary as ActivitySummary) as Void {
        dc.setColor(Config.COLOR_OK, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SUMMARY_TITLE_Y, Graphics.FONT_XTINY,
            _titleSaved, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SUMMARY_TIME_Y, _fontPair,
            Fmt.duration(summary.movingTime), Graphics.TEXT_JUSTIFY_CENTER);

        drawRule(dc, Config.SUMMARY_RULE_TOP_Y);
        drawSummaryRow(dc, Config.SUMMARY_ASCENT_Y, true, summary.ascentCount,
            Fmt.plural(summary.ascentCount, _ascentOne, _ascentFew, _ascentMany),
            Fmt.gain(summary.totalAscent) + " " + _unitMeters);
        drawSummaryRow(dc, Config.SUMMARY_DESCENT_Y, false, summary.descentCount,
            Fmt.plural(summary.descentCount, _descentOne, _descentFew, _descentMany),
            Fmt.loss(summary.totalDescent) + " " + _unitMeters);
        drawRule(dc, Config.SUMMARY_RULE_BOTTOM_Y);

        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.SUMMARY_PAIR_LABEL_Y,
            Config.SUMMARY_PAIR_VALUE_Y, _lblDistance, Fmt.km(summary.distance),
            _fontPair);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.SUMMARY_PAIR_LABEL_Y,
            Config.SUMMARY_PAIR_VALUE_Y, _lblVMax, Fmt.kmh(summary.maxSpeed), _fontPair);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SUMMARY_FOOTER_Y, Graphics.FONT_XTINY,
            summary.laps.format("%d") + " "
                + Fmt.plural(summary.laps, _lapOne, _lapFew, _lapMany),
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawSummaryAscents(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _lblAscents, Config.COLOR_ASCENT);
        drawPrimary(dc, _statTime, Fmt.duration(summary.ascentTime));
        drawPair(dc,
            _lblDistance, Fmt.km(summary.ascentDistance),
            _lblVAvg, Fmt.kmh(summary.getAscentAverageSpeed()));
        drawMiniSingle(dc, _lblElevationGain, Fmt.gain(summary.totalAscent));
    }

    private function drawSummaryDescents(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _lblDescents, Config.COLOR_DESCENT);
        drawPrimary(dc, _statTime, Fmt.duration(summary.descentTime));
        drawPair(dc,
            _lblDistance, Fmt.km(summary.descentDistance),
            _lblVMax, Fmt.kmh(summary.maxDescentSpeed));
        drawMiniSingle(dc, _lblDrop, Fmt.loss(summary.totalDescent));
    }

    private function drawSummaryEffort(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _titleEffort, Config.COLOR_VALUE);
        drawPrimary(dc, _lblCalories, Fmt.integer(summary.calories));
        drawPair(dc,
            _lblHrAvg, Fmt.integer(summary.averageHeartRate),
            _lblHrMax, Fmt.integer(summary.maxHeartRate));
        drawMiniSingle(dc, _lblTotalTime, Fmt.duration(summary.elapsedTime));
    }

    //! Nagłówek stron 2-4: kolorowe słowo w miejscu paska trybu, żeby od razu
    //! było wiadomo, czy patrzy się na podejścia, czy na zjazdy.
    private function drawSummaryHeader(dc as Dc, title as String,
                                       color as Graphics.ColorType) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.BANNER_TEXT_Y, Graphics.FONT_SMALL, title,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawSummaryRow(dc as Dc, baselineY as Number, up as Boolean,
                                    count as Number, noun as String,
                                    value as String) as Void {
        dc.setColor(up ? Config.COLOR_ASCENT : Config.COLOR_DESCENT,
            Graphics.COLOR_TRANSPARENT);
        drawTriangle(dc, Config.SUMMARY_ARROW_X,
            baselineY - Config.SUMMARY_ARROW_H, Config.SUMMARY_ARROW_W,
            Config.SUMMARY_ARROW_H, up);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.SUMMARY_TEXT_X, baselineY, Graphics.FONT_XTINY,
            count.format("%d") + " " + noun, Graphics.TEXT_JUSTIFY_LEFT);
        drawAt(dc, Config.SUMMARY_VALUE_X, baselineY, Graphics.FONT_TINY, value,
            Graphics.TEXT_JUSTIFY_RIGHT);
    }

    private function drawToast(dc as Dc) as Void {
        switch (_toastKind) {
            case Config.TOAST_PAUSE:  drawPauseToast(dc);  return;
            case Config.TOAST_RESUME: drawResumeToast(dc); return;
        }
        drawModeToast(dc);
    }

    //! Wejście w auto-pauzę. Komunikat podaje **powód** — bez niego pauza wygląda
    //! jak zawieszenie zegarka.
    private function drawPauseToast(dc as Dc) as Void {
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(Config.CENTER_X, Config.ICON_CENTER_Y, Config.ICON_RADIUS);
        dc.setPenWidth(1);
        dc.fillRectangle(Config.ICON_BAR_LEFT_X, Config.ICON_BAR_TOP,
            Config.ICON_BAR_W, Config.ICON_BAR_H);
        dc.fillRectangle(Config.ICON_BAR_RIGHT_X, Config.ICON_BAR_TOP,
            Config.ICON_BAR_W, Config.ICON_BAR_H);

        drawAt(dc, Config.CENTER_X, Config.ICON_TITLE_Y, Graphics.FONT_SMALL,
            _toastAutoPause, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.ICON_LINE1_Y, Graphics.FONT_XTINY,
            _pauseReason, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_DESCENT, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.ICON_LINE2_Y, Graphics.FONT_XTINY,
            _toastOnlyDescent, Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Wznowienie — symetryczne potwierdzenie powrotu do nagrywania.
    private function drawResumeToast(dc as Dc) as Void {
        var stats = _manager.getStats();

        dc.setColor(Config.COLOR_OK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(Config.CENTER_X, Config.ICON_CENTER_Y, Config.ICON_RADIUS);
        dc.setPenWidth(1);
        dc.fillPolygon([
            [Config.ICON_PLAY_LEFT, Config.ICON_PLAY_TOP],
            [Config.ICON_PLAY_RIGHT, Config.ICON_CENTER_Y],
            [Config.ICON_PLAY_LEFT, Config.ICON_PLAY_BOTTOM]
        ] as Array<Point2D>);

        drawAt(dc, Config.CENTER_X, Config.ICON_TITLE_Y, Graphics.FONT_SMALL,
            _toastRecording, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.ICON_LINE1_Y, Graphics.FONT_XTINY,
            Fmt.kmh(stats.getCurrentSpeed()) + " " + _unitKmh,
            Graphics.TEXT_JUSTIFY_CENTER);

        var segment = (isAscent() ? _modeAscent : _modeDescent) + " · " + _segmentWord
            + " " + _manager.getState().getSegmentNumber().format("%d");
        drawAt(dc, Config.CENTER_X, Config.ICON_LINE2_Y, Graphics.FONT_XTINY, segment,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Ekran pauzy. Wartości zamrożone, ale **widoczne i przygaszone** — zamrożone
    //! dane to nadal dane. Na dole warunek wznowienia napisany wprost: bez niego
    //! użytkownik przy 3,5 km/h nie wie, czy zegarek działa zgodnie z projektem.
    private function drawPaused(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawTopBar(dc);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, Config.BANNER_TOP, dc.getWidth(), Config.BANNER_H);
        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.BANNER_TEXT_Y, Graphics.FONT_MEDIUM,
            _titlePause, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.PRIMARY_LABEL_Y, Graphics.FONT_XTINY,
            isAscent() ? _lblAscentTime : _lblDescentTime, Graphics.TEXT_JUSTIFY_CENTER);
        drawAt(dc, Config.CENTER_X, Config.PRIMARY_VALUE_Y, _fontPrimary,
            Fmt.duration(stats.getSegmentTime()), Graphics.TEXT_JUSTIFY_CENTER);

        drawRule(dc, Config.RULE_TOP_Y);
        drawDivider(dc, Config.DIVIDER_TOP_Y, Config.DIVIDER_BOTTOM_Y);
        drawDimmedField(dc, Config.PAIR_LEFT_X, _lblDistance,
            Fmt.km(stats.getSegmentDistance()));
        drawDimmedField(dc, Config.PAIR_RIGHT_X, _lblSpeed,
            Fmt.kmh(stats.getCurrentSpeed()));
        drawRule(dc, Config.RULE_BOTTOM_Y);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.PAUSE_HINT_LABEL_Y, Graphics.FONT_XTINY,
            _lblResumeAt, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_DESCENT, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.PAUSE_HINT_VALUE_Y, Graphics.FONT_TINY,
            _resumeCondition, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawDimmedField(dc as Dc, x as Number, label as String,
                                     value as String) as Void {
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, x, Config.PAIR_LABEL_Y, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER);
        drawAt(dc, x, Config.PAIR_VALUE_Y, _fontPair, value,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Pełnoekranowe potwierdzenie zmiany trybu. Musi być czytelne kątem oka,
    //! bo dzieje się wtedy, gdy użytkownik nie patrzy na zegarek.
    private function drawModeToast(dc as Dc) as Void {
        var ascent = isAscent();

        dc.setColor(ascent ? Config.COLOR_ASCENT : Config.COLOR_DESCENT,
            Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 0, dc.getWidth(), dc.getHeight());

        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        drawTriangle(dc, Config.CENTER_X - Config.TOAST_ARROW_W / 2,
            Config.TOAST_ARROW_TOP, Config.TOAST_ARROW_W, Config.TOAST_ARROW_H, ascent);

        drawAt(dc, Config.CENTER_X, Config.TOAST_WORD_Y, Graphics.FONT_MEDIUM,
            ascent ? _modeAscent : _modeDescent, Graphics.TEXT_JUSTIFY_CENTER);

        dc.drawLine(Config.CENTER_X - Config.TOAST_RULE_HALF, Config.TOAST_RULE_Y,
            Config.CENTER_X + Config.TOAST_RULE_HALF, Config.TOAST_RULE_Y);

        var segment = _lblSegment + " "
            + _manager.getState().getSegmentNumber().format("%d");
        drawAt(dc, Config.CENTER_X, Config.TOAST_SEGMENT_Y, Graphics.FONT_SMALL,
            segment, Graphics.TEXT_JUSTIFY_CENTER);

        drawAt(dc, Config.CENTER_X, Config.TOAST_NOTE_Y, Graphics.FONT_XTINY,
            ascent ? _toastAscentNote : _toastDescentNote,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function isAscent() as Boolean {
        return _manager.getState().getMode() == Config.MODE_ASCENT;
    }

    // ------------------------------------------------- ekrany poza nagrywaniem

    //! Ekran startowy. Jakość fixa widoczna, zanim cokolwiek naciśniesz — nie
    //! startujemy na ślepo.
    private function drawIdle(dc as Dc) as Void {
        drawTopBar(dc);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SPLASH_TITLE_Y, Graphics.FONT_MEDIUM,
            _appName.toUpper(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_ASCENT, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(Config.SPLASH_RULE_X1, Config.SPLASH_RULE_Y,
            Config.SPLASH_RULE_X2 - Config.SPLASH_RULE_X1, 3);

        drawGpsBars(dc);
        drawGpsStatus(dc);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SPLASH_INFO_Y, Graphics.FONT_XTINY,
            Fmt.meters(_manager.getGpsAltitude()) + " " + _unitMeters,
            Graphics.TEXT_JUSTIFY_CENTER);

        // Bez przycisku „START” i bez podpowiedzi u dołu: stan GPS widać wprost
        // ze słupków, a ikony przy krawędzi mówią, który klawisz co robi.
        drawKeyHints(dc);
    }

    //! Ikony przy prawej krawędzi, na wysokości fizycznych przycisków:
    //! play przy START, strzałka wstecz przy BACK.
    private function drawKeyHints(dc as Dc) as Void {
        var size = Config.KEYHINT_SIZE;
        var half = size / 2;

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [Config.KEYHINT_X, Config.KEYHINT_START_Y - half],
            [Config.KEYHINT_X + size, Config.KEYHINT_START_Y],
            [Config.KEYHINT_X, Config.KEYHINT_START_Y + half]
        ] as Array<Point2D>);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawBackIcon(dc, Config.KEYHINT_X, Config.KEYHINT_BACK_Y, size);
    }

    //! Oczekiwanie na fix. Start nie jest blokowany — zablokowany start przy słabym
    //! sygnale w kotle to gwarantowana frustracja.
    private function drawAcquiring(dc as Dc) as Void {
        drawTopBar(dc);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.STARTING_TITLE_Y, Graphics.FONT_SMALL,
            _titleAcquiring, Graphics.TEXT_JUSTIFY_CENTER);

        drawGpsBars(dc);
        drawGpsStatus(dc);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.STARTING_COUNTER_Y, Graphics.FONT_XTINY,
            Fmt.seconds(_manager.getAcquiringSeconds()), Graphics.TEXT_JUSTIFY_CENTER);

        drawActionButton(dc, _actionStartAnyway, false);
        drawHint(dc, _hintCancel);
    }

    //! Menu zakończenia: Wznów / Zapisz / Odrzuć — i nic więcej. „Okrążenie” celowo
    //! nie występuje, lap tworzy wyłącznie zmiana trybu (AGENTS.md §7).
    private function drawFinish(dc as Dc) as Void {
        if (_confirmingDiscard) {
            drawDiscardConfirmation(dc);
            return;
        }
        drawFinishStat(dc);

        drawMenuItem(dc, Config.FINISH_ITEM_X, Config.FINISH_FIRST_TOP,
            Config.FINISH_ITEM_W, Config.FINISH_ITEM_H, _menuResume,
            _menuIndex == Config.MENU_RESUME, Config.COLOR_VALUE, Config.MENU_RESUME);
        drawMenuItem(dc, Config.FINISH_ITEM_X, Config.FINISH_SECOND_TOP,
            Config.FINISH_ITEM_W, Config.FINISH_ITEM_H, _menuSave,
            _menuIndex == Config.MENU_SAVE, Config.COLOR_OK, Config.MENU_SAVE);

        // Kreska oddziela akcję nieodwracalną od pozostałych.
        dc.setColor(Config.COLOR_RULE, Graphics.COLOR_TRANSPARENT);
        var half = halfChord(Config.FINISH_SEPARATOR_Y);
        dc.drawLine(Config.CENTER_X - half, Config.FINISH_SEPARATOR_Y,
            Config.CENTER_X + half, Config.FINISH_SEPARATOR_Y);

        drawMenuItem(dc, Config.FINISH_DISCARD_X, Config.FINISH_DISCARD_TOP,
            Config.FINISH_DISCARD_W, Config.FINISH_DISCARD_H, _menuDiscard,
            _menuIndex == Config.MENU_DISCARD, Config.COLOR_DANGER, Config.MENU_DISCARD);
    }

    //! Odrzucenie jest nieodwracalne, więc dostaje osobne pytanie — tak jak
    //! w natywnych aktywnościach. START potwierdza, DOWN cofa.
    private function drawDiscardConfirmation(dc as Dc) as Void {
        var stats = _manager.getStats();

        dc.setColor(Config.COLOR_DANGER, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_TITLE_Y, Graphics.FONT_SMALL,
            _confirmDiscard, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_DETAIL_Y, Graphics.FONT_XTINY,
            Fmt.duration(stats.getTimerTime()) + "   "
                + Fmt.km(stats.getDistance()) + " " + _unitKm,
            Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_DETAIL_Y + 26, Graphics.FONT_XTINY,
            _confirmIrreversible, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_DANGER, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_HINT1_Y, Graphics.FONT_SMALL,
            _hintConfirm, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_HINT2_Y, Graphics.FONT_SMALL,
            _hintCancelDown, Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Odliczanie do autozapisu. Pierścień na obwodzie tarczy kurczy się
    //! proporcjonalnie do pozostałego czasu — widać go kątem oka, bez czytania.
    //!
    //! Kolor: zieleń aplikacji, ta sama co przycisk ZAPISZ. Connect IQ nie
    //! udostępnia koloru motywu zegarka — w DeviceSettings nie ma takiego pola.
    private function drawAutosave(dc as Dc) as Void {
        var remaining = _manager.getAutosaveCountdown();

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.AUTOSAVE_LABEL_Y, Graphics.FONT_XTINY,
            _autosaveLabel, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.AUTOSAVE_VALUE_Y, _fontPrimary,
            remaining.format("%d"), Graphics.TEXT_JUSTIFY_CENTER);

        drawAutosaveHints(dc);
        drawCountdownRing(dc, remaining);
    }

    //! Ikony przy krawędziach, na wysokości fizycznych klawiszy: zapis pod START,
    //! cofnięcie pod BACK i pod DOWN. Sam kształt mówi, co się stanie — szybciej
    //! niż zdanie, którego i tak nikt nie przeczyta w trzydzieści sekund.
    private function drawAutosaveHints(dc as Dc) as Void {
        var size = Config.KEYHINT_SIZE;

        dc.setColor(Config.COLOR_OK, Graphics.COLOR_TRANSPARENT);
        drawMenuIcon(dc, Config.MENU_SAVE, Config.KEYHINT_X,
            Config.KEYHINT_START_Y, size);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawBackIcon(dc, Config.KEYHINT_X, Config.KEYHINT_BACK_Y, size);
        drawBackIcon(dc, Config.KEYHINT_LEFT_X, Config.KEYHINT_BACK_Y, size);
    }

    private function drawBackIcon(dc as Dc, left as Number, centerY as Number,
                                  size as Number) as Void {
        var half = size / 2;
        dc.fillPolygon([
            [left + size, centerY - half],
            [left, centerY],
            [left + size, centerY + half]
        ] as Array<Point2D>);
    }

    private function drawCountdownRing(dc as Dc, remaining as Number) as Void {
        if (remaining <= 0) {
            return;
        }
        dc.setColor(Config.COLOR_OK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Config.AUTOSAVE_RING_W);

        var sweep = 360 * remaining / Config.AUTOSAVE_COUNTDOWN_SEC;
        if (sweep >= 360) {
            // Pełny obwód jako łuk byłby zdegenerowany — rysujemy okrąg.
            dc.drawCircle(Config.CENTER_X, Config.CENTER_Y, Config.AUTOSAVE_RING_R);
        } else {
            var end = Config.AUTOSAVE_RING_START_DEG - sweep;
            if (end < 0) {
                end += 360;
            }
            dc.drawArc(Config.CENTER_X, Config.CENTER_Y, Config.AUTOSAVE_RING_R,
                Graphics.ARC_CLOCKWISE, Config.AUTOSAVE_RING_START_DEG, end);
        }
        dc.setPenWidth(1);
    }

    //! Bilans aktywności zamiast pytania „zakończyć?”. Pytanie i tak wynika
    //! z widocznych opcji, a te 68 pikseli lepiej wykorzystać na liczby, których
    //! nigdzie indziej nie widać. Kolejna wartość co FINISH_STAT_SECONDS sekund.
    private function drawFinishStat(dc as Dc) as Void {
        var stats = _manager.getStats();
        var index = (_manager.getTicks() / Config.FINISH_STAT_SECONDS)
            % Config.FINISH_STAT_COUNT;

        var label = _statTime;
        var value = Fmt.duration(stats.getTimerTime());
        switch (index) {
            case Config.FINISH_STAT_DISTANCE:
                label = _lblDistance;
                value = Fmt.km(stats.getDistance()) + " " + _unitKm;
                break;
            case Config.FINISH_STAT_HR:
                label = _lblHrAvg;
                value = Fmt.integer(stats.getAverageHeartRate());
                break;
            case Config.FINISH_STAT_CALORIES:
                label = _lblCalories;
                value = Fmt.integer(stats.getCalories()) + " " + _unitKcal;
                break;
            case Config.FINISH_STAT_ASCENT:
                label = _lblAscents;
                value = Fmt.gain(stats.getTotalAscent()) + " " + _unitMeters;
                break;
            case Config.FINISH_STAT_MAX_SPEED:
                label = _lblVMax;
                value = Fmt.kmh(stats.getMaxSpeed()) + " " + _unitKmh;
                break;
        }

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.FINISH_STAT_LABEL_Y, Graphics.FONT_XTINY,
            label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.FINISH_STAT_VALUE_Y, Graphics.FONT_TINY,
            value, Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Zaznaczona pozycja jest wypełniona, pozostałe mają sam obrys — na ekranie
    //! obsługiwanym przyciskami zaznaczenie musi być widoczne z odległości.
    private function drawMenuItem(dc as Dc, x as Number, top as Number, w as Number,
                                  h as Number, label as String, selected as Boolean,
                                  color as Graphics.ColorType, kind as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (selected) {
            dc.fillRectangle(x, top, w, h);
            dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.setPenWidth(2);
            dc.drawRectangle(x, top, w, h);
            dc.setPenWidth(1);
        }

        // Ikona i tekst jako jedna grupa wyśrodkowana w przycisku — ikona sama
        // w sobie mówi, co się stanie, szybciej niż przeczytane słowo.
        var textW = dc.getTextWidthInPixels(label, Graphics.FONT_SMALL);
        var groupW = Config.MENU_ICON_SIZE + Config.MENU_ICON_GAP + textW;
        var iconLeft = x + (w - groupW) / 2;
        var centerY = top + h / 2;
        drawMenuIcon(dc, kind, iconLeft, centerY, Config.MENU_ICON_SIZE);
        dc.drawText(iconLeft + Config.MENU_ICON_SIZE + Config.MENU_ICON_GAP + textW / 2,
            centerY, Graphics.FONT_SMALL, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawMenuIcon(dc as Dc, kind as Number, left as Number,
                                  centerY as Number, size as Number) as Void {
        var half = size / 2;
        if (kind == Config.MENU_RESUME) {
            dc.fillPolygon([
                [left, centerY - half],
                [left + size, centerY],
                [left, centerY + half]
            ] as Array<Point2D>);
            return;
        }
        if (kind == Config.MENU_SAVE) {
            // Strzałka w dół nad podstawką — uniwersalny „zapisz”.
            dc.fillRectangle(left + half - 2, centerY - half, 4, half);
            dc.fillPolygon([
                [left + half - 6, centerY - 1],
                [left + half + 6, centerY - 1],
                [left + half, centerY + half - 4]
            ] as Array<Point2D>);
            dc.fillRectangle(left, centerY + half - 2, size, 3);
            return;
        }
        // Kosz: uchwyt, pokrywa, zwężający się korpus.
        dc.fillRectangle(left + size / 3, centerY - half - 2, size / 3, 2);
        dc.fillRectangle(left, centerY - half + 1, size, 3);
        dc.fillPolygon([
            [left + 2, centerY - half + 5],
            [left + size - 2, centerY - half + 5],
            [left + size - 4, centerY + half],
            [left + 4, centerY + half]
        ] as Array<Point2D>);
    }

    //! Cztery słupki o wspólnej podstawie, wypełnione wg Position.Quality (0-4).
    private function drawGpsBars(dc as Dc) as Void {
        var quality = _manager.getGpsQuality();
        for (var i = 0; i < Config.GPS_BAR_COUNT; i++) {
            var h = Config.GPS_BAR_MIN_H + i * Config.GPS_BAR_GROW;
            // Biały na ciemnym tle czyta się najlepiej — liczy się liczba kresek,
            // nie ich barwa. Zieleń zostaje tylko na pełnym sygnale, bo jest
            // równie czytelna i od razu mówi „gotowe”.
            var filled = (i < quality);
            var barColor = Config.COLOR_RULE;
            if (filled) {
                barColor = (quality >= Position.QUALITY_GOOD)
                    ? Config.COLOR_OK
                    : Config.COLOR_VALUE;
            }
            dc.setColor(barColor, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(Config.GPS_BAR_FIRST_X + i * Config.GPS_BAR_STEP,
                Config.GPS_BAR_BOTTOM - h, Config.GPS_BAR_W, h);
        }
    }

    private function drawGpsStatus(dc as Dc) as Void {
        dc.setColor(gpsColor(), Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.GPS_STATUS_Y, Graphics.FONT_XTINY,
            gpsLabel(), Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function gpsLabel() as String {
        // Odbiornik, którego nie udało się uruchomić, wygląda tak samo jak brak
        // sygnału — a to zupełnie inna sytuacja i inne działanie użytkownika.
        if (_manager.getGnssMode() == GNSS_UNAVAILABLE) {
            return _gpsUnavailable;
        }
        switch (_manager.getGpsQuality()) {
            case Position.QUALITY_GOOD:       return _gpsReady;
            case Position.QUALITY_USABLE:     return _gpsUsable;
            case Position.QUALITY_POOR:       return _gpsPoor;
            case Position.QUALITY_LAST_KNOWN: return _gpsLastKnown;
        }
        return _gpsNone;
    }

    private function gpsColor() as Graphics.ColorType {
        var quality = _manager.getGpsQuality();
        if (quality >= Position.QUALITY_USABLE) {
            return Config.COLOR_OK;
        }
        if (quality >= Position.QUALITY_LAST_KNOWN) {
            return Config.COLOR_WARN;
        }
        return Config.COLOR_DANGER;
    }

    private function drawActionButton(dc as Dc, label as String,
                                      filled as Boolean) as Void {
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        if (filled) {
            dc.fillRectangle(Config.ACTION_X, Config.ACTION_TOP, Config.ACTION_W,
                Config.ACTION_H);
            dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.setPenWidth(2);
            dc.drawRectangle(Config.ACTION_X, Config.ACTION_TOP, Config.ACTION_W,
                Config.ACTION_H);
            dc.setPenWidth(1);
        }
        dc.drawText(Config.CENTER_X, Config.ACTION_TOP + Config.ACTION_H / 2,
            Graphics.FONT_SMALL, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawHint(dc as Dc, hint as String) as Void {
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.HINT_Y, Graphics.FONT_XTINY, hint,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    // --------------------------------------------------------- elementy układu

    //! Godzina i bateria — obecne na każdym ekranie, także poza nagrywaniem.
    //! Na wielogodzinnej trasie obie są decyzją bezpieczeństwa i nie powinny
    //! wymagać szukania po ekranach.
    private function drawTopBar(dc as Dc) as Void {
        if (isGpsLost()) {
            drawGpsWarningBar(dc);
            return;
        }
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        var battery = System.getSystemStats().battery;
        drawAt(dc, Config.CENTER_X, Config.TOPBAR_Y, Graphics.FONT_XTINY,
            formatClock() + " | " + battery.format("%d") + "%",
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Utrata fixa w trakcie nagrywania zabiera pasek godziny i baterii.
    //! Bez tego dystans po prostu przestaje rosnąć, a użytkownik dowiaduje się
    //! o tym dopiero po wycieczce, patrząc na ucięty ślad.
    private function drawGpsWarningBar(dc as Dc) as Void {
        dc.setColor(Config.COLOR_WARN, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, Config.WARN_BAR_TOP, dc.getWidth(), Config.WARN_BAR_H);
        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.TOPBAR_Y, Graphics.FONT_XTINY,
            _manager.getGnssMode() == GNSS_UNAVAILABLE ? _gpsUnavailable : _gpsLost,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Tylko w trakcie trwającej aktywności — na ekranie startowym stan GPS
    //! jest i tak pokazany słupkami i opisem.
    private function isGpsLost() as Boolean {
        if (!_manager.getState().isActive()) {
            return false;
        }
        return _manager.getGnssMode() == GNSS_UNAVAILABLE
            || _manager.getGpsQuality() < Config.GPS_WARN_BELOW;
    }

    //! Pasek trybu: kolor, słowo i strzałka. Trzy nośniki tej samej informacji —
    //! sam kolor nie wystarczy na MIP w słońcu i w goglach (docs/EKRANY.md §2).
    private function drawModeBanner(dc as Dc) as Void {
        var ascent = isAscent();
        var color = ascent ? Config.COLOR_ASCENT : Config.COLOR_DESCENT;
        var label = ascent ? _modeAscent : _modeDescent;

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, Config.BANNER_TOP, dc.getWidth(), Config.BANNER_H);

        // Strzałka i słowo tworzą jedną grupę wyśrodkowaną na tarczy — pozycje
        // liczone z szerokości tekstu, żeby zmiana fontu nie rozjechała układu.
        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        var textW = dc.getTextWidthInPixels(label, Graphics.FONT_MEDIUM);
        var groupW = Config.ARROW_W + Config.ARROW_GAP + textW;
        var arrowX = Config.CENTER_X - groupW / 2;
        drawArrow(dc, arrowX, Config.BANNER_TEXT_Y, ascent);
        drawAt(dc, arrowX + Config.ARROW_W + Config.ARROW_GAP + textW / 2,
            Config.BANNER_TEXT_Y, Graphics.FONT_MEDIUM, label,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Tytuł ekranów wspólnych — ten sam slot co pasek trybu, ale bez koloru.
    private function drawPlainTitle(dc as Dc, title as String) as Void {
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.BANNER_TEXT_Y, Graphics.FONT_SMALL, title,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Strzałka rysowana wielokątem, nie znakiem Unicode — glify strzałek nie są
    //! gwarantowane w foncie systemowym, trójkąt jest.
    private function drawArrow(dc as Dc, x as Number, baselineY as Number,
                               up as Boolean) as Void {
        var top = baselineY - Config.ARROW_TOP_OFFSET;
        var height = Config.ARROW_TOP_OFFSET - Config.ARROW_BOTTOM_OFFSET;
        drawTriangle(dc, x, top, Config.ARROW_W, height, up);
    }

    private function drawTriangle(dc as Dc, left as Number, top as Number,
                                  w as Number, h as Number, up as Boolean) as Void {
        var bottom = top + h;
        var middle = left + w / 2;
        var pts = up
            ? [[left, bottom], [left + w, bottom], [middle, top]]
            : [[left, top], [left + w, top], [middle, bottom]];
        dc.fillPolygon(pts as Array<Point2D>);
    }

    private function drawPrimary(dc as Dc, label as String, value as String) as Void {
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.PRIMARY_LABEL_Y, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.PRIMARY_VALUE_Y, _fontPrimary, value,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawPair(dc as Dc, leftLabel as String, leftValue as String,
                              rightLabel as String, rightValue as String) as Void {
        drawRule(dc, Config.RULE_TOP_Y);
        drawDivider(dc, Config.DIVIDER_TOP_Y, Config.DIVIDER_BOTTOM_Y);
        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.PAIR_LABEL_Y, Config.PAIR_VALUE_Y,
            leftLabel, leftValue, _fontPair);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.PAIR_LABEL_Y, Config.PAIR_VALUE_Y,
            rightLabel, rightValue, _fontPair);
        drawRule(dc, Config.RULE_BOTTOM_Y);
    }

    private function drawMiniPair(dc as Dc, leftLabel as String, leftValue as String,
                                  rightLabel as String, rightValue as String) as Void {
        drawLabelValue(dc, Config.MINI_LEFT_X, Config.MINI_LABEL_Y, Config.MINI_VALUE_Y,
            leftLabel, leftValue, Graphics.FONT_TINY);
        drawLabelValue(dc, Config.MINI_RIGHT_X, Config.MINI_LABEL_Y, Config.MINI_VALUE_Y,
            rightLabel, rightValue, Graphics.FONT_TINY);
    }

    private function drawMiniSingle(dc as Dc, label as String, value as String) as Void {
        drawLabelValue(dc, Config.CENTER_X, Config.MINI_LABEL_Y, Config.MINI_VALUE_Y,
            label, value, Graphics.FONT_TINY);
    }

    private function drawLabelValue(dc as Dc, x as Number, labelY as Number,
                                    valueY as Number, label as String, value as String,
                                    valueFont as FontType) as Void {
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, x, labelY, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, x, valueY, valueFont, value, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawRule(dc as Dc, y as Number) as Void {
        dc.setColor(Config.COLOR_RULE, Graphics.COLOR_TRANSPARENT);
        var half = halfChord(y);
        dc.drawLine(Config.CENTER_X - half, y, Config.CENTER_X + half, y);
    }

    private function drawDivider(dc as Dc, topY as Number, bottomY as Number) as Void {
        dc.setColor(Config.COLOR_RULE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(Config.CENTER_X, topY, Config.CENTER_X, bottomY);
    }

    private function drawPageDots(dc as Dc, current as Number,
                                  total as Number) as Void {
        for (var i = 0; i < total; i++) {
            var active = (i == current);
            dc.setColor(active ? Config.COLOR_VALUE : Config.COLOR_RULE,
                Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(Config.DOTS_X, Config.DOTS_FIRST_Y + i * Config.DOTS_STEP,
                active ? Config.DOT_R_ACTIVE : Config.DOT_R_IDLE);
        }
    }

    // -------------------------------------------------------------- narzędzia

    //! drawText pozycjonuje po górnej krawędzi, a siatka w docs/EKRANY.md §2a
    //! operuje liniami bazowymi. Ta różnica to wysokość ascentu fontu.
    private function drawAt(dc as Dc, x as Number, baselineY as Number, font as FontType,
                            text as String, justify as Number) as Void {
        dc.drawText(x, baselineY - Graphics.getFontAscent(font), font, text, justify);
    }

    //! Połowa cięciwy okręgu na danej wysokości — ekran jest okrągły, więc
    //! dostępna szerokość zależy od y.
    private function halfChord(y as Number) as Number {
        var dy = y - Config.CENTER_Y;
        var squared = Config.RADIUS * Config.RADIUS - dy * dy;
        if (squared <= 0) {
            return 0;
        }
        return Math.sqrt(squared).toNumber();
    }

    private function usableWidth(y as Number) as Number {
        var w = 2 * halfChord(y) - Config.EDGE_MARGIN;
        return (w > 0) ? w : 0;
    }

    //! Największy font numeryczny, w którym tekst wzorcowy mieści się w zadanej
    //! szerokości. Kolejność ustalana pomiarem, nie nazwą — nazwy fontów Garmina
    //! nie odzwierciedlają ich rozmiaru.
    private function pickNumberFont(dc as Dc, sample as String,
                                    maxWidth as Number) as FontType {
        var fonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ];
        for (var i = 0; i < fonts.size(); i++) {
            for (var j = i + 1; j < fonts.size(); j++) {
                if (dc.getFontHeight(fonts[j]) > dc.getFontHeight(fonts[i])) {
                    var tmp = fonts[i];
                    fonts[i] = fonts[j];
                    fonts[j] = tmp;
                }
            }
        }
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(sample, fonts[i]) <= maxWidth) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    private function formatClock() as String {
        var now = System.getClockTime();
        return now.hour.format("%02d") + ":" + now.min.format("%02d");
    }

    private function loadStrings() as Void {
        _modeAscent = WatchUi.loadResource(Rez.Strings.ModeAscent) as String;
        _modeDescent = WatchUi.loadResource(Rez.Strings.ModeDescent) as String;
        _titleHr = WatchUi.loadResource(Rez.Strings.TitleHr) as String;
        _titleStatus = WatchUi.loadResource(Rez.Strings.TitleStatus) as String;

        _lblAscentTime = WatchUi.loadResource(Rez.Strings.LblAscentTime) as String;
        _lblDistance = WatchUi.loadResource(Rez.Strings.LblDistance) as String;
        _lblHrShort = WatchUi.loadResource(Rez.Strings.LblHrShort) as String;
        _lblSegmentGain = WatchUi.loadResource(Rez.Strings.LblSegmentGain) as String;
        _lblDescents = WatchUi.loadResource(Rez.Strings.LblDescents) as String;
        _lblAltitude = WatchUi.loadResource(Rez.Strings.LblAltitude) as String;
        _lblSpeed = WatchUi.loadResource(Rez.Strings.LblSpeed) as String;
        _lblVAvg = WatchUi.loadResource(Rez.Strings.LblVAvg) as String;
        _lblElevationGain = WatchUi.loadResource(Rez.Strings.LblElevationGain) as String;
        _lblHrAvg = WatchUi.loadResource(Rez.Strings.LblHrAvg) as String;
        _lblHrMax = WatchUi.loadResource(Rez.Strings.LblHrMax) as String;
        _titleEffort = WatchUi.loadResource(Rez.Strings.TitleEffort) as String;
        _lblVMax = WatchUi.loadResource(Rez.Strings.LblVMax) as String;
        _unitBpm = WatchUi.loadResource(Rez.Strings.UnitBpm) as String;
        _lblCalories = WatchUi.loadResource(Rez.Strings.LblCalories) as String;
        _lblSunset = WatchUi.loadResource(Rez.Strings.LblSunset) as String;
        _lblStart = WatchUi.loadResource(Rez.Strings.LblStart) as String;
        _lblZone = WatchUi.loadResource(Rez.Strings.LblZone) as String;
        _titleSaved = WatchUi.loadResource(Rez.Strings.TitleSaved) as String;
        _lblTotalTime = WatchUi.loadResource(Rez.Strings.LblTotalTime) as String;
        _lblTimeShort = WatchUi.loadResource(Rez.Strings.LblTimeShort) as String;
        _confirmDiscard = WatchUi.loadResource(Rez.Strings.ConfirmDiscard) as String;
        _confirmIrreversible =
            WatchUi.loadResource(Rez.Strings.ConfirmIrreversible) as String;
        _hintConfirm = WatchUi.loadResource(Rez.Strings.HintConfirm) as String;
        _hintCancelDown = WatchUi.loadResource(Rez.Strings.HintCancelDown) as String;
        _autosaveLabel = WatchUi.loadResource(Rez.Strings.AutosaveLabel) as String;
        _ascentOne = WatchUi.loadResource(Rez.Strings.AscentOne) as String;
        _ascentFew = WatchUi.loadResource(Rez.Strings.AscentFew) as String;
        _ascentMany = WatchUi.loadResource(Rez.Strings.AscentMany) as String;
        _descentOne = WatchUi.loadResource(Rez.Strings.DescentOne) as String;
        _descentFew = WatchUi.loadResource(Rez.Strings.DescentFew) as String;
        _descentMany = WatchUi.loadResource(Rez.Strings.DescentMany) as String;
        _lapOne = WatchUi.loadResource(Rez.Strings.LapOne) as String;
        _lapFew = WatchUi.loadResource(Rez.Strings.LapFew) as String;
        _lapMany = WatchUi.loadResource(Rez.Strings.LapMany) as String;
        _lblAvgShort = WatchUi.loadResource(Rez.Strings.LblAvgShort) as String;
        _lblMaxShort = WatchUi.loadResource(Rez.Strings.LblMaxShort) as String;

        try {
            _hrZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
        } catch (e) {
            // Brak profilu lub uprawnienia: pasek stref narysuje się bez
            // podświetlenia, zamiast zabić aplikację przy starcie.
            _hrZones = null;
        }
        _zoneNames = [
            WatchUi.loadResource(Rez.Strings.Zone1) as String,
            WatchUi.loadResource(Rez.Strings.Zone2) as String,
            WatchUi.loadResource(Rez.Strings.Zone3) as String,
            WatchUi.loadResource(Rez.Strings.Zone4) as String,
            WatchUi.loadResource(Rez.Strings.Zone5) as String
        ];
        _zoneColors = [
            Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_BLUE,
            Graphics.COLOR_GREEN,
            Graphics.COLOR_ORANGE,
            Graphics.COLOR_RED
        ];

        _titleAcquiring = WatchUi.loadResource(Rez.Strings.TitleAcquiring) as String;
        _actionStartAnyway = WatchUi.loadResource(Rez.Strings.ActionStartAnyway) as String;
        _hintCancel = WatchUi.loadResource(Rez.Strings.HintCancel) as String;
        _gpsReady = WatchUi.loadResource(Rez.Strings.GpsReady) as String;
        _gpsUsable = WatchUi.loadResource(Rez.Strings.GpsUsable) as String;
        _gpsPoor = WatchUi.loadResource(Rez.Strings.GpsPoor) as String;
        _gpsLastKnown = WatchUi.loadResource(Rez.Strings.GpsLastKnown) as String;
        _gpsNone = WatchUi.loadResource(Rez.Strings.GpsNone) as String;
        _gpsUnavailable = WatchUi.loadResource(Rez.Strings.GpsUnavailable) as String;
        _gpsLost = WatchUi.loadResource(Rez.Strings.GpsLost) as String;
        _appName = WatchUi.loadResource(Rez.Strings.AppName) as String;
        _menuSave = WatchUi.loadResource(Rez.Strings.MenuSave) as String;
        _menuResume = WatchUi.loadResource(Rez.Strings.MenuResume) as String;
        _menuDiscard = WatchUi.loadResource(Rez.Strings.MenuDiscard) as String;
        _lblDrop = WatchUi.loadResource(Rez.Strings.LblDrop) as String;
        _lblDescentDrop = WatchUi.loadResource(Rez.Strings.LblDescentDrop) as String;
        _lblAscents = WatchUi.loadResource(Rez.Strings.LblAscents) as String;
        _lblDescentTime = WatchUi.loadResource(Rez.Strings.LblDescentTime) as String;
        _lblSegment = WatchUi.loadResource(Rez.Strings.LblSegment) as String;
        _toastAscentNote = WatchUi.loadResource(Rez.Strings.ToastAscentNote) as String;
        _toastDescentNote = WatchUi.loadResource(Rez.Strings.ToastDescentNote) as String;

        _titlePause = WatchUi.loadResource(Rez.Strings.TitlePause) as String;
        _toastAutoPause = WatchUi.loadResource(Rez.Strings.ToastAutoPause) as String;
        _toastOnlyDescent = WatchUi.loadResource(Rez.Strings.ToastOnlyDescent) as String;
        _toastRecording = WatchUi.loadResource(Rez.Strings.ToastRecording) as String;
        _lblResumeAt = WatchUi.loadResource(Rez.Strings.LblResumeAt) as String;
        _wordBelow = WatchUi.loadResource(Rez.Strings.WordBelow) as String;
        _wordFor = WatchUi.loadResource(Rez.Strings.WordFor) as String;
        _unitKmh = WatchUi.loadResource(Rez.Strings.UnitKmh) as String;
        _unitSec = WatchUi.loadResource(Rez.Strings.UnitSec) as String;
        _unitKm = WatchUi.loadResource(Rez.Strings.UnitKm) as String;
        _unitKcal = WatchUi.loadResource(Rez.Strings.UnitKcal) as String;
        _unitMeters = WatchUi.loadResource(Rez.Strings.UnitMeters) as String;

        _statTime = WatchUi.loadResource(Rez.Strings.StatTime) as String;
    }
}
