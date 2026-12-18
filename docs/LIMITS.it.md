# Questo non protegge questa fortezza

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Un documento di onestà tecnica. Se qualcosa qui ti sorprende, Readme ti prende.
venduto più che il software può dare. Ogni limite include la mitigazione
disponibile oggi presso il repository.

## 1. La destinazione finale continua a vederti

Tor nasconde il tuo IP dal risolutore e dal centro, ma * * *
Che si ottiene collegato si identifica come * *: login, cookie, impronte digitali
browser, fuso orario, lingua. Se entri nella tua email con Tor, l'email sa
chi sei.

- Mitigazione: `scripts/harden-browser-privacy.ps1` attivato
`privacy.resistFingerprinting` in Firefox (impronta digitale uniforme, fuso orario)
UTC e lingua a -US), isola i cookie e disattiva WebRTC. Chrome / blocco bordo
cookie di terze parti. Ancora, **una sessione iniziale ti identifica**: uso
senza account di navigazione e un profilo diverso per posta.

## 2. Il risolettore DoH vede le vostre richieste (e `privacy` li espone a IAPA)

Il profilo predefinito `tor` invia DNS a **Quad9 (`9.9.9.9` / `149.112.112.112`)**
con schienale **Cloudflare (`1.1.1.1` / `1.0.0.1`)** di DoH tramite ponte locale
e Tor (con *EDNS0 pavimentazione* RFC 8467 in blocchi 128 byte senza intestazione)
`User-Agent` unica e rotazione `IsolateSOCKSAuth` configurabile solo a Quad9 da
`DOH_UPSTREAMS` o `--upstream`). Quad9 / Cloudfrare non vedere il tuo IP o il link effettivo
sessioni lunghe facili ma osservano i domini consultati a questo
circuito. Il ponte non risolve i nomi al di fuori di Tor e non usa i fallback diretti: Si'.
E' morto, il DNS e' chiuso.

