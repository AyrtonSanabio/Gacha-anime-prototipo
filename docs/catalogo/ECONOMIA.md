# Economia

Gerado por `tools/catalogar_economia.py`. Reune os numeros de economia espalhados pelos modulos de modo. **Nao e exaustivo**: pega atribuicao direta de numero cujo nome remete a custo, recompensa, limite ou chance. Formula e tabela composta ficam de fora e precisam ser lidas no arquivo.

**33 valores** em 9 modulos.

## Configuracao de combate

`BattleConfig.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 8 | `maxRounds` | 32 |  |
| 43 | `chargeMax` | 100 |  |
| 48 | `maxDirectDamagePct` | 0.55 |  |
| 69 | `maxDifficulty` | 1.75 |  |
| 71 | `maxStatScale` | 20.0 |  |

## Progressao

`Progression.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 18 | `M.MAX_LEVEL` | 120 |  |
| 19 | `M.MAX_STARS` | 6 |  |

## Recrutamento

`Recruit.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 31 | `M.NORMAL_RARE_CHANCE` | 0.10 |  |

## Campanha

`Campaign.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 136 | `reward.diamond` | 30 |  |
| 138 | `reward.shards` | 15 |  |

## Torre

`TrialTower.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 18 | `M.DIAMOND_EVERY` | 5 |  |
| 19 | `M.DIAMOND_BONUS` | 20 |  |

## Arena

`Arena.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 4 | `M.FREE_PER_DAY` | 5 |  |
| 6 | `M.RANK_WIN_MAX` | 250 |  |
| 8 | `M.RANK_LOSS_MAX` | 60 |  |
| 9 | `M.COIN_MIN` | 3000 |  |
| 10 | `M.COIN_MAX` | 12000 |  |
| 67 | `result.coin` | 0 |  |

## Desmontagem

`Disassemble.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 27 | `M.MAX_SLOTS` | 8 | seleção de até 8 por vez (ref. foto: 4 preenchidos + 4 vazios) |
| 32 | `M.REFUND_RATE` | 0.7 |  |

## Guilda

`Guild.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 22 | `M.DUNGEON_FREE_ATTEMPTS_PER_DAY` | 3 | real (union_config.txt) |
| 23 | `M.DUNGEON_KILL_REWARD_COIN` | 50000 | placeholder -- recompensa de abate real documentada só como "1x/mês", valor exato não capturado |
| 42 | `M.ENERGY_SLOTS_MAX` | 8 | real |
| 45 | `M.ENERGY_HELP_REWARD_COIN` | 20000 | real ("ajudar outro dá 20000 de ouro") |
| 51 | `M.ENERGY_MAX_ACCUM_TICKS` | 720 |  |
| 80 | `M.RED_ENVELOPE_MAX_SENDS_PER_DAY` | 3 | real |
| 81 | `M.RED_ENVELOPE_REWARD_DIAMOND` | 10 | placeholder -- valor do resgate não documentado |
| 96 | `M.WAR_MAX_ROUNDS` | 20 | real |

## Eventos

`Events.lua`

| linha | campo | valor | comentario |
|---|---|---|---|
| 199 | `tieCoin` | 3000 | empate |
| 248 | `bombChanceStart` | 0.08 | chance de bomba no 1º baú |
| 249 | `bombChanceGrowth` | 0.09 | +chance por baú |
| 250 | `maxChests` | 6 | teto de baús na rodada |
| 266 | `maxStreak` | 6 |  |

