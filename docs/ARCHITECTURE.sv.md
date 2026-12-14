# 🏛️ Flerlagerarkitektur för säkerhet och integritet

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Dataflödesdiagram

```mermaid
flowchart TD
    subgraph Host ["💻 Lokal värd (Windows 11)"]
        Browser["🌐 Webbläsare (Brave / Chrome / Firefox)"]
        Decoy["🎲 DNS-lockbrus (decoy_dns.js)"]
        Apps["📦 Systemprogram"]

        Browser -->|DNS-förfrågan UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Locktrafik jitter| AGH
        Apps -->|DNS-förfrågan UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Moduler för lokalt försvar"]
            Centinela["🤖 AI-vakt (ai_dns_guard.js)<br/>• DGA-entropianalys<br/>• C2-beacon-detektion"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Nmap-, SSH-, RDP-skanningar<br/>• DNS/DoT-läckage, WPAD, mDNS"]
            Watchdog["🐕 Självläkande watchdog (watchdog.ps1)<br/>• Övervakning av tjänster och SnortIDS<br/>• Port 53-arbitrage"]
            Cache["⚡ Optimistisk RAM-cache (32MB / 100k+ domäner)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Övervakar och reparerar| AGH
        Watchdog -.->|Övervakar och reparerar| TorProxy
        Watchdog -.->|Övervakar och reparerar| GDPI
        Watchdog -.->|Övervakar och reparerar| Snort
        Snort -->|DPAPI-larm via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Anti-inspektionslager (GoodbyeDPI)"]
        GDPI["⚡ WinDivert-drivrutin<br/>• TCP-segmentering<br/>• Falsk Host-rubrik<br/>• SNI-obfuskering"]
    end

    subgraph AnonymityLayer ["🧅 Anonymiseringslager (Tor)"]
        DoHBridge["🔌 DoH/Tor-brygga (127.0.0.1:5336)"]
        TorProxy["🧅 Tor-tjänst (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Tor DNS-resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Externt nät (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primär + Cloudflare reserv via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare-reserv)<br/>• EDNS0 Padding + validerad DNSSEC"]
        OnionNet["🧅 Tor-nät (.onion-dolda tjänster)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion-förfrågningar| OnionDNS
    TorProxy -->|Krypterad tunnel med 3 hopp| Resolvers
    OnionDNS --> OnionNet
```

---

## Grundläggande designprinciper

### 1. Läckagemotstånd (noll-läckage-policy)
* **EDNS Client Subnet (ECS) avstängt**: varken din publika IP eller din ISP:s subnät skickas i DNS-rubrikerna till målservrarna.
* **Påtvingad AAAA-blockering**: i miljöer där leverantören eller VPN:en inte har full IPv6-tunnel avbryts IPv6-förfrågningar direkt för att undvika kringgående av icke-routade DNS-frågor.
* **Refuse ANY**: förfrågningar av typen `ANY` nekas automatiskt för att förhindra DNS-amplifiering och infrastrukturspaning.

### 2. Anonymisering över flera hopp
* Ingen upstream-DNS-resolver känner användarens riktiga IP. Alla DoH-paket går genom Tor-kretsen (3 hopp: Entry Guard -> Middle Relay -> Exit Relay).
* Förfrågningar till schweiziska och österrikiska servrar körs i läget **Tävlande parallellt** (`parallel`) och tar det snabbaste kryptografiskt verifierade svaret (DNSSEC).

### 3. Kringgående av djupinspektion (anti-DPI)
* **GoodbyeDPI** arbetar på paketnivå i Windows-kärnan via `WinDivert`. Det delar upp den första TLS-handskakningen och injicerar förskjutna SNI-paket för att neutralisera varje statlig, företags- eller ISP-brandvägg som försöker logga förfrågningar eller blockera webbplatser.

### 4. AI-vakt och locktrafik
* **`ai_dns_guard.js`**: granskar kontinuerligt frågeloggen i minnet. Beräknar Shannon-entropi för att hitta DGA-domäner (typiska för skadlig kod) och analyserar standardavvikelsen i tidsintervallen för att neutralisera periodiska C2-trojan-beacons.
* **`decoy_dns.js`**: skickar med jämna mellanrum förfrågningar till akademiska, kulturella och open source-domäner med slumpmässig jitter för att försvåra profilanalys och tidskorrelation av trafiken.

---

## Egen rekursiv profil (fas 5)

Standardprofilen (`tor`) använder en lokal brygga så att AdGuard Home inte öppnar
direkta DNS-anslutningar:

```text
Program -> 127.0.0.1:53 (AdGuard Home)
        -> 127.0.0.1:5336 (doh-tor-bridge.js)
        -> 127.0.0.1:9050 (Tor SOCKS5)
        -> 9.9.9.9:443 (Quad9 DoH primär) / 1.1.1.1:443 (reserv)
```

* `http_proxy` täcker bara AdGuards HTTP-klient (listor, uppdateringar);
  `dnsproxy` stöder inte `socks5://` i upstreams. Det är bryggan som talar med
  Tor; AdGuard använder bara loopback.
* Bryggan validerar TLS-certifikatet (`dns.quad9.net` / `cloudflare-dns.com`),
  vidarebefordrar DO-biten, lägger till *EDNS0 Padding* RFC 8467 och löser inga
  namn utanför Tor. `.onion` stannar på `127.0.0.1:5350`.
* Ingen direkt reserv: faller bryggan misslyckas DNS stängt. Watchdog och
  uppgiften `AdGuardHome_Fortress_DoHBridge` startar om den.

