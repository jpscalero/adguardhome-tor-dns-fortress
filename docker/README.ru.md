# Профиль Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Ядро крепости в Linux: **AdGuard Home + мост DoH/HTTP2 + Tor**, при этом DNS и панель доступны
**только с `127.0.0.1` хоста**.

## Запуск

```bash
cd docker
docker compose up -d --build
```

- Панель: <http://127.0.0.1:3000>.

> **Перед первым запуском создайте администратора.** При `users: []` AdGuard
> Home **отключает аутентификацию** (именно это отвечает `--check-config`),
> поэтому панель остаётся без входа. Она слушает только `127.0.0.1`, но всё
> равно закройте её:
>
> ```bash
> htpasswd -bnBC 10 "" "ваш_пароль" | tr -d ':\n'
> # вставьте хеш в docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Репозиторий намеренно не содержит учётных данных по умолчанию.
- DNS: `127.0.0.1:53` (UDP и TCP).

## Почему `0.0.0.0` внутри и `127.0.0.1` снаружи

Это два разных уровня, и путать их — классическая ошибка:

| Уровень | Что делает | Значение |
|---|---|---|
| В контейнере | AdGuard слушает на всех интерфейсах, чтобы опубликованный порт доходил | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| На хосте | Docker публикует порт только на loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Если бы внутри он слушал `127.0.0.1`, трафик, перенаправленный Docker, входил
бы через интерфейс контейнера (`eth0`), и никто бы не ответил: панель и DNS
стали бы немыми. А если бы сопоставление хоста было `0.0.0.0:53`, вы бы невольно отдавали
DNS всей сети.

Поэтому этот профиль использует `docker/AdGuardHome.yaml` (с `0.0.0.0` +
`tor:9050`) и **не** `config/AdGuardHome.template.yaml`: это файл для Windows,

Поэтому этот профиль использует `docker/AdGuardHome.yaml`, разделяя сетевое пространство имён (`network_mode: "service:tor"`) с `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), что гарантирует отсутствие утечек DNS вне Tor и `fallback_dns: []`.
он слушает loopback.

## Отличия от установки в Windows

| Компонент | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH через Tor | Да | Да |
| DNSSEC | Да | Да |
| `.onion` через DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Самовосстанавливающийся watchdog | Да | Нет (`restart: unless-stopped`) |
| Сетевой failsafe | Да | Нет (healthchecks + `restart`) |
| Sentinel AI / приманка | Да | Не реализовано |
| GoodbyeDPI | Да | Не применимо |

## Примечания

- Прокси задаётся через `http_proxy: socks5://tor:9050`; имя `tor` разрешает
  внутренняя сеть Docker. `127.0.0.1:9050` здесь **не** сработает: внутри
  этого контейнера это был бы сам AdGuard.
- `AdGuardHome.yaml` монтируется с записью, потому что AdGuard сразу сохраняет
  изменения конфигурации (фильтры, правила). Файл версионируется в репозитории,
  поэтому diff можно посмотреть через `git diff docker/AdGuardHome.yaml`.
- `tor-data` сохраняет guard-узлы между перезапусками; если нужно их обновить:
  `docker compose down -v` (удаляет и кэш AdGuard).
- Проверки:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
