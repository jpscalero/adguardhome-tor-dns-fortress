# What this fortress does NOT protect

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

A document of technical honesty. If anything here surprises you, the README sold
you more than the software can deliver. Every limit includes the mitigation
available today in the repository.

## 1. The final destination still sees you

Tor hides your IP from the resolver and the intermediate nodes, but **the website
you connect to identifies you just the same**: logged-in session, cookies,
browser fingerprint, time zone, language. If you check your email over Tor, the
email provider knows who you are.

- Mitigation: `scripts/harden-browser-privacy.ps1` enables
  `privacy.resistFingerprinting` in Firefox (uniform fingerprint, UTC time zone
  and en-US locale), isolates cookies and disables WebRTC; Chrome/Edge block
  third-party cookies. Even so, **a logged-in session identifies you**: use a
  profile without accounts for browsing and a different one for email.

## 2. The DoH resolver sees your queries (and `privacy` exposes them to the ISP)

The default `tor` profile sends DNS to **Quad9 (`9.9.9.9`/`149.112.112.112`)**
with **Cloudflare (`1.1.1.1`/`1.0.0.1`)** as fallback over DoH through the local
bridge and Tor (using 128-byte RFC 8467 EDNS0 Padding, no unique `User-Agent`,
and `IsolateSOCKSAuth` credential rotation; restrictable to Quad9-only via
`DOH_UPSTREAMS` or `--upstream`). Neither resolver sees your real IP or easily
links long sessions, though they still see queried domains on that circuit. The
bridge does not resolve names outside Tor and uses no direct fallback: if it
falls, DNS fails closed.

- Mitigation against DoH providers: `privacy` profile with **own recursive
  Unbound** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`),
  which resolves from the root with local DNSSEC and delegates to nobody. Also
  `.onion` through `DNSPort` (no third parties).
- **Real trade-off of `privacy` mode**: Unbound queries root, TLD and
  authoritative servers directly over **plaintext `53/UDP` (outside Tor)**, so
  **your ISP and local network observers can see queried domain names**
  (partially mitigated by `qname-minimisation`). Choose **`tor`** to hide DNS
  from your ISP, or **`privacy`** to avoid consolidated DoH providers. Switching
  profiles is reversible.

## 3. The AI sentinel sends domains to Google (`full` mode)

`ai_dns_guard.js` queries the Gemini API to confirm whether a domain is
malicious. In `full` mode **the suspicious domain leaves the machine**. It is the
biggest trade-off in the design, which is why `AI_MODE` exists:

| Mode | What is sent | When to use it |
|---|---|---|
| `off` | Nothing | Maximum privacy; local heuristics only |
| `aggregate` (default) | Salted hash of the apex, entropy and beacon statistics | Daily use |
| `local` | Nothing; a local model on `127.0.0.1:11434` (Ollama) decides | Those with GPU/RAM |
| `full` | Full domain | Debugging or maximum detection |

- Practical consequence: in `aggregate` the model cannot see the domain, so the
  hit rate drops. Local rules compensate. With `AI_USE_TOR=1` (enabled by
  default), Gemini API requests travel through Tor SOCKS5 (`9050`) fail-closed
  so Google does not see your real IP, and secrets in `config/.env` can be
  encrypted at rest using `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. DNSSEC depends on the upstream

`enable_dnssec: true` makes AdGuard Home mark answers without valid validation as
failed, but **the validation is done by the resolver above**. In the `tor` profile
Quad9/Cloudflare validate; the bridge only forwards the DO bit and answers
untouched. In the `privacy` profile, Unbound validates DNSSEC locally from the
root. Check included: `dnssec-failed.org` must be rejected.

## 5. Leaks the fortress does not control

- **The browser's own DoH**: Chrome, Edge and Firefox can enable their own DoH
  and bypass AdGuard. Mitigation in `scripts/harden-browser-doh.ps1`.
- **Applications with embedded DNS**: some clients (games, commercial VPNs,
  certain security software) resolve on their own. The firewall rules block
  `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353`, and direct
  TCP/UDP `443` access to well-known public DoH resolver IPs (`1.1.1.1`,
  `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.), though arbitrary custom DoH
  endpoints on `443` remain out of scope.
- **IPv6**: with `aaaa_disabled: true` AAAA leaks are avoided, at the cost of
  breaking IPv6-only services. If the IPv6 stack is enabled, IPv6 DNS is set to
  `::1` on non-loopback interfaces with an IP; with `DisabledComponents=255` only
  IPv4 is configured and there are no IPv6 addresses that could leak. Documented
  in `docs/DNS-ALL-INTERFACES-2026-11-28.en.md`.

## 6. Latency and anonymity fight each other

Every cold query crosses three Tor hops before reaching DoH. Measured on a real
machine: 200-500 ms cold, 2-3 ms cached, `google 204` in 0.2-0.5 s. If someone
promises "instant and anonymous DNS", they are lying about one of the two.

## 7. No protection against a compromised host

If there is malware with administrator privileges, it **can** disable the
watchdog, the firewall rules and the service: an administrator has the last word.
This fortress protects the **DNS layer**, it does not replace an EDR.

- Implemented mitigation (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): read-only ACL, automatic service recovery, watchdog
  repeating every 5 minutes, guard every 10 minutes, inbound rules and a SHA256
  manifest with restoration. It raises the cost and closes the trivial paths; it
  does not stop an attacker with full kernel control.
- `scripts/harden-network-protocols.ps1` disables LLMNR, NetBIOS over TCP/IP,
  WPAD and SMBv1: it closes name poisoning and NTLM relay on the LAN. It does not
  protect you if the router is compromised.
- **Passive inspection with Snort IDS (`scripts/setup-snort.ps1`)**: detects
  scans, SSH/RDP attempts, DNS/DoT leaks and mDNS/LLMNR/WPAD traffic on the
  physical adapter, but **runs in passive IDS mode (alerts, does not drop inline)**;
  on Wi-Fi without *Monitor Mode*, 802.11 firmware drops third-party unicast
  frames on the LAN, and `127.0.0.1` traffic traverses `\Device\NPF_Loopback`.
- What the core does provide: the sentinel detects DGA and beaconing, and the
  failsafe prevents an outage from leaving you without a network.

## 8. Known side effects

- `SharedAccess` disabled (needed to free port 53) **breaks the Windows mobile
  hotspot**. USB tethering still works.
- Captive portals (hotels, airports, university campuses) and VPNs incompatible
  with `:53` blocking / *Kill-Switch* rules can drop connectivity until the
  fortress is temporarily paused (supervisor tasks + `scripts/failsafe-dns.ps1 -Restore`);
  see the step-by-step guide in [docs/TROUBLESHOOTING.en.md](TROUBLESHOOTING.en.md#using-the-fortress-in-universities-workplaces-and-with-a-vpn).
- With `safe_search` enabled, searches are filtered by design.

## 9. Legal scope

This software avoids censorship and protects DNS privacy. How it is used is the
responsibility of whoever installs it, and in some countries circumventing
network controls is regulated. No warranty is offered: see `LICENSE`.
