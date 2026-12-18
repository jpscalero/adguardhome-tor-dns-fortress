# Isso não protege esta fortaleza.

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Um documento de honestidade técnica. Se alguma coisa te surpreender, o Readme apanhou-te.
vendido mais do que o software pode dar. Cada limite inclui a atenuação
disponível hoje no repositório.

## 1. O destino final continua a ver-te.

Tor esconde seu IP do resoler e do meio, mas * *
Que você se conecta identifica você como * *: login, cookies, impressão digital
navegador, fuso horário, idioma. Se você entrar em seu e-mail com Tor, o e-mail sabe
Quem tu és.

- Mitigação: `scripts/harden-browser-privacy.ps1` activado
`privacy.resistFingerprinting` no Firefox (impressão digital uniforme, fuso horário)
UTC e linguagem em -US), isola cookies e desativa WebRTC. Bloco Chrome / Edge
Cookies de terceiros. Ainda assim, **uma sessão inicial identifica você**: Utilização
sem contas para navegação e um perfil diferente para e-mail.

## 2. O solucionador DoH vê suas perguntas (e `privacy` as expõe à IAPA)

O perfil padrão do `tor` envia DNS para **Quad9 (`9.9.9.9` / `149.112.112.112`)**
com encosto **Cloudflare (`1.1.1.1` / `1.0.0.1`)** por DoH através da ponte local
e Tor (com *EDNS0 pavimentação* RFC 8467 em 128 blocos de bytes sem cabeçalho)
`User-Agent` único e rotação `IsolateSOCKSAuth` configurável apenas para Quad9 por
`DOH_UPSTREAMS` ou `--upstream`). Quad9 / Cloudfrare não vê seu IP ou link real
sessões longas fáceis, mas eles observam os domínios consultados
circuito. A ponte não resolve nomes fora de Tor e não usa retrocesso direto: Sim.
Ele caiu, o DNS está fechado.

- mitigação de terceiros DoH: Perfil `privacy` com * * Unbound recursivo
seu próprio * * (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), que
A partir da raiz com DNSSEC local e não delegar em nenhum fornecedor DoH.
Também `.onion` por `DNSPort` (sem terceiros).
- **Compromisso de perfil actual `privacy`**: Unbound realiza consultas com
raiz, TLD e autoritário diretamente por **`53/UDP` em claro (sem Tor)**,
para que **a sua rede IAPA e intermediária possam observar os nomes consultados**
(parcialmente atenuado por `qname-minimisation`) Se sua prioridade é esconder
Consultar a sua IAPA, utilizar o perfil **`tor`**. se a sua prioridade é evitar
Soluções concentradas de DoH, use **`privacy`**. A mudança é reversível.

## 3. O sentinela IA envia domínios para o Google (modo `full`)

`ai_dns_guard.js` Verifique a API da Gemini para confirmar se um domínio é
Isso é mau. No modo `full` **o domínio suspeito deixa o equipamento**. É ele.
maior compromisso de design e é por isso que `AI_MODE` existe:

| Modo | O que foi enviado | Quando utilizar |
|---|---|---|
| `off` | Nada. | Heurísticas locais máximas de privacidade |
| `aggregate` (por omissão) | Hash com sal de ápice, entropia e estatísticas de farol | Uso diário |
| `local` | Nada. decide um modelo local no `127.0.0.1:11434` (Olama) | Quem tem GPU / RAM |
| `full` | Domínio completo | Depuração ou detecção máxima |

- Conduta prática: no modelo `aggregate` também não consegue ver o domínio
Que a taxa de sucesso vai para baixo. É compensado pelas regras locais. com `AI_USE_TOR=1`
Os pedidos da Gemini provêm de Tor SOCKS5 (`9050`)
em *Modo* fechado para evitar expor o seu IP real para o Google e os segredos em
`config/.env` pode ser codificado em repouso com `scripts/protect-env-secrets.ps1`
(Windows DPAPI).

## 4. DNSSEC depende do montante

