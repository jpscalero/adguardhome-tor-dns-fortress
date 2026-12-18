# Instalação fácil (para iniciantes)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Este guia é para quem **nunca usou GitHub, PowerShell ou Tor**.
Você não precisa saber programar: basta baixar, descompactar e clicar duas vezes.

> Baixe sempre os arquivos deste repositório oficial ou das páginas oficiais do
> AdGuard, Tor e GoodbyeDPI listadas abaixo. Não use cópias de terceiros.

> Se você já sabe administrar o Windows, use a seção técnica do
> [README](../README.pt.md). Este guia faz a mesma coisa, mas explicando cada clique.

> **Windows Home, Pro, Education ou Enterprise:** você não precisa escolher
> nada. O instalador detecta sua edição e aplica o perfil correspondente.
> A edição Home fica no básico e a Enterprise adiciona mais verificações, mas o
> núcleo DNS/Tor é o mesmo. Funciona igualmente por **Wi-Fi ou cabo Ethernet**.
> Detalhes em [EDICIONES-WINDOWS.pt.md](EDICIONES-WINDOWS.pt.md).

---

## O que você vai instalar

| Programa | Para que serve | Obrigatório? |
|---|---|---|
| **AdGuard Home** | Filtra publicidade, malware e telemetria para toda a máquina. É o centro da fortaleza. | Sim |
| **Tor** | Faz as consultas DNS saírem por três servidores criptografados, para que seu provedor (ISP) não veja quais domínios você solicita. | Sim |
| **GoodbyeDPI** | Ajuda a evitar que seu provedor bloqueie páginas por inspeção de tráfego (DPI). | Recomendado |
| **Node.js portátil** | Alimenta a sentinela que detecta domínios suspeitos e o gerador de tráfego chamariz (decoy). | Recomendado |

**Importante:** esta fortaleza protege as **consultas DNS** (a "lista telefônica" da
Internet), não toda a sua navegação. Seu tráfego normal de sites e vídeos não passa
pelo Tor. O que você obtém é que seu provedor não consegue ver quais domínios você
resolve e que publicidade e malware são bloqueados antes da conexão.

---

## Antes de começar

Você precisa de:

- Um PC com **Windows 10 ou 11, 64 bits**.
- Uma conta do Windows com permissões de **administrador**.
- **Conexão com a Internet** (para baixar os programas).
- Entre **20 e 40 minutos**.
- Sua senha de usuário do Windows, caso o Windows a solicite ao elevar
  permissões.

Não instale em uma máquina de trabalho controlada pela sua empresa: políticas
corporativas podem bloquear a alteração de DNS. Também não é compatível com o
**hotspot móvel** do Windows (o instalador desabilita `SharedAccess`, o serviço que
o gerencia). O compartilhamento via USB (USB tethering) funciona normalmente.

---

## Resumo em 6 passos

1. Baixe este repositório e descompacte-o em `C:\fortaleza`.
2. Instale o AdGuard Home e crie seu usuário no assistente.
3. Descompacte o Tor em `C:\Tor`.
4. Descompacte o GoodbyeDPI em `C:\GoodbyeDPI` (recomendado).
5. Dê um duplo clique em `INSTALAR.cmd` e aguarde.
6. Verifique se tudo está verde com `COMPROBAR.cmd`.

---

## Passo 1 — Baixar o repositório (sem instalar o git)

1. Abra este endereço no navegador:
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Clique no botão verde **`Code`** e escolha **`Download ZIP`**.
3. Abra a pasta **Downloads**. Você verá um arquivo chamado
   `adguardhome-tor-dns-fortress-main.zip`.
4. Clique com o botão direito nele e escolha **Extrair Tudo…**. No Windows 11 pode
   estar em **Mostrar mais opções**.
5. Na janela que aparecer, apague o caminho exibido e digite exatamente:

   ```text
   C:\fortaleza
   ```

6. Clique em **Extrair**.
7. Abra `C:\fortaleza` e confira se `INSTALAR.cmd`, `COMPROBAR.cmd` e a pasta
   `scripts` estão dentro.

> Se dentro de `C:\fortaleza` você vir outra pasta chamada
> `adguardhome-tor-dns-fortress-main`, entre nela e mova **todo o conteúdo** um
> nível acima, para que exista `C:\fortaleza\INSTALAR.cmd`. O instalador precisa
> desse caminho exato.

Você não precisa de conta no GitHub nem de instalar nada mais para este passo.

---

## Passo 2 — Instalar o AdGuard Home e criar seu usuário

O AdGuard Home é o programa que filtra o DNS. Instalamos ele primeiro porque seu
assistente cria a senha do painel; o instalador da fortaleza a reutiliza.

