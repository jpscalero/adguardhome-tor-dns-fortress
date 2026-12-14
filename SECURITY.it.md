# Politica di sicurezza

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versioni supportate

| Versione | Supporto |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Solo correzioni critiche |
| < 1.0   | :x:                |

## Segnalare una vulnerabilità

Il progetto AdGuard Home DNS Fortress prende molto sul serio la sicurezza della propria pipeline per la privacy e l'anti-censura.

Se scopri una vulnerabilità di sicurezza, una fuga DNS, un meccanismo di bypass o un'esposizione di credenziali:

1. **NON** aprire una issue pubblica su GitHub.
2. Segnala la vulnerabilità in privato tramite [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) o contattando il manutentore del repository.
3. Fornisci passaggi di riproduzione dettagliati, inclusi versione di PowerShell/Node.js, build di Windows ed estratti rilevanti dei log (credenziali e IP oscurati).

### Principi di architettura della sicurezza

- **Nessuna fuga DNS non cifrata**: tutto il traffico in uscita verso gli upstream deve passare attraverso Tor SOCKS5 o protocolli cifrati (DoH, DoT, DoQ).
- **Integrazione con Windows non distruttiva**: non disabilitiamo servizi essenziali di Windows né modifichiamo mappature di DLL di sistema protette.
- **Zero segreti nel repository**: nessuna credenziale, chiave privata o token personale viene committata nel controllo di versione.

## Ambito

Sono considerate vulnerabilità di questo progetto:

- esecuzione di codice indesiderata tramite gli script o i launcher;
- esposizione di credenziali (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, sale dell'hash);
- fughe DNS che la documentazione afferma di impedire;
- escalation di privilegi dalle attività pianificate o dai servizi;
- negazione di servizio locale causata dal watchdog o dal failsafe.

**Fuori ambito**: vulnerabilità di AdGuard Home, Tor o GoodbyeDPI (segnalale ai rispettivi progetti) e decisioni di configurazione documentate in `docs/LIMITS.md`.

## Versioni supportate

| Versione | Supporto |
| --- | --- |
| 2.x | Sì |
| 1.0.x | Solo correzioni critiche |

## Impegni

- Conferma di ricezione entro 72 ore.
- Nessuna issue pubblica viene aperta finché non esiste una correzione o una mitigazione.
- Il segnalatore viene accreditato salvo sua richiesta contraria.
- Il progetto è mantenuto senza scopo di lucro e senza garanzie (vedi `LICENSE`).
