# 路线图

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> 按版本划分的计划及退出标准：[ROADMAP-3.0.0.md](ROADMAP-3.0.0.md)。

已完成的内容在 `CHANGELOG.md` 中。这里只列出**缺失**的内容，按实际影响排序并说明原因。

## 阶段 5 — 摆脱第三方依赖

- [x] **使用 `unbound` 的递归配置**：从根服务器解析，不委托给
      Quad9/Cloudflare。已在 `config/unbound.conf.template` 和
      `scripts/setup-unbound.ps1` 中实现（loopback、DNSSEC、不记录查询日志）。
- [x] **配置选择器**（`tor` / `privacy` / `speed` / `censorship`）：
      `scripts/apply-dns-profile.ps1` 重写 upstream 块，并带备份、验证和回滚。
- [x] **计划性 upstream 轮换**，在切换前验证新服务器可响应
      （`scripts/rotate-upstream.ps1`，DNSSEC + 回滚，通过 `UPSTREAM_ROTATION=1` 选择启用）。

## 阶段 6 — 无遥测的可观测性

- [ ] 静态本地面板（HTML + JSON），显示延迟、命中、Tor 状态和
      哨兵最新告警。
- [ ] Prometheus 指标导出器（仅本地，不向外发送）。
- [x] 当管道中断或 Tor 更换电路时，通过 `ntfy`/Telegram 发送告警
      （`scripts/fortress-alerts.ps1`，需选择启用，不包含查询数据）。

## 阶段 7 — 测试覆盖

- [ ] 使用 Pester 测试 PowerShell 脚本（failsafe、ACL、安装器
      `-DryRun`）。
- [ ] 在模拟网络的 Windows 虚拟机中进行集成测试。
- [ ] 验证 `install_fortress.ps1` 的幂等性（运行两次不得重复创建任务或规则）。

## 阶段 8 — 范围

- [ ] 真正的 Linux 对等支持：为 watchdog 和 failsafe 提供 `systemd` 单元，不使用 Docker。
- [ ] 支持 Raspberry Pi / OpenWrt 作为全网解析器。
- [ ] 路由器指南：DHCP、访客 VLAN 和按设备配置 DNS。

## 已放弃的想法（及原因）

- **阻止 QUIC/UDP 443**：会破坏 YouTube 和大部分现代网站。
- **在 Tor 上叠加双层 VPN**：增加延迟，却不提升真实匿名性。
- **混淆哨兵流量**：如果 `aggregate` 模式已经避免发送域名，就没有意义。
