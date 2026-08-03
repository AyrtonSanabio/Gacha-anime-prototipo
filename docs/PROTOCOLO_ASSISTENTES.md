# Protocolo entre assistentes — gacha-cliente-prototipo

> Dois assistentes trabalham neste projeto: **Codex/ChatGPT** e **Claude**. Este
> documento existe porque trabalho já foi perdido e refeito entre sessões. Ele é
> versionado de propósito: vale para os dois e sobrevive à troca de contexto.

## O incidente que originou este documento (2026-07-29)

Claude abriu uma sessão sem consultar o Git e passou horas "descobrindo" bugs e
implementando features que o Codex **já tinha feito e commitado** no dia anterior
(commit `8484c8b`, 28/07 15:27): `ui.pullSuspense`, o índice `_byId` do
`CharacterData.getById`, a otimização `lastSavedBody` do `persistence.lua` e o
módulo `logic/OfflineRewards.lua` inteiro — este último foi **sobrescrito** por
ser tratado como arquivo novo, quando já era rastreado.

Custo: uma sessão inteira desperdiçada e uma regressão introduzida (ver regra 4).
Um `git status` na primeira mensagem teria evitado tudo.

## As 3 regras

### 1. Toda sessão começa lendo o Git

Antes de editar **qualquer** arquivo:

```
git status
git log --oneline -10
```

Se um arquivo que você pretende criar já aparece em `git ls-files`, ele existe —
leia antes de escrever. Nunca trate um arquivo como novo sem confirmar.

### 2. Quem termina, commita

Não deixe a árvore suja para o outro tropeçar. Commits pequenos e frequentes.
Sem isso, `git status` vira uma mistura ilegível dos dois e ninguém sabe o que é
de quem sem arqueologia.

Ao terminar, registre também no changelog de `A:/DevManager/projects.json`
(regra 7 do `REGRAS_DO_PROJETO.md`) — é o canal de contexto compartilhado.

### 3. Zona de perigo: commit imediato

Estes arquivos são inevitavelmente compartilhados. Quem tocar neles **commita na
hora** e anota no changelog:

- `cliente/src/app/views/BattleScene.lua`
- `cliente/src/app/views/MainScene.lua`
- `cliente/src/app/shared_state.lua`
- `cliente/src/app/ui.lua`

Foi num deles (`MainScene.lua`) que o bloco de renda offline acabou duplicado.

## Divisão de áreas

Não há território limpo — os commits do Codex tocam praticamente todo o cliente.
O que existe é especialização real, e ela já vinha acontecendo sozinha:

| Área | Dono | Contexto acumulado |
|---|---|---|
| Animação de combate, timeline por quadro, áudio sincronizado, Oficina de Batalha, pipeline de frames e assets | **Codex** | 77 personagens com áudio auditado quadro a quadro, 231 ações |
| Lógica de jogo, economia/gacha, progressão, persistência, integridade do save, suíte de validação | **Claude** | 27 grupos de teste em `tools/validate_game.py`, auditoria de bugs |

Regra prática: **Codex constrói a apresentação do combate; Claude mexe nos
sistemas por trás.** Ao precisar entrar na área do outro, avise no changelog.

## Armadilhas conhecidas — NÃO "limpe" isto

### `persistence.lua`: o caminho do save é fixo DE PROPÓSITO

```lua
local FORCED_SAVE_DIR = "C:/Users/admin/AppData/Local/HelloLua/"
```

Parece hardcoded a ser removido. **Não é.** O Cocos Code IDE roda o jogo por um
simulador que grava numa pasta própria, variável entre execuções e não
localizável no disco (changelog 21/07, "UNLOCK RESOLVIDO"). Forçar o caminho é o
único jeito de o jogo sempre abrir a mesma conta.

Em 29/07 Claude trocou isso por `os.getenv("LOCALAPPDATA")` tentando "tirar o
hardcoded". Se essa variável não existir dentro do runtime Lua do Cocos, o jogo
cai na pasta do simulador e o jogador perde a conta. Revertido no mesmo dia.

### Aplicativos empacotados virtualizam o caminho do save

O aplicativo Claude instalado pela Microsoft Store virtualiza o caminho
`C:/Users/admin/AppData/Local/HelloLua/` para:

```
C:/Users/admin/AppData/Local/Packages/Claude_pzs8sxrjxfjjc/LocalCache/Local/HelloLua/
```

Um jogo iniciado pelo Claude pode, portanto, enxergar uma conta diferente do
mesmo executável iniciado pelo DevManager. Em 29/07 isso produziu a assimetria
`AYRTON/264` no Claude e `Capitão/16` no DevManager. Antes de diagnosticar uma
falha de código, compare os dois arquivos de save e restaure a cópia correta no
caminho público usado pelo DevManager. Nunca conclua que os caminhos são iguais
apenas porque a string exibida no log é a mesma.

### `BattleConfig.initialSp`

Se estiver em 90, é modo de TESTE (ultimate na rodada 2), não balanceamento.

## Antes de dar a tarefa por pronta

```
python tools/validate_game.py
```

Deve terminar em `VALIDAÇÃO COMPLETA: OK`. Se você alterou comportamento,
adicione ou ajuste o grupo de teste correspondente — vários bugs desta base só
foram pegos porque a suíte cobria o contrato, não a implementação.

## Estado do Git

Não registre aqui quantidade de commits ou hash atual: esses dados envelhecem no
mesmo dia. Consulte sempre `git status` e `git log --oneline -10`.

- Repositório: `A:/Projetos/gacha-cliente-prototipo`, branch `master`.
- O remoto `origin` aponta para um repositório privado.
- `cliente/res/` fica fora pelo `.gitignore`; código, docs e ferramentas são
  versionados.
- A arquitetura vigente está em `docs/ARCHITECTURE.md`.
