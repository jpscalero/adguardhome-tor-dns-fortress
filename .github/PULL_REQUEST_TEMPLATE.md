## Qué cambia / What changes

<!-- Resumen técnico concreto en 2–4 líneas. / Concrete technical summary in 2–4 lines. -->

## Área / Area

- [ ] **DNS / Tor / Unbound / GoodbyeDPI** (`scripts/`, `config/`)
- [ ] **IA DNS y Fortress XDR Local** (`scripts/ai_dns_*.js`, `fortress-xdr/`)
- [ ] **Snort IDS / Reglas / Notificaciones** (`config/local.rules`, `scripts/snort-*.ps1`)
- [ ] **CI / Seguridad / Supply Chain** (`.github/workflows/`, `tools/`)
- [ ] **Documentación y Wiki (12 idiomas)** (`README*.md`, `docs/`, `AUDITORIA*.md`, `CHANGELOG*.md`)

## Comprobaciones ejecutadas / Verification checklist

<!-- Marca solo lo que hayas ejecutado y verificado realmente. -->

- [ ] `npm test` (140+ tests Node)
- [ ] `npm run test:ai` (suite IA DNS sin red)
- [ ] `npm run test:admin` (simulaciones ACL/health elevadas en Windows)
- [ ] `python -m pytest fortress-xdr/tests -q` (suite Fortress XDR)
- [ ] `npm run lint:ps` + `PSScriptAnalyzer` (BOM UTF-8, sintaxis, 0 bloqueantes)
- [ ] `python tools/check-version.py` + `check-i18n.py` + `check-links.py` + `check-md-quality.py` + `node tools/check-mermaid.js`
- [ ] `powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1` (en vivo, 29/29)
- [ ] Cero binarios, modelos `.onnx`/`.gguf`, secretos ni rutas personales incluidos

## Riesgo y rollback / Risk and rollback

<!-- ¿Puede afectar a la resolución DNS, ACLs o VRAM? ¿Cómo se revierte? -->
