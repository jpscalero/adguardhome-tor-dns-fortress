# Compatibility by Windows edition and by Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

This document explains which fortress modules are enabled on **Windows Home,
Pro, Education and Enterprise**, what is skipped on each one and whether
everything works when the machine is connected over **Ethernet cable** instead of
Wi-Fi.

> **Summary:** the DNS/Tor/firewall/failsafe/watchdog core is identical on every
> edition. What changes is the native Windows hardening that can be added on top.
> Home stays on the basic profile; Pro, Education and Enterprise add audit modules
> and checks, never automatic application blocking.

---

## 1. How the edition is detected

The installer reads the real edition from the Windows registry and computes a
profile:

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Detection uses:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` and `UBR`
- `[Environment]::Is64BitOperatingSystem`

Recognized editions:

| Windows edition | Usual EditionID | Profile | Tier |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, etc. | Enterprise | 4 (not officially supported) |
| Unknown edition | — | Home (minimum) | 1 |

`Windows 10` and `Windows 11` are distinguished by build (`22000` or higher is
Windows 11). The version (`22H2`, `23H2`, `24H2`, `26H2`...) is shown but does not
change the profile: what rules is the edition and the real capabilities of the
system.

### Forcing a profile

A specific profile can be requested for testing or a controlled installation:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forcing **does not invent capabilities**: if a Windows Home is forced to
Enterprise, the modules Home does not support are still skipped. The forced
profile only decides which available modules are attempted.

In addition, a requested profile **never exceeds the real edition**: the effective
`Tier` is trimmed to the detected tier and the profile shows as
`Enterprise (forced, limited to Advanced)`. That way each machine blocks the
profiles that do not belong to it, even if the switch is passed by hand:

| Real edition | Profiles it can run | Profiles that get trimmed |
|---|---|---|
| Home | Home (Basic) | Pro, Education and Enterprise |
| Pro | Home and Pro (up to Advanced) | Education and Enterprise |
| Education | Home, Pro and Education (up to Education) | Enterprise |
| Enterprise | All (up to Enterprise) | — |

To check it without changing anything:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

On a Home, Pro or Education machine the output will show
`EnterpriseReport: Not available on this Windows edition` and a trimmed `Tier` in
the profile header.

---

## 2. Module matrix

Legend: ✅ applied or checked; — skipped.

| Module | Home | Pro | Education | Enterprise | What it does |
|---|:---:|:---:|:---:|:---:|---|
| **DNS/Tor core** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, filters, cache, anti-leak firewall, failsafe, watchdog, browser DoH and `.env` ACL. |
| **Firewall logging** | — | ✅ | ✅ | ✅ | Enables blocked-packet logging on the Domain/Private/Public profiles. |
| **DNS Client logging** | — | ✅ | ✅ | ✅ | Enables the `Microsoft-Windows-DNS-Client/Operational` channel for diagnostics. |
| **Defender in audit** | — | ✅ | ✅ | ✅ | ASR, Network Protection and Controlled Folder Access in **audit** mode, without blocking applications. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Checks for active `.cip` policies; does not modify them. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Checks the encryption state; does not enable BitLocker or generate keys. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Checks whether the features are available; does not install them. |
| **AppLocker** | — | — | ✅ | ✅ | Checks the service and policies; does not block applications. |
| **Credential Guard** | — | — | ✅ | ✅ | Checks VBS/Credential Guard; does not change boot. |
| **Application Guard** | — | — | ✅ | ✅ | Checks whether the feature is installed; does not enable it. |
| **Enterprise report** | — | — | — | ✅ | Generates `edition-hardening.report.json` with all states and the audit. |

### Why Home does not carry the Pro modules

It is not an artificial limitation: Windows Home does not include the local Group
Policy editor (`gpedit.msc`), AppLocker, Credential Guard, full BitLocker, Hyper-V
or Windows Sandbox. Nor does it support Defender's ASR rules with the same
coverage as Pro/Enterprise. The fortress core depends on none of that, so Home
works perfectly with the basic profile.

### Why Pro does not carry AppLocker or Credential Guard

Microsoft reserves AppLocker and Credential Guard for **Education and
Enterprise**. Pro does have App Control/WDAC, BitLocker, Hyper-V, Sandbox and the
ASR/NP/CFA rules in audit; that is why its profile is "Advanced", not
"Enterprise".

Controlled Folder Access also exists in Home, but the audit module is enabled from
Pro upwards so as not to change Home's basic profile. It is not enabled in block
mode on any edition.

### What is actually applied

- **Firewall logging**: changes `LogBlocked` and the maximum log size. The previous
  value is saved for `-Undo`.
- **DNS Client logging**: enables an event channel. Whether it was active is saved
  for `-Undo`.
- **Defender in audit**: if Defender is active, adds ASR rules in `AuditMode`,
  enables Network Protection in audit mode (`2`) and Controlled Folder Access in
  audit mode (`2`). It does **not** put anything in block mode.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox and
  Application Guard**: read-only. Their state is reported and not changed.
- **Enterprise report**: JSON with the profile, applied modules, skipped modules,
  readings and warnings.

---

## 3. What changes on each edition

### Windows Home — Basic profile

- Full core: local DNS, Tor, DoH, `.onion`, filters, firewall, failsafe, watchdog,
  browser DoH and credential ACL.
- No Windows audit modules.
- It is the recommended profile for home machines: less change surface and the same
  DNS guarantees.

### Windows Pro — Advanced profile

- Everything in Home.
- Firewall and DNS client logging to diagnose blocks.
- Defender audit (ASR/NP/CFA) without blocking.
- App Control/WDAC, BitLocker and Hyper-V/Sandbox checks.

### Windows Education — Education profile

- Everything in Pro.
- AppLocker, Credential Guard and Application Guard checks.
- Useful on educational machines that already have application policies.

### Windows Enterprise — Enterprise profile

- Everything in Education.
- Consolidated `edition-hardening.report.json` report.
- Shows the state of the advanced audit and of every capability.
- Does not enable AppLocker/WDAC/Credential Guard automatically: in a company those
  policies must be deployed with Intune/GPO and tested first.

### Special editions

- **Pro for Workstations**: same capabilities as Pro for the fortress.
- **Pro Education**: treated as Pro; AppLocker/Credential Guard are not guaranteed.
- **Enterprise LTSC / IoT Enterprise**: Enterprise profile; some optional features
  (Application Guard, Store) may not be installed. The report reflects that as
  `not found`.
- **Windows Server**: detected as Enterprise, but the project is designed for
  desktop Windows 10/11. GoodbyeDPI and the desktop modules are not guaranteed.

---

## 4. How it is applied and reverted

The installer automatically calls:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

To see what it would do without changing anything:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

If you prefer to install only the core and not touch native hardening, use
`install_fortress.ps1 -SkipEditionHardening`. The easy installer does not do that
by default: on Home there are no additional modules and on Pro/Enterprise they are
applied in audit mode.

To revert the firewall, DNS Client and Defender changes:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

The original state is saved in:

```text
C:\AdGuardHome\edition-hardening.state.json
```

The machine-readable report is saved in:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` also runs `-Undo` automatically. If any change cannot be
reverted, it keeps the state file to retry and warns.

