# Política de segurança

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versões suportadas

| Versão | Suporte |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Apenas correções críticas |
| < 1.0   | :x:                |

## Comunicar uma vulnerabilidade

O projeto AdGuard Home DNS Fortress leva muito a sério a segurança do seu pipeline de privacidade e anti-censura.

Se descobrir uma vulnerabilidade de segurança, uma fuga de DNS, um mecanismo de contorno ou uma exposição de credenciais:

1. **NÃO** abra um issue público no GitHub.
2. Comunique a vulnerabilidade em privado através do [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) ou contactando o mantenedor do repositório.
3. Forneça passos de reprodução detalhados, incluindo a versão do PowerShell/Node.js, a build do Windows e excertos relevantes dos registos (credenciais e IPs ocultados).

### Princípios de arquitetura de segurança

- **Sem fugas de DNS não cifrado**: todo o tráfego de saída dos upstreams deve passar por Tor SOCKS5 ou por protocolos cifrados (DoH, DoT, DoQ).
- **Integração não destrutiva com o Windows**: não desativamos serviços essenciais do Windows nem alteramos mapeamentos de DLL protegidas do sistema.
- **Zero segredos no repositório**: nenhuma credencial, chave privada ou token pessoal é commitada no controlo de versões.

## Âmbito

São consideradas vulnerabilidades deste projeto:

- execução de código indesejada através dos scripts ou lançadores;
- exposição de credenciais (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, sal do hash);
- fugas de DNS que a documentação afirma impedir;
- escalada de privilégios a partir das tarefas agendadas ou dos serviços;
- negação de serviço local provocada pelo watchdog ou pelo failsafe.

**Fora do âmbito**: vulnerabilidades do AdGuard Home, Tor ou GoodbyeDPI (comunique-as aos respetivos projetos) e decisões de configuração documentadas em `docs/LIMITS.md`.

## Versões suportadas

| Versão | Suporte |
| --- | --- |
| 2.x | Sim |
| 1.0.x | Apenas correções críticas |

## Compromissos

- Confirmação de receção no prazo de 72 horas.
- Não é aberto um issue público até existir uma correção ou mitigação.
- O autor do relato é creditado, salvo se pedir o contrário.
- Este projeto é mantido sem fins lucrativos e sem garantias (ver `LICENSE`).
