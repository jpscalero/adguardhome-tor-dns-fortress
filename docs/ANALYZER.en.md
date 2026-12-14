# Real-time analyzer

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` watches the DNS fortress every minute and repairs known
failures. It sends no email, opens no outbound connections of its own and
contains no credentials.

## What it checks

| Area | Check |
|---|---|
| Services | `AdGuardHome`, `tor` and `GoodbyeDPI` |
| Local DNS | Real query to `127.0.0.1:53` over UDP and TCP |
| Tor | SOCKS `9050` and DNSPort `5350` |
| Bridge 5336 | Only if `AdGuardHome.yaml` declares it as upstream |
| System | Non-loopback adapters with `127.0.0.1`, IPv6 and anti-leak rules |
| Operation | Watchdog heartbeat, CPU, RAM and free space on `C:` |
| Leaks | AdGuard connections to 53/443/853 outside loopback |

## Automatic repairs

The analyzer only applies bounded changes and records each one:

- Starts stopped services.
- Reapplies `127.0.0.1` on adapters that lost it.
- Re-enables the `AdGuard_Block_*` firewall rules.
- If bridge 5336 is configured but broken and `5350` answers, it switches the
  upstream to `127.0.0.1:5350` with a backup and `--check-config` validation.
- After two cycles with DNS down, it restarts AdGuard with a five-minute cooldown
  so it does not loop.
- Purges the DNS cache when it finishes.

It does not change `protection_enabled`, does not enable Safe Browsing, does not
touch the filter lists and does not disable the firewall.

## State and execution

```powershell
# A manual pass
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Analyse only, no repairs
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

The `AdGuardHome_Fortress_Analyzer` task runs every minute with the current
account in S4U, hidden window, single instance and a five-minute limit. The
installer registers it and the uninstaller removes it.

Files:

| Path | Content |
|---|---|
| `data/analyzer-state.json` | Last state, issues, metrics and repairs |
| `data/analyzer-events.jsonl` | History of alerts and repairs |
| `analyzer.log` | Log rotated at 2 MB |

The state contains no passwords and no DNS query contents.

## When it records an alert

- First cycle after installing or after a state change.
- State change (`healthy`/`degraded`).
- Change in the list of issues or warnings.
- Reminder every 30 minutes if the state does not change.

Alerts stay in `data/analyzer-events.jsonl`; they are delivered to no mailbox. A
failure to record the event stops neither the repair nor the analysis.

## Limits

- The analyzer is no substitute for a SIEM, an EDR or external monitoring. If the
  machine is off, there is no analysis.
- It can restart services. If you are diagnosing a failure, use `-NoRepair` to
  observe without interfering.
- Upstream changes are validated with `AdGuardHome.exe --check-config` and rolled
  back if the YAML is not valid.

## Rollback

```powershell
# Stop and remove the analyzer task
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

The full uninstaller already removes the task. Do not delete `AdGuardHome.yaml`
or the anti-leak rules to "go back": use `scripts\uninstall_fortress.ps1`.
