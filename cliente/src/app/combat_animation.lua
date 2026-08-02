local M = {}

local CombatAudio = require("app.logic.CombatAudio")
local MoveDefinitions = require("app.logic.CombatMoveDefinitions")
local TimelinePlayer = require("app.logic.CombatTimelinePlayer")
local ReactionPlayer = require("app.logic.CombatReactionPlayer")
local VfxDirector = require("app.logic.CombatVfxDirector")
local BattleFacing = require("app.logic.BattleFacing")

-- 0.20 executa as Actions em um quinto da velocidade original. A apresentacao
-- completa passa a durar cerca de 4-5 segundos, sem reescrever cada keyframe.
M.PLAYBACK_SPEED = 0.20
-- No PALCO a sequencia precisa ser legivel sem virar a cinematica de 4-5 s.
-- Com 0.38, 11 quadros duram aproximadamente 1 s e o quinto quadro (impacto)
-- aparece em ~0,37 s.
M.STAGE_PLAYBACK_SPEED = 0.38
-- Particulas precisam responder rapidamente mesmo quando a coreografia do
-- personagem esta em camera lenta. Caso contrario, o impacto parece travar.
M.FX_PLAYBACK_SPEED = 0.65

-- Velocidade em uso pela coreografia sendo MONTADA agora. A cinematica de tela
-- cheia roda em camera lenta (PLAYBACK_SPEED); o palco roda no ritmo do turno.
-- So e trocada durante a montagem das actions, que e sincrona -- nada que ja
-- esteja rodando e afetado.
local choreographySpeed = nil

local function runSlow(node, action)
    node:runAction(cc.Speed:create(action, choreographySpeed or M.PLAYBACK_SPEED))
end

-- Perfis exclusivos mantem cor, ritmo e linguagem visual coerentes com a skin.
-- Personagens sem perfil dedicado continuam usando a base da classe/arma.
M.PROFILES = {
    [20044] = { style = "box", splitY = 270, color = { 255, 92, 72 } },
    [20067] = { style = "parkour", splitY = 265, color = { 85, 190, 255 } },
    [20049] = { style = "egghead", splitY = 275, color = { 255, 220, 72 } },
    [20057] = { style = "monk", splitY = 285, color = { 115, 235, 190 } },
    [20050] = { style = "elbaf", splitY = 265, color = { 255, 142, 68 } },
    [20124] = { style = "sword", splitY = 270, color = { 255, 214, 92 } },
    [20126] = { style = "assassin", splitY = 270, color = { 196, 74, 92 } },
    [20128] = { style = "sword", splitY = 270, color = { 255, 96, 76 } },
    [20078] = { style = "caster", splitY = 280, color = { 120, 205, 255 } },
    [20079] = { style = "support", splitY = 280, color = { 206, 115, 255 } },
    [20080] = { style = "support", splitY = 280, color = { 255, 176, 92 } },
    [20081] = { style = "caster", splitY = 280, color = { 235, 72, 92 } },
    [20083] = { style = "caster", splitY = 280, color = { 188, 95, 255 } },
    [20085] = { style = "support", splitY = 280, color = { 255, 190, 135 } },
    [20088] = { style = "melee", splitY = 280, color = { 85, 195, 255 } },
    [20089] = { style = "caster", splitY = 280, color = { 255, 145, 175 } },
    [20090] = { style = "caster", splitY = 280, color = { 255, 205, 72 } },
}

local GENERIC_PROFILES = {
    sword = { style = "sword", splitY = 270, color = { 125, 215, 255 } },
    melee = { style = "melee", splitY = 270, color = { 255, 112, 72 } },
    assassin = { style = "assassin", splitY = 270, color = { 220, 105, 255 } },
    caster = { style = "caster", splitY = 280, color = { 105, 165, 255 } },
    support = { style = "support", splitY = 280, color = { 105, 235, 155 } },
    tank = { style = "tank", splitY = 265, color = { 255, 174, 72 } },
}

-- Spritesheets gerados para o combate, ja separados em quadros RGBA. O corte
-- diagonal omite os quadros 4 e 5 porque a arte gerada desenhou espadas neles.
local FX = VfxDirector.CONFIG

local function characterAnimation(name, folder)
    local frames = {}
    for index = 1, 6 do
        frames[index] = string.format("animations/%s/frame_%02d.png", folder, index)
    end
    return {
        name = name,
        visibleHeight = 560,
        frameDelay = .035,
        frames = frames,
        -- O quinto quadro coincide com o impacto disparado pela cinematica.
        sequence = { 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 },
    }
end

