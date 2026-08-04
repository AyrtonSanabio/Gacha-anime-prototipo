--[[
CombatAudioProfiles.lua

Fonte unica das escolhas de composicao sonora do combate. O perfil separa:
  - familia do movimento/contato (fisico, espada, energia, suporte...);
  - tecnica especifica da franquia;
  - excecoes por personagem e acao.

Uma lista especifica substitui o fallback. Isso impede que um corte receba
automaticamente sfx_hit_* ou que um feixe de energia ganhe som de soco.
]]

local M = {}

local S = {
    swing = "sounds/sfx_swing.mp3",
    attack = "sounds/sfx_attack.mp3",
    magic = "sounds/sfx_magic.mp3",
    impact = "sounds/sfx_impact.mp3",
    hitLight = "sounds/sfx_hit_1.mp3",
    hitMedium = "sounds/sfx_hit_2.mp3",
    hitHeavy = "sounds/sfx_hit_3.mp3",
    slash = "sounds/sfx_slash.mp3",
    energy = "sounds/sfx_energy.mp3",
    fire = "sounds/sfx_fire.mp3",
    thunder = "sounds/sfx_thunder.mp3",
    water = "sounds/sfx_water.mp3",
    wind = "sounds/sfx_wind.mp3",
    heal = "sounds/sfx_heal.mp3",
    shield = "sounds/sfx_shield.mp3",
    critical = "sounds/sfx_star_up.mp3",
    miss = "sounds/sfx_swing.mp3",

    dbEnergy = "sounds/franchise/dragon_ball/energy_blast.mp3",
    -- energy_blast recortado em 3 disparos (0 / 0.45 / 0.90 s) com audiofx.
    dbEnergyTriple = "sounds/franchise/dragon_ball/energy_blast_triple.mp3",
    dbKamehameha = "sounds/franchise/dragon_ball/kamehameha.mp3",
    dbTeleport = "sounds/franchise/dragon_ball/teleport.mp3",
    dbPunch = "sounds/franchise/dragon_ball/punch_heavy.mp3",

    narutoJutsu = "sounds/franchise/naruto/jutsu_start.mp3",
    narutoRasengan = "sounds/franchise/naruto/rasengan.mp3",
    narutoRasenShuriken = "sounds/franchise/naruto/rasenshuriken.mp3",
    narutoClone = "sounds/franchise/naruto/clone.mp3",
    sasukeSharingan = "sounds/franchise/naruto/sharingan.mp3",
    sasukeChidori = "sounds/franchise/naruto/chidori.mp3",
    sasukeTeleport = "sounds/franchise/naruto/teleport_sasuke.mp3",
    sasukeAmaterasu = "sounds/franchise/naruto/amaterasu.mp3",

    luffyPistol = "sounds/franchise/one_piece/luffy_pistol.mp3",
    luffyBazooka = "sounds/franchise/one_piece/luffy_bazooka.mp3",
    luffyGatling = "sounds/franchise/one_piece/luffy_gatling.mp3",
    zoroSlash = "sounds/franchise/one_piece/zoro_slash.mp3",
    kizaruLaser = "sounds/franchise/one_piece/kizaru_laser.mp3",
    whitebeardGura = "sounds/franchise/one_piece/whitebeard_gura.mp3",
    armamentHaki = "sounds/franchise/one_piece/armament_haki.mp3",
    waterSplash = "sounds/franchise/common/water_splash.mp3",
    fireWhoosh = "sounds/franchise/common/fire_whoosh.mp3",

    gojoDomain = "sounds/franchise/jujutsu/gojo_domain.mp3",
}

M.SOUNDS = S

local FX_FAMILY = {
    impact_physical = "physical",
    shockwave = "tank",
    sword_diagonal = "sword",
    sword_cross = "sword",
    energy_projectile = "energy",
    fire = "fire",
    lightning = "lightning",
    water = "water",
    ice = "water",
    wind = "wind",
    healing = "support",
    shield_form = "support",
    shield_break = "tank",
    debuff = "magic",
}

local FX_IMPACT = {
    impact_physical = S.impact,
    shockwave = S.impact,
    sword_diagonal = S.slash,
    sword_cross = S.slash,
    energy_projectile = S.energy,
    fire = S.fire,
    lightning = S.thunder,
    water = S.water,
    ice = S.water,
    wind = S.wind,
    healing = S.heal,
    shield_form = S.shield,
    shield_break = S.impact,
    debuff = S.magic,
}

local FAMILY_START = {
    physical = { S.swing },
    sword = { S.swing },
    tank = { S.swing },
    energy = { S.magic },
    fire = { S.magic },
    lightning = { S.magic },
    water = { S.magic },
    wind = { S.magic },
    magic = { S.magic },
    support = { S.magic },
}

