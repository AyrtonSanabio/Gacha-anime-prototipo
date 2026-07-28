# Documento Tecnico de Arquitetura de Software

## Projeto

**Nome:** gacha-cliente-prototipo  
**Caminho analisado:** `A:\Projetos\gacha-cliente-prototipo`  
**Tipo:** prototipo de cliente para jogo gacha  
**Estado atual:** cliente local mockado, sem backend real e sem persistencia entre sessoes

## 1. Visao Geral

O projeto e um prototipo de jogo gacha construido sobre **Cocos2d-x 3.5 com Lua**. A aplicacao roda localmente no Windows por meio de um runtime Win32 ja empacotado, usando `HelloLua.exe` como executavel principal.

A arquitetura atual prioriza velocidade de iteracao visual e funcional: as telas sao implementadas diretamente em Lua, os assets ficam organizados em pastas de recursos, e o estado do jogador e mantido em memoria por um modulo compartilhado.

Nao ha servidor real, banco de dados, autenticacao, protocolo de rede ou persistencia em arquivo neste momento. O arquivo `shared_state.lua` funciona como uma simulacao local do estado que futuramente poderia vir de um backend.

## 2. Stack Tecnica

| Area | Tecnologia |
|---|---|
| Engine | Cocos2d-x 3.5 |
| Linguagem principal | Lua 5.1 |
| Runtime nativo | C++ / Win32 |
| Framework de app | `cc.load("mvc").AppBase` e `ViewBase` |
| Plataforma atual | Windows |
| Resolucao base | 960x640, landscape |
| Assets visuais | PNG/JPG |
| Audio | MP3/WAV |
| Build nativo | Visual Studio, MSVC v143, Windows SDK 10 |

## 3. Estrutura De Diretorios

```text
A:\Projetos\gacha-cliente-prototipo
├── cliente
│   ├── src
│   │   ├── main.lua
│   │   ├── config.lua
│   │   ├── app
│   │   │   ├── MyApp.lua
│   │   │   ├── shared_state.lua
│   │   │   ├── items.lua
│   │   │   ├── music.lua
│   │   │   ├── views
│   │   │   ├── logic
│   │   │   └── models
│   │   ├── cocos
│   │   └── packages
│   ├── res
│   │   ├── hud
│   │   └── sounds
│   ├── runtime
│   │   └── win32
│   └── frameworks
│       └── runtime-src
├── assets_sliced
├── cocos2d-x-3.5
├── _arquivos_nao_usados
├── run.bat
├── REGRAS_DO_PROJETO.md
└── PLANO_FASE_6.md
```

## 4. Entrada Da Aplicacao

O ponto de entrada Lua e:

```text
cliente/src/main.lua
```

Responsabilidades principais:

- Desabilitar notificacoes de popup do Cocos.
- Registrar os caminhos de busca `src/` e `res/`.
- Carregar `config.lua`.
- Carregar `cocos.init`.
- Criar a aplicacao via `app.MyApp`.
- Iniciar a primeira cena.

Fluxo simplificado:

```text
HelloLua.exe
  -> src/main.lua
  -> config.lua
  -> cocos.init
  -> app.MyApp:create()
  -> AppBase:run("MainScene")
```

O lancador principal do projeto e:

```text
run.bat
```

Ele muda o diretorio atual para `cliente\runtime\win32` e executa `HelloLua.exe`.

## 5. Arquitetura Em Camadas

### 5.1 Runtime E Engine

Camada formada por Cocos2d-x, bibliotecas nativas, bindings Lua e executavel Win32.

Diretorios principais:

```text
cocos2d-x-3.5
cliente/frameworks
cliente/runtime/win32
```

Responsabilidades:

- Criar janela.
- Renderizar sprites, labels, menus e cenas.
- Processar input.
- Tocar musicas e efeitos.
- Expor APIs Cocos para Lua.
- Carregar recursos de `src/` e `res/`.

### 5.2 Bootstrap Da Aplicacao

Arquivos principais:

```text
cliente/src/main.lua
cliente/src/config.lua
cliente/src/app/MyApp.lua
```

Responsabilidades:

- Inicializar paths.
- Inicializar framework Cocos.
- Configurar aplicacao MVC.
- Pre-carregar som de clique.
- Iniciar cena inicial.

### 5.3 Views / Scenes

As telas ficam em:

```text
cliente/src/app/views
```

Cada tela e uma classe Lua baseada em `cc.load("mvc").ViewBase`.

Principais cenas identificadas:

| Cena | Responsabilidade |
|---|---|
| `MainScene.lua` | Hub principal do jogo |
| `LoginScene.lua` | Tela de login mockada |
| `RecruitScene.lua` | Sistema de summon/gacha |
| `BattleScene.lua` | Combate |
| `RosterScene.lua` | Lista de personagens |
| `CharacterDetailScene.lua` | Detalhe do personagem |
| `FormationScene.lua` | Formacao de equipe |
| `ShopScene.lua` | Loja |
| `InventoryScene.lua` | Inventario |
| `EquipmentScene.lua` | Equipamentos e upgrades |
| `GuildScene.lua` | Sistemas de guilda |
| `EventsScene.lua` | Login diario e tarefas |
| `FriendsScene.lua` | Amigos e presentes |
| `MailScene.lua` | Correio |
| `ChatScene.lua` | Chat mockado |
| `RankingScene.lua` | Ranking |
| `SettingsScene.lua` | Musica, volume, mute e background |

