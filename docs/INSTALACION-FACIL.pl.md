# 🟢 Super Prosta Instalacja (Dla Początkujących — 3 Kliknięcia)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Ten przewodnik jest przeznaczony dla osób, które **nigdy wcześniej nie korzystały z GitHuba, PowerShella ani sieci Tor**.
Nie musisz wpisywać ani jednego polecenia ani umieć programować: wystarczy **pobrać, rozpakować i kliknąć dwukrotnie**.

> [!TIP]
> **Błyskawiczne podsumowanie w 3 kliknięciach (v3.0.0):**
> 1. Pobierz `fortress-v3.0.0.zip` ze strony [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (lub kliknij zielony przycisk **`Code` → `Download ZIP`**).
> 2. Kliknij prawym przyciskiem myszy plik ZIP → **`Wyodrębnij wszystkie...`** → **`Wyodrębnij`**.
> 3. Otwórz folder i **kliknij dwukrotnie `INSTALAR-TODO.cmd`** → kliknij **`Tak`** w komunikacie Windows i poczekaj na zakończenie.
>
> **Jak sprawdzić, czy działa?** Kliknij dwukrotnie `COMPROBAR.cmd` (powinno pojawić się `29/29 OK`).  
> **Jak wszystko usunąć, jeśli nie przypadnie Ci do gustu?** Kliknij dwukrotnie `DESINSTALAR.cmd`, a system Windows wróci dokładnie do stanu sprzed instalacji.

> **Szybkie pytania i odpowiedzi dla początkujących:**
> - **Czy to spowolni Internet, YouTube albo gry?** Nie. Twój ruch sieciowy i wideo NIE przechodzą przez sieć Tor; trafiają tam wyłącznie zapytania DNS (które dodatkowo zapisywane są w pamięci podręcznej RAM z opóźnieniem **0 ms**).
> - **Czy to normalne, że Windows pokazuje niebieski komunikat „System Windows ochronił ten komputer”?** Tak, zdarza się to przy każdym darmowym projekcie z GitHuba bez płatnego podpisu komercyjnego. Kliknij **Więcej informacji → Uruchom mimo to**. Wszystkie pobierane programy są automatycznie weryfikowane kryptograficznym skrótem **SHA-256**.
> - **Czy muszę instalować Snort lub zaawansowaną AI Fortress XDR?** Nie, oba komponenty są **w 100 % opcjonalne**. Na końcu instalator zapyta, czy chcesz Snort; naciśnij `N`, jeśli zależy Ci wyłącznie na podstawowej ochronie DNS.

> Zawsze pobierz pliki z tego oficjalnego repozytorium lub z
> poniżej wymienione oficjalne strony AdGuard, Tor i GoodbyeDPI. Nie stosować
> kopie stron trzecich.

> Jeśli już wiesz jak zarządzać systemem Windows, użyj sekcji technicznej
> [Readme](../README.pl.md). Ten przewodnik robi to samo, ale wyjaśnia każde kliknięcie.

> **Windows Home, Pro, Edukacja lub Enterprise:** Nie masz nic do wyboru. W
> instalator wykrywa Twoją edycję i stosuje odpowiedni profil. Pobyty w domu
> i Enterprise dodaje więcej kontroli, ale rdzeń DNS / Tor jest
> to samo. Działa również za pomocą kabla **Wi- Fi lub** Ethernet. Szczegóły
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.pl.md).

---

## Co zainstalujesz

| Program | Po co mu on? | Obowiązkowe? |
|---|---|---|
| **AdGuard Home** | Filtruje reklamę, złośliwe oprogramowanie i telemetrię z całego komputera. To centrum twierdzy. | Tak. |
| **Tor** | Sprawia, że pytania DNS pochodzą z trzech zaszyfrowanych serwerów, więc operator nie widzi, do jakich domen się ubiegasz. | Tak. |
| **GoodbyeDPI** | Pomaga to operatorowi nie blokować stron kontroli ruchu (DPI). | Zalecane |
| **Node.js przenośne** | To karmi wartownika, który wykrywa podejrzane domeny i generator ruchu duet. | Zalecane |