local PHYSICAL_ACCENT = {
    basic = S.hitLight,
    charged = S.hitHeavy,
    ultimate = S.hitHeavy,
    counter = S.hitMedium,
    followup = S.hitMedium,
}

local FRANCHISE_BY_ID = {}
local function assign(franchise, ids)
    for _, id in ipairs(ids) do FRANCHISE_BY_ID[id] = franchise end
end

assign("dragon_ball", {
    20003, 20018, 20019, 20020, 20026, 20027, 20029, 20030, 20120, 20123,
})
assign("naruto", {
    20032, 20034, 20035, 20092, 20093, 20094, 20095, 20096, 20097,
    20098, 20099, 20100, 20101, 20102, 20109, 20110, 20111, 20112, 20113,
    20115, 20116, 20119,
})
assign("jujutsu", { 20021, 20022, 20023, 20025, 20076, 20117, 20131 })

local BASE_FRANCHISE = {
    gohan = "dragon_ball", goku = "dragon_ball", vegeta = "dragon_ball",
    trunks = "dragon_ball", android18 = "dragon_ball",
    narutouzumaki = "naruto", sasukeuchiha = "naruto", itachiuchiha = "naruto",
    sakuraharuno = "naruto", hinatahyuga = "naruto", inoyamanaka = "naruto",
    orochimaru = "naruto", temari = "naruto",
    satorugojo = "jujutsu", ryomensukuna = "jujutsu", megumifushiguro = "jujutsu",
}

local function canonical(value)
    return string.lower(tostring(value or "")):gsub("[^%w]", "")
end

function M.franchiseFor(unit)
    local id = tonumber(unit and unit.id)
    if id and FRANCHISE_BY_ID[id] then return FRANCHISE_BY_ID[id] end
    local base = canonical(unit and (unit.baseCharacter or unit.name))
    return BASE_FRANCHISE[base] or "one_piece"
end

