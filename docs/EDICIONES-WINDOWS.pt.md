# Compatibilidade de edição de Windows e Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Este documento explica quais módulos fortress são ativados em * * Windows Home,
Pro, Educação e Empresa
O computador é conectado pelo cabo **Ethernet** em vez de WiFi.

> Resumo da **:** o DNS / Tor / firewall / falha / núcleo cão relógio é idêntico em tudo
> edições. O que muda é o arrojado nativo do Windows que pode ser
> adicionar acima. Home permanece no perfil básico Pro, Educação e Empresa
> adicionar módulos de auditoria e verificação, nunca automático
> aplicações.

---

## 1. Como detectar um problema

O instalador lê o problema real do registro do Windows e calcula um perfil:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

A detecção utiliza:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` e `UBR`
- `[Environment]::Is64BitOperatingSystem`

Publicações reportadas:

| Edição do Windows | Editar Regular | Perfil | Nível |
|---|---|---|---|
| Principal / Núcleo / Língua Única | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Principal | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro para estações de trabalho | `ProfessionalWorkstation` | Pro | 2 |
| Educação Profissional | `ProfessionalEducation` | Pro | 2 |
| Educação | `Education`, `EducationN` | Educação | 3 |
| Empresa | `Enterprise`, `EnterpriseN` | Empresa | 4 |
| Empresa LTSC | `EnterpriseS`, `EnterpriseSN` | Empresa | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Empresa | 4 |
| Servidor Windows | `ServerStandard`, `ServerDatacenter`, etc. | Empresa | 4 (não suportado oficialmente) |
| Edição desconhecida | — | Principal (mínimo) | 1 |

`Windows 10` e `Windows 11` distinguem-se por uma construção (`22000` ou mais
Windows 11). A versão (`22H2`, `23H2`, `24H2`, `26H2`...) é mostrada mas não
alterar o perfil: O que ele comanda é a edição e capacidades reais do sistema.

### Construindo um perfil

Pode ser solicitado um perfil de betão para ensaiar ou para uma instalação controlada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **não inventa capacidades**: se um Windows Home for forçado a Enterprise,
módulos que Home não suporta ainda são omitidos. O perfil forçado só decide
os módulos disponíveis são destinados.

Além disso, um perfil **solicitado nunca vai além do problema** real: `Tier` eficaz
cortes na camada e perfil detectados aparece como ' Enterprise (forçado,
Limitado a avançado) ('). É assim que todos os computadores bloqueiam os seus perfis.
Foram substituídos pelo seguinte:

| Edição reactual | Perfis que pode executar | Perfis cortados |
|---|---|---|
| Principal | Principal (básico) | Pro, Educação e Empresa |
| Pro | Home e Pro (até avançado) | Educação e empresa |
| Educação | Home, Pro e Educação (até a Educação) | Empresa |
| Empresa | Todos (até Empresa) | — |

Verificar sem mudar nada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Em um computador Home, Pro ou Education a saída irá exibir 'EnterpriseReport: Não
disponível nesta edição do Windows ` y ` Tier 'cortado no topo do
Perfil.

---

## 2. Matriz do módulo

Legenda: ✅ é aplicado ou verificado; - Foi omitido.

| Módulo | Principal | Pro | Educação | Empresa | O que está ela a fazer? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filtros, cache, firewall anti-escape, Failsafe, cão de guarda, navegador DoH e `.env` ACL. |
| **Firewall Record** | — | ✅ | ✅ | ✅ | Ele ativa o registro de pacotes bloqueados em Domain / Private / Public profiles. |
| **registo DNS cliente** | — | ✅ | ✅ | ✅ | Activa o canal `Microsoft-Windows-DNS-Client/Operational` para diagnóstico. |
| **Defender na Auditoria** | — | ✅ | ✅ | ✅ | ASR, Proteção de Rede e Acesso de Pasta Controlada no modo de auditoria ****, sem bloquear aplicações. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | Verifique as políticas `.cip` ativas Não as altere. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Verifique se o status da cifra não ativa BitLocker ou gera chaves. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Verifique se as características estão disponíveis Não as coloque. |
| **AppLocker** | — | — | ✅ | ✅ | Verifique serviços e políticas não bloqueiam aplicativos. |
| **Guarda Criativa** | — | — | ✅ | ✅ | VBS / Creta guarda verificação Ele não muda o seu início. |
| **Guarda de Aplicações** | — | — | ✅ | ✅ | Verifique se o recurso está instalado Não ligue. |
| **Enterprise report** | — | — | — | ✅ | Gera `edition-hardening.report.json` com todos os estados e auditoria. |

### Por que Home não carrega módulos Pro

Não é uma limitação artificial. Windows Home não inclui editor de diretivas
local (`gpedit.msc`), AppLocker, Creative Guard, BitLocker completo, Hyper-V
Ou no Windows Sandbox. Nem aceita as regras de defesa da ASR com as mesmas
Cobre esse Pro / Enterprise. O núcleo da fortaleza não depende de nada.
Isso, então Home funciona perfeitamente com o perfil básico.

### Por que o Pro não tem um AppLocker e uma Guarda Cretal

Microsoft Reserve AppLocker e Creative Guard para **Educação e Enterprise**.
Pro tem controle de aplicativos / WDAC, BitLocker, Hyper-V, Sandbox e regras ASR / NP / CFA
Como auditoria, é por isso que o perfil dele é "avançado", não "companhia".

O Controled Folder Access também existe em casa, mas o módulo de auditoria
activado do Pro para evitar alterar o perfil básico do Home. Não activado
Modo de bloqueio sem problemas.

### O que realmente se aplica

- **Firewall Record**: altera `LogBlocked` e tamanho máximo do log. Seja
salvar o valor acima para `-Undo`.
- **registo DNS cliente**: ativa um canal de eventos. Ele está a manter o seu lugar se estivesse
para `-Undo`.
- **Defender na auditoria**: Se o Defender estiver ativo, adicione regras ASR em
`AuditMode`, proteção de rede ativada em modo de auditoria (`2`) e controlada
Acesso da pasta no modo de auditoria (`2`). **No** não bloqueia nada.
- * * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, Sandbox e
Guarda de Aplicação * *: Estou só a ler. Foi informado e o seu estado não mudou.
- **Enterprise report**: JSON com perfil, módulos aplicados, módulos
e avisos.

---

## 3. O que muda em cada questão

### Início do Windows - Perfil Básico

- Núcleo completo: DNS local, Tor, DoH, `.onion`, filtros, firewall, falha,
cão de observação, navegador DoH e credenciais ACL.
- Sem módulos de auditoria Windows.
- Esse é o melhor perfil para equipamentos domésticos: menos área de mudança e
As mesmas garantias DNS.

### Windows Pro - Perfil Avançado

- A coisa toda do Lar.
- Firewall e registro de cliente DNS para diagnosticar blocos.
- Auditoria de defesa destravada (ASR / NP / CFA).
- Aplicativo de controle / WDAC, BitLocker e verificação Hyper-V / Sandbox.

### Educação para Windows - Perfil educacional

- Toda essa coisa de Pro.
- Verificações do AppLocker, Guarda Criativa e Guarda de Aplicação.
- Útil em equipes educacionais onde já existem políticas de execução.

### Windows Enterprise - Perfil da empresa

- Toda a coisa da Educação.
- Relatório consolidado `edition-hardening.report.json`.
- Mostra o estado da auditoria avançada e de todas as capacidades.
- Não ative o AppLocker / WDAC / Creative Guard automaticamente: com uma empresa que
as políticas têm de ser implementadas com Intune / GPO e testadas anteriormente.

### Edições especiais

- **Pro para estações de trabalho**: As mesmas habilidades que o Pro para a fortaleza.
- **Pro Educação**: É tratado como profissional. AppLocker / Creative Guard estão faltando
Garantido.
- **Enterprise LTSC / IoT Enterprise**: Perfil empresarial algumas características
Opcional (Application Guard, Store) não pode ser instalado. O relatório
Reformas como `no encontrado`.
- **Windows Server**: foi detectado como Enterprise, mas o projeto foi pensado
para Windows 10 / 11 desktop. GoodbyeDPI e seus módulos não são garantidos
secretária.

---

## 4. Como é aplicado e invertido

O instalador chama automaticamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Para ver o que eu faria sem mudar nada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Se preferir instalar apenas o núcleo e não tocar no endurecimento nativo, use
`install_fortress.ps1 -SkipEditionHardening`. O instalador fácil não
defeito: No Home não existem módulos adicionais e no Pro / Enterprise eles são aplicados em
Auditoria.

Para reverter desafios para firewall, cliente DNS e Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

O status original é salvo em:

```text
C:\AdGuardHome\edition-hardening.state.json
```

O relatório legível por máquina é gravado em:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` também executa o `-Undo` automaticamente. Se alguma mudança não mudar
Ele pode ser invertido, preserva o arquivo de status para tentar novamente e avisa.

