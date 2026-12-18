# DNS we wszystkich interfejsach (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Data:** 2026-11-28
**Aktualizacja:** 2026-11-30
**Zakres:** Windows 11, AdGuard Home + Tor + DoH / Most Tor

> **Aktualny status:** ten komputer ma IPv6 wyłączone przez politykę
> (`DisabledComponents=255`) i nie ma adresów IPv6 na interfejsach. Dla
> że aktywna konfiguracja to IPv4 `127.0.0.1`; instrukcje IPv6
> ten dokument ma zastosowanie tylko wtedy, gdy jest włączony stos IPv6.

## Problem

Forteca ustawia tylko IPv4 `127.0.0.1`. WIFI zachował DNS od
router (`192.168.0.1`) i kilka interfejsów, w tym wirtualne WiFi,
Bluetooth, odłączone adaptery i tylko VirtualBox hostel adapter,
Trzymali Ipv6 `fec0:0:0:ffff::1/2/3` DNS. That leave a way
Powiązania mogą rozwiązać poza AdGuard.

## Zakres stosowania

* * wszystkie interfejsy z co najmniej jednym
lub adres IPv6 * *, nawet jeśli są odłączone. Obejmuje to:

- Ethernet i WiFi.
- Wirtualne i ukryte adaptery, takie jak wirtualne interfejsy WiFi.
- Bluetooth.
- Połączone adaptery z kierunkiem lokalnym Link.

Każdy interfejs otrzymuje:

- IPv4: `127.0.0.1` Zawsze.
- IPv6: `::1` tylko wtedy, gdy jest włączony stos IPv6. z
`DisabledComponents=255` nie dotyka IPv6, ponieważ nie ma adresu.

Name W
interfejsy bez adresu IP (WAN Miniport, Teredo itp.) nie są dotykane.

## Zmiany

| Ficero | Zmiana |
|---|---|
| `scripts/failsafe-dns.ps1` | Utrzymuje IPv4 we wszystkich interfejsach no- loopback z IP i dodaje IPv6 `::1`, jeśli jest włączona, zawiera darmowe Wi- Fi. |
| `scripts/install_fortress.ps1` | Zastosuj `127.0.0.1` i, jeśli IPv6 jest włączone, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` stosuje IPv4 oraz, w stosownych przypadkach, IPv6 do interfejsów IP. |
| `scripts/test_fortress.ps1` | Test 17 wymaga IPv4 `127.0.0.1` z włączonym IPv6 wymaga również `::1`, słuchać `::1:53` i rzeczywiste konsultacje. |

## Zastosowanie ręczne

Na konsoli **wysoki**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Niebezpieczne zmienia DNS tylko jeśli AdGuard odpowiada. Jeśli AdGuard nie odpowie,
dostać się do trybu awaryjnego, aby uniknąć opuszczenia sprzętu bez sieci.

## Weryfikacja

### 1. Konfiguracja interfejsu

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Oczekiwany wynik: Każdy interfejs no- loopback z wyświetlaczami IP `127.0.0.1` dla
IPv4 oraz, jeśli IPv6 jest włączona, `::1`. `192.168.0.1` oraz
`fec0:...` przy interfejsie IP. Na tym komputerze IPv6 też jest wyłączony.
Tylko IPv4 jest wymagane.

### 2. AdGuard słucha w IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

W przypadku aktywacji IPv6 powinno się pojawić `127.0.0.1`, tak jak i `::1`. proces
Właściciel powinien być `AdGuardHome`.

### 3. Ponowne konsultacje z obydwoma protokołami

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

Konsultacje IPv4 powinny zwrócić odpowiedź A bez opuszczania sprzętu. W
Sprawdzanie IPv6 ma zastosowanie tylko wtedy, gdy sterta IPv6 jest włączona.

### 4. Full Suite

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Zaznaczenie 17 powinno wskazywać IPv4 jako właściwe i jeśli IPv6 jest włączone,
Również `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Wyniki badań

Sprawdź 2026- 11- 30: 6 interfejsów no- loopback z użyciem IP
`127.0.0.1` IPv6 jest wyłączony przez politykę i nie ma adresów IPv6
Drużyna. Kompletny apartament przechodzi 23 / 23 z czekiem 17 dostosowane do tego
status.

## Granice

- **Loopback:** jest wyłączony z konfiguracji. To nie jest droga wyjścia.
- Interfejsy **bez IP:** nie może zostać dotknięty, ponieważ nie można ich rozwiązać.
- **VPN:** VPN może egzekwować własne DNS poprzez połączenie. Jeśli tak, to musimy.
Sprawdź ustawienia lub dodaj wyraźne wyłączenie.
- Tryb awaryjny **:** Jeśli AdGuard przestanie odpowiadać, Secure umieszcza IPv4
publiczne do odzyskania sieci i dezaktywować zasady anty-escape. To jest sposób.
Odzysk, nienormalny stan.
- Tylko sieci **IPv6:** wymagają IPv6 włączone i dostępne IPv6 w górę
Aktualny profil wykorzystuje mostek DoH / Tor lokalny lub Tor DNSPort dla IPv4.
- **IPv6 wyłączone:** nie jest skonfigurowany `::1` Ponieważ nie ma kierunku
użytkowany IPv6 Nie ma ucieczki z tego protokołu.

## Odwrócenie

Aby przywrócić adaptery do automatycznego DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Następnie, jeśli masz utrzymać fortecę, zastosować ponownie zabezpieczenie i
Aby zregenerować manifest integralności:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
