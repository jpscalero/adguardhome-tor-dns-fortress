# Native Snort 2.9.x IDS Integration on Windows 11 ("The Fortress")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Status:** Verified and operational integration in passive IDS mode on Windows 11 Pro without interfering with AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`), or GoodbyeDPI (`WinDivert64.sys`).

> **Snort dedicated repository and release:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (release `v1.0.0`, package `snort-fortress-v1.0.0.zip`). Its installer `INSTALAR_SNORT.cmd` works in two automatically detected modes:
>
> - **Standalone (Snort only):** does not require AdGuard Home, Tor or GoodbyeDPI; direct HTTPS ntfy notifications and 23 checks (`verify_snort.ps1 -Standalone`).
> - **Joint (with The Fortress):** ntfy through Tor with direct HTTPS fallback, persistent fail-closed queue in `C:\Snort\state\notify-queue.json`, watchdog/manifest backup in `C:\AdGuardHome\backup-pre-snort` and 28 checks.
>
> The project pins AdGuard Home `v1.0.2` in the installer and Docker profile; Snort rules since 2.2.7 cover `224.0.0.0/4` as local multicast.

---

## 1. Deployed Versions and Components

| Component | Verified Version / Build | Path / Service |
| :--- | :--- | :--- |
| **Operating System** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Windows Host |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` service (`Running`, coexists with `npcap`) |
| **AdGuard Home** | Binds exclusively to `127.0.0.1:53` and `::1:53` (TCP/UDP) | `AdGuardHome` service (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | `tor` service (`Running`) |

---

## 2. Paths, Services, and Scheduled Tasks Map

### Repository files

- **Snort installer & integrator:** `scripts/setup-snort.ps1` (auto-detects active LAN adapter, subnet, local IP, gateway, and NPF path; supports `-DryRun` and `-Undo`).
- **Configuration template:** `config/snort.conf.template` (generates `C:\Snort\etc\snort.conf`).
- **Versioned local rules:** `config/local.rules` and `extras/snort/local.rules` (same set of **76 rules** in ASCII, SID `1000001`–`1000133`, using `$HOME_NET`, `$LOCAL_IP`, and `$GATEWAY_IP` variables; includes `1000072` for `/wpad.dat`, `1000113` for DoQ, and the 20 `v3.0.0` rules `1000114`–`1000133` covering DoH bypass, DNS tunneling, `.onion` leaks, modern C2, lateral movement, and LOLBins).
- **Secure push watcher (`ntfy`):** `scripts/snort-notify.ps1` (deployed to `C:\Snort\snort-notify.ps1`).
- **Log rotation:** `scripts/snort-logrotate.ps1` (deployed to `C:\Snort\snort-logrotate.ps1`).
- **The Fortress Watchdog:** `scripts/watchdog.ps1` (deployed to `C:\AdGuardHome\watchdog.ps1`).
- **1-click verification:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Full rollback:** `revert_snort.ps1`.

### Production files (`C:\Snort` and `C:\AdGuardHome`)

- **Snort binary:** `C:\Snort\bin\snort.exe` (32-bit WinPcap DLLs bundled by Snort's installer were moved aside to `C:\Snort\bin\legacy-x86-winpcap-bak\` so x64 Npcap DLLs load instead).
- **Configuration:** `C:\Snort\etc\snort.conf` (original backup at `C:\Snort\etc\snort.conf.orig`).
- **Local rules:** `C:\Snort\rules\local.rules`.
- **Preprocessors:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` and `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Alert log (source of truth):** `C:\Snort\log\alert.ids`.
- **Rotated archives:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **DPAPI-encrypted ntfy config:** `C:\Snort\etc\notify.env` (ACL restricted to `SYSTEM`, `Administrators`, and `LOCAL SERVICE` / `S-1-5-19` read-only).
- **Watcher log:** `C:\Snort\log\notify\snort-notify.log`.
- **Pre-Snort backup & manifest:** `C:\AdGuardHome\backup-pre-snort\` and `C:\AdGuardHome\fortress.manifest.json`.

### Services and Scheduled Tasks

- **Windows Service `SnortIDS`** (NSSM, `Automatic`, dependency `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Task `Snort_Notify_Watcher`**: runs `C:\Snort\snort-notify.ps1` at startup under least-privilege account `S-1-5-19` (`LOCAL SERVICE`, auto-restart on failure, reads via `FileShare.ReadWrite | Delete`, `20 s` general / `60 s` discovery deduplication, burst cap of 6 pushes per `15 s` with event batching).
- **Task `Snort_LogRotate`**: runs `C:\Snort\snort-logrotate.ps1` daily at `03:30` and every `6 h` (rotates and zips `alert.ids` when `> 10 MB` or on `-Force`, keeps 14 `.zip` archives, purges packet captures `snort.log.*` `> 24 h`).
- **Task `AdGuardHome_Fortress_Watchdog`**: monitors `SnortIDS`, the `snort.exe` process, existence/growth of `C:\Snort\log\alert.ids`, and the `snort-notify.ps1` (`Snort_Notify_Watcher`) process.