---

## 5. Tudo funciona para Ethernet?

**Sim.** O núcleo fortaleza funciona tão bem com cabo Ethernet como com
Wi-Fi. Nenhuma função dependente do adaptador sem fio:

| Componente | Unidade Ethernet |
|---|---|
| AdGuard Home | Ouça em `127.0.0.1:53` e `::1:53` Não depende da interface física. |
| Tor SOCKS5 | Ouça no tráfego `127.0.0.1:9050` passa por uma conexão ativa, seja Ethernet ou WiFi. |
| Tor DNSPort | Ouça em `127.0.0.1:5350` Resolve `.onion` sem depender da interface. |
| Anti- fuga Firewall | Bloqueia portas de saída 53 / UDP, 53 / TCP, 853 / TCP e 553 / UDP. aplicar a todas as interfaces. |
| Failsafe | Configurar adaptadores físicos ativos, incluindo Ethernet. |
| Cão de guarda | Incluir `Ethernet` na sincronização IP local se o serviço LAN for ativado. |
| GoodbyeDPI | Funciona a nível WinDivert. não distingue Ethernet do WiFi. |
| Navegador DoH | É uma directiva do navegador. Não depende da rede. |

### Como configurar o instalador Ethernet

1. Nomeado com `Get-NetAdapter` com status `Up`.
2. Exclui aqueles que parecem virtuais / Hyper-V.
3. Coloca `127.0.0.1` como um DNS IPv4 em cada adaptador físico ativo.
4. Purgar o cache do DNS.
5. Verifica a cada dois minutos e coloca `127.0.0.1` de volta se DHCP ou
Uma VPN foi transformada.

