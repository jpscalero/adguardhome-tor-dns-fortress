# Hotmodell

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Tillgångar att skydda

| Tillgång | Var den finns | Påverkan vid läcka |
|---|---|---|
| Lösenord till AdGuard-panelen | `config/.env` | Full kontroll över nätverkets DNS |
| API-nyckel för Gemini | `config/.env` | Kostnader och frågor i ditt namn |
| Salt för domänhashar | `data/ai_salt.txt` | Ordboksåterställning av skickade hashar |
| Frågehistorik | `data/`, `logs/` | Fullständig surfprofil |
| Publik IP | Utanför datorn | Identitetskorrelation |

## Motståndare

| Motståndare | Förmåga | Vad fortet gör |
|---|---|---|
| ISP med DPI | Ser metadata, kan blockera via SNI/DNS | DoH över Tor + GoodbyeDPI |
| Tredjepartsresolver | Ser frågor om den används i klartext | Profil `tor`: Quad9 DoH via den lokala bryggan och SOCKS5 (utan direktanslutning); profil `privacy`: egen rekursiv Unbound |
| Lokal skadlig kod utan behörighet | Läser användarens filer, startar processer | ACL för `.env`, brandväggsregler, sentinel |
| Lokal skadlig kod med administratör | Allt | ACL, återställning av tjänster, watchdog med upprepning, väktare, SHA256-integritet och ingående brandvägg. **Inte oövervinnerligt**: se `LIMITS.md` |
| Besökt webbplats | Ser session, cookies, fingerprint | Enhetligt fingerprint (RFP), isolerade cookies och WebRTC av; en inloggad session identifierar fortfarande |
| Paketerad systemapp | Läser filer med ärvd ACL | SID `S-1-15-3-...` tas bort från `.env` |
| LAN-spaning eller DNS-läckor | Nmap-skanning, SSH/RDP, WPAD, mDNS/LLMNR eller `:53`/`:853`-läcka | Härdning av LLMNR/NBT-NS/WPAD + passiv Snort IDS-detektering (`config/local.rules`) med hastighetsbegränsat larm via Tor |
| Nätverksobservatör i byggnaden | Trafikmönster | Tor-padding; latens går inte att dölja |

## Projektets egen attackyta

1. **Schemalagda uppgifter med SYSTEM**: kör PowerShell från en fast sökväg. Om
   en användare utan behörighet kan skriva i `C:\AdGuardHome` kan den eskalera.
   Åtgärd: installera i en sökväg med administratörs-ACL.
2. **`.vbs`/`.cmd`-startare**: löser relativa sökvägar; en `.cmd` placerad
   bredvid startaren skulle köras. Åtgärd: prioritet för absoluta sökvägar och
   kontroll att filen finns före körning.
3. **Lokalt API i AdGuard Home**: lyssnar på `127.0.0.1` med Basic Auth. Varje
   lokal process som läser `.env` styr DNS. Åtgärd: begränsad ACL.
4. **Sentinel**: den enda komponenten som talar med Internet utanför Tor.
   Åtgärd: `AI_MODE=aggregate` som standard, `off` för noll utgångar och `local`
   för Ollama.
5. **`icacls /restore`**: om ACL-säkerhetskopian manipuleras kan åtkomsten utökas.
   Åtgärd: kopian ligger i `C:\AdGuardHome\config` med samma
   mappskydd.

## Antaganden

- Datorn är inte komprometterad med administratörsbehörighet.
- Användaren installerar från ett administratörskonto och delar inte kontot.
- Binärfilerna för AdGuard Home och Tor kommer från officiella källor.
- Systemklockan är korrekt (DNSSEC och TLS beror på den).

## Utanför omfattningen

- Anonymitet gentemot den besökta webbplatsen.
- Skydd mot en global motståndare som korrelerar trafik vid Tor-nätverkets
  ändar (ända-till-ända-attack).
- Censur som samtidigt blockerar Tor, DoH och GoodbyeDPI: i det scenariot måste
  bridges användas (`config/torrc.template`).
