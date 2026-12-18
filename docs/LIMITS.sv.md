# Vad denna fästning INTE skyddar

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Dokument för teknisk ärlighet. Om något här förvånar dig har README lovat mer än
programvaran kan ge. Varje gräns anger den åtgärd som finns i repositoriet idag.

## 1. Slutmålet ser dig fortfarande

Tor döljer din IP för resolvern och mellanliggande noder, men **webbplatsen du
ansluter till identifierar dig likadant**: inloggad session, cookies,
webbläsarens fingeravtryck, tidszon, språk. Om du öppnar din e-post via Tor vet
e-posten vem du är.

- Åtgärd: `scripts/harden-browser-privacy.ps1` aktiverar
  `privacy.resistFingerprinting` i Firefox (enhetligt fingeravtryck, UTC och
  en-US), isolerar cookies och stänger av WebRTC; Chrome/Edge blockerar
  tredjepartscookies. Ändå **identifierar en inloggad session dig**: använd en
  profil utan konton för surf och en annan för e-post.

## 2. DoH-resolvern ser dina frågor (och `privacy` visar dem för ISP:n)

Standardprofilen `tor` skickar DNS till **Quad9 (`9.9.9.9`/`149.112.112.112`)**
med **Cloudflare (`1.1.1.1`/`1.0.0.1`)** som reserv, via DoH genom den lokala
bryggan och Tor (*EDNS0 Padding* RFC 8467 i block om 128 byte, utan egen
`User-Agent`-rubrik och med `IsolateSOCKSAuth`-rotation; kan bara ställas in mot
Quad9 via `DOH_UPSTREAMS` eller `--upstream`). Quad9/Cloudflare ser inte din
riktiga IP och kopplar inte lätt ihop långa sessioner, men de ser de domäner som
frågas i den kretsen. Bryggan löser inga namn utanför Tor och har ingen direkt
reservväg: faller den, misslyckas DNS stängt.

- Åtgärd mot DoH-tredje parter: profilen `privacy` med **egen rekursiv Unbound**
  (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), som löser från
  roten med lokal DNSSEC och inte delegerar till någon DoH-leverantör. Även
  `.onion` via `DNSPort` (utan tredje parter).
- **Verklig kompromiss i `privacy`**: Unbound skickar frågorna till roten, TLD:er
  och auktoritativa servrar direkt över **`53/UDP` i klartext (utan Tor)**, så
  **din ISP och mellannätet kan se de efterfrågade namnen** (delvis mildrat av
  `qname-minimisation`). Om prioriteten är att dölja frågorna för ISP:n, använd
  **`tor`**; om prioriteten är att undvika centraliserade DoH-resolvers, använd
  **`privacy`**. Bytet är reversibelt.

## 3. AI-vakten skickar domäner till Google (läge `full`)

`ai_dns_guard.js` frågar Gemini API om en domän är skadlig. I läge `full`
**lämnar den misstänkta domänen datorn**. Det är designens största kompromiss,
därför finns `AI_MODE`:

| Läge | Vad som skickas | När du använder det |
|---|---|---|
| `off` | Inget | Maximal integritet; bara lokala heuristiker |
| `aggregate` (standard) | Saltad hash av apex, entropi och beacon-statistik | Daglig användning |
| `local` | Inget; en lokal modell avgör på `127.0.0.1:11434` (Ollama) | Den som har GPU/RAM |
| `full` | Hela domänen | Felsökning eller maximal detektion |

