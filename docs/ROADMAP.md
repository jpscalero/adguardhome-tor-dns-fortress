# Roadmap

[English](ROADMAP.en.md) · [Español](ROADMAP.md)

> Plan por versiones con criterios de salida: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Lo hecho está en el `CHANGELOG.md`. Aquí solo lo que **falta**, por orden de
impacto real y con su motivo.

## Fase 5 — Independencia de terceros

- [x] **Perfil recursivo con `unbound`**: resolver desde la raíz sin delegar en
      Quad9/Cloudflare. Implementado en `config/unbound.conf.template` y
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, sin log de consultas).
- [x] **Selector de perfil** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` reescribe el bloque de upstreams con
      respaldo, validación y rollback.
- [x] **Rotación programada de upstreams** con verificación de que el nuevo
      responde antes de cambiar (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in con `UPSTREAM_ROTATION=1`).

## Fase 6 — Observabilidad sin telemetría

- [ ] Panel local estático (HTML + JSON) con latencia, hits, estado de Tor y
      últimas alertas del centinela.
- [ ] Exportador de métricas para Prometheus (solo local, sin salida).
- [x] Alertas por `ntfy`/Telegram cuando el pipeline cae o Tor rota circuito
      (`scripts/fortress-alerts.ps1`, opt-in, sin datos de consultas).

## Fase 7 — Cobertura de tests

- [ ] Tests de los scripts PowerShell con Pester (failsafe, ACL, instalador
      `-DryRun`).
- [ ] Pruebas de integración en máquina virtual de Windows con red simulada.
- [ ] Verificación de que `install_fortress.ps1` es idempotente (ejecutarlo dos
      veces no debe duplicar tareas ni reglas).

## Fase 8 — Alcance

- [ ] Paridad Linux real: unidades `systemd` para watchdog y failsafe, sin Docker.
- [ ] Soporte de Raspberry Pi / OpenWrt como resolutor de red completa.
- [ ] Guía de router: DHCP, VLAN de invitados y DNS por dispositivo.

## Ideas descartadas (y por qué)

- **Bloquear QUIC/UDP 443**: rompe YouTube y buena parte de la web moderna.
- **Doble VPN sobre Tor**: añade latencia sin mejorar el anonimato real.
- **Ofuscar el tráfico del centinela**: no aporta si el modo `aggregate` ya evita
  enviar el dominio.