M.CHARACTER_ANIMATIONS = {
    [20044] = {
        name = "luffy_box_punch",
        visibleHeight = 550,
        frameDelay = .035,
        frames = {
            "animations/luffy_box/punch/frame_01.png",
            "animations/luffy_box/punch/frame_02.png",
            "animations/luffy_box/punch/frame_03.png",
            "animations/luffy_box/punch/frame_04.png",
            "animations/luffy_box/punch/frame_05.png",
            "animations/luffy_box/punch/frame_06.png",
        },
        -- Ida ate o contato e retorno para a guarda. O quadro 5 coincide com
        -- o impacto configurado em 0,7 segundo.
        sequence = { 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 },
    },
    [20067] = characterAnimation("luffy_parkour_spinning_kick",
        "luffy_parkour/spinning_kick"),
    [20049] = characterAnimation("luffy_egghead_propulsion_punch",
        "luffy_egghead/propulsion_punch"),
    [20050] = characterAnimation("luffy_elbaf_giant_punch",
        "luffy_elbaf/giant_punch"),
    [20057] = characterAnimation("luffy_monge_open_palm",
        "luffy_monge/open_palm"),
    [20124] = characterAnimation("zoro_ano_novo_iai_counter",
        "zoro_ano_novo/iai_counter"),
    [20125] = characterAnimation("zoro_carnaval_carnival_slash",
        "zoro_carnaval/carnival_slash"),
    [20126] = characterAnimation("zoro_cavaleiro_sombrio_hunter_execution",
        "zoro_cavaleiro_sombrio/hunter_execution"),
    [20128] = characterAnimation("zoro_natal_triple_slash",
        "zoro_natal/triple_slash"),
    [20078] = characterAnimation("nami_alice_wonderland_control",
        "nami_alice/wonderland_control"),
    [20079] = characterAnimation("nami_bruxa_witch_buff",
        "nami_bruxa/witch_buff"),
    [20080] = characterAnimation("nami_cantora_echo_song",
        "nami_cantora/echo_song"),
    [20081] = characterAnimation("nami_devil_demonic_contract",
        "nami_devil/demonic_contract"),
    [20083] = characterAnimation("nami_halloween_bat_confusion",
        "nami_halloween/bat_confusion"),
    [20085] = characterAnimation("nami_hora_do_cha_tea_support",
        "nami_hora_do_cha/tea_support"),
    [20088] = characterAnimation("nami_praia_volleyball",
        "nami_praia/volleyball"),
    [20089] = characterAnimation("nami_professora_academic_spell",
        "nami_professora/academic_spell"),
    [20090] = characterAnimation("nami_verao_solar_weather",
        "nami_verao/solar_weather"),
}

-- Uma skin pode ter movimentos diferentes conforme a acao. O Egghead usa o
-- soco nos ataques comuns e reserva o chute aereo para a ultimate.
M.CHARACTER_ANIMATION_VARIANTS = {
    [20049] = {
        ultimate = characterAnimation("luffy_egghead_kizaru_kick",
            "luffy_egghead/kizaru_kick"),
    },
}

-- Pacote de animacoes 2026-07-17 (prioridade ChatGPT): Dragon Ball, JJK, Naruto
-- e parte de One Piece. Registra PROFILES + CHARACTER_ANIMATIONS (ataque basico) +
-- CHARACTER_ANIMATION_VARIANTS (carregado/ultimate) para 26 personagens, reusando
-- o helper characterAnimation acima. A HUD idle (03_HUD_MAIN) e tratada a parte,
-- em MainScene, por hud_idle_data.lua.
require("app.combat_animation_pack_2026_07_17").apply(M, characterAnimation)

local ELEMENT_TOKENS = {
    fire = { "fogo", "chama", "flame", "fire", "queima", "burn", "inferno", "explos" },
    lightning = { "raio", "trovao", "thunder", "lightning", "eletri", "relamp" },
    water = { "agua", "onda", "water", "splash", "oceano", "marinha" },
    ice = { "gelo", "neve", "ice", "freeze", "congel", "glacial" },
    wind = { "vento", "wind", "tornado", "furacao", "ciclone", "rajada", "fuuton" },
}

local SWORD_TOKENS = {
    "zoro", "mihawk", "tashigi", "kaku", "shanks", "law", "sasuke",
    "samurai", "trunks", "espada", "espadachim",
}

local function hasToken(value, tokens)
    value = string.lower(tostring(value or ""))
    for _, token in ipairs(tokens) do
        if string.find(value, token, 1, true) then return true end
    end
    return false
end

local function playFx(parent, key, x, y, size, z, mirrored)
    return VfxDirector.play(parent, key, {
        x = x, y = y, size = size, z = z, mirrored = mirrored,
    }) ~= nil
end

-- Exposto para o combate no PALCO: a mesma folha de efeito usada pela cinematica
-- de tela cheia tocada na posicao do personagem, sem duplicar o carregador de
-- quadros. Retorna false quando a folha nao existe (o chamador cai no fallback).
M.playFx = playFx

-- ============================================================
-- Golpe tocado NO PALCO, sem cinematica de tela cheia: a MESMA folha de quadros
-- de CHARACTER_ANIMATIONS, so que na posicao e na altura do personagem. Existe
-- porque ataque basico e carregado deixaram de ir pra cinematica (BattleConfig.
-- cinematicActions) e ficariam sem animacao de golpe nenhuma.
--
-- O sprite entra como IRMAO da figura ocioso (o chamador esconde a ocioso
-- enquanto isto roda) porque as duas folhas tem enquadramentos diferentes:
-- trocar a textura da mesma sprite faria o personagem pular de tamanho.
--
-- Retorna sprite, duracao. Devolve nil quando o personagem nao tem folha
-- dedicada -- ai o palco fica so com a investida, sem quebrar nada.
-- ============================================================
function M.timelineFor(unit, event)
    return MoveDefinitions.forUnit(unit, event)
end

function M.impactTime(unit, event)
    return MoveDefinitions.primaryImpactTime(M.timelineFor(unit, event))
end

