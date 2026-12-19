# Linux 配置

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

本仓库为 Windows 而生，因为它解决的问题（ICS 占用 53 端口、通过策略配置浏览器
DoH、SYSTEM 任务）都是 Windows 的问题。在 Linux 上，DNS+Tor 核心以相同方式工作，
但部件更少。

## 快速选项：Docker

见 [`docker/README.md`](../docker/README.md)。启动 AdGuard Home + Tor，
面板和 DNS 仅监听 loopback。

## 原生选项

```bash
# 1. AdGuard Home（官方安装脚本）
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. 加固配置
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home 指向 Tor 的 SOCKS5
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## 与 Windows 的不同

| 主题 | Windows | Linux |
|---|---|---|
| 53 端口占用 | `SharedAccess`/ICS | `systemd-resolved`（`DNSStubListener=no`） |
| 系统 DNS | `Set-DnsClientServerAddress` | `/etc/resolv.conf` 或 NetworkManager |
| 防泄漏规则 | `New-NetFirewallRule` | `nftables`/`iptables` |
| 服务 | 任务计划程序 | `systemd`（`Restart=always`） |
| Watchdog/failsafe | PowerShell | 尚未移植（见 `ROADMAP-5.0.0.md`, 里程碑 `3.0.0`） |
| GoodbyeDPI | 是 | 不适用 |

## 使用 `nftables` 的防泄漏规则（`scripts/linux/nftables-fortress.sh`）

脚本 [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
生成并管理隔离表 `inet fortress`，等价于 Windows 防火墙规则（在 loopback
之外阻止 `udp/53`、`tcp/53`、`tcp/853` 和 `udp/5353`），仅允许 Tor 的数字 UID
访问 relay：

```bash
# 预览，不改动系统（解析 id -u debian-tor 或使用 --tor-uid N）
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# 使用 nft --check -f 验证语法，不应用更改
./scripts/linux/nftables-fortress.sh --check

# 应用规则（保存 /etc/nftables.d/fortress.nft 并加载 table inet fortress）
sudo ./scripts/linux/nftables-fortress.sh --apply

# 查看状态或删除表
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

可用选项：`--dry-run`、`--check`、`--apply`、`--remove`、`--status`、
`--tor-uid N`、`--tor-user 用户`（或变量 `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`）。脚本**不会**自动编辑 `/etc/nftables.conf`；
要在重启后保留规则，请手动在 `/etc/nftables.conf` 中添加
`include "/etc/nftables.d/fortress.nft"`，并用 `sudo systemctl enable --now nftables`
启用服务。

## 注意

Linux 配置**未**经过与 Windows 相同深度的测试。如果在生产环境使用，
请提交 issue 说明失败之处。
