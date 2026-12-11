import Toybox.Graphics;
import Toybox.Position;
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

    // --- pasek górny: godzina i bateria, obecne na każdym ekranie ---
    const TOPBAR_Y = 22;

    //! Poniżej tej jakości fixa pasek górny zamienia się w ostrzeżenie.
    //! QUALITY_POOR jeszcze podaje pozycję, tylko niedokładną — ostrzegamy dopiero
    //! przy realnej utracie sygnału, inaczej w lesie pasek świeciłby bez przerwy.
    const GPS_WARN_BELOW = Position.QUALITY_POOR;
    //! Plakietka GPS doklejana do wiersza godziny przy utracie fixa.
    const GPS_BADGE_W = 36;
    const GPS_BADGE_H = 19;
    const GPS_BADGE_GAP = 8;
    const GPS_BADGE_ASCENT = 15;    // górna krawędź tyle nad linią bazową wiersza
    const BANNER_TEXT_Y = 54;

    //! Nagłówek ekranów trybu: małe szare słowo ASCENT/DESCENT ze strzałką na
    //! samej górze, pod nim większa godzina i bateria. Kolorowy pas był zbyt
    //! krzykliwy, a kolor i tak nie wystarcza na MIP w słońcu i w goglach.
    const MODE_CLOCK_Y = 51;
    const MODE_ARROW_W = 10;
    const MODE_ARROW_H = 12;
    const MODE_ARROW_HEAD_H = 7;
    const MODE_ARROW_SHAFT_W = 4;
    const MODE_ARROW_GAP = 5;
    //! Ikona pauzy w nagłówku PAUSED: dwie belki na szerokości strzałki trybu.
    const PAUSE_BAR_W = 4;

    // --- ekrany danych: pole główne ---
    //! Siatka podciągnięta w górę: dolny rząd kończy się na y=224, nie 234 —
    //! tam tarcza ma jeszcze ~180 px szerokości, a pierścień pauzy go nie zasłania.
    const PRIMARY_LABEL_Y = 81;
    const PRIMARY_VALUE_Y = 121;

    // --- ekrany danych: para ---
    const RULE_TOP_Y = 131;
    const PAIR_LABEL_Y = 150;
    const PAIR_VALUE_Y = 179;

    //! Kolumny pary. Rozsunięte na tyle, na ile pozwala kreska pionowa: przy
    //! odstępie 8 px od niej lewa kolumna kończy się na x=122, więc jej środek
    //! wypada na 78, a dostępna szerokość to 88 px. Tą samą liczbą dobieramy font,
    //! żeby szeroka wartość nie wjechała na kreskę.
    const PAIR_LEFT_X = 78;
    const PAIR_RIGHT_X = 182;
    const PAIR_COLUMN_W = 88;

    //! Para drobna jest niżej, gdzie okrąg mocno się zwęża — te same odstępy
    //! co wyżej wychodziłyby poza tarczę.
    const MINI_LEFT_X = 86;
    const MINI_RIGHT_X = 174;

    // Kreska pionowa dochodzi dokładnie do poziomych, bez prześwitu.
    const DIVIDER_TOP_Y = 131;
    const DIVIDER_BOTTOM_Y = 187;

    // --- ekrany danych: para drobna ---
    const RULE_BOTTOM_Y = 187;
    const MINI_LABEL_Y = 203;
    const MINI_VALUE_Y = 224;

    //! O tyle niżej stoi pasek i tytuł ekranu tętna. Plakietka GPS doklejana
    //! do paska górnego przy y=22 wychodziła poza okrąg — na y=30 cięciwa jest
    //! wyraźnie szersza.
    const COMMON_SHIFT_Y = 8;

    // --- wskaźnik stron ---
    //! Po lewej, przy UP/DOWN — przyciskach, które przełączają strony.
    const DOTS_X = 12;
    const DOTS_FIRST_Y = 111;     // cztery kropki wyśrodkowane na y=130, kreska y=131 przechodzi między nimi
    const DOTS_STEP = 13;
    const DOT_R_ACTIVE = 3;
    const DOT_R_IDLE = 2;

    // --- ekran tętna ---
    //! Cały blok pod tytułem stoi 32 px wyżej niż pierwotnie. Ten ekran nie ma
    //! wiersza etykiety, który na standardowej siatce wypełnia pas y=84, więc
    //! pod napisem TĘTNO zostawało 73 px pustki — zmierzone na zrzucie
    //! z symulatora, nie oszacowane. Jednocześnie wiersz ŚR./MAX wchodził
    //! w krawędź tarczy: na y=240 cięciwa ma tylko 138 px, a napis zajmuje
    //! ich około 111. Teraz cyfry zaczynają się tam, gdzie na innych ekranach
    //! stoi etykieta, a ŚR./MAX kończy się na y=208, gdzie cięciwa ma 208 px.
    const HR_VALUE_X = 122;
    const HR_VALUE_Y = 114;
    const HR_UNIT_X = 178;
    const HR_ZONE_FIRST_X = 46;
    const HR_ZONE_STEP = 34;
    const HR_ZONE_W = 28;
    const HR_ZONE_ACTIVE_TOP = 132;
    const HR_ZONE_ACTIVE_H = 26;
    const HR_ZONE_IDLE_TOP = 138;
    const HR_ZONE_IDLE_H = 20;
    const HR_CAPTION_Y = 182;
    const HR_STATS_Y = 204;
    //! getHeartRateZones() zwraca 6 granic: dolną strefy 1 i górne stref 1-5.
    const HR_ZONE_COUNT = 5;
    const HR_BOUNDARY_COUNT = 6;
    const HR_ZONE_NONE = -1;


    //! Konfiguracja GNSS. SatIQ dobiera konstelacje adaptacyjnie i jest znacznie
    //! oszczędniejszy od multibandu. Multiband wyłącznie jako świadomy wybór,
    //! nigdy jako domyślny (AGENTS.md §9).
    const GNSS_CONFIGURATION = Position.CONFIGURATION_SAT_IQ;

    // --- auto-pauza ---
    //
    // Działa WYŁĄCZNIE na zjeździe. Marszowe tempo na fokach w stromym terenie
    // to realnie 2-3 km/h, więc próg zjazdowy pauzowałby w trakcie normalnego
    // podejścia. Na podejściu pauzuje się ręcznie przyciskiem START/STOP.
    // Nie "naprawiaj" tego, obniżając próg globalnie (AGENTS.md §8).
    const AUTOPAUSE_IN_ASCENT = false;
    const AUTOPAUSE_IN_DESCENT = true;

    //! Czy auto-pauza obowiązuje w danym trybie.
    //!
    //! Istnieją dwa warianty tej funkcji, wybierane przy kompilacji przez adnotacje.
    //! Build debug wyłącza auto-pauzę całkowicie: podczas pisania aplikacji ciągłe
    //! wpadanie w pauzę przy zerowej prędkości w symulatorze tylko przeszkadza.
    //! Build --release włącza ją zgodnie ze stałymi powyżej.
    //!
    //! Wymuszenie: CIQ_AUTOPAUSE=on|off w .env.local.
    (:autopauseDev)
    function autoPauseApplies(mode as Mode) as Boolean {
        return false;
    }

    (:autopauseProd)
    function autoPauseApplies(mode as Mode) as Boolean {
        return (mode == MODE_ASCENT) ? AUTOPAUSE_IN_ASCENT : AUTOPAUSE_IN_DESCENT;
    }

    const PAUSE_SPEED_KMH = 3.0;    // poniżej tego -> kandydat do pauzy
    const RESUME_SPEED_KMH = 4.0;   // powyżej tego -> wznowienie
    const PAUSE_DELAY_SEC = 3;      // jak długo poniżej progu, zanim pauza zadziała

    // --- rodzaje komunikatów pełnoekranowych ---
    const TOAST_NONE = 0;
    const TOAST_MODE = 1;
    const TOAST_PAUSE = 2;
    const TOAST_RESUME = 3;

    //! Pierścień ręcznej pauzy na obręczy (menu schowane BACK-iem).
    const STOPPED_RING_R = 126;
    const STOPPED_RING_W = 7;

    // --- ekran pauzy ---
    //! Pauza zostaje na starej, niższej siatce: pod parą stoi warunek
    //! wznowienia, a pole główne nie dzieli wiersza z paskiem godziny.
    const PAUSE_PRIMARY_LABEL_Y = 84;
    const PAUSE_PRIMARY_VALUE_Y = 126;
    const PAUSE_RULE_TOP_Y = 138;
    const PAUSE_PAIR_LABEL_Y = 158;
    const PAUSE_PAIR_VALUE_Y = 188;
    const PAUSE_RULE_BOTTOM_Y = 196;
    const PAUSE_HINT_LABEL_Y = 216;
    const PAUSE_HINT_VALUE_Y = 240;

    // --- ikona w komunikacie pauzy i wznowienia ---
    const ICON_CENTER_Y = 112;
    const ICON_RADIUS = 42;
    const ICON_BAR_W = 8;
    const ICON_BAR_H = 36;
    const ICON_BAR_LEFT_X = 118;
    const ICON_BAR_RIGHT_X = 134;
    const ICON_BAR_TOP = 94;
    const ICON_PLAY_LEFT = 116;
    const ICON_PLAY_RIGHT = 154;
    const ICON_PLAY_TOP = 92;
    const ICON_PLAY_BOTTOM = 132;
    const ICON_TITLE_Y = 190;
    const ICON_LINE_Y = 214;
    //! Wznowienie: prędkość nad ikoną, tryb i segment pod tytułem.
    const RESUME_SPEED_Y = 54;
    const RESUME_SEGMENT_Y = 216;

    // --- komunikat zmiany trybu (pełny ekran, ~2 s) ---
    const TOAST_MS = 2000;
    //! Czarno-biały: strzałka z trzonem, słowo i wibracja. Tryb niesie kształt,
    //! nie kolor tła.
    const TOAST_ARROW_TOP = 44;
    const TOAST_ARROW_W = 48;
    const TOAST_ARROW_H = 54;
    const TOAST_ARROW_HEAD_H = 28;
    const TOAST_ARROW_SHAFT_W = 18;
    const TOAST_WORD_Y = 140;
    const TOAST_RULE_Y = 158;
    const TOAST_RULE_HALF = 58;
    const TOAST_SEGMENT_Y = 184;
    const TOAST_NOTE_Y = 210;

    // --- ekran IDLE ---
    const SPLASH_ICON_X = 96;
    const SPLASH_ICON_Y = 50;
    const SPLASH_TITLE_Y = 142;
    const SPLASH_INFO_Y = 165;
    const SPLASH_BUTTON_X = 64;
    const SPLASH_BUTTON_TOP = 180;
    const SPLASH_BUTTON_W = 132;
    const SPLASH_BUTTON_H = 32;
    const SPLASH_PLAY_W = 12;
    const SPLASH_PLAY_GAP = 10;
    const SPLASH_HINT_Y = 234;

    //! Wskaźnik jakości GPS: wąski łuk po obręczy od godz. 10 do 2, cztery
    //! segmenty — dwa po lewej, dwa po prawej, napis GPS na godz. 12.
    //! Kąty liczone od godz. 12 zgodnie z ruchem wskazówek.
    const GPS_ARC_R = 121;
    const GPS_ARC_W = 9;
    const GPS_ARC_SPAN = 60;      // od godz. 12 do końca łuku po każdej stronie
    const GPS_ARC_MID = 9;        // pół przerwy na napis GPS
    const GPS_ARC_GAP = 3;        // przerwa między segmentami
    const GPS_ARC_COUNT = 4;
    const GPS_LABEL_Y = 15;

    //! Kotwice ikon podpowiadających, co robi który fizyczny przycisk.
    //! Środek ikony leży na prostej łączącej klawisz ze środkiem tarczy,
    //! na promieniu 108 px. Kąty NIE są „mniej więcej 1:30 i 4:30” — wynikają
    //! z geometrii obudowy w Devices/fr255/simulator.json: ekran 260 x 260
    //! stoi w punkcie (79, 158), środki klawiszy to enter (371, 198),
    //! esc (366, 379), down (51, 378), up (27, 287). Daje to +29 stopni dla
    //! START, -30 dla BACK i -150 dla DOWN, a nie +-45, jak zakładał
    //! poprzedni układ — ikony wyraźnie mijały się z przyciskami.
    const KEYHINT_START_X = 224;
    const KEYHINT_START_Y = 77;
    const KEYHINT_BACK_X = 224;
    const KEYHINT_BACK_Y = 184;
    const KEYHINT_DOWN_X = 36;
    const KEYHINT_DOWN_Y = 183;
    const KEYHINT_UP_X = 22;
    const KEYHINT_UP_Y = 129;
    const KEYHINT_SIZE = 18;


    // --- ekran FINISHED: lista jak w menu Garmina ---
    //! Pionowy znacznik przy wybranej pozycji, ikona, tekst. Bez ramek
    //! i bez kolorów — o wyborze mówi znacznik, o akcji ikona.
    const FINISH_LIST_FIRST_Y = 104;   // środek pierwszej pozycji
    const FINISH_LIST_STEP = 42;
    const FINISH_MARKER_X = 50;
    const FINISH_MARKER_W = 4;
    const FINISH_MARKER_H = 30;
    const FINISH_ICON_X = 78;
    const FINISH_TEXT_X = 100;

    // Kolejność jak w natywnych aktywnościach: najpierw wyjście najmniej
    // kosztowne, na końcu nieodwracalne.
    const MENU_RESUME = 0;
    const MENU_SAVE = 1;
    const MENU_DISCARD = 2;
    const MENU_ITEM_COUNT = 3;
    const MENU_ICON_SIZE = 18;

    //! Ikona spoza menu, rysowana tym samym kodem co pozycje menu — stąd
    //! numer w tej samej serii, poza zakresem MENU_ITEM_COUNT.
    const ICON_RETURN = 3;

    // --- autozapis po długiej pauzie, jak w natywnych aktywnościach ---
    const AUTOSAVE_AFTER_SEC = 1800;      // 30 minut w pauzie
    const AUTOSAVE_COUNTDOWN_SEC = 30;    // tyle na anulowanie
    const AUTOSAVE_VIBE_1 = 30;
    const AUTOSAVE_VIBE_2 = 20;
    const AUTOSAVE_VIBE_3 = 10;

    const AUTOSAVE_LABEL_Y = 70;
    const AUTOSAVE_VALUE_Y = 150;
    const AUTOSAVE_RING_R = 124;
    const AUTOSAVE_RING_W = 7;
    //! Connect IQ mierzy kąty przeciwnie do ruchu wskazówek, od godziny 3.
    const AUTOSAVE_RING_START_DEG = 90;

    // --- potwierdzenie odrzucenia ---
    //! Tytul idzie w dwóch wierszach: „ODRZUCIĆ AKTYWNOŚĆ?” w jednym nie
    //! mieści się na tarczy nawet w FONT_SMALL i wychodziło poza ekran.
    //! Tytuł przesunięty w lewo od środka, żeby nie wchodził na kosz przy START.
    const CONFIRM_TITLE_X = 122;
    const CONFIRM_TITLE1_Y = 100;
    const CONFIRM_TITLE2_Y = 130;
    const CONFIRM_DETAIL_Y = 166;
    const CONFIRM_NOTE_Y = 192;

    // --- ekran podsumowania po zapisie ---
    const SUMMARY_PAGE_COUNT = 4;
    const SUMMARY_PAGE_BALANCE = 0;
    const SUMMARY_PAGE_ASCENTS = 1;
    const SUMMARY_PAGE_DESCENTS = 2;
    const SUMMARY_PAGE_EFFORT = 3;

    const SUMMARY_TITLE_Y = 40;
    const SUMMARY_TIME_Y = 78;
    const SUMMARY_RULE_TOP_Y = 92;
    const SUMMARY_ASCENT_Y = 112;
    const SUMMARY_DESCENT_Y = 138;
    const SUMMARY_RULE_BOTTOM_Y = 154;
    const SUMMARY_ARROW_CX = 63;     // środek strzałki z trzonem
    const SUMMARY_TEXT_X = 78;
    const SUMMARY_VALUE_X = 206;
    const SUMMARY_PAIR_LABEL_Y = 172;
    const SUMMARY_PAIR_VALUE_Y = 202;
    const SUMMARY_DIVIDER_TOP_Y = 160;
    const SUMMARY_DIVIDER_BOTTOM_Y = 210;
    const SUMMARY_FOOTER_Y = 232;

    // --- rotujące podsumowanie na ekranie FINISHED ---
    const FINISH_STAT_LABEL_Y = 42;
    const FINISH_STAT_VALUE_Y = 74;
    const FINISH_STAT_COUNT = 6;
    const FINISH_STAT_SECONDS = 3;

    const FINISH_STAT_TIME = 0;
    const FINISH_STAT_DISTANCE = 1;
    const FINISH_STAT_HR = 2;
    const FINISH_STAT_CALORIES = 3;
    const FINISH_STAT_ASCENT = 4;
    const FINISH_STAT_MAX_SPEED = 5;

    // --- pola FIT lapu ---
    //
    // Bez typu segmentu w pliku ani Garmin Connect, ani Strava nie odróżnią
    // podejść od zjazdów — cała praca z segmentami zostałaby w zegarku.
    const FIELD_ID_SEGMENT_TYPE = 0;
    const FIELD_ID_SEGMENT_NUMBER = 1;
    const FIELD_NAME_SEGMENT_TYPE = "segment_type";
    const FIELD_NAME_SEGMENT_NUMBER = "segment_number";
    const SEGMENT_TYPE_ASCENT = 1;
    const SEGMENT_TYPE_DESCENT = 2;

    // --- strony ---
    const PAGE_COUNT = 4;
    const PAGE_MAIN = 0;
    const PAGE_ELEVATION = 1;
    const PAGE_HR = 2;
    const PAGE_STATUS = 3;

    // --- kolory ---
    const COLOR_BG = Graphics.COLOR_BLACK;
    const COLOR_VALUE = Graphics.COLOR_WHITE;
    const COLOR_LABEL = Graphics.COLOR_LT_GRAY;
    const COLOR_RULE = Graphics.COLOR_DK_GRAY;
    const COLOR_ON_BANNER = Graphics.COLOR_BLACK;
    const COLOR_OK = Graphics.COLOR_GREEN;
    const COLOR_DANGER = Graphics.COLOR_RED;
    //! Czerwono-różowa pauza ręczna (#F1344E w artefakcie) — najbliższy kolor
    //! z 64 barw MIP o tym odcieniu. Ten sam w pierścieniu i przy odrzuceniu.
    const COLOR_PAUSE = 0xFF0055;

    //! Teksty wzorcowe do doboru fontu. Font dobieramy raz, pod **najszerszą możliwą**
    //! wartość, a nie pod tę akurat wyświetlaną — inaczej rozmiar skakałby w trakcie
    //! aktywności przy przejściu z 9:59 na 10:00.
    const SAMPLE_PRIMARY_LONG = "00:00:00";
    const SAMPLE_PAIR = "-8888";
    const SAMPLE_HR = "888";
}
