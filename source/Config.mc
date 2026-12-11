import Toybox.Graphics;
import Toybox.Position;
import Toybox.Lang;

//! All tuning constants and layout coordinates in one place.
//!
//! The grid comes from docs/EKRANY.md §2a — if you change the numbers here, update
//! that document. The `*_Y` values are **text baselines**, not top edges.
module Config {

    //! Activity mode. In phase 2 it is switched visually only.
    enum Mode {
        MODE_ASCENT,
        MODE_DESCENT
    }

    // --- dial geometry ---
    const CENTER_X = 130;
    const CENTER_Y = 130;
    const RADIUS = 130;
    //! Margin from the circle edge — text never touches the rim.
    const EDGE_MARGIN = 16;

    // --- top bar: clock and battery, present on every screen ---
    const TOPBAR_Y = 22;

    //! Below this fix quality the top bar turns into a warning.
    //! QUALITY_POOR still reports a position, just an inaccurate one — we only warn
    //! on a real signal loss, otherwise the bar would be lit constantly in the forest.
    const GPS_WARN_BELOW = Position.QUALITY_POOR;
    //! GPS badge attached to the clock row when the fix is lost.
    const GPS_BADGE_W = 36;
    const GPS_BADGE_H = 19;
    const GPS_BADGE_GAP = 8;
    const GPS_BADGE_ASCENT = 15;    // top edge this far above the row's baseline
    const BANNER_TEXT_Y = 54;

    //! Header of the mode screens: a small gray ASCENT/DESCENT word with an arrow at the
    //! very top, with the larger clock and battery below it. A colored band was too loud,
    //! and color alone isn't enough on a MIP display in sun and goggles.
    const MODE_CLOCK_Y = 51;
    const MODE_ARROW_W = 10;
    const MODE_ARROW_H = 12;
    const MODE_ARROW_HEAD_H = 7;
    const MODE_ARROW_SHAFT_W = 4;
    const MODE_ARROW_GAP = 5;
    //! Pause icon in the PAUSED header: two bars spanning the width of the mode arrow.
    const PAUSE_BAR_W = 4;

    // --- data screens: primary field ---
    //! Grid shifted up: the bottom row ends at y=224, not 234 — the dial is still ~180 px
    //! wide there, and the pause ring doesn't cover it.
    const PRIMARY_LABEL_Y = 81;
    const PRIMARY_VALUE_Y = 121;

    // --- data screens: pair ---
    const RULE_TOP_Y = 131;
    const PAIR_LABEL_Y = 150;
    const PAIR_VALUE_Y = 179;

    //! Pair columns. Spread as far apart as the vertical rule allows: with an 8 px gap
    //! from it the left column ends at x=122, so its center falls at 78 and the available
    //! width is 88 px. We use the same number to pick the font, so a wide value doesn't
    //! run into the rule.
    const PAIR_LEFT_X = 78;
    const PAIR_RIGHT_X = 182;
    const PAIR_COLUMN_W = 88;

    //! The mini pair sits lower, where the circle narrows sharply — the same spacing as
    //! above would go outside the dial.
    const MINI_LEFT_X = 86;
    const MINI_RIGHT_X = 174;

    // The vertical rule meets the horizontal ones exactly, with no gap.
    const DIVIDER_TOP_Y = 131;
    const DIVIDER_BOTTOM_Y = 187;

    // --- data screens: mini pair ---
    const RULE_BOTTOM_Y = 187;
    const MINI_LABEL_Y = 203;
    const MINI_VALUE_Y = 224;

    // --- page indicator ---
    //! On the left, next to UP/DOWN — the buttons that switch pages.
    const DOTS_X = 12;
    const DOTS_FIRST_Y = 111;     // four dots centered on y=130, the y=131 rule passes between them
    const DOTS_STEP = 13;
    const DOT_R_ACTIVE = 3;
    const DOT_R_IDLE = 2;