Verificação manual:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Se o adaptador Ethernet aparecer com `127.0.0.1`, o DNS está passando
força.

### Casos especiais que você precisa saber

1. **Há apenas um adaptador virtual ativado** (Hyper-V, VPN, Docker, WSL): e
O instalador exclui os virtuais. Se não há adaptador físico `Up`, nós não
Configuração do DNS automaticamente. Conecte o cabo ou configure o DNS à mão.
2. **Ethernet com portal cativo ou 802.1X**: DNS pode ficar com `127.0.0.1`
antes que eu o autentice. Se o portal não carregar, desconectar e reconectar
Failsecure irá restaurar a configuração. Você também pode correr
`COMPROBAR.cmd` para o estado.
3. **IPv6**: O instalador configura o DNS IPv4 (`127.0.0.1`). AdGuard escuta em
`::1` mas Windows não recebe `::1` como DNS IPv6 automaticamente. Uma rede
**IPv6 - apenas** deve ser adicionado manualmente:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
Em redes regulares de parada dupla, IPv4 funciona e o bloqueio de regras de firewall
DNS IPv6 diretamente para que não haja escapatória.
4. Roteador **com o seu próprio DNS**: O instalador altera o DNS * * a partir disto
PC * *, não o router. Outros dispositivos LAN continuarão usando DNS
O router. Para proteger toda a LAN, o roteador deve atingir AdGuard Home.
Está fora deste repositório.
5. **Várias cartas ao mesmo tempo** (Ethernet + WiFi): DNS são configurados em tudo
Físicos activos. Sem conflito: Todos apontam para o mesmo AdGuard local.
6. **VPN de terceiros**: Atua em adaptadores físicos. e
Adaptadores VPN virtuais estão fora. Se a VPN alterar o DNS de
Adaptador físico e AdGuard responde, Failsafe retorna para `127.0.0.1`
Porque as regras anti-fuga bloqueiam o DNS externo. Se você deseja que a VPN use
O AdGuard também configura o DNS VPN para `127.0.0.1`.

---

## 6. Perguntas rápidas

**Home perde funções de privacidade?** N.o Perder módulos nativos de endurecimento
Windows que Home não tem (AppLocker, Creative Guard, BitLocker, Hyper-V,
) mas preserva todo o DNS / Tor / firewall / falha / núcleo watchdog.

**Enterprise é mais segura para o forte?** Adicionar auditoria e visibilidade,
Acabou-se o anonimato do DNS. O anonimato depende de Tor e da configuração de
AdGuard, isso é o mesmo em todas as edições.

**AppLocker está ativado na Enterprise?** Não automaticamente. Basta verificar o seu
Situação. Ativar AppLocker sem uma política comprovada pode impedi-los de abrir programas.

**Posso usar Ethernet e WiFi de uma vez?** Sim. Ambos os adaptadores físicos ativos
aponta para `127.0.0.1` tráfego DNS local sempre chega ao AdGuard.

**Do Watchdog muda o IP do `bind_hosts` se a rede mudar?** Só se adicionado
Uma LAN IP para `bind_hosts` em `AdGuardHome.yaml`. Por padrão, o modelo escuta
somente no loopback e não requer sincronização IP.
