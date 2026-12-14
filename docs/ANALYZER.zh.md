# 实时分析器

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` 每分钟检查 DNS 堡垒并修复已知故障。它不发送邮件，不建立自己的出站连接，也不包含任何凭据。

## 检查内容

| 区域 | 检查 |
|---|---|
| 服务 | `AdGuardHome`、`tor` 和 `GoodbyeDPI` |
| 本地 DNS | 通过 UDP 和 TCP 向 `127.0.0.1:53` 发出真实查询 |
| Tor | SOCKS `9050` 和 DNSPort `5350` |
| 5336 桥 | 仅当 `AdGuardHome.yaml` 将其声明为上游时 |
| 系统 | 非环回适配器上的 `127.0.0.1`、IPv6 和防泄漏规则 |
| 运行 | Watchdog 心跳、CPU、RAM 和 `C:` 剩余空间 |
| 泄漏 | AdGuard 在环回之外连接 53/443/853 |

## 自动修复

分析器只做有限的修改，并记录每一次：

- 启动已停止的服务。
- 在丢失 `127.0.0.1` 的适配器上重新设置。
- 重新启用防火墙规则 `AdGuard_Block_*`。
- 如果 5336 桥已配置但损坏，而 `5350` 有响应，则把上游改为
  `127.0.0.1:5350`，并做备份和 `--check-config` 校验。
- 在两次 DNS 失败循环后重启 AdGuard，并等待五分钟，避免循环。
- 结束时清空 DNS 缓存。

它不会修改 `protection_enabled`，不会开启 Safe Browsing，不会改动过滤列表，也不会关闭防火墙。

## 状态与运行

```powershell
# 手动运行一次
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# 只分析，不修复
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

任务 `AdGuardHome_Fortress_Analyzer` 每分钟以当前账户在 S4U 下运行，窗口隐藏，单实例，时限五分钟。安装程序会注册它，卸载程序会删除它。

文件：

| 路径 | 内容 |
|---|---|
| `data/analyzer-state.json` | 最后状态、事件、指标和修复 |
| `data/analyzer-events.jsonl` | 告警和修复历史 |
| `analyzer.log` | 日志，2 MB 轮转 |

状态中不含密码，也不含 DNS 查询内容。

## 何时记录告警

- 安装后或状态改变后的第一个循环。
- 状态改变（`healthy`/`degraded`）。
- 事件或警告列表变化。
- 状态不变时每 30 分钟提醒一次。

告警保存在 `data/analyzer-events.jsonl`，不会发送到任何邮箱。记录事件失败不会停止修复或分析。

## 限制

- 分析器不能替代 SIEM、EDR 或外部监控。计算机关机时没有分析。
- 它可以重启服务。如果你在诊断故障，请用 `-NoRepair` 观察而不干预。
- 上游修改会用 `AdGuardHome.exe --check-config` 校验，YAML 无效时回滚。

## 回退

```powershell
# 停止并删除分析器任务
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

完整卸载程序已经会删除该任务。要“退回”，不要删除 `AdGuardHome.yaml` 或防泄漏规则：请使用 `scripts\uninstall_fortress.ps1`。
