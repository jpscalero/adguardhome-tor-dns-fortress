# Fortress verification and fixes — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Package version: `2.0.4`.**

## Result

The full suite finished with **23/23 tests passed** after fixing the ACL,
heartbeat, NetBIOS and DNS-test robustness failures.

- **Before:** 20/23.
- **After:** 23/23.
- **System DNS:** `127.0.0.1` (AdGuard Home).
- **Internet:** working through AdGuard/Tor; `example.com` resolves.
- **Services:** AdGuard Home, Tor SOCKS5 `9050`, Tor native DNS `5350`, DoH bridge
  `5336` and watchdog active.
- **Manifest:** 38 files, regenerated and readable.
- **NetBIOS/SMBv1:** disabled; a reboot is pending for the NetBIOS change to
  become fully effective.

> **Important note about DNS:** at the start of this round the Ethernet adapter
> already had `127.0.0.1` as DNS. An attempt was made to return it to DHCP to
> respect the condition of not setting DNS manually, but the failsafe
> (`AdGuardHome_DNS_Failsafe`) applied it again and, in addition, the
> `AdGuard_Block_Outbound_DNS_UDP/TCP` rules block port 53 for **any** program.
> With DHCP the system was left without resolution; with `127.0.0.1` it works.
> `127.0.0.1` was kept so as not to break Internet. No new configuration was left:
> it was the pre-existing state that the failsafe maintains.

## Baseline

Initial run:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Access-denied errors also appeared when reading `edition-hardening.report.json`
and `fortress.manifest.json` from the user account.

## Root causes and fixes

### 1. Stale heartbeat (test 13)

**Cause:** the watchdog ran as `SYSTEM`. AdGuard Home's `permcheck` removes the
`SYSTEM` entry from the directory ACL on startup, so the process could no longer
write `watchdog.heartbeat`. In addition, the `AdGuardHome_Fortress_Watchdog` task
was stopped.

**Fix:**

- Watchdog and guard re-registered with the `ARCKANGEL\jpsca` account with
  `LogonType = S4U` and `RunLevel = Highest`, not as `SYSTEM`.
- `watchdog.heartbeat` became owned by the Administrators group, with write for
  Administrators and read for Users, keeping write for SYSTEM.
- Watchdog restarted; heartbeat verified at 10 s and then at 3 s in the final
  suite.

### 2. Access denied to the manifest and the report (test 21)

**Cause:** the diagnostic JSON files had an ACL that did not include read for
`BUILTIN\Users`; the suite runs without elevation.

**Fix:**

