# Was diese Festung NICHT schützt

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Dokument für technische Ehrlichkeit. Wenn Sie hier etwas überrascht, hat die
README mehr versprochen, als die Software leisten kann. Jede Grenze nennt die
Gegenmaßnahme, die heute im Repository verfügbar ist.

## 1. Das Ziel sieht Sie weiterhin

Tor verbirgt Ihre IP vor dem Resolver und den Zwischenknoten, aber **die Website,
die Sie besuchen, erkennt Sie trotzdem**: angemeldete Sitzung, Cookies,
Browser-Fingerabdruck, Zeitzone, Sprache. Wenn Sie Ihr E-Mail-Konto über Tor
öffnen, weiß das Konto, wer Sie sind.

- Gegenmaßnahme: `scripts/harden-browser-privacy.ps1` aktiviert
  `privacy.resistFingerprinting` in Firefox (einheitlicher Fingerabdruck,
  Zeitzone UTC, Sprache en-US), isoliert Cookies und deaktiviert WebRTC;
  Chrome/Edge blockieren Cookies von Drittanbietern. Trotzdem **identifiziert
  eine angemeldete Sitzung Sie**: nutzen Sie ein Profil ohne Konten zum Surfen
  und ein anderes für E-Mail.

## 2. Der DoH-Resolver sieht Ihre Abfragen (und `privacy` zeigt sie dem ISP)

Das Standardprofil `tor` sendet DNS an **Quad9 (`9.9.9.9`/`149.112.112.112`)**
mit **Cloudflare (`1.1.1.1`/`1.0.0.1`)** als Ausweichweg, per DoH über die lokale
Brücke und Tor (*EDNS0 Padding* RFC 8467 in 128-Byte-Blöcken, ohne eigenen
`User-Agent`-Header und mit `IsolateSOCKSAuth`-Rotation; nur auf Quad9
einstellbar über `DOH_UPSTREAMS` oder `--upstream`). Quad9/Cloudflare sehen Ihre
echte IP nicht und verknüpfen lange Sitzungen nicht leicht, sehen aber die
abgefragten Domains in diesem Circuit. Die Brücke löst keine Namen außerhalb von
Tor auf und nutzt keinen direkten Ausweichweg: fällt sie aus, schlägt DNS
geschlossen fehl.

- Gegenmaßnahme gegen DoH-Dritte: Profil `privacy` mit **eigenem rekursiven
  Unbound** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), das
  von der Wurzel mit lokalem DNSSEC auflöst und an keinen DoH-Anbieter
  delegiert. Auch `.onion` über `DNSPort` (ohne Dritte).
- **Echter Kompromiss des Profils `privacy`**: Unbound stellt die Abfragen an
  Wurzel, TLD und Autoritäten direkt per **`53/UDP` im Klartext (ohne Tor)**,
  daher **können Ihr ISP und das Zwischennetz die abgefragten Namen sehen**
  (teilweise gemildert durch `qname-minimisation`). Wenn Ihre Priorität ist, die
  Abfragen vor dem ISP zu verbergen, nutzen Sie **`tor`**; wenn Ihre Priorität
  ist, konzentrierte DoH-Resolver zu vermeiden, nutzen Sie **`privacy`**. Der
  Wechsel ist umkehrbar.

## 3. Der AI-Wächter sendet Domains an Google (Modus `full`)

`ai_dns_guard.js` fragt die Gemini-API, um zu bestätigen, ob eine Domain bösartig
ist. Im Modus `full` **verlässt die verdächtige Domain den Rechner**. Das ist der
größte Kompromiss des Designs, deshalb gibt es `AI_MODE`:

| Modus | Was gesendet wird | Wann nutzen |
|---|---|---|
| `off` | Nichts | Maximale Privatsphäre; nur lokale Heuristiken |
| `aggregate` (Standard) | Gesalzener Hash des Apex, Entropie und Beacon-Statistik | Täglicher Einsatz |
| `local` | Nichts; ein lokales Modell entscheidet auf `127.0.0.1:11434` (Ollama) | Wer GPU/RAM hat |
| `full` | Vollständige Domain | Fehlersuche oder maximale Erkennung |

- Praktische Folge: in `aggregate` kann das Modell die Domain nicht sehen, daher
  sinkt die Trefferquote. Lokale Regeln gleichen das aus. Mit `AI_USE_TOR=1`
  (standardmäßig aktiv) laufen die Gemini-Aufrufe über Tor SOCKS5 (`9050`) im
  *fail-closed*-Modus, damit Ihre echte IP nicht zu Google geht, und die
  Geheimnisse in `config/.env` können mit `scripts/protect-env-secrets.ps1`
  (Windows DPAPI) verschlüsselt werden.

## 4. DNSSEC hängt vom Upstream ab