**Ważne:**ta twierdza chroni**DNS konsultacji** ("
) i nie wszystkie twoje przeglądanie. Twój regularny ruch w sieci i
Filmy nie przechodzą przez Tor. Dostajesz to, że twój operator nie widzi co
domeny rozwiązać i że reklama i złośliwe oprogramowanie są zablokowane przed
Połącz.

---

## Zanim zaczniemy

Potrzebujesz:

- PC z **Windows 10 lub 11 64- bit**.
- Konto Windows za zgodą administratora .
- **Internet** (do pobrania programów).
- Między **20 i 40 minut**.
- Hasło użytkownika systemu Windows, jeśli system Windows chce go przesłać
zezwolenia.

Nie umieszczaj go w zespole pracy kontrolowanym przez twoją firmę: polityki
Firma może zablokować zmiany DNS. To nie jest zgodne z
**mobilny punkt dostępu** Windows (instalator wyłącza `SharedAccess`,
). Wywrotki USB działają.

---

## Instalacja na etapie (zalecane)

1. Pobierz to repozytorium i odkup je gdziekolwiek (na przykład)
`C:\fortaleza`).
2. Kliknij dwukrotnie **`INSTALAR-TODO.cmd`**.
3. Zaakceptuj zawiadomienie Windows.
4. Czekaj. Na koniec, `C:\AdGuardHome\PANEL-CREDENCIALES.txt` zostanie otwarty, aby zobaczyć
hasło użytkownika i panelu.

`INSTALAR-TODO.cmd` pobrać tylko z oficjalnych stron:

| Program | Co robi instalator |
|---|---|
| AdGuard Home | Pobieranie, dekompresja i tworzenie użytkownika bez otwierania przeglądarki |
| Tor | Pobierz i zostaw zespół ekspertów w `C:\Tor` |
| GoodbyeDPI | Pobierz i zostaw w `C:\GoodbyeDPI` (zalecane) |
| Node.js przenośne | Zainstaluj je wewnątrz `C:\AdGuardHome` (opcjonalnie) |

Następnie zastosować fortecę, zainstalować usługi i sprawdzić wynik.
Na koniec zapytaj, czy chcesz **Snort** (opcjonalnie). Jeśli odmówisz, nie wiem.
Zainstaluj cokolwiek o Snorcie.

Hasło panelu pozostaje w `C:\AdGuardHome\PANEL-CREDENCIALES.txt` i
`config\.env`. **nie jest napisane w dziennikach instalacji.** Nie ma potrzeby.
z zastosowaniem `C:\fortaleza`: Instalator pracuje z dowolnego folderu.

## 6 krokowy przegląd ręczny (zaawansowany)

1. Pobierz to repozytorium i zdekompresować go do `C:\fortaleza`.
2. Zainstaluj AdGuard Home i utwórz swojego użytkownika w asystencie.
3. Rozluźnij Tor w `C:\Tor`.
4. Rozluźnić GoodbyeDPI w `C:\GoodbyeDPI` (zalecane).
5. Kliknij dwukrotnie `INSTALAR.cmd` I czekaj.
6. Sprawdź czy wszystko jest zielone. `COMPROBAR.cmd`.

---

## Krok 1 - Pobierz repozytorium (bez git)

1. Otwórz ten adres do przeglądarki:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Naciśnij zielony przycisk **`Code`**i wybierz**`Download ZIP`**.
3. Otwórz swój folder **Ładunki**. Zobacz plik o nazwie
`adguardhome-tor-dns-fortress-main.zip`.
4. Kliknij prawym przyciskiem myszy i wybierz **, aby wydobyć wszystko...**. W systemie Windows 11 można
być wewnątrz **Pokaż więcej opcji**.
5. W oknie, które się pojawi, usuń ścieżkę, która umieszcza i pisze dokładnie:

   ```text
   C:\fortaleza
   ```

6. Naciśnij **Wyciąg**.
7. Otwórz `C:\fortaleza` i sprawdzić, że wewnątrz są `INSTALAR.cmd`,
`COMPROBAR.cmd` oraz `scripts` folder.

