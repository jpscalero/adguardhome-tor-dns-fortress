# Perfil Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Núcleo da fortaleza no Linux: **AdGuard Home + ponte DoH/HTTP2 + Tor**, com o DNS e o painel
acessíveis **só a partir de `127.0.0.1` do host**.

## Arranque

```bash
cd docker
docker compose up -d --build
```

- Painel: <http://127.0.0.1:3000>.

> **Antes do primeiro arranque, cria o administrador.** Com `users: []` o
> AdGuard Home **desativa a autenticação** (é o que responde `--check-config`),
> por isso o painel fica sem login. Só escuta em `127.0.0.1`, mas fecha-o:
>
> ```bash
> htpasswd -bnBC 10 "" "a_tua_palavra_passe" | tr -d ':\n'
> # cola o hash em docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> O repositório não inclui credenciais por defeito, de propósito.
- DNS: `127.0.0.1:53` (UDP e TCP).

## Porque é que `0.0.0.0` dentro e `127.0.0.1` fora

São duas camadas diferentes e confundi-las é o erro clássico:

| Camada | O que faz | Valor |
|---|---|---|
| Dentro do contentor | O AdGuard escuta em todas as interfaces para que a porta publicada chegue | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| No host | O Docker publica a porta só em loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Se escutasse em `127.0.0.1` por dentro, o tráfego reencaminhado pelo Docker
entraria pela interface do contentor (`eth0`) e ninguém responderia: o painel e
o DNS ficariam mudos. E se o mapeamento do host fosse `0.0.0.0:53`, estarias a
servir DNS a toda a rede sem querer.

Por isso este perfil usa `docker/AdGuardHome.yaml` (com `0.0.0.0` + `tor:9050`)
e **não** `config/AdGuardHome.template.yaml`, que é o do Windows e escuta em

Por isso, este perfil usa `docker/AdGuardHome.yaml` partilhando o espaço de nomes de rede (`network_mode: "service:tor"`) com `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), garantindo zero fugas DNS fora do Tor e `fallback_dns: []`.
loopback.

## Diferenças com a instalação do Windows

| Componente | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH sobre Tor | Sim | Sim |
| DNSSEC | Sim | Sim |
| `.onion` via DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Watchdog autorreparável | Sim | Não (`restart: unless-stopped`) |
| Failsafe de rede | Sim | Não (healthchecks + `restart`) |
| Sentinela AI / isco | Sim | Não implementado |
| GoodbyeDPI | Sim | Não se aplica |

## Notas

- O proxy configura-se com `http_proxy: socks5://tor:9050`; o nome `tor` é
  resolvido pela rede interna do Docker. `127.0.0.1:9050` **não** funcionaria
  aqui: dentro deste contentor seria o próprio AdGuard.
- `AdGuardHome.yaml` é montado com escrita porque o AdGuard guarda alterações
  de configuração na hora (filtros, regras). Está versionado no repositório,
  por isso podes ver o diff com `git diff docker/AdGuardHome.yaml`.
- `tor-data` conserva os guards entre reinícios; se quiseres renová-los:
  `docker compose down -v` (apaga também a cache do AdGuard).
- Verificações:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