function M.playStageAttack(parent, ui, unit, event, height, mirrored, options)
    local animation = M.animationFor(unit, event)
    if not animation or not animation.frames or not animation.frames[1] then return nil end
    if not ui.assetUsable(animation.frames[1]) then return nil end
    options = options or {}

    -- A folha pode ter orientacao diferente da arte estatica do roster.
    -- BattleFacing mantem essas duas fontes independentes.
    mirrored = BattleFacing.shouldMirrorAnimation(unit, unit.team == "enemy")
    local sprite = ui.safeSprite(animation.frames[1])
    sprite:setAnchorPoint(0.5, 0)
    sprite:setPosition(0, 0)
    local scale = height / math.max(1, animation.visibleHeight)
    sprite:setScaleX(mirrored and -scale or scale)
    sprite:setScaleY(scale)
    parent:addChild(sprite)

    local definition = M.timelineFor(unit, event)
    local timelineDriven = definition ~= nil
    definition = definition or TimelinePlayer.fromLegacy(animation, M.STAGE_PLAYBACK_SPEED)
    local cleaned = false
    local function cleanupSprite()
        if cleaned then return end
        cleaned = true
        if sprite:getParent() then sprite:removeFromParent() end
    end
    local duration, handle = TimelinePlayer.play(definition, {
        sprite = sprite,
        motionNode = timelineDriven and options.motionNode or nil,
        eventNode = options.eventNode or parent,
        completionNode = parent,
        side = options.side or (unit.team == "player" and 1 or -1),
        travel = options.travel,
        framePath = function(frame)
            local path = animation.frames[frame]
            return path and "hud/" .. path or nil
        end,
        onPose = options.onPose,
        onAudioFrame = function(cue)
            CombatAudio.frame(unit, event, cue.sequence, cue.frame)
        end,
        onAudioGroup = function(group)
            CombatAudio.group(unit, event, group)
        end,
        onContact = options.onContact,
        onHitstop = options.onHitstop,
        onFx = options.onFx,
        onFxWindow = options.onFxWindow,
        onCamera = options.onCamera,
        onScreenFx = options.onScreenFx,
        onStateChange = options.onStateChange,
        onCancel = function(reason)
            cleanupSprite()
            if options.onCancel then options.onCancel(reason) end
        end,
        onComplete = function()
            cleanupSprite()
            if options.onComplete then options.onComplete() end
        end,
    })
    return sprite, duration, timelineDriven, handle
end

local function eventText(attacker, event)
    return string.lower(table.concat({
        tostring(attacker and attacker.name or ""),
        tostring(attacker and attacker.baseCharacter or ""),
        tostring(event and event.skillName or ""),
        tostring(event and event.support and event.support.keyword or ""),
        tostring(event and event.statusApplied and event.statusApplied.keyword or ""),
    }, " "))
end

local function elementalFx(attacker, event)
    local text = eventText(attacker, event)
    for effect, tokens in pairs(ELEMENT_TOKENS) do
        if hasToken(text, tokens) then return effect end
    end
    return nil
end

local function attackFx(attacker, event, profile)
    local elemental = elementalFx(attacker, event)
    if elemental then return elemental end
    if profile.style == "sword" then
        return event and event.action == "ultimate" and "sword_cross" or "sword_diagonal"
    end
    if profile.style == "tank" then return "shockwave" end
    if profile.style == "caster" or profile.style == "egghead" then
        return "energy_projectile"
    end
    return "impact_physical"
end

local function supportFx(event)
    local keyword = event and event.support and event.support.keyword
    if keyword == "shield" then return "shield_form" end
    return "healing"
end

local function impactCount(attacker, profile, ultimate)
    if not ultimate then return 1 end
    if tonumber(attacker and attacker.id) == 20105 then return 4 end
    if profile.style == "sword" or profile.style == "assassin" then return 3 end
    return 1
end

