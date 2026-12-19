# 🏛️ Wielowarstwowa architektura bezpieczeństwa i prywatności

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagram przepływu danych

```mermaid
flowchart TD
    subgraph Host ["💻 Lokalny host (Windows 11)"]
        Browser["🌐 Przeglądarka (Brave / Chrome / Firefox)"]
        Decoy["🎲 Szum DNS wabika (decoy_dns.js)"]
        Apps["📦 Aplikacje systemowe"]

        Browser -->|Zapytanie UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter ruchu wabika 20-55 s| AGH
        Apps -->|Zapytanie UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Lokalne moduły obrony"]
            Centinela["🤖 Strażnik AI (ai_dns_guard.js)<br/>• Entropia DGA Shannona<br/>• Wykrywanie beaconów C2<br/>• Wstrzykiwanie reguł NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Skanowanie Nmap, SSH, RDP<br/>• Wycieki DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Samonaprawiający watchdog (watchdog.ps1)<br/>• Monitor usług (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitraż portu 53"]
            Cache["⚡ Optymistyczny cache RAM<br/>• 32 MB RAM (~100 tys. wpisów)<br/>• Optymistyczny TTL 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitoruje i naprawia automatycznie| AGH
        Watchdog -.->|Monitoruje i naprawia automatycznie| TorProxy
        Watchdog -.->|Monitoruje i naprawia automatycznie| GDPI
        Watchdog -.->|Monitoruje i naprawia automatycznie| Snort
        Snort -->|Powiadomienia DPAPI przez SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Warstwa antyinspekcji (przestrzeń jądra)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentacja TCP pakietów SNI<br/>• Fałszywy nagłówek Host<br/>• Zaciemnianie SNI"]
    end

    subgraph AnonymityLayer ["🧅 Warstwa anonimizacji (sieć Tor)"]
        DoHBridge["🔌 Most DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Brama Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Natywny resolver DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Sieć zewnętrzna (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 główny + zapasowy Cloudflare przez Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + zweryfikowany DNSSEC"]
        OnionNet["🧅 Sieć Tor (usługi ukryte .onion)"]
    end

    AGH -->|Pętla DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Zapytania .onion| OnionDNS
    TorProxy -->|Zaszyfrowany tunel 3 przeskoków| Resolvers
    OnionDNS --> OnionNet
```

---

## Podstawowe zasady projektu

### 1. Odporność na wycieki (polityka zero wycieków)
* **Wyłączony EDNS Client Subnet (ECS)**: ani twoje publiczne IP, ani podsieć twojego ISP nie są wysyłane w nagłówkach DNS do serwerów docelowych.
* **Wymuszone blokowanie AAAA**: w środowiskach, gdzie dostawca lub VPN nie ma pełnego tunelu IPv6, zapytania IPv6 są od razu anulowane, aby nie obchodzić niekierowanych zapytań DNS.
* **Refuse ANY**: zapytania typu `ANY` są automatycznie odrzucane, aby zapobiec amplifikacji DNS i rozpoznaniu infrastruktury.

### 2. Anonimizacja wieloskokowa
* Żaden upstreamowy resolver DNS nie zna prawdziwego IP użytkownika. Wszystkie pakiety DoH idą przez obwód Tora (3 skoki: Entry Guard -> Middle Relay -> Exit Relay).
* Zapytania do serwerów szwajcarskich i austriackich działają w trybie **Równoległym konkurencyjnym** (`parallel`), przyjmując najszybszą kryptograficznie zweryfikowaną odpowiedź (DNSSEC).

### 3. Omijanie głębokiej inspekcji (anti-DPI)
* **GoodbyeDPI** działa na poziomie pakietu w jądrze Windows przez `WinDivert`. Dzieli początkowy handshake TLS i wstrzykuje przesunięte pakiety SNI, aby zneutralizować każdą zaporę państwową, firmową lub ISP, która próbuje rejestrować zapytania lub blokować strony.

