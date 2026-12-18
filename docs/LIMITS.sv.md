# Det skyddar inte denna fästning

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Ett dokument av teknisk ärlighet. Om något här överraskar dig, har Readme dig.
Säljs mer än programvaran kan ge. Varje gräns inkluderar begränsning
tillgänglig idag på förvaret.

## 1. Den slutliga destinationen ser dig

Tor döljer din IP från resoler och mellanhänder men *
Att du blir ansluten identifierar dig som *: Inloggning, cookies, fingeravtryck
webbläsare, tidszon, språk. Om du kommer in i ditt e-postmeddelande med Tor vet e-postmeddelandet
Vem du är.

- Mitigation: `scripts/harden-browser-privacy.ps1` aktiverad
`privacy.resistFingerprinting` i Firefox (uniform fingeravtryck, tidszon)
UTC och språk på -US), isolerar cookies och inaktiverar WebRTC. Chrome / Edge block
tredjepartscookies. Ändå identifierar **en första session dig**: Användning
utan konton för surfning och en annan profil för post.

## 2. DoH resoler ser dina förfrågningar (och `privacy` avslöjar dem för IAPA)

Standard `tor`-profilen skickar DNS till **Quad9 (`9.9.9.9` / `149.112.112.112`)**
med ryggstöd **Cloudflare (`1.1.1.1` / `1.0.0.1`)** av DoH genom lokal bro
och Tor (med *EDNS0 beläggning* RFC 8467 i 128 byte block utan rubrik)
`User-Agent` unik och `IsolateSOCKSAuth` rotation konfigurerbar endast till Quad9 av
`DOH_UPSTREAMS` eller `--upstream`). Quad9 / Cloudfrare ser inte din faktiska IP eller länk
enkla långa sessioner, men de observerar de domäner som rådfrågas på det
krets. Bron löser inte namn utanför Tor och använder inte direkt nedgång: Ja.
Han är nere, DNS är stängd.

- tredjepartsbegränsning DoH: `privacy`-profil med ** Unbound-rekursiv
egen ** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), som
från roten till lokala DNSSEC och delegerar inte till någon DoH-leverantör.
`.onion` av `DNSPort` (utan tredje part).
- **Actual profil engagemang `privacy`**: Unbound bedriver samråd med
roten, TLD och auktoritativ direkt av **`53/UDP` i klar (utan Tor)**,
så att **din IAPA och mellannätverk kan observera namnen konsulterade**
(delvis dämpad av `qname-minimisation`) Om din prioritet är att dölja
Samråd med din IAPA, använd **`tor`**-profilen. om din prioritet är att undvika
Koncentrerade DoH lösningar, använd **`privacy`**. Förändringens reversibla.

## 3. AI-sedinel skickar domäner till Google (`full`-läge)

`ai_dns_guard.js` Kontrollera Geminis API för att bekräfta om en domän är
Det är dåligt. I `full` **läge den misstänkta domänen lämnar** utrustning. Det är han.
större designåtagande och det är därför `AI_MODE` finns:

| Mode | Vad har skickats | När man ska använda |
|---|---|---|
| `off` | Inget. | Maximal integritet lokal heuristik endast |
| `aggregate` (som standard) | Hash med apex salt, entropi och beacon statistik | Daglig användning |
| `local` | Inget. bestämmer en lokal modell på `127.0.0.1:11434` (Olama) | Den som har GPU / RAM |
| `full` | Full domän | Depuration eller maximal detektion |

- Praktiskt beteende: `aggregate`-modellen kan inte se domänen också
Att framgångsgraden går ner. Det kompenseras av lokala regler. med `AI_USE_TOR=1`
(standardtillgång), Geminis begäran kommer från Tor SOCKS5 (`9050`)
i *Fail-closed* läge för att undvika att exponera din faktiska IP till Google och hemligheterna på
`config/.env` kan kodas i vila med `scripts/protect-env-secrets.ps1`
(Windows DPAPI).

## 4. DNSSEC beror på uppströms

