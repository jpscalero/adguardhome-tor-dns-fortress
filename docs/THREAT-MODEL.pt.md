# 🔐 Modelo de Ameaças e Matriz STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Ativos Críticos Protegidos

| Ativo | Localização | Proteção aplicada | Impacto se comprometido |
| :--- | :--- | :--- | :--- |
| **Credenciais do painel AdGuard** | `C:\AdGuardHome\config\.env` | Criptografia Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administradores` sem `Users`/AppContainer | Controle total da filtragem e dos upstreams DNS |
| **Token Bearer API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 bits CSPRNG, apenas `127.0.0.1:18443`, comparação em tempo constante (`hmac.compare_digest`) | Acesso local à telemetria ou injeção de consultas falsas |
| **Sais HMAC (DNS Guard e XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256 bits efêmeros/locais; nenhum domínio em texto claro é persistido em cache/incidentes | Reversão por dicionário de hashes de domínios |
| **Modelos ONNX e GGUF (XDR)** | `C:\FortressXDR\models\` | Manifesto SHA-256 obrigatório fail-closed (`xdr_integrity.py`) | Envenenamento de veredictos ou execução maliciosa |
| **Tópico secreto `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL por escopos (`SYSTEM`, `Administradores`, `S-1-5-19:R`) | Recebimento não autorizado de metadados de alertas IDS |
| **Querylog e estado ao vivo** | RAM (`AdGuardHome`), `data/` | `querylog` 1 h em RAM, `statistics` 24 h, ACL restrita em `data/` e `logs/` | Perfilamento de hábitos de navegação |
| **Identidade de rede (IP público)** | Fora do host | Túnel Tor de 3 saltos + `IsolateSOCKSAuth` + bloqueio de DoT/DoQ/DoH direto | Correlação direta de identidade pelo ISP ou resolvedor |

---

## Perfil de Adversários e Mitigações Reais

| Adversário | Capacidades | Defesas ativas na v3.0.0 |
| :--- | :--- | :--- |
| **ISP com DPI / Censura** | Inspeção DNS `:53`, bloqueio de SNI/IP, sequestro de NXDOMAIN | DoH sobre Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI e pontes `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Resolvedor DNS de terceiros** | Registro e perfilamento de consultas | Perfil `tor` sem IP do usuário (rotação de circuitos); perfil `privacy` com **Unbound recursivo** sem terceiros |
| **Malware local sem privilégios** | Leitura de arquivos, bypass DNS por IP literal, DGA, beaconing, injeção RWX | ACLs sem `Users`/`S-1-5-21-...`, bloqueio WFP `:53`/`:853`/IPs DoH, AI DNS Sentinel (18 features), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) e Snort (76 regras) |
| **Atacante na LAN** | Varredura Nmap, força bruta SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 desativados, firewall de entrada em portas internas e Snort IDS com 76 regras alertando via Tor |
| **Prompt Injection via domínios/logs** | Nomes DNS, `cmdline` ou User-Agents manipulados buscando enganar o LLM 8B | Isolamento estrito `<<< >>>` em `xdr_llm_orchestrator.py`, esquema JSON forçado, consenso com **Advogado do Diabo** e `DRY_RUN=1` por padrão |
| **Malware com privilégios Administrador** | Modificação de scripts, parada de serviços ou regras | Recuperação `sc failure`, Watchdog + Guardião + Analisador, manifesto SHA-256 + Authenticode. **Não é invencível** (veja [LIMITS.pt.md](LIMITS.pt.md) e Roadmap v4.0–v5.0) |

---

## Matriz STRIDE / LINDDUN Resumida

| Categoria | Ameaça concreta | Mitigação implementada | Verificação |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Sequestro DNS/WPAD/LLMNR na LAN ou spoofing de resposta DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Alteração de scripts `.ps1`, modelos ONNX/GGUF ou `AdGuardHome.exe` | ACLs sem `Users` nem SIDs residuais, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Remoção silenciosa de logs ou interrupção de sensores | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, `alert.ids` rotacionado | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Vazamento de consultas DNS, `.onion`, segredos na CLI ou IP real no `ntfy` | Failsafe fail-closed, DPAPI, arquivos efêmeros sem segredos na CLI, `snort-notify.ps1` fail-closed via Tor, hashes HMAC com sal | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Sequestro da porta 53 (`SharedAccess`), queda de circuitos Tor ou vazamento de VRAM | `IcsDnsEnabled=0`, Watchdog v3.1 escalonado, `doh-tor-bridge.js` com cooldown limitado, limpeza de órfãos `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Escrita em scripts executados por tarefas `SYSTEM` ou `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, purga de ACEs residuais em `Grant-Acl` e `Set-FortressPathAcl`, `ControlPort` com `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Superfície de Ataque Própria do Projeto

1. **Tarefas agendadas sob `SYSTEM`:** exigem integridade absoluta da pasta de instalação; mitigado com ACLs protegidas sem herança, remoção de SIDs não privilegiados e evolução rumo a `AllSigned` + contas `NT SERVICE` (Issue `#29`).
2. **Portas loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** acessíveis apenas a partir de `127.0.0.1` e fechadas no firewall de entrada; a API XDR (`18443`) exige token Bearer 256-bit e a `ControlPort` (`9051`) exige cookie.
3. **Dependência de binários externos:** `descargar-componentes.ps1` fixa hashes SHA-256 e valida Authenticode; o `fortress-xdr` valida o SHA-256 de cada modelo `.onnx` e `.gguf` antes de executar inferência.

---

## Premissas e Fora de Escopo

- **Premissas:** o equipamento não está comprometido em kernel/UEFI no momento da instalação, a conta administradora é exclusiva do proprietário e o relógio do sistema é confiável para DNSSEC/TLS.
- **Fora de escopo na v3.0.0:** anonimato perante sites em que o usuário realiza login pessoal, adversário global com correlação ponta a ponta sobre toda a rede Tor ou malware com privilégios de kernel (tratado parcialmente no Roadmap v4.0 WFP e v5.0 Hyper-V Whonix; veja [LIMITS.pt.md](LIMITS.pt.md)).
