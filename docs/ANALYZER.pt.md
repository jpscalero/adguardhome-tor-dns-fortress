# Analisador em tempo real

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

O `fortress-analyzer.ps1` observa a fortaleza DNS a cada minuto e repara falhas
conhecidas. Não envia correio, não abre ligações de saída próprias e não inclui
credenciais.

## O que verifica

| Área | Verificação |
|---|---|
| Serviços | `AdGuardHome`, `tor` e `GoodbyeDPI` |
| DNS local | Consulta real a `127.0.0.1:53` por UDP e TCP |
| Tor | SOCKS `9050` e DNSPort `5350` |
| Ponte 5336 | Só se `AdGuardHome.yaml` a declarar como upstream |
| Sistema | Adaptadores não-loopback com `127.0.0.1`, IPv6 e regras anti-fuga |
| Operação | Heartbeat do watchdog, CPU, RAM e espaço livre em `C:` |
| Fugas | Ligações do AdGuard a 53/443/853 fora do loopback |

## Reparações automáticas

O analisador só aplica alterações limitadas e regista cada uma:

- Arranca serviços parados.
- Volta a pôr `127.0.0.1` nos adaptadores que o perderam.
- Reativa as regras de firewall `AdGuard_Block_*`.
- Se a ponte 5336 estiver configurada mas avariada e o `5350` responder, muda o
  upstream para `127.0.0.1:5350` com cópia de segurança e validação
  `--check-config`.
- Depois de dois ciclos com o DNS em baixo, reinicia o AdGuard com cinco minutos
  de espera para não entrar em ciclo.
- Limpa a cache DNS no fim.

Não muda `protection_enabled`, não ativa o Safe Browsing, não toca nas listas de
filtros e não desativa a firewall.

## Estado e execução

```powershell
# Uma passagem manual
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Só analisar, sem reparar
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

A tarefa `AdGuardHome_Fortress_Analyzer` corre a cada minuto com a conta atual em
S4U, janela oculta, instância única e limite de cinco minutos. O instalador
regista-a e o desinstalador remove-a.

Ficheiros:

| Caminho | Conteúdo |
|---|---|
| `data/analyzer-state.json` | Último estado, incidentes, métricas e reparações |
| `data/analyzer-events.jsonl` | Histórico de alertas e reparações |
| `analyzer.log` | Registo com rotação a 2 MB |

O estado não contém palavras-passe nem o conteúdo das consultas DNS.

## Quando regista um alerta

- Primeiro ciclo depois de instalar ou depois de mudar o estado.
- Mudança de estado (`healthy`/`degraded`).
- Mudança na lista de incidentes ou avisos.
- Lembrete a cada 30 minutos se o estado não mudar.

Os alertas ficam em `data/analyzer-events.jsonl`; não são entregues a nenhuma
caixa de correio. Uma falha ao registar o evento não para a reparação nem a
análise.

## Limites

- O analisador não substitui um SIEM, um EDR nem uma monitorização externa. Se o
  computador estiver desligado, não há análise.
- Pode reiniciar serviços. Se estiver a diagnosticar uma falha, use `-NoRepair`
  para observar sem interferir.
- As mudanças de upstream são validadas com `AdGuardHome.exe --check-config` e
  revertidas se o YAML não for válido.

## Reversão

```powershell
# Parar e remover a tarefa do analisador
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

O desinstalador completo já remove a tarefa. Não apague `AdGuardHome.yaml` nem as
regras anti-fuga para "voltar atrás": use `scripts\uninstall_fortress.ps1`.
