-- Buggy (Grimm) (20007) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20007, anime = "One Piece", name = "Buggy (Grimm)", baseCharacter = "Buggy", skinTheme = "Grimm", skinCategory = "Fantasia", assetOrigin = "user_ready_folder", sourceFile = "buggy_grimm.png", faction = "Colecao Curada", unitType = 1, rarityCode = 2, rarityName = "Azul", stars = 4, recruitable = true, hpBase = 10783, atkBase = 2634, defPhysicalBase = 583, defMagicalBase = 544, critRateBase = 0.16, critResistBase = 0.05, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 97.05, growthAtk = 23.71, growthDefPhysical = 5.25, growthDefMagical = 4.90, normalSkillId = 1, ultimateSkillId = 3, recruitCost = 0, startingLevel = 1, damageType = 2, charType = "skill", typeIcon = "type_skill.png", portrait = "skin_ready_007_p.png", fullbody = "skin_ready_007.png" },


-- KitCatalog.lua
K[20007] = kit("tank",
    skill("Corte em Pedacos", "Causa 95% do ATK.", 95),
    skill("Separacao", "Causa 150% do ATK e cura 8% da vida maxima.", 150, { healDamage = .20, healCap = .10 }),
    skill("Palhaco Imortal", "Causa 240% do ATK e limpa todos os proprios efeitos negativos.", 240, { cleanseSelf = true }),
    { "Corpo em Pedacos", "Sofre 30% menos dano de ataques fisicos diretos. Dano magico, continuo, verdadeiro e percentual passa normalmente." })

-- hud_idle_data.lua
  [20007] = { slug="20007_buggy_grimm", frames=6, frameDelay=0.24, bbox={152,0,423,577}, off={{0,0},{32,-25},{40,-70},{20,-8},{121,1},{49,-53}}, idle={1,2,3,6}, react={4,5} },


-- CombatFrameAudio.lua
    [20007]=T(A(F,{5},2,3),A(F,{5},2,3),A(F,{5},2,3)),


-- combat_animation_pack_2026_07_17.lua
  { id=20007, style="caster", splitY=278, color={180,190,255}, slug="20007_buggy_grimm", basic=true, charged=true, ultimate=true },


-- rig_data.lua
[20007] = {
        slug = "20007_buggy_grimm", w = 217, h = 559,
        bands = {
            { name = "shin",   px =  108.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  108.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  108.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  108.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  108.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  108.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },


-- combat_audio_site.lua
[20007] = {
    basic = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
    charged = { impact = { "sounds/franchise/common/sword_slash.mp3" } },
  },
