# Zgodność edycji systemu Windows i Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Niniejszy dokument wyjaśnia, jakie moduły twierdzy są aktywowane w * * Windows Home,
Pro, Edukacja i Przedsiębiorczość
Komputer jest podłączony przez kabel **Ethernet** zamiast WiFi.

> **Podsumowanie:** Rdzeń psa DNS / Tor / firewall / failure / watch jest w ogóle identyczny
> wydania. Co to za zmiany?
> dodać powyżej. Dom pozostaje w podstawowym profilu Pro, Edukacja i Przedsiębiorczość
> dodawanie modułów audytu i sprawdzania, nigdy automatyczne
> aplikacje.

---

## 1. Jak wykryć problem

Instalator czyta rzeczywisty numer rejestru systemu Windows i oblicza profil:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Wykrywanie wykorzystuje:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` i `UBR`
- `[Environment]::Is64BitOperatingSystem`

Publikacje zgłoszone:

| Edycja Windows | Regularna edycja | Profil | Poziom |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Spis treści | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro dla stacji roboczych | `ProfessionalWorkstation` | Pro | 2 |
| Pro Edukacja | `ProfessionalEducation` | Pro | 2 |
| Edukacja | `Education`, `EducationN` | Edukacja | 3 |
| Przedsiębiorstwo | `Enterprise`, `EnterpriseN` | Przedsiębiorstwo | 4 |
| Przedsiębiorstwo LTSC | `EnterpriseS`, `EnterpriseSN` | Przedsiębiorstwo | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Przedsiębiorstwo | 4 |
| Serwer Windows | `ServerStandard`, `ServerDatacenter` itp. | Przedsiębiorstwo | 4 (brak oficjalnego wsparcia) |
| Nieznane wydanie | — | Strona główna (minimum) | 1 |

`Windows 10` i `Windows 11` wyróżniają się budową (`22000` lub więcej
Windows 11). Wersja (`22H2`, `23H2`, `24H2`, `26H2`...) jest wyświetlana, ale nie
zmienić profil: To, co on rozkazuje, to rzeczywista edycja i możliwości systemu.

### Tworzenie profilu

Do testowania lub instalacji sterowanej można wymagać betonowego profilu:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **nie wynalazł funkcji**: jeśli Windows Home jest zmuszony do Enterprise,
moduły, które Home nie obsługuje są nadal pomijane. Wymuszony profil decyduje
co są przeznaczone dostępne moduły.

Profil **nie wykracza poza rzeczywisty problem**: skuteczne `Tier`
cięcia do wykrytego poziomu i profil pojawia się jako 'Enterprise (wymuszone,
ograniczone do zaawansowanych) ". Tak każdy komputer blokuje swoje profile.
zostały zastąpione przez:

| Powtarzalne wydanie | Profile można uruchomić | Profile, które są wycięte |
|---|---|---|
| Spis treści | Strona główna (Podstawowe) | Pro, Edukacja i Przedsiębiorczość |
| Pro | Strona główna i Pro (do zaawansowania) | Edukacja i przedsiębiorczość |
| Edukacja | Dom, Pro i Edukacja (do edukacji) | Przedsiębiorstwo |
| Przedsiębiorstwo | Wszystkie (do spółki) | — |

Aby sprawdzić bez zmiany czegokolwiek:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Na komputerze Home, Pro lub Education wyjście wyświetla 'Raport o zagadnieniach: Nie.
dostępne na tym numerze Windows ` y ` Tier 'cięcia na górze
profil.

---

## 2. Matryca modułu

Legenda: ✅ jest stosowany lub sprawdzany; - Został pominięty.

| Moduł | Spis treści | Pro | Edukacja | Przedsiębiorstwo | Co ona robi? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filtry, cache, antyescape firewall, Beatsafe, watch dog, DoH przeglądarki i `.env` ACL. |
| **Firewall Record** | — | ✅ | ✅ | ✅ | Aktywuje rejestrację zablokowanych pakietów w profilach Domain / Private / Public. |
| **rejestracja klienta DNS** | — | ✅ | ✅ | ✅ | Aktywuje `Microsoft-Windows-DNS-Client/Operational` kanał diagnostyczny. |
| **Bronić** Kontrola | — | ✅ | ✅ | ✅ | ASR, Network Protection and Controlled Folder Access w trybie audytu ****, bez blokowania aplikacji. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | Sprawdź aktywne `.cip` Zasady ich nie zmieniają. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Sprawdź status szyfrowania nie aktywuje BitLocker ani nie generuje kluczy. |
| **Hyper- V / Sandbox** | — | ✅ | ✅ | ✅ | Sprawdź, czy są dostępne. |
| **AppLocker** | — | — | ✅ | ✅ | Sprawdź usługi i polityki nie blokuje aplikacji. |
| **Creative Guard** | — | — | ✅ | ✅ | VBS / Crete Guard sprawdza, czy nie zmienia startu. |
| **Application Guard** | — | — | ✅ | ✅ | Sprawdź czy funkcja jest zainstalowana Nie włączaj jej. |
| **Enterprise raport** | — | — | — | ✅ | Generuje `edition-hardening.report.json` ze wszystkimi państwami i audytem. |

### Dlaczego Home nie nosi modułów Pro

To nie jest sztuczne ograniczenie: Windows Home nie zawiera edytora dyrektyw
lokalne (`gpedit.msc`), AppLocker, Creative Guard, BitLocker zakończone, Hyper- V
Albo skrzynka z piaskiem. Nie akceptuje również przepisów ASR dotyczących obrony z tym samym
Osłaniaj Pro / Enterprise. Rdzeń twierdzy nie zależy od niczego o
To, więc Home działa doskonale z podstawowym profilem.

### Dlaczego Pro nie ma AppLocker i Cretal Guard

Microsoft Reserve AppLocker i Creative Guard for **Education and Enterprise**.
Pro posiada zasady kontroli aplikacji / WDAC, BitLocker, Hyper- V, Sandbox i ASR / NP / CFA
Dlatego jego profil jest "zaawansowany", a nie "firma".

Kontrolowany dostęp do folderów istnieje również w domu, ale moduł audytu
aktywowany z Pro, aby uniknąć zmiany podstawowego profilu domu. Brak aktywowanego
tryb blokowania bez problemu.

### Co naprawdę ma zastosowanie

- **Firewall Record**: zmienia `LogBlocked` i maksymalny rozmiar dziennika. Bądź
zapisz powyższą wartość dla `-Undo`.
- **Rejestracja klienta DNS**: aktywuje kanał zdarzeń. Trzyma swoje miejsce, jeśli tak było.
zamiast `-Undo`.
- **bronić w** audytu: Jeśli Defender jest aktywny, dodać zasady ASR na
`AuditMode`, aktywowana ochrona sieci w trybie audytu (`2`) i kontrolowana
Dostęp do folderów w trybie audytu (`2`). **No** nie umieszcza nic w bloku.
- * * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper- V, Sandbox i
Strażnik aplikacji * *: Tylko czytam. Zgłoszono go, a jego stan się nie zmienił.
- **Enterprise raport**: JSON z profilem, modułami zastosowanymi, modułami
I ostrzeżeń.

---

## 3. Jakie zmiany w każdej kwestii

### Strona główna systemu Windows - Profil podstawowy

- Pełny rdzeń: Lokalne DNS, Tor, DoH, `.onion`, filtry, firewall, awaria,
Watch Dog, przeglądarka DoH i referencje ACL.
- Brak modułów audytu systemu Windows.
- To najlepszy profil sprzętu domowego: mniejszy obszar zmian oraz
te same gwarancje DNS.

### Windows Pro - Zaawansowany profil

- Ta cała sprawa z domem.
- Firewall i DNS rejestracji klienta do diagnozowania bloków.
- Niezablokowany audyt obrony (ASR / NP / CFA).
- Sprawdzanie aplikacji / WDAC, BitLocker i Hyper- V / Sandbox.

### Edukacja Windows - Profil edukacji

- Ta cała sprawa z zawodowcem.
- Kontrole AppLocker, Creative Guard i Application Guard.
- Przydatne w zespołach edukacyjnych, w których istnieje już polityka egzekwowania prawa.

### Windows Enterprise - Profil firmy

- Ta cała sprawa z edukacją.
- Sprawozdanie skonsolidowane `edition-hardening.report.json`.
- Pokazuje stan zaawansowanego audytu i wszystkie możliwości.
- Nie aktywuj automatycznie AppLocker / WDAC / Creative Guard: z firmą, która
polityki muszą być wdrożone z Intune / GPO i przetestowane wcześniej.

### Specjalne wydania

- **Pro dla stacji roboczych**: Te same umiejętności co Pro dla twierdzy.
- **Pro Edukacja**: Jest traktowany jak zawodowiec. Brak AppLocker / Creative Guard
Gwarantuję.
- **Enterprise LTSC / IoT Enterprise**: Profil przedsiębiorstwa niektóre cechy
Opcjonalne (Application Guard, Store) nie mogą być zainstalowane. Sprawozdanie
Reformy jako `no encontrado`.
- **Serwer Windows**: został wykryty jako Enterprise, ale projekt został uznany za
dla pulpitu Windows 10 / 11. GoodbyeDPI i jego moduły nie są gwarantowane
biurko.

---

## 4. Jak to jest stosowane i odwrócone

Instalator automatycznie wywołuje:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Zobaczyć, co bym zrobił bez zmiany czegokolwiek:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Jeśli wolisz zainstalować tylko rdzeń i nie dotykać rodzimej twardości, użyj
`install_fortress.ps1 -SkipEditionHardening`. Łatwy instalator nie przez
defekt: W domu nie ma dodatkowych modułów i w Pro / Enterprise są one stosowane w
Audyt.

Aby odwrócić wyzwania do firewall, DNS Klient i bronić:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Oryginalny status jest zapisany w:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Raport do odczytu maszynowego jest zapisany na stronie:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` uruchamia również automatycznie `-Undo`. Jeśli jakaś zmiana się nie zmieni
Może być odwrócony, zachowuje plik statusu, aby ponownie spróbować i ostrzega.

