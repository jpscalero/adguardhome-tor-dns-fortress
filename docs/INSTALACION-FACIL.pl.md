# Łatwa instalacja (dla początkujących)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Ten poradnik jest przeznaczony dla osób, które **nigdy nie korzystały z GitHuba, PowerShella ani Tora**.
Nie musisz umieć programować: wystarczy pobrać, rozpakować i kliknąć dwukrotnie.

> Zawsze pobieraj pliki z tego oficjalnego repozytorium lub z oficjalnych
> stron AdGuard, Tor i GoodbyeDPI wymienionych poniżej. Nie używaj kopii z nieoficjalnych źródeł.

> Jeśli umiesz już administrować systemem Windows, skorzystaj z sekcji technicznej w pliku
> [README](../README.pl.md). Ten poradnik robi dokładnie to samo, ale wyjaśnia każde kliknięcie.

> **Windows Home, Pro, Education lub Enterprise:** nie musisz niczego wybierać.
> Instalator wykrywa Twoją edycję i stosuje odpowiedni profil.
> Home pozostaje przy podstawowych funkcjach, a Enterprise dodaje więcej sprawdzeń, jednak
> rdzeń DNS/Tor jest taki sam. Działa tak samo przez **Wi-Fi i kabel Ethernet**.
> Szczegóły znajdziesz w [EDICIONES-WINDOWS.pl.md](EDICIONES-WINDOWS.pl.md).

---

## Co zainstalujesz

| Program | Do czego służy | Obowiązkowy? |
|---|---|---|
| **AdGuard Home** | Filtruje reklamy, złośliwe oprogramowanie i telemetrię na całym komputerze. To centrum twierdzy. | Tak |
| **Tor** | Sprawia, że zapytania DNS przechodzą przez trzy zaszyfrowane serwery, dzięki czemu dostawca internetu (ISP) nie widzi, o jakie domeny pytasz. | Tak |
| **GoodbyeDPI** | Pomaga zapobiegać blokowaniu stron przez dostawcę internetu za pomocą inspekcji ruchu (DPI). | Zalecany |
| **Przenośny Node.js** | Zasila strażnika wykrywającego podejrzane domeny oraz generator ruchu-wabika. | Zalecany |

**Ważne:** ta twierdza chroni **zapytania DNS** („książkę adresową” internetu), a nie cały Twój ruch w sieci. Twój zwykły ruch WWW i wideo nie przechodzi przez Tora. Zyskujesz to, że dostawca internetu nie widzi, jakie domeny rozwiązujesz, a reklamy i złośliwe oprogramowanie są blokowane jeszcze przed nawiązaniem połączenia.

---

## Zanim zaczniesz

Potrzebujesz:

- Komputera z systemem **Windows 10 lub 11, 64-bitowym**.
- Konta Windows z uprawnieniami **administratora**.
- **Połączenia z internetem** (do pobrania programów).
- Od **20 do 40 minut** czasu.
- Hasła użytkownika Windows na wypadek, gdyby system poprosił o nie przy podnoszeniu uprawnień.

Nie instaluj tego na komputerze służbowym zarządzanym przez firmę: zasady korporacyjne mogą blokować zmianę DNS. Rozwiązanie nie jest też kompatybilne z **hotspotem mobilnym** systemu Windows (instalator wyłącza usługę `SharedAccess`, która nim zarządza). Tethering przez USB działa normalnie.

---

## Podsumowanie w 6 krokach

1. Pobierz to repozytorium i rozpakuj je do `C:\fortaleza`.
2. Zainstaluj AdGuard Home i utwórz użytkownika w kreatorze.
3. Rozpakuj Tora do `C:\Tor`.
4. Rozpakuj GoodbyeDPI do `C:\GoodbyeDPI` (zalecane).
5. Kliknij dwukrotnie `INSTALAR.cmd` i poczekaj.
6. Sprawdź za pomocą `COMPROBAR.cmd`, czy wszystko świeci się na zielono.

---

## Krok 1 — Pobierz repozytorium (bez instalowania gita)

1. Otwórz w przeglądarce ten adres:
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Kliknij zielony przycisk **`Code`** i wybierz **`Download ZIP`**.
3. Otwórz folder **Pobrane**. Zobaczysz tam plik o nazwie
   `adguardhome-tor-dns-fortress-main.zip`.
4. Kliknij go prawym przyciskiem myszy i wybierz **Wyodrębnij wszystkie…**. W systemie Windows 11 ta opcja może znajdować się w menu **Pokaż więcej opcji**.
5. W oknie, które się pojawi, usuń wyświetloną ścieżkę i wpisz dokładnie:

   ```text
   C:\fortaleza
   ```

