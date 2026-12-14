# Troubleshooting

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md)

## No Internet after installing

1. Check that AdGuard answers:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Run the failsafe with tracing:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. If the log says `EMERGENCY MODE`, DNS is already on `1.1.1.1` and the
   anti-leak rules are off: you have your network back. Check why AdGuard does not
   start (`AdGuardHome.log`).

## "Port 53 in use" or AdGuard does not start

`SharedAccess` (ICS) hijacks the port. The installer neutralizes it; if something
re-enables it (an update, the mobile hotspot), run again:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Warning: with `SharedAccess` disabled, the **Windows mobile hotspot does not
work**. USB tethering does.

## DNS works but `.onion` domains do not

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

If there is no endpoint, the `torrc` has no `DNSPort`. Copy
`config/torrc.template` and restart Tor.

## Tor connects but latency is very high

That is expected: every cold query crosses three hops. Verify that AdGuard's
cache is active and that `MaxCircuitDirtiness` is not too low (1800 s is the
recommended value). If the ISP throttles Tor, enable bridges in the `torrc`.

## The sentinel does not start or restarts in a loop

The watchdog no longer relaunches it when credentials are missing. Check:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typical causes:

| Symptom in the log | Cause | Solution |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` absent or empty | Create `config/.env` from `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Key missing | Set the key or `AI_MODE=off` |
| `No launcher` in `watchdog.log` | The `.cmd` files were not copied | Run the installer again |

## Many accumulated `wscript.exe` processes

That was the 1.0.0 bug: the watchdog launched a new launcher every 30 s without
checking whether one was already in flight. Version 2.0.0 avoids it with in-flight
launcher detection and a 5-minute cooldown. To clean up the remaining ones:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome or Edge ignore filtering

They have their own DoH. Apply the policy and check in `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## The suite says WARNING on the decoy check

If the decoy was launched by SYSTEM, its command line is not readable without
elevation. It is a **warning**, not a real failure: run the suite as
administrator.

## I want to undo everything

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

It keeps configuration, logs and backups unless you add `-RemoveData`.

## The watchdog does not update the heartbeat (test 13)

If `watchdog.heartbeat` is hours or days old, check the task and its identity:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard runs a `permcheck` that can remove SYSTEM from the directory ACL. That is
why the watchdog must run with the administrator user account in S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

If the file cannot be read/written, repair its ACL from an elevated console:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Do not register the watchdog as SYSTEM again: the ACL can remove it on the next
AdGuard start.

## Wi-Fi or IPv6 still use the router

If an interface keeps `192.168.0.1` or an IPv6 DNS `fec0:...`, the problem is not
in AdGuard but in the adapter configuration. Check every interface, including
virtual and disconnected ones:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

In an **elevated** console, reapply the failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

The correct state is `127.0.0.1` for IPv4 on every non-loopback interface with an
IP address. If the IPv6 stack is enabled, add `::1` and check 17 performs a real
IPv6 query. If it is disabled by policy (`DisabledComponents=255`), there is no
IPv6 address to configure and the suite accepts IPv4 as the complete state.
Detail: [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.en.md).

## DNS goes back to 127.0.0.1 on its own

That is the expected behaviour of the `AdGuardHome_DNS_Failsafe` failsafe: if
AdGuard answers, it adopts `127.0.0.1` so the system is never left without DNS.
It is neither a leak nor a failure of test 17.

The `AdGuard_Block_Outbound_DNS_UDP` and `AdGuard_Block_Outbound_DNS_TCP` rules
block port 53 for **any** program (`Program=Any`), including the router. That is
why DHCP (`192.168.0.1`) does not resolve; the only functional state is
`127.0.0.1`. Check with:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

The `test-dhcp-mode.ps1` script is a diagnostic: it temporarily disables the DNS
53 rules, measures DHCP and **restores only** `127.0.0.1`, the rules and the
tasks. Do not use it as a permanent configuration. To set DNS deliberately use:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

On this network the router rejects DNS even with the rules disabled, so DHCP does
not resolve. Do not open port 53 hoping to fix it.

## NetBIOS is still at 1/2 after hardening

The registry is already at `NetbiosOptions=2`, but the adapter can keep the
previous state until reboot. Run `harden-network-protocols.ps1` and reboot
Windows; there is no need to run the hardening again.

## Access denied to fortress.manifest.json (test 21)

The manifest contains no secrets and must be readable without elevation. In an
elevated console:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenerate the manifest after changing scripts; otherwise test 21 will also fail
with an outdated hash.

## Tor blocked: bridges (`tor-bridges.ps1`)

If Tor's bootstrap stalls or exit probes fail persistently:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alerts not arriving (`fortress-alerts.ps1`)

1. Check current status (tokens stay masked):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Confirm `ALERTS_ENABLED=1` is set in `config\.env`.
3. `NTFY_URL` only accepts `https://` or `http://127.0.0.1` / `http://localhost`
   (external plain HTTP URLs are rejected so host metadata is never sent in the
   clear).
4. If an alert was skipped as `rate-limited`, it is still within
   `ALERT_MIN_INTERVAL` (default 300 s per code).

## Rotation rolled back (`rotate-upstream.ps1`)

If `rotate-upstream.ps1` rolls back (`rolledBack=true` in
`data\upstream-rotation.state.json`), the `.bak-rotation-*` backup was restored
automatically because `--check-config`, a YAML invariant or the post-switch
`127.0.0.1:53` probe failed. Inspect candidates and dry-run without writing:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## A legitimate website shows `ERR_ADDRESS_INVALID` (e.g. `netflix.com`)

Snort runs in passive IDS mode and does **not** drop traffic. If the browser displays `ERR_ADDRESS_INVALID`, AdGuard Home is returning `0.0.0.0` because that service is enabled under `filtering.blocked_services.ids` or matched by a block rule in `C:\AdGuardHome\AdGuardHome.yaml`.

1. Inspect the block reason in the web panel (`http://127.0.0.1:3000` -> *Filters -> Blocked services* or *Query log*).
2. Unblock the service if needed, flush the Windows DNS cache (`Clear-DnsClientCache`), and hard-reload (`Ctrl+F5`).

## `snort.exe -V` or `SnortIDS` fails due to 32-bit DLLs or `Npcap`

The official Snort 2.9.20 Win64 installer ships 32-bit WinPcap DLLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) inside `C:\Snort\bin\`. Run `scripts\setup-snort.ps1` (or move them to `C:\Snort\bin\legacy-x86-winpcap-bak\` and prepend `C:\Windows\System32\Npcap` to the machine `PATH`) without touching `WinDivert`.

To verify the full IDS + Fortress stack in 1 click, double-click `COMPROBAR_SNORT.cmd` (or run `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).
