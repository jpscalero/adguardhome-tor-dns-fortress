# Security Policy

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Supported versions

| Version | Support |
|---|---|
| 2.2.x | Yes (`Latest`) |
| 2.0.x - 2.1.x | Critical fixes only |
| 1.x | No |

## How to report a vulnerability

Do not open a public issue with exploitable details. Use the private advisory (`Security > Report a vulnerability`) and include reproduction steps, impact and the affected version. We aim to reply within 72 business hours.

If you find a DNS leak, an ACL bypass or code execution, do not publish it before a patch exists. Apply these immediate mitigations:

1. Disable router port forwarding to this computer.
2. Check that `config/.env` is readable only by administrators and SYSTEM.
3. Run `COMPROBAR.cmd` and keep `logs/` before changing the configuration.

## Design principles

- **Fail-closed by default**: if Tor is unavailable, the `tor` profile does not use public DNS; `fallback_dns: []` and resolution leaves through `127.0.0.1:9050` (SOCKS5) via the local DoH bridge. When `privacy` is enabled, Unbound resolves recursively with `qname-minimisation`.
- **Least privilege**: services run under dedicated accounts, SYSTEM tasks only launch scripts with administrator ACLs and the panel listens on `127.0.0.1`.
- **Secrets outside Git**: `config/.env` stores credentials and keys; it is never versioned. Rotate `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` and `GEMINI_API_KEY` if you suspect exposure.

## Scope and limitations

This project reduces passive surveillance and DNS hijacking, but it is not absolute anonymity. Out of scope:

- An attacker with local administrator rights or physical access to the computer.
- Credentials leaked by the user (for example, pasting `ADGUARD_PASSWORD`, `GEMINI_API_KEY` or `TOR_CONTROL_PASSWORD` into a chat).
- Sites that correlate your logged-in session with your identity.
- Packaged apps that keep inherited access to `data/` or `logs/`.
- Router firmware flaws, third-party VPNs or browsers without isolation.

Detailed limitations and the threat model are in `docs/LIMITS.en.md` and `docs/THREAT-MODEL.en.md`.

## Coordinated disclosure commitment

- We acknowledge the report within at most 3 business days.
- We prepare a patch and a regression test before publishing details.
- We credit the researcher on request, unless they prefer anonymity.
- We publish the advisory and the patch under the project license (`LICENSE`).
