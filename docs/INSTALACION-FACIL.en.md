# 🟢 Super Easy Installation (For Beginners — 3 Clicks)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

This guide is designed for people who have **never used GitHub, PowerShell, or Tor**.
You do not need to type a single command or know how to program: just **download, extract, and double-click**.

> [!TIP]
> **Ultra-fast 3-click summary (v3.0.0):**
> 1. Download `fortress-v3.0.0.zip` from [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (or click the green **`Code` → `Download ZIP`** button).
> 2. Right-click the ZIP file → **`Extract All...`** → **`Extract`**.
> 3. Open the folder and **double-click `INSTALAR-TODO.cmd`** → click **`Yes`** on the Windows prompt and wait for it to finish.
>
> **How do I check it?** Double-click `COMPROBAR.cmd` (it should show `29/29 OK`).  
> **How do I remove everything if you change your mind?** Double-click `DESINSTALAR.cmd` and Windows goes back to how it was before.

> **Quick beginner FAQ:**
> - **Will this slow down my Internet, YouTube, or games?** No. Your browsing and videos do NOT go through Tor; only DNS queries do (and they are also cached in RAM at **0 ms**).
> - **Is it normal for Windows to show a blue "Windows protected your PC" prompt?** Yes, this happens with any free GitHub project without a paid commercial signature. Click **More info → Run anyway**. Every downloaded program is automatically verified by **SHA-256** cryptographic fingerprint.
> - **Do I have to install Snort or the advanced Fortress XDR AI?** No, they are **100% optional**. At the end, the installer asks if you want Snort; press `N` if you only want basic DNS protection.

> Always download the files from this official repository or from the official
> AdGuard, Tor and GoodbyeDPI pages listed below. Do not use third-party copies.

> If you already know how to administer Windows, use the technical section of the
> [README](../README.en.md). This guide does the same, but explaining every click.

> **Windows Home, Pro, Education or Enterprise:** you do not have to choose
> anything. The installer detects your edition and applies the corresponding
> profile. Home stays on the basics and Enterprise adds more checks, but the
> DNS/Tor core is the same. It works the same over **Wi-Fi or Ethernet cable**.
> Details in [EDICIONES-WINDOWS.en.md](EDICIONES-WINDOWS.en.md).

---

## What you are going to install

| Program | What it is for | Mandatory? |
|---|---|---|
| **AdGuard Home** | Filters advertising, malware and telemetry for the whole machine. It is the centre of the fortress. | Yes |
| **Tor** | Makes DNS queries leave through three encrypted servers, so your ISP cannot see which domains you request. | Yes |
| **GoodbyeDPI** | Helps your ISP not block pages through traffic inspection (DPI). | Recommended |
| **Portable Node.js** | Feeds the sentinel that detects suspicious domains and the decoy traffic generator. | Recommended |

**Important:**this fortress protects**DNS queries** (the Internet's "address
book"), not all your browsing. Your normal web and video traffic does not go
through Tor. What you do get is that your ISP cannot see which domains you
resolve, and that advertising and malware are blocked before connecting.

---

## Before you start

You need:

- A PC with **Windows 10 or 11, 64-bit**.
- A Windows account with **administrator** permissions.
- **Internet connection** (to download the programs).
- Between **20 and 40 minutes**.
- Your Windows user password, in case Windows asks for it when elevating
  permissions.

Do not install it on a work machine controlled by your company: corporate
policies may block the DNS change. It is also not compatible with the Windows
**mobile hotspot** (the installer disables `SharedAccess`, the service that
manages it). USB tethering does work.

---

## One-step install (recommended)

1. Download this repository and unpack it anywhere (for example `C:\fortaleza`).
2. Double-click **`INSTALAR-TODO.cmd`**.
3. Accept the Windows prompt.
4. Wait. At the end open `C:\AdGuardHome\PANEL-CREDENCIALES.txt` to read the
   panel user and password.

`INSTALAR-TODO.cmd` downloads everything from the official pages:

| Program | What the installer does |
|---|---|
| AdGuard Home | Downloads it, unpacks it and creates your user without a browser |
| Tor | Downloads the Expert Bundle into `C:\Tor` |
| GoodbyeDPI | Downloads it into `C:\GoodbyeDPI` (recommended) |
| Portable Node.js | Installs it inside `C:\AdGuardHome` (optional) |

Then it applies the fortress, installs the services and checks the result.
At the end it asks about **Snort** (optional). If you say no, nothing related to
Snort is installed.

The panel password is saved in `C:\AdGuardHome\PANEL-CREDENCIALES.txt` and in
`config\.env`. **It is never written to the install logs.** `C:\fortaleza` is
not required: the installer works from any folder.

## Manual summary in 6 steps (advanced)

1. Download this repository and unpack it into `C:\fortaleza`.
2. Install AdGuard Home and create your user in its wizard.
3. Unpack Tor into `C:\Tor`.
4. Unpack GoodbyeDPI into `C:\GoodbyeDPI` (recommended).
5. Double-click `INSTALAR.cmd` and wait.
6. Check that everything is green with `COMPROBAR.cmd`.

---

## Step 1 — Download the repository (without installing git)

1. Open this address in your browser:
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Press the green **`Code`**button and choose**`Download ZIP`**.
3. Open your **Downloads** folder. You will see a file called
   `adguardhome-tor-dns-fortress-main.zip`.
4. Right-click it and choose **Extract All…**. On Windows 11 it may be under
   **Show more options**.
5. In the window that appears, delete the path shown and type exactly:

   ```text
   C:\fortaleza
   ```

6. Press **Extract**.
7. Open `C:\fortaleza` and check that `INSTALAR.cmd`, `COMPROBAR.cmd` and the
   `scripts` folder are inside.

> If inside `C:\fortaleza` you see another folder called
> `adguardhome-tor-dns-fortress-main`, go into it and move **all its contents**
> one level up, so that `C:\fortaleza\INSTALAR.cmd` exists. The installer needs
> that exact path.

You do not need a GitHub account or to install anything else for this step.

---

## Step 2 — Install AdGuard Home and create your user

AdGuard Home is the program that filters DNS. We install it first because its
wizard creates the panel password; the fortress installer reuses it.

> If you prefer not to download it manually, `INSTALAR.cmd` can also download or
> update `AdGuardHome.exe` (`v1.0.2`, SHA-256 verified) automatically into
> `C:\AdGuardHome` and prompt you to run the wizard.

1. Open <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. In the **Assets** section, download the file
   **`AdGuardHome_windows_amd64.zip`** (the 64-bit one).
3. Open the Downloads folder, right-click the ZIP and choose **Extract All…**.
4. Type this as the destination:

   ```text
   C:\AdGuardHome
   ```

5. Press **Extract**. Check that `C:\AdGuardHome\AdGuardHome.exe` exists.
6. **Right-click** `AdGuardHome.exe` and choose
   **Run as administrator**.
7. If the blue **"Windows protected your PC"** warning appears, press
   **More info → Run anyway**. It is normal for programs downloaded from GitHub
   without a commercial signature.
8. A black window will open and, after a few seconds, your browser at
   `http://127.0.0.1:3000`. If it does not open by itself, type that address in the
   browser.
9. Complete the wizard:
   - Create a **user** (for example `admin`).
   - Create a **password**and**write it down**. You will need it two more times.
   - Leave the options that come by default.
   - If it asks about the DNS port and says 53 is taken, choose **5353** and
     continue. The installer fixes it later.
10. When finished, you will see the AdGuard Home panel. **Close the black window**
    (the program's, not the browser's) with `Ctrl+C` or with the `X`. If it asks
    whether to stop the batch job, say yes.
11. Check that the file `C:\AdGuardHome\AdGuardHome.yaml` has been created. If it
    does not exist, repeat the wizard.

> **Do not install AdGuard Home as a service yet.** `INSTALAR.cmd` takes care of
> that at the end, once the configuration is ready.

---

## Step 3 — Unpack Tor into `C:\Tor`

1. Open <https://www.torproject.org/download/tor/>.
2. In the **Expert Bundle**section, download the**Windows** version. Do not
   download Tor Browser: for this guide you need the *Expert Bundle*, which
   includes `tor.exe`.
3. Unpack the ZIP.
4. Create the `C:\Tor` folder and move the contents there, so that exactly this
   exists:

   ```text
   C:\Tor\tor.exe
   ```

   If the ZIP creates a subfolder with a long name, go into it and move
   **everything** to `C:\Tor`.

There is no need to run `tor.exe` by hand: the installer registers it as a
service and starts it.

---

## Step 4 — GoodbyeDPI (recommended, not mandatory)

GoodbyeDPI keeps some operators from blocking pages by DPI. If your connection
works well and you do not suffer censorship, you can skip this step; DNS and Tor
will work the same, but the final check will show a `FAILED` on item 7. That is
expected and does not affect DNS privacy.

1. Open <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Download the release `.zip` file (not the source code).
3. Unpack the contents into:

   ```text
   C:\GoodbyeDPI
   ```

4. Check that `goodbyedpi.exe` and some file called `service_install....cmd` are
   inside.
5. Some antivirus programs flag GoodbyeDPI or its `WinDivert` driver as
   suspicious. It is a false positive known for the kind of technique it uses. If
   your antivirus blocks it, you can skip this step.
6. If you play games with anti-cheat (Valorant/Vanguard, Easy Anti-Cheat,
   BattlEye), GoodbyeDPI may interfere. In that case skip it: DNS and Tor still
   protect you.

---

## Step 5 — Run the installer

1. Open `C:\fortaleza`.
2. **Double-click** **`INSTALAR.cmd`**.
3. If Windows shows **"Windows protected your PC"**, press
   **More info → Run anyway**. Then the**User Account Control** warning will
   appear: press **Yes**. If the warning does not appear, right-click
   `INSTALAR.cmd` and choose **Run as administrator**.
4. A blue window will open. You will see something like:

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. Type **the same password you created in the AdGuard Home wizard** and press
   `Enter`. It will ask twice to avoid typos. Nothing will be shown on screen while
   you type: that is normal, it is how passwords are protected. If `config\.env`
   already existed, it will not ask again.
6. The installer will do the rest by itself:
   - downloads or updates AdGuard Home (`v1.0.2`, SHA-256 verified) if missing or outdated;
   - copies your user into the hardened configuration;
   - creates `config\.env` with your credentials;
   - downloads portable Node if it is missing;
   - neutralizes port 53 hijacking;
   - sets the machine's DNS to `127.0.0.1`;
   - creates the anti-leak firewall rules;
   - registers the watchdog, failsafe, analyzer and verified rotation (opt-in);
   - ensures `ControlPort 9051` in Tor for bridge diagnostics;
   - appends missing 2.1.0 opt-in keys to `config\.env` without touching your credentials;
   - installs and starts the AdGuard Home and Tor services;
   - runs the final check (28 points).

7. When it finishes, the AdGuard Home panel will open in the browser. Sign in with
   the user and password you created.

The first time it may take several minutes because AdGuard downloads the
blocklists through Tor. It is normal for the final check to take a while or for
some item to come out yellow/red: wait two minutes and run `COMPROBAR.cmd`.

### What each result means

- **`OK` in green**: that item works.
- **`WARNING` in yellow**: an optional module is not active (for example, the
  sentinel if you did not install Node). DNS is still protected.
- **`FAILED` in red**: that item does not work. See the section
  [If something fails](#if-something-fails).

---

## Step 6 — Check whenever you want

1. Open `C:\fortaleza`.
2. Double-click **`COMPROBAR.cmd`**.
3. Accept the administrator warning.
4. At the end you will see a summary:

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   or

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

The second sentence is not an error: it means DNS and Tor work and only an
optional module is missing.

### Quick manual checks

Open the panel at <http://127.0.0.1:3000>. Under **Filters** the active lists
should appear. Under **Settings → DNS** the mode should be `parallel` and the
upstreams should start with `https://`.

If you want to see blocking in action, open a console and run:

```powershell
nslookup doubleclick.net 127.0.0.1
```

The answer should be `0.0.0.0` or a non-existent domain error. If it returns a
public IP, the lists have not loaded yet or AdGuard is not using the correct
configuration.

---

## If something fails

### "Windows protected your PC" or "Windows blocked this app"

Press **More info → Run anyway**. It happens because the files are downloaded
from GitHub and do not carry a paid commercial signature.

### "Cannot load the file … because running scripts is disabled"

Do not run the `.ps1` files by double-clicking. Always use `INSTALAR.cmd`,
`COMPROBAR.cmd` or `DESINSTALAR.cmd`: they handle the execution policy without
changing the system configuration.

### The installer says `C:\AdGuardHome\AdGuardHome.yaml` is missing

You have not completed the AdGuard Home wizard yet. Go back to
[Step 2](#step-2-install-adguard-home-and-create-your-user), create the user and
close the black window. Then run `INSTALAR.cmd` again.

### "Port 53 is in use" or AdGuard does not start

Windows' `SharedAccess` (ICS) reserves port 53. `INSTALAR.cmd` disables it, but if
something re-enables it (an update, the mobile hotspot), run `INSTALAR.cmd` again.
It is safe to repeat.

### I have been left without Internet after installing

1. Wait 30 seconds: the services may be starting.
2. Run `COMPROBAR.cmd` and see whether AdGuard Home and Tor are green.
3. If it still does not work, open `C:\fortaleza` and run this command in a
   PowerShell console **as administrator**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   That returns DNS to automatic and disables the anti-leak rules. It is the
   safety net: it deletes nothing.

### The panel does not open at `http://127.0.0.1:3000`

Open a PowerShell console **as administrator** and check the service:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

If the service does not exist, run `INSTALAR.cmd` again.

### The sentinel shows a WARNING and the panel works

Most likely the password saved in `config\.env` does not match the panel's. Open
`C:\AdGuardHome\config\.env` with **Notepad**, fix the line
`ADGUARD_PASSWORD=` and save. Then restart the machine so the watchdog starts the
sentinel with the correct password.

### GoodbyeDPI does not install or the antivirus blocks it

It is optional. You can skip it: DNS and Tor will keep working. If the check marks
item 7 in red, that is expected.

### The Windows mobile hotspot no longer works

It is a known consequence of disabling `SharedAccess`. USB tethering does work. If
you need the mobile hotspot, run `DESINSTALAR.cmd` and re-enable the service with:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### I want to go back

1. Open `C:\fortaleza`.
2. Double-click **`DESINSTALAR.cmd`**.
3. Accept the administrator warning and confirm.

It undoes the tasks, the firewall rules, the DNS and the browser policies. It does
**not uninstall** AdGuard Home, Tor or GoodbyeDPI, and it keeps your data and logs.
If you want to delete those too, run from PowerShell **as administrator**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## Frequent questions

### Does this make all my browsing go through Tor?

No. Tor is used for DNS queries and for AdGuard to download its blocklists. Your
browser still connects directly to websites. To browse over Tor you need Tor
Browser, which is another program.

### Why does the first page take a little longer?

Every query that is not cached crosses three Tor hops (between 200 and 800 ms).
Afterwards, AdGuard's cache answers in 0 ms for frequent domains.

### Can I use my phone or smart TV with this protection?

Yes, but this guide configures only the machine where it is installed. For the
whole network you have to expose DNS on the local IP and change the router's DHCP;
that is an advanced step and is outside this guide.

### What is `config\.env` and why must I not share it?

It is the file where the panel password is stored and, if you configure it, the
Gemini key. Anyone who reads it can control your DNS. The installer removes the
generic permissions, but do not upload it to GitHub or paste it into a chat.

### Which AI mode gets installed?

On a new installation, the easy installer uses `AI_MODE=off`: the sentinel only
applies local rules and **sends no domain to the Internet**. If you already had a
`config\.env`, your mode is preserved. If you want AI analysis, edit
`C:\AdGuardHome\config\.env` and choose `aggregate` (only a salted hash leaves) or
`full` (the complete domain leaves, debugging only). Then restart the machine: the
watchdog starts the sentinel by itself when Windows boots.

### Can I update the repository without losing the configuration?

Yes. Download the new ZIP, unpack it into another folder and copy only the
repository files you want to update (`scripts`, `launchers`, `docs`). Do not copy
over `C:\AdGuardHome\AdGuardHome.yaml` or `C:\AdGuardHome\config\.env`: your data
and credentials are there. Then run `INSTALAR.cmd` again; it keeps what already
exists.

---

## Files the installer creates

| Path | What it is |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Hardened AdGuard Home configuration. |
| `C:\AdGuardHome\config\.env` | Panel credentials and sentinel mode. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Backup of your previous configuration. |
| `C:\AdGuardHome\watchdog.heartbeat` | Watchdog sign of life. |
| `C:\AdGuardHome\failsafe.log` | DNS safety-net log. |
| `C:\AdGuardHome\logs\` | Sentinel and decoy logs. |

Do not delete `config\.env` or `AdGuardHome.yaml` if you want to keep the
installation.

---

## Optional layer: Snort 2.9.x IDS on Windows 11

If you also want passive network intrusion detection (Nmap scans, SSH, RDP, DNS/DoT leaks, WPAD, mDNS/LLMNR) with Tor-routed `ntfy` alerts:

1. Install **Npcap** (with *Loopback Support*) and **Snort 2.9.x Win64** in `C:\Snort`.
2. Run as Administrator:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verify everything in one click via **`COMPROBAR_SNORT.cmd`**. To remove only Snort without touching AdGuard/Tor/GoodbyeDPI, run `revert_snort.ps1` (see [SNORT_WINDOWS_INTEGRATION.en.md](../SNORT_WINDOWS_INTEGRATION.en.md)).
