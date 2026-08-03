-- Donquixote Doflamingo (Trobio) (20014) -- movido para futuros em 2026-08-03
-- Colar de volta para reativar.

-- roster_curated_skins.lua
    { id = 20014, anime = "One Piece", name = "Donquixote Doflamingo (Trobio)", baseCharacter = "Donquixote Doflamingo", skinTheme = "Trobio", skinCategory = "Fantasia", assetOrigin = "user_ready_folder", sourceFile = "doff_trobio.png", faction = "Colecao Curada", unitType = 1, rarityCode = 1, rarityName = "Verde", stars = 4, recruitable = true, hpBase = 8452, atkBase = 1915, defPhysicalBase = 542, defMagicalBase = 455, critRateBase = 0.12, critResistBase = 0.04, dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, growthHp = 76.07, growthAtk = 17.23, growthDefPhysical = 4.88, growthDefMagical = 4.09, normalSkillId = 1, ultimateSkillId = 5, recruitCost = 0, startingLevel = 1, damageType = 2, charType = "atk", typeIcon = "type_atk.png", portrait = "skin_ready_014_p.png", fullbody = "skin_ready_014.png" },


-- KitCatalog.lua
K[20014] = kit("tank",
    skill("Linha Parasita", "Causa 90% do ATK e prende o alvo como Parasita por 3 turnos.", 90, { parasite = 3 }),
    skill("Divisao de Dor", "Causa 155% do ATK e renova o Parasita.", 155, { parasite = 3 }),
    skill("Sofra Por Mim", "Causa 220% do ATK e, por 3 rodadas, 60% de todo dano que Doflamingo sofrer e repassado ao Parasita.", 220,
        { parasite = 3, parasiteShare = .60 }),
    { "Parasita", "Enquanto o Parasita viver, 35% do dano recebido por Doflamingo e repassado a ele." })

-- hud_idle_data.lua
  [20014] = { slug="20014_donquixote_doflamingo_trobio", frames=6, frameDelay=0.24, bbox={66,18,448,577}, off={{0,0},{-5,-2},{22,0},{0,-4},{-3,10},{38,-7}}, idle={1,2,3,6}, react={4,5} },


-- CombatFrameAudio.lua
    [20014]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),


-- combat_animation_pack_2026_07_17.lua
  { id=20014, style="caster", splitY=278, color={180,190,255}, slug="20014_donquixote_doflamingo_trobio", basic=true, charged=true, ultimate=true },


-- combat_audio_site.lua
[20014] = {
    basic = { impact = { "sounds/franchise/common/explosion.mp3" } },
    ultimate = { impact = { "sounds/franchise/common/fire_whoosh.mp3" } },
  },