    // --- heart rate screen ---
    //! The whole block under the title sits 32 px higher than originally. This screen has
    //! no label row, which on the standard grid fills the y=84 band, so 73 px of empty
    //! space was left under the heart-rate title — measured on a simulator screenshot,
    //! not estimated. At the same time the AVG/MAX row ran into the dial edge: at y=240
    //! the chord is only 138 px, and the text takes about 111 of them. Now the digits
    //! start where other screens have the label, and AVG/MAX ends at y=208, where the
    //! chord is 208 px.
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
    //! getHeartRateZones() returns 6 boundaries: the lower bound of zone 1 and the upper bounds of zones 1-5.
    const HR_ZONE_COUNT = 5;
    const HR_BOUNDARY_COUNT = 6;
    const HR_ZONE_NONE = -1;


    //! GNSS configuration. SatIQ picks constellations adaptively and is much more
    //! economical than multiband. Multiband only as a deliberate choice,
    //! never as the default (AGENTS.md §9).
    const GNSS_CONFIGURATION = Position.CONFIGURATION_SAT_IQ;

    // --- auto-pause ---
    //
    // Works ONLY on descent. Walking pace on skins in steep terrain is realistically
    // 2-3 km/h, so the descent threshold would pause during a normal climb. On ascent
    // you pause manually with the START/STOP button.
    // Don't "fix" this by lowering the threshold globally (AGENTS.md §8).
    const AUTOPAUSE_IN_ASCENT = false;
    const AUTOPAUSE_IN_DESCENT = true;

    //! Whether auto-pause applies in the given mode.
    //!
    //! There are two variants of this function, picked at compile time by annotations.
    //! The debug build disables auto-pause entirely: while developing the app, constantly
    //! dropping into pause at zero speed in the simulator is just a nuisance.
    //! The --release build enables it according to the constants above.
    //!
    //! Override: CIQ_AUTOPAUSE=on|off in .env.local.
    (:autopauseDev)
    function autoPauseApplies(mode as Mode) as Boolean {
        return false;
    }

    (:autopauseProd)
    function autoPauseApplies(mode as Mode) as Boolean {
        return (mode == MODE_ASCENT) ? AUTOPAUSE_IN_ASCENT : AUTOPAUSE_IN_DESCENT;
    }

    const PAUSE_SPEED_KMH = 3.0;    // below this -> pause candidate
    const RESUME_SPEED_KMH = 4.0;   // above this -> resume
    const PAUSE_DELAY_SEC = 3;      // how long below the threshold before the pause kicks in

    // --- kinds of full-screen messages ---
    const TOAST_NONE = 0;
    const TOAST_MODE = 1;
    const TOAST_PAUSE = 2;
    const TOAST_RESUME = 3;

    //! Manual pause ring on the rim (menu hidden with BACK).
    const STOPPED_RING_R = 126;
    const STOPPED_RING_W = 7;

    // --- pause screen ---
    //! The pause screen stays on the old, lower grid: the resume condition sits under
    //! the pair, and the primary field doesn't share a row with the clock bar.
    const PAUSE_PRIMARY_LABEL_Y = 84;
    const PAUSE_PRIMARY_VALUE_Y = 126;
    const PAUSE_RULE_TOP_Y = 138;
    const PAUSE_PAIR_LABEL_Y = 158;
    const PAUSE_PAIR_VALUE_Y = 188;
    const PAUSE_RULE_BOTTOM_Y = 196;
    const PAUSE_HINT_LABEL_Y = 216;
    const PAUSE_HINT_VALUE_Y = 240;

    // --- icon in the pause and resume messages ---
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
    //! Resume: speed above the icon, mode and segment under the title.
    const RESUME_SPEED_Y = 54;
    const RESUME_SEGMENT_Y = 216;

    // --- mode change message (full screen, ~2 s) ---
    const TOAST_MS = 2000;
    //! Black and white: arrow with a shaft, a word and vibration. The mode is carried
    //! by shape, not by background color.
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

