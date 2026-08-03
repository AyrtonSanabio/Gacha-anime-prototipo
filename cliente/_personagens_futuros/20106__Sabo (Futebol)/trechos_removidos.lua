-- Sabo (Futebol) (20106) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20106, anime = "One Piece", name = "Sabo (Futebol)", baseCharacter = "Sabo", skinTheme = "Futebol", skinCategory = "Esporte", assetOrigin = "user_ready_folder", sourceFile = "sabo_futebol.png", faction = "Colecao Curada", unitType = 1, rarityCode = 2, rarityName = "Azul", stars = 4, recruitable = true, hpBase = 11454, atkBase = 2518, defPhysicalBase = 625, defMagicalBase = 519, critRateBase = 0.14, critResistBase = 0.04, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 103.09, growthAtk = 22.66, growthDefPhysical = 5.62, growthDefMagical = 4.67, normalSkillId = 1, ultimateSkillId = 3, recruitCost = 0, startingLevel = 1, damageType = 1, charType = "assassino", typeIcon = "type_assassino.png", portrait = "skin_ready_106_p.png", fullbody = "skin_ready_106.png" },


-- KitCatalog.lua
K[20106] = kit("atk",
    skill("Toque de Primeira", "Causa 90% do ATK mais 12% para cada aliado vivo.", 90, { perAliveAlly = 12 }),
    skill("Chute Colocado", "Causa 160% do ATK mais 15% para cada aliado vivo.", 160, { perAliveAlly = 15 }),
    skill("Jogada Ensaiada", "Causa 250% do ATK mais 18% por aliado vivo e concede escudo de 10% da vida maxima a toda a equipe.", 250,
        { perAliveAlly = 12, allShield = .08 }),
    { "Time Inteiro em Campo", "Quanto mais aliados vivos, mais forte cada golpe. Sozinho, Sabo e o mais fraco do elenco." })

-- hud_idle_data.lua
  [20106] = { slug="20106_sabo_futebol", frames=6, frameDelay=0.24, bbox={173,25,525,595}, off={{0,0},{60,1},{143,-220},{2,6},{45,24},{71,7}}, idle={1,2,5,6}, react={3,4} },


-- CombatFrameAudio.lua
    [20106]=T(A(P,{4,5}),A(P,{3,4,5}),A(P,{3,4,5})),


-- combat_animation_pack_2026_07_17.lua
  { id=20106, style="caster", splitY=278, color={180,190,255}, slug="20106_sabo_futebol", basic=true, charged=true, ultimate=true },


-- rig_data.lua
[20106] = {
        slug = "20106_sabo_futebol", w = 256, h = 519,
        bands = {
            { name = "shin",   px =  128.0, py =  529.4, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  128.0, py =  381.5, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  128.0, py =  282.9, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  128.0, py =  225.8, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  128.0, py =  168.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  128.0, py =   98.6, gain = -0.55, lag = 0.56 },
        },
    },


-- combat_audio_site.lua
[20106] = {
    basic = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
    ultimate = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
  },
