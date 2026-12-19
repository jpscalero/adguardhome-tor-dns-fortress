# Política de segurança

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versões suportadas

| Versão | Suporte |
|---|---|
| 2.2.x | Sim (`Latest`) |
| 2.0.x - 2.1.x | Apenas correções críticas |
| 1.x | Não |

## Como reportar uma vulnerabilidade

Não abra um pedido público com detalhes exploráveis. Use o aviso privado (`Security > Report a vulnerability`) e inclua passos de reprodução, impacto e versão afetada. Respondemos em cerca de 72 horas úteis.

Se encontrar uma fuga de DNS, um contorno de ACL ou execução de código, não o publique antes de existir uma correção. Aplique estas mitigações imediatas:

1. Desative o encaminhamento de portas do router para este computador.
2. Verifique que `config/.env` só é legível por administradores e SYSTEM.
3. Execute `COMPROBAR.cmd` e guarde `logs/` antes de alterar a configuração.

## Princípios de conceção

- **Fail-closed por defeito**: se o Tor não estiver disponível, o perfil `tor` não usa DNS público; `fallback_dns: []` e a resolução sai por `127.0.0.1:9050` (SOCKS5) através da ponte DoH local. Com `privacy`, o Unbound resolve de forma recursiva com `qname-minimisation`.
- **Privilégio mínimo**: os serviços correm com contas dedicadas, as tarefas SYSTEM só lançam scripts com ACL de administrador e o painel escuta em `127.0.0.1`.
- **Segredos fora do Git**: `config/.env` guarda credenciais e chaves; nunca é versionado. Rode `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` e `GEMINI_API_KEY` em caso de suspeita de exposição.

## Âmbito e limitações

Este projeto reduz a vigilância passiva e o desvio de DNS, mas não é anonimato absoluto. Fora do âmbito:

- Um atacante com administrador local ou acesso físico ao computador.
- Credenciais divulgadas pelo utilizador (por exemplo, colar `ADGUARD_PASSWORD`, `GEMINI_API_KEY` ou `TOR_CONTROL_PASSWORD` numa conversa).
- Sites que correlacionam a sessão iniciada com a sua identidade.
- Aplicações empacotadas que mantêm acessos herdados a `data/` ou `logs/`.
- Falhas de firmware do router, VPN de terceiros ou navegadores sem isolamento.

As limitações detalhadas e o modelo de ameaças estão em `docs/LIMITS.pt.md` e `docs/THREAT-MODEL.pt.md`.

## Compromisso de divulgação coordenada

- Confirmamos a receção em no máximo 3 dias úteis.
- Preparamos uma correção e um teste de regressão antes de publicar detalhes.
- Damos crédito ao investigador se o pedir, salvo se preferir anonimato.
- Publicamos o aviso e a correção sob a licença do projeto (`LICENSE`).