Padrao comum das cenas:

- Criam UI programaticamente em Lua.
- Usam helpers locais como `label`, `icon`, `toast` e `playClick`.
- Leem e alteram `shared_state.lua`.
- Chamam modulos de logica pura quando necessario.
- Navegam para outras cenas via `self:getApp():enterScene("NomeDaScene")`.

### 5.4 Estado Compartilhado

Arquivo:

```text
cliente/src/app/shared_state.lua
```

Este modulo centraliza o estado vivo da sessao.

Contem:

- Personagem selecionado.
- Moedas do jogador.
- Estado de pity do gacha.
- Equipamentos.
- Guilda.
- Eventos.
- Correio.
- Amigos.
- Chat.
- Configuracoes.
- Formacao.
- Inventario.

Exemplo conceitual:

```text
shared_state
├── playerCurrency
├── gachaPity
├── equipment
├── guild
├── events
├── mail
├── friends
├── chat
├── settings
├── formation
└── inventory
```

Esse estado nao e salvo em disco. Ao fechar e reabrir o jogo, os valores voltam ao estado inicial definido no proprio arquivo.

### 5.5 Logica De Dominio

Os modulos de regras ficam em:

```text
cliente/src/app/logic
```

Modulos principais:

| Modulo | Responsabilidade |
|---|---|
| `CharacterData.lua` | Dados de personagens, stats, scaling de NPC |
| `DamageFormula.lua` | Calculo de dano, critico, bloqueio e efeitos |
| `Economy.lua` | Gacha, pity, custos de pull e critico |
| `Equipment.lua` | Tiers, awaken, bonus e custo de upgrade |
| `Guild.lua` | Dungeon, renda, red envelope e guerra |

Esses arquivos sao a parte mais proxima de uma camada de dominio. Eles tendem a ser menos dependentes da engine e podem ser testados de forma mais isolada.

### 5.6 Catalogos Compartilhados

Arquivos:

```text
cliente/src/app/items.lua
cliente/src/app/music.lua
```

`items.lua` define itens usados pela loja e pelo inventario.

`music.lua` define:

- Faixas de musica do hub.
- Backgrounds selecionaveis.
- Funcoes para obter a musica e o background atuais com base em `shared_state.settings`.

### 5.7 Assets

Pastas principais:

```text
cliente/res/hud
cliente/res/sounds
assets_sliced
```

`cliente/res/hud` contem imagens usadas pela UI, fundos, icones, retratos, botoes e placeholders.

`cliente/res/sounds` contem musicas e efeitos sonoros.

`assets_sliced` parece funcionar como area auxiliar de preparacao/importacao de assets.

## 6. Fluxo De Dados

O fluxo dominante e:

```text
Usuario interage com cena
  -> Cena executa callback
  -> Cena le shared_state
  -> Cena chama modulo de logic, quando necessario
  -> Modulo retorna resultado calculado
  -> Cena atualiza shared_state
  -> Cena atualiza UI e toca audio
```

Exemplo: compra na loja

```text
ShopScene
  -> le shared.playerCurrency
  -> valida preco do item
  -> decrementa moeda
  -> incrementa shared.inventory[item]
  -> atualiza labels de moeda
  -> toca sfx_coin
```

Exemplo: summon

```text
RecruitScene
  -> le diamonds e pity
  -> chama Economy.rollGacha
  -> atualiza diamonds
  -> atualiza shared.gachaPity
  -> incrementa progresso de evento
  -> mostra resultado visual
```

Exemplo: batalha

```text
BattleScene
  -> monta combatentes
  -> calcula bonus de equipamento
  -> chama DamageFormula
  -> atualiza HP local
  -> incrementa taskProgress.battlesFought
  -> toca sfx_victory ou sfx_defeat
```

## 7. Navegacao Entre Telas

A navegacao e direta, feita dentro das cenas:

```lua
self:getApp():enterScene("SettingsScene")
self:getApp():enterScene("RecruitScene")
self:getApp():enterScene("BattleScene")
```

Nao ha roteador separado. O hub principal, `MainScene`, concentra boa parte dos atalhos para as demais areas do jogo.

## 8. Audio

O projeto usa o modulo `audio` do framework Cocos.

Padroes identificados:

- Clique de botao: `sounds/btn_click.mp3`
- Musica do hub: `require("app.music").currentHubTrack()`
- Musica de batalha: `sounds/bgm_battle.mp3`
- Efeitos de economia: `sounds/sfx_coin.mp3`
- Efeitos de gacha: `sfx_recruit_pull`, `sfx_recruit_rare`, `sfx_recruit_common`
- Efeitos de combate: `sfx_attack`, `sfx_victory`, `sfx_defeat`

