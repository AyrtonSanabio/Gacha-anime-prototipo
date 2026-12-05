# Arquitetura canonica

Este documento define a direcao atual do cliente. Relatorios com data registram
decisoes historicas, mas nao substituem estes contratos.

## Fluxo de dependencias

```text
views --------------------> services -----------------> shared_state/persistence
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

`BattleResultService` aplica recompensas, estatisticas e commit do resultado uma
unica vez por batalha. Coeficientes de recompensa ficam em `BattleConfig`.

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
view -> StateService -> shared_state -> persistence
```

Uma operacao de compra deve validar e debitar dentro de uma transacao do
servico, e somente depois atualizar a interface.

### Combate

```text
BattleTeamBuilder -> Combat -> timeline/reaction/audio -> BattleHudFactory
```

`BattleSelection` valida o plano e `BattleChoiceController` coordena o ataque
direto sem engine: tocar no personagem escolhe a acao automaticamente; tocar
no alvo executa sem popup. Suporte executa no toque do personagem. Cancelar a
selecao do alvo nao marca a unidade como usada. `BattleChoicePanel` e
`BattlePreview` ficam restritos a consulta explicita pelo jogador.

`BattleScene` continua como composition root legado. Ao crescer, um bloco deve
ser extraido para `app/battle` ou `app/logic`, nao acrescentado como outro
subsistema interno da cena.

## Compatibilidade e migracao

1. Nao reescrever todos os 264 personagens de uma vez.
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
