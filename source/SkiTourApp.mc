import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! Entry point of the Ski Tour app.
class SkiTourApp extends Application.AppBase {

    private var _manager as ActivityManager?;

    function initialize() {
        AppBase.initialize();
    }

    //! The initial view together with button handling.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var manager = new ActivityManager();
        _manager = manager;
        var view = new SkiTourView(manager);
        manager.setToastSink(view);
        return [ view, new SkiTourDelegate(manager, view) ];
    }

    //! Release the timer and GPS on exit — otherwise the receiver would stay on.
    function onStop(state as Dictionary?) as Void {
        var manager = _manager;
        if (manager != null) {
            manager.shutdown();
        }
    }
}