> Jeśli wewnątrz `C:\fortaleza` widzisz inny folder o nazwie
> `adguardhome-tor-dns-fortress-main`, get into it and move * * all his
> content * * an up level, so that `C:\fortaleza\INSTALAR.cmd` exist.
> Instalator potrzebuje dokładnej ścieżki.

Brak konta GitHub lub zainstalować cokolwiek więcej dla tego kroku.

---

## Krok 2 - Instalacja AdGuard Home i tworzenie użytkownika

AdGuard Home jest programem, który filtruje DNS. Postawiliśmy ich na pierwszym miejscu, ponieważ ich
Kreator tworzy hasło panelu Instalator fortu
Powtórz.

> Jeśli nie chcesz pobrać go ręcznie, `INSTALAR.cmd` może również pobrać lub
> Aktualizacja `AdGuardHome.exe` (`v1.0.2`, sprawdzona przez SHA- 256) automatycznie
> `C:\AdGuardHome` i dać ci znać, jak otworzyć swoją asystentkę.

1. Otwórz <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. W **Aktywa** Sekcja, pobierz plik
**`AdGuardHome_windows_amd64.zip`** (64 bity).
3. Otwórz folder pobierania, kliknij prawym przyciskiem myszy ZIP i wybierz
**Wydrukuj wszystko...**.
4. Pisze jako cel podróży:

   ```text
   C:\AdGuardHome
   ```

5. Naciśnij **Wyciąg**. Sprawdź, czy to prawda.
`C:\AdGuardHome\AdGuardHome.exe`.
6. Zrób **kliknij prawym przyciskiem** w `AdGuardHome.exe` i wybrać
**Uruchom jako** Kierowniku.
7. Jeśli niebieski zawiadomienie **pojawia się "Windows chronione komputer"**, press
**Więcej informacji → Uruchom jednak**. To normalne w programach.
Wyładowany z GitHub bez podpisu handlowego.
8. Czarne okno otworzy się i w ciągu kilku sekund Twoja przeglądarka będzie
`http://127.0.0.1:3000`. Jeśli się nie otworzy, napisz ten adres pod adresem:
przeglądarka.
9. Ukończ asystenta:
   - Tworzy użytkownika  (np. `admin`).
   - Utwórz **hasło**oraz**Zarejestruj się na**. Będziesz jej potrzebował dwa razy więcej.
   - Zostaw opcje, które przychodzą domyślnie.
   - Jeśli zapytasz o port DNS i powiesz 53 jest zajęty, wybierz
**5353** i kontynuuje. Instalator naprawia je później.
10. Na koniec, zobaczysz AdGuard Home Panel. **Zamknij czarne okno**
(program, ale nie przeglądarka) z `Ctrl+C` lub `X`. Tak.
Zapytaj, czy chcesz skończyć pracę według partii, powiedz tak.
11. Sprawdź, czy plik został utworzony
`C:\AdGuardHome\AdGuardHome.yaml`. Jeśli nie istnieje, powtórz jego asystenta.

> **Nie instaluj aktualnie AdGuard Home jako serwis. Właśnie to.**Na razie.
> `INSTALAR.cmd` na końcu, kiedy konfiguracja jest gotowa.

---

## Etap 3 - Niekompresja w `C:\Tor`

1. Otwórz <https://www.torproject.org/download/tor/>.
2. W sekcji **Expert Bundy**pobierz wersję**Windows**. Nie.
Pobierz przeglądarkę Tor: dla tego przewodnika potrzebujesz *Expert Bundle*, że
obejmuje `tor.exe`.
3. Rozepnij ZIP.
4. Utwórz `C:\Tor` folder i przenieść zawartość tam tak, że istnieją
dokładnie:

   ```text
   C:\Tor\tor.exe
   ```

Jeśli ZIP tworzy podfolder o długiej nazwie, wejdź i przenieś
**wszystkie** do `C:\Tor`.

Nie ma potrzeby ręcznego uruchamiania `tor.exe`: Instalator rejestruje jako
Serwis i wyrwij go.

---

## Krok 4 - GoodbyeDPI (zalecane, niewymagane)