---

## 5. Does everything work over Ethernet?

**Yes.** The fortress core works the same over Ethernet cable as over Wi-Fi. No
feature depends on the wireless adapter:

| Component | Ethernet dependency |
|---|---|
| AdGuard Home | Listens on `127.0.0.1:53` and `::1:53`; does not depend on the physical interface. |
| Tor SOCKS5 | Listens on `127.0.0.1:9050`; traffic leaves over the active connection, whether Ethernet or Wi-Fi. |
| Tor DNSPort | Listens on `127.0.0.1:5350`; resolves `.onion` without depending on the interface. |
| Anti-leak firewall | Blocks outbound ports 53/UDP, 53/TCP, 853/TCP and 5353/UDP; applies to every interface. |
| Failsafe | Configures the active physical adapters, Ethernet included. |
| Watchdog | Includes `Ethernet` in the local IP synchronization if the LAN service is enabled. |
| GoodbyeDPI | Works at the WinDivert level; it does not distinguish Ethernet from Wi-Fi. |
| Browser DoH | It is a browser policy; it does not depend on the network. |

### How the installer configures Ethernet

1. Enumerates adapters with `Get-NetAdapter` whose state is `Up`.
2. Excludes the ones that look virtual/Hyper-V.
3. Sets `127.0.0.1` as IPv4 DNS on each active physical adapter.
4. Purges the DNS cache.
5. The failsafe checks every two minutes and sets `127.0.0.1` back if DHCP or a VPN
   changed it.

Manual check:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

If the Ethernet adapter appears with `127.0.0.1`, DNS is going through the
fortress.

### Special cases you should know about

1. **Only a virtual adapter is active** (Hyper-V, VPN, Docker, WSL): the installer
   excludes virtual ones. If there is no physical adapter `Up`, DNS is not
   configured automatically. Plug in the cable or configure DNS by hand.
2. **Ethernet with a captive portal or 802.1X**: DNS may be set to `127.0.0.1`
   before you authenticate. If the portal does not load, disconnect and reconnect;
   the failsafe will restore the configuration. You can also run `COMPROBAR.cmd` to
   see the state.
3. **IPv6**: the installer configures IPv4 DNS (`127.0.0.1`). AdGuard listens on
   `::1`, but Windows does not receive `::1` as IPv6 DNS automatically. On an
   **IPv6-only** network you must add it by hand:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   On normal dual-stack networks IPv4 works and the firewall rules block direct
   IPv6 DNS so there is no leak.
4. **Router handing out its own DNS**: the installer changes the DNS **of this
   PC**, not of the router. Other LAN devices will keep using the router's DNS. To
   protect the whole LAN, the router must point to AdGuard Home; that is outside
   this repository.
5. **Several cards at once** (Ethernet + Wi-Fi): DNS is configured on all active
   physical ones. There is no conflict: they all point to the same local AdGuard.
6. **Third-party VPN**: the failsafe acts on physical adapters; the VPN's virtual
   adapters are left out. If the VPN changes the physical adapter's DNS and AdGuard
   answers, the failsafe returns it to `127.0.0.1` because the anti-leak rules block
   external DNS. If you want the VPN to use AdGuard, also set the VPN's DNS to
   `127.0.0.1`.

---

## 6. Quick questions

**Does Home lose privacy features?** No. It loses native Windows hardening modules
that Home does not have (AppLocker, Credential Guard, BitLocker, Hyper-V, etc.), but
it keeps the whole DNS/Tor/firewall/failsafe/watchdog core.

**Is Enterprise more secure for the fortress?** It adds audit and visibility, not
more DNS anonymity. Anonymity depends on Tor and on the AdGuard configuration,
which is the same on every edition.

**Is AppLocker enabled on Enterprise?** Not automatically. Only its state is
checked. Enabling AppLocker without a tested policy can prevent programs from
opening.

**Can I use Ethernet and Wi-Fi at the same time?** Yes. Both active physical
adapters point to `127.0.0.1`; local DNS traffic always reaches AdGuard.

**Does the watchdog change the `bind_hosts` IP if I change networks?** Only if you
added a LAN IP to `bind_hosts` in `AdGuardHome.yaml`. By default the template
listens on loopback only and needs no IP synchronization.