    // --- IDLE screen ---
    const SPLASH_ICON_X = 96;
    const SPLASH_ICON_Y = 50;
    const SPLASH_TITLE_Y = 142;
    const SPLASH_INFO_Y = 165;
    const SPLASH_BUTTON_X = 65;
    const SPLASH_BUTTON_TOP = 181;
    const SPLASH_BUTTON_W = 130;
    const SPLASH_BUTTON_H = 30;
    const SPLASH_BUTTON_R = 4;
    const SPLASH_PLAY_W = 12;
    const SPLASH_PLAY_GAP = 10;
    const SPLASH_HINT_Y = 234;

    //! GPS quality indicator: a narrow arc along the rim from 10 to 2 o'clock, four
    //! segments — two on the left, two on the right, the GPS label at 12 o'clock.
    //! Angles are measured clockwise from 12 o'clock.
    const GPS_ARC_R = 121;
    const GPS_ARC_W = 9;
    const GPS_ARC_SPAN = 60;      // from 12 o'clock to the end of the arc on each side
    const GPS_ARC_MID = 9;        // half of the gap for the GPS label
    const GPS_ARC_GAP = 3;        // gap between segments
    const GPS_ARC_COUNT = 4;
    const GPS_LABEL_Y = 15;

    //! Anchors for the icons hinting what each physical button does.
    //! The icon center lies on the line connecting the key with the dial center,
    //! at a radius of 108 px. The angles are NOT "roughly 1:30 and 4:30" — they follow
    //! from the case geometry in Devices/fr255/simulator.json: the 260 x 260 screen
    //! sits at point (79, 158), the key centers are enter (371, 198),
    //! esc (366, 379), down (51, 378), up (27, 287). That gives +29 degrees for
    //! START, -30 for BACK and -150 for DOWN, not +-45 as the previous layout
    //! assumed — the icons clearly missed the buttons.
    const KEYHINT_START_X = 224;
    const KEYHINT_START_Y = 77;
    const KEYHINT_BACK_X = 224;
    const KEYHINT_BACK_Y = 184;
    const KEYHINT_DOWN_X = 36;
    const KEYHINT_DOWN_Y = 183;
    const KEYHINT_UP_X = 22;
    const KEYHINT_UP_Y = 129;
    const KEYHINT_SIZE = 18;


    // --- FINISHED screen: list like in the Garmin menu ---
    //! A vertical marker next to the selected item, an icon, text. No frames
    //! and no colors — the marker says what is selected, the icon says the action.
    const FINISH_LIST_FIRST_Y = 104;   // center of the first item
    const FINISH_LIST_STEP = 42;
    const FINISH_MARKER_X = 50;
    const FINISH_MARKER_W = 4;
    const FINISH_MARKER_H = 30;
    const FINISH_ICON_X = 78;
    const FINISH_TEXT_X = 100;

    // Order as in native activities: the least costly exit first,
    // the irreversible one last.
    const MENU_RESUME = 0;
    const MENU_SAVE = 1;
    const MENU_DISCARD = 2;
    const MENU_ITEM_COUNT = 3;
    const MENU_ICON_SIZE = 18;

    //! An icon from outside the menu, drawn with the same code as the menu items — hence
    //! a number in the same series, outside the MENU_ITEM_COUNT range.
    const ICON_RETURN = 3;

    // --- autosave after a long pause, as in native activities ---
    const AUTOSAVE_AFTER_SEC = 1800;      // 30 minutes paused
    const AUTOSAVE_COUNTDOWN_SEC = 30;    // time left to cancel
    const AUTOSAVE_VIBE_1 = 30;
    const AUTOSAVE_VIBE_2 = 20;
    const AUTOSAVE_VIBE_3 = 10;

