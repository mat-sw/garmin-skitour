import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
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
    //! Ręczna pauza ze schowanym menu: ekrany danych + czerwony pierścień.
    private var _menuHidden as Boolean = false;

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
    private var _confirmDiscard1 as String = "";
    private var _confirmDiscard2 as String = "";
    private var _confirmIrreversible as String = "";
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
    private var _zoneDimColors as Array<Graphics.ColorType> = [];
    //! Odcienie segmentów łuku GPS, od ciemnego do jasnego. MIP ma tylko
    //! cztery szarości, więc dwa środkowe segmenty dzielą jedną.
    private var _gpsShades as Array<Graphics.ColorType> = [];
    private var _gpsLabel as String = "";
    private var _actionStart as String = "";
    private var _hintBackExit as String = "";
    private var _skierIcon as WatchUi.BitmapResource?;
    private var _gpsUnavailable as String = "";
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
        _appName = _appName.toUpper();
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

        var state = _manager.getState().get();
        switch (state) {
            case STATE_IDLE:      drawIdle(dc);      return;
            case STATE_PAUSED:    drawPaused(dc);    return;
            case STATE_AUTOSAVE:  drawAutosave(dc);  return;
            case STATE_SUMMARY:   drawSummary(dc);   return;
            case STATE_FINISHED:
                if (!_menuHidden) {
                    drawFinish(dc);
                    return;
                }
                break;
        }

        switch (_page) {
            case Config.PAGE_MAIN:      drawMain(dc);      break;
            case Config.PAGE_ELEVATION: drawElevation(dc); break;
            case Config.PAGE_HR:        drawHeartRate(dc); break;
            case Config.PAGE_STATUS:    drawStatus(dc);    break;
        }

        drawPageDots(dc, _page, Config.PAGE_COUNT);

        if (state == STATE_FINISHED) {
            drawStoppedRing(dc);
        }
    }

    //! Ręczna pauza ze schowanym menu, jak w natywnych aktywnościach: dane
    //! normalnie, a czerwony pierścień na obręczy mówi, że timer stoi. Celowo
    //! inaczej niż auto-pauza, która ma własny ekran z warunkiem wznowienia.
    private function drawStoppedRing(dc as Dc) as Void {
        dc.setColor(Config.COLOR_DANGER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Config.STOPPED_RING_W);
        dc.drawCircle(Config.CENTER_X, Config.CENTER_Y,
            Config.RADIUS - Config.STOPPED_RING_W / 2);
        dc.setPenWidth(1);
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
        _menuHidden = false;
    }

    function isMenuHidden() as Boolean {
        return _menuHidden;
    }

    //! BACK w menu pauzy: powrót na ekrany danych, pauza trwa.
    function hideMenu() as Void {
        _menuHidden = true;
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
    //! od trybu — a tryb i tak sygnalizuje nagłówek.
    private function drawMain(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawModeHeader(dc);
        if (isAscent()) {
            // Wysokość bezwzględna jest na ekranie 2 — powtarzanie jej tutaj
            // zajmowało miejsce bez nowej informacji.
            drawPrimary(dc, _lblAscentTime, Fmt.duration(stats.getSegmentTime()));
            drawPair(dc,
                _lblVAvg, Fmt.kmh(stats.getSegmentAverageSpeed()),
                _lblSpeed, Fmt.kmh(stats.getCurrentSpeed()));
        } else {
            drawPrimary(dc, _lblDescentTime, Fmt.duration(stats.getSegmentTime()));
            drawPair(dc,
                _lblVMax, Fmt.kmh(stats.getSegmentMaxSpeed()),
                _lblSpeed, Fmt.kmh(stats.getCurrentSpeed()));
        }
        drawMiniPair(dc,
            _lblDistance, Fmt.km(stats.getSegmentDistance()),
            _lblHrShort, Fmt.integer(stats.getHeartRate()), distanceColor());
    }

    //! Bez fixa dystans przestaje rosnąć — szarzeje, żeby nie udawał aktualnego.
    private function distanceColor() as Graphics.ColorType {
        return _manager.isGpsLost() ? Config.COLOR_LABEL : Config.COLOR_VALUE;
    }

    //! Ten sam układ w obu trybach, odwrócone priorytety: na podejściu na górze
    //! jest przyrost, na zjeździe spadek.
    private function drawElevation(dc as Dc) as Void {
        var stats = _manager.getStats();
        drawModeHeader(dc);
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

    //! Ekran wspólny dla obu trybów — bez nagłówka trybu i bez koloru trybu.
    //!
    //! Strefy pochodzą z profilu użytkownika, nie z zaślepki. Gdy tętna nie ma
    //! albo profil nie zwróci kompletu granic, pasek rysuje się bez podświetlenia.
    private function drawHeartRate(dc as Dc) as Void {
        var stats = _manager.getStats();
        var heartRate = stats.getHeartRate();
        var zone = zoneFor(heartRate);

        // Pasek i tytuł niżej, żeby plakietka GPS w linii godziny nie wychodziła
        // poza okrąg. Reszta bloku już stoi wysoko — patrz Config.HR_VALUE_Y.
        drawTopBar(dc, Config.COMMON_SHIFT_Y);
        drawPlainTitle(dc, _titleHr, Config.COMMON_SHIFT_Y);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.HR_VALUE_X, Config.HR_VALUE_Y, _fontPair,
            Fmt.integer(heartRate), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.HR_UNIT_X, Config.HR_VALUE_Y, Graphics.FONT_XTINY, _unitBpm,
            Graphics.TEXT_JUSTIFY_LEFT);

        for (var i = 0; i < Config.HR_ZONE_COUNT; i++) {
            var active = (i == zone);
            // Nieaktywne przygaszone, jak w modelu — w pełnym kolorze aktywna
            // strefa ginęła wśród pozostałych mimo większej wysokości.
            dc.setColor((active ? _zoneColors[i] : _zoneDimColors[i]) as Graphics.ColorType,
                Graphics.COLOR_TRANSPARENT);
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

    //! Indeks strefy 0-4 dla danego tętna albo HR_ZONE_NONE, gdy nie ma tętna
    //! lub profilu.
    //!
    //! zones[0] to minimum strefy 1, zones[i] dla i = 1..4 to maksimum strefy i.
    //! Tętno poniżej minimum strefy 1 (np. 90 przy granicy ~95) też jest strefą 1,
    //! jak w natywnych aktywnościach — inaczej w spoczynku nie świeci nic.
    private function zoneFor(heartRate as Number?) as Number {
        var zones = _hrZones;
        if (heartRate == null || zones == null
                || zones.size() < Config.HR_BOUNDARY_COUNT) {
            return Config.HR_ZONE_NONE;
        }
        for (var i = Config.HR_ZONE_COUNT - 1; i > 0; i--) {
            if (heartRate >= (zones[i] as Number)) {
                return i;
            }
        }
        return 0;
    }

    //! Ekran wspólny dla obu trybów.
    //!
    //! Wielka godzina zniknęła: jest na pasku górnym na każdym ekranie, więc
    //! powtarzanie jej tutaj było marnowaniem najlepszego miejsca. Pole główne
    //! dostał **całkowity czas aktywności** — jedyne miejsce, gdzie widać go
    //! w trakcie nagrywania (ekran 1 pokazuje czas segmentu, ekran 3 czas w ruchu).
    private function drawStatus(dc as Dc) as Void {
        var stats = _manager.getStats();
        // Cały ekran (poza kropkami) niżej — miejsce na plakietkę GPS w linii
        // godziny, która przy y=22 wychodziła poza okrąg.
        var dy = Config.COMMON_SHIFT_Y;
        drawTopBar(dc, dy);
        drawPlainTitle(dc, _titleStatus, dy);

        // Górny wiersz w układzie pary: dystans **całej aktywności** nie był
        // dostępny nigdzie indziej — ekrany 1 i 2 pokazują wyłącznie segment.
        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.PRIMARY_LABEL_Y + dy,
            Config.PRIMARY_VALUE_Y + dy, _lblTimeShort, Fmt.duration(stats.getTimerTime()),
            _fontHalf, Config.COLOR_VALUE);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.PRIMARY_LABEL_Y + dy,
            Config.PRIMARY_VALUE_Y + dy, _lblDistance, Fmt.km(stats.getDistance()),
            _fontHalf, distanceColor());
        drawDivider(dc, Config.PRIMARY_LABEL_Y - 18 + dy, Config.RULE_TOP_Y + dy);

        drawPairAt(dc, dy,
            _lblStart, Fmt.clockAt(stats.getStartTime()),
            _lblSunset, Fmt.hoursMinutes(_manager.getSecondsToSunset()));
        drawMiniSingleAt(dc, dy, _lblCalories, Fmt.integer(stats.getCalories()));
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
        drawDivider(dc, Config.SUMMARY_DIVIDER_TOP_Y, Config.SUMMARY_DIVIDER_BOTTOM_Y);

        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.SUMMARY_PAIR_LABEL_Y,
            Config.SUMMARY_PAIR_VALUE_Y, _lblDistance, Fmt.km(summary.distance),
            _fontPair, Config.COLOR_VALUE);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.SUMMARY_PAIR_LABEL_Y,
            Config.SUMMARY_PAIR_VALUE_Y, _lblVMax, Fmt.kmh(summary.maxSpeed), _fontPair,
            Config.COLOR_VALUE);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SUMMARY_FOOTER_Y, Graphics.FONT_XTINY,
            summary.laps.format("%d") + " "
                + Fmt.plural(summary.laps, _lapOne, _lapFew, _lapMany),
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawSummaryAscents(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _lblAscents);
        drawPrimary(dc, _statTime, Fmt.duration(summary.ascentTime));
        drawPair(dc,
            _lblDistance, Fmt.km(summary.ascentDistance),
            _lblVAvg, Fmt.kmh(summary.getAscentAverageSpeed()));
        drawMiniSingle(dc, _lblElevationGain, Fmt.gain(summary.totalAscent));
    }

    private function drawSummaryDescents(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _lblDescents);
        drawPrimary(dc, _statTime, Fmt.duration(summary.descentTime));
        drawPair(dc,
            _lblDistance, Fmt.km(summary.descentDistance),
            _lblVMax, Fmt.kmh(summary.maxDescentSpeed));
        drawMiniSingle(dc, _lblDrop, Fmt.loss(summary.totalDescent));
    }

    private function drawSummaryEffort(dc as Dc, summary as ActivitySummary) as Void {
        drawSummaryHeader(dc, _titleEffort);
        drawPrimary(dc, _lblCalories, Fmt.integer(summary.calories));
        drawPair(dc,
            _lblHrAvg, Fmt.integer(summary.averageHeartRate),
            _lblHrMax, Fmt.integer(summary.maxHeartRate));
        drawMiniSingle(dc, _lblTotalTime, Fmt.duration(summary.elapsedTime));
    }

    //! Nagłówek stron 2-4: słowo w miejscu tytułu, żeby od razu było wiadomo,
    //! czy patrzy się na podejścia, czy na zjazdy. Bez koloru trybu.
    private function drawSummaryHeader(dc as Dc, title as String) as Void {
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.BANNER_TEXT_Y, Graphics.FONT_SMALL, title,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawSummaryRow(dc as Dc, baselineY as Number, up as Boolean,
                                    count as Number, noun as String,
                                    value as String) as Void {
        // Ta sama strzałka co w nagłówku trybu — biała, kierunek niesie kształt.
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawShaftArrow(dc, Config.SUMMARY_ARROW_CX, baselineY + 1 - Config.MODE_ARROW_H,
            Config.MODE_ARROW_W, Config.MODE_ARROW_H, Config.MODE_ARROW_HEAD_H,
            Config.MODE_ARROW_SHAFT_W, up);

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

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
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

        // Nagłówek jak na ekranach danych: stan u góry (ikona pauzy i słowo,
        // białe, bo to stan, nie tryb), pod nim większa godzina i bateria.
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        var left = headerLeft(dc, _titlePause);
        var top = Config.TOPBAR_Y - Config.MODE_ARROW_H;
        dc.fillRectangle(left, top, Config.PAUSE_BAR_W, Config.MODE_ARROW_H);
        dc.fillRectangle(left + Config.MODE_ARROW_W - Config.PAUSE_BAR_W, top,
            Config.PAUSE_BAR_W, Config.MODE_ARROW_H);
        drawAt(dc, left + Config.MODE_ARROW_W + Config.MODE_ARROW_GAP, Config.TOPBAR_Y,
            Graphics.FONT_XTINY, _titlePause, Graphics.TEXT_JUSTIFY_LEFT);
        drawStatusLine(dc, Config.MODE_CLOCK_Y, Graphics.FONT_TINY, Config.COLOR_VALUE);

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

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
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
    //! bo dzieje się wtedy, gdy użytkownik nie patrzy na zegarek. Czarno-białe:
    //! tryb niosą strzałka, słowo i wibracja, nie kolor tła.
    private function drawModeToast(dc as Dc) as Void {
        var ascent = isAscent();

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawShaftArrow(dc, Config.CENTER_X, Config.TOAST_ARROW_TOP,
            Config.TOAST_ARROW_W, Config.TOAST_ARROW_H, Config.TOAST_ARROW_HEAD_H,
            Config.TOAST_ARROW_SHAFT_W, ascent);

        drawAt(dc, Config.CENTER_X, Config.TOAST_WORD_Y, Graphics.FONT_MEDIUM,
            ascent ? _modeAscent : _modeDescent, Graphics.TEXT_JUSTIFY_CENTER);

        var segment = _lblSegment + " "
            + _manager.getState().getSegmentNumber().format("%d");
        drawAt(dc, Config.CENTER_X, Config.TOAST_SEGMENT_Y, Graphics.FONT_SMALL,
            segment, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_RULE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(Config.CENTER_X - Config.TOAST_RULE_HALF, Config.TOAST_RULE_Y,
            Config.CENTER_X + Config.TOAST_RULE_HALF, Config.TOAST_RULE_Y);
        dc.setPenWidth(1);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.TOAST_NOTE_Y, Graphics.FONT_XTINY,
            ascent ? _toastAscentNote : _toastDescentNote,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function isAscent() as Boolean {
        return _manager.getState().getMode() == Config.MODE_ASCENT;
    }

    // ------------------------------------------------- ekrany poza nagrywaniem

    //! Ekran startowy. Jakość fixa widoczna na łuku po obręczy, zanim
    //! cokolwiek naciśniesz — nie startujemy na ślepo. W środku ikona
    //! aktywności, nazwa, godzina i bateria, pod nimi przycisk START.
    private function drawIdle(dc as Dc) as Void {
        drawGpsArc(dc);

        var icon = _skierIcon;
        if (icon != null) {
            dc.drawBitmap(Config.SPLASH_ICON_X, Config.SPLASH_ICON_Y, icon);
        }

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SPLASH_TITLE_Y, Graphics.FONT_MEDIUM,
            _appName, Graphics.TEXT_JUSTIFY_CENTER);

        drawStatusLine(dc, Config.SPLASH_INFO_Y, Graphics.FONT_XTINY, Config.COLOR_LABEL);

        // Biały przycisk z czarnym play i słowem START, wyśrodkowane jako grupa.
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(Config.SPLASH_BUTTON_X, Config.SPLASH_BUTTON_TOP,
            Config.SPLASH_BUTTON_W, Config.SPLASH_BUTTON_H);
        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        var textW = dc.getTextWidthInPixels(_actionStart, Graphics.FONT_SMALL);
        var left = Config.CENTER_X
            - (Config.SPLASH_PLAY_W + Config.SPLASH_PLAY_GAP + textW) / 2;
        var cy = Config.SPLASH_BUTTON_TOP + Config.SPLASH_BUTTON_H / 2;
        drawIcon(dc, Config.MENU_RESUME, left + Config.SPLASH_PLAY_W / 2, cy,
            Config.SPLASH_PLAY_W);
        dc.drawText(left + Config.SPLASH_PLAY_W + Config.SPLASH_PLAY_GAP, cy,
            Graphics.FONT_SMALL, _actionStart,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Odbiornik, którego nie udało się uruchomić, wygląda na łuku tak samo
        // jak brak sygnału — a to inna sytuacja i inne działanie użytkownika.
        var unavailable = (_manager.getGnssMode() == GNSS_UNAVAILABLE);
        dc.setColor(unavailable ? Config.COLOR_DANGER : Config.COLOR_LABEL,
            Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.SPLASH_HINT_Y, Graphics.FONT_XTINY,
            unavailable ? _gpsUnavailable : _hintBackExit,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Trzy kotwice podpowiedzi. Każdy ekran korzysta z tych samych, więc ikona
    // zawsze wypada na prostej biegnącej od klawisza do środka tarczy.

    private function drawStartHint(dc as Dc, kind as Number) as Void {
        drawIcon(dc, kind, Config.KEYHINT_START_X, Config.KEYHINT_START_Y,
            Config.KEYHINT_SIZE);
    }

    private function drawBackHint(dc as Dc, kind as Number) as Void {
        drawIcon(dc, kind, Config.KEYHINT_BACK_X, Config.KEYHINT_BACK_Y,
            Config.KEYHINT_SIZE);
    }

    private function drawDownHint(dc as Dc, kind as Number) as Void {
        drawIcon(dc, kind, Config.KEYHINT_DOWN_X, Config.KEYHINT_DOWN_Y,
            Config.KEYHINT_SIZE);
    }

    //! Menu zakończenia: Wznów / Zapisz / Odrzuć — i nic więcej. „Okrążenie” celowo
    //! nie występuje, lap tworzy wyłącznie zmiana trybu (AGENTS.md §7).
    private function drawFinish(dc as Dc) as Void {
        if (_confirmingDiscard) {
            drawDiscardConfirmation(dc);
            return;
        }
        drawFinishStat(dc);
        drawListItem(dc, Config.MENU_RESUME, _menuResume);
        drawListItem(dc, Config.MENU_SAVE, _menuSave);
        drawListItem(dc, Config.MENU_DISCARD, _menuDiscard);
    }

    //! Odrzucenie jest nieodwracalne, więc dostaje osobne pytanie — tak jak
    //! w natywnych aktywnościach. START potwierdza, DOWN cofa.
    private function drawDiscardConfirmation(dc as Dc) as Void {
        var stats = _manager.getStats();

        dc.setColor(Config.COLOR_DANGER, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_TITLE1_Y, Graphics.FONT_SMALL,
            _confirmDiscard1, Graphics.TEXT_JUSTIFY_CENTER);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_TITLE2_Y, Graphics.FONT_SMALL,
            _confirmDiscard2, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_DETAIL_Y, Graphics.FONT_XTINY,
            Fmt.duration(stats.getTimerTime()) + "   "
                + Fmt.km(stats.getDistance()) + " " + _unitKm,
            Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.CONFIRM_NOTE_Y, Graphics.FONT_XTINY,
            _confirmIrreversible, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Config.COLOR_DANGER, Graphics.COLOR_TRANSPARENT);
        drawStartHint(dc, Config.MENU_DISCARD);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawBackHint(dc, Config.ICON_RETURN);
        drawDownHint(dc, Config.ICON_RETURN);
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
        dc.setColor(Config.COLOR_OK, Graphics.COLOR_TRANSPARENT);
        drawStartHint(dc, Config.MENU_SAVE);

        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawBackHint(dc, Config.ICON_RETURN);
        drawDownHint(dc, Config.ICON_RETURN);
    }

    //! Strzałka zawracająca: dolna kreska, półokrąg po prawej, górna kreska
    //! zakończona grotem w lewo. Sam trójkąt czytał się jak „poprzedni”,
    //! a chodzi o „wróć”.
    //!
    //! Grot wystaje ponad górną kreskę, więc oś zawijasa leży 2 px poniżej
    //! kotwicy — bez tego przesunięcia cała ikona wisiałaby nad punktem,
    //! na którym ma być wyśrodkowana.
    private function drawReturnIcon(dc as Dc, cx as Number, cy as Number) as Void {
        var r = 5;
        var y = cy + 1;
        var arcX = cx + 3;

        dc.setPenWidth(3);
        dc.drawArc(arcX, y, r, Graphics.ARC_CLOCKWISE, 90, 270);
        dc.drawLine(cx - 3, y - r, arcX, y - r);
        dc.drawLine(cx - 7, y + r, arcX, y + r);
        dc.setPenWidth(1);

        // Grot 6 x 8, nie 7 x 10. Większy zasłaniał całą górną kreskę i z „U”
        // zostawał sam trójkąt z haczykiem — dokładnie ten kształt, który już
        // raz odrzuciliśmy, bo czyta się jak „poprzedni”.
        dc.fillPolygon([
            [cx - 8, y - r],
            [cx - 2, y - r - 4],
            [cx - 2, y - r + 4]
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

    //! Pozycja listy jak w menu Garmina: pionowy znacznik przy wybranej,
    //! ikona, tekst. Ikona mówi, co się stanie, szybciej niż przeczytane słowo
    //! — w rękawicach i przy mrozie to różnica między pomyłką a jej brakiem.
    private function drawListItem(dc as Dc, index as Number, label as String) as Void {
        var cy = Config.FINISH_LIST_FIRST_Y + index * Config.FINISH_LIST_STEP;
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        if (index == _menuIndex) {
            dc.fillRectangle(Config.FINISH_MARKER_X, cy - Config.FINISH_MARKER_H / 2,
                Config.FINISH_MARKER_W, Config.FINISH_MARKER_H);
        }
        drawIcon(dc, index, Config.FINISH_ICON_X, cy, Config.MENU_ICON_SIZE);
        dc.drawText(Config.FINISH_TEXT_X, cy, Graphics.FONT_SMALL, label,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    //! Wszystkie ikony rysują się wokół zadanego środka. Dzięki temu ten sam
    //! kod obsługuje ikonę w przycisku menu i podpowiedź przy fizycznym
    //! klawiszu, a kotwica znaczy zawsze to samo: środek glifu.
    private function drawIcon(dc as Dc, kind as Number, cx as Number, cy as Number,
                              size as Number) as Void {
        if (kind == Config.ICON_RETURN) {
            drawReturnIcon(dc, cx, cy);
            return;
        }
        // Każdy glif mieści się w kwadracie size x size o środku (cx, cy).
        var half = size / 2;
        var left = cx - half;
        if (kind == Config.MENU_RESUME) {
            dc.fillPolygon([
                [left, cy - half],
                [left + size, cy],
                [left, cy + half]
            ] as Array<Point2D>);
            return;
        }
        if (kind == Config.MENU_SAVE) {
            // Strzałka w dół nad podstawką — uniwersalny „zapisz”.
            dc.fillRectangle(left + half - 2, cy - half, 4, half);
            dc.fillPolygon([
                [left + half - 6, cy - 1],
                [left + half + 6, cy - 1],
                [left + half, cy + half - 4]
            ] as Array<Point2D>);
            dc.fillRectangle(left, cy + half - 3, size, 3);
            return;
        }
        // Kosz: uchwyt, pokrywa, zwężający się korpus.
        dc.fillRectangle(left + size / 3, cy - half, size / 3, 2);
        dc.fillRectangle(left, cy - half + 3, size, 3);
        dc.fillPolygon([
            [left + 2, cy - half + 7],
            [left + size - 2, cy - half + 7],
            [left + size - 4, cy + half],
            [left + 4, cy + half]
        ] as Array<Point2D>);
    }

    //! Łuk po obręczy od godz. 10 do 2: cztery segmenty wypełniane wg
    //! Position.Quality (0-4), od ciemno- do jasnoszarego. Niewypełnione
    //! zostają cienkim torem, żeby było widać, ile jeszcze brakuje.
    private function drawGpsArc(dc as Dc) as Void {
        var quality = _manager.getGpsQuality();
        var segW = (Config.GPS_ARC_SPAN - Config.GPS_ARC_MID - Config.GPS_ARC_GAP) / 2;
        for (var i = 0; i < Config.GPS_ARC_COUNT; i++) {
            // Kąt od godz. 12 zgodnie z ruchem wskazówek; CIQ liczy od godz. 3
            // przeciwnie, stąd 90 - kąt.
            var from = (i < Config.GPS_ARC_COUNT / 2)
                ? -Config.GPS_ARC_SPAN + i * (segW + Config.GPS_ARC_GAP)
                : Config.GPS_ARC_MID + (i - Config.GPS_ARC_COUNT / 2) * (segW + Config.GPS_ARC_GAP);
            var filled = (i < quality);
            dc.setColor(filled ? _gpsShades[i] as Graphics.ColorType : Config.COLOR_RULE,
                Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(filled ? Config.GPS_ARC_W : 3);
            dc.drawArc(Config.CENTER_X, Config.CENTER_Y, Config.GPS_ARC_R,
                Graphics.ARC_CLOCKWISE, 90 - from, 90 - from - segW);
        }
        dc.setPenWidth(1);

        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.GPS_LABEL_Y, Graphics.FONT_XTINY, _gpsLabel,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    // --------------------------------------------------------- elementy układu

    //! Godzina i bateria — obecne na każdym ekranie, także poza nagrywaniem.
    //! Na wielogodzinnej trasie obie są decyzją bezpieczeństwa i nie powinny
    //! wymagać szukania po ekranach.
    private function drawTopBar(dc as Dc, dy as Number) as Void {
        drawStatusLine(dc, Config.TOPBAR_Y + dy, Graphics.FONT_XTINY, Config.COLOR_LABEL);
    }

    //! Wiersz „godzina | bateria” na zadanej wysokości — na górze ekranów
    //! wspólnych, pod nagłówkiem trybu na ekranach trybu, pod nazwą na IDLE.
    //!
    //! Utrata fixa w trakcie nagrywania dokleja do wiersza odwróconą plakietkę
    //! GPS z przekreśleniem. Bez niej dystans po prostu przestaje rosnąć,
    //! a użytkownik dowiaduje się o tym dopiero po wycieczce, patrząc na ucięty
    //! ślad. Godzina i bateria zostają — to też decyzje bezpieczeństwa.
    private function drawStatusLine(dc as Dc, baselineY as Number, font as FontType,
                                    color as Graphics.ColorType) as Void {
        var battery = System.getSystemStats().battery;
        var text = formatClock() + " | " + battery.format("%d") + "%";
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (!_manager.isGpsLost()) {
            drawAt(dc, Config.CENTER_X, baselineY, font, text, Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        var textW = dc.getTextWidthInPixels(text, font);
        var left = Config.CENTER_X - (textW + Config.GPS_BADGE_GAP + Config.GPS_BADGE_W) / 2;
        drawAt(dc, left, baselineY, font, text, Graphics.TEXT_JUSTIFY_LEFT);
        drawGpsBadge(dc, left + textW + Config.GPS_BADGE_GAP,
            baselineY - Config.GPS_BADGE_ASCENT);
    }

    //! Biała plakietka z czarnym „GPS” i ukośną kreską od lewego dołu do prawej góry.
    private function drawGpsBadge(dc as Dc, x as Number, top as Number) as Void {
        var w = Config.GPS_BADGE_W;
        var h = Config.GPS_BADGE_H;
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, top, w, h, 2);
        dc.setColor(Config.COLOR_ON_BANNER, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + w / 2, top + h / 2, Graphics.FONT_XTINY, _gpsLabel,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setPenWidth(2);
        dc.drawLine(x + 3, top + h - 2, x + w - 3, top + 2);
        dc.setPenWidth(1);
    }

    //! Nagłówek ekranów trybu: małe szare słowo i strzałka na samej górze,
    //! pod nimi większa godzina i bateria. Kolor nie niesie trybu — na MIP
    //! w słońcu i w goglach i tak nie wystarcza (docs/EKRANY.md §2).
    private function drawModeHeader(dc as Dc) as Void {
        var ascent = isAscent();
        var label = ascent ? _modeAscent : _modeDescent;

        // Strzałka i słowo tworzą jedną grupę wyśrodkowaną na tarczy — pozycje
        // liczone z szerokości tekstu, żeby zmiana fontu nie rozjechała układu.
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        var left = headerLeft(dc, label);
        drawShaftArrow(dc, left + Config.MODE_ARROW_W / 2,
            Config.TOPBAR_Y - Config.MODE_ARROW_H, Config.MODE_ARROW_W,
            Config.MODE_ARROW_H, Config.MODE_ARROW_HEAD_H, Config.MODE_ARROW_SHAFT_W,
            ascent);
        drawAt(dc, left + Config.MODE_ARROW_W + Config.MODE_ARROW_GAP, Config.TOPBAR_Y,
            Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_LEFT);

        drawStatusLine(dc, Config.MODE_CLOCK_Y, Graphics.FONT_TINY, Config.COLOR_VALUE);
    }

    //! Tytuł ekranów wspólnych — ten sam pas co nagłówek trybu.
    private function drawPlainTitle(dc as Dc, title as String, dy as Number) as Void {
        dc.setColor(Config.COLOR_VALUE, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, Config.CENTER_X, Config.BANNER_TEXT_Y + dy, Graphics.FONT_SMALL, title,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Lewa krawędź grupy „ikona + słowo” nagłówka, wyśrodkowanej na tarczy.
    //! Liczona z szerokości tekstu, żeby zmiana fontu nie rozjechała układu.
    private function headerLeft(dc as Dc, label as String) as Number {
        var textW = dc.getTextWidthInPixels(label, Graphics.FONT_XTINY);
        return Config.CENTER_X - (Config.MODE_ARROW_W + Config.MODE_ARROW_GAP + textW) / 2;
    }

    //! Strzałka z trzonem, rysowana wielokątem, nie znakiem Unicode — glify
    //! strzałek nie są gwarantowane w foncie systemowym, trójkąt jest.
    private function drawShaftArrow(dc as Dc, cx as Number, top as Number, w as Number,
                                    h as Number, headH as Number, shaftW as Number,
                                    up as Boolean) as Void {
        var shaftH = h - headH;
        var left = cx - w / 2;
        if (up) {
            drawTriangle(dc, left, top, w, headH, true);
            dc.fillRectangle(cx - shaftW / 2, top + headH, shaftW, shaftH);
        } else {
            dc.fillRectangle(cx - shaftW / 2, top, shaftW, shaftH);
            drawTriangle(dc, left, top + shaftH, w, headH, false);
        }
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
        drawPairAt(dc, 0, leftLabel, leftValue, rightLabel, rightValue);
    }

    private function drawPairAt(dc as Dc, dy as Number, leftLabel as String,
                                leftValue as String, rightLabel as String,
                                rightValue as String) as Void {
        drawRule(dc, Config.RULE_TOP_Y + dy);
        drawDivider(dc, Config.DIVIDER_TOP_Y + dy, Config.DIVIDER_BOTTOM_Y + dy);
        drawLabelValue(dc, Config.PAIR_LEFT_X, Config.PAIR_LABEL_Y + dy,
            Config.PAIR_VALUE_Y + dy, leftLabel, leftValue, _fontPair, Config.COLOR_VALUE);
        drawLabelValue(dc, Config.PAIR_RIGHT_X, Config.PAIR_LABEL_Y + dy,
            Config.PAIR_VALUE_Y + dy, rightLabel, rightValue, _fontPair, Config.COLOR_VALUE);
        drawRule(dc, Config.RULE_BOTTOM_Y + dy);
    }

    private function drawMiniPair(dc as Dc, leftLabel as String, leftValue as String,
                                  rightLabel as String, rightValue as String,
                                  leftColor as Graphics.ColorType) as Void {
        drawLabelValue(dc, Config.MINI_LEFT_X, Config.MINI_LABEL_Y, Config.MINI_VALUE_Y,
            leftLabel, leftValue, Graphics.FONT_TINY, leftColor);
        drawLabelValue(dc, Config.MINI_RIGHT_X, Config.MINI_LABEL_Y, Config.MINI_VALUE_Y,
            rightLabel, rightValue, Graphics.FONT_TINY, Config.COLOR_VALUE);
    }

    private function drawMiniSingle(dc as Dc, label as String, value as String) as Void {
        drawMiniSingleAt(dc, 0, label, value);
    }

    private function drawMiniSingleAt(dc as Dc, dy as Number, label as String,
                                      value as String) as Void {
        drawLabelValue(dc, Config.CENTER_X, Config.MINI_LABEL_Y + dy,
            Config.MINI_VALUE_Y + dy, label, value, Graphics.FONT_TINY, Config.COLOR_VALUE);
    }

    private function drawLabelValue(dc as Dc, x as Number, labelY as Number,
                                    valueY as Number, label as String, value as String,
                                    valueFont as FontType,
                                    valueColor as Graphics.ColorType) as Void {
        dc.setColor(Config.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        drawAt(dc, x, labelY, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(valueColor, Graphics.COLOR_TRANSPARENT);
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
        _confirmDiscard1 = WatchUi.loadResource(Rez.Strings.ConfirmDiscard1) as String;
        _confirmDiscard2 = WatchUi.loadResource(Rez.Strings.ConfirmDiscard2) as String;
        _confirmIrreversible =
            WatchUi.loadResource(Rez.Strings.ConfirmIrreversible) as String;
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
        // MIP ma 64 kolory (po 4 poziomy na kanał), więc „przygaszony” to
        // najbliższy ciemniejszy odcień z palety, nie przezroczystość.
        _zoneDimColors = [
            Graphics.COLOR_DK_GRAY,
            0x0055AA,
            0x005500,
            0xAA5500,
            0x550000
        ];
        _gpsShades = [
            Graphics.COLOR_DK_GRAY,
            Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_WHITE
        ];
        _gpsLabel = WatchUi.loadResource(Rez.Strings.GpsLabel) as String;
        _actionStart = WatchUi.loadResource(Rez.Strings.ActionStart) as String;
        _hintBackExit = WatchUi.loadResource(Rez.Strings.HintBackExit) as String;
        _skierIcon = WatchUi.loadResource(Rez.Drawables.SkierIcon) as WatchUi.BitmapResource;
        _gpsUnavailable = WatchUi.loadResource(Rez.Strings.GpsUnavailable) as String;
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