local function playImpactAudioSequence(parent, effect, event, count, attacker)
    CombatAudio.impact(effect, event, attacker)
    if count <= 1 then return end
    local actions = {}
    for _ = 2, count do
        actions[#actions + 1] = cc.DelayTime:create(.055)
        actions[#actions + 1] = cc.CallFunc:create(function()
            CombatAudio.impact(effect, { action = "followup" }, attacker)
        end)
    end
    runSlow(parent, cc.Sequence:create(unpack(actions)))
end

local function hasAbsorbedHit(event)
    for _, hit in ipairs(event and event.hits or {}) do
        if (hit.absorbed or 0) > 0 then return true end
    end
    return false
end

local function hasNegativeStatus(event)
    local keyword = event and event.statusApplied and event.statusApplied.keyword
    return keyword == "stun" or keyword == "silence" or keyword == "control"
        or keyword == "poison" or keyword == "bleed" or keyword == "debuff"
end

function M.profileFor(unit)
    if not unit then return nil end
    local specific = M.PROFILES[tonumber(unit.id)]
    if specific then return specific end
    local identity = tostring(unit.name or "") .. " "
        .. tostring(unit.baseCharacter or "") .. " "
        .. tostring(unit.kit and unit.kit.basic and unit.kit.basic.name or "")
    if hasToken(identity, SWORD_TOKENS) then return GENERIC_PROFILES.sword end
    if unit.type == "tank" then return GENERIC_PROFILES.tank end
    if unit.type == "assassino" then return GENERIC_PROFILES.assassin end
    if unit.type == "skill" then return GENERIC_PROFILES.caster end
    if unit.type == "suporte" then return GENERIC_PROFILES.support end
    return GENERIC_PROFILES.melee
end

function M.hasProfile(unit)
    return type(unit) == "table" and M.profileFor(unit) ~= nil
end

function M.effectFor(unit, event)
    local profile = M.profileFor(unit)
    if not profile then return nil end
    if event and event.support then return supportFx(event) end
    return attackFx(unit, event, profile)
end

function M.animationFor(unit, event)
    if not unit then return nil end
    local id = tonumber(unit.id)
    local variants = M.CHARACTER_ANIMATION_VARIANTS[id]
    if variants and event and variants[event.action] then
        return variants[event.action]
    end
    return M.CHARACTER_ANIMATIONS[id]
end

local function color4(profile, alpha)
    local c = profile.color
    return cc.c4f(c[1] / 255, c[2] / 255, c[3] / 255, alpha or 1)
end

local function createWhole(ui, unit, parent, height, mirrored, opacity, animation)
    local sprite = ui.safeSprite(animation and animation.frames[1]
        or unit.fullbody or unit.portrait)
    sprite:setAnchorPoint(0.5, 0)
    sprite:setPosition(0, 0)
    local size = sprite:getContentSize()
    local sourceHeight = animation and animation.visibleHeight or size.height
    local scale = height / math.max(1, sourceHeight)
    sprite:setScaleX(mirrored and -scale or scale)
    sprite:setScaleY(scale)
    sprite:setOpacity(opacity or 255)
    parent:addChild(sprite)
    return sprite
end

local function createPuppet(ui, unit, parent, height, mirrored, profile, animation)
    local puppet = cc.Node:create()
    parent:addChild(puppet)
    local scale = height / 560
    puppet:setScaleX(mirrored and -scale or scale)
    puppet:setScaleY(scale)
    local body = ui.safeSprite(animation and animation.frames[1]
        or unit.fullbody or unit.portrait)
    body:setAnchorPoint(0.5, 0)
    body:setPosition(0, 0)
    local content = body:getContentSize()
    body:setScale(560 / math.max(1, animation and animation.visibleHeight or content.height))
    puppet:addChild(body, 1)

    -- Mantido como pivô logico para as coreografias existentes, mas sem cortar
    -- a arte. A rotacao real do tronco vira uma sequencia de sprites dedicada.
    local upperPivot = cc.Node:create()
    upperPivot:setPosition(0, profile.splitY)
    puppet:addChild(upperPivot, 2)
    puppet.upperPivot = upperPivot
    puppet.body = body
    return puppet
end


local function animateCharacterFrames(sprite, animation, unit, event)
    if not animation then return end
    TimelinePlayer.play(TimelinePlayer.fromLegacy(animation, M.PLAYBACK_SPEED), {
        sprite = sprite,
        eventNode = sprite,
        framePath = function(frame)
            local path = animation.frames[frame]
            return path and "hud/" .. path or nil
        end,
        onAudioFrame = function(cue)
            CombatAudio.frame(unit, event, cue.sequence, cue.frame)
        end,
    })
end

local function impactBurst(parent, x, y, profile, ultimate)
    local burst = cc.DrawNode:create()
    local rays = ultimate and 18 or 12
    local inner, outer = ultimate and 18 or 12, ultimate and 82 or 55
    for index = 1, rays do
        local angle = (index - 1) * math.pi * 2 / rays
        burst:drawSegment(
            cc.p(math.cos(angle) * inner, math.sin(angle) * inner),
            cc.p(math.cos(angle) * outer, math.sin(angle) * outer),
            ultimate and 3 or 2, color4(profile, .95))
    end
    if profile.style == "sword" then
        burst:drawSegment(cc.p(-outer, -outer * .55), cc.p(outer, outer * .55),
            ultimate and 7 or 5, color4(profile, 1))
        burst:drawSegment(cc.p(-outer * .75, outer * .65), cc.p(outer * .75, -outer * .65),
            ultimate and 4 or 3, color4(profile, .72))
    end
    burst:drawCircle(cc.p(0, 0), ultimate and 30 or 20, 0, 32, false, color4(profile, 1))
    burst:setPosition(x, y)
    burst:setScale(.25)
    parent:addChild(burst, 8)
    runSlow(burst, cc.Sequence:create(
        cc.ScaleTo:create(.09, 1.15),
        cc.Spawn:create(cc.ScaleTo:create(.16, 1.55), cc.FadeOut:create(.16)),
        cc.RemoveSelf:create()))
end

local function aura(parent, x, y, profile, ultimate)
    local ring = cc.DrawNode:create()
    ring:drawCircle(cc.p(0, 0), ultimate and 78 or 54, 0, 48, false, color4(profile, .85))
    ring:drawCircle(cc.p(0, 0), ultimate and 64 or 42, 0, 48, false, color4(profile, .45))
    ring:setPosition(x, y)
    ring:setScale(.45)
    parent:addChild(ring, 1)
    runSlow(ring, cc.Sequence:create(
        cc.Spawn:create(cc.ScaleTo:create(.34, 1.2), cc.FadeOut:create(.34)),
        cc.RemoveSelf:create()))
end

local function afterimages(ui, unit, parent, x, y, side, profile, animation, mirrored)
    for index = 1, 3 do
        local ghostRoot = cc.Node:create()
        ghostRoot:setPosition(x - side * index * 19, y)
        parent:addChild(ghostRoot, 2)
        local ghost = createWhole(ui, unit, ghostRoot, 245, mirrored,
            75 - index * 12, animation)
        ghost:setColor(cc.c3b(profile.color[1], profile.color[2], profile.color[3]))
        runSlow(ghost, cc.Sequence:create(
            cc.DelayTime:create(index * .025),
            cc.FadeOut:create(.20)))
        runSlow(ghostRoot, cc.Sequence:create(
            cc.DelayTime:create(index * .025),
            cc.MoveBy:create(.20, cc.p(-side * 20, 0)),
            cc.RemoveSelf:create()))
    end
end

local function animatePuppet(puppet, profile, side, travel, ultimate, animation)
    local upper = puppet.upperPivot
    if profile.style == "box" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.11, -side * 9),
            cc.RotateTo:create(.07, side * 17),
            cc.RotateTo:create(.10, -side * 5),
            cc.RotateTo:create(.12, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.MoveBy:create(.11, cc.p(-side * 15, -3)),
            cc.MoveBy:create(.09, cc.p(side * travel, 3)),
            cc.MoveBy:create(.08, cc.p(-side * 18, 0)),
            cc.MoveBy:create(.08, cc.p(side * 24, 0)),
            cc.MoveBy:create(.22, cc.p(-side * (travel - 9), 0))))
    elseif profile.style == "parkour" then
        if animation then
            -- Os quadros dedicados ja desenham a rotacao do chute. Girar o
            -- sprite inteiro novamente criava uma rotacao dupla e quebrada.
            runSlow(puppet, cc.Sequence:create(
                cc.JumpBy:create(.34, cc.p(side * travel, 0), ultimate and 58 or 42, 1),
                cc.MoveBy:create(.25, cc.p(-side * travel, 0))))
        else
            runSlow(puppet, cc.Sequence:create(
                cc.Spawn:create(cc.JumpBy:create(.34, cc.p(side * travel, 0), ultimate and 90 or 65, 1),
                    cc.RotateBy:create(.34, -side * (ultimate and 330 or 185))),
                cc.Spawn:create(cc.MoveBy:create(.25, cc.p(-side * travel, 0)), cc.RotateTo:create(.25, 0))))
        end
        runSlow(upper, cc.Sequence:create(cc.RotateTo:create(.15, side * 12), cc.RotateTo:create(.22, 0)))
    elseif profile.style == "egghead" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.10, -side * 13), cc.RotateTo:create(.09, side * 18),
            cc.RotateTo:create(.18, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.ScaleBy:create(.10, .88, 1.12),
            cc.Spawn:create(cc.MoveBy:create(.14, cc.p(side * travel, 18)), cc.ScaleBy:create(.14, 1.28, .82)),
            cc.Spawn:create(cc.MoveBy:create(.26, cc.p(-side * travel, -18)),
                cc.ScaleBy:create(.26, 1 / 1.1264, 1 / .9184))))
    elseif profile.style == "monk" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.18, -side * 5), cc.RotateTo:create(.18, side * 5), cc.RotateTo:create(.16, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.Spawn:create(cc.MoveBy:create(.20, cc.p(0, 24)), cc.ScaleBy:create(.20, 1.08)),
            cc.MoveBy:create(.13, cc.p(side * travel * .55, 0)),
            cc.MoveBy:create(.24, cc.p(-side * travel * .55, -24)),
            cc.ScaleBy:create(.12, 1 / 1.08)))
    elseif profile.style == "sword" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.15, -side * 12), cc.RotateTo:create(.07, side * 24),
            cc.RotateTo:create(.20, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.MoveBy:create(.14, cc.p(-side * 18, 0)),
            cc.MoveBy:create(.08, cc.p(side * travel, 3)),
            cc.DelayTime:create(.07),
            cc.MoveBy:create(.24, cc.p(-side * (travel - 18), -3))))
    elseif profile.style == "assassin" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.11, side * 14), cc.RotateTo:create(.15, -side * 8),
            cc.RotateTo:create(.17, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.Spawn:create(cc.MoveBy:create(.12, cc.p(side * travel, 20)), cc.FadeTo:create(.12, 70)),
            cc.FadeTo:create(.05, 255),
            cc.MoveBy:create(.10, cc.p(side * 25, -20)),
            cc.MoveBy:create(.24, cc.p(-side * (travel + 25), 0))))
    elseif profile.style == "caster" or profile.style == "support" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.18, -side * 7), cc.RotateTo:create(.16, side * 7),
            cc.RotateTo:create(.18, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.Spawn:create(cc.MoveBy:create(.20, cc.p(0, 22)), cc.ScaleBy:create(.20, 1.06)),
            cc.MoveBy:create(.16, cc.p(side * travel * .35, 0)),
            cc.MoveBy:create(.23, cc.p(-side * travel * .35, -22)),
            cc.ScaleBy:create(.10, 1 / 1.06)))
    elseif profile.style == "tank" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.20, -side * 11), cc.RotateTo:create(.08, side * 17),
            cc.RotateTo:create(.20, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.MoveBy:create(.18, cc.p(-side * 16, 0)),
            cc.Spawn:create(cc.MoveBy:create(.12, cc.p(side * travel * .78, -8)),
                cc.ScaleBy:create(.12, 1.10)),
            cc.DelayTime:create(.10),
            cc.Spawn:create(cc.MoveBy:create(.28, cc.p(-side * (travel * .78 - 16), 8)),
                cc.ScaleBy:create(.28, 1 / 1.10))))
    elseif profile.style == "melee" then
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.12, -side * 9), cc.RotateTo:create(.07, side * 16),
            cc.RotateTo:create(.17, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.MoveBy:create(.12, cc.p(-side * 12, -2)),
            cc.MoveBy:create(.10, cc.p(side * travel * .88, 4)),
            cc.MoveBy:create(.22, cc.p(-side * (travel * .88 - 12), -2))))
    else -- Elbaf: peso, antecipacao longa e impacto curto.
        runSlow(upper, cc.Sequence:create(
            cc.RotateTo:create(.18, -side * 15),
            cc.RotateTo:create(.08, side * 22),
            cc.RotateTo:create(.20, 0)))
        runSlow(puppet, cc.Sequence:create(
            cc.MoveBy:create(.17, cc.p(-side * 22, 5)),
            cc.Spawn:create(cc.MoveBy:create(.10, cc.p(side * travel, -12)), cc.ScaleBy:create(.10, 1.12)),
            cc.DelayTime:create(.08),
            cc.Spawn:create(cc.MoveBy:create(.27, cc.p(-side * (travel - 22), 7)),
                cc.ScaleBy:create(.27, 1 / 1.12))))
    end
