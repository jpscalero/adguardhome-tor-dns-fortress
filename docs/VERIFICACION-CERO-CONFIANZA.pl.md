# Weryfikacja Zero-Trust: dowód, że wszystko działa naprawdę

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Aby mieć 100% pewności, że **Twierdza (The Fortress)** wymusza ochronę na rzeczywistym ruchu sieciowym zamiast wyświetlać zielone znaczniki lub zwracać nieaktualne odpowiedzi z pamięci podręcznej, połącz zestawy testów z repozytorium z poniższymi **8 niezależnymi, empirycznymi i destrukcyjnymi testami** uruchomionymi z **okna PowerShell z podniesionymi uprawnieniami (Administrator)**.

---

## 0. Zautomatyzowana baza + test odzyskiwania po awarii na żywo

Najpierw uruchom oba wbudowane zestawy weryfikacyjne, przekazując `-TestRecovery` do `verify_snort.ps1`, aby celowo zatrzymać usługę `SnortIDS` i zmierzyć czas, po jakim Watchdog ją przywróci:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Następnie uruchom poniższe **8 niezależnych testów**, aby zweryfikować fizyczne wymuszanie reguł bez polegania wyłącznie na wewnętrznych asercjach.

---

## 1. Negatywny dowód zapory: próba wycieku DNS (musi zakończyć się niepowodzeniem)

Jeśli reguły Windows Filtering Platform (WFP) są rzeczywiście aktywne, każda bezpośrednia próba ruchu wychodzącego DNS, DoT lub publicznego DoH **musi zakończyć się niepowodzeniem**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **Co to udowadnia:** potwierdza, że reguły `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` oraz `AdGuard_Block_Outbound_DOH_IPs_TCP` są aktywnie egzekwowane na poziomie jądra. Jeśli `8.8.8.8` zwróci rekord A, ścieżka wycieku jest otwarta.

---

## 2. Wyłączna własność portu 53 i zero bezpośrednich połączeń zewnętrznych z AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **Co to udowadnia:** wyklucza przejęcie IPv4 `:53` przez `SharedAccess` (`svchost.exe`) i dowodzi, że `AdGuardHome.exe` wysyła zapytania wyłącznie przez pętlę zwrotną (`127.0.0.1:5336` lub `5350`), nigdy bezpośrednio do adresów IP stron trzecich.

---

## 3. Ślepy dowód wyjścia Tor, rozwiązywanie `.onion` na żywo i zewnętrzna wyrocznia wycieku DNS

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Otwórz również **`https://dnsleaktest.com`** (*Extended test*) lub **`https://ipleak.net`** w przeglądarce:
* **Co to udowadnia:** `check.torproject.org` musi zwrócić `"IsTor":true` z adresem IP węzła wyjściowego innym niż adres IP Twojego dostawcy internetu; zapytanie `.onion` musi zwrócić syntetyczny adres IP `10.192.x.x` (`AutomapHostsOnResolve`); a zewnętrzne witryny do wykrywania wycieków nie mogą nigdy pokazywać serwera DNS Twojego dostawcy internetu ani domowego adresu IP.

---

## 4. Omijanie pamięci podręcznej, błąd walidacji DNSSEC na żywo i aktywne blokowanie regułami

Ponieważ optymistyczna pamięć podręczna RAM odpowiada na powtarzające się domeny w `0 ms`, wykonaj test za pomocą zapytań, których nie można podrobić z pamięci podręcznej:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Otwórz `http://127.0.0.1:3000` -> **Query log**: zweryfikuj, że losowa subdomena została właśnie rozwiązana przez `127.0.0.1:5336`, a `use-application-dns.net` zostało zablokowane. Jeśli `dnssec-failed.org` zwróci adres IP, walidacja DNSSEC nie jest wymuszana.

---

## 5. Weryfikacja, czy przeglądarki nie mogą ominąć DNS systemu Windows przez wbudowane DoH

* W **Chrome / Edge / Brave**: otwórz `chrome://policy`, `edge://policy` lub `brave://policy` i potwierdź, że `DnsOverHttpsMode` ma wartość **`off`**.
* W **Firefox**: otwórz `about:config` i zweryfikuj, że `network.trr.mode` ma wartość `0` lub `5`.

---

## 6. Aktywne procesy w tle, równoległe sterowniki jądra (`Npcap` + `WinDivert`) i aktywne dzienniki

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

* **Co to udowadnia:** zarówno `npcap`, jak i `WinDivert` muszą pokazywać stan `Running`; `decoy.log` musi rejestrować świeżą aktywność co `20–55 s`, a wiek `watchdog.heartbeat` musi pozostawać `< 120 s`.

---

## 7. Przechwytywanie pakietów Snort IDS na żywo, przyrost bajtów `alert.ids` i test powiadomień push DPAPI/Tor

Nie polegaj wyłącznie na tym, że `SnortIDS` pokazuje stan `Running`: wygeneruj świeży rzeczywisty ruch sieciowy i potwierdź dokładny przyrost bajtów oraz zaszyfrowane dostarczenie powiadomienia push:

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

* **Co to udowadnia:** plik `alert.ids` natychmiast rośnie na dysku z bieżącymi znacznikami czasu, `notify.env` przechowuje szyfrogram z prefiksem `DPAPI:` (`LocalMachine`), a Twój telefon otrzymuje testowy alert wysłany przez Tor SOCKS5.

---

## 8. Destrukcyjny test samonaprawy i kryptograficznej integralności SHA-256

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

* W ciągu **30–40 sekund** plik `watchdog.log` musi zarejestrować awarię i automatycznie ponownie uruchomić `SnortIDS` (`Ctrl+C` kończy `-Wait`). Możesz przeprowadzić ten sam destrukcyjny test na `Stop-Service tor -Force` i obserwować, jak `watchdog.ps1` przywraca usługę po dwóch nieudanych sondach na porcie `9050`.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
