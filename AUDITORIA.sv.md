# 🔍 Säkerhetsrevision

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> Översatt sammanfattning på svenska. Fullständigt dokument på spanska/engelska: [ES](AUDITORIA.md) · [EN](AUDITORIA.en.md)

Resultat av den fullständiga granskningen av version 2.2.8 och åtgärderna i 2.2.9.

## Innehåll

- Kritiskt: `snort-notify.ps1` föll tyst tillbaka till `https-direct` vid Tor-fel (äkta IP-läcka) och installationen hämtade binärer utan hashkontroll.
- Åtgärdat: fail-closed Tor-krav, SHA-256/Authenticode-pinnar, inga CLI-lösenord, ACL-skydd, tolerant failsafe med UDP-sond och 6,5 s timeout.
- Kvalitet: dubblerade Snort-skript konsoliderade, 4 trasiga länkar rättade, 0 blockerande PSSA-varningar och 12 språk i 21 dokumentfamiljer.