end

-- ============================================================
-- Coreografia de golpe aplicada a um NODE qualquer -- o palco usa no wrapper do
-- personagem. E EXATAMENTE a mesma de animatePuppet que a cinematica usa, no
-- ritmo do turno em vez de camera lenta.
--
-- Existe porque a maioria do roster generico NAO tem folha de quadros dedicada:
-- sem isso, o ataque basico dessas unidades ficava sem golpe nenhum quando saiu
-- da cinematica. Com perfil (todo mundo tem, nem que seja o generico da classe),
-- cada uma ataca com a linguagem da propria classe.
--
-- Todas as sequencias de animatePuppet fecham em deslocamento liquido zero, ou
-- seja, o personagem volta sozinho para a marca dele no palco.
-- ============================================================
function M.playStageChoreography(node, unit, event, travel)
    local profile = M.profileFor(unit)
    if not profile then return false end
    -- animatePuppet exige o pivo logico do tronco; criado uma vez e reusado,
    -- senao cada golpe pendurava um node novo no personagem.
    if not node.upperPivot then
        local pivot = cc.Node:create()
        node:addChild(pivot)
        node.upperPivot = pivot
    end
    local previous = choreographySpeed
    choreographySpeed = M.STAGE_PLAYBACK_SPEED
    animatePuppet(node, profile, unit.team == "player" and 1 or -1, travel or 84,
        event and event.action == "ultimate", M.animationFor(unit, event))
    choreographySpeed = previous
    return true
