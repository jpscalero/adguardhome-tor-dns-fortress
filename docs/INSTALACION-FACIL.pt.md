# 🟢 Instalação Super Simples (Para Iniciantes — 3 Cliques)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Este guia foi feito para pessoas que **nunca usaram GitHub, PowerShell nem Tor**.
Você não precisa digitar nenhum comando nem saber programar: basta **baixar, extrair e dar um duplo clique**.

> [!TIP]
> **Resumo ultrarrápido em 3 cliques (v3.0.0):**
> 1. Baixe `fortress-v3.0.0.zip` em [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (ou clique no botão verde **`Code` → `Download ZIP`**).
> 2. Clique com o botão direito no arquivo ZIP → **`Extrair tudo...`** → **`Extrair`**.
> 3. Abra a pasta e dê um **duplo clique em `INSTALAR-TODO.cmd`** → clique em **`Sim`** no aviso do Windows e aguarde terminar.
>
> **Como verificar?** Duplo clique em `COMPROBAR.cmd` (deve exibir `29/29 OK`).  
> **Como remover tudo se não gostar?** Duplo clique em `DESINSTALAR.cmd` e o Windows volta exatamente ao estado anterior.

> **Perguntas frequentes rápidas para iniciantes:**
> - **Vai deixar a Internet, o YouTube ou os jogos lentos?** Não. Sua navegação e seus vídeos NÃO passam pelo Tor; apenas as consultas DNS (que ainda ficam em cache na RAM a **0 ms**).
> - **É normal o Windows mostrar um aviso azul "O Windows protegeu o computador"?** Sim, acontece em qualquer projeto gratuito do GitHub sem assinatura comercial paga. Clique em **Mais informações → Executar assim mesmo**. Todos os programas baixados são verificados automaticamente pela impressão digital **SHA-256**.
> - **Preciso instalar o Snort ou a IA avançada Fortress XDR?** Não, ambos são **100% opcionais**. No final o instalador pergunta se você quer o Snort; aperte `N` se quiser apenas a proteção DNS básica.

> Baixe sempre os arquivos deste repositório oficial ou de
> páginas oficiais do AdGuard, Tor e GoodbyeDPI listadas abaixo. Não utilizar
> cópias de terceiros.

> Se você já sabe como gerenciar o Windows, use a seção técnica de
> [Readme](../README.pt.md). Esse guia faz a mesma coisa, mas explicando cada clique.

> **Windows Home, Pro, Educação ou Empresa:** você não tem nada para escolher. A
> o instalador detecta sua edição e aplica um perfil apropriado. Casa fica
> e Enterprise adiciona mais verificações, mas o núcleo DNS / Tor é
> o mesmo. Funciona também pelo cabo Ethernet **ou**. Detalhes
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.pt.md).

---

## O que você vai instalar

| Ordem do dia | Qual é a utilidade dele? | Obrigatório? |
|---|---|---|
| **AdGuard Home** | Ele filtra publicidade, malware e telemetria de todo o computador. É o centro da fortaleza. | Sim. |
| **Tor** | Faz com que as consultas de DNS saiam com três servidores criptografados, para que seu operador não veja quais domínios você está aplicando. | Sim. |
| **GoodbyeDPI** | Ajuda que seu operador não bloqueie as páginas de inspeção de tráfego (DPI). | Recomendado |
| **Node.js portátil** | Alimenta o sentinela que detecta domínios suspeitos e o gerador de tráfego de duetos. | Recomendado |

**importante:**esta fortaleza protege**DNS consultas** (o "
), e nem toda a sua navegação. Seu tráfego web regular e
Os vídeos não passam pelo Tor. O que você ganha é que seu operador não vê o que
domínios resolver e que publicidade e malware são bloqueados antes
Ligar.

---

## Antes de começarmos

Precisas de:

- Um PC com **Windows 10 ou 11** 64 bits.
- Uma conta do Windows com permissão do administrador .
- **Ligação à Internet** (para baixar programas).
- Entre **20 e 40 minutos**.
- A senha do usuário do Windows, se o Windows o quiser carregando
licenças.

Não o ponhas numa equipa de trabalho controlada pela tua empresa. políticas
corporativo pode bloquear mudança DNS. Não é compatível com
**ponto de acesso móvel** Windows (o instalador desativa `SharedAccess`,
). A ponta USB funciona.