GoodbyeDPI uniemożliwia niektórym operatorom blokowanie stron DPI. Jeśli połączenie
To działa dobrze i nie są cenzurowane, można przegapić ten krok. DNS i Tor
Będą działać tak samo, ale ostateczny sprawdzian wyświetli `FAILED` w sekcji 7.
Oczekiwany i nie wpływa na prywatność DNS.

1. Otwórz <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Pobierz `.zip` plik z wydania (nie kod źródłowy).
3. Odpisuj zawartość do:

   ```text
   C:\GoodbyeDPI
   ```

4. Sprawdź, czy wewnątrz są `goodbyedpi.exe` i jakiś plik o nazwie
`service_install....cmd`.
5. Niektóre antywirusowe mark GoodbyeDPI lub jego sterownik `WinDivert` jako podejrzany.
To fałszywa pozytywa znana z jego techniki. Jeśli Twój program antywirusowy
Blokuje go, możesz pominąć ten krok.
6. Jeśli grasz anty-heat (Valor / Vanguard, Easy AntiCheat,
BattlEye), GoodbyeDPI może się wtrącać. Tak to sobie wyobrażasz: DNS i Tor
Chroń się.

---

## Krok 5 - Uruchom instalatora

1. Otwórz `C:\fortaleza`.
2. Do **kliknij dwukrotnie**w**`INSTALAR.cmd`**.
3. Jeśli Windows pokazuje **"Windows chronił komputer"**, naciśnij
**Więcej informacji → Uruchom jednak**. Ogłoszenie pojawi się po
**Kontrola konta użytkownika**: naciśnij**Si**. Jeśli nie pojawi się zawiadomienie,
Kliknij prawym przyciskiem myszy `INSTALAR.cmd` i wybierz **, aby uruchomić jako menedżer**.
4. Niebieskie okno się otworzy. To coś w stylu:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Napisz * * to samo hasło, które stworzyłeś u asystenta AdGuard 'a
Dom * * i naciśnij `Enter`. Będzie musiał prosić dwa razy, żeby uniknąć błędów. podczas
napisz i nie będziesz miał nic na ekranie: Tak ich chronić.
haseł. Jeśli `config\.env` Już istniała, nigdy więcej nie zapyta.
6. Instalator zrobi resztę tylko:
   - do pobrania lub aktualizacji AdGuard Home (`v1.0.2`, sprawdzone przez SHA- 256), jeżeli brakuje lub jest obecnie przestarzały;
   - kopiuje użytkownika do konfiguracji opancerzonej;
   - create `config\.env` z twoimi referencjami
   - Pobierz węzeł przenośny jeśli brakuje
   - neutralizuje porwanie portu 53
   - Konfiguracja DNS urządzenia do `127.0.0.1`
   - tworzy zasady ochrony przed ucieczką;
   - rejestruje pies nadzorujący, zabezpieczony, Analizator i zweryfikowany obrót (opt- in);
   - bezpieczne `ControlPort 9051` w Tor do diagnostyki mostowej
   - dodaje brakujące opt- w 2.1.0 klawiszy do `config\.env` bez dotykania swoich referencji.
   - zainstalować i uruchomić usługi AdGuard Home i Tor.
   - przeprowadzić kontrolę końcową (28 punktów).

7. Na koniec panel AdGuard Home zostanie otwarty w przeglądarce. Wprowadź
Użytkownik i hasło, które stworzyłeś.

Pierwszy raz może zająć kilka minut, ponieważ AdGuard pobrać listy
Przebić się przez Tor. To normalne, że ostatni czek się spóźnia.
w pewnym punkcie na żółto / czerwono: Poczekaj dwie minuty i uciekaj.
`COMPROBAR.cmd`.

### Co oznacza każdy wynik

