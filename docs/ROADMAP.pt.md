# Roteiro

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plano por versões com critérios de saída: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

O que está feito está no `CHANGELOG.md`. Aqui apenas o que **falta**, por ordem de impacto real e com o respetivo motivo.

## Fase 5 — Independência de terceiros

- [x] **Perfil recursivo com `unbound`**: resolver desde a raiz sem delegar na
      Quad9/Cloudflare. Implementado em `config/unbound.conf.template` e
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, sem registo de consultas).
- [x] **Seletor de perfil** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` reescreve o bloco de upstreams com
      cópia de segurança, validação e rollback.
- [x] **Rotação agendada de upstreams** com verificação de que o novo responde
      antes da mudança (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in com `UPSTREAM_ROTATION=1`).

## Fase 6 — Observabilidade sem telemetria

- [ ] Painel local estático (HTML + JSON) com latência, hits, estado do Tor e
      últimos alertas do sentinela.
- [ ] Exportador de métricas para Prometheus (apenas local, sem saída).
- [x] Alertas por `ntfy`/Telegram quando o pipeline cai ou o Tor muda de circuito
      (`scripts/fortress-alerts.ps1`, opt-in, sem dados de consultas).

## Fase 7 — Cobertura de testes

- [ ] Testes dos scripts PowerShell com Pester (failsafe, ACL, instalador
      `-DryRun`).
- [ ] Testes de integração em máquina virtual Windows com rede simulada.
- [ ] Verificação de que `install_fortress.ps1` é idempotente (executá-lo duas
      vezes não deve duplicar tarefas nem regras).

## Fase 8 — Alcance

- [ ] Paridade Linux real: unidades `systemd` para watchdog e failsafe, sem Docker.
- [ ] Suporte de Raspberry Pi / OpenWrt como resolver de rede completa.
- [ ] Guia de router: DHCP, VLAN de convidados e DNS por dispositivo.

## Ideias descartadas (e porquê)

- **Bloquear QUIC/UDP 443**: quebra o YouTube e boa parte da web moderna.
- **VPN dupla sobre Tor**: acrescenta latência sem melhorar o anonimato real.
- **Ofuscar o tráfego do sentinela**: não serve de nada se o modo `aggregate` já evita
  enviar o domínio.