    const AUTOSAVE_LABEL_Y = 70;
    const AUTOSAVE_VALUE_Y = 150;
    const AUTOSAVE_RING_R = 124;
    const AUTOSAVE_RING_W = 7;
    //! Connect IQ measures angles counterclockwise, from 3 o'clock.
    const AUTOSAVE_RING_START_DEG = 90;

    // --- discard confirmation ---
    //! The title takes two lines: the "discard activity?" prompt doesn't fit on one on
    //! the dial even in FONT_SMALL and ran off the screen.
    //! The title is shifted left of center so it doesn't run into the trash icon at START.
    const CONFIRM_TITLE_X = 122;
    const CONFIRM_TITLE1_Y = 100;
    const CONFIRM_TITLE2_Y = 130;
    const CONFIRM_DETAIL_Y = 166;
    const CONFIRM_NOTE_Y = 192;

    // --- summary screen after saving ---
    const SUMMARY_PAGE_COUNT = 4;
    const SUMMARY_PAGE_BALANCE = 0;
    const SUMMARY_PAGE_ASCENTS = 1;
    const SUMMARY_PAGE_DESCENTS = 2;
    const SUMMARY_PAGE_EFFORT = 3;

    const SUMMARY_TITLE_Y = 40;
    const SUMMARY_TIME_Y = 78;
    const SUMMARY_RULE_TOP_Y = 92;
    const SUMMARY_ASCENT_Y = 115;
    const SUMMARY_DESCENT_Y = 141;
    const SUMMARY_RULE_BOTTOM_Y = 154;
    const SUMMARY_ARROW_CX = 61;     // center of the arrow with a shaft
    const SUMMARY_TEXT_X = 76;
    const SUMMARY_VALUE_X = 204;
    const SUMMARY_PAIR_LABEL_Y = 172;
    const SUMMARY_PAIR_VALUE_Y = 202;
    const SUMMARY_DIVIDER_TOP_Y = 154;
    const SUMMARY_DIVIDER_BOTTOM_Y = 212;
    const SUMMARY_FOOTER_Y = 232;

    // --- rotating summary on the FINISHED screen ---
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

    // --- lap FIT fields ---
    //
    // Without the segment type in the file, neither Garmin Connect nor Strava can tell
    // ascents from descents — all the segment work would stay on the watch.
    const FIELD_ID_SEGMENT_TYPE = 0;
    const FIELD_ID_SEGMENT_NUMBER = 1;
    const FIELD_NAME_SEGMENT_TYPE = "segment_type";
    const FIELD_NAME_SEGMENT_NUMBER = "segment_number";
    const SEGMENT_TYPE_ASCENT = 1;
    const SEGMENT_TYPE_DESCENT = 2;

    // --- pages ---
    const PAGE_COUNT = 4;
    const PAGE_MAIN = 0;
    const PAGE_ELEVATION = 1;
    const PAGE_HR = 2;
    const PAGE_STATUS = 3;

    // --- colors ---
    const COLOR_BG = Graphics.COLOR_BLACK;
    const COLOR_VALUE = Graphics.COLOR_WHITE;
    const COLOR_LABEL = Graphics.COLOR_LT_GRAY;
    const COLOR_RULE = Graphics.COLOR_DK_GRAY;
    const COLOR_ON_BANNER = Graphics.COLOR_BLACK;
    const COLOR_OK = Graphics.COLOR_GREEN;
    const COLOR_DANGER = Graphics.COLOR_RED;
    //! Red-pink manual pause (#F1344E in the artifact) — the closest of the 64 MIP colors
    //! to that hue. The same in the ring and in the discard.
    const COLOR_PAUSE = 0xFF0055;

    //! Sample texts for font selection. We pick the font once, for the **widest possible**
    //! value, not the one currently displayed — otherwise the size would jump during
    //! the activity when going from 9:59 to 10:00.
    const SAMPLE_PRIMARY_LONG = "00:00:00";
    const SAMPLE_PAIR = "-8888";
    const SAMPLE_HR = "888";
}
