-- Monkey D. Luffy (Taekwondo), id 20072, retirado do elenco a pedido do usuario.
-- Motivo: a ultimate custava 150 SP para trocar dois inimigos de fileira, efeito
-- sem valor mensuravel no combate (forca isolada 32,3%, uma das piores do jogo).
-- Para reativar, cole cada bloco de volta no arquivo indicado e devolva a arte
-- desta pasta para cliente/res/hud.

-- logic/roster_curated_skins.lua
    { id = 20072, anime = "One Piece", name = "Monkey D. Luffy (Taekwondo)", baseCharacter = "Monkey D. Luffy", skinTheme = "Taekwondo", skinCategory = "Esporte", assetOrigin = "user_ready_folder", sourceFile = "luffy_taekwondo.png", faction = "Colecao Curada", unitType = 1, rarityCode = 2, rarityName = "Azul", stars = 4, recruitable = true, hpBase = 9537, atkBase = 2256, defPhysicalBase = 625, defMagicalBase = 628, critRateBase = 0.17, critResistBase = 0.05, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 85.83, growthAtk = 20.30, growthDefPhysical = 5.62, growthDefMagical = 5.65, normalSkillId = 1, ultimateSkillId = 14, recruitCost = 0, startingLevel = 1, damageType = 1, charType = "tank", typeIcon = "type_tank.png", portrait = "skin_ready_072_p.png", fullbody = "skin_ready_072.png" },

-- characters/KitCatalog.lua
K[20072] = kit("atk", skill("Chute Direto", "Causa 100% do ATK.", 100), skill("Chute Giratorio", "Causa 165% do ATK.", 165),
    skill("Troca de Linha", "Custa 150 SP, causa 250% do ATK e troca a posicao do alvo com outro inimigo vivo da outra linha.", 250, { spCost = 150, swapTarget = true }),
    { "Controle de Espaco", "A ultimate custa mais que o padrao porque altera a formacao inimiga." })

-- logic/art_bounds.lua
    ["skin_ready_072.png"] = { ax = 0.500000, ay = 0.017857, w = 412, h = 540 },
    ["skin_ready_072_p.png"] = { ax = 0.500000, ay = 0.000000, w = 220, h = 220 },

-- logic/CombatAudioProfiles.lua (o id 20072 saiu desta lista)
{ 20046, 20049, 20050, 20054, 20057, 20064, 20070, 20072 }