- Praktisk följd: i `aggregate` kan modellen inte se domänen, så träfffrekvensen
  sjunker. Det kompenseras med lokala regler. Med `AI_USE_TOR=1` (på som
  standard) går Gemini-anropen via Tor SOCKS5 (`9050`) i *fail-closed*-läge så att
  din riktiga IP inte visas för Google, och hemligheterna i `config/.env` kan
  krypteras i vila med `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. DNSSEC beror på upstream

`enable_dnssec: true` gör att AdGuard Home markerar svar utan giltig validering
som misslyckade, men **valideringen görs av resolvern ovanför**. I profilen `tor`
validerar Quad9/Cloudflare; bryggan vidarebefordrar bara DO-biten och svaren utan
att ändra dem. I profilen `privacy` validerar Unbound DNSSEC lokalt från roten.
Kontroll som ingår: `dnssec-failed.org` måste avvisas.

## 5. Läckage som fästningen inte kontrollerar

- **Webbläsarens egen DoH**: Chrome, Edge och Firefox kan slå på egen DoH och gå
  förbi AdGuard. Åtgärd i `scripts/harden-browser-doh.ps1`.
- **Program med inbyggd DNS**: vissa klienter (spel, kommersiella VPN, en del
  säkerhetsprogram) löser själva. Brandväggsreglerna blockerar `53/UDP`,
  `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` och port `443` TCP/UDP
  direkt till kända publika DoH-resolvers (`1.1.1.1`, `8.8.8.8`, `9.9.9.9`,
  `94.140.14.14` m.fl.), men täcker inte okända DoH-tjänster bakom proxy eller
  godtycklig domän på `443`.
- **IPv6**: med `aaaa_disabled: true` undviks AAAA-läckage, till priset av att
  tjänster som bara kör IPv6 slutar fungera. Är IPv6-stacken aktiv sätts IPv6-DNS
  till `::1` på icke-loopback-gränssnitt med IP; med `DisabledComponents=255`
  konfigureras bara IPv4 och det finns inga IPv6-adresser som kan läcka.
  Dokumenterat i `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latens och anonymitet krockar

Varje kall fråga går tre Tor-hopp innan den når DoH. Mätt på en riktig dator:
200-500 ms kallt, 2-3 ms från cache, `google 204` på 0,2-0,5 s. Den som lovar
”omedelbar och anonym DNS” ljuger om en av de två.

## 7. Inget skydd mot en komprometterad värd

Finns skadlig kod med administratörsrättigheter **kan den** stänga av watchdog,
brandväggsregler och tjänsten: en administratör har sista ordet. Fästningen
skyddar **DNS-lagret**, den ersätter inte ett EDR.

- Åtgärd som är införd (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): skrivskyddad ACL, automatisk återställning av tjänster,
  watchdog var 5:e minut, väktare var 10:e minut, inkommande regler och SHA256-
  manifest med återställning. Det höjer kostnaden och stänger enkla vägar; det
  stoppar inte en angripare med full kontroll över kärnan.
- `scripts/harden-network-protocols.ps1` stänger av LLMNR, NetBIOS över TCP/IP,
  WPAD och SMBv1: det stänger namnförgiftning och NTLM-relay i LAN. Det skyddar
  inte om routern är komprometterad.
- **Passiv kontroll med Snort IDS (`scripts/setup-snort.ps1`)**: upptäcker
  skanningar, SSH/RDP-åtkomst, DNS/DoT-läckage och mDNS/LLMNR/WPAD-trafik på den
  fysiska adaptern, men **kör i passivt IDS-läge (larmar, blockerar inte inline)**;
  i Wi-Fi utan *Monitor Mode* kastar 802.11-firmware unicast mellan andra datorer
  i LAN, och `127.0.0.1`-trafik går via `\Device\NPF_Loopback`.
- Vad kärnan ger: vakten upptäcker DGA och beaconing, och failsafe hindrar att ett
  fel lämnar dig utan nät.

## 8. Kända biverkningar

- Avstängt `SharedAccess` (nödvändigt för att frigöra port 53) **bryter Windows
  mobila hotspot**. USB-tethering fungerar fortfarande.
- Captive portals (hotell, flygplatser, universitet) och VPN som inte klarar
  `:53`-blockering / *Kill-Switch* kan bryta nätet tills fästningen pausas
  tillfälligt (övervakningsuppgifter + `scripts/failsafe-dns.ps1 -Restore`); se
  stegen i
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.sv.md#användning-på-universitet-på-jobbet-och-med-vpn).
- Med `safe_search` på blir sökningarna filtrerade enligt design.

## 9. Juridisk ram

Programvaran undviker censur och skyddar DNS-integritet. Användningen är den
installerandes ansvar, och i vissa länder regleras kringgående av nätkontroller.
Ingen garanti ges: se `LICENSE`.
