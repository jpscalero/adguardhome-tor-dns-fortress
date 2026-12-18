# Security Policy

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Critical fixes only |
| < 1.0   | :x:                |

## Reporting a Vulnerability

The AdGuard Home DNS Fortress project takes the security of its privacy and anti-censorship pipeline very seriously.

If you discover a security vulnerability, DNS leak, bypass mechanism, or credential exposure issue:
1. **DO NOT** open a public issue on GitHub.
2. Report the vulnerability privately via [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) or by contacting the repository maintainer.
3. Provide detailed steps to reproduce the issue, including PowerShell/Node.js version, Windows build, and relevant log excerpts (with credentials and IPs redacted).

### Security Architecture Principles
- **No Unencrypted DNS Leaks**: All outbound upstream traffic must be tunneled through Tor SOCKS5 or encrypted protocols (DoH, DoT, DoQ).
- **Non-Destructive Windows Integration**: We do not disable core Windows services or mutate protected system DLL mappings.
- **Zero Secrets in Repository**: No credentials, private keys, or personal tokens are committed to source control.

## Scope

The following are considered vulnerabilities of this project:

- unwanted code execution through the scripts or launchers;
- exposure of credentials (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, hash salt);
- DNS leaks that the documentation claims to prevent;
- privilege escalation from the scheduled tasks or the services;
- local denial of service caused by the watchdog or the failsafe.

**Out of scope**: vulnerabilities in AdGuard Home, Tor or GoodbyeDPI (report them
to their projects), and configuration decisions documented in `docs/LIMITS.md`.

## Supported versions

| Version | Support |
|---|---|
| 2.x | Yes |
| 1.0.x | Critical fixes only |

## Commitments

- Acknowledgement within 72 hours.
- No public issue is opened until a fix or mitigation exists.
- The reporter is credited unless they ask otherwise.
- This project is maintained on a non-profit basis and without warranties (see `LICENSE`).
