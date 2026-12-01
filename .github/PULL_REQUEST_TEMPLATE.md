## Qué cambia / What changes

<!-- Resumen en una o dos frases. / Summary in one or two sentences. -->

## Fase / Phase

- [ ] Fase 1 — Profesionalización (CI, plantillas, docs) / Phase 1 — Professionalization (CI, templates, docs)
- [ ] Fase 2 — Correcciones probadas en producción / Phase 2 — Fixes proven in production
- [ ] Fase 3 — Privacidad y endurecimiento / Phase 3 — Privacy and hardening
- [ ] Fase 4 — Operación (desinstalador, tests, Docker) / Phase 4 — Operations (uninstaller, tests, Docker)

## Comprobaciones ejecutadas / Checks run

<!-- Marca solo lo que hayas ejecutado de verdad. / Tick only what you actually ran. -->

- [ ] `powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1` (como administrador / as administrator)
- [ ] `node --check scripts\ai_dns_guard.js`
- [ ] `node --test tests/`
- [ ] `python tools/validate_fortress_config.py`
- [ ] Prueba manual en un equipo real (describe qué se probó) / Manual test on a real machine (describe what was tested)

## Riesgo y vuelta atrás / Risk and rollback

<!-- ¿Puede dejar el equipo sin DNS? ¿Cómo se revierte? / Can it leave the machine without DNS? How is it reverted? -->

## Notas / Notes

<!-- No eliminar funcionalidad existente sin justificarlo aquí. / Do not remove existing functionality without justifying it here. -->
