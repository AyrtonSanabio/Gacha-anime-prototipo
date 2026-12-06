# Arquitetura canonica

Este documento define a direcao atual do cliente. Relatorios com data registram
decisoes historicas, mas nao substituem estes contratos.

## Fluxo de dependencias

```text
views --------------------> services -----------------> repository -> persistence
  |                            |
  +--> ui / battle             +----------------------> logic
  |       |
  |       +-------------------------------------------> logic
  |
  +--> characters.CharacterRegistry -----------------> catalogs + legacy adapters

tools/validation ------------------------------------> public module contracts
```

Dependencias apontam para baixo. Modulos em `logic`, `characters`, `services` e
`battle` nunca carregam uma cena de `app.views`.

## Camadas

### Dados e personagens

- `app/characters/CharacterRegistry.lua`: leitura canonica de um personagem.
- `app/services/CharacterCollectionService.lua`: mutacoes da colecao do jogador.
- `app/characters/KitCatalog.lua`: definicoes estaticas de habilidades.
- `app/characters/CharacterStatusCatalog.lua`: metadados de status.
- `app/characters/CharacterKitUtils.lua`: operacoes reutilizaveis dos kits.
- `app/characters/CharacterDamageRules.lua`: regras especiais do caminho de dano.
- `app/logic/CharacterData.lua`: formulas e compatibilidade do roster legado.
- `app/logic/CharacterKits.lua`: executor de ganchos especiais em combate.
- `app/characters/CharacterTurnHooks.lua`: custos, regeneracao e expiracao por unidade.
- `app/characters/CharacterTeamReactions.lua`: reacoes coletivas depois de cada acao.

Uma tela nova consulta `CharacterRegistry`; ela nao remonta identidade, kit,
audio, rig e limites de arte com cinco imports independentes. Listas usam
`roster`, `identity` e `byAnime`; detalhes usam `get`. Posse e concessao passam
por `CharacterCollectionService`.

### Logica de dominio

`app/logic` contem formulas e regras sem conhecimento de cenas. A logica recebe
dados por argumento e retorna dados ou eventos. Ela nao navega, nao desenha e
nao persiste diretamente.

### Servicos de aplicacao

`app/services` coordena operacoes que atravessam estado e dominio.
`StateService.lua` e a unica porta nova para commit, saldo, gasto e transacao de
moeda. Views nao chamam `shared.save()` nem atribuem saldo diretamente.

`StateService.transaction` usa `UnitOfWork`: recusa, excecao e falha de save
restauram tabelas/referencias. Saves intermediarios sao retidos; callbacks nao
fazem I/O externo proprio.

`PlayerStateRepository` recebe storage, schema e relogio. `PersistentStateKeys`
preserva o formato do save. `SessionState` separa navegacao/selecao e oferece
ponte para consumidores legados de shared_state. O caminho fixo do save segue
no adaptador persistence, sem alteracao.

`BattleResultService` coordena uma transacao, sem conhecer textos. As seis
estrategias em `battle/modes` definem premios e preparacao especifica; o registro
permite substituicao por construcao. `BattleResultPresenter` formata o resultado.
Coeficientes continuam em `BattleConfig`.

### Apresentacao

- `app/views`: composicao de cenas e entrada do usuario.
- `app/ui.lua`: fachada de compatibilidade dos componentes visuais.
- `app/ui/AssetLoader.lua`: carregamento seguro de texturas e sprites.
- `app/ui/Navigation.lua`: navegacao, transicoes e barras de topo.
- `app/battle`: componentes visuais e montagem da apresentacao de batalha.

Uma view pode orquestrar modulos, mas regras de negocio novas devem sair dela.
`BattleStatusRenderer` desenha marcas/chips; `BattleStatusPresentation` decide
prioridade, contagem e icones sem engine. A cena nao duplica essas regras.

### Infraestrutura

`app/persistence.lua`, manifests gerados e assets sao infraestrutura. O caminho
fixo `C:/Users/admin/AppData/Local/HelloLua/` e um contrato do simulador e nao
deve ser convertido para uma variavel de ambiente.

## Fluxos principais

### Personagem

```text
roster_data + CharacterData + KitCatalog + audio/rig/art bounds
                              |
                              v
                    CharacterRegistry.get(id)
                              |
                              v
                         view / battle
```

