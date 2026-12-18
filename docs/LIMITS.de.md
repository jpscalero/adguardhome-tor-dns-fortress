# Das schützt diese Festung NICHT

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Ein Dokument der technischen Ehrlichkeit. Wenn dich etwas hier überrascht, hat dich Readme.
Mehr verkauft, als die Software geben kann. Jedes Limit beinhaltet eine Minderung
Heute im Repository verfügbar.

## 1. Das endgültige Ziel sieht dich immer wieder

Tor verbirgt Ihre IP vor dem Resoler und Middlees, aber * *
Dass Sie verbunden sind, identifiziert Sie als * *: Login, Cookies, Fingerabdruck
Browser, Zeitzone, Sprache. Wenn sie in ihre e-mail mit tor einsteigen, weiß die e-mail.
Wer du bist.

- Minderung: `scripts/harden-browser-privacy.ps1` aktiviert
`privacy.resistFingerprinting` in Firefox (einheitlicher Fingerabdruck, Zeitzone)
UTC und Sprache bei -US), isoliert Cookies und deaktiviert WebRTC. Chrome / Edge Block
Cookies von Drittanbietern. Dennoch identifiziert **eine erste Sitzung Sie**: Verwendung
ohne Konten für das Browsen und ein anderes Profil für Post.

## 2. Der DoH-Resoler sieht Ihre Anfragen (und `privacy` setzt sie der IAPA aus)

Das Standard-`tor`-Profil sendet DNS an **Quad9 (`9.9.9.9` / `149.112.112.112`)**
mit Rückenlehne **Cloudflare (`1.1.1.1` / `1.0.0.1`)** by DoH durch lokale Brücke
und Tor (mit *EDNS0, das* RFC 8467 in 128 Byte Blöcken ohne Header pflastert)
`User-Agent` unique und `IsolateSOCKSAuth` rotation konfigurierbar nur für Quad9 von
`DOH_UPSTREAMS` oder `--upstream`. Quad9 / Cloudfrare sehen Ihre tatsächliche IP oder Ihren Link nicht
einfache lange Sitzungen, aber sie beobachten die dabei konsultierten Domains
Schaltung. Die Bridge löst keine Namen außerhalb von Tor und verwendet kein direktes Fallback: Ja.
Er ist unten, DNS ist geschlossen.

- Dritte Minderung DoH: `privacy` Profil mit * * Unbound rekursiv
seine eigene * * (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), dass
von der Wurzel mit dem lokalen DNSSEC und delegiert nicht an einen DoH-Lieferanten.
Auch `.onion` by `DNSPort` (ohne Dritte).
- **Tatsächliche Profilverpflichtung `privacy`**: Unbound führt Konsultationen mit
root, TLD und autoritative direkt durch **`53/UDP` in clear (ohne Tor)**,
damit **Ihr IAPA- und Zwischennetzwerk die konsultierten Namen** beobachten kann
(teilweise abgeschwächt durch `qname-minimisation`) Wenn Ihre Priorität zu verbergen ist
Konsultationen mit Ihrem IAPA, verwenden Sie das **`tor`** Profil. Wenn Ihre Priorität ist zu vermeiden
Konzentrierte DoH Lösungen, verwenden **`privacy`**. Die Veränderung ist reversibel.

## 3. Der AI-Sentinel sendet Domains an Google (`full`-Modus)

`ai_dns_guard.js` Überprüfen Sie die API von Gemini, um zu bestätigen, ob eine Domain
Das ist schlecht. Im `full` **-Modus verlässt die verdächtige Domäne das**-Gerät. Das ist er.
größeres Design-Engagement und deshalb gibt es `AI_MODE`:

| Modus | Was gesendet wurde | Wann zu verwenden |
|---|---|---|
| `off` | Nichts. | Maximale Privatsphäre nur lokale Heuristiken |
| `aggregate` (standardmäßig) | Hash mit Spitzensalz, Entropie und Beacon-Statistik | Tägliche Verwendung |
| `local` | Nichts. entscheidet über ein lokales Modell bei `127.0.0.1:11434` (Olama) | Wer hat GPU / RAM |
| `full` | Vollständige Domain | Ausscheidung oder maximale Detektion |

- Praktisches Verhalten: beim `aggregate`-Modell kann auch keine Domain sehen
Dass die Erfolgsquote sinkt. Es wird durch lokale Regeln kompensiert. mit `AI_USE_TOR=1`
(Standard-Asset), Geminis Anfragen kommen von Tor SOCKS5 (`9050`)
im *Fail-closed*-Modus, um zu vermeiden, dass Ihre tatsächliche IP Google und die Geheimnisse unter
`config/.env` kann in Ruhe mit `scripts/protect-env-secrets.ps1` kodiert werden
(Windows DPAPI).

## 4. DNSSEC ist abhängig von Upstream

