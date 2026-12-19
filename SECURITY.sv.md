# Säkerhetspolicy

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Stödda versioner

| Version | Stöd |
|---|---|
| 2.2.x | Ja (`Latest`) |
| 2.0.x - 2.1.x | Endast kritiska rättelser |
| 1.x | Nej |

## Hur du rapporterar en sårbarhet

Öppna inte ett offentligt ärende med utnyttjningsbara detaljer. Använd den privata rapporten (`Security > Report a vulnerability`) och bifoga reproduceringssteg, påverkan och berörd version. Vi svarar inom cirka 72 arbetsdagarstimmar.

Om du hittar en DNS-läcka, en ACL-kringgång eller kodkörning, publicera det inte före en patch. Tillämpa dessa omedelbara åtgärder:

1. Stäng av portvidarebefordran i routern till den här datorn.
2. Kontrollera att `config/.env` endast är läsbar för administratörer och SYSTEM.
3. Kör `COMPROBAR.cmd` och spara `logs/` innan du ändrar konfigurationen.

## Designprinciper

- **Fail-closed som standard**: om Tor inte är tillgängligt använder profilen `tor` inte offentlig DNS; `fallback_dns: []` och uppslagningen går ut via `127.0.0.1:9050` (SOCKS5) genom den lokala DoH-bryggan. Med `privacy` löser Unbound rekursivt med `qname-minimisation`.
- **Minsta behörighet**: tjänster körs med dedikerade konton, SYSTEM-uppgifter startar bara skript med administratörs-ACL och panelen lyssnar på `127.0.0.1`.
- **Hemligheter utanför Git**: `config/.env` lagrar inloggningsuppgifter och nycklar och versionshanteras aldrig. Byt `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` och `GEMINI_API_KEY` vid misstänkt exponering.

## Omfattning och begränsningar

Projektet minskar passiv övervakning och DNS-kapning men är inte absolut anonymitet. Utanför omfattningen:

- En angripare med lokal administratörsbehörighet eller fysisk åtkomst till datorn.
- Uppgifter som användaren läckt (till exempel klistrat in `ADGUARD_PASSWORD`, `GEMINI_API_KEY` eller `TOR_CONTROL_PASSWORD` i en chatt).
- Webbplatser som kopplar din inloggade session till din identitet.
- Paketerade appar som behåller ärvda åtkomster till `data/` eller `logs/`.
- Brister i routerns firmware, tredjeparts-VPN eller webbläsare utan isolering.

Detaljerade begränsningar och hotmodellen finns i `docs/LIMITS.sv.md` och `docs/THREAT-MODEL.sv.md`.

## Åtagande för samordnad avslöjande

- Vi bekräftar mottagandet inom högst 3 arbetsdagar.
- Vi tar fram en patch och ett regressionstest innan detaljer publiceras.
- Vi krediterar forskaren på begäran, om denne inte föredrar anonymitet.
- Vi publicerar rapporten och patchen under projektets licens (`LICENSE`).
