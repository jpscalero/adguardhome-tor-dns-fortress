# Zgodność według edycji systemu Windows i połączenia Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Ten dokument wyjaśnia, które moduły fortecy są włączane w systemach **Windows Home,
Pro, Education i Enterprise**, co jest pomijane w każdej z tych edycji oraz czy
wszystko działa, gdy komputer jest podłączony **kablem Ethernet** zamiast przez
Wi-Fi.

> **Podsumowanie:** rdzeń DNS/Tor/zapora sieciowa/failsafe/watchdog jest identyczny w każdej
> edycji. Zmienia się wyłącznie natywne wzmacnianie zabezpieczeń systemu Windows (hardening), które można dodać powyżej.
> Home pozostaje na profilu podstawowym; Pro, Education i Enterprise dodają moduły
> audytu oraz sprawdzeń, nigdy automatycznego blokowania aplikacji.

---

## 1. Jak wykrywana jest edycja

Instalator odczytuje rzeczywistą edycję z rejestru systemu Windows i wyznacza
profil:

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Wykrywanie wykorzystuje:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` oraz `UBR`
- `[Environment]::Is64BitOperatingSystem`

Rozpoznawane edycje:

| Edycja systemu Windows | Typowy EditionID | Profil | Poziom (Tier) |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, itp. | Enterprise | 4 (nieobsługiwany oficjalnie) |
| Nieznana edycja | — | Home (minimum) | 1 |

`Windows 10` i `Windows 11` są rozróżniane po numerze kompilacji (`22000` lub wyższy oznacza
Windows 11). Wersja (`22H2`, `23H2`, `24H2`, `26H2`...) jest wyświetlana, ale nie
zmienia profilu: decydujące znaczenie ma edycja oraz rzeczywiste możliwości
systemu.

### Wymuszanie profilu

Do testów lub kontrolowanej instalacji można zażądać konkretnego profilu:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Wymuszenie **nie tworzy nieistniejących funkcji**: jeśli na Windows Home wymuszono
Enterprise, moduły nieobsługiwane przez Home nadal zostaną pominięte. Wymuszony
profil decyduje jedynie o tym, które z dostępnych modułów zostaną uruchomione.

Ponadto żądany profil **nigdy nie przekracza rzeczywistej edycji**: efektywny
`Tier` jest przycinany do wykrytego poziomu, a profil wyświetla się jako
`Enterprise (forced, limited to Advanced)`. W ten sposób każda maszyna blokuje
profile, które do niej nie należą, nawet jeśli przełącznik zostanie podany ręcznie:

| Rzeczywista edycja | Profile, które może uruchomić | Profile podlegające przycięciu |
|---|---|---|
| Home | Home (Basic) | Pro, Education i Enterprise |
| Pro | Home i Pro (do Advanced) | Education i Enterprise |
| Education | Home, Pro i Education (do Education) | Enterprise |
| Enterprise | Wszystkie (do Enterprise) | — |

Aby sprawdzić to bez wprowadzania żadnych zmian:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Na maszynie z Home, Pro lub Education wynik wyświetli
`EnterpriseReport: Not available on this Windows edition` oraz przycięty `Tier` w
nagłówku profilu.

---

## 2. Macierz modułów

Legenda: ✅ zastosowano lub sprawdzono; — pominięto.

| Moduł | Home | Pro | Education | Enterprise | Co robi |
|---|:---:|:---:|:---:|:---:|---|
| **Rdzeń DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, filtry, pamięć podręczna, zapora przeciw wyciekom, failsafe, watchdog, DoH w przeglądarce oraz ACL dla `.env`. |
| **Logowanie zapory sieciowej** | — | ✅ | ✅ | ✅ | Włącza rejestrowanie zablokowanych pakietów na profilach Domain/Private/Public. |
| **Logowanie klienta DNS** | — | ✅ | ✅ | ✅ | Włącza kanał `Microsoft-Windows-DNS-Client/Operational` na potrzeby diagnostyki. |
| **Defender w trybie audytu** | — | ✅ | ✅ | ✅ | Reguły ASR, Network Protection oraz Controlled Folder Access w trybie **audytu**, bez blokowania aplikacji. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Sprawdza obecność aktywnych polityk `.cip`; nie modyfikuje ich. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Sprawdza stan szyfrowania; nie włącza funkcji BitLocker ani nie generuje kluczy. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Sprawdza, czy funkcje są dostępne; nie instaluje ich. |
| **AppLocker** | — | — | ✅ | ✅ | Sprawdza usługę oraz polityki; nie blokuje aplikacji. |
| **Credential Guard** | — | — | ✅ | ✅ | Sprawdza VBS/Credential Guard; nie zmienia konfiguracji rozruchu. |
| **Application Guard** | — | — | ✅ | ✅ | Sprawdza, czy funkcja jest zainstalowana; nie włącza jej. |
| **Raport Enterprise** | — | — | — | ✅ | Generuje plik `edition-hardening.report.json` ze wszystkimi stanami i wynikami audytu. |

### Dlaczego Home nie zawiera modułów z Pro

Nie jest to sztuczne ograniczenie: Windows Home nie zawiera lokalnego edytora zasad
grupy (`gpedit.msc`), funkcji AppLocker, Credential Guard, pełnego BitLockera, Hyper-V
ani Windows Sandbox. Nie obsługuje również reguł ASR Defendera w takim samym
zakresie jak Pro/Enterprise. Rdzeń fortecy nie zależy od żadnej z tych funkcji, więc Home
działa bez zarzutu z profilem podstawowym.

### Dlaczego Pro nie zawiera AppLockera ani Credential Guard

Microsoft rezerwuje AppLocker oraz Credential Guard dla edycji **Education i
Enterprise**. Edycja Pro posiada App Control/WDAC, BitLocker, Hyper-V, Sandbox oraz reguły
ASR/NP/CFA w trybie audytu; dlatego jej profil to „Advanced”, a nie
„Enterprise”.

Controlled Folder Access istnieje również w wersji Home, ale moduł audytu jest włączany od
Pro wzwyż, aby nie zmieniać podstawowego profilu edycji Home. W żadnej edycji nie jest
włączany w trybie blokowania.

### Co jest faktycznie stosowane

- **Logowanie zapory sieciowej**: zmienia `LogBlocked` oraz maksymalny rozmiar dziennika. Poprzednia
  wartość jest zapisywana na potrzeby `-Undo`.
- **Logowanie klienta DNS**: włącza kanał zdarzeń. Informacja, czy był aktywny, jest zapisywana
  na potrzeby `-Undo`.
- **Defender w trybie audytu**: jeśli Defender jest aktywny, dodaje reguły ASR w `AuditMode`,
  włącza Network Protection w trybie audytu (`2`) oraz Controlled Folder Access w
  trybie audytu (`2`). **Nie** ustawia niczego w trybie blokowania.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox oraz
  Application Guard**: tylko do odczytu. Ich stan jest raportowany, bez wprowadzania zmian.
- **Raport Enterprise**: plik JSON z profilem, zastosowanymi modułami, pominiętymi modułami,
  odczytami oraz ostrzeżeniami.

---

## 3. Co zmienia się w każdej edycji

### Windows Home — profil Basic

- Pełny rdzeń: lokalny DNS, Tor, DoH, `.onion`, filtry, zapora sieciowa, failsafe, watchdog,
  DoH w przeglądarce oraz ACL dla poświadczeń.
- Brak modułów audytu systemu Windows.
- Jest to zalecany profil dla komputerów domowych: mniejsza powierzchnia zmian przy tych samych
  gwarancjach DNS.

### Windows Pro — profil Advanced

- Wszystko z wersji Home.
- Logowanie zapory sieciowej i klienta DNS w celu diagnozowania blokad.
- Audyt Defendera (ASR/NP/CFA) bez blokowania.
- Sprawdzenia App Control/WDAC, BitLocker oraz Hyper-V/Sandbox.

### Windows Education — profil Education

- Wszystko z wersji Pro.
- Sprawdzenia AppLocker, Credential Guard i Application Guard.
- Przydatne na komputerach edukacyjnych, które mają już wdrożone polityki aplikacji.

### Windows Enterprise — profil Enterprise

- Wszystko z wersji Education.
- Skonsolidowany raport `edition-hardening.report.json`.
- Pokazuje stan zaawansowanego audytu oraz każdej funkcji.
- Nie włącza automatycznie AppLocker/WDAC/Credential Guard: w firmie takie
  polityki muszą zostać wdrożone przez Intune/GPO i najpierw przetestowane.

### Edycje specjalne

- **Pro for Workstations**: te same możliwości dla fortecy co edycja Pro.
- **Pro Education**: traktowana jak Pro; AppLocker/Credential Guard nie są gwarantowane.
- **Enterprise LTSC / IoT Enterprise**: profil Enterprise; niektóre opcjonalne funkcje
  (Application Guard, Store) mogą nie być zainstalowane. Raport odnotowuje to jako
  `not found`.
- **Windows Server**: wykrywany jako Enterprise, ale projekt jest przeznaczony dla
  stacjonarnych systemów Windows 10/11. GoodbyeDPI oraz moduły desktopowe nie są gwarantowane.

---

## 4. Jak się go stosuje i cofa

Instalator automatycznie wywołuje:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Aby zobaczyć, co zostałoby wykonane bez wprowadzania jakichkolwiek zmian:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Jeśli wolisz zainstalować wyłącznie rdzeń i nie ruszać natywnego wzmacniania zabezpieczeń, użyj
`install_fortress.ps1 -SkipEditionHardening`. Prosty instalator domyślnie tego nie robi:
w Home nie ma dodatkowych modułów, a w Pro/Enterprise są one
stosowane w trybie audytu.

Aby cofnąć zmiany w zaporze sieciowej, kliencie DNS i Defenderze:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Pierwotny stan jest zapisywany w:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Raport czytelny maszynowo jest zapisywany w:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` również uruchamia `-Undo` automatycznie. Jeśli jakiejkolwiek zmiany nie uda się
cofnąć, zachowuje plik stanu w celu ponowienia próby i wyświetla ostrzeżenie.