`enable_dnssec: true` faz AdGuard Home marcar como respostas erradas
sem validação válida, mas a validação **é feita por** resoler superior. In
O perfil `tor` valida Quad9 / CloudFlare; a ponte só envia o bit DO e
respostas sem tocá-las. No perfil `privacy`, Unbound válido DNSSEC
local da raiz. Ensaio incluindo: `dnssec-failed.org` deve ser
rejeitada.

## 5. Fombas que o forte não controla

- **DoH próprio navegador**: Chrome, Edge e Firefox podem ativar seus próprios
DoH e saltar o AdGuard. Mitigação na `scripts/harden-browser-doh.ps1`.
- **** aplicações DNS incorporadas: alguns clientes (jogos, VPN comercial,
alguns softwares de segurança) resolver independentemente. Regras de firewall
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e
`443` TCP / UDP porta diretamente para o público conhecido DoH resolução
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.), mas não abrange
Serviços DoH desconhecidos após um proxy ou domínio arbitrário no `443`.
- **IPv6**: com `aaaa_disabled: true` são evitados vazamentos pela AAAA às custas de
quebrando serviços IPv6. Se a pilha IPv6 estiver ativada, o DNS IPv6 será
Coloca-se no `::1` em interfaces sem loopback com IP; com
`DisabledComponents=255` só define IPv4 e não existem endereços IPv6 que
pode ser vazado. Documentado na `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Luta de latência e anonimato

Cada consulta fria cruza três saltos de Tor antes de alcançar DoH. Medição em
Equipamento efectivo: 200-500 m de frio, 2-3 m de cache, `google 204` a 0.2-0,5 g. Sim.
Alguém promete "DNS instantâneo e anónimo", estão a mentir a um deles.

## 7. Nenhuma proteção contra um host comprometido

Se houver malware com privilégios de administrador, **pode** desligar o
cão de guarda, regras de firewall e serviço: um administrador tem o último
Palavra. Essa fortaleza protege a capa **DNS**, não substitui um EDR.

- Mitigação implementada (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`: ACL não lido, recuperação automática de
serviços, cão de observação com repetição a cada 5 minutos, guarda a cada 10 minutos,
Regras recebidas e manifesto SHA256 com restauração. Empréstimo para cima e fechar
vias triviais; Ele não para um atacante com controle completo do kernel.
- `scripts/harden-network-protocols.ps1` desactiva LLMNR, NetBIOS sobre TCP / IP,
WPAD e SMBv1: Envenenamento de nome próximo e retransmissão NTLM para a LAN.
Não protege se o router estiver comprometido.
- Monitorização passiva **com Snort ids (`scripts/setup-snort.ps1`)**: detecta
scans, acessos SSH / RDP, DNS / DoT e tráfego mDNS / LLMNR / WPAD em
Um adaptador físico mas **opera em modo IDS passivo (alertar, não bloquear em linha)**
em Wi-Fi sem *Monitor Mode*, firmware 802.11 descartar o tráfego unicast entre
Outros equipamentos LAN e tráfego O `127.0.0.1` circula através do `\Device\NPF_Loopback`.
- O que o núcleo traz: O sentinela detecta DGA e sinalização, e Failsafe
Evite uma queda de quebrar sua rede.

## 8. Efeitos secundários conhecidos

- `SharedAccess` desativado (necessário para a porta livre 53) * * porto de quebra
Ponto de acesso móvel Windows * *. A ponta USB continua a funcionar.
- Portais cativos (hotéis, aeroportos, campus universitário) e VPNs
incompatível com o bloqueio `:53` / *Kill-Switch* pode cortar a rede até
Pausa temporária da fortaleza (tarefas de monitoramento + `scripts/failsafe-dns.ps1 -Restore`)
Verifique o procedimento passo a passo em [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.pt.md#uso-em-universidades-locais-de-trabalho-e-com-vpn).
- Com o `safe_search` ativado, as pesquisas são vazadas pelo design.

## 9. Âmbito jurídico

Esse software previne a censura e protege a privacidade do DNS. Utilização de
e em alguns países a fuga de
Os controlos de rede são regulamentados. Nenhuma garantia oferecida: Ver `LICENSE`.