---

## Instalação numa fase (recomendada)

1. Baixe este repositório e descompre-o em qualquer lugar (por exemplo)
`C:\fortaleza`).
2. **`INSTALAR-TODO.cmd`**.
3. Aceite o aviso do Windows.
4. Espera. No final, `C:\AdGuardHome\PANEL-CREDENCIALES.txt` será aberto para ver o
senha do usuário e do painel.

`INSTALAR-TODO.cmd` download apenas a partir de páginas oficiais:

| Ordem do dia | O que faz o instalador |
|---|---|
| AdGuard Home | Baixe, descomprima e crie seu usuário sem abrir seu navegador |
| Tor | Baixe e deixe o pacote de especialistas no `C:\Tor` |
| GoodbyeDPI | Baixe e deixe no `C:\GoodbyeDPI` (recomendado) |
| Node.js portátil | Instale-os dentro do `C:\AdGuardHome` (opcional) |

Em seguida, aplique a fortaleza, instale os serviços e verifique o resultado.
No final, pergunte se você quer **Snort** (opcional). Se recusares, não sei.
Instale qualquer coisa sobre o Snort.

A senha do painel permanece em `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e
`config\.env`. **não está escrito nos registros de instalação.** Não é necessário
usando `C:\fortaleza`: O instalador funciona em qualquer pasta.

## Revisão manual de 6 passos (avançada)

1. Baixe este repositório e descomprima-o em `C:\fortaleza`.
2. Instale o AdGuard Home e crie seu usuário no seu assistente.
3. Descomprimir Tor na `C:\Tor`.
4. Descomprimir GoodbyeDPI em `C:\GoodbyeDPI` (recomendado).
5. Clique duas vezes em `INSTALAR.cmd` e aguarde.
6. Verifica se está tudo verde com o `COMPROBAR.cmd`.

---

## Passo 1 - Baixar o repositório (sem git)

1. Abra este endereço para o seu navegador:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Pressione o botão verde **`Code`**e selecione**`Download ZIP`**.
3. Abra sua pasta **Carrega**. Veja um arquivo chamado
`adguardhome-tor-dns-fortress-main.zip`.
4. Botão direito do mouse e escolher **para extrair tudo...**. No Windows 11 pode
estar dentro **Mostrar mais opções**.
5. Na janela que aparece, apague o caminho que coloca e escreve exatamente:

   ```text
   C:\fortaleza
   ```

6. Pressione **Extract**.
7. Abra o `C:\fortaleza` e verifique se dentro dele está o `INSTALAR.cmd`,
`COMPROBAR.cmd` e a pasta `scripts`.

> Se dentro de `C:\fortaleza` você vê outra pasta chamada
> `adguardhome-tor-dns-fortress-main`, entra nele e mexe-te * * * todos os seus
> conteúdo * * um nível superior, para que o `C:\fortaleza\INSTALAR.cmd` exista.
> O instalador precisa desse caminho exato.

Sem conta GitHub ou instalar mais alguma coisa para esta etapa.

---

## Passo 2 - Instale AdGuard Home e crie seu usuário

AdGuard Home é o programa que filtra DNS. Pusemo-los em primeiro lugar porque
O assistente cria a senha do painel O instalador do forte
Reutilizar.

> Se você preferir não baixá-lo à mão, `INSTALAR.cmd` também pode baixar ou
> atualizar `AdGuardHome.exe` (`v1.0.2`, verificado por SHA-256) automaticamente
> no `C:\AdGuardHome` e deixar você saber como abrir seu assistente.

1. Abre o <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Na seção **Activos**, baixe o arquivo
**`AdGuardHome_windows_amd64.zip`** (64 bits).
3. Abra a pasta de download, clique com o botão direito do mouse no ZIP e selecione
**Extrair tudo...**.
4. Ele escreve como seu destino:

   ```text
   C:\AdGuardHome
   ```

5. Pressione **Extract**. Vê se é verdade.
`C:\AdGuardHome\AdGuardHome.exe`.
6. Fazer **botão direito** em `AdGuardHome.exe` e escolher
**Executar como gerente**.
7. Se o aviso azul **aparece "Windows protegeu seu PC"**, pressione
**Mais informações → Executar no entanto**. Isso é normal com programas.
Descarregado do GitHub sem assinatura comercial.
8. Uma janela preta abrirá e, em poucos segundos, seu navegador será
`http://127.0.0.1:3000`. Se não abrir sozinho, escreva esse endereço no
navegador.
9. Complete um assistente:
   - Ele cria um **usuário** (por exemplo, `admin`).
   - Criar uma senha  e **se inscrever para**. Vais precisar dela o dobro.
   - Deixe as opções que vêm por padrão.
   - Se você perguntar sobre o porto DNS e dizer 53 está ocupado, escolha
