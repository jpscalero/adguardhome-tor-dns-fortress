# Cosa NON protegge questa fortezza

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Documento di onestà tecnica. Se qualcosa qui ti sorprende, il README ti ha
venduto più di quanto il software possa dare. Ogni limite include la mitigazione
disponibile oggi nel repository.

## 1. La destinazione finale ti vede comunque

Tor nasconde il tuo IP al resolver e ai nodi intermedi, ma **il sito a cui ti
colleghi ti identifica lo stesso**: sessione aperta, cookie, impronta del
browser, fuso orario, lingua. Se apri la posta con Tor, la posta sa chi sei.

- Mitigazione: `scripts/harden-browser-privacy.ps1` attiva
  `privacy.resistFingerprinting` in Firefox (impronta uniforme, fuso UTC e lingua
  en-US), isola i cookie e disattiva WebRTC; Chrome/Edge bloccano i cookie di
  terze parti. Anche così, **una sessione aperta ti identifica**: usa un profilo
  senza account per navigare e un altro per la posta.

## 2. Il resolver DoH vede le tue richieste (e `privacy` le espone all'ISP)

Il profilo predefinito `tor` invia il DNS a **Quad9 (`9.9.9.9`/`149.112.112.112`)**
con **Cloudflare (`1.1.1.1`/`1.0.0.1`)** di riserva, via DoH attraverso il ponte
locale e Tor (*EDNS0 Padding* RFC 8467 in blocchi di 128 byte, senza intestazione
`User-Agent` unica e rotazione `IsolateSOCKSAuth`; configurabile solo verso Quad9
con `DOH_UPSTREAMS` o `--upstream`). Quad9/Cloudflare non vedono il tuo IP reale e
non collegano facilmente sessioni lunghe, ma vedono i domini richiesti su quel
circuito. Il ponte non risolve nomi fuori da Tor e non usa fallback diretto: se
cade, il DNS fallisce chiuso.

- Mitigazione contro terze parti DoH: profilo `privacy` con **Unbound ricorsivo
  proprio** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), che
  risolve dalla radice con DNSSEC locale e non delega a nessun fornitore DoH.
  Anche `.onion` tramite `DNSPort` (senza terze parti).
- **Compromesso reale del profilo `privacy`**: Unbound fa le richieste verso
  radice, TLD e autoritativi direttamente su **`53/UDP` in chiaro (senza Tor)**,
  quindi **il tuo ISP e la rete intermedia possono vedere i nomi richiesti**
  (attenuato in parte da `qname-minimisation`). Se la priorità è nascondere le
  richieste all'ISP, usa il profilo **`tor`**; se la priorità è evitare resolver
  DoH concentrati, usa **`privacy`**. Il cambio è reversibile.

## 3. La sentinella AI invia domini a Google (modo `full`)

`ai_dns_guard.js` interroga l'API Gemini per confermare se un dominio è
malevolo. In modo `full` **il dominio sospetto esce dal computer**. È il
compromesso più grande del progetto, per questo esiste `AI_MODE`:

| Modo | Cosa viene inviato | Quando usarlo |
|---|---|---|
| `off` | Nulla | Massima privacy; solo euristiche locali |
| `aggregate` (predefinito) | Hash con sale dell'apex, entropia e statistiche di beacon | Uso quotidiano |
| `local` | Nulla; decide un modello locale su `127.0.0.1:11434` (Ollama) | Chi ha GPU/RAM |
| `full` | Dominio completo | Debug o massima rilevazione |