> Se preferir não baixá-lo manualmente, o `INSTALAR.cmd` também pode baixar ou
> atualizar o `AdGuardHome.exe` (`v1.0.0`, verificado por SHA-256) automaticamente
> em `C:\AdGuardHome` e pedir para você executar o assistente.

1. Abra <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Na seção **Assets**, baixe o arquivo
   **`AdGuardHome_windows_amd64.zip`** (a versão 64 bits).
3. Abra a pasta Downloads, clique com o botão direito no ZIP e escolha **Extrair Tudo…**.
4. Digite isto como destino:

   ```text
   C:\AdGuardHome
   ```

5. Clique em **Extrair**. Confira se `C:\AdGuardHome\AdGuardHome.exe` existe.
6. **Clique com o botão direito** em `AdGuardHome.exe` e escolha
   **Executar como administrador**.
7. Se aparecer o aviso azul **"O Windows protegeu o computador"**, clique em
   **Mais informações → Executar assim mesmo**. Isso é normal para programas baixados
   do GitHub sem assinatura comercial.
8. Uma janela preta será aberta e, após alguns segundos, o navegador abrirá em
   `http://127.0.0.1:3000`. Se não abrir sozinho, digite esse endereço no
   navegador.
9. Conclua o assistente:
   - Crie um **usuário** (por exemplo `admin`).
   - Crie uma **senha** e **anote-a**. Você precisará dela mais duas vezes.
   - Deixe as opções padrão como estão.
   - Se perguntar sobre a porta DNS e disser que a 53 está ocupada, escolha **5353**
     e continue. O instalador corrige isso depois.
10. Ao terminar, você verá o painel do AdGuard Home. **Feche a janela preta**
    (a do programa, não a do navegador) com `Ctrl+C` ou no `X`. Se perguntar se
    deseja encerrar o arquivo em lotes, responda sim.
11. Confira se o arquivo `C:\AdGuardHome\AdGuardHome.yaml` foi criado. Se não
    existir, repita o assistente.

> **Ainda não instale o AdGuard Home como serviço.** O `INSTALAR.cmd` cuida disso
> no final, quando a configuração estiver pronta.

---

## Passo 3 — Descompactar o Tor em `C:\Tor`

1. Abra <https://www.torproject.org/download/tor/>.
2. Na seção **Expert Bundle**, baixe a versão para **Windows**. Não baixe o
   Tor Browser: para este guia você precisa do *Expert Bundle*, que inclui o
   `tor.exe`.
3. Descompacte o ZIP.
4. Crie a pasta `C:\Tor` e mova o conteúdo para lá, de modo que exista exatamente
   isto:

   ```text
   C:\Tor\tor.exe
   ```

   Se o ZIP criar uma subpasta com um nome longo, entre nela e mova **tudo**
   para `C:\Tor`.

Não é preciso executar `tor.exe` manualmente: o instalador o registra como serviço
e o inicia.

---

## Passo 4 — GoodbyeDPI (recomendado, não obrigatório)

O GoodbyeDPI evita que algumas operadoras bloqueiem páginas por DPI. Se sua conexão
funciona bem e você não sofre censura, pode pular este passo; o DNS e o Tor
funcionarão normalmente, mas a verificação final mostrará `FAILED` no item 7. Isso
é esperado e não afeta a privacidade do DNS.

1. Abra <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Baixe o arquivo `.zip` da release (não o código-fonte).
3. Descompacte o conteúdo em:

   ```text
   C:\GoodbyeDPI
   ```

4. Confira se `goodbyedpi.exe` e algum arquivo chamado `service_install....cmd`
   estão dentro.
5. Alguns antivírus sinalizam o GoodbyeDPI ou seu driver `WinDivert` como suspeitos.
   É um falso positivo conhecido pelo tipo de técnica utilizada. Se o seu antivírus
   o bloquear, você pode pular este passo.
6. Se você joga títulos com anti-cheat (Valorant/Vanguard, Easy Anti-Cheat,
   BattlEye), o GoodbyeDPI pode interferir. Nesse caso, pule-o: o DNS e o Tor
   continuam protegendo você.

---

## Passo 5 — Executar o instalador

1. Abra `C:\fortaleza`.
2. **Dê um duplo clique** em **`INSTALAR.cmd`**.
3. Se o Windows mostrar **"O Windows protegeu o computador"**, clique em
   **Mais informações → Executar assim mesmo**. Em seguida aparecerá o aviso de
   **Controle de Conta de Usuário**: clique em **Sim**. Se o aviso não aparecer,
   clique com o botão direito em `INSTALAR.cmd` e escolha **Executar como administrador**.
4. Uma janela azul será aberta. Você verá algo como:

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. Digite **a mesma senha que você criou no assistente do AdGuard Home** e pressione
   `Enter`. Ela será pedida duas vezes para evitar erros de digitação. Nada aparecerá
   na tela enquanto você digita: isso é normal, é assim que as senhas são protegidas.
   Se `config\.env` já existia, ela não será pedida novamente.