**5353** e continua. O instalador corrigi-los mais tarde.
10. No final, você verá o Painel AdGuard Home. **Fechar a janela preta**
(programa, mas não navegador) com `Ctrl+C` ou com `X`. Sim.
Pergunte se você quer terminar o trabalho por lote, diga sim.
11. Verifique se o arquivo foi criado
`C:\AdGuardHome\AdGuardHome.yaml`. Se não existir, repita o assistente dele.

> **Não instale atualmente AdGuard Home como serviço. É isso que o** está a tramar.
> `INSTALAR.cmd` no final, quando a configuração estiver pronta.

---

## Passo 3 - Descomprimir Tor em `C:\Tor`

1. Abre o <https://www.torproject.org/download/tor/>.
2. Na seção **Expert Bundy**, baixe a versão**Windows**. Não
Baixe o navegador Tor: para este guia você precisa do *Expert Bundle*, que
inclui `tor.exe`.
3. Abra o ZIP.
4. Criar a pasta `C:\Tor` e mover o conteúdo para lá para que eles existam
Exactamente:

   ```text
   C:\Tor\tor.exe
   ```

Se o ZIP cria uma subpasta com um nome longo, entrar e mover
**todos** para `C:\Tor`.

Não há necessidade de executar `tor.exe` à mão: O instalador registra como
Serviço e arranca-o.

---

## Etapa 4 - GoodbyeDPI (recomendado, não exigido)

GoodbyeDPI impede alguns operadores de bloquear páginas DPI. Se a sua ligação
Funciona bem e não ser censurado, você pode perder este passo. DNS e Tor
Funcionarão da mesma forma, mas a verificação final mostrará um `FAILED` na Secção 7.
É esperado e não afeta a privacidade do DNS.

1. Abre o <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Baixe o arquivo `.zip` da versão (não código fonte).
3. Descompactar o conteúdo para:

   ```text
   C:\GoodbyeDPI
   ```

