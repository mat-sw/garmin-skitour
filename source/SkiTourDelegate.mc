import Toybox.Lang;
import Toybox.WatchUi;

//! Mapowanie przycisków na akcje.
//!
//! Układ odwzorowuje zachowanie natywnych aktywności Garmina (AGENTS.md §3):
//! BACK dodaje okrążenie i zmienia tryb, START/STOP pauzuje i otwiera menu,
//! UP/DOWN przełączają ekrany danych.
class SkiTourDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SkiTourView;

    function initialize(view as SkiTourView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    //! FR255 nie ma osobnego klawisza LAP — fizyczny LAP to ten sam przycisk co BACK.
    //! Nie wiadomo z dokumentacji, czy urządzenie zgłosi go jako KEY_ESC czy KEY_LAP,
    //! więc obsługujemy oba. Zwrócenie true zatrzymuje zdarzenie tutaj i onBack()
    //! już nie wystąpi — nie ma ryzyka podwójnego przełączenia trybu.
    function onKey(keyEvent as KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ESC || key == WatchUi.KEY_LAP) {
            changeMode();
            return true;
        }
        return false;
    }

    //! Ścieżka zapasowa: gdyby BACK nie dotarł przez onKey(). Bez tego domyślna
    //! obsługa zamknęłaby aplikację w trakcie aktywności.
    function onBack() as Boolean {
        changeMode();
        return true;
    }

    function onNextPage() as Boolean {
        _view.nextPage();
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.previousPage();
        WatchUi.requestUpdate();
        return true;
    }

    //! START/STOP — pauza i menu Wznów / Zapisz / Odrzuć dochodzą w fazie 3.
    //! Zdarzenie przechwytujemy już teraz, żeby nie uciekło do systemu.
    function onSelect() as Boolean {
        return true;
    }

    private function changeMode() as Void {
        _view.toggleMode();
        WatchUi.requestUpdate();
    }
}
