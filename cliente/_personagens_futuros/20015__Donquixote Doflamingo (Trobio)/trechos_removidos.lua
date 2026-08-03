-- Donquixote Doflamingo (Trobio) (20015) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20015, anime = "One Piece", name = "Donquixote Doflamingo (Trobio)", baseCharacter = "Donquixote Doflamingo", skinTheme = "Trobio", skinCategory = "Fantasia", assetOrigin = "user_ready_folder", sourceFile = "doffy_trobio.png", faction = "Colecao Curada", unitType = 1, rarityCode = 3, rarityName = "Roxo", stars = 5, recruitable = true, hpBase = 11324, atkBase = 2868, defPhysicalBase = 681, defMagicalBase = 658, critRateBase = 0.18, critResistBase = 0.05, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 101.92, growthAtk = 25.81, growthDefPhysical = 6.13, growthDefMagical = 5.92, normalSkillId = 1, ultimateSkillId = 5, recruitCost = 0, startingLevel = 1, damageType = 2, charType = "atk", typeIcon = "type_atk.png", portrait = "skin_ready_015_p.png", fullbody = "skin_ready_015.png" },


-- hud_idle_data.lua
  [20015] = { slug="20015_donquixote_doflamingo_trobio", frames=6, frameDelay=0.24, bbox={104,51,475,588}, off={{0,0},{23,48},{-44,12},{-50,31},{-58,-15},{3,-5}}, idle={1,3,6}, react={2,4,5} },


-- CombatFrameAudio.lua
    [20015]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),


-- combat_animation_pack_2026_07_17.lua
  { id=20015, style="caster", splitY=278, color={180,190,255}, slug="20015_donquixote_doflamingo_trobio", basic=true, charged=true, ultimate=true },


-- rig_data.lua
[20015] = {
        slug = "20015_donquixote_doflamingo_trobio", w = 342, h = 527,
        bands = {
            { name = "shin",   px =  171.0, py =  537.5, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  171.0, py =  387.3, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  171.0, py =  287.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  171.0, py =  229.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  171.0, py =  171.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  171.0, py =  100.1, gain = -0.55, lag = 0.56 },
        },
    },


-- combat_audio_site.lua
[20015] = {
    basic = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
    ultimate = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
  },
