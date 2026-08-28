import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Widok startowy — na razie sama nazwa aplikacji na czarnym tle.
//!
//! Ekrany danych, pasek trybu i wskaźnik stron dochodzą w fazie 2. Współrzędne
//! układu są opisane w docs/EKRANY.md §2a i nie należy ich wymyślać na nowo.
class SkiTourView extends WatchUi.View {

    private var _appName as String;

    function initialize() {
        View.initialize();
        // Zasób wczytujemy raz — nie w onUpdate(), które biegnie co sekundę.
        _appName = WatchUi.loadResource(Rez.Strings.AppName) as String;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(
            dc.getWidth() / 2,
            dc.getHeight() / 2,
            Graphics.FONT_MEDIUM,
            _appName,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}