6. O instalador fará o restante sozinho:
   - baixa ou atualiza o AdGuard Home (`v1.0.0`, verificado por SHA-256) se estiver ausente ou desatualizado;
   - copia seu usuário para a configuração endurecida (hardened);
   - cria `config\.env` com suas credenciais;
   - baixa o Node portátil se estiver ausente;
   - neutraliza o sequestro da porta 53;
   - define o DNS da máquina como `127.0.0.1`;
   - cria as regras de firewall antivazamento;
   - registra o watchdog, o failsafe, o analisador e a rotação verificada (opt-in);
   - garante `ControlPort 9051` no Tor para diagnóstico de bridges;
   - adiciona as chaves opt-in ausentes da versão 2.1.0 em `config\.env` sem alterar suas credenciais;
   - instala e inicia os serviços do AdGuard Home e do Tor;
   - executa a verificação final (28 pontos).
7. Ao terminar, o painel do AdGuard Home abrirá no navegador. Entre com o usuário e
   a senha que você criou.

Na primeira vez pode levar vários minutos porque o AdGuard baixa as listas de
bloqueio pelo Tor. É normal que a verificação final demore um pouco ou que algum
item saia amarelo/vermelho: aguarde dois minutos e execute `COMPROBAR.cmd`.

### O que cada resultado significa

- **`OK` em verde**: esse item funciona.
- **`WARNING` em amarelo**: um módulo opcional não está ativo (por exemplo, a
  sentinela se você não instalou o Node). O DNS continua protegido.