---

## 5. Czy wszystko działa na Ethernet?

 **Tak.** Rdzeń twierdzy działa również z kablem Ethernet jak z
WiFi. Brak funkcji zależy od adaptera bezprzewodowego:

| Składnik | Jednostka Ethernet |
|---|---|
| AdGuard Home | Słuchaj `127.0.0.1:53` oraz `::1:53` To nie zależy od fizycznego interfejsu. |
| Tor SOCKS5 | Słuchaj na `127.0.0.1:9050` ruchu przechodzi przez aktywne połączenie, czy to Ethernet lub WiFi. |
| Tor DNSPort | Słuchaj `127.0.0.1:5350` Solves `.onion` bez zależności od interfejsu. |
| Firewall anty-escape | Blokuje porty wychodzące 53 / UDP, 53 / TCP, 853 / TCP i 5353 / UDP. zastosowanie do wszystkich interfejsów. |
| Niebezpieczne | Konfiguracja aktywnych adapterów fizycznych, w tym Ethernet. |
| Strażnik | Dołącz `Ethernet` do lokalnej synchronizacji IP, jeśli usługa LAN jest włączona. |
| GoodbyeDPI | Działa na poziomie WinDivert. nie odróżnia Ethernet od WiFi. |
| DoH przeglądarka | To dyrektywa przeglądarki. To nie zależy od sieci. |