-- O valor family corrige perfis visuais antigos que classificavam pugilistas
-- como caster. Listas de start/impact sao a composicao final daquela acao.
M.ACTIONS = {
    [20003] = {
        basic = { family = "physical" }, charged = { family = "energy", impact = { S.dbEnergy } },
        ultimate = { family = "energy", impact = { S.dbEnergy } },
    },
    -- Gohan: o basico dispara tres vezes (aprovado pelo usuario em 27/07).
    [20018] = {
        basic = { family = "energy", impact = { S.dbEnergyTriple } },
        charged = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
    },
    [20020] = {
        basic = { family = "energy", impact = { S.dbEnergyTriple } },
        charged = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
    },
    [20019] = {
        basic = { family = "physical" }, charged = { family = "physical" },
        ultimate = { family = "energy", impact = { S.dbEnergy } },
    },
    [20026] = {
        basic = { family = "physical" }, charged = { family = "energy", impact = { S.dbEnergy } },
        ultimate = { family = "support", impact = { S.shield } },
    },
    [20027] = {
        basic = { family = "energy", impact = { S.dbEnergy } },
        charged = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
        ultimate = { family = "energy", start = { S.dbTeleport }, impact = { S.dbKamehameha } },
    },
    [20029] = {
        basic = { family = "energy", impact = { S.dbEnergy } },
        charged = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
        ultimate = { family = "energy", start = { S.dbTeleport }, impact = { S.dbKamehameha } },
    },
    [20030] = {
        basic = { family = "physical", start = { S.dbTeleport }, impact = { S.dbPunch } },
        charged = { family = "energy", start = { S.dbTeleport }, impact = { S.dbEnergy } },
        ultimate = { family = "energy", start = { S.dbTeleport }, impact = { S.dbKamehameha } },
    },
    [20123] = {
        basic = { family = "energy", impact = { S.dbEnergy } },
        charged = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
        ultimate = { family = "energy", start = { S.dbEnergy }, impact = { S.dbEnergy } },
    },

    [20023] = { ultimate = { family = "magic", start = { S.magic }, impact = { S.gojoDomain } } },
        [20131] = { ultimate = { family = "energy", start = { S.magic }, impact = { S.gojoDomain } } },
    [20117] = {
        basic = { family = "sword" }, charged = { family = "sword" },
        ultimate = { family = "sword" },
    },
    [20120] = {
        basic = { family = "sword" }, charged = { family = "sword" },
        ultimate = { family = "sword" },
    },

    [20035] = {
        basic = { family = "sword" },
        charged = { family = "sword", start = { S.narutoJutsu } },
        ultimate = { family = "fire", start = { S.sasukeSharingan, S.narutoJutsu }, impact = { S.fire } },
    },
    [20095] = {
        basic = { family = "physical", start = { S.narutoClone } },
        charged = { family = "energy", start = { S.narutoJutsu }, impact = { S.narutoRasengan } },
        ultimate = { family = "energy", start = { S.narutoJutsu }, impact = { S.narutoRasenShuriken } },
    },
    [20099] = {
        basic = { family = "physical", start = { S.narutoClone } },
        charged = { family = "water", start = { S.narutoJutsu }, impact = { S.waterSplash } },
        ultimate = { family = "energy", start = { S.narutoJutsu }, impact = { S.narutoRasengan } },
    },
    [20100] = {
        basic = { family = "energy", start = { S.narutoJutsu }, impact = { S.energy } },
        charged = { family = "energy", start = { S.narutoJutsu }, impact = { S.narutoRasenShuriken } },
        ultimate = { family = "energy", start = { S.narutoJutsu }, impact = { S.narutoRasengan } },
    },
    [20112] = {
        basic = { family = "physical" },
        charged = { family = "lightning", start = { S.narutoJutsu }, impact = { S.sasukeChidori } },
        ultimate = { family = "lightning", start = { S.sasukeSharingan }, impact = { S.sasukeChidori } },
    },
    [20113] = {
        basic = { family = "sword" }, charged = { family = "water", impact = { S.waterSplash } },
        ultimate = { family = "water", start = { S.narutoJutsu }, impact = { S.waterSplash } },
    },
    [20115] = {
        basic = { family = "sword", start = { S.sasukeTeleport } },
        charged = { family = "sword", start = { S.sasukeTeleport } },
        ultimate = { family = "lightning", start = { S.sasukeTeleport }, impact = { S.sasukeChidori } },
    },
    [20116] = {
        basic = { family = "sword" },
        charged = { family = "fire", start = { S.sasukeSharingan }, impact = { S.sasukeAmaterasu } },
        ultimate = { family = "fire", start = { S.sasukeSharingan }, impact = { S.sasukeAmaterasu } },
    },
    [20110] = {
        basic = { family = "sword" }, charged = { family = "sword" },
        ultimate = { family = "sword" },
    },
    [20111] = {
        basic = { family = "sword" }, charged = { family = "sword" },
        ultimate = { family = "sword" },
    },
    
    [20037] = {
        basic = { family = "energy", start = { S.magic }, impact = { S.kizaruLaser } },
        charged = { family = "energy", start = { S.magic }, impact = { S.kizaruLaser } },
        ultimate = { family = "energy", start = { S.magic }, impact = { S.kizaruLaser } },
    },
    [20130] = {
        basic = { family = "tank", impact = { S.whitebeardGura } },
        charged = { family = "support", impact = { S.shield } },
        ultimate = { family = "support", impact = { S.whitebeardGura, S.shield } },
    },
    [20105] = {
        basic = { family = "physical", impact = { S.hitLight } },
        charged = { family = "fire", impact = { S.fireWhoosh, S.hitMedium } },
        ultimate = { family = "fire", impact = { S.fireWhoosh, S.hitHeavy } },
    },
    [20132] = {
        basic = { family = "tank", impact = { S.impact } },
        charged = { family = "tank", impact = { S.impact, S.armamentHaki } },
        ultimate = { family = "tank", start = { S.armamentHaki }, impact = { S.impact } },
    },
}

for _, id in ipairs({ 20124, 20125, 20126, 20127, 20128, 20133, 20134, 20135, 20136 }) do
    M.ACTIONS[id] = {
        basic = { family = "sword", impact = { S.zoroSlash } },
        charged = { family = "sword", impact = { S.zoroSlash } },
        ultimate = { family = "sword", impact = { S.zoroSlash } },
    }
end

for _, id in ipairs({ 20004, 20038, 20077, 20118 }) do
    M.ACTIONS[id] = {
        basic = { family = "sword" }, charged = { family = "sword" },
        ultimate = { family = "sword" },
    }
end

M.ACTIONS[20043] = {
    basic = { family = "physical", impact = { S.luffyPistol } },
    charged = { family = "physical", impact = { S.luffyBazooka } },
    ultimate = { family = "physical", impact = { S.luffyGatling } },
}
M.ACTIONS[20040] = {
    basic = { family = "physical" }, charged = { family = "physical" },
    ultimate = { family = "fire", impact = { S.fireWhoosh, S.hitHeavy } },
}
M.ACTIONS[20044] = {
    basic = { family = "physical" },
    charged = { family = "support", start = { S.shield }, impact = { S.shield } },
    ultimate = { family = "physical", impact = { S.hitHeavy } },
}
M.ACTIONS[20090] = {
    basic = { family = "water", impact = { S.waterSplash } },
    charged = { family = "water", impact = { S.waterSplash } },
    ultimate = { family = "water", start = { S.magic }, impact = { S.waterSplash } },
}
for _, id in ipairs({ 20046, 20049, 20050, 20054, 20057, 20064, 20070 }) do
    M.ACTIONS[id] = {
        basic = { family = "physical" }, charged = { family = "physical" },
        ultimate = { family = "physical" },
    }