end

function M.create(scene, ui, battleTeams)
    local controller = { activeHandle = nil }
    local root = cc.Node:create()
    root:setVisible(false)
    scene:addChild(root, 55)

    -- Compila antes da primeira escolha: o JSON de timelines e grande o
    -- suficiente para causar uma pausa perceptivel se for lido no contato.
    MoveDefinitions.preloadForTeams(battleTeams)

    -- Carrega somente as animacoes das unidades desta batalha. O catalogo
    -- completo ja passa de 100 quadros e nao deve penalizar combates que usam
    -- apenas personagens sem sequencia dedicada.
    local loaded = {}
    for _, team in ipairs(battleTeams or {}) do
        for _, unit in ipairs(team) do
            local animations = { M.animationFor(unit) }
            for _, animation in pairs(M.CHARACTER_ANIMATION_VARIANTS[tonumber(unit.id)] or {}) do
                animations[#animations + 1] = animation
            end
            for _, animation in ipairs(animations) do
                if animation and not loaded[animation.name] then
                    loaded[animation.name] = true
                    for _, frame in ipairs(animation.frames) do
                        display.loadImage("hud/" .. frame)
                    end
                end
            end
        end
    end
    CombatAudio.preload(battleTeams)

    function controller:cancel(reason)
        if self.activeHandle then self.activeHandle:cancel(reason or "cinematic_cancelled") end
        self.activeHandle = nil
        root:stopAllActions()
        root:removeAllChildren()
        root:setPosition(0, 0)
        root:setScale(1)
        root:setVisible(false)
    end

    function controller:play(attacker, target, event, options)
        local profile = M.profileFor(attacker)
        if not profile or not attacker or not target then return false end
        options = options or {}
        self:cancel("new_cinematic")
        root:stopAllActions()
        root:removeAllChildren()
        root:setVisible(true)
        local W, H = display.width, display.height
        local ultimate = event and event.action == "ultimate"
        local supportive = event and event.support ~= nil
        local side = attacker.team == "player" and 1 or -1
        local startX = display.cx - side * 165
        local targetX = display.cx + side * 145
        local groundY = display.cy - 145
        -- As timelines usam deslocamento normalizado (0..1). A distancia
        -- anterior parava o atacante no centro da tela e deixava um vao grande
        -- ate o alvo, fazendo o golpe parecer um efeito disparado a distancia.
        -- Mantemos uma pequena folga para que as silhuetas encostem sem se
        -- sobrepor por completo.
        local contactGap = ultimate and 35 or 45
        local travel = math.abs(targetX - startX) - contactGap

        -- A tomada antiga clareava apenas uma faixa de 330 px; durante o flash
        -- ela virava um retangulo cinza evidente. O veu agora cobre o palco
        -- inteiro e as barras criam enquadramento sem parecer um painel de UI.
        local dim = cc.LayerColor:create(
            cc.c4b(5, 7, 12, ultimate and 148 or 108), W, H)
        dim:setPosition(display.left, display.bottom)
        root:addChild(dim, 0)
        if ultimate then
            local barHeight = 34
            local bottomBar = cc.LayerColor:create(cc.c4b(0, 0, 0, 225), W, barHeight)
            bottomBar:setPosition(display.left, display.bottom)
            root:addChild(bottomBar, 1)
            local topBar = cc.LayerColor:create(cc.c4b(0, 0, 0, 225), W, barHeight)
            topBar:setPosition(display.left, display.top - barHeight)
            root:addChild(topBar, 1)
        end

        local characterAnimation = M.animationFor(attacker, event)
        aura(root, startX, groundY + 125, profile, ultimate)
        local attackerMirrored = BattleFacing.shouldMirrorAnimation(attacker,
            attacker.team == "enemy")
        -- Sasuke usa teleporte, nao clones. O afterimage generico de assassino
        -- fazia parecer que uma copia dele recebia a ordem e atacava sozinha.
        local attackerName = string.lower(attacker.name or "")
        local useAfterimages = (profile.style == "assassin" or profile.style == "parkour")
            and not string.find(attackerName, "sasuke", 1, true)
        if useAfterimages then
            afterimages(ui, attacker, root, startX, groundY, side, profile,
                characterAnimation, attackerMirrored)
        end
        if useAfterimages then
            playFx(root, "speed_trail", display.cx - side * 18, groundY + 122,
                ultimate and 345 or 285, 4, side < 0)
        end

        local targetRoot = cc.Node:create()
        targetRoot:setPosition(targetX, groundY)
        root:addChild(targetRoot, 3)
        local targetSprite = createWhole(ui, target, targetRoot, 238,
            BattleFacing.shouldMirror(target, target.team == "enemy"), 225)

        local attackerRoot = cc.Node:create()
        attackerRoot:setPosition(startX, groundY)
        root:addChild(attackerRoot, 5)
        local puppet = createPuppet(ui, attacker, attackerRoot, ultimate and 285 or 258,
            attackerMirrored, profile, characterAnimation)
        local timeline = M.timelineFor(attacker, event)
        if timeline then
            local function contact(marker)
                ReactionPlayer.play({ body = targetRoot, figure = targetSprite }, marker, {
                    direction = side, baseX = targetX, baseY = groundY,
                })

                local effect = marker.fx or M.effectFor(attacker, event)
                local size = FX[effect].size * (marker.primary and 1.22 or .88)
                if not playFx(root, effect, targetX - side * 18, groundY + 135,
                    size, 8, side > 0) then
                    impactBurst(root, targetX - side * 28, groundY + 130,
                        profile, marker.primary or ultimate)
                end
                if marker.primary and hasAbsorbedHit(event) then
                    playFx(root, "shield_break", targetX, groundY + 138,
                        FX.shield_break.size, 10, side > 0)
                elseif marker.primary and hasNegativeStatus(event) then
                    playFx(root, "debuff", targetX, groundY + 145,
                        FX.debuff.size, 10, side > 0)
                end
                if marker.primary and options.onPrimaryContact then
                    options.onPrimaryContact(marker)
                end
                if options.onContact then options.onContact(marker) end
            end

            local function timelineFx(marker)
                local actorAnchor = marker.anchor == "actor"
                local x = actorAnchor and startX or targetX
                local y = groundY + (actorAnchor and 142 or 135)
                local base = FX[marker.cue]
                if base then
                    playFx(root, marker.cue, x, y,
                        base.size * tonumber(marker.scale or 1),
                        marker.layer == "anticipation" and 4 or 9, side > 0)
                end
            end

            local function timelineCamera(marker)
                local strength = math.max(0, math.min(1, tonumber(marker.strength or 0)))
                local flash = cc.LayerColor:create(
                    cc.c4b(255, 255, 255, math.floor(16 + strength * 38)), W, H)
                flash:setPosition(display.left, display.bottom)
                root:addChild(flash, 12)
                flash:runAction(cc.Sequence:create(
                    cc.FadeOut:create(tonumber(marker.duration or .14)),
                    cc.RemoveSelf:create()))
                if marker.mode == "impact" then
                    local amplitude = 4 + strength * 11
                    root:runAction(cc.Sequence:create(
                        cc.MoveTo:create(.022, cc.p(-side * amplitude, 3 * strength)),
                        cc.MoveTo:create(.024, cc.p(side * amplitude * .68, -2 * strength)),
                        cc.MoveTo:create(.026, cc.p(-side * amplitude * .34, strength)),
                        cc.EaseSineOut:create(cc.MoveTo:create(.045, cc.p(0, 0)))))
                end
            end

            local function timelineScreenFx(marker)
                local mode = marker.mode or "white_flash"
                local color = mode == "dim" and cc.c4b(0, 0, 0, 0)
                    or cc.c4b(255, 255, 255, 0)
                local flash = cc.LayerColor:create(color, W, H)
                flash:setPosition(display.left, display.bottom)
                flash:setOpacity(0)
                root:addChild(flash, 13)
                flash:runAction(cc.Sequence:create(
                    cc.FadeTo:create(tonumber(marker.inDuration or .025),
                        math.min(96, tonumber(marker.opacity or 96))),
                    cc.DelayTime:create(tonumber(marker.duration or .045)),
                    cc.FadeOut:create(tonumber(marker.outDuration or .11)),
                    cc.RemoveSelf:create()))
            end

            local duration, handle = TimelinePlayer.play(timeline, {
                sprite = puppet.body,
                motionNode = puppet,
                eventNode = attackerRoot,
                side = side,
                travel = travel,
                framePath = function(frame)
                    local path = characterAnimation and characterAnimation.frames[frame]
                    return path and "hud/" .. path or nil
                end,
                onAudioFrame = function(cue)
                    CombatAudio.frame(attacker, event, cue.sequence, cue.frame)
                end,
                onAudioGroup = function(group)
                    CombatAudio.group(attacker, event, group)
                end,
                onContact = contact,
                onFx = timelineFx,
                onCamera = timelineCamera,
                onScreenFx = timelineScreenFx,
                onCancel = function(reason)
                    root:setPosition(0, 0)
                    root:setScale(1)
                    root:removeAllChildren()
                    root:setVisible(false)
                    self.activeHandle = nil
                    if options.onCancel then options.onCancel(reason) end
                end,
            })
            self.activeHandle = handle
            local totalDuration = duration + .42
            root:runAction(cc.Sequence:create(
                cc.DelayTime:create(totalDuration),
                cc.CallFunc:create(function()
                    root:removeAllChildren()
                    root:setPosition(0, 0)
                    root:setVisible(false)
                    self.activeHandle = nil
                    if options.onComplete then options.onComplete() end
                end)))
            return true, totalDuration, handle
        else
            animateCharacterFrames(puppet.body, characterAnimation, attacker, event)
            animatePuppet(puppet, profile, side, travel, ultimate, characterAnimation)

            if supportive then
                runSlow(targetRoot, cc.Sequence:create(
                    cc.DelayTime:create(.13),
                    cc.Spawn:create(cc.MoveBy:create(.15, cc.p(0, 14)), cc.ScaleBy:create(.15, 1.06)),
                    cc.Spawn:create(cc.MoveBy:create(.22, cc.p(0, -14)), cc.ScaleBy:create(.22, 1 / 1.06))))
                runSlow(targetSprite, cc.Sequence:create(
                    cc.DelayTime:create(.13),
                    cc.TintTo:create(.08, 105, 255, 160),
                    cc.TintTo:create(.22, 255, 255, 255)))
            else
                runSlow(targetRoot, cc.Sequence:create(
                    cc.DelayTime:create(profile.style == "elbaf" and .18 or .13),
                    cc.MoveBy:create(.045, cc.p(side * 16, 2)),
                    cc.MoveBy:create(.045, cc.p(-side * 25, -4)),
                    cc.MoveBy:create(.055, cc.p(side * 9, 2))))
                runSlow(targetSprite, cc.Sequence:create(
                    cc.DelayTime:create(profile.style == "elbaf" and .18 or .13),
                    cc.TintTo:create(.04, 255, 95, 80),
                    cc.TintTo:create(.13, 255, 255, 255)))
            end

            runSlow(root, cc.Sequence:create(
                cc.DelayTime:create(profile.style == "elbaf" and .18 or .14),
                cc.CallFunc:create(function()
                    if options.onPrimaryContact then
                        options.onPrimaryContact({
                            primary = true,
                            strength = ultimate and "ultimate" or "heavy",
                            reaction = ultimate and "heavy" or "medium",
                            hitstop = ultimate and .13 or .06,
                        })
                    end
                    if supportive then
                        local effect = supportFx(event)
                        CombatAudio.impact(effect, event, attacker)
                        local size = FX[effect].size * (ultimate and 1.18 or 1)
                        if not playFx(root, effect, targetX, groundY + 132, size, 8, side > 0) then
                            aura(root, targetX, groundY + 125, GENERIC_PROFILES.support, ultimate)
                        end
                    else
                        local effect = M.effectFor(attacker, event)
                        playImpactAudioSequence(root, effect, event,
                            math.max(impactCount(attacker, profile, ultimate),
                                CombatAudio.hitCount(event)), attacker)
                        local size = FX[effect].size * (ultimate and 1.22 or 1)
                        if not playFx(root, effect, targetX - side * 18, groundY + 135,
                            size, 8, side > 0) then
                            impactBurst(root, targetX - side * 28, groundY + 130, profile, ultimate)
                        end
                        if hasAbsorbedHit(event) then
                            playFx(root, "shield_break", targetX, groundY + 138,
                                FX.shield_break.size, 10, side > 0)
                        elseif hasNegativeStatus(event) then
                            playFx(root, "debuff", targetX, groundY + 145,
                                FX.debuff.size, 10, side > 0)
                        end
                    end
                end),
                cc.DelayTime:create(ultimate and .78 or .58),
                cc.CallFunc:create(function()
                    root:removeAllChildren()
                    root:setVisible(false)
                    if options.onComplete then options.onComplete() end
                end)))
            local impactDelay = profile.style == "elbaf" and .18 or .14
            return true, impactDelay + (ultimate and .78 or .58)
        end
    end

    return controller
end

return M
