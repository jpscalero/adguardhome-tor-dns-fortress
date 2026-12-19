# Monitorowanie i korekta twierdzy - 2026- 11- 28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

> Zweryfikowano porty 40, 48 i 5335.

**Wersja pakietu: `2.0.4`.**

> Port 48 i 5335 zweryfikowane.

## Wynik

Kompletny apartament ukończony w **23 / 23 zaawansowanych testów** po korekcji
Nie powiodło się ACL, Heartbeat, NetBIOS i solidne testy DNS.

- **Przed:** 20 / 23.
- **po:** 23 / 23.
- **System DNS:** `127.0.0.1` (AdGuard Home).
- **Internet: Działanie** przez AdGuard / Tor `example.com` ustępuje.
- **Usługi:** AdGuard Home, Tor SOCKS5 `9050`, DNS pochodzący z Tor `5350`,
DoH `5336` Most i aktywny pies.
- **Manifest:** 38 plików, zregenerowanych i czytelnych.
- **NetBIOS / SMBv1:** wyłączone reset pozostaje niezmieniony dla
Zmiana NetBIOS pozostaje w pełni skuteczna.

> **Ważna uwaga DNS:** na początku tej rundy łącznik
> Ethernet miał już `127.0.0.1` jako DNS. Próbował wrócić do DHCP.
> przestrzeganie warunku nieręcznego ustawiania DNS, ale zabezpieczeń
> (`AdGuardHome_DNS_Failsafe`) ponownie stosowane, a ponadto zasady
> Port bloku `AdGuard_Block_Outbound_DNS_UDP/TCP` 53 dla **jakiegokolwiek**
> program. z DHCP, system pozostał bez rozwiązania. z `127.0.0.1`
> działa. `127.0.0.1` został zachowany, aby uniknąć rozbicia Internetu. Nie zostawił
> nowa konfiguracja: To był istniejący stan, który utrzymuje bezpieczeństwo.

## Linia bazowa

Początkowe wdrożenie:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

Odmówiono również dostępu, gdy czytali `edition-hardening.report.json` i
`fortress.manifest.json` z konta użytkownika.

## przyczyny i korekty

### 1. Stary rytm serca (test 13)

**Przyczyna:**pies zegarek był prowadzony jako `SYSTEM`. AdGuard `permcheck`
Strona główna usuwa wpis `SYSTEM` z katalogu ACL po uruchomieniu, więc
Że proces przestał pisać `watchdog.heartbeat`. Ponadto zadanie
`AdGuardHome_Fortress_Watchdog` został zatrzymany.

**Sprostowanie:**

- Watchdog i Guardian Reregistered z kontem `ARCKANGEL\jpsca`
`LogonType = S4U` oraz `RunLevel = Highest`, nie jako `SYSTEM`.
- `watchdog.heartbeat` stał się własnością administratorów grupy i
nagrodzony napisz do administratorów i przeczytaj do użytkowników przy zachowaniu
pisać dla SYSTEMU.
- Reinicjowane Watchdog Heartbeat sprawdzone w 10 s, a następnie 3 s w ostatnim apartamencie.

### 2. Odrzucony dostęp do manifestu i raportu (test 21)

**Przyczyna:** Diagnoza JSON miała ACL, które nie zawierało czytania
`BUILTIN\Usuarios` Apartament działa bez elewacji.

**Sprostowanie:**

- `takeown /A` i `icacls` z sidami (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) i `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` i
`watchdog.heartbeat`.
- Regrewn with `integrity-check.ps1 -Create` 38 plików.
- Manifest i raport można odczytać bez podnoszenia.

### 3. Niepowtarzalny NetBIOS (test 22)

**Przyczyna:** Hardening nie był w stanie ukończyć ponieważ
`network-hardening.state.json` nie pisali dla administratorów.

**Sprostowanie:**

