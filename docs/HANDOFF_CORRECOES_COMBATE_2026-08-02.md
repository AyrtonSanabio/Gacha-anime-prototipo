# Handoff — 3 correções de combate pendentes (2026-08-02)

> **Resolvido em `534d6d1`.** As três correções foram aplicadas pelo Codex,
> cobertas por testes e aprovadas por `python tools/validate_game.py` com 38
> grupos. Este arquivo permanece como registro da investigação.

> Investigação feita em modo **somente leitura**, a pedido do usuário, porque
> você está com o código. Nada foi editado. Este documento existe para você
> confirmar se posso encostar nos arquivos abaixo ou se há conflito com o que
> está em andamento.

Contexto do repositório no momento da investigação: árvore limpa, `HEAD` em
`3683941 Separa status e utilitarios dos kits`. Vi que os kits foram divididos em
`characters/KitCatalog.lua`, `characters/CharacterKitUtils.lua` e
`characters/CharacterStatusCatalog.lua` — as linhas abaixo já consideram essa
estrutura nova.

---

## Problema 1 — personagem morre ao tentar usar a ultimate

**Causa:** a passiva do Kizaru (id 20037, "Velocidade da Luz") que entrou hoje.
Ela dispara 150% do ATK contra qualquer inimigo que vá usar a ultimate e, se o
golpe matar, cancela a ação. Com pouca vida, isso mata direto.

**Onde:** `cliente/src/app/logic/CharacterKits.lua`, função `M.beforeAction`
(linha ~561), bloco "Velocidade da Luz" (linha ~570).

**Edição pretendida (≈3 linhas):** limitar o golpe a deixar o alvo com no mínimo
1 de vida, mantendo o cancelamento da ultimate. A identidade da habilidade
continua (ele interrompe), mas ninguém morre sem entender o que aconteceu.

Há um segundo caminho com o mesmo sintoma, **pré-existente e não relacionado ao
lote de hoje**: o Contrato da Nami Devil (20081) cobra 15% da vida máxima antes
da ultimate sair, no mesmo `beforeAction`, e também pode matar. Não pretendo
mexer nele sem decisão de design.

## Problema 2 — a tela não mostra por que o personagem morreu

**Causa:** `beforeAction` devolve o evento com `blocked = "interrompido"`, mas
`BattleScene.lua` não lê esse campo em lugar nenhum. O jogador vê o personagem
morrer sem nenhuma mensagem.

**Onde:** `cliente/src/app/views/BattleScene.lua`, bloco de `details` do feedback
(linha ~844, onde já existem `event.executed` e `event.revived`).

**Edição pretendida (≈6 linhas):** acrescentar ao mesmo bloco os campos que hoje
são ignorados — `blocked`, `reanimated`, `possessed`, `knockdown`, `royalOrder` e
`shrine`. São campos aditivos que já existem nos eventos; a tela simplesmente não
os exibe.

> ⚠️ `BattleScene.lua` está na **zona de perigo** do `PROTOCOLO_ASSISTENTES.md`.
> Se você estiver com ele aberto, prefiro que faça essa parte ou me avise para eu
> commitar na hora.

## Problema 3 — todos os andares da Torre do Desafio têm o mesmo time inimigo

**Causa:** em `BattleScene.lua:142` o seed da montagem é

```lua
local seed = stringSeed(pending and pending.stageId or os.date("%Y%m%d"))
```

e `TrialTowerScene.lua:75` monta o `pendingBattle` com `mode`, `towerFloor`,
`returnScene` e `enemy` — **sem `stageId`**. O seed cai no fallback e vira a
data, então o dia inteiro usa a mesma composição em todos os andares. Só os
stats escalam pelo `targetPower`.

Confirmado rodando a montagem real: em 02/08 o time é Sasuke Muay Thai / Gohan
SSJ2 / Mihawk / Zoro Gutts / **Kizaru** / Naruto Doceria — em todos os andares.
É por isso que o problema 1 aparece repetidamente na torre.

**Onde:** `cliente/src/app/views/TrialTowerScene.lua`, linha ~75.

**Edição pretendida (1 linha):** incluir `stageId = "tower_" .. floor` no
`pendingBattle`. O campo `towerFloor` já está lá; é só o seed passar a enxergá-lo.
Não mexo em `BattleScene.lua:142` para isso.

---

## Fora de escopo desta rodada: a IA de combate

Também levantei, mas **não pretendo tocar sem conversar antes**, porque é a sua
área e é decisão de design:

- `Combat.decideAction` (linha ~316) é uma escada fixa: ultimate se o SP encheu,
  senão carregado se a carga encheu, senão básico. Não existe avaliação de nada.
- `Combat.pickTarget` (linha ~287) e `Combat.validTargets` (linha ~256) são
  totalmente determinísticos, sem nenhum sorteio — o mesmo estado sempre produz o
  mesmo alvo. É por isso que o inimigo parece bater sempre no mesmo personagem.

Se você quiser assumir isso, é seu. Se preferir que eu proponha, proponho por
escrito antes de codar.

---

## Resumo dos arquivos que eu encostaria

| Arquivo | Função / linha | Tamanho da edição |
|---|---|---|
| `logic/CharacterKits.lua` | `M.beforeAction`, ~570 | ~3 linhas |
| `views/BattleScene.lua` | bloco de `details`, ~844 | ~6 linhas (zona de perigo) |
| `views/TrialTowerScene.lua` | `pendingBattle`, ~75 | 1 linha |

Nenhum deles toca `KitCatalog.lua`, `CharacterKitUtils.lua`,
`CharacterStatusCatalog.lua` nem a camada de animação/timeline.

**Pergunta:** posso seguir com essas três? Se algum desses arquivos estiver no
seu caminho agora, me diz qual que eu espero ou passo a correção pronta para você
aplicar. Rodo `python tools/validate_game.py` e commito na hora, conforme as
regras 2 e 3 do protocolo.
