# Estrutura: telas, navegação e dependências

Gerado por `tools/catalogar_estrutura.py`. **159 módulos**, dos quais **50 são telas**.

## Telas sem entrada estática

21 telas não são alcançadas por nenhum `enterPageScene` com destino literal. Algumas são alcançadas por variável — a coluna `destino_dinamico` marca as cenas que navegam assim, e o destino delas não dá para resolver lendo o código.

- **WorldBossScene** (322 linhas)
- **GameView** (191 linhas)
- **TrialTowerScene** (167 linhas)
- **EventRpsScene** (161 linhas)
- **EventHiLoScene** (158 linhas)
- **EventRouletteScene** (154 linhas)
- **LoginScene** (154 linhas)
- **FriendsScene** (141 linhas)
- **BattleReportOverlay** (140 linhas)
- **EventTreasureScene** (138 linhas)
- **EventFindPrizeScene** (121 linhas)
- **EventDiceScene** (114 linhas)
- **EventEggsScene** (110 linhas)
- **ArenaScene** (103 linhas)
- **EventHammerScene** (101 linhas)
- **RankingScene** (100 linhas)
- **BondsScene** (88 linhas)
- **EventLuckyCatScene** (78 linhas)
- **BugSprite** (42 linhas)
- **PlayScene** (32 linhas)
- **DeadBugSprite** (11 linhas)

## Becos sem saída

6 telas não navegam para lugar nenhum.

- **RecruitBannerScene** — alcançada de: RecruitScene, RecruitThemeScene
- **FormationScene** — alcançada de: BattleScene, EquipmentScene, RosterScene, WorldBossScene
- **GameView** — alcançada de: —
- **BattleReportOverlay** — alcançada de: —
- **BugSprite** — alcançada de: —
- **DeadBugSprite** — alcançada de: —

## Módulos mais importados

Mexer neles atinge muita coisa.

| módulo | importado por | linhas |
|---|---|---|
| `ui` | 47 | 1302 |
| `shared_state` | 44 | 507 |
| `music` | 39 | 105 |
| `characters.CharacterRegistry` | 25 | 147 |
| `services.StateService` | 24 | 79 |
| `logic.Progression` | 20 | 272 |
| `logic.CharacterData` | 16 | 437 |
| `logic.Events` | 16 | 332 |
| `fonts` | 11 | 60 |
| `layout` | 11 | 117 |

## Maiores arquivos

| módulo | linhas |
|---|---|
| `logic.CharacterKits` | 2386 |
| `views.BattleScene` | 1875 |
| `ui` | 1302 |
| `combat_animation` | 928 |
| `views.MainScene` | 814 |
| `logic.art_bounds` | 802 |
| `views.CharacterDetailScene` | 669 |
| `views.InventoryScene` | 665 |
| `rig_data` | 634 |
| `logic.Combat` | 623 |
| `views.RecruitBannerScene` | 604 |
| `characters.KitCatalog` | 595 |

## Ciclos de dependência

1 pares se importam mutuamente. Em Lua isso funciona por causa do require tardio, mas indica acoplamento.

- `characters.CharacterRegistry` ↔ `logic.CharacterData`

## Módulos que ninguém importa

9 módulos fora de `views` não são importados por nada. Podem ser pontos de entrada, dados carregados por outro caminho, ou código morto.

- `MyApp` (50 linhas)
- `logic.combat_audio_site` (253 linhas)
- `logic.download_banners` (66 linhas)
- `logic.roster_curated_skins` (120 linhas)
- `logic.roster_naruto_artfb` (72 linhas)
- `logic.roster_one_piece_extracted` (79 linhas)
- `models.BugAnt` (14 linhas)
- `models.BugBase` (63 linhas)
- `models.BugSpider` (14 linhas)