- **`OK` Green**: Ten punkt działa.
- **`AVISO` w kolorze żółtym**: opcjonalny moduł nie jest aktywny (na przykład,
sentinel jeśli nie zainstalowałeś węzła). DNS pozostaje chronione.
- **`FAILED` w kolorze czerwonym**: To zła uwaga. Spójrz na Sekcję.
[Jeśli coś zawiedzie](#jeśli-coś-jest-nie-tak).

---

## Krok 6 - Sprawdź kiedy chcesz

1. Otwórz `C:\fortaleza`.
2. Kliknij dwukrotnie **`COMPROBAR.cmd`**.
3. Zaakceptuj ogłoszenie administratora.
4. Na koniec będziesz miał przegląd:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

lub

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

Drugie zdanie nie jest błędem: oznacza, że DNS i Tor działają i że
Tylko opcjonalny moduł.

### Szybkie kontrole ręczne

Otwórz panel na <http://127.0.0.1:3000>.  filtry powinny pojawić się na
Aktywne listy. W **→ DNS** konfiguracja tryb powinien być `parallel` oraz
w górę rzeki należy rozpocząć od `https://`.

Jeśli chcesz zobaczyć blok w akcji, otwórz konsolę i uruchom:

```powershell
nslookup doubleclick.net 127.0.0.1
```

Odpowiedź powinna być `0.0.0.0` lub nieistniejący błąd domeny. Jeśli wrócisz
Publiczne IP, listy muszą być jeszcze załadowane lub AdGuard nie używa
Zgadza się.

---

## Jeśli coś jest nie tak

### "Windows chronił komputer" lub "Windows zablokował tę aplikację"

Naciśnij **Więcej informacji → Uruchom jednak**. Zdarza się, ponieważ
pliki są pobierane z GitHub i nie mają komercyjnych znaków płatności.

### "Nie można załadować pliku... ponieważ wykonanie skryptów jest wyłączone "

Nie uciekaj `.ps1` przez podwójne kliknięcie. Zawsze `INSTALAR.cmd`,
`COMPROBAR.cmd` lub `DESINSTALAR.cmd`: prowadzą politykę
działa bez zmiany konfiguracji systemu.

### Instalator mówi, że zaginęliśmy. `C:\AdGuardHome\AdGuardHome.yaml`

Jeszcze nie skończyłeś. AdGuard HomeAsystentka. Wracaj do
[Etap 2](#krok-2---instalacja-adguard-home-i-tworzenie-użytkownika), utworzyć użytkownika i
Zamknij czarne okno. Następnie powtórzył `INSTALAR.cmd`.

### "port 53 jest zajęty" lub AdGuard nie zaczyna

Windows `SharedAccess` (ICS) rezerwuje port 53. `INSTALAR.cmd`
ale jeśli coś go reaktywuje (aktualizacja, punkt dostępu)
mobilne), ponownie uruchomić `INSTALAR.cmd`. Można to powtórzyć.

### Skończył mi się internet po instalacji

1. Poczekaj 30 sekund: Usługi mogą się rozpocząć.
2. Uruchom `COMPROBAR.cmd` i sprawdź czy AdGuard Home i Tor są zielone.
3. Jeśli nadal go nie ma, otwórz `C:\fortaleza` i uruchom to polecenie
PowerShell **konsola jako** Kierownik:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

To zwraca DNS do automatycznego i dezaktywuje anty-escape zasad. To jest...
Sieć bezpieczeństwa: Niczego nie kasuj.

### Panel nie otwiera się w `http://127.0.0.1:3000`

Otwórz konsolę PowerShell **jako menedżer** i sprawdź usługę:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Jeśli usługa nie istnieje, uruchom ponownie `INSTALAR.cmd`.

### Sentinel wychodzi na AVISO i panel działa

Najprawdopodobniej hasło zapisane w `config\.env` nie pasuje
Panel. Otwórz `C:\AdGuardHome\config\.env` z blokiem notatki ,
naprawia i utrzymuje linię `ADGUARD_PASSWORD=`. Następnie zresetuj sprzęt do
Że strażnik zaczyna wartownika z odpowiednim hasłem.

### GoodbyeDPI nie jest zainstalowany lub antywirusowe blokuje go

To opcjonalne. Możesz to pominąć: DNS i Tor będą nadal działać. Jeśli
Sprawdź punkt 7 w Red, spodziewany.

### mobilny punkt dostępu systemu Windows już nie działa

To znany wynik wyłączenia `SharedAccess`. Wywrotka USB
To dobrze. Jeśli potrzebujesz mobilnego punktu dostępu, uruchom
`DESINSTALAR.cmd` i ponowne uruchomienie usługi z:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Chcę wrócić.

1. Otwórz `C:\fortaleza`.
2. Kliknij dwukrotnie **`DESINSTALAR.cmd`**.
3. Zaakceptuj zawiadomienie administratora i potwierdź.

Cofnij zadania, zasady firewalla, DNS i polityki
przeglądarki. **Nie zamrażać** AdGuard Home Tor ni GoodbyeDPI i zachować
dane i zapisy. Jeśli chcesz je również usunąć, uruchom od PowerShell **jako menedżer**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Czy to ma wpływ na moją nawigację przez Tor?

Nie. Tor jest używany dla DNS i AdGuard do pobierania list
z blokady. Twoja przeglądarka nadal łączy się bezpośrednio ze stronami internetowymi. Do
Przeglądając Tor potrzebujesz Tor Browser, to kolejny program.

### Dlaczego pierwsza strona trwa dłużej?

Każde biuro, które nie jest cache krzyżuje trzy skoki Tor (między 200 i 800)
). Następnie pamięć podręczna AdGuard odpowiedziała 0 więcej dla domen
często.

