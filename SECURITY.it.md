# Politica di sicurezza

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versioni supportate

| Versione | Supporto |
|---|---|
| 2.2.x | Sì (`Latest`) |
| 2.0.x - 2.1.x | Solo correzioni critiche |
| 1.x | No |

## Come segnalare una vulnerabilità

Non aprire una segnalazione pubblica con dettagli sfruttabili. Usa l'avviso privato (`Security > Report a vulnerability`) e includi passi di riproduzione, impatto e versione interessata. Rispondiamo entro circa 72 ore lavorative.

Se trovi una perdita DNS, un aggiramento delle ACL o esecuzione di codice, non pubblicarlo prima di una correzione. Applica subito queste mitigazioni:

1. Disattiva l'inoltro delle porte del router verso questo computer.
2. Verifica che `config/.env` sia leggibile solo da amministratori e SYSTEM.
3. Esegui `COMPROBAR.cmd` e conserva `logs/` prima di cambiare la configurazione.

## Principi di progettazione

- **Fail-closed per impostazione predefinita**: se Tor non è disponibile, il profilo `tor` non usa DNS pubblici; `fallback_dns: []` e la risoluzione esce da `127.0.0.1:9050` (SOCKS5) tramite il ponte DoH locale. Con `privacy`, Unbound risolve in modo ricorsivo con `qname-minimisation`.
- **Minimo privilegio**: i servizi girano con account dedicati, le attività SYSTEM avviano solo script con ACL di amministratore e il pannello ascolta su `127.0.0.1`.
- **Segreti fuori da Git**: `config/.env` conserva credenziali e chiavi; non viene mai versionato. Ruota `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` e `GEMINI_API_KEY` se sospetti un'esposizione.

## Ambito e limiti

Questo progetto riduce la sorveglianza passiva e il dirottamento DNS, ma non è anonimato assoluto. Fuori ambito:

- Un attaccante con privilegi di amministratore locale o accesso fisico al computer.
- Credenziali divulgate dall'utente (ad esempio incollando `ADGUARD_PASSWORD`, `GEMINI_API_KEY` o `TOR_CONTROL_PASSWORD` in una chat).
- Siti che collegano la sessione autenticata alla tua identità.
- Applicazioni pacchettizzate che mantengono accessi ereditati a `data/` o `logs/`.
- Difetti del firmware del router, VPN di terzi o browser senza isolamento.

Limiti dettagliati e modello di minaccia sono in `docs/LIMITS.it.md` e `docs/THREAT-MODEL.it.md`.

## Impegno alla divulgazione coordinata

- Confermiamo la ricezione entro massimo 3 giorni lavorativi.
- Prepariamo una correzione e un test di regressione prima di pubblicare i dettagli.
- Riconosciamo il ricercatore su richiesta, salvo che preferisca l'anonimato.
- Pubblichiamo l'avviso e la correzione con la licenza del progetto (`LICENSE`).