- **`FAILED` em vermelho**: esse item não funciona. Veja a seção
  [Se algo falhar](#se-algo-falhar).

---

## Passo 6 — Verificar quando quiser

1. Abra `C:\fortaleza`.
2. Dê um duplo clique em **`COMPROBAR.cmd`**.
3. Aceite o aviso de administrador.
4. No final você verá um resumo:

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   ou

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

A segunda frase não é um erro: significa que o DNS e o Tor funcionam e apenas um
módulo opcional está ausente.

### Verificações manuais rápidas

Abra o painel em <http://127.0.0.1:3000>. Em **Filtros** devem aparecer as listas
ativas. Em **Configurações → DNS** o modo deve ser `parallel` e os upstreams devem
começar com `https://`.

Se quiser ver o bloqueio em ação, abra um console e execute:

```powershell
nslookup doubleclick.net 127.0.0.1
```

A resposta deve ser `0.0.0.0` ou um erro de domínio inexistente. Se retornar um IP
público, as listas ainda não foram carregadas ou o AdGuard não está usando a
configuração correta.

---

## Se algo falhar

### "O Windows protegeu o computador" ou "O Windows bloqueou este aplicativo"

Clique em **Mais informações → Executar assim mesmo**. Isso acontece porque os
arquivos são baixados do GitHub e não possuem assinatura comercial paga.

### "Não é possível carregar o arquivo … porque a execução de scripts foi desabilitada"

Não execute os arquivos `.ps1` com duplo clique. Use sempre `INSTALAR.cmd`,
`COMPROBAR.cmd` ou `DESINSTALAR.cmd`: eles lidam com a política de execução sem
alterar a configuração do sistema.

### O instalador diz que `C:\AdGuardHome\AdGuardHome.yaml` está faltando

Você ainda não concluiu o assistente do AdGuard Home. Volte ao
[Passo 2](#passo-2-instalar-o-adguard-home-e-criar-seu-usuário), crie o usuário e
feche a janela preta. Em seguida, execute `INSTALAR.cmd` novamente.

### "A porta 53 está em uso" ou o AdGuard não inicia

O serviço `SharedAccess` (ICS) do Windows reserva a porta 53. O `INSTALAR.cmd` o
desabilita, mas se algo o reativar (uma atualização, o hotspot móvel), execute
`INSTALAR.cmd` novamente. É seguro repetir.

### Fiquei sem Internet após instalar

1. Aguarde 30 segundos: os serviços podem estar iniciando.
2. Execute `COMPROBAR.cmd` e veja se o AdGuard Home e o Tor estão verdes.
3. Se ainda não funcionar, abra `C:\fortaleza` e execute este comando em um console
   do PowerShell **como administrador**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   Isso devolve o DNS para automático e desabilita as regras antivazamento. É a
   rede de segurança: não apaga nada.

### O painel não abre em `http://127.0.0.1:3000`

Abra um console do PowerShell **como administrador** e verifique o serviço:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Se o serviço não existir, execute `INSTALAR.cmd` novamente.

### A sentinela mostra WARNING e o painel funciona

Provavelmente a senha salva em `config\.env` não corresponde à do painel. Abra
`C:\AdGuardHome\config\.env` com o **Bloco de Notas**, corrija a linha
`ADGUARD_PASSWORD=` e salve. Depois reinicie a máquina para que o watchdog inicie
a sentinela com a senha correta.

### O GoodbyeDPI não instala ou o antivírus o bloqueia

Ele é opcional. Você pode pulá-lo: o DNS e o Tor continuarão funcionando. Se a
verificação marcar o item 7 em vermelho, isso é esperado.

### O hotspot móvel do Windows não funciona mais

É uma consequência conhecida da desabilitação de `SharedAccess`. O compartilhamento
via USB (USB tethering) funciona. Se você precisar do hotspot móvel, execute
`DESINSTALAR.cmd` e reative o serviço com:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Quero voltar atrás

1. Abra `C:\fortaleza`.
2. Dê um duplo clique em **`DESINSTALAR.cmd`**.
3. Aceite o aviso de administrador e confirme.

Isso desfaz as tarefas, as regras de firewall, o DNS e as políticas de navegador.
**Não desinstala** o AdGuard Home, o Tor nem o GoodbyeDPI, e mantém seus dados e
logs. Se quiser apagar isso também, execute no PowerShell **como administrador**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## Perguntas frequentes

### Isso faz toda a minha navegação passar pelo Tor?

Não. O Tor é usado para as consultas DNS e para o AdGuard baixar suas listas de
bloqueio. Seu navegador continua se conectando diretamente aos sites. Para navegar
pelo Tor você precisa do Tor Browser, que é outro programa.

### Por que a primeira página demora um pouco mais?

Cada consulta que não está em cache atravessa três saltos do Tor (entre 200 e
800 ms). Depois, o cache do AdGuard responde em 0 ms para domínios frequentes.

### Posso usar meu celular ou smart TV com esta proteção?

Sim, mas este guia configura apenas a máquina onde está instalado. Para toda a
rede é preciso expor o DNS no IP local e alterar o DHCP do roteador; isso é um
passo avançado e está fora deste guia.

### O que é `config\.env` e por que não devo compartilhá-lo?

É o arquivo onde fica salva a senha do painel e, se você configurar, a chave do
Gemini. Qualquer pessoa que o leia pode controlar seu DNS. O instalador remove as
permissões genéricas, mas não o envie para o GitHub nem o cole em um chat.

### Qual modo de IA é instalado?

Em uma instalação nova, o instalador fácil usa `AI_MODE=off`: a sentinela aplica
apenas regras locais e **não envia nenhum domínio para a Internet**. Se você já
tinha um `config\.env`, seu modo é preservado. Se quiser análise por IA, edite
`C:\AdGuardHome\config\.env` e escolha `aggregate` (apenas um hash com salt sai) ou
`full` (o domínio completo sai, apenas para depuração). Depois reinicie a máquina:
o watchdog inicia a sentinela sozinho quando o Windows inicializa.

### Posso atualizar o repositório sem perder a configuração?

Sim. Baixe o novo ZIP, descompacte-o em outra pasta e copie apenas os arquivos do
repositório que deseja atualizar (`scripts`, `launchers`, `docs`). Não sobrescreva
`C:\AdGuardHome\AdGuardHome.yaml` nem `C:\AdGuardHome\config\.env`: seus dados e
credenciais estão lá. Depois execute `INSTALAR.cmd` novamente; ele mantém o que já
existe.

---

## Arquivos que o instalador cria

| Caminho | O que é |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configuração endurecida do AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Credenciais do painel e modo da sentinela. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Cópia de segurança da sua configuração anterior. |
| `C:\AdGuardHome\watchdog.heartbeat` | Sinal de vida do watchdog. |
| `C:\AdGuardHome\failsafe.log` | Log da rede de segurança do DNS. |
| `C:\AdGuardHome\logs\` | Logs da sentinela e do gerador de tráfego chamariz (decoy). |

Não apague `config\.env` nem `AdGuardHome.yaml` se quiser manter a instalação.

---

## Camada opcional: Snort 2.9.x IDS no Windows 11

Se você também quiser detecção passiva de intrusões na rede (varreduras Nmap, SSH, RDP, vazamentos de DNS/DoT, WPAD, mDNS/LLMNR) com alertas `ntfy` roteados pelo Tor:

1. Instale o **Npcap** (com *Loopback Support*) e o **Snort 2.9.x Win64** em `C:\Snort`.
2. Execute como Administrador:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifique tudo em um clique por meio de **`COMPROBAR_SNORT.cmd`**. Para remover apenas o Snort sem mexer no AdGuard/Tor/GoodbyeDPI, execute `revert_snort.ps1` (veja [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.pt.md)).

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
