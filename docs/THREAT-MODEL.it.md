# Modello di minacce

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Beni da proteggere

| Bene | Dove risiede | Impatto se trapela |
|---|---|---|
| Password del pannello AdGuard | `config/.env` | Controllo totale del DNS della rete |
| Chiave API di Gemini | `config/.env` | Spese e richieste a tuo nome |
| Sale degli hash di dominio | `data/ai_salt.txt` | Reversione a dizionario degli hash inviati |
| Cronologia delle query | `data/`, `logs/` | Profilo di navigazione completo |
| IP pubblico | Fuori dal dispositivo | Correlazione dell'identità |

## Avversari

| Avversario | Capacità | Cosa fa la fortezza |
|---|---|---|
| ISP con DPI | Vede i metadati, può bloccare per SNI/DNS | DoH su Tor + GoodbyeDPI |
| Resolver di terze parti | Vede le query se usato in chiaro | Profilo `tor`: Quad9 DoH tramite il ponte locale e SOCKS5 (senza connessione diretta); profilo `privacy`: Unbound ricorsivo proprio |
| Malware locale senza privilegi | Legge file dell'utente, avvia processi | ACL del `.env`, regole firewall, sentinella |
| Malware locale con amministratore | Tutto | ACL, ripristino dei servizi, watchdog con ripetizione, guardiano, integrità SHA256 e firewall in ingresso. **Non è invincibile**: vedi `LIMITS.md` |
| Sito web visitato | Vede sessione, cookie, fingerprint | Fingerprint uniforme (RFP), cookie isolati e WebRTC disattivato; una sessione autenticata identifica comunque |
| App pacchettizzata del sistema | Legge file con ACL ereditata | Il SID `S-1-15-3-...` viene rimosso dal `.env` |
| Ricognizione o perdite LAN | Scansione Nmap, SSH/RDP, WPAD, mDNS/LLMNR o perdita `:53`/`:853` | Rafforzamento LLMNR/NBT-NS/WPAD + rilevamento passivo Snort IDS (`config/local.rules`) con avviso rate-limited via Tor |
| Osservatore di rete dell'edificio | Pattern di traffico | Padding di Tor; latenza non occultabile |

## Superficie d'attacco del progetto stesso

1. **Attività pianificate con SYSTEM**: eseguono PowerShell da un percorso fisso. Se
   un utente senza privilegi può scrivere in `C:\AdGuardHome`, può escalare.
   Mitigazione: installare in un percorso con ACL amministratori.
2. **Launcher `.vbs`/`.cmd`**: risolvono percorsi relativi; un `.cmd` piazzato
   accanto al launcher verrebbe eseguito. Mitigazione: priorità ai percorsi assoluti e
   verifica dell'esistenza prima dell'esecuzione.
3. **API locale di AdGuard Home**: ascolta su `127.0.0.1` con Basic Auth. Qualsiasi
   processo locale che legga il `.env` controlla il DNS. Mitigazione: ACL ristretta.
4. **Sentinella**: è l'unico componente che parla con Internet fuori da Tor.
   Mitigazione: `AI_MODE=aggregate` per impostazione predefinita, `off` per zero uscite e `local`
   per Ollama.
5. **`icacls /restore`**: se il backup delle ACL viene manipolato, l'accesso può essere ampliato.
   Mitigazione: il backup risiede in `C:\AdGuardHome\config` con la stessa
   protezione della cartella.

## Ipotesi

- Il dispositivo non è compromesso con privilegi di amministratore.
- L'utente installa da un account amministratore e non condivide quell'account.
- I binari di AdGuard Home e Tor provengono dalle fonti ufficiali.
- L'orologio di sistema è corretto (DNSSEC e TLS dipendono da esso).

## Fuori ambito

- Anonimato nei confronti del sito visitato.
- Protezione da un avversario globale che correla il traffico alle estremità della
  rete Tor (attacco end-to-end).
- Censura che blocca contemporaneamente Tor, DoH e GoodbyeDPI: in questo scenario bisogna
  usare bridge (`config/torrc.template`).
