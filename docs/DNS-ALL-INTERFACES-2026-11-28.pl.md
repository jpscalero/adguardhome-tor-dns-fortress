# DNS na wszystkich interfejsach (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Data:** 2026-11-28
**Aktualizacja:** 2026-11-30
**Zakres:** Windows 11, AdGuard Home + Tor + mostek DoH/Tor

> **Aktualny stan:** na tej maszynie protokół IPv6 jest wyłączony przez zasady
> (`DisabledComponents=255`) i na interfejsach nie ma żadnych adresów IPv6.
> Z tego powodu aktywna konfiguracja wykorzystuje IPv4 `127.0.0.1`; instrukcje
> dotyczące IPv6 w tym dokumencie mają zastosowanie tylko wtedy, gdy stos IPv6 jest włączony.

## Problem

Forteca przypinała wyłącznie adres IPv4 `127.0.0.1`. Wi-Fi zachowywało serwer DNS
routera (`192.168.0.1`), a kilka interfejsów, w tym wirtualne Wi-Fi, Bluetooth,
rozłączone karty sieciowe oraz karta VirtualBox host-only, zachowywało serwery
DNS IPv6 `fec0:0:0:ffff::1/2/3`. Pozostawiało to ścieżkę, przez którą połączenie
mogło rozwiązywać nazwy poza usługą AdGuard.

## Zastosowany zakres

**Każdy interfejs inny niż loopback posiadający co najmniej jeden adres IPv4 lub IPv6**
jest konfigurowany, nawet jeśli jest rozłączony. Obejmuje to:

- Ethernet i Wi-Fi.
- Wirtualne i ukryte karty sieciowe, takie jak wirtualne interfejsy Wi-Fi.
- Bluetooth.
- Rozłączone karty sieciowe z adresem link-local.

Każdy interfejs otrzymuje:

- IPv4: `127.0.0.1` (zawsze).
- IPv6: `::1` tylko wtedy, gdy stos IPv6 jest włączony. Przy `DisabledComponents=255`
  IPv6 pozostaje nietknięty, ponieważ nie ma adresu do użycia.

Pseudointerfejs loopback jest wykluczony, ponieważ nie stanowi wyjścia sieciowego.
Interfejsy bez adresu IP (WAN Miniport, Teredo itp.) nie są modyfikowane.

## Zmiany

| Plik | Zmiana |
|---|---|
| `scripts/failsafe-dns.ps1` | Utrzymuje IPv4 na każdym interfejsie niebędącym loopbackiem z adresem IP i dodaje IPv6 `::1`, jeśli jest włączony; obejmuje rozłączone Wi-Fi. |
| `scripts/install_fortress.ps1` | Ustawia `127.0.0.1` oraz, jeśli IPv6 jest włączony, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` ustawia IPv4 oraz, tam gdzie ma to zastosowanie, IPv6 na interfejsach z adresem IP. |
| `scripts/test_fortress.ps1` | Test 17 wymaga IPv4 `127.0.0.1`; przy włączonym IPv6 wymaga również `::1`, nasłuchiwania na `::1:53` oraz wykonania rzeczywistego zapytania. |

## Zastosowanie ręczne

W konsoli z **podwyższonymi uprawnieniami**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Mechanizm failsafe zmienia DNS tylko wtedy, gdy AdGuard odpowiada. Jeśli AdGuard
nie odpowiada, przechodzi w tryb awaryjny, aby nie pozostawić maszyny bez dostępu do sieci.

## Weryfikacja

### 1. Konfiguracja na poszczególnych interfejsach

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Oczekiwany wynik: każdy interfejs inny niż loopback z adresem IP pokazuje `127.0.0.1`
dla IPv4 oraz, jeśli IPv6 jest włączony, `::1`. Na żadnym interfejsie z adresem IP
nie powinno pozostać `192.168.0.1` ani `fec0:...`. Na tej maszynie IPv6 jest wyłączony,
więc wymagane jest wyłącznie IPv4.

### 2. AdGuard nasłuchuje na IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

Musi pojawić się `127.0.0.1` oraz, jeśli IPv6 jest włączony, również `::1`; procesem
będącym właścicielem musi być `AdGuardHome`.

### 3. Rzeczywiste zapytanie przez oba protokoły

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

Zapytanie IPv4 musi zwrócić odpowiedź A bez opuszczania maszyny. Zapytanie IPv6
ma zastosowanie tylko wtedy, gdy stos IPv6 jest włączony.

### 4. Pełny zestaw testów

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Test 17 musi wykazać poprawność IPv4 oraz, jeśli IPv6 jest włączony, również `::1`:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Wynik weryfikacji

Zweryfikowano 2026-11-30: sześć interfejsów niebędących loopbackiem z adresem IP
korzysta z `127.0.0.1`; IPv6 jest wyłączony przez zasady i na maszynie nie ma
żadnych adresów IPv6. Pełny zestaw testów przechodzi w 23/23 przypadkach z testem 17
dostosowanym do tego stanu.

## Ograniczenia

- **Loopback:** wykluczony z konfiguracji; nie jest trasą wyjściową.
- **Interfejsy bez adresu IP:** nietknięte, ponieważ nie mogą rozwiązywać nazw.
- **VPN:** sieć VPN może narzucić własny serwer DNS po połączeniu. Jeśli tak się stanie,
  przejrzyj jej konfigurację lub dodaj jawne wykluczenie.
- **Tryb awaryjny:** jeśli AdGuard przestanie odpowiadać, mechanizm failsafe ustawia
  publiczny adres IPv4 w celu odzyskania sieci i wyłącza reguły ochrony przed wyciekami.
  Jest to tryb odzyskiwania, a nie stan normalny.
- **Sieci wyłącznie IPv6:** wymagają włączonego protokołu IPv6 i osiągalnego serwera
  nadrzędnego IPv6; bieżący profil wykorzystuje lokalny mostek DoH/Tor lub Tor DNSPort przez IPv4.
- **Wyłączony IPv6:** `::1` nie jest konfigurowany, ponieważ nie ma użytecznego adresu
  IPv6; przez ten protokół nie dochodzi do wycieku.

## Wycofanie zmian

Aby przywrócić automatyczne ustawienia DNS na kartach sieciowych:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Następnie, jeśli chcesz zachować fortecę, zastosuj ponownie mechanizm failsafe
i wygeneruj na nowo manifest integralności:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
