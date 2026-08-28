# Ski Tour — Garmin Connect IQ

## 1. Cel projektu

Stworzyć natywną aplikację Garmin Connect IQ typu Device App dla zegarka:

- Garmin Forerunner 255
- język: Monkey C
- środowisko: Garmin Connect IQ SDK + Visual Studio Code + Monkey C extension

Aplikacja ma służyć do rejestrowania wycieczek ski-tourowych.

Główna koncepcja:

Jedna aktywność GPS składa się z wielu faz:

- ASCENT — podejście
- DESCENT — zjazd

Użytkownik może ręcznie przełączać aktualny tryb podczas trwania aktywności.

---

## 2. Główne wymagania

Aplikacja musi:

1. rozpocząć aktywność,
2. uzyskać lokalizację GPS,
3. rejestrować trasę,
4. mierzyć czas i dystans,
5. mierzyć wysokość i przewyższenie,
6. wyświetlać dane na ekranie,
7. pozwalać przełączać ASCENT ↔ DESCENT bez zatrzymywania aktywności,
8. automatycznie pauzować podczas postoju,
9. automatycznie wznowić pomiar po rozpoczęciu ruchu,
10. zakończyć i zapisać aktywność jako FIT.

---

## 3. Model stanów

Aplikacja posiada następujące stany:

IDLE\
STARTING\
RECORDING\_ASCENT\
RECORDING\_DESCENT\
PAUSED\
FINISHED

Tryb aktywności:

MODE\_ASCENT\
MODE\_DESCENT

Zmiana MODE\_ASCENT ↔ MODE\_DESCENT nie może kończyć aktywności.

---

## 4. Rozpoczęcie aktywności

Po rozpoczęciu:

1. uruchomić GPS,
2. oczekiwać na poprawny fix,
3. rozpocząć rejestrowanie aktywności,
4. ustawić domyślny tryb na ASCENT.

---

## 5. Tryb ASCENT

Wyświetlać:

- elapsed time
- distance
- current speed
- average speed (per ascent)
- current altitude
- elevation gain (total oraz per ascent)
- heart rate (to co we wszystkich aktywnościach, czyli ekran z HR i strefami + małe info na ekranie zbiorczym) 

Główne dane:

TIME\
DISTANCE\
SPEED\
AVG SPEED per ascent\
ELEVATION\
ELEVATION GAIN\
HEART RATE

---

## 6. Tryb DESCENT

Wyświetlać:

- descent time
- descent distance
- current speed
- maximum speed
- current altitude
- elevation loss
- optional heart rate

Główne dane:

TIME\
DISTANCE\
SPEED\
AVG SPEED\
MAX SPEED\
ELEVATION\
ELEVATION LOSS

Maximum speed ma być resetowane przy rozpoczęciu każdego nowego segmentu DESCENT.

---

## 7. Zmiana trybu

Użytkownik musi mieć możliwość ręcznego przełączenia (przycisk LAP):

ASCENT → DESCENT

oraz:

DESCENT → ASCENT

Zmiana trybu:

- nie zatrzymuje GPS,
- nie kończy aktywności,
- nie zeruje całkowitego dystansu,
- nie zeruje całkowitego czasu,
- rozpoczyna nowy segment/lap,
- resetuje statystyki specyficzne dla aktualnego trybu.

Przykład:

ASCENT\
↓\
CHANGE MODE\
↓\
DESCENT\
↓\
CHANGE MODE\
↓\
ASCENT

---

## 8. Auto Pause

Auto Pause ma działać przede wszystkim podczas DESCENT.

Domyślne parametry:

PAUSE\_SPEED = 3 km/h\
RESUME\_SPEED = 4 km/h\
PAUSE\_DELAY = 5 seconds

Logika:

Jeżeli:

speed < PAUSE\_SPEED

przez co najmniej:

PAUSE\_DELAY

aktywność przechodzi w PAUSED.

Aktywność zostaje wznowiona, gdy:

speed >= RESUME\_SPEED

Należy zastosować histerezę, aby uniknąć wielokrotnego przełączania PAUSED/RECORDING przy prędkości granicznej.

Parametry powinny być łatwe do zmiany w jednym miejscu.

---

## 9. Statystyki

Należy rozdzielić:

### Statystyki całej aktywności

- total time
- total moving time
- total distance
- total elevation gain
- total elevation loss
- average speed
- maximum speed

### Statystyki ASCENT

- ascent time
- ascent distance
- ascent elevation gain
- ascent average speed

### Statystyki DESCENT

- descent time
- descent distance
- descent elevation loss
- descent average speed
- descent maximum speed

---

## 10. Segmenty

Każda zmiana trybu powinna tworzyć nowy logiczny segment.

Przykład:

Segment 1:\
ASCENT\
09:00–10:10\
5.2 km\
+620 m

