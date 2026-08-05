# Textos do jogador

Gerado por `tools/auditar_textos.py`. **1214 frases distintas** encontradas no codigo (strings com pelo menos duas palavras, descontando caminho de arquivo e chave tecnica).

## Terminologia inconsistente

O mesmo conceito escrito de mais de um jeito. Nem toda variacao e erro — algumas sao sinonimo legitimo — mas vale padronizar o que o jogador le.

- `carregado`: **carga** (13), **carregado** (9)
- `vida`: **vida** (109), **HP** (2)
- `escudo`: **escudo** (52), **barreira** (1)
- `fileira`: **linha** (5), **fileira** (4)

## Frases repetidas em tres ou mais lugares

37 frases. Mudar o texto exige mudar em todos, e esquecer um deixa a interface incoerente.

- "ARTFB Naruto Selecionado" — 45x: logic/roster_naruto_artfb.lua:5, logic/roster_naruto_artfb.lua:7, logic/roster_naruto_artfb.lua:8, logic/roster_naruto_artfb.lua:15
- "Equipável no slot Anel (bônus % por raridade)." — 17x: items.lua:83, items.lua:89, items.lua:95, items.lua:101
- "Equipável no slot Luva (bônus % por raridade)." — 17x: items.lua:87, items.lua:93, items.lua:99, items.lua:103
- "Equipável no slot Capacete (bônus % por raridade)." — 16x: items.lua:84, items.lua:90, items.lua:96, items.lua:102
- "Equipável no slot Peitoral (bônus % por raridade)." — 16x: items.lua:86, items.lua:92, items.lua:98, items.lua:106
- "Equipável no slot Colar (bônus % por raridade)." — 16x: items.lua:88, items.lua:94, items.lua:100, items.lua:104
- "Naruto Uzumaki" — 16x: ui.lua:79, logic/character_identity_overrides.lua:103, logic/character_identity_overrides.lua:103, logic/character_identity_overrides.lua:113
- "Equipável no slot Bota (bônus % por raridade)." — 14x: items.lua:85, items.lua:91, items.lua:97, items.lua:111
- "Roronoa Zoro" — 14x: ui.lua:75, logic/character_identity_overrides.lua:19, logic/character_identity_overrides.lua:60, logic/roster_curated_skins.lua:106
- "Jujutsu Kaisen" — 14x: logic/animes.lua:16, logic/download_banners.lua:6, logic/download_banners.lua:26, logic/roster_curated_skins.lua:19
- "Sasuke Uchiha" — 11x: ui.lua:80, logic/character_identity_overrides.lua:104, logic/character_identity_overrides.lua:104, logic/roster_curated_skins.lua:94
- " then return " — 9x: combat_animation.lua:290, combat_animation.lua:299, logic/CharacterKits.lua:2028, logic/CombatFrameAudio.lua:133
- "Downloads One Piece" — 7x: logic/roster_one_piece_extracted.lua:71, logic/roster_one_piece_extracted.lua:72, logic/roster_one_piece_extracted.lua:73, logic/roster_one_piece_extracted.lua:74
- "Itachi Uchiha" — 6x: ui.lua:83, logic/character_identity_overrides.lua:94, logic/character_identity_overrides.lua:123, logic/character_identity_overrides.lua:123
- "Sakura Haruno" — 5x: ui.lua:81, logic/character_identity_overrides.lua:105, logic/character_identity_overrides.lua:105, logic/roster_curated_skins.lua:93
- "Hinata Hyuga" — 5x: ui.lua:84, logic/character_identity_overrides.lua:109, logic/character_identity_overrides.lua:109, logic/roster_curated_skins.lua:28
- "Shino Aburame" — 5x: logic/character_identity_overrides.lua:72, logic/character_identity_overrides.lua:72, logic/character_identity_overrides.lua:111, logic/character_identity_overrides.lua:111
- "Ino Yamanaka" — 5x: logic/character_identity_overrides.lua:75, logic/character_identity_overrides.lua:75, logic/character_identity_overrides.lua:107, logic/character_identity_overrides.lua:107
- "estado ausente" — 5x: logic/Mailbox.lua:107, logic/Mailbox.lua:162, logic/PlayerStatistics.lua:52, services/StateService.lua:16
- "Kisame Hoshigaki" — 4x: ui.lua:86, logic/character_identity_overrides.lua:124, logic/character_identity_overrides.lua:124, logic/roster_data.lua:56
- "Ryomen Sukuna" — 4x: ui.lua:88, logic/character_identity_overrides.lua:129, logic/character_identity_overrides.lua:129, logic/roster_curated_skins.lua:100
- "Diamantes insuficientes" — 4x: ui.lua:502, logic/TrialTower.lua:105, views/ExploreScene.lua:73, views/ShopScene.lua:178
- "Trafalgar Law" — 4x: logic/character_identity_overrides.lua:23, logic/character_identity_overrides.lua:23, logic/roster_curated_skins.lua:33, logic/roster_data.lua:46
- "Shikamaru Nara" — 4x: logic/character_identity_overrides.lua:74, logic/character_identity_overrides.lua:74, logic/character_identity_overrides.lua:106, logic/character_identity_overrides.lua:106
- "Kabuto Yakushi" — 4x: logic/character_identity_overrides.lua:78, logic/character_identity_overrides.lua:78, logic/character_identity_overrides.lua:85, logic/character_identity_overrides.lua:102

## Texto que pode ter sobrado de mecanica removida

- fala em **invoca**, mas o motor nao tem `summon`:
  - "Causa 260% do ATK mais 120% para cada Sombra consumida. Com 5 Sombras invoca Mah"