6. Kliknij **Wyodrębnij**.
7. Otwórz `C:\fortaleza` i sprawdź, czy w środku znajdują się pliki `INSTALAR.cmd`, `COMPROBAR.cmd` oraz folder `scripts`.

> Jeśli wewnątrz `C:\fortaleza` zobaczysz kolejny folder o nazwie
> `adguardhome-tor-dns-fortress-main`, wejdź do niego i przenieś **całą jego zawartość**
> o jeden poziom wyżej, tak aby istniał plik `C:\fortaleza\INSTALAR.cmd`. Instalator wymaga
> dokładnie takiej ścieżki.

Do wykonania tego kroku nie potrzebujesz konta GitHub ani instalowania czegokolwiek innego.

---

## Krok 2 — Zainstaluj AdGuard Home i utwórz użytkownika

AdGuard Home to program filtrujący DNS. Instalujemy go jako pierwszy, ponieważ jego
kreator tworzy hasło do panelu; instalator twierdzy użyje go ponownie.

> Jeśli wolisz nie pobierać go ręcznie, `INSTALAR.cmd` może również pobrać lub
> zaktualizować `AdGuardHome.exe` (`v1.0.0`, zweryfikowany sumą SHA-256) automatycznie do
> `C:\AdGuardHome` i poprosić o uruchomienie kreatora.

1. Otwórz <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. W sekcji **Assets** pobierz plik
   **`AdGuardHome_windows_amd64.zip`** (wersja 64-bitowa).
3. Otwórz folder Pobrane, kliknij plik ZIP prawym przyciskiem myszy i wybierz **Wyodrębnij wszystkie…**.
4. Jako miejsce docelowe wpisz:

   ```text
   C:\AdGuardHome
   ```

5. Kliknij **Wyodrębnij**. Sprawdź, czy istnieje plik `C:\AdGuardHome\AdGuardHome.exe`.
6. **Kliknij prawym przyciskiem myszy** `AdGuardHome.exe` i wybierz
   **Uruchom jako administrator**.
7. Jeśli pojawi się niebieskie ostrzeżenie **„System Windows ochronił ten komputer”**, kliknij
   **Więcej informacji → Uruchom mimo to**. To normalne w przypadku programów pobranych z GitHuba
   bez płatnego podpisu komercyjnego.
8. Otworzy się czarne okno, a po kilku sekundach przeglądarka pod adresem
   `http://127.0.0.1:3000`. Jeśli nie otworzy się sama, wpisz ten adres w przeglądarce.
9. Przejdź przez kreator:
   - Utwórz **użytkownika** (na przykład `admin`).
   - Utwórz **hasło** i **zapisz je**. Będzie potrzebne jeszcze dwa razy.
   - Pozostaw opcje domyślne.
   - Jeśli kreator zapyta o port DNS i poinformuje, że port 53 jest zajęty, wybierz **5353** i
     kontynuuj. Instalator naprawi to później.
10. Po zakończeniu zobaczysz panel AdGuard Home. **Zamknij czarne okno**
    (okno programu, nie przeglądarki) skrótem `Ctrl+C` lub przyciskiem `X`. Jeśli system zapyta,
    czy zakończyć zadanie wsadowe, potwierdź.
11. Sprawdź, czy utworzono plik `C:\AdGuardHome\AdGuardHome.yaml`. Jeśli
    nie istnieje, powtórz kreator.

> **Nie instaluj jeszcze AdGuard Home jako usługi.** `INSTALAR.cmd` zajmie się tym
> na końcu, gdy konfiguracja będzie gotowa.

---

## Krok 3 — Rozpakuj Tora do `C:\Tor`

1. Otwórz <https://www.torproject.org/download/tor/>.
2. W sekcji **Expert Bundle** pobierz wersję dla **Windows**. Nie
   pobieraj Tor Browser: do tego poradnika potrzebujesz pakietu *Expert Bundle*, który
   zawiera `tor.exe`.
3. Rozpakuj plik ZIP.
4. Utwórz folder `C:\Tor` i przenieś tam zawartość, tak aby istniał dokładnie ten plik:

   ```text
   C:\Tor\tor.exe
   ```

   Jeśli plik ZIP utworzy podfolder o długiej nazwie, wejdź do niego i przenieś
   **wszystko** do `C:\Tor`.

Nie musisz uruchamiać `tor.exe` ręcznie: instalator zarejestruje go jako usługę i uruchomi.

---

## Krok 4 — GoodbyeDPI (zalecane, nieobowiązkowe)

