import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! Punkt wejścia aplikacji Ski Tour.
//!
//! Na tym etapie klasa nie robi nic poza podaniem widoku startowego. Cykl życia
//! aktywności (sesja, GPS, maszyna stanów) trafi tu dopiero w fazie 3 — patrz
//! AGENTS.md §12.
class SkiTourApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    //! Widok pokazywany po uruchomieniu aplikacji.
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [ new SkiTourView() ];
    }
}
