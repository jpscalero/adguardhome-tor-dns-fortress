# Modelo de ameaças

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Ativos a proteger

| Ativo | Onde vive | Impacto se vazar |
|---|---|---|
| Palavra-passe do painel do AdGuard | `config/.env` | Controlo total do DNS da rede |
| Chave da API do Gemini | `config/.env` | Gastos e consultas em seu nome |
| Sal dos hashes de domínio | `data/ai_salt.txt` | Reversão por dicionário dos hashes enviados |
| Histórico de consultas | `data/`, `logs/` | Perfil de navegação completo |
| IP público | Fora do equipamento | Correlação de identidade |

## Adversários

| Adversário | Capacidade | O que a fortaleza faz |
|---|---|---|
| ISP com DPI | Vê metadados, pode bloquear por SNI/DNS | DoH sobre Tor + GoodbyeDPI |
| Resolver de terceiros | Vê consultas se for usado em claro | Perfil `tor`: Quad9 DoH pela ponte local e SOCKS5 (sem ligação direta); perfil `privacy`: Unbound recursivo próprio |
| Malware local sem privilégios | Lê ficheiros do utilizador, lança processos | ACL do `.env`, regras de firewall, sentinela |
| Malware local com administrador | Tudo | ACL, recuperação de serviços, watchdog com repetição, guardião, integridade SHA256 e firewall de entrada. **Não é invencível**: ver `LIMITS.md` |
| Site visitado | Vê sessão, cookies, fingerprint | Fingerprint uniforme (RFP), cookies isolados e WebRTC desligado; uma sessão iniciada continua a identificar |
| Aplicação empacotada do sistema | Lê ficheiros com ACL herdada | O SID `S-1-15-3-...` é removido do `.env` |
| Reconhecimento ou fugas na LAN | Varrimento Nmap, SSH/RDP, WPAD, mDNS/LLMNR ou fuga `:53`/`:853` | Endurecimento LLMNR/NBT-NS/WPAD + deteção passiva Snort IDS (`config/local.rules`) com aviso limitado via Tor |
| Observador de rede do edifício | Padrões de tráfego | Padding do Tor; latência não ocultável |

## Superfície de ataque do próprio projeto

1. **Tarefas agendadas com SYSTEM**: executam PowerShell a partir de um caminho fixo. Se
   um utilizador sem privilégios puder escrever em `C:\AdGuardHome`, pode escalar.
   Mitigação: instalar num caminho com ACL de administradores.
2. **Lançadores `.vbs`/`.cmd`**: resolvem caminhos relativos; um `.cmd` colocado
   junto ao lançador seria executado. Mitigação: prioridade a caminhos absolutos e
   verificação de existência antes de executar.
3. **API local do AdGuard Home**: escuta em `127.0.0.1` com Basic Auth. Qualquer
   processo local que leia o `.env` controla o DNS. Mitigação: ACL restrita.
4. **Sentinela**: é o único componente que fala com a Internet fora do Tor.
   Mitigação: `AI_MODE=aggregate` por predefinição, `off` para zero saídas e `local`
   para Ollama.
5. **`icacls /restore`**: se a cópia de segurança da ACL for manipulada, o acesso pode ser ampliado.
   Mitigação: a cópia vive em `C:\AdGuardHome\config` com a mesma
   proteção de pasta.

## Pressupostos

- O equipamento não está comprometido com privilégios de administrador.
- O utilizador instala a partir de uma conta de administrador e não partilha essa conta.
- Os binários do AdGuard Home e do Tor vêm das suas fontes oficiais.
- O relógio do sistema está correto (DNSSEC e TLS dependem dele).

## Fora do âmbito

- Anonimato perante o site visitado.
- Proteção contra um adversário global que correlaciona tráfego nas extremidades da
  rede Tor (ataque de ponta a ponta).
- Censura que bloqueie simultaneamente Tor, DoH e GoodbyeDPI: nesse cenário é necessário
  usar bridges (`config/torrc.template`).