---

## 5. Czy wszystko działa przez Ethernet?

**Tak.** Rdzeń fortecy działa tak samo przez kabel Ethernet, jak przez Wi-Fi. Żadna
funkcja nie zależy od karty bezprzewodowej:

| Komponent | Zależność od Ethernetu |
|---|---|
| AdGuard Home | Nasłuchuje na `127.0.0.1:53` oraz `::1:53`; nie zależy od interfejsu fizycznego. |
| Tor SOCKS5 | Nasłuchuje na `127.0.0.1:9050`; ruch wychodzi przez aktywne połączenie, zarówno Ethernet, jak i Wi-Fi. |
| Tor DNSPort | Nasłuchuje na `127.0.0.1:5350`; rozwiązuje `.onion` niezależnie od interfejsu. |
| Zapora przeciw wyciekom | Blokuje wychodzące porty 53/UDP, 53/TCP, 853/TCP i 5353/UDP; dotyczy każdego interfejsu. |
| Failsafe | Konfiguruje aktywne karty fizyczne, w tym Ethernet. |
| Watchdog | Uwzględnia `Ethernet` w synchronizacji lokalnego IP, jeśli usługa LAN jest włączona. |
| GoodbyeDPI | Działa na poziomie WinDivert; nie rozróżnia Ethernetu od Wi-Fi. |
| DoH w przeglądarce | To polityka przeglądarki; nie zależy od sieci. |