- Status ACL został poprawiony i uruchomiony
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` z Exit 0.
- LLMNR, WPAD, NetBIOS na serwerze TCP / IP (1 adapter) i SMBv1.
- **Kolczyki:** Restart, aby mieć NetBIOS i SMBv1 całkowicie
Personel wojskowy Status rejestracji jest już odpowiedni.

### 4. Nieprawidłowe wyniki testów DNS (badania 4, 5, 6 i 18)

**Przyczyna:** Używany apartament `Resolve-DnsName -QuickTimeout` oraz
`nslookup -port`, są one niewiarygodne we wszystkich wersjach Windows i może
dają fałszywie dodatni wynik lub blokadę.

**Sprostowanie:**

- Kontrole wykorzystują `Test-FortressDnsQuery` `fortress-health.ps1`:
faktyczne konsultacje z DNS, jednoznaczny czas, wyraźny port i RCODE.
- Badanie 5 (`.onion`) i badanie 6 (NXDOMAIN) z wykorzystaniem tej samej sondy.
- Test 18 wykorzystuje sondę przeciwko portowi 5335 / 5336, bez polegania na `nslookup`.
- Test 17 zwraca **WARN** jeśli DNS są automatyczne: To aktywacja.
Ostatnie wybitne, a nie porażka fortecy. z `127.0.0.1` zwraca OK.
- Przegląd fałszywie dodatniego wyniku: Badanie 1 / 3 odrzucono wiązania poza pętlą
Test 2 wymaga potwierdzenia `IsTor` z 3 pokusy i timeout z 15 s (pierwszy
Obwód toru może chwilę potrwać) Badanie 14 wymaga aktywnego testu bezpieczeństwa 16
poinformować, czy Hash brakuje Test 19 ostrzega, jeśli stróż / opiekun
wyłączone badanie 21 wskazuje, czy pozostaje `integrity-check.ps1`.

### 5. Strażnik i Strażnik jako SYSTEM

**Przyczyna:** AdGuard ACL usuwa SYSTEM Strażnik i Watchdog może
kończy się pozwolenie na pisanie logowania / Heartbeat.

**Sprostowanie:**

- `watchdog.ps1` i `install_fortress.ps1` rejestrują zadania z użytkownikami
obecnie (S4U, Najwyższy), gdy nie są one prowadzone jako SYSTEM.
- Guardian zachowuje logikę elewacji, ale już nie zmusza SYSTEM do
regularna instalacja.
- Heartbeat jest zapisywany na początku każdego cyklu Brak awarii zapisu
Zatrzymaj psa.

### 6. `repair-system.ps1` bez ostrzeżenia zmieniał DNS

**Przyczyna:** załączony skrypt `127.0.0.1` do wszystkich adapterów IPv4 za każdym razem
To była ucieczka. To dlatego Ethernet pozostał ręczny po
Przywrócenie DHCP.

**Sprostowanie:**

- Nowy parametr `-SetSystemDns`. Bez niego skrypt **nie odtwarza DNS** i nie wychodzi
Wiadomość z dziennika.
- Ostateczna aktywacja powinna być wyraźna:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Instalator ustawia `127.0.0.1` jako część instalacji. To jego.
Oczekiwane zachowanie twierdzy.

### 7. Automatyczne DNS nie jest możliwe z zasadami anty-escape

**Dowody:** po `Set-DnsClientServerAddress -ResetServerAddresses`,
interfejs pozostał w `192.168.0.1` i DHCP aktywowany, ale:

- `Resolve-DnsName example.com` Spędził czas na czekaniu.
- `Resolve-DnsName example.com -Server 192.168.0.1` Spędził też swój czas.
- `Resolve-DnsName example.com -Server 9.9.9.9` Spędził też swój czas.
- `Resolve-DnsName example.com -Server 127.0.0.1` powrócił
  `104.20.23.154`.
- Dziennik bezpieczeństwa pokazany na 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` oraz
`AdGuard_Block_Outbound_DNS_TCP` mają `Program = Any`, `RemoteAddress = Any`
oraz `RemotePort = 53` Blokują wszystkie DNS, ale luka, w której uczestniczy AdGuard.
Dlatego status funkcjonalny jest `127.0.0.1`. The Brighsafe
`AdGuardHome_DNS_Failsafe` (inne niż `AdGuardHome_Fortress_Failsafe`, które
Co kilka minut.

**Decyzja:** nie dezaktywuje tego awaryjnego lub otwartego portu 53 bez przeglądu
Prywatność W tym celu pozostawiłaby system bez rozdzielczości lub umożliwiłaby wyciek.

### 8. Kontrola badania DHCP (17: Przewodniczący

`test-dhcp-mode.ps1` został uruchomiony z automatyczną renowacją w `finally`:

- `AdGuardHome_DNS_Failsafe`Strażnik i Strażnik zostali zatrzymani.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` został tymczasowo wyłączony.
- Ethernet pozostał w DHCP z DNS `192.168.0.1`.
- Roulter 's TCP 53 odpowiedział `True` ale konsultacje DNS były
**odrzucił** (`REFUSED`).
- System i HTTPS zawiodły. skrypt przywrócony zasady, zadania i
`127.0.0.1` natychmiast.
- Użytkownik wyraźnie zatwierdził ostateczny status `127.0.0.1`.

Wniosek: router nie oferuje użytecznych DNS; DHCP nie może rozwiązać w
ta sieć bez zmiany routera lub zezwolenia na bezpośrednie publiczne DNS. Stan
`127.0.0.1` jest zatwierdzony i tylko funkcjonalny.

## Zmiany w reakcjach

| Ficero | Zmiana |
|---|---|
| `scripts/test_fortress.ps1` | Nawracalne DNS w testach 4 / 5 / 6 / 18 Test 1 / 2 / 3 / 14 / 16 / 19 / 21 bez fałszywie dodatniego szczerego WRNA w teście 17 |
| `scripts/watchdog.ps1` | Guardian z użytkownikiem S4U, gdy nie jest to SYSTEM zweryfikowany istniejący Heartbeat |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` i `set-adguard-upstreams.js` zegarek z użytkownikiem S4U |
| `scripts/repair-system.ps1` | Skonsolidowane: ACL, zasady przychodzące 3000 / 9050, zadania S4U, twardnienie, DNS i kolektor. `-SetSystemDns` stałe `127.0.0.1` Bez flagi nie dotknie DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnoza DHCP z automatyczną renowacją nie jest regularna |
| `docs/VERIFICACION-2026-11-28.md` | Dokument ten |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Odniesienia i diagnoza |

Kopie rozmieszczone w `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` i `repair-system.ps1`. Plastry
Wyeliminowano jedynie stosowanie; Diagnoza DHCP mieszka tylko w repozytorium i nie
Kopie do biegu.

## Ostateczne dowody

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

Apartament teraz powraca **egzamin 0 tylko jeśli `$passed -eq $total`**. Każdy
`FAILED` lub `WARN` produkcji **EXIT 1** tak, że CI lub skrypt nie może
grać jako sukces niekompletny apartament. `repair-system.ps1` także wychodzi
z **EXIT 1**, jeśli AdGuard nie rozwiązuje po naprawie.

Odtworzono polecenie:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Wyjazd zapisany w [test-final-20261128.txt](test-final-20261128.txt) i w
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Ograniczenia i kolejne kroki

1. **Restart systemu Windows** do uzupełnienia NetBIOS / SMBv1. Apartament już czyta
właściwy status, ale adapter może zachować NetBIOS do ponownego uruchomienia.
2. **Nie należy uruchamiać** `test-dhcp-mode.ps1` w przypadku: wyłączony
Tymczasowe przepisy antyucieczkowe do pomiaru DHCP. Jest auto- Jest przywrócony,
Ale to nie jest scenariusz produkcyjny. Ostateczny DNS zostanie celowo ustawiony
z `repair-system.ps1 -SetSystemDns`.
3. **Nie wyłączać `AdGuardHome_DNS_Failsafe`** bez alternatywnego planu: To jego.
To trzyma DNS w `127.0.0.1` AdGuard odpowiada.
4. **Log by AdGuard:** `C:\AdGuardHome\AdGuardHome.log` zachowuje wejścia
Stary i obecnie serwis tam nie pisze. Nie wpływa na apartament. Jeśli
wymagają diagnozy usługi, przegląd konfiguracji `log.file`.
5. **GitHub:** opublikowane w `main` oddział
`github.com/jpscalero/adguardhome-tor-dns-fortress`
2.0.4. Żaden znacznik nie został automatycznie utworzony lub zwolniony.

## Repozytorium i publikacja

- Emerytura: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(oddział `origin`, `main`).
- Status: opublikowane w `main` z zaangażowaniem wersji 2.0.4. obejmuje
poprzednie zmiany w twierdzy, które były w toku na drzewie.
- Żaden znacznik nie został automatycznie utworzony lub zwolniony. Wydanie GitHub jest generowane z
przepływ pracy `release.yml` po wysłaniu na istniejący znacznik.

## Jak odwrócić

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Przed powrotem eksportuj kopię `AdGuardHome.yaml` i `config\.env`.
Manifest nie zastępuje kopii zapasowej danych.
