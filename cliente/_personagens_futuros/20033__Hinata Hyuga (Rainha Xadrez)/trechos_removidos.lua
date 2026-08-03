-- Hinata Hyuga (Rainha Xadrez) (20033) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20033, anime = "Naruto", name = "Hinata Hyuga (Rainha Xadrez)", baseCharacter = "Hinata Hyuga", skinTheme = "Rainha Xadrez", skinCategory = "Fantasia", assetOrigin = "user_ready_folder", sourceFile = "hinata_rainha_xadrez.png", faction = "Colecao Curada", unitType = 1, rarityCode = 1, rarityName = "Verde", stars = 4, recruitable = true, hpBase = 9494, atkBase = 1894, defPhysicalBase = 603, defMagicalBase = 542, critRateBase = 0.10, critResistBase = 0.03, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 85.45, growthAtk = 17.05, growthDefPhysical = 5.43, growthDefMagical = 4.88, normalSkillId = 1, ultimateSkillId = 5, recruitCost = 0, startingLevel = 1, damageType = 2, charType = "skill", typeIcon = "type_skill.png", portrait = "skin_ready_033_p.png", fullbody = "skin_ready_033.png" },


-- KitCatalog.lua
K[20033] = kit("skill",
    skill("Movimento da Dama", "Causa 100% do ATK e pode escolher qualquer inimigo, frente ou fundo.", 100),
    skill("Xeque", "Causa 165% do ATK; contra alvo abaixo de 40% da vida, ignora 40% da defesa.", 165, { lowHpIgnoreDef = .40 }),
    skill("Xeque-Mate", "Causa 320% do ATK mais 90% para cada peca capturada. Se o alvo ficar abaixo de 30% da vida depois do golpe, e eliminado.", 320,
        { perFallen = 90, mateExecute = .30 }),
    { "A Peca Mais Poderosa", "Escolhe qualquer inimigo ignorando a protecao da linha de frente e causa +10% de dano para cada inimigo ja derrotado nesta batalha." })

-- hud_idle_data.lua
  [20033] = { slug="20033_hinata_hyuga_rainha_xadrez", frames=6, frameDelay=0.24, bbox={172,22,447,579}, off={{0,0},{51,-1},{125,0},{1,1},{69,2},{136,2}}, idle={1,2,3,5,6}, react={4} },


-- CombatFrameAudio.lua
    [20033]=T(A(P,{3,4,5}),A(MGC,{5},2,3),A(MGC,{5},2,3)),


-- combat_animation_pack_2026_07_17.lua
  { id=20033, style="melee", splitY=278, color={200,160,255}, slug="20033_hinata_hyuga_rainha_xadrez", basic=true, charged=true, ultimate=true },


-- rig_data.lua
[20033] = {
        slug = "20033_hinata_hyuga_rainha_xadrez", w = 265, h = 555,
        bands = {
            { name = "shin",   px =  132.5, py =  566.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  132.5, py =  407.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  132.5, py =  302.5, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  132.5, py =  241.4, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  132.5, py =  180.4, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  132.5, py =  105.5, gain = -0.55, lag = 0.56 },
        },
    },


-- combat_audio_site.lua
[20033] = {
    basic = { start = { "sounds/franchise/naruto/jutsu_start.mp3" }, impact = { "sounds/franchise/common/punch_basic.mp3" } },
    ultimate = { start = { "sounds/franchise/naruto/jutsu_start.mp3" }, impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
  },