4. Verifique se dentro estão `goodbyedpi.exe` e algum arquivo chamado
`service_install....cmd`.
5. Alguns antivírus marcam GoodbyeDPI ou seu driver `WinDivert` como suspeito.
É um falso positivo conhecido pelo seu tipo de técnica. Se o seu antivírus
Se o bloquear, podes omitir este passo.
6. Se você jogar anti-calor (Valor / Vanguard, Easy AntiCheat,
O GoodbyeDPI pode interferir. É assim que se pensa: DNS e Tor
Continua a proteger-te.

---

## Passo 5 - Execute o instalador

1. Abre o `C:\fortaleza`.
2. Faça **duplo clique**em**`INSTALAR.cmd`**.
3. Se Windows mostra **"Windows protegeu seu PC"**, pressione
**Mais informações → Executar no entanto**. O aviso será publicado depois
**Controle de Conta de Usuário**: Pressione**Si**. Se o aviso não aparecer,
Clique com o botão direito `INSTALAR.cmd` e selecione **para executar como gerente**.
4. Uma janela azul vai abrir. Isso é algo sobre:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Escreva * * a mesma senha que você criou no assistente do AdGuard
Início * * e pressione `Enter`. Terá de pedir duas vezes para evitar erros. enquanto
escreva e você não terá nada na tela: É assim que se protegem.
senhas. Se o `config\.env` já existia, ela nunca mais vai perguntar.
6. O instalador fará apenas o resto:
   - baixar ou atualizar o AdGuard Home (`v1.0.2`, verificado pelo SHA-256) se estiver ausente ou estiver atualmente desatualizado;
   - copia o seu utilizador para a configuração blindada;
   - criar `config\.env` com suas credenciais
   - Baixar nós portáteis se faltando
   - neutraliza o sequestro da porta 53.
   - Configure o DNS do equipamento para `127.0.0.1`
   - cria regras de firewall anti-escape;
   - gravar o cão de guarda, Failsecure, Analyzer e rotação verificada (opt-in);
   - `ControlPort 9051` seguro em Tor para diagnósticos de ponte
   - adiciona as chaves opt-in 2.1.0 faltando para `config\.env` sem tocar em suas credenciais.
   - instalar e iniciar os serviços de AdGuard Home e Tor.
   - executar a verificação final (28 pontos).

7. No final, o Painel AdGuard Home será aberto no navegador. Entrar com
O usuário e a senha que você criou.

A primeira vez pode levar vários minutos porque o AdGuard baixar as listas
Bloquear através do Tor. É normal que o cheque final seja atrasado.
algum ponto sai em amarelo / vermelho: Espera dois minutos e corre.
`COMPROBAR.cmd`.

### O que significa cada resultado

- **`OK` Green**: Esse ponto funciona.
- **`AVISO` em amarelo**: um módulo opcional não está ativo (por exemplo,
Sentinel se você não instalou o Node). O DNS continua protegido.
- **`FAILED` em vermelho**: É um mau ponto. Olha para a Secção.
[Se algo falhar](#se-algo-estiver-errado).

---

## Passo 6 - Verifique quando quiser

1. Abre o `C:\fortaleza`.
2. **`COMPROBAR.cmd`**.
3. Aceite o aviso de um administrador.
4. No final você terá uma visão geral:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

ou

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

A segunda frase não é um erro: significa que DNS e Tor funcionam e que
Apenas um módulo opcional.

### Controlos manuais rápidos

Abra o painel no <http://127.0.0.1:3000>. Os filtros  devem aparecer em
Listas activas. Na configuração **→ DNS** o modo deve ser `parallel` e
upstream deve começar com `https://`.

Se você quiser ver o bloco em ação, abra um console e execute:

```powershell
nslookup doubleclick.net 127.0.0.1
```

A resposta deve ser `0.0.0.0` ou um erro de domínio inexistente. Se voltares
Um IP público, as listas ainda não foram carregadas ou o AdGuard não está usando o
Isso mesmo.

---

## Se algo estiver errado

### "Windows protegeu seu PC" ou "Windows bloqueou este aplicativo"

Pressione **Mais informações → Executar no entanto**. Acontece porque...
os arquivos são baixados do GitHub e não têm sinal comercial de pagamento.

### "Não consigo carregar o ficheiro... porque a execução de scripts está desabilitada"

Não executar `.ps1` clicando duas vezes. Utilizar sempre `INSTALAR.cmd`,
`COMPROBAR.cmd` ou `DESINSTALAR.cmd`: conduzir a política de
executar sem alterar a configuração do sistema.

### O instalador diz que estamos faltando `C:\AdGuardHome\AdGuardHome.yaml`

Ainda não completaste o assistente do AdGuard Home. Voltar para
[passo 2](#passo-2---instale-adguard-home-e-crie-seu-usuário), criar usuário e
Fecha a janela preta. Ele então repetiu `INSTALAR.cmd`.

### "O Porto 53 está ocupado" ou o AdGuard não começa

Windows `SharedAccess` (ICS) reserva porta 53. `INSTALAR.cmd`
mas se algo o reativa (uma atualização, um ponto de acesso)
mobile), repetir `INSTALAR.cmd`. É seguro repetir isso.

### Eu fiquei sem internet depois de instalar

1. Espere 30 segundos. Os serviços podem começar.
2. Executar `COMPROBAR.cmd` e ver se AdGuard Home e Tor são verdes.
3. Se ainda estiver faltando, abra o `C:\fortaleza` e execute este comando em um
Consola PowerShell **como gestor**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

Isso devolve o DNS a regras automáticas e desactivadas anti- fuga. Esse é o
Rede de segurança: Não apagues nada.

### O painel não abre no `http://127.0.0.1:3000`

Abra uma consola PowerShell **como gestor** e verifique o serviço:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Se nenhum serviço existir, execute `INSTALAR.cmd` novamente.

### O sentinela sai no AVISO e o painel funciona

Muito provavelmente que a senha salva no `config\.env` não corresponde
O Painel. Abra `C:\AdGuardHome\config\.env` com bloco de nota ,
corrige e mantém a linha `ADGUARD_PASSWORD=`. Em seguida, redefinir o equipamento para
Que o cão de guarda começa a sentinela com a senha certa.

### GoodbyeDPI não está instalado ou o antivírus bloqueia-o

É opcional. Podes omitir: O DNS e o Tor continuarão a trabalhar. Se
Marque o ponto 7 em Vermelho, esperado.

### O ponto de acesso móvel do Windows não funciona mais

É um resultado conhecido de desativar o `SharedAccess`. A ponta USB
Isso é bom. Se precisar de um ponto de acesso móvel, execute
`DESINSTALAR.cmd` e re-enviar o serviço com:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Quero voltar.

1. Abre o `C:\fortaleza`.
2. **`DESINSTALAR.cmd`**.
3. Aceite o aviso de um administrador e confirme.

Desfazer tarefas, regras de firewall, DNS e políticas
navegadores. **Não desinstalar** AdGuard Home Tor ni GoodbyeDPI e preservar o seu
dados e registos. Se você quiser apagá-los também, execute a partir do PowerShell **como gestor**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Isto consegue toda a minha navegação através do Tor?

Não. Tor é usado para DNS e para AdGuard para baixar suas listas
de bloqueio. Seu navegador continua a se conectar diretamente aos sites. Para
Navegando Tor você precisa Tor Browser, que é outro programa.

### Por que a primeira página demora um pouco mais?

Cada escritório que não é cache cruza três saltos Tor (entre 200 e 800)
). Então o cache do AdGuard respondeu com 0 a mais para domínios
comum.

### Posso usar TV móvel ou Smart com esta proteção?

Sim, mas este guia só prepara o equipamento que foi montado. Para toda a rede
O DNS deve ser aberto no IP local e o DHCP do router deve ser alterado. Isso é um passo.
avançado e permanece fora deste guia.

### O que é o `config\.env` e porque não devo partilhá-lo?

Esse é o arquivo onde você guarda a senha do painel e, se você configurá-lo,
A chave do Gemini. Qualquer um que o leia pode controlar o seu DNS. O instalador
Retire licenças genéricas, mas não coloque-as no GitHub e bata-as em uma conversa.

### Que forma de AI é posta em prática?

Em uma nova instalação, o instalador fácil usa `AI_MODE=off`: o sentinela
apenas aplicar regras locais e **não envia nenhum domínio para** Internet. Isso mesmo.
Tinhas um `config\.env`, o teu caminho permanece. Se você tem uma análise de IA, edite
`C:\AdGuardHome\config\.env` e selecione `aggregate` (apenas um hash de sal sai) ou
`full` (domínio completo apenas para purificação). Em seguida, reinicie o equipamento:
O cão de guarda inicia o sentinela apenas iniciando o Windows.

### Posso atualizar o repositório sem perder a configuração?

Sim. Baixe o novo ZIP, descompensá-lo em outra pasta e copia apenas o
Arquivos de repositório que você deseja atualizar (`scripts`, `launchers`,
`docs`). Não copiar sobre `C:\AdGuardHome\AdGuardHome.yaml` ou
`C:\AdGuardHome\config\.env`: São as suas informações e credenciais. Mais tarde.
Reformas `INSTALAR.cmd` retém novamente o que já existe.

---

## Arquivos que criam o instalador

| Rota | O que é isso? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configuração blindada AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Credenciais do painel e Modo Sentinel. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Faça backup da sua configuração anterior. |
| `C:\AdGuardHome\watchdog.heartbeat` | O sinal de vida do cão de guarda. |
| `C:\AdGuardHome\failsafe.log` | DNS Security Network Record. |
| `C:\AdGuardHome\logs\` | Os registos dos sentinelas e iscas. |

Não apagar `config\.env` e `AdGuardHome.yaml` se desejar preservar o
instalação.

---

## Capa opcional: Snort 2.9.x IDs no Windows 11

Se você também quer monitoramento passivo de rede (scans Nmap, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) com alertas `ntfy` de Tor:

1. Instale **Npcap** (com *Loopback Support*) e **Snort 2.9.x Win64** em `C:\Snort`.
2. Ele corre como Administrador:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifique tudo com o **`COMPROBAR_SNORT.cmd`**. Para remover apenas Snort sem tocar em AdGuard / Tor / GoodbyeDPI, execute `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.pt.md)).