### Jak instalator konfiguruje Ethernet

1. Wylicza karty za pomocą `Get-NetAdapter`, których stan to `Up`.
2. Wyklucza te, które wyglądają na wirtualne / Hyper-V.
3. Ustawia `127.0.0.1` jako serwer DNS IPv4 na każdej aktywnej karcie fizycznej.
4. Czyści pamięć podręczną DNS.
5. Failsafe sprawdza ustawienia co dwie minuty i przywraca `127.0.0.1`, jeśli DHCP lub VPN
   je zmienił.

Sprawdzenie ręczne:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Jeśli karta Ethernet pojawia się z adresem `127.0.0.1`, ruch DNS przechodzi przez
fortecę.

### Przypadki szczególne, o których warto wiedzieć

1. **Aktywna jest tylko karta wirtualna** (Hyper-V, VPN, Docker, WSL): instalator
   wyklucza karty wirtualne. Jeśli żadna karta fizyczna nie ma stanu `Up`, DNS nie jest
   konfigurowany automatycznie. Podłącz kabel lub skonfiguruj DNS ręcznie.
2. **Ethernet z portalem uwierzytelniającym (captive portal) lub 802.1X**: DNS może zostać ustawiony na `127.0.0.1`
   przed uwierzytelnieniem. Jeśli portal się nie ładuje, rozłącz się i połącz ponownie;
   failsafe przywróci konfigurację. Możesz także uruchomić `COMPROBAR.cmd`, aby
   sprawdzić stan.