### Czy mogę korzystać z telefonu komórkowego lub Smart TV z taką ochroną?

Tak, ale ten przewodnik ustawia tylko sprzęt, który został ustawiony. Dla całej sieci
Należy otworzyć DNS w lokalnym IP i zmienić DHCP routera. To krok.
zaawansowany i pozostaje poza tym przewodnikiem.

### Co jest? `config\.env` I dlaczego nie mam się nim dzielić?

To jest plik, w którym zapisujesz hasło z panelu.
Klucz Gemini. Każdy, kto to przeczyta, może kontrolować twoje DNS. Instalator
Wyciągnij pozwolenia ogólne, ale nie wystawiaj ich GitHub 'owi na czacie.

### W jaki sposób wprowadza się IA?

W nowej instalacji, łatwy instalator wykorzystuje `AI_MODE=off`: sentinel
stosuj tylko lokalne zasady i **nie wysyła żadnej domeny do** Internet. Zgadza się.
Miałeś `config\.env`Twój sposób pozostaje. Jeśli masz analizę IA, edytuj
`C:\AdGuardHome\config\.env` i wybierz `aggregate` (tylko jeden hasz soli wychodzi) lub
`full` (pełna domena tylko do oczyszczania). Następnie zresetuj sprzęt:
Strażnik uruchamia wartownik tylko przez uruchomienie systemu Windows.

### Czy mogę zaktualizować repozytorium bez utraty konfiguracji?

Tak. Pobierz nowy ZIP, odkupić go do innego folderu i kopiować tylko
Pliki repozytorium, które chcesz zaktualizować (`scripts`, `launchers`,
`docs`). Nie kopiuj `C:\AdGuardHome\AdGuardHome.yaml` lub
`C:\AdGuardHome\config\.env`: To twoje informacje i referencje. Później
Reformy `INSTALAR.cmd` ponownie zachowuje to, co już istnieje.

---

## Pliki tworzące instalatora

| Droga | Co to? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Konfiguracja pancerna AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Funkcje panelu i tryb Sentinel. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Backup poprzednią konfigurację. |
| `C:\AdGuardHome\watchdog.heartbeat` | Znak życia strażnika. |
| `C:\AdGuardHome\failsafe.log` | DNS Security Network Record. |
| `C:\AdGuardHome\logs\` | Dane strażnika i przynęty. |

Nie usuwaj `config\.env` i `AdGuardHome.yaml`, jeśli chcesz zachować
instalacja.

---

## Opcjonalna peleryna: Snort 2.9.x id w systemie Windows 11

Jeśli chcesz również pasywnego monitorowania sieci (skanowanie Nmap, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) z alarmami `ntfy` Tor:

1. Zainstaluj **Npcap** (z *Loopback Support*) i **Snort 2.9.x Win64** w `C:\Snort`.
2. Jest administratorem:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Sprawdź wszystko dwukrotnie **`COMPROBAR_SNORT.cmd`**. Aby usunąć tylko Snort bez dotykania AdGuard / Tor / GoodbyeDPIBiegnij! `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.pl.md)).