### 4. Sztuczna inteligencja strażnika i ruch wabika
* **`ai_dns_guard.js`**: na bieżąco analizuje dziennik zapytań w pamięci. Liczy entropię Shannona, aby wykryć domeny DGA (typowe dla malware), i analizuje odchylenie standardowe odstępów czasu, aby zneutralizować okresowe beacony trojanów C2.
* **`decoy_dns.js`**: okresowo wysyła zapytania do domen akademickich, kulturalnych i open source z losowym jitterem, aby utrudnić analizę profili przeglądania i korelację czasową ruchu.

---

## Własny profil rekurencyjny (faza 5)

Domyślny profil (`tor`) używa mostu lokalnego, aby AdGuard Home nie otwierał
bezpośrednich połączeń DNS:

```text
Aplikacja -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5336 (doh-tor-bridge.js)
          -> 127.0.0.1:9050 (Tor SOCKS5)
          -> 9.9.9.9:443 (Quad9 DoH główny) / 1.1.1.1:443 (zapas)
```

* `http_proxy` obejmuje tylko klienta HTTP AdGuarda (listy, aktualizacje);
  `dnsproxy` nie obsługuje `socks5://` w upstreamach. Z Torem rozmawia most;
  AdGuard używa tylko loopback.
* Most sprawdza certyfikat TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  przekazuje bit DO, dodaje *EDNS0 Padding* RFC 8467 i nie rozwiązuje nazw poza
  Torem. `.onion` zostaje na `127.0.0.1:5350`.
* Bez bezpośredniego zapasu: jeśli most padnie, DNS zawodzi bezpiecznie. Watchdog
  i zadanie `AdGuardHome_Fortress_DoHBridge` uruchamiają go ponownie.

Profil `privacy` usuwa zależność od Quad9:

```text
Aplikacja -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5335 (rekurencyjny Unbound)
          -> korzeń DNS -> TLD -> autorytatywny
```

* **Unbound** nasłuchuje tylko na loopback, waliduje DNSSEC od korzenia, stosuje
  qname minimisation i nie zapisuje dziennika zapytań.
* **Bez firm trzecich**: żaden pośredni resolver nie widzi wzorca; tylko serwery
  autorytatywne każdej domeny, co jest częścią normalnego rozwiązywania w
  Internecie.
* **Koszt**: większe opóźnienie na zimno (kilka zapytań na nową nazwę) i
  zależność od wyjścia 53/UDP. Pamięć podręczna AdGuarda nadal pochłania
  powtarzane zapytania.
* **Przełączanie**: `scripts/apply-dns-profile.ps1` przepisuje tylko blok
  `FORTRESS-UPSTREAM`, sprawdza przez `AdGuardHome.exe --check-config` i wycofuje
  zmiany przy błędzie. `-Profile tor` wraca do mostu DoH; `-Profile privacy`
  używa Unbounda na 5335.

## Warstwa przeciw manipulacji

Forteza zakłada, że komputer może zostać przejęty przez oportunistyczne malware,
a nie przez atakującego z pełną kontrolą nad jądrem:

| Kontrola | Skrypt | Efekt |
|---|---|---|
| ACL tylko do odczytu | `protect-fortress.ps1` | Użytkownicy nie zapisują skryptów, launcherów ani konfiguracji |
| Przywracanie usług | `protect-fortress.ps1` | `sc failure` restartuje AdGuardHome, tor, GoodbyeDPI i unbound |
| Watchdog z powtarzaniem | `install_fortress.ps1` | Jeśli go zabiją, Harmonogram uruchomi go w ≤ 5 min |
| Strażnik | `watchdog-guard.ps1` | Co 10 min naprawia heartbeat, usługi, reguły i hashe |
| Integralność | `integrity-check.ps1` | Manifest SHA256 i kopię bazową do przywrócenia |
| Zapora wejściowa | `protect-fortress.ps1` | Panel, SOCKS, control, DNSPort i Unbound zamknięte na zewnątrz |