`enable_dnssec: true` gör AdGuard Home-märket som dåliga svar
Utan giltig validering, men **validering görs av** top resoler. Inom
`tor`-profilen bekräftar Quad9 / CloudFlare; bron skickar bara biten DO och
Svar utan att röra dem. I `privacy`-profilen, Unbound giltig DNSSEC
lokal från roten. Test inklusive: `dnssec-failed.org` bör vara
förkastade.

## 5. Fumps som fortet inte kontrollerar

- **DoH webbläsarens egen**: Chrome, Edge och Firefox kan aktivera sin egen
DoH och hoppa över AdGuard. Mitigation på `scripts/harden-browser-doh.ps1`.
- **** inbäddade DNS-program: Vissa kunder (spel, kommersiell VPN,
vissa säkerhetsprogram) lösa självständigt. Brandväggsreglerna
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` och
`443` TCP / UDP-port direkt till känd offentlig DoH-upplösning
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.) men täcker inte
DoH tjänster okända efter en godtycklig proxy eller domän på `443`.
- **IPv6**: `aaaa_disabled: true` undviks läckt av AAA på bekostnad av
bryta upp IPv6-bara tjänster. Om IPv6-högen aktiveras kommer IPv6 DNS att
lägger på `::1` vid gränssnitt utan loopback med IP; med
`DisabledComponents=255` ställer bara IPv4 och det finns inga IPv6-adresser som
kan läckas. Dokumenterad på `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. latens och anonymitet slåss

Varje kallt samråd korsar tre språng av Tor innan du når DoH. Mätning på
faktisk utrustning: 200-500 m kall, 2-3 m cache, `google 204` vid 0,2-0,5 g. Ja.
Någon lovar "Omedelbart och anonymt DNS", de ligger på en av dem.

## 7. Inget skydd från en engagerad värd

Om det finns skadlig kod med administratörsprivilegier kan **stänga av**
Se hund, brandväggsregler och service: en administratör har den sista
Ord. Den fästningen skyddar **DNS cape**, ersätter inte en EDR.

- Mitigation implementerad (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`: Unread ACL, automatisk återhämtning från
Tjänster, titta på hund med upprepa var 5: e minut, vakta var 10:e minut.
Inkommande regler och uppenbara SHA256 med restaurering. Loan up och close
triviala vägar; Han stoppar inte en angripare med fullständig kärnkontroll.
- `scripts/harden-network-protocols.ps1` inaktiverar LLMNR, NetBIOS om TCP / IP,
WPAD och SMBv1: nära namnförgiftning och NTLM reläer till LAN.
Det skyddar inte om routerns begångna.
- **Passiv övervakning med Snort ids (`scripts/setup-snort.ps1`)**: Detekterar
skannar, SSH / RDP tillgångar, DNS / DoT och trafik mDNS / LLMNR / WPAD på
En fysisk adapter men **fungerar i passiv IDS-läge (alert, blockerar inte inline)**
på Wi-Fi utan *Monitor Mode*, firmware 802.11 kassera trafiken unicast mellan
annan LAN-utrustning och trafik `127.0.0.1` cirkulerar genom `\Device\NPF_Loopback`.
- Vad kärnan ger: Den sentinel detekterar DGA och beaconing, och Failsafe
Håll ett fall från att bryta ditt nät.

## 8. Kända biverkningar

- `SharedAccess` inaktiverad (nödvändigt till fri port 53) ** rasterport
Windows mobil åtkomstpunkt ** USB-tippningen fungerar fortfarande.
- fångna portaler (hotell, flygplatser, universitetscampus) och VPN
Inkompatibel med `:53` / *Kill-Switch* blockad kan skära nätverket upp till
Tillfällig pausning av fästningen (övervakningsuppgifter + `scripts/failsafe-dns.ps1 -Restore`)
Kontrollera steg-för-steg-proceduren på [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.sv.md#använd-på-universitet-arbetsplatser-och-med-vpn).
- Med `safe_search` aktiverad läcks sökningar av design.

## 9. Rättslig omfattning

Denna programvara förhindrar censur och skyddar DNS integritet. Användningen av
i vissa länder elude
Nätverkskontroller regleras. Ingen säkerhet som erbjuds: Se `LICENSE`.