- `takeown /A` and `icacls` with SIDs (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`,
  `*S-1-5-18:F`) on `fortress.manifest.json`, `edition-hardening.report.json`,
  `network-hardening.state.json` and `watchdog.heartbeat`.
- Manifest regenerated with `integrity-check.ps1 -Create`; 38 files.
- The manifest and the report can be read without elevation.

### 3. Pending NetBIOS (test 22)

**Cause:** the hardening had not been able to complete because
`network-hardening.state.json` had no write access for Administrators.

**Fix:**

- The state ACL was fixed and
  `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` was run with exit 0.
- LLMNR, WPAD, NetBIOS over TCP/IP (1 adapter) and SMBv1 server disabled.
- **Pending:** reboot so NetBIOS and SMBv1 become fully effective; the registry
  state is already correct.

### 4. Fragile DNS tests (tests 4, 5, 6 and 18)

**Cause:** the suite used `Resolve-DnsName -QuickTimeout` and `nslookup -port`,
which are unreliable across Windows versions and could produce false positives or
hangs.

**Fix:**

- The checks use `Test-FortressDnsQuery` from `fortress-health.ps1`: real DNS
  query, explicit timeout, explicit port and RCODE.
- Test 5 (`.onion`) and test 6 (NXDOMAIN) use the same probe.
- Test 18 uses the probe against port 5335/5336, without depending on `nslookup`.
- Test 17 returns **WARN** if DNS is automatic: that is the pending final
  activation, not a fortress failure. With `127.0.0.1` it returns OK.
- False-positive review: tests 1/3 reject bindings outside loopback; test 2
  requires confirming `IsTor` with 3 retries and a 15 s timeout (the first Tor
  circuit can take a while); test 14 requires an active failsafe; test 16 warns
  if the hash is missing; test 19 warns if watchdog/guard are disabled; test 21
  warns if `integrity-check.ps1` is missing.

### 5. Watchdog and guard as SYSTEM

**Cause:** AdGuard's ACL removes SYSTEM; the guard and the watchdog could be left
without permission to write logs/heartbeat.

**Fix:**

- `watchdog.ps1` and `install_fortress.ps1` register the tasks with the current
  user (S4U, Highest) when not running as SYSTEM.
- The guard keeps the elevation logic, but no longer forces SYSTEM on a normal
  installation.
- The heartbeat is written at the start of every cycle; a write failure does not
  stop the watchdog.

### 6. `repair-system.ps1` changed DNS without warning

**Cause:** the script pinned `127.0.0.1` on every IPv4 adapter each time it ran.
That was why Ethernet stayed manual after a restore to DHCP.

**Fix:**

- New `-SetSystemDns` parameter. Without it, the script **does not touch DNS** and
  leaves a message in the log.
- Final activation must be explicit:
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- The installer still pins `127.0.0.1` as part of the installation; that is the
  expected behaviour of the fortress.

### 7. Automatic DNS is not viable with the anti-leak rules

**Evidence:** after `Set-DnsClientServerAddress -ResetServerAddresses`, the
interface was left on `192.168.0.1` with DHCP active, but:

- `Resolve-DnsName example.com` timed out.
- `Resolve-DnsName example.com -Server 192.168.0.1` also timed out.
- `Resolve-DnsName example.com -Server 9.9.9.9` also timed out.
- `Resolve-DnsName example.com -Server 127.0.0.1` returned `104.20.23.154`.
- The failsafe log showed at 17:40:
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

The `AdGuard_Block_Outbound_DNS_UDP` and `AdGuard_Block_Outbound_DNS_TCP` rules
have `Program = Any`, `RemoteAddress = Any` and `RemotePort = 53`; they block all
DNS except the loopback where AdGuard listens. That is why the functional state
is `127.0.0.1`. The `AdGuardHome_DNS_Failsafe` failsafe (different from
`AdGuardHome_Fortress_Failsafe`, which is disabled) reapplies it every few
minutes.

**Decision:** do not disable that failsafe or open port 53 without a privacy
review; doing so would leave the system without resolution or allow leaks.

### 8. Controlled DHCP test (17:48)

`test-dhcp-mode.ps1` was run with automatic restoration in `finally`:

- `AdGuardHome_DNS_Failsafe`, the guard and the watchdog were paused.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` were temporarily disabled.
- Ethernet was left on DHCP with DNS `192.168.0.1`.
- The router's TCP 53 answered `True`, but DNS queries were **rejected**
  (`REFUSED`).
- The system and HTTPS failed; the script restored the rules, tasks and
  `127.0.0.1` immediately.
- The user explicitly approved the final `127.0.0.1` state.

Conclusion: the router does not offer a usable DNS; DHCP cannot resolve on this
network without changing the router or allowing direct public DNS. The
`127.0.0.1` state is the approved one and the only functional one.

## Repository changes

| File | Change |
|---|---|
| `scripts/test_fortress.ps1` | Real DNS probe in tests 4/5/6/18; tests 1/2/3/14/16/19/21 without false positives; honest WARN in test 17 |
| `scripts/watchdog.ps1` | Guard with the S4U user when not SYSTEM; existing heartbeat verified |
| `scripts/install_fortress.ps1` | Copies `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` and `set-adguard-upstreams.js`; watchdog with the S4U user |
| `scripts/repair-system.ps1` | Consolidated: ACL, inbound rules 3000/9050, S4U tasks, hardening, DNS wait and manifest. `-SetSystemDns` pins `127.0.0.1`; without the flag it does not touch DNS |
| `scripts/test-dhcp-mode.ps1` | DHCP diagnostic with automatic restoration; not part of the normal runtime |
| `docs/VERIFICACION-2026-11-28.md` | This document |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | References and diagnostics |

Deployed copies in `C:\AdGuardHome`: `test_fortress.ps1`, `fortress-health.ps1`,
`watchdog.ps1` and `repair-system.ps1`. The one-off patches were removed; the DHCP
diagnostic lives only in the repository and is not copied to the runtime.

## Final evidence

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

The suite now returns **exit 0 only if `$passed -eq $total`**. Any `FAILED` or
`WARN` produces **exit 1**, so CI or a script cannot interpret an incomplete
suite as success. `repair-system.ps1` also exits with **exit 1** if AdGuard does
not resolve after the repair.

Command reproduced:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Output saved in [test-final-20261128.txt](test-final-20261128.txt) and in
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limitations and next steps

1. **Reboot Windows** to complete NetBIOS/SMBv1. The suite already reads the
   correct state, but the adapter may keep NetBIOS until the reboot.
2. **Do not run** `test-dhcp-mode.ps1` during working hours: it temporarily
   disables the anti-leak rules to measure DHCP. It self-restores, but it is not a
   production script. The final DNS is set deliberately with
   `repair-system.ps1 -SetSystemDns`.
3. **Do not disable `AdGuardHome_DNS_Failsafe`** without an alternative plan: it
   is what keeps DNS on `127.0.0.1` while AdGuard answers.
4. **AdGuard log:** `C:\AdGuardHome\AdGuardHome.log` keeps old entries and the
   current service does not write there; it does not affect the suite. If you
   need service diagnostics, review the `log.file` configuration.
5. **GitHub:** published to the `main` branch of
   `github.com/jpscalero/adguardhome-tor-dns-fortress` with the 2.0.4 version
   commit. No tag or release was created automatically.

## Repository and publication

- Remote: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
  (`origin`, branch `main`).
- Status: published to `main` with the 2.0.4 version commit; it includes the
  previous fortress changes that were pending in the tree.
- No tag or release was created automatically. The GitHub release is generated by
  the `release.yml` workflow when dispatched over an existing tag.

## How to revert

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Before reverting, export a copy of `AdGuardHome.yaml` and `config\.env`; the
manifest is no substitute for a data backup.
