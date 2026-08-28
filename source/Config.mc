import Toybox.Graphics;
import Toybox.Lang;

//! Wszystkie stałe strojeniowe i współrzędne układu w jednym miejscu.
//!
//! Siatka pochodzi z docs/EKRANY.md §2a — jeśli zmieniasz tu liczby, zaktualizuj
//! tamten dokument. Wartości `*_Y` to **linie bazowe tekstu**, nie górne krawędzie.
module Config {

    //! Tryb aktywności. W fazie 2 przełączany wyłącznie wizualnie.
    enum Mode {
        MODE_ASCENT,
        MODE_DESCENT
    }

    // --- geometria tarczy ---
    const CENTER_X = 130;
    const CENTER_Y = 130;
    const RADIUS = 130;
    //! Margines od krawędzi okręgu — tekst nigdy nie dotyka obwodu.
    const EDGE_MARGIN = 16;

    // --- pasek górny ---
    const CLOCK_Y = 22;
    const BANNER_TOP = 30;
    const BANNER_H = 34;
    const BANNER_TEXT_Y = 54;
    const ARROW_W = 12;
    const ARROW_GAP = 16;
    const ARROW_TOP_OFFSET = 18;
    const ARROW_BOTTOM_OFFSET = 2;

    // --- ekrany danych: pole główne ---
    const PRIMARY_LABEL_Y = 84;
    const PRIMARY_VALUE_Y = 126;

    // --- ekrany danych: para ---
    const RULE_TOP_Y = 138;
    const PAIR_LABEL_Y = 158;
    const PAIR_VALUE_Y = 188;
    const PAIR_LEFT_X = 88;
    const PAIR_RIGHT_X = 174;
    const DIVIDER_TOP_Y = 146;
    const DIVIDER_BOTTOM_Y = 196;

    // --- ekrany danych: para drobna ---
    const RULE_BOTTOM_Y = 196;
    const MINI_LABEL_Y = 212;
    const MINI_VALUE_Y = 234;

    // --- wskaźnik stron ---
    const DOTS_X = 248;
    const DOTS_FIRST_Y = 104;
    const DOTS_STEP = 13;
    const DOT_R_ACTIVE = 3;
    const DOT_R_IDLE = 2;

    // --- ekran tętna ---
    const HR_VALUE_X = 122;
    const HR_VALUE_Y = 146;
    const HR_UNIT_X = 178;
    const HR_ZONE_FIRST_X = 46;
    const HR_ZONE_STEP = 34;
    const HR_ZONE_W = 28;
    const HR_ZONE_ACTIVE_TOP = 164;
    const HR_ZONE_ACTIVE_H = 26;
    const HR_ZONE_IDLE_TOP = 170;
    const HR_ZONE_IDLE_H = 20;
    const HR_CAPTION_Y = 214;
    const HR_STATS_Y = 236;
    //! Zaślepka do czasu podpięcia UserProfile w fazie 8.
    const HR_ZONE_STUB = 2;

    // --- ekran stanu wyprawy ---
    const STATUS_TIME_Y = 110;
    const STATUS_RULE_TOP_Y = 126;
    const STATUS_LABEL_Y = 150;
    const STATUS_VALUE_Y = 180;
    const STATUS_DIVIDER_TOP_Y = 138;
    const STATUS_DIVIDER_BOTTOM_Y = 190;
    const STATUS_RULE_BOTTOM_Y = 190;
    const STATUS_FOOTER_Y = 210;
    const BATTERY_BAR_X = 66;
    const BATTERY_BAR_Y = 220;
    const BATTERY_BAR_W = 128;
    const BATTERY_BAR_H = 10;

    // --- strony ---
    const PAGE_COUNT = 5;
    const PAGE_MAIN = 0;
    const PAGE_ELEVATION = 1;
    const PAGE_SPEED = 2;
    const PAGE_HR = 3;
    const PAGE_STATUS = 4;

    // --- kolory ---
    const COLOR_BG = Graphics.COLOR_BLACK;
    const COLOR_VALUE = Graphics.COLOR_WHITE;
    const COLOR_LABEL = Graphics.COLOR_LT_GRAY;
    const COLOR_RULE = Graphics.COLOR_DK_GRAY;
    const COLOR_ASCENT = Graphics.COLOR_ORANGE;
    const COLOR_DESCENT = Graphics.COLOR_BLUE;
    const COLOR_ON_BANNER = Graphics.COLOR_BLACK;
    const COLOR_BATTERY = Graphics.COLOR_GREEN;

    //! Teksty wzorcowe do doboru fontu. Font dobieramy raz, pod **najszerszą możliwą**
    //! wartość, a nie pod tę akurat wyświetlaną — inaczej rozmiar skakałby w trakcie
    //! aktywności przy przejściu z 9:59 na 10:00.
    const SAMPLE_PRIMARY_LONG = "00:00:00";
    const SAMPLE_PAIR = "-8888";
    const SAMPLE_CLOCK = "00:00";
    const SAMPLE_HR = "888";
}
