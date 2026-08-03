-- Gojo Muay Thai (20024), retirado do elenco em 2026-08-03.
-- Trechos originais, na ordem em que foram removidos.

-- roster_curated_skins.lua
    { id = 20024, anime = "Jujutsu Kaisen", name = "Satoru Gojo (Muay Thai)", baseCharacter = "Satoru Gojo", skinTheme = "Muay Thai", skinCategory = "Esporte", assetOrigin = "user_ready_folder", sourceFile = "gojo_muay_thai.png", faction = "Colecao Curada", unitType = 1, rarityCode = 2, rarityName = "Azul", stars = 4, recruitable = true, hpBase = 9325, atkBase = 2495, defPhysicalBase = 653, defMagicalBase = 647, critRateBase = 0.15, critResistBase = 0.04, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 83.92, growthAtk = 22.45, growthDefPhysical = 5.88, growthDefMagical = 5.82, normalSkillId = 1, ultimateSkillId = 6, recruitCost = 0, startingLevel = 1, damageType = 1, charType = "atk", typeIcon = "type_atk.png", portrait = "skin_ready_024_p.png", fullbody = "skin_ready_024.png" },


-- combat_animation_pack_2026_07_17.lua
  { id=20024, style="melee", splitY=278, color={120,150,255}, slug="20024_satoru_gojo_muay_thai", basic=true, charged=true, ultimate=true },


-- hud_idle_data.lua
  [20024] = { slug="20024_satoru_gojo_muay_thai", frames=6, frameDelay=0.24, bbox={145,20,431,576}, off={{0,0},{49,-8},{138,-35},{-5,-21},{44,-2},{117,-22}}, idle={1,2,6}, react={3,4,5} },


-- CombatFrameAudio.lua
    [20024]=T(A(P,{3,4,5}),A(P,{4,5}),A(P,{3,4,5})),


-- KitCatalog.lua
K[20024] = kit("atk",
    skill("Jab de Aquecimento", "Causa 100% do ATK e tem 25% de chance de derrubar o alvo, que perde a proxima acao.", 100,
        { knockdown = .25 }

-- rig_data.lua
[20024] = {
        slug = "20024_satoru_gojo_muay_thai", w = 280, h = 557,
        bands = {
            { name = "shin",   px =  140.0, py =  568.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  140.0, py =  409.4, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  140.0, py =  303.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  140.0, py =  242.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  140.0, py =  181.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  140.0, py =  105.8, gain = -0.55, lag = 0.56 },
        },
    },


-- CombatAudioProfiles.lua
[20024] = {
        basic = { family = "physical" }, charged = { family = "physical" },
        ultimate = { family = "physical" },
    },


-- combat_audio_site.lua
[20024] = {
    basic = { impact = { "sounds/franchise/common/punch_basic.mp3" } },
  },
K[20024] = kit("atk",
    skill("Jab de Aquecimento", "Causa 100% do ATK e tem 25% de chance de derrubar o alvo, que perde a proxima acao.", 100,
        { knockdown = .25 }),
    skill("Cotovelada Rodada", "Causa 175% do ATK e tem 50% de chance de derrubar o alvo.", 175, { knockdown = .50 }),
    skill("Nocaute Tecnico", "Causa 340% do ATK. Se o alvo ja caiu 3 vezes nesta batalha, e eliminado na hora.", 340,
        { koExecute = 3 }),
    { "Contagem", "Cada queda do mesmo alvo aumenta em 20% a chance da proxima. Ninguem pode cair duas vezes seguidas: precisa agir uma vez entre as quedas." })