Profilen `privacy` stänger beroendet av Quad9:

```text
Program -> 127.0.0.1:53 (AdGuard Home)
        -> 127.0.0.1:5335 (rekursiv Unbound)
        -> DNS-rot -> TLD -> auktoritativ
```

* **Unbound** lyssnar bara på loopback, validerar DNSSEC från roten, använder
  qname minimisation och skriver ingen frågelogg.
* **Utan tredje parter**: ingen mellanresolver ser mönstret; bara de
  auktoritativa servrarna för varje domän, vilket är en del av normal
  Internetuppslagning.
* **Kostnad**: högre latens vid kall cache (flera frågor per nytt namn) och
  beroende av utgång 53/UDP. AdGuard Homes cache fångar fortfarande upp upprepade
  frågor.
* **Växling**: `scripts/apply-dns-profile.ps1` skriver bara om blocket
  `FORTRESS-UPSTREAM`, validerar med `AdGuardHome.exe --check-config` och rullar
  tillbaka vid fel. `-Profile tor` går tillbaka till DoH-bryggan; `-Profile
  privacy` använder Unbound på 5335.

## Lager mot manipulation

Fästningen utgår från att datorn kan komprometteras av opportunistisk skadlig kod,
inte av en angripare med full kontroll över kärnan:

| Kontroll | Skript | Effekt |
|---|---|---|
| Skrivskyddad ACL | `protect-fortress.ps1` | Användare skriver inte skript, startare eller konfiguration |
| Återställning av tjänster | `protect-fortress.ps1` | `sc failure` startar om AdGuardHome, tor, GoodbyeDPI och unbound |
| Watchdog med upprepning | `install_fortress.ps1` | Om den dödas startar Schemaläggaren den inom ≤ 5 min |
| Väktare | `watchdog-guard.ps1` | Var 10:e min reparerar heartbeat, tjänster, regler och hashar |
| Integritet | `integrity-check.ps1` | SHA256-manifest och återställbar baskopta |
| Inkommande brandvägg | `protect-fortress.ps1` | Panel, SOCKS, control, DNSPort och Unbound stängda utåt |

Ingen lokal kontroll stoppar en illvillig administratör med fysisk åtkomst; de tar
bort enkla vägar och lämnar spår i `guard.log`.


## Nätverks- och Tor-härdning (2.1.0)

| Komponent | Skript | Funktion och skydd |
|---|---|---|
| Assisterade Tor-bryggor | `scripts/tor-bridges.ps1` | Läser `ControlPort 9051` (migrerbar med `-EnsureControl`) eller bestående utgångsfel (`firstFailureAt`); använder `snowflake`/`obfs4` först efter `tor.exe --verify-config` och kopia `.bak-bridges-*`. |
| Verifierad rotation | `scripts/rotate-upstream.ps1` | Testar uppslagning och DNSSEC-biten `AD` på `5336`/`5350`/`5335` (begränsat till `5335` i `privacy`), validerar YAML-invarianter + `--check-config` och rullar tillbaka om port `53` misslyckas. Opt-in (`UPSTREAM_ROTATION=1`). |
| Valfria externa larm | `scripts/fortress-alerts.ps1` | Skickar bara dator, nivå, kod, fast text och UTC-tid via `ntfy` (`https://` eller loopback) eller Telegram (TLS 1.2+), med rate-limit `ALERT_MIN_INTERVAL`. Inga DNS-frågor. |
| Linux anti-läckage | `scripts/linux/nftables-fortress.sh` | Isolerad tabell `inet fortress` med Tors numeriska UID (`--tor-uid N`), `--dry-run` och `--check` (`nft --check -f`), utan att automatiskt ändra `/etc/nftables.conf`. |

## Passivt nätverks-IDS (Snort 2.9.x Win64)

Som valfritt lager för perifer synlighet i Windows 11
(`scripts/setup-snort.ps1`) fångar **Snort 2.9.x Win64** passivt på det fysiska
LAN-gränssnittet via **Npcap** (`LoopbackSupport=1`), utan konflikt med
`WinDivert` (GoodbyeDPI) och utan att röra port `53`:

- **Lokala regler (`config/local.rules`, 27 regler `SID 1000001`–`1000081`)**:
  upptäcker åtkomst till övervakade domäner, ICMP-ping i LAN, Nmap-skanningar
  (SYN/FIN/XMAS/NULL/Payload), SSH- (`:22`) och RDP-försök (`:3389`), DNS-
  (`:53`) eller DoT-läckage (`:853`) utanför AdGuard/Tor, lokal
  upptäcktstrafik (mDNS/LLMNR/NBT-NS) och WPAD-attacker.
- **Persistens och rotation**: tjänsten `SnortIDS` via NSSM
  (`AppDirectory=C:\Snort\bin`, beroende `npcap`), övervakad av `watchdog.ps1`
  och automatiskt roterad med `scripts/snort-logrotate.ps1`.
- **Privata push-aviseringar (`scripts/snort-notify.ps1`)**: övervakar
  `C:\Snort\log\alert.ids` som konto med minsta behörighet (`S-1-5-19`), skyddar
  `ntfy`-URL/token med hög entropi via Windows **DPAPI**
  (`C:\Snort\etc\notify.env`), rensar interna IPv4/IPv6-adresser, använder
  *rate-limit* med burstgruppering och skickar helst via Tor SOCKS5
  (`127.0.0.1:9050`).
- **Kontroll och återställning**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` och
  `revert_snort.ps1` (detaljer i
  [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.md)).