Segment 2:\
DESCENT\
10:10–10:22\
2.7 km\
-480 m\
MAX 51.2 km/h

Segment 3:\
ASCENT\
10:22–11:15

Segment 4:\
DESCENT\
11:15–11:28

Preferowane jest wykorzystanie mechanizmu lapów/segmentów dostępnego w Connect IQ, jeśli jest kompatybilny z Forerunner 255.

---

## 11. Interfejs

Interfejs ma być prosty i czytelny podczas aktywności.

Jedyną możliwością  jest obsługa fizycznymi przyciskami zegarka.

### ASCENT

SKI TOUR

ASCENT

01:23:41\
5.2 km\
↑ 624 m\
3.8 km/h\
842 m

### DESCENT

SKI TOUR

DESCENT

00:08:42\
2.8 km\
19.3 km/h\
MAX 47.8 km/h\
↓ 482 m

---

## 12. Ekrany

Docelowo aplikacja powinna posiadać kilka ekranów danych.

Ekran 1 — podstawowy

TIME\
DISTANCE\
SPEED\
ELEVATION

Ekran 2 — przewyższenie

ELEVATION GAIN\
ELEVATION LOSS\
CURRENT ALTITUDE

Ekran 3 — prędkość

CURRENT SPEED\
AVERAGE SPEED (per lap)\
MAX SPEED

Ekran 4 - godzina

Należy umożliwić przechodzenie pomiędzy ekranami przyciskami.

---

## 13. Architektura

Kod powinien być modularny.

Preferowana struktura:

source/\
SkiTourApp.mc\
SkiTourView\.mc\
ActivityManager.mc\
ActivityState.mc\
AutoPauseManager.mc\
StatsManager.mc

Nie należy tworzyć dużej liczby klas bez potrzeby.

Najpierw należy stworzyć działające MVP, a dopiero później refaktoryzować.

---

## 14. Kompatybilność

Aplikacja musi być tworzona wyłącznie z wykorzystaniem API dostępnych dla Garmin Forerunner 255.

Nie wolno zakładać dostępności API tylko dlatego, że istnieje ono na innych zegarkach Garmin.

Przed użyciem każdego API należy sprawdzić jego kompatybilność z Forerunner 255 i aktualnym Connect IQ SDK.

Jeżeli istnieje kilka sposobów implementacji, preferować rozwiązanie:

1. oficjalnie wspierane,
2. stabilne,
3. energooszczędne,
4. proste.

---

## 15. Zużycie baterii

Aplikacja ma być przeznaczona do wielogodzinnych aktywności.

Unikać:

- niepotrzebnego odświeżania ekranu,
- intensywnych operacji CPU,
- zbędnych obliczeń wykonywanych co sekundę,
- ciągłego wykonywania ciężkich operacji.

Interwał aktualizacji danych powinien być dobrany rozsądnie do charakteru aktywności.

---

## 16. Debugowanie

Projekt ma działać w Connect IQ Simulator dla Forerunner 255.

Najpierw implementować:

1. uruchomienie aplikacji,
2. ekran,
3. start/stop,
4. GPS,
5. statystyki,
6. ASCENT,
7. DESCENT,
8. zmiana trybu,
9. auto pause,
10. zapis aktywności.

Każdy etap powinien być możliwy do skompilowania.

---

## 17. Zasady dla AI

Nie generuj całego projektu jednorazowo.

Pracuj iteracyjnie.

Przed implementacją:

1. sprawdź dokumentację Connect IQ,
2. sprawdź kompatybilność API z Forerunner 255,
3. wyjaśnij krótko proponowane rozwiązanie,
4. dopiero następnie wygeneruj kod.

Nie wymyślaj nazw API.

Jeżeli nie jesteś pewien, czy dane API istnieje w Connect IQ lub jest dostępne na Forerunner 255, powiedz o tym i poproś o sprawdzenie dokumentacji zamiast generować potencjalnie nieistniejący kod.

Kod powinien być zgodny z aktualnym Connect IQ SDK.

Preferuj prosty, czytelny i łatwy do debugowania kod.

Nie dodawaj funkcji spoza specyfikacji bez wcześniejszego uzgodnienia.

---

## 18. Kolejność implementacji

Implementuj projekt etapami:

PHASE 1\
Minimalna aplikacja Device App.

PHASE 2\
UI + podstawowe przyciski.

PHASE 3\
GPS + czas + dystans + prędkość.

PHASE 4\
Wysokość + przewyższenie.

PHASE 5\
ASCENT/DESCENT.

PHASE 6\
Segmenty.

PHASE 7\
Auto Pause.

PHASE 8\
Statystyki.

PHASE 9\
FIT recording.

PHASE 10\
Testy i optymalizacja baterii.

Po każdej fazie projekt powinien się kompilować.