### Alteracao de estado

```text
view -> StateService / UnitOfWork -> PlayerStateRepository -> persistence
```

Uma operacao de compra deve validar e debitar dentro de uma transacao do
servico, e somente depois atualizar a interface.

### Combate

```text
BattleSessionFactory -> BattleModeRegistry + equipes/atributos
BattleTurnController (FSM) -> BattleChoiceController -> Combat.execute(command)
Combat -> CharacterKits -> CharacterBehaviorRegistry / behaviors
Combat -> domainEvents -> apresentacao + BattleReport
BattleResultService -> estrategia do modo -> StateService / UnitOfWork
```

`BattleSelection` valida o plano e `BattleChoiceController` coordena o ataque
direto sem engine: tocar no personagem escolhe a acao automaticamente; tocar
no alvo executa sem popup. Suporte executa no toque do personagem. Cancelar a
selecao do alvo nao marca a unidade como usada. `BattleChoicePanel` e
`BattlePreview` ficam restritos a consulta explicita pelo jogador.

`BattleScene` conecta entrada, apresentacao, navegacao e agendamento do Cocos.
A factory monta a partida sem engine; o controlador possui rodadas/ordem e fases
ready, choosing_actor, choosing_target, resolving, result_pending e finished.
Pausa e ortogonal. A conclusao da apresentacao libera o proximo turno.

`Combat.execute` aceita referencias por equipe/slot, sem cards. `domainEvents`
contem deltas atomicos de vida, cura, escudo, SP, estados, morte/revive e autoria
indireta. Tela/relatorio consomem o resultado do motor; eventos nao carregam nos
ou unidades vivas. Nao equivalem a uma timeline por frame.

`CharacterBehaviorRegistry` registra modulos por personagem e hooks canonicos
onPrepare, beforeIncoming, afterHit, onTurn e afterAction. Fases ordenadas de
compatibilidade preservam a intercalacao das regras migradas com efeitos comuns.
Sinergias e flags compartilhadas continuam no executor; nao ha nova hierarquia
de classes nem um event bus global.

RNG por partida em `BattleRandom`; factory, estrategias e repository recebem
suas dependencias explicitamente. Testes nao trocam servicos globais para
executar a partida. Expansoes devem usar essas portas e contratos.

## Compatibilidade e migracao

1. Nao reescrever todo o elenco de uma vez.
2. Manter pontes legadas enquanto consumidores migram para a API canonica.
3. Toda extracao precisa preservar comportamento e ganhar teste de contrato.
4. Nenhum modulo novo pode ler cinco fontes para formar o mesmo personagem.
5. Arquivos gerados permanecem separados de definicoes manuais.
6. Os arquivos da zona de perigo exigem commit imediato.

## Criterio de pronto

```powershell
python tools/validate_game.py
git diff --check
git status --short
```

O primeiro comando deve terminar em `VALIDACAO COMPLETA: OK`. O simulador nao e
aberto automaticamente.

## Evidencias da refatoracao

Registro e commits: `REFATORACAO_ARQUITETURA.md`. A ferramenta
`python tools/check_behavior_equivalence.py` compara 40 partidas contra a
revisao anterior ao registro de behaviors. A validacao publica inclui fluxo
direto/FSM/comandos, transacoes, repository e boot com save temporario isolado.

## Fechamento das pendencias de arquitetura (2026-12-05)
PlayerEconomyService delimita custo, premio e gravacao; PersistedActions adapta operacoes legadas sem perder as tuplas de retorno ou deferSave. StateService.tryTransaction devolve erros seguros para a UI. BattleResultService.tryFinish atende vitoria, derrota e retirada da Arena.

Personagens registram estrategias ordenadas e traits em CharacterBehaviorRegistry. BattleHealth e o ponto de escrita de HP durante combate, com diario por efeito; BattleReport consome os eventos sem deduzir dano pelo saldo de HP.

BattleActionRenderer executa apresentacao por portas, BattleFeedbackModel prepara os textos e BattleTestHarness isola os ensaios opt-in. Nenhum deles abre o simulador. Registro e limites de validacao em PENDENCIAS_ARQUITETURA.md.