### Jak skonfigurować instalator Ethernet

1. Nazwa: `Get-NetAdapter` ze statusem `Up`.
2. Z wyjątkiem tych, które wyglądają wirtualnie / Hyper- V.
3. Umieszcza `127.0.0.1` jako IPv4 DNS w każdym aktywnym adapterze fizycznym.
4. Oczyść DNS cache.
5. Bezpieczne sprawdzanie co dwie minuty i umieszcza `127.0.0.1` z powrotem, jeśli DHCP lub
VPN zostało przekształcone.

Kontrola ręczna:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Jeśli adapter Ethernet pojawi się z `127.0.0.1`, DNS przechodzi przez
Siła.

### Specjalne przypadki, które należy znać

1. **Jest tylko jeden aktywowany wirtualny adapter** (Hyper- V, VPN, Docker, WSL): oraz
Instalator wyklucza wirtualne. Jeśli nie ma `Up` Fizyczny adapter, nie
Konfiguracja DNS automatycznie. Podłącz kabel lub skonfiguruj DNS ręcznie.
2. **Ethernet z portalem dla niewolników lub 802.1X**: DNS może zostać z `127.0.0.1`
zanim cię potwierdzę. Jeśli portal nie załaduje, odłącz i ponownie podłącz
Niebezpieczne przywróci konfigurację. Można również uruchomić
`COMPROBAR.cmd` dla statusu.
3. **IPv6**: Instalator ustawia DNS IPv4 (`127.0.0.1`). AdGuard słucha
`::1` ale Windows nie dostaje `::1` jako DNS IPv6 automatycznie. Sieć
**IPv6 - tylko** należy dodać ręcznie:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
W regularnych sieciach dual- stop, IPv4 działa i firewall zasady blokować
DNS IPv6 bezpośrednio tak, że nie ma ucieczki.
4. **Router z własnym DNS**: Instalator zmienia DNS * * z tego
PC * *, nie routera. Inne urządzenia LAN będą nadal używać DNS
Ruter. W celu ochrony całej sieci LAN router powinien być skierowany na AdGuard Home.
To poza tym repozytorium.
5. **Kilka kart jednocześnie** (Ethernet + WiFi): DNS są w ogóle ustawione
Aktywni fizycy. Brak konfliktu: Wszyscy wskazują na tę samą miejscową AdGuard.
6. **VPN osoby trzeciej**: Niebezpieczne działanie na adaptery fizyczne. oraz
Wirtualne adaptery VPN są wyłączone. Jeśli VPN zmienia DNS z
adapter fizyczny i AdGuard odpowiada, bezpiecznie wraca do `127.0.0.1`
Ponieważ zasady anty-ucieczki blokują zewnętrzne DNS. Jeśli chcesz używać VPN
AdGuard tworzy również VPN DNS do `127.0.0.1`.

---

## 6. Szybkie pytania

 **Dom traci funkcje prywatności?** Nie. Utrata rodzimych modułów hartowania
Windows, którego Home nie ma (AppLocker, Creative Guard, BitLocker, Hyper- V,
) ale zachowuje cały DNS / Tor / firewall / failure / watchdog core.

 **Czy Enterprise jest bezpieczniejszy dla fortu?** Dodanie audytu i widoczności,
Koniec z anonimowością DNS. Anonimowość zależy od Tor i konfiguracji
AdGuard, to samo w każdym numerze.

**Czy AppLocker jest aktywny na Enterprise?** Nie automatycznie. Sprawdź jego.
status. Aktywować AppLocker bez sprawdzonej polityki może uniemożliwić im otwarcie programów.

 **Czy mogę korzystać z sieci Ethernet i WiFi?** Tak. Oba aktywne adaptery fizyczne
punkty `127.0.0.1` Lokalny DNS zawsze przybywa do AdGuard.

**Czy Watchdog zmienić `bind_hosts`IP w przypadku zmiany sieci?** Tylko jeśli dodano
IP LAN do `bind_hosts` w `AdGuardHome.yaml`. Domyślnie szablon słucha
tylko w pętli i nie wymaga synchronizacji IP.
