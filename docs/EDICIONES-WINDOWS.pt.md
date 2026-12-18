# Compatibilidade por edição do Windows e por Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Este documento explica quais módulos da fortaleza são habilitados no **Windows Home,
Pro, Education e Enterprise**, o que é ignorado em cada edição e se
tudo funciona quando a máquina está conectada via **cabo Ethernet** em vez de
Wi-Fi.

> **Resumo:** o núcleo de DNS/Tor/firewall/failsafe/watchdog é idêntico em todas as
> edições. O que muda é o hardening nativo do Windows que pode ser adicionado por cima.
> O Home permanece no perfil básico; Pro, Education e Enterprise adicionam módulos de auditoria
> e verificações, nunca bloqueio automático de aplicativos.

---

## 1. Como a edição é detectada

O instalador lê a edição real no registro do Windows e calcula um
perfil:

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

A detecção usa:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` e `UBR`
- `[Environment]::Is64BitOperatingSystem`

Edições reconhecidas:

| Edição do Windows | EditionID habitual | Perfil | Tier |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, etc. | Enterprise | 4 (não suportado oficialmente) |
| Edição desconhecida | — | Home (mínimo) | 1 |

`Windows 10` e `Windows 11` são distinguidos pela compilação (`22000` ou superior é
Windows 11). A versão (`22H2`, `23H2`, `24H2`, `26H2`...) é exibida, mas não
altera o perfil: o que prevalece é a edição e as capacidades reais do
sistema.

### Forçar um perfil

Um perfil específico pode ser solicitado para testes ou para uma instalação controlada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forçar **não inventa capacidades**: se um Windows Home for forçado para
Enterprise, os módulos que o Home não suporta continuarão sendo ignorados. O perfil
forçado apenas decide quais módulos disponíveis serão tentados.

Além disso, um perfil solicitado **nunca excede a edição real**: o
`Tier` efetivo é reduzido para o nível detectado e o perfil é exibido como
`Enterprise (forced, limited to Advanced)`. Dessa forma, cada máquina bloqueia os
perfis que não lhe pertencem, mesmo que a opção seja passada manualmente:

| Edição real | Perfis que pode executar | Perfis que são reduzidos |
|---|---|---|
| Home | Home (Básico) | Pro, Education e Enterprise |
| Pro | Home e Pro (até Avançado) | Education e Enterprise |
| Education | Home, Pro e Education (até Education) | Enterprise |
| Enterprise | Todos (até Enterprise) | — |

Para verificar sem alterar nada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Em uma máquina Home, Pro ou Education, a saída mostrará
`EnterpriseReport: Not available on this Windows edition` e um `Tier` reduzido no
cabeçalho do perfil.

---

## 2. Matriz de módulos

Legenda: ✅ aplicado ou verificado; — ignorado.

| Módulo | Home | Pro | Education | Enterprise | O que faz |
|---|:---:|:---:|:---:|:---:|---|
| **Núcleo DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, filtros, cache, firewall antivazamento, failsafe, watchdog, DoH do navegador e ACL de `.env`. |
| **Registro de firewall** | — | ✅ | ✅ | ✅ | Habilita o registro de pacotes bloqueados nos perfis Domain/Private/Public. |
| **Registro do DNS Client** | — | ✅ | ✅ | ✅ | Habilita o canal `Microsoft-Windows-DNS-Client/Operational` para diagnósticos. |
| **Defender em auditoria** | — | ✅ | ✅ | ✅ | ASR, Network Protection e Controlled Folder Access em modo de **auditoria**, sem bloquear aplicativos. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Verifica políticas `.cip` ativas; não as modifica. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Verifica o estado da criptografia; não habilita o BitLocker nem gera chaves. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Verifica se os recursos estão disponíveis; não os instala. |
| **AppLocker** | — | — | ✅ | ✅ | Verifica o serviço e as políticas; não bloqueia aplicativos. |
| **Credential Guard** | — | — | ✅ | ✅ | Verifica VBS/Credential Guard; não altera a inicialização. |
| **Application Guard** | — | — | ✅ | ✅ | Verifica se o recurso está instalado; não o habilita. |
| **Relatório Enterprise** | — | — | — | ✅ | Gera `edition-hardening.report.json` com todos os estados e a auditoria. |

### Por que o Home não inclui os módulos do Pro

Não se trata de uma limitação artificial: o Windows Home não inclui o editor de Política
de Grupo local (`gpedit.msc`), AppLocker, Credential Guard, BitLocker completo, Hyper-V
ou Windows Sandbox. Tampouco oferece suporte às regras ASR do Defender com a mesma
cobertura que o Pro/Enterprise. O núcleo da fortaleza não depende de nada disso, portanto o Home
funciona perfeitamente com o perfil básico.

### Por que o Pro não inclui AppLocker ou Credential Guard

A Microsoft reserva o AppLocker e o Credential Guard para o **Education e
Enterprise**. O Pro possui App Control/WDAC, BitLocker, Hyper-V, Sandbox e as
regras ASR/NP/CFA em auditoria; é por isso que seu perfil é "Avançado", e não
"Enterprise".

O Controlled Folder Access também existe no Home, mas o módulo de auditoria é habilitado a partir
do Pro para não alterar o perfil básico do Home. Ele não é habilitado em modo de bloqueio
em nenhuma edição.

### O que é realmente aplicado

- **Registro de firewall**: altera `LogBlocked` e o tamanho máximo do log. O valor
  anterior é salvo para `-Undo`.
- **Registro do DNS Client**: habilita um canal de eventos. Se estava ativo ou não é salvo
  para `-Undo`.
- **Defender em auditoria**: se o Defender estiver ativo, adiciona regras ASR em `AuditMode`,
  habilita o Network Protection em modo de auditoria (`2`) e o Controlled Folder Access em
  modo de auditoria (`2`). Ele **não** coloca nada em modo de bloqueio.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox e
  Application Guard**: somente leitura. Seu estado é relatado e não é alterado.
- **Relatório Enterprise**: JSON com o perfil, módulos aplicados, módulos ignorados,
  leituras e avisos.

---

## 3. O que muda em cada edição

### Windows Home — Perfil básico

- Núcleo completo: DNS local, Tor, DoH, `.onion`, filtros, firewall, failsafe, watchdog,
  DoH do navegador e ACL de credenciais.
- Sem módulos de auditoria do Windows.
- É o perfil recomendado para máquinas domésticas: menor superfície de alteração e as mesmas
  garantias de DNS.

### Windows Pro — Perfil avançado

- Tudo o que está no Home.
- Registro de firewall e do cliente DNS para diagnosticar bloqueios.
- Auditoria do Defender (ASR/NP/CFA) sem bloqueio.
- Verificações de App Control/WDAC, BitLocker e Hyper-V/Sandbox.

### Windows Education — Perfil Education

- Tudo o que está no Pro.
- Verificações de AppLocker, Credential Guard e Application Guard.
- Útil em máquinas educacionais que já possuem políticas de aplicativos.

### Windows Enterprise — Perfil Enterprise

- Tudo o que está no Education.
- Relatório consolidado `edition-hardening.report.json`.
- Mostra o estado da auditoria avançada e de cada capacidade.
- Não habilita AppLocker/WDAC/Credential Guard automaticamente: em uma empresa essas
  políticas devem ser implantadas com Intune/GPO e testadas primeiro.

### Edições especiais

- **Pro for Workstations**: mesmas capacidades que o Pro para a fortaleza.
- **Pro Education**: tratado como Pro; AppLocker/Credential Guard não são garantidos.
- **Enterprise LTSC / IoT Enterprise**: perfil Enterprise; alguns recursos opcionais
  (Application Guard, Store) podem não estar instalados. O relatório reflete isso como
  `not found`.
- **Windows Server**: detectado como Enterprise, mas o projeto foi projetado para
  Windows 10/11 desktop. O GoodbyeDPI e os módulos de desktop não são garantidos.

---

## 4. Como é aplicado e revertido

O instalador chama automaticamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Para ver o que ele faria sem alterar nada:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Se você preferir instalar apenas o núcleo e não tocar no hardening nativo, use
`install_fortress.ps1 -SkipEditionHardening`. O instalador fácil não faz isso
por padrão: no Home não há módulos adicionais e no Pro/Enterprise eles são
aplicados em modo de auditoria.

Para reverter as alterações de firewall, DNS Client e Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

O estado original é salvo em:

```text
C:\AdGuardHome\edition-hardening.state.json
```

O relatório legível por máquina é salvo em:

```text
C:\AdGuardHome\edition-hardening.report.json
```

O `DESINSTALAR.cmd` também executa `-Undo` automaticamente. Se alguma alteração não puder ser
revertida, ele mantém o arquivo de estado para tentar novamente e exibe um aviso.

---

## 5. Tudo funciona por Ethernet?

**Sim.** O núcleo da fortaleza funciona da mesma forma por cabo Ethernet e por Wi-Fi. Nenhum
recurso depende do adaptador sem fio:

| Componente | Dependência de Ethernet |
|---|---|
| AdGuard Home | Escuta em `127.0.0.1:53` e `::1:53`; não depende da interface física. |
| Tor SOCKS5 | Escuta em `127.0.0.1:9050`; o tráfego sai pela conexão ativa, seja Ethernet ou Wi-Fi. |
| Tor DNSPort | Escuta em `127.0.0.1:5350`; resolve `.onion` sem depender da interface. |
| Firewall antivazamento | Bloqueia as portas de saída 53/UDP, 53/TCP, 853/TCP e 5353/UDP; aplica-se a todas as interfaces. |
| Failsafe | Configura os adaptadores físicos ativos, Ethernet incluída. |
| Watchdog | Inclui `Ethernet` na sincronização de IP local se o serviço LAN estiver habilitado. |
| GoodbyeDPI | Funciona no nível do WinDivert; não distingue Ethernet de Wi-Fi. |
| DoH do navegador | É uma política do navegador; não depende da rede. |

### Como o instalador configura a Ethernet

1. Enumera os adaptadores com `Get-NetAdapter` cujo estado é `Up`.
2. Exclui os que parecem virtuais/Hyper-V.
3. Define `127.0.0.1` como DNS IPv4 em cada adaptador físico ativo.
4. Limpa o cache de DNS.
5. O failsafe verifica a cada dois minutos e define `127.0.0.1` novamente caso o DHCP ou uma VPN
   o tenha alterado.

Verificação manual:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Se o adaptador Ethernet aparecer com `127.0.0.1`, o DNS está passando pela
fortaleza.

### Casos especiais que você deve conhecer

1. **Apenas um adaptador virtual está ativo** (Hyper-V, VPN, Docker, WSL): o instalador
   exclui os virtuais. Se não houver nenhum adaptador físico `Up`, o DNS não é
   configurado automaticamente. Conecte o cabo ou configure o DNS manualmente.
2. **Ethernet com portal cativo ou 802.1X**: o DNS pode ser definido como `127.0.0.1`
   antes de você se autenticar. Se o portal não carregar, desconecte e reconecte;
   o failsafe restaurará a configuração. Você também pode executar `COMPROBAR.cmd` para
   ver o estado.
3. **IPv6**: o instalador configura o DNS IPv4 (`127.0.0.1`). O AdGuard escuta em
   `::1`, mas o Windows não recebe `::1` como DNS IPv6 automaticamente. Em uma rede
   **somente IPv6** você deve adicioná-lo manualmente:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   Em redes dual-stack normais o IPv4 funciona e as regras de firewall bloqueiam o
   DNS IPv6 direto para que não haja vazamento.
4. **Roteador distribuindo seu próprio DNS**: o instalador altera o DNS **deste
   PC**, não o do roteador. Outros dispositivos da LAN continuarão usando o DNS do roteador. Para
   proteger toda a LAN, o roteador deve apontar para o AdGuard Home; isso está fora do escopo
   deste repositório.
5. **Várias placas ao mesmo tempo** (Ethernet + Wi-Fi): o DNS é configurado em todas as
   físicas ativas. Não há conflito: todas apontam para o mesmo AdGuard local.
6. **VPN de terceiros**: o failsafe atua nos adaptadores físicos; os adaptadores
   virtuais da VPN ficam de fora. Se a VPN alterar o DNS do adaptador físico e o AdGuard
   responder, o failsafe o retorna para `127.0.0.1` porque as regras antivazamento bloqueiam
   DNS externo. Se você quiser que a VPN use o AdGuard, defina também o DNS da VPN como
   `127.0.0.1`.

---

## 6. Perguntas rápidas

**O Home perde recursos de privacidade?** Não. Ele perde módulos nativos de hardening do Windows
que o Home não possui (AppLocker, Credential Guard, BitLocker, Hyper-V, etc.), mas
mantém todo o núcleo de DNS/Tor/firewall/failsafe/watchdog.

**O Enterprise é mais seguro para a fortaleza?** Ele adiciona auditoria e visibilidade, não
mais anonimato de DNS. O anonimato depende do Tor e da configuração do AdGuard,
que é a mesma em todas as edições.

**O AppLocker é habilitado no Enterprise?** Não automaticamente. Apenas o seu estado é
verificado. Habilitar o AppLocker sem uma política testada pode impedir que programas
abram.

**Posso usar Ethernet e Wi-Fi ao mesmo tempo?** Sim. Ambos os adaptadores físicos ativos
apontam para `127.0.0.1`; o tráfego de DNS local sempre chega ao AdGuard.

**O watchdog altera o IP de `bind_hosts` se eu mudar de rede?** Apenas se você
adicionou um IP de LAN ao `bind_hosts` em `AdGuardHome.yaml`. Por padrão, o modelo
escuta apenas em loopback e não precisa de sincronização de IP.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
