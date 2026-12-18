# O que esta fortaleza NÃO protege

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Documento de honestidade técnica. Se algo aqui o surpreender, o README vendeu
mais do que o software pode dar. Cada limite inclui a mitigação disponível hoje
no repositório.

## 1. O destino final continua a vê-lo

O Tor esconde a sua IP do resolutor e dos nós intermédios, mas **o site a que se
liga identifica-o da mesma forma**: sessão iniciada, cookies, impressão digital
do navegador, fuso horário, idioma. Se entrar no seu correio com Tor, o correio
sabe quem é.

- Mitigação: `scripts/harden-browser-privacy.ps1` ativa
  `privacy.resistFingerprinting` no Firefox (impressão uniforme, fuso UTC e
  idioma en-US), isola cookies e desativa WebRTC; Chrome/Edge bloqueiam cookies
  de terceiros. Mesmo assim, **uma sessão iniciada identifica-o**: use um perfil
  sem contas para navegar e outro para o correio.

## 2. O resolutor DoH vê as suas consultas (e `privacy` expõe-as ao ISP)

O perfil predefinido `tor` envia o DNS para a **Quad9 (`9.9.9.9`/`149.112.112.112`)**
com **Cloudflare (`1.1.1.1`/`1.0.0.1`)** de reserva, por DoH através da ponte
local e do Tor (*EDNS0 Padding* RFC 8467 em blocos de 128 bytes, sem cabeçalho
`User-Agent` único e rotação `IsolateSOCKSAuth`; configurável só para a Quad9 via
`DOH_UPSTREAMS` ou `--upstream`). A Quad9/Cloudflare não veem a sua IP real nem
ligam facilmente sessões longas, mas veem os domínios consultados nesse circuito.
A ponte não resolve nomes fora do Tor nem usa recurso direto: se cair, o DNS
falha fechado.

- Mitigação contra terceiros DoH: perfil `privacy` com **Unbound recursivo
  próprio** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), que
  resolve desde a raiz com DNSSEC local e não delega em nenhum fornecedor DoH.
  Também `.onion` por `DNSPort` (sem terceiros).
- **Compromisso real do perfil `privacy`**: o Unbound faz as consultas à raiz, aos
  TLD e aos autoritativos diretamente por **`53/UDP` em claro (sem Tor)**, por
  isso **o seu ISP e a rede intermédia podem ver os nomes consultados** (atenuado
  em parte por `qname-minimisation`). Se a sua prioridade é esconder as consultas
  do ISP, use o perfil **`tor`**; se a prioridade é evitar resolutores DoH
  concentrados, use **`privacy`**. A mudança é reversível.

## 3. O sentinela AI envia domínios à Google (modo `full`)

`ai_dns_guard.js` consulta a API Gemini para confirmar se um domínio é malicioso.
No modo `full` **o domínio suspeito sai do computador**. É o maior compromisso do
desenho, por isso existe `AI_MODE`:

| Modo | O que é enviado | Quando usar |
|---|---|---|
| `off` | Nada | Privacidade máxima; só heurísticas locais |
| `aggregate` (predefinido) | Hash com sal do apex, entropia e estatísticas de beacon | Uso diário |
| `local` | Nada; decide um modelo local em `127.0.0.1:11434` (Ollama) | Quem tiver GPU/RAM |
| `full` | Domínio completo | Depuração ou deteção máxima |

