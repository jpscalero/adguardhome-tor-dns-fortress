# Säkerhetspolicy

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versioner som stöds

| Version | Stöd |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Endast kritiska rättelser |
| < 1.0   | :x:                |

## Rapportera en sårbarhet

Projektet AdGuard Home DNS Fortress tar säkerheten i sin integritets- och anticensurpipeline på stort allvar.

Om du upptäcker en säkerhetssårbarhet, DNS-läcka, kringgåendemekanism eller exponering av inloggningsuppgifter:

1. **Öppna INTE** ett publikt ärende på GitHub.
2. Rapportera sårbarheten privat via [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) eller genom att kontakta repositoryts underhållare.
3. Ange detaljerade steg för att återskapa problemet, inklusive version av PowerShell/Node.js, Windows-build och relevanta loggutdrag (inloggningsuppgifter och IP-adresser maskerade).

### Principer för säkerhetsarkitektur

- **Inga okrypterade DNS-läckor**: all utgående trafik till upstreams måste tunnlas via Tor SOCKS5 eller krypterade protokoll (DoH, DoT, DoQ).
- **Icke-destruktiv Windows-integration**: vi inaktiverar inte centrala Windows-tjänster och ändrar inte skyddade system-DLL-mappningar.
- **Noll hemligheter i repositoryt**: inga inloggningsuppgifter, privata nycklar eller personliga tokens checkas in i versionskontrollen.

## Omfattning

Följande betraktas som sårbarheter i detta projekt:

- oönskad kodkörning via skripten eller startarna;
- exponering av inloggningsuppgifter (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, hashsalt);
- DNS-läckor som dokumentationen påstår att projektet förhindrar;
- privilegieeskalering från de schemalagda uppgifterna eller tjänsterna;
- lokal överbelastning (DoS) orsakad av watchdog eller failsafe.

**Utanför omfattningen**: sårbarheter i AdGuard Home, Tor eller GoodbyeDPI (rapportera dem till deras projekt) och konfigurationsbeslut som dokumenteras i `docs/LIMITS.md`.

## Versioner som stöds

| Version | Stöd |
| --- | --- |
| 2.x | Ja |
| 1.0.x | Endast kritiska rättelser |

## Åtaganden

- Bekräftelse inom 72 timmar.
- Inget publikt ärende öppnas förrän en rättelse eller mildring finns.
- Rapportören krediteras om inte annat begärs.
- Projektet drivs ideellt och utan garantier (se `LICENSE`).
