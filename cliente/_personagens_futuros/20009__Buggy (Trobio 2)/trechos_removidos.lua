-- Buggy (Trobio 2) (20009) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20009, anime = "One Piece", name = "Buggy (Trobio 2)", baseCharacter = "Buggy", skinTheme = "Trobio 2", skinCategory = "Fantasia", assetOrigin = "user_ready_folder", sourceFile = "buggy_trobio2.png", faction = "Colecao Curada", unitType = 1, rarityCode = 1, rarityName = "Verde", stars = 4, recruitable = true, hpBase = 8462, atkBase = 2031, defPhysicalBase = 493, defMagicalBase = 478, critRateBase = 0.11, critResistBase = 0.03, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 76.16, growthAtk = 18.28, growthDefPhysical = 4.44, growthDefMagical = 4.30, normalSkillId = 1, ultimateSkillId = 14, recruitCost = 0, startingLevel = 1, damageType = 2, charType = "atk", typeIcon = "type_atk.png", portrait = "skin_ready_009_p.png", fullbody = "skin_ready_009.png" },


-- KitCatalog.lua
K[20009] = kit("assassino",
    skill("Faca Voadora", "Causa 125% do ATK no inimigo com menos vida, em qualquer fileira.", 125),
    skill("Chuva de Facas", "Tres facas de 85% do ATK no inimigo com menos vida.", 85, { hits = { 85, 85, 85 } }),
    skill("Alvo Certeiro", "Causa 380% do ATK no inimigo com menos vida, ignora 30% da defesa e elimina alvo abaixo de 25% da vida.", 380, { ignoreDef = .30, mateExecute = .25 }),
    { "Sempre o Mais Fraco", "Ignora a protecao da linha de frente e persegue sempre o inimigo com menos vida." })

-- Brook ------------------------------------------------------

-- hud_idle_data.lua
  [20009] = { slug="20009_buggy_trobio_2", frames=6, frameDelay=0.24, bbox={94,18,473,577}, off={{0,0},{46,-37},{111,-42},{33,-50},{3,-4},{97,-75}}, idle={1}, react={2,3,4,5,6} },


-- CombatFrameAudio.lua
    [20009]=T(A(L,{5},2,3),A(L,{5},2,3),A(L,{5},2,3)),


-- combat_animation_pack_2026_07_17.lua
  { id=20009, style="caster", splitY=278, color={180,190,255}, slug="20009_buggy_trobio_2", basic=true, charged=true, ultimate=true },


-- rig_data.lua
[20009] = {
        slug = "20009_buggy_trobio_2", w = 380, h = 560,
        bands = {
            { name = "shin",   px =  190.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  190.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  190.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  190.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  190.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  190.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },


-- combat_audio_site.lua
[20009] = {
    basic = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
    ultimate = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
  },
