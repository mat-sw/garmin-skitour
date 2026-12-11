import Toybox.Lang;
import Toybox.WatchUi;

//! Button mapping to actions, depending on the app state.
//!
//! The layout mirrors the behavior of Garmin's native activities (AGENTS.md §3):
//! BACK adds a lap and changes mode, START/STOP pauses and opens the menu,
//! UP/DOWN switch data screens.
class SkiTourDelegate extends WatchUi.BehaviorDelegate {

    private var _manager as ActivityManager;
    private var _view as SkiTourView;

    function initialize(manager as ActivityManager, view as SkiTourView) {
        BehaviorDelegate.initialize();
        _manager = manager;
        _view = view;
    }

    //! FR255 has no separate LAP key — the physical LAP is the same button as BACK.
    //! The docs do not say whether the device reports it as KEY_ESC or KEY_LAP,
    //! so we handle both. Returning true stops the event here and onBack()
    //! will not fire — exactly one path runs for a single press.
    function onKey(keyEvent as KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ESC || key == WatchUi.KEY_LAP) {
            return handleBack();
        }
        return false;
    }

    //! Fallback path, in case BACK does not arrive through onKey().
    function onBack() as Boolean {
        return handleBack();
    }

    function onSelect() as Boolean {
        switch (_manager.getState().get()) {
            case STATE_IDLE:
                // No intermediate screen: signal quality is visible before pressing,
                // and losing it mid-activity is signalled by the warning bar.
                _manager.beginRecording();
                break;
            case STATE_RECORDING:
            case STATE_PAUSED:
                _view.resetMenu();
                _manager.requestFinish();
                break;
            case STATE_FINISHED:
                // On data screens while paused START resumes, like the timer in a native
                // activity. In the menu it confirms the selected item.
                if (_view.isMenuHidden()) {
                    _manager.resumeRecording();
                    break;
                }
                _view.resetSummary();
                confirmMenu();
                break;
            case STATE_AUTOSAVE:
                // START does not wait for the countdown to end — it saves immediately.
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
                // DOWN goes back from the confirmation, as in native activities.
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

    //! In IDLE we return false — only then does the system close the app. In other
    //! states BACK has its own meaning and must not kick us out during an activity.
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
                    // A mode change always resumes (AGENTS.md §7, invariant 9).
                    // Resume BEFORE changeMode(): a lap on a stopped session
                    // is not created.
                    _manager.resumeRecording();
                    _manager.changeMode();
                    _view.showToast(Config.TOAST_MODE);
                } else {
                    // As in a native activity: BACK hides the menu, the pause continues.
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

    //! Discarding is irreversible, so it goes through a separate prompt.
    //! Other actions run immediately — save and resume can always be undone.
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