`SettingsScene` altera volumes e mute usando:

```text
audio.setMusicVolume
audio.setSoundsVolume
audio.playMusic
```

As configuracoes ficam em:

```text
shared_state.settings
```

## 9. Build E Runtime

O projeto possui runtime Win32 ja gerado:

```text
cliente/runtime/win32/HelloLua.exe
```

O projeto nativo esta em:

```text
cliente/frameworks/runtime-src/proj.win32
```

Arquivos relevantes:

```text
HelloLua.sln
HelloLua.vcxproj
SimulatorWin.cpp
main.cpp
```

Configuracao global de build:

```text
Directory.Build.props
```

Configuracoes identificadas:

- `PlatformToolset`: `v143`
- `WindowsTargetPlatformVersion`: `10.0`
- Dependencia adicional de linker: `legacy_stdio_definitions.lib`

## 10. Persistencia E Backend

Estado atual:

- Sem backend.
- Sem API.
- Sem login real.
- Sem banco de dados.
- Sem save local.
- Sem sincronizacao remota.

O arquivo `shared_state.lua` representa um backend mockado em memoria.

Implicacao:

```text
Fechou o jogo -> perdeu progresso da sessao -> reabre com estado inicial fixo.
```

## 11. Qualidade E Testabilidade

Pontos positivos:

- Separacao razoavel entre UI e logica de dominio.
- Modulos de `logic` sao candidatos naturais a testes unitarios.
- Estado do prototipo esta centralizado em um unico modulo.
- Assets e sons estao em estrutura previsivel.
- O runtime usa junctions para `src` e `res`, permitindo iteracao rapida.

Pontos de atencao:

- Muitas cenas repetem helpers locais.
- UI e regras de apresentacao estao fortemente acopladas as cenas.
- Estado global pode gerar efeitos colaterais dificeis de rastrear.
- Nao ha persistencia.
- Nao ha testes automatizados aparentes.
- Nao ha camada de servico para simular contratos futuros com backend.
- Balanceamento ainda esta espalhado entre modulos Lua e estado inicial.

## 12. Riscos Arquiteturais

| Risco | Impacto |
|---|---|
| Estado global mutavel | Bugs entre telas podem ficar dificeis de diagnosticar |
| Falta de persistencia | Progresso nao sobrevive ao fechamento do app |
| Navegacao direta por string | Renomear cenas pode quebrar fluxo silenciosamente |
| UI manual em cada cena | Dificulta padronizacao visual e manutencao |
| Ausencia de testes | Regressao em formulas/economia pode passar despercebida |
| Backend ausente | Contratos reais de dados ainda nao foram validados |

## 13. Recomendacoes Tecnicas

### Curto prazo

1. Criar um modulo comum de UI para `label`, `icon`, `toast`, botoes e barras.
2. Criar uma camada `services` para encapsular operacoes em `shared_state`.
3. Adicionar save/load local simples para settings, inventario, moedas e progresso.
4. Criar um modo dev para escolher cena inicial sem editar `main.lua`.
5. Versionar o projeto com Git.

### Medio prazo

1. Separar dados de balanceamento em arquivos externos.
2. Criar testes automatizados para `logic/*.lua`.
3. Definir contratos de dados para futuro backend.
4. Substituir mutacoes diretas de `shared_state` por funcoes controladas.
5. Criar componentes reutilizaveis de tela, como header, resource bar, back button e modal.

### Longo prazo

1. Implementar backend real ou mock server local.
2. Criar persistencia de conta.
3. Adicionar pipeline de build.
4. Automatizar validacao de assets.
5. Formalizar arquitetura de features por dominio: gacha, batalha, inventario, personagem, loja, eventos e guilda.

## 14. Diagrama De Arquitetura

```mermaid
flowchart TD
    A["HelloLua.exe"] --> B["src/main.lua"]
    B --> C["config.lua"]
    B --> D["cocos.init"]
    B --> E["app.MyApp"]
    E --> F["MainScene"]

    F --> G["Views / Scenes"]
    G --> H["shared_state.lua"]
    G --> I["logic/*.lua"]
    G --> J["items.lua / music.lua"]
    G --> K["res/hud"]
    G --> L["res/sounds"]

    I --> H
    J --> H

    M["Cocos2d-x Runtime"] --> A
    M --> G
    M --> K
    M --> L
```

## 15. Conclusao

O projeto possui uma arquitetura adequada para um prototipo de cliente gacha: simples, rapida de alterar e organizada o suficiente para suportar varias telas e sistemas mockados.

A divisao atual entre `views`, `logic`, `shared_state`, `items`, `music` e `res` ja oferece uma base compreensivel. O principal ponto tecnico a evoluir e transformar o estado global e as chamadas diretas das cenas em camadas mais formais, preparando o projeto para persistencia, testes e eventual backend real.