GoodbyeDPI zapobiega blokowaniu stron przez niektórych operatorów za pomocą DPI. Jeśli Twoje połączenie
działa poprawnie i nie doświadczasz cenzury, możesz pominąć ten krok; DNS i Tor
będą działać tak samo, ale końcowe sprawdzenie pokaże `FAILED` w punkcie 7. Jest to
oczekiwane i nie wpływa na prywatność DNS.

1. Otwórz <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Pobierz plik `.zip` wydania (nie kod źródłowy).
3. Rozpakuj zawartość do:

   ```text
   C:\GoodbyeDPI
   ```

4. Sprawdź, czy w środku znajdują się `goodbyedpi.exe` oraz plik o nazwie `service_install....cmd`.
5. Niektóre programy antywirusowe oznaczają GoodbyeDPI lub jego sterownik `WinDivert` jako
   podejrzany. Jest to znany fałszywy alarm wynikający ze stosowanej techniki. Jeśli
   Twój antywirus go blokuje, możesz pominąć ten krok.
6. Jeśli grasz w gry z systemem anti-cheat (Valorant/Vanguard, Easy Anti-Cheat,
   BattlEye), GoodbyeDPI może powodować zakłócenia. W takim przypadku pomiń go: DNS i Tor nadal
   będą Cię chronić.

---

## Krok 5 — Uruchom instalator

1. Otwórz `C:\fortaleza`.
2. **Kliknij dwukrotnie** **`INSTALAR.cmd`**.
3. Jeśli Windows wyświetli komunikat **„System Windows ochronił ten komputer”**, kliknij
   **Więcej informacji → Uruchom mimo to**. Następnie pojawi się okno **Kontroli konta użytkownika**:
   kliknij **Tak**. Jeśli ostrzeżenie się nie pojawi, kliknij prawym przyciskiem myszy
   `INSTALAR.cmd` i wybierz **Uruchom jako administrator**.
4. Otworzy się niebieskie okno. Zobaczysz coś podobnego do:

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. Wpisz **to samo hasło, które utworzyłeś w kreatorze AdGuard Home** i naciśnij
   `Enter`. Instalator poprosi o nie dwa razy, aby uniknąć literówek. Podczas pisania na ekranie
   nic się nie wyświetla: to normalne, w ten sposób chronione są hasła. Jeśli plik `config\.env`
   już istniał, nie zapyta ponownie.
6. Resztę instalator wykona sam:
   - pobierze lub zaktualizuje AdGuard Home (`v1.0.0`, zweryfikowany sumą SHA-256), jeśli go brakuje lub jest nieaktualny;
   - skopiuje Twojego użytkownika do utwardzonej konfiguracji;
   - utworzy `config\.env` z Twoimi danymi uwierzytelniającymi;
   - pobierze przenośnego Node'a, jeśli go brakuje;
   - zneutralizuje przejmowanie portu 53;
   - ustawi DNS komputera na `127.0.0.1`;
   - utworzy reguły zapory chroniące przed wyciekami;
   - zarejestruje watchdoga, mechanizm awaryjny (failsafe), analizator i zweryfikowaną rotację (opt-in);
   - zapewni `ControlPort 9051` w Torze na potrzeby diagnostyki mostków;
   - dopisze brakujące klucze opt-in z wersji 2.1.0 do `config\.env` bez naruszania Twoich danych uwierzytelniających;
   - zainstaluje i uruchomi usługi AdGuard Home oraz Tor;
   - przeprowadzi końcowe sprawdzenie (28 punktów).

7. Po zakończeniu panel AdGuard Home otworzy się w przeglądarce. Zaloguj się za pomocą
   utworzonej nazwy użytkownika i hasła.

Za pierwszym razem może to potrwać kilka minut, ponieważ AdGuard pobiera listy blokowania
przez Tora. To normalne, że końcowe sprawdzenie zajmuje chwilę lub że niektóre pozycje są żółte/czerwone:
odczekaj dwie minuty i uruchom `COMPROBAR.cmd`.

### Co oznacza każdy wynik