---

## 3. Deploying on a New Machine

1. Install **Npcap** (with *Loopback Support* enabled, leaving `WinDivert` untouched) and **Snort 2.9.x Win64** into `C:\Snort` (you can pass local installer paths via parameters if not already present).
2. Run as Administrator:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verify everything by double-clicking **`COMPROBAR_SNORT.cmd`** (or running `verify_snort.ps1`).

---

## 4. NPF Interfaces and Windows 11 Limitations

Relevant output from `snort -W` (requires `C:\Windows\System32\Npcap` and `C:\Snort\bin` in the machine `PATH`):

| Role | Typical Interface | NPF Path | Purpose |
| :---: | :--- | :--- | :--- |
| **Primary**| Active physical adapter (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**`SnortIDS` service**: `<SUBRED_LAN>` subnet, outbound traffic, DNS/DoT leaks, LAN discovery |
| **Optional**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**On-demand**: `127.0.0.1` traffic (AdGuard `127.0.0.1:53`, Tor `9050`, local tests against `<IP_LOCAL>`) |

### Technical notes and documented limitations

1. **32-bit DLLs inside the official Snort 2.9.20 Win64 installer:** `Snort_2_9_20_Installer.x64.exe` installs 64-bit `snort.exe` and `lib\`, yet drops 32-bit `wpcap.dll`, `Packet.dll`, `WanPacket.dll`, and `npptools.dll` inside `C:\Snort\bin\`. Moving them to `legacy-x86-winpcap-bak\` and prepending `C:\Windows\System32\Npcap` in `PATH` and `AppEnvironmentExtra` ensures Snort loads authentic x64 Npcap (`1.89`) DLLs without touching `WinDivert`.
2. **Checksum offload on Windows NICs:** `snort.conf.template` sets `config checksum_mode: none` so outbound packets captured by Npcap before hardware checksum offload are not silently dropped by Snort.
3. **Loopback traffic (`127.0.0.1`) and self-connections to `<IP_LOCAL>`:** On Windows, connections from the host itself to `127.0.0.1` or its own IP traverse `\Device\NPF_Loopback` rather than the physical NIC. The persistent service watches the physical adapter to avoid constant noise from `decoy_dns.js` / `doh-tor-bridge.js` and contention on `alert.ids`. To inspect loopback on demand:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

5. **Local multicast in `HOME_NET` (2.2.7):** `HOME_NET` includes `224.0.0.0/4` in addition to the LAN and `127.0.0.1/32`, so LAN SSDP/UPnP and mDNS do not match `!$HOME_NET` and stop raising "towards Internet" alerts (rule `1000100`); suspicious multicast remains covered by specific rules. Ports `1900`, `21`, `23`, `445` and `5900` have explicit rules.

4. **Promiscuous mode on Wi-Fi (802.11 Managed Mode):**With Npcap on Wi-Fi (`Dot11Support=0`), Snort passively captures real third-party**multicast/broadcast/Layer-2** traffic on the LAN (verified via third-party IPv4/IPv6 mDNS frames to `224.0.0.251:5353` / `ff02::fb:5353`). Under 802.11 infrastructure mode without Monitor Mode or wired Ethernet, Wi-Fi firmware drops unicast traffic addressed solely to other LAN MACs.
5. **Interaction with Windows Firewall (WFP) and AdGuard Home:**
   - `AdGuard_Block_Outbound_DNS_UDP/TCP` rules block outbound DNS at the WFP layer before reaching Npcap's LWF driver; Snort serves as a second detection layer if the firewall is ever disabled or bypassed.
   - AdGuard Home blocks configured domains by returning `0.0.0.0` at DNS (`127.0.0.1:53`); if a client attempts direct HTTP/HTTPS connections by IP with a monitored `Host` header or SNI, Snort still detects it even with `GoodbyeDPI` active.

---

## 5. Summary of Rules in `config/local.rules` (76 rules)

| SID | Protocol / Flow | Description / Message |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53`, and TLS SNI `443` (`1000006`–`1000009`) | Access to `facebook` (HTTP/SNI/DNS) and monitored domains (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) and external pings |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, `Nmap` payload) and LAN sweeps |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (only toward the protected host) |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP), and `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | DoT (`853`) leaks outside Tor and external probes against Fortress internal ports (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP/ICMP -> `$LOCAL_IP` | SSH (`22`) and RDP (`3389`) brute force at 6 SYN/60 s, common port scan (8/5 s), SYN sweep (25/10 s), and ICMP flood (20/5 s) with `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` and `$HOME_NET -> !$HOME_NET` | Remote access from outside the LAN (`21,22,23,445,3389`) and outbound Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`), and VNC (`5900`) to the Internet |
| `1000100`–`1000103` | UDP `1900`, TCP backdoor, ICMP | SSDP/UPnP toward the Internet (excluding local multicast), connections to backdoor/C2 ports (`1337,4444,4445,6667,31337`), inbound traffic from the Internet to those ports, and ICMP exfiltration (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | `curl`, `wget`, PowerShell, `python-requests`, and `Go-http-client` User-Agents; `.exe`, `.ps1`, and `.bat` downloads over HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Potential DNS-over-QUIC (`853/UDP`) leak outside Tor |
| `1000114`–`1000117` | TCP/UDP `443` to DoH IPs & TLS SNI | Direct TCP/UDP `443` DoH leak (Cloudflare/Google/Quad9/OpenDNS) and SNI-based DoH (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Oversized UDP DNS query (`dsize:>200`, tunneling), external TCP DNS burst (10/30 s), and potential `.onion` leak outside Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Outbound/inbound connections to common C2 ports (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) and IRC C2 channel (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/External | Lateral movement via WinRM (`5985/5986`), WMI/RPC (`135`), SMB sweep/brute force (`445`, 6/30 s), and external access to Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP LOLBins (`CertUtil`, `Microsoft BITS`, `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf` stagers), `.dll`/`.msi` downloads over HTTP, and NTP burst (`15/60 s`) |

---

## 6. Validation Results

| # | Mandatory Check | Result | Observed Evidence |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` and `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 NPF interfaces listed (physical adapter + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | ICMP rule (`ping` to gateway) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` logged in `C:\Snort\log\alert.ids` |
| 3b | Nmap rules (SYN, FIN, XMAS, NULL, Payload) & SSH `:22` | **PASS** | `SID 1000020`, `1000030` fired over TCP socket on `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` fired on physical adapter (`alert.ids`) via L2 `wpcap.dll` frames |
| 3c | RDP rule (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` fired via TCP socket on physical adapter and Loopback |
| 3d | Monitored domains (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` fired via HTTP TCP `:80` and `SID 1000002` (DNS UDP `:53`) on Loopback |
| 3e | DNS (`:53`) & DoT (`:853`) leaks | **PASS** | WFP firewall blocks outbound UDP `:53` socket before reaching physical adapter; `SID 1000050`, `1000051`, and `1000080` verified in `alert.ids` via `wpcap.dll` |
| 3f | Local discovery & WPAD | **PASS** | `SID 1000060` (passive LAN mDNS), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070`, and `SID 1000071` (WPAD UDP/TCP) logged in `alert.ids` |
| 4 | Promiscuous mode / third-party LAN traffic | **PASS (802.11 limit)** | Third-party IPv4/IPv6 mDNS multicast frames captured passively; 802.11 third-party unicast limited by Wi-Fi firmware without Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` & rotation | **PASS** | `alert.ids` active and growing during tests; `snort-logrotate.ps1` (`ExitCode: 0`) and zip archive `C:\Snort\log\archive\alert-*.ids.zip` verified |
| 6 | Persistent Windows service & Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`); after `Stop-Service SnortIDS -Force`, `watchdog.ps1` recovered it in**4 s** and logged `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` files) |
| 7 | Secure push notifications (`ntfy`) | **PASS** | Manual test (`snort-notify.ps1 -Test`) and real alerts delivered via `tor-socks5` (with direct HTTPS fallback); burst-capped at 6 sends/`15 s` and `20 s`/`60 s` per SID; internal IPs sanitized (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coexistence with The Fortress & latency | **PASS**| `test_fortress.ps1`**28/28 OK**and `verify_snort.ps1`**28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running`; local DNS `40 ms` (uncached) / `1 ms` (cached); Tor exit `223 ms` |

---

## 7. Managing the Secure ntfy Channel & Topic Rotation

The high-entropy random topic (`fortress-snort-<32 hex>`) is encrypted using **DPAPI (`LocalMachine`)** inside `C:\Snort\etc\notify.env` and is never written to logs or source code.

- **View the current subscription URL** (Administrator only, to subscribe in the `ntfy` mobile app):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Cryptographically rotate the topic** (generates a fresh 128-bit topic, re-encrypts `notify.env`, and restarts the watcher):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Send a manual test push:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

Console menu program to operate Snort without remembering commands. The `GESTOR_SNORT.cmd` launcher requests elevation (UAC) and opens `snort-manager.ps1`. It also supports direct mode for automation:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Option | Function | Detail |
| :---: | :--- | :--- |
| 1 | General status | Services, `snort.exe` process (PID, uptime, CPU, memory), `alert.ids`, 24 h alerts, tasks, watchdog, notifications, rotation and configuration |
| 2 | Alerts | Summary by SID (top 15) and latest N alerts with time, SID, protocol and source -> destination; `-Sid` and `-Lineas` filters |
| 3 | Rules and filters | All 76 rules (SID, revision, protocol, message), the `event_filter` entries in `threshold.conf`, and lookup of a rule by SID |
| 4 | Configuration | Network variables, `checksum_mode`, `logdir`, `detection`, includes, 17 preprocessors, service and key files |
| 5 | Verification | Runs `verify_snort.ps1` (full, without ntfy, without Loopback or with `-TestRecovery`) |
| 6 | Service | View status, start, stop or restart `SnortIDS` |
| 7 | Rotation | Status of `alert.ids`, files in `log\archive` and captures `snort.log.*`; runs `snort-logrotate.ps1 -Force` |
| 8 | Notifications | Watcher status, latest log lines, test push, view topic or rotate topic |
| 9 | Integrity | `integrity-check.ps1 -Verify` and/or `test_fortress.ps1` |
| 10 | Report | Generates `C:\Snort\log\informe-snort-<date>.txt` with status, alerts, rules, filters, configuration, tasks and notifications |
| 11 | Tasks | `Snort_*` and `AdGuardHome_Fortress_*` tasks with status, last run, result and next run |
| 12 | Help | Detailed guide to options, files, rules, filters and troubleshooting |

> The manager only reads status and alerts in informative options. Options 5–10 run real actions (verification, service, rotation, ntfy push, integrity and report). If you repeat verification within 5 minutes, the `event_filter` entries can return WARNINGS.

---

## 9. Full Rollback

To cleanly remove the Snort integration (services, scheduled tasks, watcher process, added `PATH` entries, `C:\Snort` folder, and restore original `watchdog.ps1` + `fortress.manifest.json`) without touching `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert`, or `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## v2.2.9 update

- `scripts/snort-notify.ps1` is fail-closed with `SNORT_NTFY_VIA_TOR=1` (no direct fallback unless `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`), with Tor retry, rotating SOCKS credential and 60 s backoff.
- `scripts/snort-logrotate.ps1` prunes NSSM logs (keeps 10) and rotates `snort-notify.log`; `scripts/snort-health.ps1` and `scripts/watchdog.ps1` share the `Global\FortressSnortService` mutex.
- Rules `1000103` (`dsize:>512`) and `1000110`–`1000112` (`pcre` bounded to a real extension) validated with `snort -T`; `extras/snort/*.ps1` are wrappers over `scripts/`; `verify_snort.ps1` and `snort-manager.ps1` match `jpscalero/snort-fortress` v1.1.0.

## v2.2.10 update

- **`snort-notify.ps1`**: `.curlcfg` temporary file ACL uses valid SIDs (`S-1-5-18`, `S-1-5-32-544` and `S-1-5-19`); the file is created empty, locked down with an `icacls` call checked via `$LASTEXITCODE` and only then receives URL/token. The file is removed in `finally`.
- **`VER_SNORT.exe`**: the unsigned WinForms viewer from `jpscalero/snort-fortress` v1.1.0 (`FileVersion 0.0.0.0`) is not deployed to `C:\Snort` in combined mode; it was removed and kept in the external backup. Use `COMPROBAR_SNORT.cmd` or `GESTOR_SNORT.cmd`; download the viewer from the `snort-fortress` release if needed.
- **Legitimate alerts**: `1000060` (mDNS IPv4/IPv6 from neighbours such as `.93`, `.108`, `.115` or link-local `fe80::...`), `1000061`/`1000062`/`1000070` during `verify_snort.ps1` (test probes from `.247` to the gateway) and `1000105` (curl User-Agent during tests) are expected detections, not IDS failures. The host does not emit LLMNR/NBT-NS/mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` on active adapters and `Dnscache\Parameters\EnableMDNS=0`.
- **Parity**: `.gitattributes` pins `*.ps1`, `*.cmd` and `*.rules` to CRLF; `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` and `rules\local.rules` have identical SHA-256 in the repo and `C:\Snort`.

## v3.0.0 update — 76 Rules, XDR Correlation, and Snort 3 / Suricata Roadmap

- **+20 new rules (`SID 1000114`–`1000133`) validated with `snort -T`:** passive detection of TCP/UDP `443` and SNI DoH bypass, UDP/TCP DNS tunneling, `.onion` leaks, modern C2 ports (Cobalt Strike/Sliver/IRC), WinRM/WMI/SMB/Kerberos lateral movement, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), and NTP bursts, with dedicated `event_filter` entries in `extras/snort/threshold.append`.
- **Fortress XDR v4.5.2 integration:** `fortress-xdr/src/xdr_snort.py` ingests `C:\Snort\log\alert.ids` in real time and correlates NIDS alerts with Sysmon, JA4, and DNS events inside the Kill-Chain graph.
- **Residual ACE purge in scoped ACL:** `Set-FortressPathAcl` in `scripts/fortress-health.ps1` also strips any residual explicit SID (`S-1-5-21-...`) before running `Assert-FortressSnortAcl`.
- **Documented evolution (Issues `#20`–`#24`):** offline PCAP suite in CI, bidirectional Snort ↔ XDR ↔ AdGuard pipeline, community feed updater over Tor, **Snort 3 Win64 Npcap** coexistence, and **Suricata 7/8 (Linux/Gateway) with native JA4 + EVE JSON**.