- Conseguenza pratica: in `aggregate` il modello non vede il dominio, quindi il
  tasso di successo scende. Si compensa con regole locali. Con `AI_USE_TOR=1`
  (attivo per impostazione predefinita), le chiamate a Gemini escono da Tor
  SOCKS5 (`9050`) in modo *fail-closed* per non esporre il tuo IP reale a Google,
  e i segreti in `config/.env` possono essere cifrati a riposo con
  `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. DNSSEC dipende dall'upstream

`enable_dnssec: true` fa sì che AdGuard Home segni come fallite le risposte senza
validazione valida, ma **la validazione la fa il resolver superiore**. Nel profilo
`tor` validano Quad9/Cloudflare; il ponte inoltra solo il bit DO e le risposte
senza toccarle. Nel profilo `privacy`, Unbound valida DNSSEC localmente dalla
radice. Controllo incluso: `dnssec-failed.org` deve essere rifiutato.

## 5. Fughe che la fortezza non controlla

- **DoH proprio del browser**: Chrome, Edge e Firefox possono attivare il loro DoH
  e aggirare AdGuard. Mitigazione in `scripts/harden-browser-doh.ps1`.
- **Applicazioni con DNS incorporato**: alcuni client (giochi, VPN commerciali,
  certo software di sicurezza) risolvono da soli. Le regole del firewall bloccano
  `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e la porta `443`
  TCP/UDP diretta verso resolver DoH pubblici noti (`1.1.1.1`, `8.8.8.8`,
  `9.9.9.9`, `94.140.14.14`, ecc.), ma non coprono servizi DoH sconosciuti dietro
  un proxy o un dominio arbitrario su `443`.
- **IPv6**: con `aaaa_disabled: true` si evitano fughe via AAAA, al costo di
  rompere i servizi solo IPv6. Se lo stack IPv6 è attivo, il DNS IPv6 è fissato a
  `::1` sulle interfacce non-loopback con IP; con `DisabledComponents=255` si
  configura solo IPv4 e non ci sono indirizzi IPv6 che possano trapelare.
  Documentato in `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latenza e anonimato litigano

Ogni richiesta a freddo attraversa tre salti Tor prima di arrivare al DoH. Misurato
su computer reale: 200-500 ms a freddo, 2-3 ms in cache, `google 204` in 0,2-0,5
s. Se qualcuno promette "DNS istantaneo e anonimo", mente su una delle due cose.

## 7. Non c'è protezione contro un host compromesso

Se c'è malware con privilegi di amministratore, **può** disattivare il watchdog,
le regole del firewall e il servizio: un amministratore ha l'ultima parola.
Questa fortezza protegge il **livello DNS**, non sostituisce un EDR.

- Mitigazione implementata (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): ACL di sola lettura, recupero automatico dei servizi,
  watchdog ripetuto ogni 5 minuti, guardiano ogni 10 minuti, regole in ingresso e
  manifesto SHA256 con ripristino. Alza il costo e chiude le vie banali; non ferma
  un attaccante con controllo totale del kernel.
- `scripts/harden-network-protocols.ps1` disattiva LLMNR, NetBIOS su TCP/IP, WPAD
  e SMBv1: chiude l'avvelenamento dei nomi e il relay NTLM nella LAN. Non protegge
  se il router è compromesso.
- **Ispezione passiva con Snort IDS (`scripts/setup-snort.ps1`)**: rileva scan,
  accessi SSH/RDP, fughe DNS/DoT e traffico mDNS/LLMNR/WPAD sull'adattatore
  fisico, ma **opera in modalità IDS passiva (avvisa, non blocca inline)**; in
  Wi-Fi senza *Monitor Mode*, il firmware 802.11 scarta il traffico unicast tra
  altri computer della LAN, e il traffico `127.0.0.1` passa per
  `\Device\NPF_Loopback`.
- Cosa dà il nucleo: la sentinella rileva DGA e beaconing, e il failsafe evita
  che un guasto ti lasci senza rete.

## 8. Effetti collaterali noti

- `SharedAccess` disattivato (necessario per liberare la porta 53) **rompe
  l'hotspot mobile di Windows**. Il tethering USB continua a funzionare.
- Portali captive (hotel, aeroporti, campus universitari) e VPN incompatibili con
  il blocco `:53` / *Kill-Switch* possono tagliare la rete fino a una pausa
  temporanea della fortezza (attività di supervisione +
  `scripts/failsafe-dns.ps1 -Restore`); vedi la procedura passo passo in
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.it.md#uso-di-the-fortress-in-università-aziende-e-con-una-vpn).
- Con `safe_search` attivo, le ricerche escono filtrate per progetto.

## 9. Ambito legale

Questo software evita la censura e protegge la privacy DNS. L'uso che se ne fa è
responsabilità di chi lo installa, e in alcuni paesi l'elusione dei controlli di
rete è regolata. Non si offre alcuna garanzia: vedi `LICENSE`.