- Consequência prática: em `aggregate` o modelo não vê o domínio, por isso a taxa
  de acerto baixa. Compensa-se com regras locais. Com `AI_USE_TOR=1` (ativo por
  predefinição), os pedidos à Gemini saem pelo Tor SOCKS5 (`9050`) em modo
  *fail-closed* para não expor a sua IP real à Google, e os segredos em
  `config/.env` podem ser cifrados em repouso com
  `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. O DNSSEC depende do upstream

`enable_dnssec: true` faz o AdGuard Home marcar como falhadas as respostas sem
validação válida, mas **a validação é feita pelo resolutor de cima**. No perfil
`tor` validam a Quad9/Cloudflare; a ponte só reenvia o bit DO e as respostas sem
as tocar. No perfil `privacy`, o Unbound valida DNSSEC localmente desde a raiz.
Verificação incluída: `dnssec-failed.org` tem de ser rejeitado.

## 5. Fugas que a fortaleza não controla

- **DoH próprio do navegador**: Chrome, Edge e Firefox podem ativar o seu DoH e
  contornar o AdGuard. Mitigação em `scripts/harden-browser-doh.ps1`.
- **Aplicações com DNS embutido**: alguns clientes (jogos, VPN comerciais, certo
  software de segurança) resolvem por conta própria. As regras de firewall
  bloqueiam `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e a
  porta `443` TCP/UDP direta para resolutores DoH públicos conhecidos (`1.1.1.1`,
  `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.), mas não cobrem serviços DoH
  desconhecidos atrás de um proxy ou domínio arbitrário em `443`.
- **IPv6**: com `aaaa_disabled: true` evitam-se fugas por AAAA, ao custo de
  quebrar serviços só IPv6. Se a pilha IPv6 estiver ativa, o DNS IPv6 fica em
  `::1` nas interfaces não-loopback com IP; com `DisabledComponents=255` só se
  configura IPv4 e não há endereços IPv6 que possam escapar. Documentado em
  `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latência e anonimato chocam

Cada consulta fria atravessa três saltos do Tor antes de chegar ao DoH. Medido em
computador real: 200-500 ms a frio, 2-3 ms em cache, `google 204` em 0,2-0,5 s. Se
alguém prometer "DNS instantâneo e anónimo", está a mentir numa das duas coisas.

## 7. Não há proteção contra um anfitrião comprometido

Se houver malware com privilégios de administrador, **pode** desativar o
watchdog, as regras de firewall e o serviço: um administrador tem a última
palavra. Esta fortaleza protege a **camada DNS**, não substitui um EDR.

- Mitigação implementada (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): ACL só de leitura, recuperação automática de serviços,
  watchdog com repetição a cada 5 minutos, guardião a cada 10 minutos, regras
  de entrada e manifesto SHA256 com restauro. Aumenta o custo e fecha as vias
  triviais; não trava um atacante com controlo total do kernel.
- `scripts/harden-network-protocols.ps1` desativa LLMNR, NetBIOS sobre TCP/IP,
  WPAD e SMBv1: fecha o envenenamento de nomes e o relay NTLM na LAN. Não protege
  se o router estiver comprometido.
- **Inspeção passiva com Snort IDS (`scripts/setup-snort.ps1`)**: deteta scans,
  acessos SSH/RDP, fugas DNS/DoT e tráfego mDNS/LLMNR/WPAD no adaptador físico,
  mas **opera em modo IDS passivo (alerta, não bloqueia inline)**; em Wi-Fi sem
  *Monitor Mode*, o firmware 802.11 descarta tráfego unicast entre outros
  computadores da LAN, e o tráfego `127.0.0.1` passa por `\Device\NPF_Loopback`.
- O que o núcleo traz: o sentinela deteta DGA e beaconing, e o failsafe evita que
  uma falha o deixe sem rede.

## 8. Efeitos secundários conhecidos

- `SharedAccess` desativado (necessário para libertar a porta 53) **quebra o ponto
  de acesso móvel do Windows**. O tethering USB continua a funcionar.
- Portais cativos (hotéis, aeroportos, campus universitários) e VPNs
  incompatíveis com o bloqueio `:53` / *Kill-Switch* podem cortar a rede até
  pausar a fortaleza temporariamente (tarefas supervisoras +
  `scripts/failsafe-dns.ps1 -Restore`); veja o procedimento passo a passo em
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.pt.md#usando-the-fortress-em-universidades-locais-de-trabalho-e-com-vpn).
- Com `safe_search` ativo, as pesquisas saem filtradas por desenho.

## 9. Âmbito legal

Este software evita censura e protege a privacidade do DNS. O uso que dele se faz
é responsabilidade de quem o instala, e em alguns países a evasão de controlos de
rede é regulada. Não se oferece nenhuma garantia: ver `LICENSE`.
