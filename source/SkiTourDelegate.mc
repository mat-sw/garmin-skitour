import Toybox.Lang;
import Toybox.WatchUi;

//! Mapowanie przycisków na akcje, zależne od stanu aplikacji.
//!
//! Układ odwzorowuje zachowanie natywnych aktywności Garmina (AGENTS.md §3):
//! BACK dodaje okrążenie i zmienia tryb, START/STOP pauzuje i otwiera menu,
//! UP/DOWN przełączają ekrany danych.
class SkiTourDelegate extends WatchUi.BehaviorDelegate {

    private var _manager as ActivityManager;
    private var _view as SkiTourView;

    function initialize(manager as ActivityManager, view as SkiTourView) {
        BehaviorDelegate.initialize();
        _manager = manager;
        _view = view;
    }

    //! FR255 nie ma osobnego klawisza LAP — fizyczny LAP to ten sam przycisk co BACK.
    //! Nie wiadomo z dokumentacji, czy urządzenie zgłosi go jako KEY_ESC czy KEY_LAP,
    //! więc obsługujemy oba. Zwrócenie true zatrzymuje zdarzenie tutaj i onBack()
    //! już nie wystąpi — dla jednego naciśnięcia wykona się dokładnie jedna ścieżka.
    function onKey(keyEvent as KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ESC || key == WatchUi.KEY_LAP) {
            return handleBack();
        }
        return false;
    }

    //! Ścieżka zapasowa, gdyby BACK nie dotarł przez onKey().
    function onBack() as Boolean {
        return handleBack();
    }

    function onSelect() as Boolean {
        switch (_manager.getState().get()) {
            case STATE_IDLE:
                // Bez ekranu pośredniego: jakość sygnału widać przed naciśnięciem,
                // a jego utratę w trakcie sygnalizuje pasek ostrzegawczy.
                _manager.beginRecording();
                break;
            case STATE_RECORDING:
            case STATE_PAUSED:
                _view.resetMenu();
                _manager.requestFinish();
                break;
            case STATE_FINISHED:
                // Na ekranach danych w pauzie START wznawia, jak timer w natywnej
                // aktywności. W menu zatwierdza wybraną pozycję.
                if (_view.isMenuHidden()) {
                    _manager.resumeRecording();
                    break;
                }
                _view.resetSummary();
                confirmMenu();
                break;
            case STATE_AUTOSAVE:
                // START nie czeka na koniec odliczania — zapisuje od razu.
                _manager.saveActivity();
                break;
            case STATE_SUMMARY:
                _manager.dismissSummary();
                break;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onNextPage() as Boolean {
        switch (_manager.getState().get()) {
            case STATE_AUTOSAVE:
                _manager.cancelAutosave();
                break;
            case STATE_FINISHED:
                // DOWN cofa z potwierdzenia, jak w natywnych aktywnościach.
                if (_view.isConfirmingDiscard()) {
                    _view.cancelConfirmDiscard();
                } else if (_view.isMenuHidden()) {
                    _view.nextPage();
                } else {
                    _view.nextMenuItem();
                }
                break;
            case STATE_SUMMARY:  _view.nextSummaryPage(); break;
            default:             _view.nextPage();        break;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        switch (_manager.getState().get()) {
            case STATE_AUTOSAVE:
                _manager.cancelAutosave();
                break;
            case STATE_FINISHED:
                if (_view.isConfirmingDiscard()) {
                    _view.cancelConfirmDiscard();
                } else if (_view.isMenuHidden()) {
                    _view.previousPage();
                } else {
                    _view.previousMenuItem();
                }
                break;
            case STATE_SUMMARY:  _view.previousSummaryPage(); break;
            default:             _view.previousPage();        break;
        }
        WatchUi.requestUpdate();
        return true;
    }

    //! W IDLE zwracamy false — dopiero wtedy system zamknie aplikację. W pozostałych
    //! stanach BACK ma własne znaczenie i nie może nas wyrzucić w trakcie aktywności.
    private function handleBack() as Boolean {
        switch (_manager.getState().get()) {
            case STATE_IDLE:
                return false;
            case STATE_RECORDING:
            case STATE_PAUSED:
                _manager.changeMode();
                _view.showToast(Config.TOAST_MODE);
                break;
            case STATE_FINISHED:
                if (_view.isConfirmingDiscard()) {
                    _view.cancelConfirmDiscard();
                } else if (_view.isMenuHidden()) {
                    // Zmiana trybu zawsze wznawia (AGENTS.md §7, niezmiennik 9).
                    // Wznowienie PRZED changeMode(): lap na zatrzymanej sesji
                    // nie powstaje.
                    _manager.resumeRecording();
                    _manager.changeMode();
                    _view.showToast(Config.TOAST_MODE);
                } else {
                    // Jak w natywnej aktywności: BACK chowa menu, pauza trwa.
                    _view.hideMenu();
                }
                break;
            case STATE_AUTOSAVE:
                _manager.cancelAutosave();
                break;
            case STATE_SUMMARY:
                _manager.dismissSummary();
                break;
        }
        WatchUi.requestUpdate();
        return true;
    }

    //! Odrzucenie jest nieodwracalne, więc idzie przez osobne pytanie.
    //! Pozostałe akcje wykonują się od razu — zapis i wznowienie zawsze da się cofnąć.
    private function confirmMenu() as Void {
        if (_view.isConfirmingDiscard()) {
            _manager.discardActivity();
            _view.cancelConfirmDiscard();
            return;
        }
        switch (_view.getMenuIndex()) {
            case Config.MENU_SAVE:
                _manager.saveActivity();
                break;
            case Config.MENU_RESUME:
                _manager.resumeRecording();
                break;
            case Config.MENU_DISCARD:
                _view.beginConfirmDiscard();
                break;
        }
    }
}
