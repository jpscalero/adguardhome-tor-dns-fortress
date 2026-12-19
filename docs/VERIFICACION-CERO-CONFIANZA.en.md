# Zero-Trust Verification: Proving Everything Is Real

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

To be 100% certain that **The Fortress**enforces protection on real network traffic rather than printing green checks or serving stale cached answers, combine the repository suites with these**8 independent, empirical, and destructive tests**from an**elevated PowerShell (Administrator)** window.

---

## 0. Automated baseline + live crash-recovery test

First run both built-in verification suites, passing `-TestRecovery` to `verify_snort.ps1` so `SnortIDS` is deliberately stopped and timed until the Watchdog revives it:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Then run the **8 independent checks** below to verify physical enforcement without trusting internal assertions alone.

---

## 1. Negative firewall proof: attempt a DNS leak (must fail)

If the Windows Filtering Platform (WFP) rules are genuinely active, any direct outbound DNS, DoT, or public DoH attempt **must fail**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **What this proves:** confirms `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853`, and `AdGuard_Block_Outbound_DOH_IPs_TCP` are actively enforced in kernel. If `8.8.8.8` returns an A record, a leak path is open.

---

## 2. Exclusive port 53 ownership & zero direct external connections from AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **What this proves:** rules out `SharedAccess` (`svchost.exe`) hijacking IPv4 `:53` and proves `AdGuardHome.exe` sends queries strictly over loopback (`127.0.0.1:5336` or `5350`), never straight out to third-party IPs (`9.9.9.9`, `1.1.1.1`, etc.).

---

## 3. Blind Tor exit proof, live `.onion` resolution, and external DNS-leak oracle

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Also open **`https://dnsleaktest.com`** (*Extended test*) or **`https://ipleak.net`** in your browser:
* **What this proves:** `check.torproject.org` must return `"IsTor":true` with an exit IP different from your ISP IP; the `.onion` query must return a `10.192.x.x` synthetic IP (`AutomapHostsOnResolve`); and external leak sites must never show your ISP DNS resolver or home IP.

---

## 4. Cache bypass, live DNSSEC validation failure, and active rule blocking

Because the optimistic RAM cache answers repeat domains in `0 ms`, test with queries that cannot be spoofed from cache:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Open `http://127.0.0.1:3000` -> **Query log**: verify the random subdomain just resolved through `127.0.0.1:5336` and `use-application-dns.net` was blocked. If `dnssec-failed.org` returns an IP address, DNSSEC validation is not enforcing.

---

## 5. Verify browsers cannot bypass Windows DNS via built-in DoH

* In **Chrome / Edge / Brave**: open `chrome://policy`, `edge://policy`, or `brave://policy` and confirm `DnsOverHttpsMode` shows**`off`**.
* In **Firefox**: open `about:config` and verify `network.trr.mode` is set to `0` or `5`.

---

## 6. Live background processes, parallel kernel drivers (`Npcap` + `WinDivert`), and active logs

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **What this proves:** both `npcap` and `WinDivert` must show `Running`; `decoy.log` must record fresh activity every `20–55 s` and `watchdog.heartbeat` must remain `< 120 s` old.

---

## 7. Live Snort IDS packet capture, `alert.ids` byte growth, and DPAPI/Tor push test

Do not rely solely on `SnortIDS` showing `Running`: generate fresh real wire traffic and confirm exact byte growth plus encrypted push delivery:

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **What this proves:** `alert.ids` grows immediately on disk with current timestamps, `notify.env` stores ciphertext prefixed with `DPAPI:` (`LocalMachine`), and your phone receives the test alert sent over Tor SOCKS5.

---

## 8. Destructive self-healing & SHA-256 cryptographic integrity test

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* Within **30–40 seconds**, `watchdog.log` must record the outage and restart `SnortIDS` automatically (`Ctrl+C` exits `-Wait`). You can perform the same destructive test on `Stop-Service tor -Force` and watch `watchdog.ps1` restore it after two failed `9050` probes.
