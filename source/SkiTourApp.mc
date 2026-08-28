import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! Punkt wejścia aplikacji Ski Tour.
class SkiTourApp extends Application.AppBase {

    private var _manager as ActivityManager?;

    function initialize() {
        AppBase.initialize();
    }

    //! Widok startowy wraz z obsługą przycisków.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var manager = new ActivityManager();
        _manager = manager;
        var view = new SkiTourView(manager);
        manager.setToastSink(view);
        return [ view, new SkiTourDelegate(manager, view) ];
    }

    //! Zwolnienie timera i GPS przy wyjściu — inaczej odbiornik zostałby włączony.
    function onStop(state as Dictionary?) as Void {
        var manager = _manager;
        if (manager != null) {
            manager.shutdown();
        }
    }
}
