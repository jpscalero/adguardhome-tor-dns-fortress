# Docker 配置（Linux）

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Linux 下的堡垒核心：**AdGuard Home + DoH/HTTP2 桥 + Tor**。DNS 与面板**只能从主机的
`127.0.0.1` 访问**。

## 启动

```bash
cd docker
docker compose up -d --build
```

- 面板：<http://127.0.0.1:3000>。

> **首次启动前请创建管理员。**当 `users: []` 时，AdGuard Home 会**关闭身份
> 验证**（`--check-config` 返回的就是这个提示），因此面板会没有登录保护。
> 它只监听 `127.0.0.1`，但也要关掉：
>
> ```bash
> htpasswd -bnBC 10 "" "你的密码" | tr -d ':\n'
> # 把哈希粘贴到 docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> 仓库有意不包含默认凭据。
- DNS：`127.0.0.1:53`（UDP 和 TCP）。

## 为什么容器内是 `0.0.0.0`、主机上是 `127.0.0.1`

这是两个不同的层次，混淆它们是常见错误：

| 层次 | 作用 | 取值 |
|---|---|---|
| 容器内 | AdGuard 监听所有接口，让发布出去的端口能到达 | `http.address: 0.0.0.0:3000`、`bind_hosts: [0.0.0.0]` |
| 主机上 | Docker 只在 loopback 上发布端口 | `127.0.0.1:3000:3000`、`127.0.0.1:53:53/udp` |

如果容器内只监听 `127.0.0.1`，Docker 转发的流量会从容器接口（`eth0`）进入，
没有人应答：面板和 DNS 都会失效。如果主机的映射写成 `0.0.0.0:53`，你就会
无意中向整个局域网提供 DNS。

所以本配置使用 `docker/AdGuardHome.yaml`（带 `0.0.0.0` + `tor:9050`），
**不用** `config/AdGuardHome.template.yaml`，那是 Windows 用的、监听 loopback

因此，该配置使用 `docker/AdGuardHome.yaml`，与 `doh-bridge` 共享网络命名空间（`network_mode: "service:tor"`）（`127.0.0.1:5336` -> `127.0.0.1:9050`），确保 Tor 之外零 DNS 泄漏并设置 `fallback_dns: []`。
的文件。

## 与 Windows 安装的差异

| 组件 | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + 经 Tor 的 DoH | 是 | 是 |
| DNSSEC | 是 | 是 |
| 通过 DNSPort 访问 `.onion` | `127.0.0.1:5350` | `tor:5350` |
| 自修复看门狗 | 是 | 否（`restart: unless-stopped`） |
| 网络失效保护 | 是 | 否（healthchecks + `restart`） |
| AI 哨兵 / 诱饵 | 是 | 未实现 |
| GoodbyeDPI | 是 | 不适用 |

## 说明

- 代理通过 `http_proxy: socks5://tor:9050` 设置；`tor` 这个名字由 Docker 内部
  网络解析。`127.0.0.1:9050` 在这里**不行**：在这个容器里它就是 AdGuard 自己。
- `AdGuardHome.yaml` 以可写方式挂载，因为 AdGuard 会即时保存配置变更（过滤器、
  规则）。它已在仓库中版本化，所以可以用 `git diff docker/AdGuardHome.yaml`
  查看差异。
- `tor-data` 在重启之间保留 guard 节点；如果想更新它们：
  `docker compose down -v`（同时删除 AdGuard 缓存）。
- 检查命令：

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
