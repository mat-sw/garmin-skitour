import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! Punkt wejścia aplikacji Ski Tour.
//!
//! Cykl życia aktywności (sesja, GPS, maszyna stanów) trafi tu w fazie 3 —
//! patrz AGENTS.md §12.
class SkiTourApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    //! Widok startowy wraz z obsługą przycisków.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new SkiTourView();
        return [ view, new SkiTourDelegate(view) ];
    }
}
