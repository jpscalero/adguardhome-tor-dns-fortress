# Threat model

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Assets to protect

| Asset | Where it lives | Impact if leaked |
|---|---|---|
| AdGuard panel password | `config/.env` | Full control of the network DNS |
| Gemini API key | `config/.env` | Spending and queries in your name |
| Salt for the domain hashes | `data/ai_salt.txt` | Dictionary reversal of the hashes sent |
| Snort alert push topic | `C:\Snort\etc\notify.env` | Alert metadata exposure (`DPAPI LocalMachine` + restricted ACL) |
| Query history | `data/`, `logs/` | Complete browsing profile |
| Public IP | Outside the machine | Identity correlation |

## Adversaries

| Adversary | Capability | What the fortress does |
|---|---|---|
| ISP with DPI | Sees metadata, can block by SNI/DNS | DoH over Tor + GoodbyeDPI |
| Third-party resolver | Sees queries if used in the clear | `tor` profile: Quad9 DoH through the local bridge and SOCKS5 (no direct connection); `privacy` profile: own recursive Unbound |
| Local unprivileged malware | Reads user files, launches processes | `.env` ACL, firewall rules, sentinel |
| Local malware with administrator | Everything | ACL, service recovery, watchdog with repeat, guard, SHA256 integrity and inbound firewall. **Not invincible**: see `LIMITS.en.md` |
| Website visited | Sees session, cookies, fingerprint | Uniform fingerprint (RFP), isolated cookies and WebRTC off; a logged-in session still identifies you |
| Packaged system app | Reads files with inherited ACL | The `S-1-15-3-...` SID is removed from `.env` |
| LAN recon or DNS leaks | Nmap scan, SSH/RDP, WPAD, mDNS/LLMNR or `:53`/`:853` leak | LLMNR/NBT-NS/WPAD hardening + passive Snort IDS detection (`config/local.rules`) with Tor-routed alerts |
| Building network observer | Traffic patterns | Tor padding; latency cannot be hidden |

## Attack surface of the project itself

1. **Scheduled tasks running as SYSTEM**: they execute PowerShell from a fixed
   path. If an unprivileged user can write to `C:\AdGuardHome`, they can escalate.
   Mitigation: install under a path with administrator ACLs.
2. **`.vbs`/`.cmd` launchers**: they resolve relative paths; a `.cmd` planted next
   to the launcher would run. Mitigation: absolute paths take priority and
   existence is verified before executing.
3. **AdGuard Home local API**: listens on `127.0.0.1` with Basic Auth. Any local
   process that reads `.env` controls DNS. Mitigation: restricted ACL.
4. **Sentinel**: the only component that talks to the Internet outside Tor.
   Mitigation: `AI_MODE=aggregate` by default, `off` for zero egress and `local`
   for Ollama.
5. **`icacls /restore`**: if the ACL backup is tampered with, access can be
   widened. Mitigation: the backup lives in `C:\AdGuardHome\config` with the same
   folder protection.

## Assumptions

- The machine is not compromised with administrator privileges.
- The user installs from an administrator account and does not share that account.
- The AdGuard Home and Tor binaries come from their official sources.
- The system clock is correct (DNSSEC and TLS depend on it).

## Out of scope

- Anonymity against the visited site.
- Protection against a global adversary correlating traffic at the ends of the
  Tor network (end-to-end attack).
- Censorship that simultaneously blocks Tor, DoH and GoodbyeDPI: in that scenario
  you must use bridges (`config/torrc.template`).