end

-- Camada vinda da revisao feita no gerenciador de batalha. E um arquivo GERADO
-- (_pipeline/gerar_audio_do_site.py) com os sons que as regras do usuario
-- acrescentam por personagem e acao -- "som de energia nos ataques de Dragon
-- Ball", "risada do Brook na ultimate", e por ai. Soma ao plano proprio; nao
-- substitui, para nao apagar a linha do tempo do CombatFrameAudio.
local ok, SITE = pcall(require, "app.logic.combat_audio_site")
if not ok then SITE = {} end

local function actionOf(event)
    return event and event.action or "basic"
end

-- concatena sem repetir: o plano do jogo e a camada do site costumam ter sons
-- em comum, e tocar o mesmo arquivo duas vezes no mesmo quadro soa como eco.
local function somar(base, extra)
    if not extra or #extra == 0 then return base end
    local saida, visto = {}, {}
    for _, lista in ipairs({ base, extra }) do
        for _, som in ipairs(lista or {}) do
            if som and not visto[som] then
                visto[som] = true
                saida[#saida + 1] = som
            end
        end
    end
    return saida
end

local function doSite(unit, event, balde)
    local id = tonumber(unit and unit.id or event and event.actorId)
    local porAcao = id and SITE[id]
    local plano = porAcao and porAcao[actionOf(event)]
    return plano and plano[balde] or nil
end

function M.actionProfile(unit, event, fxKey)
    local action = actionOf(event)
    local byCharacter = M.ACTIONS[tonumber(unit and unit.id or event and event.actorId)]
    local specific = byCharacter and byCharacter[action] or nil
    local family = specific and specific.family or FX_FAMILY[fxKey]
    if not family then family = event and event.support and "support" or "physical" end
    return family, specific
end

function M.startPlan(event, unit, fxKey)
    local family, specific = M.actionProfile(unit, event, fxKey)
    local base
    if specific and specific.start then
        base = specific.start
    elseif actionOf(event) == "ultimate" and family == "physical" then
        base = { S.swing, S.attack }
    else
        base = FAMILY_START[family] or FAMILY_START.physical
    end
    return somar(base, doSite(unit, event, "start"))
end

function M.impactPlan(fxKey, event, unit)
    local family, specific = M.actionProfile(unit, event, fxKey)
    local base
    if specific and specific.impact then
        base = specific.impact
    else
        local franchise = M.franchiseFor(unit)
        if franchise == "dragon_ball" and (family == "physical" or family == "tank") then
            base = { S.dbPunch }
        elseif franchise == "dragon_ball" and family == "energy" then
            base = { S.dbEnergy }
        elseif family == "physical" then
            base = { PHYSICAL_ACCENT[actionOf(event)] or PHYSICAL_ACCENT.basic }
        elseif family == "sword" then
            base = { S.slash }
        else
            base = { FX_IMPACT[fxKey] or S.magic }
        end
    end
    return somar(base, doSite(unit, event, "impact"))
end

-- Golpe anulado nao tem contato, entao nao pode usar a familia de impacto:
-- o som certo e o do golpe cortando o ar. `reason` fica disponivel para dar
-- timbres diferentes a cada defesa no futuro (Infinito, Guarda-Sol, Sans...).
function M.dodgePlan(reason)
    return { S.miss }
end

function M.feedbackPlan(kind)
    if kind == "critical" then return { S.critical } end
    if kind == "miss" then return { S.miss } end
    -- dano por efeito continuo tinha zero retorno sonoro: a vida caia sozinha no
    -- inicio do turno e nada avisava de onde vinha.
    if kind == "burn" then return { S.fire } end
    if kind == "poison" or kind == "bleed" then return { S.hitLight } end
    return {}
end

function M.allSounds()
    local out, seen = {}, {}
    local function add(sound)
        if sound and not seen[sound] then seen[sound] = true; out[#out + 1] = sound end
    end
    for _, sound in pairs(S) do add(sound) end
    for _, actions in pairs(M.ACTIONS) do
        for _, profile in pairs(actions) do
            for _, sound in ipairs(profile.start or {}) do add(sound) end
            for _, sound in ipairs(profile.impact or {}) do add(sound) end
        end
    end
    return out
end

return M
