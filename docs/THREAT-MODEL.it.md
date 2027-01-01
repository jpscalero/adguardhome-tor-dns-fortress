# 🔐 Modello delle Minacce e Matrice STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Asset Critici Protetti

| Asset | Percorso | Protezione applicata | Impatto se compromesso |
| :--- | :--- | :--- | :--- |
| **Credenziali del pannello AdGuard** | `C:\AdGuardHome\config\.env` | Cifratura Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administrators` senza `Users`/AppContainer | Controllo completo del filtraggio e degli upstream DNS |
| **Token Bearer API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 bit CSPRNG, solo `127.0.0.1:18443`, confronto a tempo costante (`hmac.compare_digest`) | Accesso locale alla telemetria o iniezione di query false |
| **Sali HMAC (DNS Guard e XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256 bit effimeri/locali; nessun dominio in chiaro viene salvato in cache o negli incidenti | Inversione a dizionario degli hash dei domini |
| **Modelli ONNX e GGUF (XDR)** | `C:\FortressXDR\models\` | Manifest SHA-256 obbligatorio fail-closed (`xdr_integrity.py`) | Avvelenamento dei verdetti o esecuzione malevola |
| **Topic segreto `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL per ambiti (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Ricezione non autorizzata di metadati sugli avvisi IDS |
| **Querylog e stato dal vivo** | RAM (`AdGuardHome`), `data/` | `querylog` 1 h in RAM, `statistics` 24 h, ACL ristretta su `data/` e `logs/` | Profilazione delle abitudini di navigazione |
| **Identità di rete (IP pubblico)** | Esterno all'host | Tunnel Tor a 3 hop + `IsolateSOCKSAuth` + blocco DoT/DoQ/DoH diretto | Correlazione diretta dell'identità da parte dell'ISP o del risolutore |

---

## Profilo degli Avversari e Mitigazioni Reali

| Avversario | Capacità | Difese attive nella v3.0.0 |
| :--- | :--- | :--- |
| **ISP con DPI / Censura** | Ispezione DNS `:53`, blocco SNI/IP, dirottamento NXDOMAIN | DoH su Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI e bridge `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Risolutore DNS di terze parti** | Registrazione e profilazione delle query | Profilo `tor` senza IP dell'utente (rotazione circuiti); profilo `privacy` con **Unbound ricorsivo** senza terze parti |
| **Malware locale senza privilegi** | Lettura file, bypass DNS verso IP letterale, DGA, beaconing, iniezione RWX | ACL senza `Users`/`S-1-5-21-...`, blocco WFP `:53`/`:853`/IP DoH, AI DNS Sentinel (18 feature), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) e Snort (76 regole) |
| **Attaccante in LAN** | Scansione Nmap, forza bruta SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 disattivati, firewall in ingresso sulle porte interne e Snort IDS con 76 regole e notifiche via Tor |
| **Prompt Injection via domini/log** | Nomi DNS, `cmdline` o User-Agent manipolati per ingannare l'LLM 8B | Isolamento rigoroso `<<< >>>` in `xdr_llm_orchestrator.py`, schema JSON forzato, consenso con **Avvocato del Diavolo** e `DRY_RUN=1` predefinito |
| **Malware con privilegi Amministratore** | Modifica di script, arresto di servizi o regole | Ripristino `sc failure`, Watchdog + Guardiano + Analizzatore, manifest SHA-256 + Authenticode. **Non è invincibile** (vedi [LIMITS.it.md](LIMITS.it.md) e Roadmap v4.0–v5.0) |

---

## Matrice STRIDE / LINDDUN Riepilogativa

| Categoria | Minaccia concreta | Mitigazione implementata | Verifica |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Dirottamento DNS/WPAD/LLMNR in LAN o spoofing di risposte DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Alterazione di script `.ps1`, modelli ONNX/GGUF o `AdGuardHome.exe` | ACL senza `Users` né SID residui, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Cancellazione silenziosa dei log o arresto dei sensori | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, `alert.ids` ruotato | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Fuga di query DNS, `.onion`, segreti CLI o IP reale su `ntfy` | Failsafe fail-closed, DPAPI, file effimeri senza segreti CLI, `snort-notify.ps1` fail-closed via Tor, hash HMAC con sale | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Dirottamento porta 53 (`SharedAccess`), caduta circuiti Tor o perdita VRAM | `IcsDnsEnabled=0`, Watchdog v3.1 scaglionato, `doh-tor-bridge.js` cooldown limitato, pulizia orfani `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Scrittura su script eseguiti da attività `SYSTEM` o `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, rimozione ACE residui in `Grant-Acl` e `Set-FortressPathAcl`, `ControlPort` con `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Superficie d'Attacco Propria del Progetto

1. **Attività pianificate sotto `SYSTEM`:** richiedono integrità assoluta della cartella di installazione; mitigato con ACL protette senza ereditarietà, pulizia dei SID non privilegiati ed evoluzione verso `AllSigned` + account `NT SERVICE` (Issue `#29`).
2. **Porte loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** accessibili unicamente da `127.0.0.1` e bloccate nel firewall in ingresso; l'API XDR (`18443`) richiede token Bearer 256-bit e `ControlPort` (`9051`) richiede cookie.
3. **Dipendenza da binari esterni:** `descargar-componentes.ps1` fissa gli hash SHA-256 e valida Authenticode; `fortress-xdr` valida lo SHA-256 di ogni modello `.onnx` e `.gguf` prima dell'inferenza.

---

## Presupposti e Fuori Ambito

- **Presupposti:** il sistema non è compromesso a livello kernel/UEFI al momento dell'installazione, l'account amministratore è esclusivo del proprietario e l'orologio di sistema è affidabile per DNSSEC/TLS.
- **Fuori ambito nella v3.0.0:** anonimato rispetto a siti dove l'utente effettua accesso personale, avversario globale con correlazione end-to-end sull'intera rete Tor o malware con privilegi kernel (affrontato parzialmente nella Roadmap v4.0 WFP e v5.0 Hyper-V Whonix; vedi [LIMITS.it.md](LIMITS.it.md)).