- **`OK` na zielono**: ten element działa.
- **`WARNING` na żółto**: moduł opcjonalny nie jest aktywny (na przykład strażnik,
  jeśli nie zainstalowano Node'a). DNS jest nadal chroniony.
- **`FAILED` na czerwono**: ten element nie działa. Zobacz sekcję
  [Jeśli coś pójdzie nie tak](#jeśli-coś-pójdzie-nie-tak).

---

## Krok 6 — Sprawdzaj, kiedy tylko chcesz

1. Otwórz `C:\fortaleza`.
2. Kliknij dwukrotnie **`COMPROBAR.cmd`**.
3. Zaakceptuj ostrzeżenie administratora.
4. Na końcu zobaczysz podsumowanie:

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   lub

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

Drugi komunikat nie jest błędem: oznacza, że DNS i Tor działają, a brakuje jedynie
modułu opcjonalnego.

### Szybkie sprawdzenia ręczne

Otwórz panel pod adresem <http://127.0.0.1:3000>. W sekcji **Filtry** powinny pojawić się
aktywne listy. W sekcji **Ustawienia → DNS** tryb powinien być ustawiony na `parallel`, a serwery
nadrzędne (upstreams) powinny zaczynać się od `https://`.

Jeśli chcesz zobaczyć blokowanie w akcji, otwórz konsolę i uruchom:

```powershell
nslookup doubleclick.net 127.0.0.1
```

Odpowiedzią powinno być `0.0.0.0` lub błąd nieistniejącej domeny. Jeśli zwracany jest publiczny
adres IP, listy nie zostały jeszcze wczytane albo AdGuard nie używa właściwej konfiguracji.

---

## Jeśli coś pójdzie nie tak

### „System Windows ochronił ten komputer” lub „System Windows zablokował tę aplikację”

Kliknij **Więcej informacji → Uruchom mimo to**. Dzieje się tak, ponieważ pliki są pobierane
z GitHuba i nie mają płatnego podpisu komercyjnego.

### „Nie można załadować pliku … ponieważ uruchamianie skryptów jest wyłączone”

Nie uruchamiaj plików `.ps1` przez dwukrotne kliknięcie. Zawsze używaj `INSTALAR.cmd`,
`COMPROBAR.cmd` lub `DESINSTALAR.cmd`: zarządzają one zasadami wykonywania bez
zmiany konfiguracji systemu.

### Instalator informuje, że brakuje pliku `C:\AdGuardHome\AdGuardHome.yaml`

Nie ukończyłeś jeszcze kreatora AdGuard Home. Wróć do
[Kroku 2](#krok-2-zainstaluj-adguard-home-i-utwórz-użytkownika), utwórz użytkownika i
zamknij czarne okno. Następnie uruchom ponownie `INSTALAR.cmd`.

### „Port 53 is in use” (Port 53 jest używany) lub AdGuard nie uruchamia się

Usługa Windows `SharedAccess` (ICS) rezerwuje port 53. `INSTALAR.cmd` ją wyłącza, ale jeśli
coś ją ponownie włączy (aktualizacja, hotspot mobilny), uruchom `INSTALAR.cmd` jeszcze raz.
Powtórzenie tego jest całkowicie bezpieczne.

### Po instalacji nie mam dostępu do internetu

1. Odczekaj 30 sekund: usługi mogą być jeszcze w trakcie uruchamiania.
2. Uruchom `COMPROBAR.cmd` i sprawdź, czy AdGuard Home i Tor świecą się na zielono.
3. Jeśli nadal nie działa, otwórz `C:\fortaleza` i uruchom to polecenie w konsoli
   PowerShell **jako administrator**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   Przywraca ono automatyczny DNS i wyłącza reguły przeciw wyciekom. To sieć
   bezpieczeństwa: niczego nie usuwa.

### Panel nie otwiera się pod adresem `http://127.0.0.1:3000`

Otwórz konsolę PowerShell **jako administrator** i sprawdź usługę:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Jeśli usługa nie istnieje, uruchom ponownie `INSTALAR.cmd`.

### Strażnik pokazuje WARNING, a panel działa

Najprawdopodobniej hasło zapisane w `config\.env` nie pasuje do hasła panelu. Otwórz
`C:\AdGuardHome\config\.env` w **Notatniku**, popraw linię
`ADGUARD_PASSWORD=` i zapisz plik. Następnie uruchom ponownie komputer, aby watchdog uruchomił
strażnika z prawidłowym hasłem.

### GoodbyeDPI nie instaluje się lub antywirus go blokuje

Jest opcjonalny. Możesz go pominąć: DNS i Tor będą nadal działać. Jeśli sprawdzenie oznacza
punkt 7 na czerwono, jest to oczekiwane.

### Hotspot mobilny systemu Windows przestał działać

Jest to znana konsekwencja wyłączenia usługi `SharedAccess`. Tethering przez USB działa. Jeśli
potrzebujesz hotspotu mobilnego, uruchom `DESINSTALAR.cmd` i włącz usługę ponownie za pomocą:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Chcę wrócić do poprzedniego stanu

1. Otwórz `C:\fortaleza`.
2. Kliknij dwukrotnie **`DESINSTALAR.cmd`**.
3. Zaakceptuj ostrzeżenie administratora i potwierdź.

Skrypt cofa zadania, reguły zapory, DNS oraz zasady przeglądarek. **Nie odinstalowuje**
AdGuard Home, Tora ani GoodbyeDPI i zachowuje Twoje dane oraz logi.
Jeśli chcesz usunąć również je, uruchom w PowerShellu **jako administrator**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## Często zadawane pytania

### Czy przez to cały mój ruch w sieci przechodzi przez Tora?

Nie. Tor służy do zapytań DNS oraz do pobierania list blokowania przez AdGuard. Twoja
przeglądarka nadal łączy się bezpośrednio ze stronami internetowymi. Aby przeglądać sieć przez Tora, potrzebujesz
Tor Browser, który jest osobnym programem.

### Dlaczego pierwsza strona ładuje się nieco dłużej?

Każde zapytanie, którego nie ma w pamięci podręcznej, przechodzi przez trzy węzły Tora (od 200 do 800 ms).
Później pamięć podręczna AdGuarda odpowiada w 0 ms dla często odwiedzanych domen.

### Czy mogę korzystać z tej ochrony na telefonie lub smart TV?

Tak, ale ten poradnik konfiguruje wyłącznie komputer, na którym został zainstalowany. Aby objąć ochroną
całą sieć, trzeba udostępnić DNS na lokalnym adresie IP i zmienić DHCP w routerze;
jest to krok zaawansowany i wykracza poza ten poradnik.

### Czym jest `config\.env` i dlaczego nie wolno go udostępniać?

To plik, w którym przechowywane jest hasło do panelu oraz, jeśli go skonfigurujesz, klucz
Gemini. Każdy, kto go przeczyta, może przejąć kontrolę nad Twoim DNS. Instalator usuwa
ogólne uprawnienia, ale nie przesyłaj go na GitHuba ani nie wklejaj na czacie.

### Jaki tryb AI jest instalowany?

Podczas nowej instalacji łatwy instalator ustawia `AI_MODE=off`: strażnik stosuje tylko
lokalne reguły i **nie wysyła żadnej domeny do internetu**. Jeśli miałeś już plik
`config\.env`, Twój tryb jest zachowywany. Jeśli chcesz korzystać z analizy AI, edytuj
`C:\AdGuardHome\config\.env` i wybierz `aggregate` (wysyłany jest tylko skrót z solą) lub
`full` (wysyłana jest pełna domena, wyłącznie do debugowania). Następnie uruchom ponownie komputer:
watchdog sam uruchamia strażnika przy starcie systemu Windows.

### Czy mogę zaktualizować repozytorium bez utraty konfiguracji?

Tak. Pobierz nowy plik ZIP, rozpakuj go do innego folderu i skopiuj tylko te pliki
repozytorium, które chcesz zaktualizować (`scripts`, `launchers`, `docs`). Nie nadpisuj
plików `C:\AdGuardHome\AdGuardHome.yaml` ani `C:\AdGuardHome\config\.env`: tam znajdują się
Twoje dane i dane logowania. Następnie uruchom ponownie `INSTALAR.cmd`; zachowa on to, co już istnieje.

---

## Pliki tworzone przez instalator

| Ścieżka | Co to jest |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Utwardzona konfiguracja AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Dane logowania do panelu i tryb strażnika. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Kopia zapasowa poprzedniej konfiguracji. |
| `C:\AdGuardHome\watchdog.heartbeat` | Sygnał życia watchdoga. |
| `C:\AdGuardHome\failsafe.log` | Dziennik sieci bezpieczeństwa DNS. |
| `C:\AdGuardHome\logs\` | Dzienniki strażnika i ruchu-wabika. |

Nie usuwaj plików `config\.env` ani `AdGuardHome.yaml`, jeśli chcesz zachować
instalację.

---

## Warstwa opcjonalna: Snort 2.9.x IDS w systemie Windows 11

Jeśli chcesz również mieć pasywne wykrywanie włamań sieciowych (skany Nmap, SSH, RDP, wycieki DNS/DoT, WPAD, mDNS/LLMNR) z powiadomieniami `ntfy` kierowanymi przez Tora:

1. Zainstaluj **Npcap** (z opcją *Loopback Support*) oraz **Snort 2.9.x Win64** w folderze `C:\Snort`.
2. Uruchom jako administrator:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Zweryfikuj całość jednym kliknięciem za pomocą **`COMPROBAR_SNORT.cmd`**. Aby usunąć tylko Snorta bez naruszania AdGuard/Tor/GoodbyeDPI, uruchom `revert_snort.ps1` (zobacz [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.pl.md)).

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