3. **IPv6**: instalator konfiguruje DNS IPv4 (`127.0.0.1`). AdGuard nasłuchuje na
   `::1`, ale Windows nie otrzymuje automatycznie `::1` jako DNS IPv6. W sieci
   **wyłącznie IPv6 (IPv6-only)** musisz dodać go ręcznie:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   W zwykłych sieciach dual-stack działa IPv4, a reguły zapory blokują bezpośredni
   DNS po IPv6, dzięki czemu nie dochodzi do wycieku.
4. **Router przydzielający własny DNS**: instalator zmienia DNS **tego
   komputera**, a nie routera. Inne urządzenia w sieci LAN nadal będą używać DNS routera. Aby
   chronić całą sieć LAN, router musi wskazywać na AdGuard Home; wykracza to poza
   zakres tego repozytorium.
5. **Kilka kart jednocześnie** (Ethernet + Wi-Fi): DNS jest konfigurowany na wszystkich aktywnych
   kartach fizycznych. Nie ma konfliktu: wszystkie wskazują na ten sam lokalny AdGuard.
6. **VPN firmy trzeciej**: failsafe działa na kartach fizycznych; wirtualne karty VPN
   są pomijane. Jeśli VPN zmieni DNS karty fizycznej, a AdGuard
   odpowiada, failsafe przywróci `127.0.0.1`, ponieważ reguły przeciw wyciekom blokują
   zewnętrzny DNS. Jeśli chcesz, aby VPN korzystał z AdGuarda, ustaw w kliencie VPN również DNS na
   `127.0.0.1`.

---

## 6. Szybkie pytania

**Czy wersja Home traci funkcje prywatności?** Nie. Traci natywne moduły wzmacniania systemu Windows,
których Home nie posiada (AppLocker, Credential Guard, BitLocker, Hyper-V itp.), ale
zachowuje cały rdzeń DNS/Tor/zapora sieciowa/failsafe/watchdog.

**Czy Enterprise jest bezpieczniejsze dla fortecy?** Dodaje audyt i widoczność, a nie
większą anonimowość DNS. Anonimowość zależy od sieci Tor oraz konfiguracji AdGuarda,
która jest taka sama w każdej edycji.

**Czy AppLocker jest włączony w Enterprise?** Nie automatycznie. Sprawdzany jest wyłącznie jego
stan. Włączenie AppLockera bez przetestowanej polityki może uniemożliwić uruchamianie programów.

**Czy mogę używać Ethernetu i Wi-Fi jednocześnie?** Tak. Obie aktywne karty fizyczne
wskazują na `127.0.0.1`; lokalny ruch DNS zawsze trafia do AdGuarda.

**Czy watchdog zmienia adres IP w `bind_hosts` przy zmianie sieci?** Tylko wtedy, gdy
dodano adres IP sieci LAN do `bind_hosts` w pliku `AdGuardHome.yaml`. Domyślnie szablon
nasłuchuje wyłącznie na interfejsie loopback i nie wymaga synchronizacji IP.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
