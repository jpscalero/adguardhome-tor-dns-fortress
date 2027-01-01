# 🔐 Model Zagrożeń i Macierz STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Chronione Zasoby Krytyczne

| Zasób | Lokalizacja | Zastosowana ochrona | Skutek kompromitacji |
| :--- | :--- | :--- | :--- |
| **Poświadczenia panelu AdGuard** | `C:\AdGuardHome\config\.env` | Szyfrowanie Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administrators` bez `Users`/AppContainer | Pełna kontrola nad filtrowaniem i serwerami upstream DNS |
| **Token Bearer API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 bitów CSPRNG, wyłącznie `127.0.0.1:18443`, porównanie w stałym czasie (`hmac.compare_digest`) | Lokalny dostęp do telemetrii lub wstrzykiwanie fałszywych zapytań |
| **Sole HMAC (DNS Guard i XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256 bitów efemerycznych/lokalnych; żadna domena jawnie nie trafia do pamięci podręcznej ani incydentów | Atak słownikowy na skróty nazw domen |
| **Modele ONNX i GGUF (XDR)** | `C:\FortressXDR\models\` | Obowiązkowy manifest SHA-256 w trybie fail-closed (`xdr_integrity.py`) | Zatruwanie werdyktów lub wykonanie złośliwego kodu |
| **Tajny temat `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL według zakresów (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Nieuprawniony odbiór metadanych z alertów IDS |
| **Querylog i stan na żywo** | RAM (`AdGuardHome`), `data/` | `querylog` 1 h w RAM, `statistics` 24 h, restrykcyjna ACL dla `data/` i `logs/` | Profilowanie nawyków przeglądania |
| **Tożsamość sieciowa (publiczne IP)** | Poza hostem | 3-skokowy tunel Tor + `IsolateSOCKSAuth` + blokada bezpośredniego DoT/DoQ/DoH | Bezpośrednia korelacja tożsamości przez ISP lub resolver |

---

## Profil Przeciwników i Rzeczywiste Mitygacje

| Przeciwnik | Zdolności | Aktywne mechanizmy obrony w v3.0.0 |
| :--- | :--- | :--- |
| **ISP z DPI / Cenzurą** | Inspekcja DNS `:53`, blokowanie SNI/IP, przejmowanie NXDOMAIN | DoH przez Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI oraz mosty `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Zewnętrzny resolver DNS** | Logowanie i profilowanie zapytań | Profil `tor` bez IP użytkownika (rotacja obwodów); profil `privacy` z **rekurencyjnym Unbound** bez podmiotów trzecich |
| **Lokalny malware bez uprawnień** | Odczyt plików, obejście DNS przez literalne IP, DGA, beaconing, wstrzykiwanie RWX | ACL bez `Users`/`S-1-5-21-...`, blokada WFP `:53`/`:853`/IP DoH, AI DNS Sentinel (18 cech), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) i Snort (76 reguł) |
| **Atakujący w sieci LAN** | Skanowanie Nmap, brute-force SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | Wyłączone LLMNR/NetBIOS/WPAD/SMBv1, zapora przychodząca na portach wewnętrznych oraz Snort IDS z 76 regułami i alertami przez Tor |
| **Prompt Injection przez domeny/logi** | Zmanipulowane nazwy DNS, `cmdline` lub User-Agent próbujące oszukać LLM 8B | Ścisła izolacja `<<< >>>` w `xdr_llm_orchestrator.py`, wymuszony schemat JSON, konsensus z **Adwokatem Diabła** oraz domyślny tryb `DRY_RUN=1` |
| **Malware z uprawnieniami Administratora** | Modyfikacja skryptów, zatrzymywanie usług lub reguł | Odzyskiwanie `sc failure`, Watchdog + Strażnik + Analizator, manifest SHA-256 + Authenticode. **Nie daje 100% odporności** (zobacz [LIMITS.pl.md](LIMITS.pl.md) oraz Roadmap v4.0–v5.0) |

---

## Skrócona Macierz STRIDE / LINDDUN

| Kategoria | Konkretne zagrożenie | Wdrożona mitygacja | Weryfikacja |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Przejęcie DNS/WPAD/LLMNR w sieci LAN lub podszywanie się pod odpowiedzi DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Modyfikacja skryptów `.ps1`, modeli ONNX/GGUF lub `AdGuardHome.exe` | ACL bez `Users` i rezydualnych SID, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Ciche czyszczenie dzienników lub wyłączanie sensorów | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, rotowany `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Wyciek zapytań DNS, `.onion`, sekretów CLI lub prawdziwego IP w `ntfy` | Failsafe fail-closed, DPAPI, pliki efemeryczne bez sekretów w CLI, `snort-notify.ps1` fail-closed przez Tor, skróty HMAC z solą | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Przejęcie portu 53 (`SharedAccess`), awaria obwodów Tor lub wyciek VRAM | `IcsDnsEnabled=0`, stopniowany Watchdog v3.1, ograniczony cooldown w `doh-tor-bridge.js`, czyszczenie osieroconych `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Zapis do skryptów uruchamianych przez zadania `SYSTEM` lub `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, czyszczenie rezydualnych ACE w `Grant-Acl` i `Set-FortressPathAcl`, `ControlPort` z `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Własna Powierzchnia Ataku Projektu

1. **Zaplanowane zadania działające jako `SYSTEM`:** wymagają pełnej integralności katalogu instalacyjnego; mitygowane chronionymi ACL bez dziedziczenia, usuwaniem nieuprzywilejowanych SID oraz ewolucją w kierunku `AllSigned` + kont `NT SERVICE` (Issue `#29`).
2. **Porty loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** dostępne wyłącznie z `127.0.0.1` i zablokowane w zaporze przychodzącej; API XDR (`18443`) wymaga 256-bitowego tokenu Bearer, a `ControlPort` (`9051`) wymaga pliku cookie.
3. **Zależność od zewnętrznych binariów:** `descargar-componentes.ps1` przypina skróty SHA-256 i waliduje podpis Authenticode; `fortress-xdr` weryfikuje SHA-256 każdego modelu `.onnx` i `.gguf` przed inferencją.

---

## Założenia i Poza Zakresem

- **Założenia:** komputer nie jest skompromitowany na poziomie jądra/UEFI w chwili instalacji, konto administratora należy wyłącznie do właściciela, a zegar systemowy jest wiarygodny dla DNSSEC/TLS.
- **Poza zakresem w v3.0.0:** anonimowość wobec serwisów, w których użytkownik loguje się na własne konto, globalny przeciwnik korelujący ruch end-to-end w całej sieci Tor oraz malware z uprawnieniami jądra (częściowo adresowane w Roadmap v4.0 WFP i v5.0 Hyper-V Whonix; zobacz [LIMITS.pl.md](LIMITS.pl.md)).