- mitigazione di terze parti DoH: Profilo `privacy` con * * Unbound recursive
* * (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), che
dalla radice con DNSSEC locale e non delegare a qualsiasi fornitore DoH.
Anche `.onion` di `DNSPort` (senza terzi).
- **Impegno effettivo del profilo `privacy`**: Unbound condurre consultazioni con
la radice, TLD e autorevole direttamente da **`53/UDP` in chiaro (senza Tor)**,
in modo che **la tua IAPA e la rete intermedia possano osservare i nomi consultati**
(in particolare attenuato da `qname-minimisation`Se la tua priorita' e' nasconderti
consultazioni con il tuo IAPA, utilizza il profilo **`tor`**. se la tua priorità è evitare
Soluzioni DoH concentrate, utilizzare **`privacy`**. Il cambiamento e' reversibile.

## 3. L'AI sentinel invia domini a Google (modalità `full`)

`ai_dns_guard.js` Controlla l'API di Gemini per confermare se un dominio è
Non va bene. In modalità `full` **il dominio sospetto lascia l'apparecchiatura**. E' lui.
maggiore impegno di progettazione e per questo esiste `AI_MODE`:

| Modalità | Cosa è stato mandato | Quando usare |
|---|---|---|
| `off` | Niente. | Massima privacy euristica locale solo |
| `aggregate` (per impostazione predefinita) | Hash con sale di apex, entropia e statistiche del faro | Uso quotidiano |
| `local` | Niente. decide un modello locale a `127.0.0.1:11434` (Olama) | Chi ha GPU / RAM |
| `full` | Dominio completo | Depurazione o rilevamento massimo |

- Comportamento pratico: al modello `aggregate` non può vedere il dominio
Che il tasso di successo scenda. E' compensata dalle regole locali. con `AI_USE_TOR=1`
Le richieste di Gemini provengono da Tor SOCKS5 (`9050`)
in modalità *Fail-closed* per evitare di esporre il tuo IP effettivo a Google e i segreti a
`config/.env` può essere codificato a riposo con `scripts/protect-env-secrets.ps1`
(Windows DPAPI).

## 4. DNSSEC dipende da upstream

`enable_dnssec: true` rende il marchio AdGuard Home come risposte negative
senza validazione valida, ma la validazione **è fatta dal risolettore superiore**. In
Il profilo `tor` vale Quad9 / CloudFlare; il ponte invia solo il bit DO e
risposte senza toccarle. Nel profilo `privacy`, Unbound valida DNSSEC
locale dalla radice. Test compreso: `dnssec-failed.org` dovrebbe essere
respinta.

## 5. Fumps che il forte non controlla

- **DoH browser's own**: Chrome, Edge e Firefox possono attivare il proprio
DoH e saltare AdGuard. Mitigazione a `scripts/harden-browser-doh.ps1`.
- Applicazioni DNS integrate ****: alcuni clienti (giochi, VPN commerciale,
alcuni software di sicurezza) risolvere in modo indipendente. Le regole del firewall
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e
`443` TCP / UDP porta direttamente alla nota risoluzione DoH pubblica
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, ecc.) ma non coprire
Servizi DoH sconosciuti dopo un proxy o un dominio arbitrario a `443`.
- **IPv6**: con `aaaa_disabled: true` sono evitati trapelati da AAAA a scapito di
la rottura dei servizi IPv6. Se la pila IPv6 è attivata, il DNS IPv6 sarà
si trova a `::1` in interfacce no-loopback con IP; con
`DisabledComponents=255` imposta solo IPv4 e non ci sono indirizzi IPv6 che
può essere trapelato. Documentato a `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Lotta contro la latenza e l'anonimato

Ogni consultazione fredda attraversa tre salti di Tor prima di raggiungere DoH. Misurazione
attrezzature reali: 200-500 m freddo, 2-3 m cache, `google 204` a 0.2-0,5 g. Si'.
Qualcuno promette "Dunp DNS instantaneo e anonimo", sta mentendo in uno di loro.

## 7. Nessuna protezione da un host impegnato

Se ci sono malware con privilegi di amministratore, **può** spegnere il
guardare cane, regole firewall e servizio: un amministratore ha l'ultimo
parola. Quella fortezza protegge il mantello DNS ****, non sostituisce un EDR.

- Mitigazione implementata (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`): ACL non letto, recupero automatico da
servizi, guarda cane con ripetizione ogni 5 minuti, guardia ogni 10 minuti,
Regole in arrivo e manifesto SHA256 con restauro. Unisciti e chiudi
percorsi triviali; Non ferma un aggressore con il controllo completo del kernel.
- `scripts/harden-network-protocols.ps1` disattiva LLMNR, NetBIOS su TCP / IP,
WPAD e SMBv1: l'avvelenamento del nome vicino e relè NTLM alla LAN.
Non protegge se il router è impegnato.
- **Monitoraggio passivo con ids Snort (`scripts/setup-snort.ps1`)**: rileva
scansioni, accessi SSH / RDP, DNS / DoT e traffico mDNS / LLMNR / WPAD a
Un adattatore fisico ma **opera in modalità IDS passiva (alert, non blocca in linea)**
a Wi-Fi senza *Monitor Mode*, firmware 802.11 scarto traffico unicast tra
altre apparecchiature LAN e traffico `127.0.0.1` circola attraverso `\Device\NPF_Loopback`.
- Cosa porta il nucleo: Il sentinel rileva DGA e beaconing, e Failsafe
Tenga a cadere dalla rottura della rete.

## 8. Effetti collaterali noti

- `SharedAccess` disabilitato (necessario al porto libero 53) * * porto di rottura
Punto di accesso mobile di Windows * *. La mappatura USB continua a funzionare.
- portali prigionieri (hotel, aeroporti, campus universitario) e VPN
incompatibile con il blocco `:53` / *Kill-Switch* può tagliare la rete fino a
Pausing temporaneo della fortezza (attività di monitoraggio + `scripts/failsafe-dns.ps1 -Restore`)
Controlla la procedura passo dopo passo a [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.it.md#utilizzare-presso-università-luoghi-di-lavoro-e-con-vpn).
- Con `safe_search` attivato, le ricerche sono trapelate dal design.

## 9. Ambito giuridico

Questo software impedisce la censura e protegge la privacy DNS. L'uso di
e in alcuni paesi l'eludere
i controlli di rete sono regolati. Nessuna garanzia offerta: Vedi `LICENSE`.