`enable_dnssec: true` macht AdGuard Home Zeichen als schlechte Antworten
ohne gültige Validierung, aber die **-Validierung erfolgt durch den**-Top-Resoler. In
Das `tor`-Profil validiert Quad9 / CloudFlare; Die Brücke sendet nur das Bit DO und
Antworten, ohne sie zu berühren. In der `privacy` Profil, Unbound gültig DNSSEC
lokal von der Wurzel. Prüfung einschließlich: `dnssec-failed.org` sollte
abgelehnt.

## 5. Fumps, die das Fort nicht kontrolliert

- **DoH Browser eigenen**: Chrome, Edge und Firefox können ihre eigenen aktivieren
DoH und überspringen AdGuard. Mitigation bei `scripts/harden-browser-doh.ps1`.
- **** integrierte DNS-Anwendungen: einige Kunden (Spiele, kommerzielles VPN,
einige Sicherheitssoftware) unabhängig lösen. Die Firewall Regeln
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` und
`443` TCP / UDP Port direkt zu bekannten öffentlichen DoH Auflösung
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14` usw.), jedoch nicht
DoH-Dienste unbekannt nach einem beliebigen Proxy oder einer Domäne bei `443`.
- **IPv6**: mit `aaaa_disabled: true` werden durch AAAA auf Kosten von
Aufbrechen von IPv6-only-Diensten. Wenn der IPv6-Stack aktiviert ist, wird das IPv6-DNS
liegt bei `::1` an No-Loopback-Schnittstellen mit IP; mit
`DisabledComponents=255` setzt nur IPv4 und es gibt keine IPv6-Adressen, die
kann durchgesickert sein. Dokumentiert bei `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latenz und Anonymitätskampf

Jede kalte Beratung kreuzt drei Sprünge von Tor, bevor sie DoH erreicht. Messung am
tatsächliche Ausrüstung: 200-500 m kalt, 2-3 m Cache, `google 204` bei 0,2-0,5 g. Ja.
Jemand verspricht "Momentan und anonym DNS", sie liegen bei einem von ihnen.

## 7. Kein Schutz vor einem engagierten Gastgeber

Wenn es Malware mit Administratorrechten gibt, **kann** Abschalten des
Watch Dog, Firewall Regeln und Service: Ein Administrator hat den letzten
Wort. Diese Festung schützt das **DNS Kap**, ersetzt keinen EDR.

- Mitigation implementiert (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`),
`integrity-check.ps1`: Ungelesene ACL, automatische Wiederherstellung von
Dienstleistungen, Watch Dog mit Wiederholung alle 5 Minuten, Wache alle 10 Minuten,
Eingehende Regeln und manifestieren SHA256 mit Wiederherstellung. Loan Up und Close
triviale Wege; Er stoppt einen Angreifer nicht mit vollständiger Kernelkontrolle.
- `scripts/harden-network-protocols.ps1` deaktiviert LLMNR, NetBIOS über TCP / IP,
WPAD und SMBv1: Close Name Poisoning und NTLM Relais an das LAN.
Es schützt nicht, wenn der Router engagiert ist.
- **Passive Überwachung mit Snort-IDs (`scripts/setup-snort.ps1`)**: erkennt
Scans, SSH / RDP-Zugriffe, DNS / DoT und Traffic mDNS / LLMNR / WPAD bei
Ein physischer Adapter, aber **arbeitet im passiven IDS-Modus (Alert, blockiert nicht inline)**
bei Wi-Fi ohne *Monitor Mode*, Firmware 802.11 Traffic Unicast zwischen
andere LAN-Ausrüstung und Verkehr `127.0.0.1` zirkuliert durch `\Device\NPF_Loopback`.
- Was der Kern bringt: Der Sentinel erkennt DGA und Beaconing und Failsafe
Halte einen Sturz davon ab, dein Netz zu brechen.

## 8. Bekannte Nebenwirkungen

- `SharedAccess` deaktiviert (notwendig für freien Port 53) * * Port brechen
Windows Mobile Access Point * *. Das USB-Tipping bleibt funktionsfähig.
- Captive Portale (Hotels, Flughäfen, Universitätscampus) und VPNs
Inkompatibel mit `:53` / *Kill-Switch* Blockade kann das Netzwerk bis zu
Temporäre Pause der Festung (Überwachungsaufgaben + `scripts/failsafe-dns.ps1 -Restore`)
Überprüfen Sie das Schritt-für-Schritt-Verfahren bei [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.de.md#nutzung-an-universitäten-arbeitsplätzen-und-mit-vpn).
- Wenn `safe_search` aktiviert ist, werden Suchanfragen durch Design durchgesickert.

## 9. Rechtlicher Anwendungsbereich

Diese Software verhindert Zensur und schützt die Privatsphäre von DNS. Die Verwendung von
In einigen Ländern ist die
Netzwerkkontrollen sind geregelt. Keine Sicherheiten angeboten: Siehe `LICENSE`.