`enable_dnssec: true` sorgt dafür, dass AdGuard Home Antworten ohne gültige
Validierung als fehlerhaft markiert, aber **die Validierung macht der Resolver
darüber**. Im Profil `tor` validieren Quad9/Cloudflare; die Brücke leitet nur das
DO-Bit und die Antworten unverändert weiter. Im Profil `privacy` validiert
Unbound DNSSEC lokal von der Wurzel. Enthaltene Prüfung: `dnssec-failed.org` muss
abgelehnt werden.

## 5. Lecks, die die Festung nicht kontrolliert

- **Eigener DoH des Browsers**: Chrome, Edge und Firefox können ihren eigenen DoH
  aktivieren und AdGuard umgehen. Gegenmaßnahme in
  `scripts/harden-browser-doh.ps1`.
- **Anwendungen mit eingebautem DNS**: einige Clients (Spiele, kommerzielle VPNs,
  bestimmte Sicherheitssoftware) lösen selbst auf. Die Firewall-Regeln blockieren
  `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` und Port `443`
  TCP/UDP direkt zu bekannten öffentlichen DoH-Resolvern (`1.1.1.1`, `8.8.8.8`,
  `9.9.9.9`, `94.140.14.14` usw.), decken aber keine unbekannten DoH-Dienste
  hinter einem Proxy oder einer beliebigen Domain auf `443` ab.
- **IPv6**: mit `aaaa_disabled: true` werden AAAA-Lecks vermieden, auf Kosten von
  reinen IPv6-Diensten. Ist der IPv6-Stack aktiv, wird IPv6-DNS auf den
  Nicht-Loopback-Schnittstellen mit IP auf `::1` gesetzt; mit
  `DisabledComponents=255` wird nur IPv4 konfiguriert und es gibt keine
  IPv6-Adressen, die lecken können. Dokumentiert in
  `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latenz und Anonymität streiten sich

Jede kalte Abfrage durchläuft drei Tor-Sprünge, bevor sie DoH erreicht. Auf einem
echten Rechner gemessen: 200-500 ms kalt, 2-3 ms aus dem Cache, `google 204` in
0,2-0,5 s. Wer „sofortiges und anonymes DNS“ verspricht, lügt bei einem von
beiden.

## 7. Kein Schutz bei kompromittiertem Host

Gibt es Malware mit Administratorrechten, **kann sie** Watchdog, Firewall-Regeln
und Dienst abschalten: ein Administrator hat das letzte Wort. Diese Festung
schützt die **DNS-Ebene**, sie ersetzt kein EDR.

- Umgesetzte Gegenmaßnahme (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): schreibgeschützte ACL, automatische Wiederherstellung
  der Dienste, Watchdog alle 5 Minuten, Wächter alle 10 Minuten, eingehende
  Regeln und SHA256-Manifest mit Wiederherstellung. Das erhöht den Aufwand und
  schließt triviale Wege; es stoppt keinen Angreifer mit voller Kontrolle über
  den Kernel.
- `scripts/harden-network-protocols.ps1` deaktiviert LLMNR, NetBIOS über TCP/IP,
  WPAD und SMBv1: das schließt Namensvergiftung und NTLM-Relay im LAN. Es schützt
  nicht, wenn der Router kompromittiert ist.
- **Passive Prüfung mit Snort IDS (`scripts/setup-snort.ps1`)**: erkennt Scans,
  SSH/RDP-Zugriffe, DNS/DoT-Lecks und mDNS/LLMNR/WPAD-Verkehr am physischen
  Adapter, arbeitet aber **im passiven IDS-Modus (Warnung, keine Inline-
  Blockierung)**; in Wi-Fi ohne *Monitor Mode* verwirft die 802.11-Firmware
  Unicast-Verkehr zwischen anderen Rechnern im LAN, und `127.0.0.1`-Verkehr
  läuft über `\Device\NPF_Loopback`.
- Was der Kern bringt: der Wächter erkennt DGA und Beaconing, und das Failsafe
  verhindert, dass ein Ausfall Sie ohne Netz lässt.

## 8. Bekannte Nebenwirkungen

- Deaktiviertes `SharedAccess` (nötig, um Port 53 freizugeben) **bricht den
  mobilen Hotspot von Windows**. USB-Tethering funktioniert weiter.
- Captive Portals (Hotels, Flughäfen, Universitätscampus) und VPNs, die mit
  `:53`-Blockierung / *Kill-Switch* nicht umgehen können, können das Netz kappen,
  bis die Festung kurz pausiert wird (Überwachungsaufgaben +
  `scripts/failsafe-dns.ps1 -Restore`); die Schritt-für-Schritt-Anleitung steht in
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.de.md#nutzung-in-universitäten-firmen-und-mit-vpn).
- Mit aktivem `safe_search` sind Suchen designbedingt gefiltert.

## 9. Rechtlicher Rahmen

Diese Software vermeidet Zensur und schützt die DNS-Privatsphäre. Die Nutzung
liegt in der Verantwortung der Person, die sie installiert, und in einigen
Ländern ist die Umgehung von Netzwerkkontrollen geregelt. Es wird keine Garantie
gegeben: siehe `LICENSE`.