Żadna lokalna kontrola nie zatrzyma złośliwego administratora z fizycznym
dostępem; usuwają proste drogi i zostawiają ślad w `guard.log`.


## Utwardzenie sieci i Tora (2.1.0)

| Komponent | Skrypt | Funkcja i zabezpieczenia |
|---|---|---|
| Mosty Tor z pomocą | `scripts/tor-bridges.ps1` | Czyta `ControlPort 9051` (migracja przez `-EnsureControl`) lub trwałe błędy wyjścia (`firstFailureAt`); stosuje `snowflake`/`obfs4` dopiero po `tor.exe --verify-config` i kopii `.bak-bridges-*`. |
| Zweryfikowana rotacja | `scripts/rotate-upstream.ps1` | Testuje rozwiązywanie i bit DNSSEC `AD` na `5336`/`5350`/`5335` (w `privacy` tylko `5335`), sprawdza niezmienniki YAML + `--check-config` i wycofuje, jeśli port `53` zawiedzie. Opt-in (`UPSTREAM_ROTATION=1`). |
| Zewnętrzne alerty opt-in | `scripts/fortress-alerts.ps1` | Wysyła tylko komputer, poziom, kod, stały komunikat i czas UTC przez `ntfy` (`https://` lub loopback) albo Telegram (TLS 1.2+), z rate-limit `ALERT_MIN_INTERVAL`. Bez zapytań DNS. |
| Anti-wyciek Linux | `scripts/linux/nftables-fortress.sh` | Izolowana tabela `inet fortress` z numerycznym UID Tora (`--tor-uid N`), `--dry-run` i `--check` (`nft --check -f`), bez automatycznej edycji `/etc/nftables.conf`. |

## Pasywny IDS sieciowy (Snort 2.9.x Win64)

Jako opcjonalna warstwa widoczności obwodowej w Windows 11
(`scripts/setup-snort.ps1`), **Snort 2.9.x Win64** przechwytuje pasywnie na
fizycznym interfejsie LAN przez **Npcap** (`LoopbackSupport=1`), bez konfliktu z
`WinDivert` (GoodbyeDPI) i bez dotykania portu `53`:

- **Reguły lokalne (`config/local.rules`, 27 reguł `SID 1000001`–`1000081`)**:
  wykrywają dostęp do monitorowanych domen, pingi ICMP w LAN, skany Nmap
  (SYN/FIN/XMAS/NULL/Payload), próby SSH (`:22`) i RDP (`:3389`), wycieki DNS
  (`:53`) lub DoT (`:853`) poza AdGuardem/Torem, ruch odkrywania lokalnego
  (mDNS/LLMNR/NBT-NS) i ataki WPAD.
- **Trwałość i rotacja**: usługa `SnortIDS` przez NSSM
  (`AppDirectory=C:\Snort\bin`, zależność `npcap`), nadzorowana przez
  `watchdog.ps1` i automatycznie rotowana przez `scripts/snort-logrotate.ps1`.
- **Prywatne powiadomienia push (`scripts/snort-notify.ps1`)**: obserwuje
  `C:\Snort\log\alert.ids` jako konto minimalnych uprawnień (`S-1-5-19`),
  chroni URL/token `ntfy` o wysokiej entropii przez Windows **DPAPI**
  (`C:\Snort\etc\notify.env`), oczyszcza wewnętrzne IP IPv4/IPv6, stosuje
  *rate-limit* z grupowaniem serii i wysyła najlepiej przez Tor SOCKS5
  (`127.0.0.1:9050`).
- **Sprawdzanie i wycofanie**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` oraz
  `revert_snort.ps1` (szczegóły w
  [SNORT_WINDOWS_INTEGRATION.pl.md](../SNORT_WINDOWS_INTEGRATION.pl.md)).
