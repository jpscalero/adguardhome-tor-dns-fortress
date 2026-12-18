# 🌐 DNS på alla gränssnitt

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

> Översatt sammanfattning på svenska. Fullständigt dokument på spanska/engelska: [ES](DNS-ALL-INTERFACES-2026-11-28.md) · [EN](DNS-ALL-INTERFACES-2026-11-28.en.md)

Ändring 2026-11-28: AdGuard Home lyssnar på alla lokala gränssnitt (detaljer i [DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.en.md)).

## Innehåll

- Tjänsten binder till 127.0.0.1:53 och LAN-adressen; brandväggsregler begränsar LAN-åtkomst.
- Watchdog kontrollerar bindningen och återställer den vid behov.
