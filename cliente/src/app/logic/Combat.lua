local Health = require("app.logic.BattleHealth")
--[[
Combat.lua

Resolvedor puro do combate automatico 6x6. Cada unidade possui somente:
  - ataque basico;
  - ataque basico carregado automatico;
  - ultimate;
  - passiva ja refletida nos atributos efetivos.

O modulo nao depende de Cocos e e a fonte unica para dano, IA, alvos, turnos,
efeitos, defesa fisica/magica e fases de boss.
]]

local M = {}

local Config = require("app.logic.BattleConfig")
local DamageFormula = require("app.logic.DamageFormula")
local Economy = require("app.logic.Economy")
local BattleRandom = require("app.logic.BattleRandom")
local Skills = require("app.logic.Skills")
local Effects = require("app.logic.Effects")
local CharacterKits = require("app.logic.CharacterKits")
local BattleEvents = require("app.logic.BattleEvents")
local BEATS = require("app.logic.CharacterData").CLASS_BEATS
local CLASS_CRIT = require("app.logic.CharacterData").CLASS_CRIT_BONUS

M.CONFIG = Config
M.BALANCE = {
    minDifficulty = Config.enemy.minDifficulty,
    maxDifficulty = Config.enemy.maxDifficulty,
    maxDirectDamagePct = Config.maxDirectDamagePct,
    normal = {
        hp = Config.enemy.normal.hp,
        atk = Config.enemy.normal.atk,
        def = Config.enemy.normal.defPhysical,
    },
    boss = {
        hp = Config.enemy.boss.hp,
        atk = Config.enemy.boss.atk,
        def = Config.enemy.boss.defPhysical,
    },
}

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

function M.isAlive(unit)
    return unit ~= nil and (unit.hp or 0) > 0
end

function M.hpPct(unit)
    return (unit and unit.maxHp or 0) > 0 and unit.hp / unit.maxHp or 0
end

function M.scaleOpponent(playerStats, difficulty, opts)
    opts = opts or {}
    difficulty = clamp(tonumber(difficulty) or 1,
        Config.enemy.minDifficulty, Config.enemy.maxDifficulty)
    local profile = opts.boss and Config.enemy.boss or Config.enemy.normal
    -- playerStats normalmente ja e uma unidade de combate e, portanto, ja
    -- contem combatHpMultiplier. Volta ao HP de ficha antes de criar o rival;
    -- makeRawUnit aplicara o multiplicador uma unica vez aos dois lados.
    local sourceHp = (playerStats.maxHp or playerStats.hp or 1)
    if playerStats.combatHpScaled then sourceHp = sourceHp / Config.combatHpMultiplier end
    local hp = math.max(1, math.floor(sourceHp *
        difficulty * profile.hp))
    local physical = playerStats.defPhysical or playerStats.def or 0
    local magical = playerStats.defMagical or playerStats.def or physical
    return {
        hp = hp,
        maxHp = hp,
        atk = math.max(1, math.floor((playerStats.atk or 1) * difficulty * profile.atk)),
        def = math.max(0, math.floor(physical * difficulty * profile.defPhysical)),
        defPhysical = math.max(0, math.floor(physical * difficulty * profile.defPhysical)),
        defMagical = math.max(0, math.floor(magical * difficulty * profile.defMagical)),
        critRate = clamp(tonumber(opts.critRate) or 0.05, 0, 0.35),
        boss = opts.boss == true,
        difficulty = difficulty,
    }
end

-- Escala os atributos proprios de um inimigo ate o poder-alvo do modo. Ao
-- contrario de scaleOpponent, nao deriva nenhum atributo do personagem do
-- jogador, portanto evoluir a equipe continua trazendo vantagem na campanha.
function M.scaleOpponentBase(baseStats, statScale, opts)
    opts = opts or {}
    statScale = clamp(tonumber(statScale) or 1,
        Config.enemy.minStatScale, Config.enemy.maxStatScale)
    local profile = opts.boss and Config.enemy.boss or Config.enemy.normal
    local hp = math.max(1, math.floor((baseStats.hp or baseStats.maxHp or 1) * statScale * profile.hp))
    local physical = baseStats.defPhysical or baseStats.def or 0
    local magical = baseStats.defMagical or baseStats.def or physical
    return {
        hp = hp,
        maxHp = hp,
        atk = math.max(1, math.floor((baseStats.atk or 1) * statScale * profile.atk)),
        def = math.max(0, math.floor(physical * statScale * profile.defPhysical)),
        defPhysical = math.max(0, math.floor(physical * statScale * profile.defPhysical)),
        defMagical = math.max(0, math.floor(magical * statScale * profile.defMagical)),
        critRate = clamp(tonumber(opts.critRate) or baseStats.critRate or 0.05, 0, 0.35),
        critResist = baseStats.critResist or 0,
        dodge = baseStats.dodge or 0,
        accuracy = baseStats.accuracy or 0,
        block = baseStats.block or 0,
        boss = opts.boss == true,
        statScale = statScale,
    }
end

function M.capDirectDamage(target, damage, capPct)
    local maximum = math.max(1, math.floor((target.maxHp or target.hp or 1) *
        (capPct or Config.maxDirectDamagePct)))
    return math.min(math.max(0, math.floor(damage or 0)), maximum)
end

function M.typeMultiplier(atkType, defType)
    if BEATS[atkType] == defType then return 1.25, 1 end
    if BEATS[defType] == atkType then return 0.80, -1 end
    return 1.0, 0
end

local function finishUnit(unit, char, team, slot)
    unit.id = unit.id or char.id
    unit.name = unit.name or char.name or ("Unit " .. tostring(unit.id))
    unit.type = unit.type or char.charType or "atk"
    unit.damageType = unit.damageType or char.damageType or 1
    unit.portrait = unit.portrait or char.portrait
    unit.fullbody = unit.fullbody or char.fullbody
    unit.rarityName = unit.rarityName or char.rarityName
    unit.team = team or unit.team
    unit.slot = slot or unit.slot or 1
    unit.row = Config.rowForSlot(unit.slot)
    unit.sp, unit.maxSp = unit.sp or 0, unit.maxSp or 100
    unit.charge, unit.maxCharge = unit.charge or 0, unit.maxCharge or Config.chargeMax
    unit.combo = unit.combo or 0
    unit.kit = unit.kit or Skills.kitFor(char)
    unit.type = unit.kit.class or unit.type
    unit.passive = unit.kit.passive
    unit.bossPhase = unit.bossPhase or 1
    unit.combatHpScaled = true
    return unit
end

function M.makeUnit(char, effStats, team, slot)
    effStats = effStats or {}
    local hp = math.max(1, math.floor((effStats.hp or char.hpBase or 1000)
        * Config.combatHpMultiplier))
    local physical = math.floor(effStats.defPhysical or char.defPhysicalBase or 50)
    local magical = math.floor(effStats.defMagical or char.defMagicalBase or physical)
    return finishUnit({
        maxHp = hp,
        hp = hp,
        atk = math.floor(effStats.atk or char.atkBase or 100),
        def = physical,
        defPhysical = physical,
        defMagical = magical,
        critRate = effStats.critRate or char.critRateBase or 0.05,
    }, char, team, slot)
end

function M.makeRawUnit(spec)
    local hp = math.max(1, math.floor((spec.hp or 1000) * Config.combatHpMultiplier))
    local physical = math.floor(spec.defPhysical or spec.def or 50)
    local magical = math.floor(spec.defMagical or spec.def or physical)
    return finishUnit({
        id = spec.id,
        name = spec.name or "Inimigo",
        type = spec.type or "atk",
        damageType = spec.damageType or 1,
        portrait = spec.portrait,
        fullbody = spec.fullbody,
        rarityName = spec.rarityName,
        maxHp = hp,
        hp = hp,
        atk = math.floor(spec.atk or 100),
        def = physical,
        defPhysical = physical,
        defMagical = magical,
        critRate = spec.critRate or 0,
        boss = spec.boss == true,
        difficulty = spec.difficulty,
        kit = spec.kit,
    }, { id = spec.id or 1, damageType = spec.damageType or 1 }, spec.team, spec.slot)
end

function M.aliveMembers(list)
    local out = {}
    for _, unit in ipairs(list or {}) do
        if M.isAlive(unit) then out[#out + 1] = unit end
    end
    return out
end

function M.availableActors(battle, team, actedSlots)
    local out = {}
    actedSlots = actedSlots or {}
    for _, unit in ipairs(M.teamOf(battle, team)) do
        if M.isAlive(unit) and not actedSlots[unit.slot] then
            out[#out + 1] = unit
        end
    end
    return out
end

function M.newBattle(playerUnits, enemyUnits, opts)
    opts = opts or {}
    assert(#playerUnits <= Config.teamSize and #enemyUnits <= Config.teamSize,
        "combate aceita no maximo 6 unidades por equipe")
    for i, unit in ipairs(playerUnits) do
        unit.team, unit.slot = "player", unit.slot or i
        unit.row = Config.rowForSlot(unit.slot)
        Effects.clear(unit)
    end
    for i, unit in ipairs(enemyUnits) do
        unit.team, unit.slot = "enemy", unit.slot or i
        unit.row = Config.rowForSlot(unit.slot)
        Effects.clear(unit)
    end
    local battle = {
        player = playerUnits,
        enemy = enemyUnits,
        round = 1,
        over = false,
        winner = nil,
        log = {},
        random = opts.random or math.random,
    }
    for _, unit in ipairs(playerUnits) do unit._battle = battle end
    for _, unit in ipairs(enemyUnits) do unit._battle = battle end
    CharacterKits.prepareBattle(battle)
    for _, team in ipairs({ playerUnits, enemyUnits }) do
        for _, unit in ipairs(team) do
            local ratio = tonumber(Config.initialSpRatio)
            unit.sp = ratio and math.floor((unit.maxSp or 100) * ratio + 0.5)
                or math.min(unit.maxSp or 100, tonumber(Config.initialSp) or 0)
        end
    end
    return battle
end

function M.teamOf(battle, team)
    return team == "player" and battle.player or battle.enemy
end

function M.enemyTeamOf(battle, team)
    return team == "player" and battle.enemy or battle.player
end

local function lowestBy(list, score)
    local best, bestScore
    for _, unit in ipairs(list) do
        local value = score(unit)
        if best == nil or value < bestScore then
            best, bestScore = unit, value
        end
    end
    return best
end

function M.validTargets(battle, attacker)
    local foes = M.aliveMembers(M.enemyTeamOf(battle, attacker.team))
    if #foes == 0 then return {} end

    local candidates = foes
    -- Excecoes de kit: Hinata Rainha do Xadrez alcanca qualquer fileira e o
    -- Usopp sniper prioriza a linha de tras enquanto houver alguem viva la.
    local rowRule = CharacterKits.rowRule(attacker)
    if rowRule == "any" then return foes end
    if rowRule == "front" then
        local front = {}
        for _, foe in ipairs(foes) do
            if Config.rowForSlot(foe.slot) == "front" then front[#front + 1] = foe end
        end
        if #front > 0 then return front end
        return foes
    end
    if rowRule == "back" then
        local back = {}
        for _, foe in ipairs(foes) do
            if Config.rowForSlot(foe.slot) == "back" then back[#back + 1] = foe end
        end
        if #back > 0 then return back end
        return foes
    end
    if attacker.type ~= "assassino" or not Config.ai.assassinAnyRow then
        local front = {}
        for _, foe in ipairs(foes) do
            if Config.rowForSlot(foe.slot) == "front" then front[#front + 1] = foe end
        end
        if #front > 0 then candidates = front end
    end
    return candidates
end

function M.pickTarget(battle, attacker, forced)
    if forced and forced.team == attacker.team and M.isAlive(forced) then return forced end
    local candidates = M.validTargets(battle, attacker)
    if forced and M.isAlive(forced) then
        for _, foe in ipairs(candidates) do if foe == forced then return forced end end
    end
    if #candidates == 0 then return nil end

    if attacker.type == "skill" or attacker.damageType == 2 then
        return lowestBy(candidates, function(unit)
            return (unit.defMagical or unit.def or 0) * (0.5 + M.hpPct(unit))
        end)
    end
    return lowestBy(candidates, function(unit)
        if attacker.type == "assassino" then return M.hpPct(unit) end
        return M.hpPct(unit) + ((unit.slot or 1) * 0.001)
    end)
end

function M.pickSupportTarget(battle, attacker, keyword)
    local allies = M.aliveMembers(M.teamOf(battle, attacker.team))
    if keyword == "heal" or keyword == "shield" then
        return lowestBy(allies, function(unit) return M.hpPct(unit) end) or attacker
    elseif keyword == "buff" or keyword == "crit" then
        return lowestBy(allies, function(unit) return -(unit.atk or 0) end) or attacker
    end
    return attacker
end

function M.decideAction(battle, unit, opts)
    local action
    if not (opts and opts.holdUltimate) and unit.sp >= unit.maxSp
        and not Effects.isSilenced(unit) then action = "ultimate"
    elseif unit.charge >= unit.maxCharge then action = "charged"
    else action = "basic" end
    return CharacterKits.overrideAction(unit, action)
end

-- Consulta pura: nao avanca efeitos, consome recursos nem altera a IA.
function M.playerActions(battle, unit)
    if not M.isAlive(unit) then return {} end
    local automatic = M.decideAction(battle, unit)
    local out = { automatic }
    if automatic == "ultimate" then
        out[#out + 1] = M.decideAction(battle, unit, { holdUltimate = true })
    end
    return out
end

-- Politica da escolha manual: consulta o mesmo redirecionamento dos kits,
-- mas o modo preview nunca sorteia o aliado atingido pela confusao.
function M.playerTargetPolicy(battle, unit, action)
    local skill = unit.kit[action] or {}
    local keyword = Skills.keywordOf(skill)
    if action == "ultimate" and M.isSupportKeyword(keyword) then
        local recipient = M.pickSupportTarget(battle, unit, keyword)
        return { targets = {}, needsChoice = false,
            summary = "Suporte: alvo definido pela habilidade (" .. recipient.name .. ")." }
    end
    local forced, randomAllies = CharacterKits.targetOverride(battle, unit, action, true)
    if forced then
        return { targets = { forced }, needsChoice = false,
            summary = "Alvo imposto pelo kit/estado: " .. forced.name .. "." }
    end
    if randomAllies then
        return { targets = randomAllies, needsChoice = false,
            summary = "Confusao: um aliado sera sorteado ao executar o ataque." }
    end
    local targets = M.validTargets(battle, unit)
    local names = {}
    for _, target in ipairs(targets) do names[#names + 1] = target.name end
    return { targets = targets, needsChoice = true,
        summary = "Alvos selecionaveis: " .. table.concat(names, ", ")
            .. ". O alcance respeita a protecao da frente e as excecoes do kit." }
end

function M.applySkillEffect(skill, attacker, target, recipient)
    local keyword = Skills.keywordOf(skill)
    if not keyword then return nil end
    local opts = {
        dur = skill.dur,
        mag = skill.power,
        stat = skill.stat,
        source = attacker.name,
        sourceAtk = attacker.atk,
    }
    if M.isSupportKeyword(keyword) then
        local ally = recipient or attacker
        return Effects.apply(ally, keyword, opts), ally
    end
    return Effects.apply(target, keyword, opts), target
end

function M.isSupportKeyword(keyword)
    return keyword == "heal" or keyword == "shield" or keyword == "rage"
        or keyword == "buff" or keyword == "crit"
end

function M.actionRatio(action, skill)
    skill = skill or {}
    if action == "charged" then return Config.chargedRatio end
    if action == "ultimate" then
        if skill.cat == "attack" or skill.cat == "combo" then
            return math.floor(220 * (skill.power or 1.4))
        end
        return 115
    end
    return Config.basicRatio
end

function M.strike(attacker, target, ratioPct, magic, opts)
    opts = opts or {}
    local attack = (attacker.atk or 0) * Effects.statMult(attacker, "atk")
    local defenseKey = magic and "defMagical" or "defPhysical"
    local defense = (target[defenseKey] or target.def or 0) * Effects.statMult(target, "def")
    defense = defense * (1 - math.max(0, math.min(.95, opts.ignoreDef or 0)))
    local base = DamageFormula.computeCommonDamage({ atk = attack }, { def = defense },
        ratioPct, { random = BattleRandom.get(attacker) }, false, false)

    local classCrit = CLASS_CRIT[attacker.type or ""] or 0
    local critRate = (attacker.critRate or 0) + Effects.critBonus(attacker)
        + (opts.critBonus or 0) + classCrit
    local _, critMult = Economy.rollCritical(critRate, nil, BattleRandom.get(attacker))
    if opts.forceCrit then critMult = opts.critMult or math.max(1.5, critMult) end
    -- passiva de dano critico definida NO KIT (ex.: Luffy Box, "Punhos de
    -- Campeao" = critDamageMult 1.5) -- nada de id hardcoded aqui
    local kitCritMult = attacker.kit and attacker.kit.critDamageMult
    if kitCritMult and critMult > 1 and not opts.forceCrit then
        critMult = critMult * kitCritMult
    end
    -- Modo Sabio le o golpe antes dele sair: nao existe golpe critico nele.
    if critMult > 1 and CharacterKits.blocksCrit(target) then critMult = 1 end
    local typeMult, advantage = M.typeMultiplier(attacker.type, target.type)
    if critMult > 1 then attacker.combo = (attacker.combo or 0) + 1
    else attacker.combo = 0 end
    local comboMult = attacker.combo >= 2 and (1 + math.min(attacker.combo, 4) * 0.04) or 1

    local specialMult = CharacterKits.outgoingMultiplier(attacker, target)
        * CharacterKits.incomingMultiplier(target, attacker, opts.action, opts.actionToken)
    local uncapped = math.max(1, math.floor(base * critMult * typeMult * comboMult * specialMult))
    local raw = uncapped
    local split = CharacterKits.splitIncomingDamage(target, raw)
    if split and split.dodged then
        -- esquiva decidida depois do calculo do dano: sai como golpe anulado,
        -- e nao como golpe de zero, para a cena mostrar ESQUIVOU.
        return { damage = 0, absorbed = 0, prevented = true, reason = split.reason }
    end
    if split then raw = split.targetDamage end
    local passed, absorbed
    if opts.bypassShield then passed, absorbed = raw, 0
    else passed, absorbed = Effects.absorb(target, raw) end
    Health.set(target, math.max(0, target.hp - passed), attacker, opts.action or "strike")
    local redirectedDamage, redirectedAbsorbed = 0, 0
    if split and split.guardian and split.guardian.hp > 0 then
        redirectedDamage, redirectedAbsorbed = Effects.absorb(split.guardian, split.guardianDamage)
        local floor = split.immortal and 1 or 0
        Health.set(split.guardian, math.max(floor, split.guardian.hp - redirectedDamage), attacker, "redirected")
    end
    return {
        damage = passed,
        absorbed = absorbed,
        crit = critMult > 1,
        critMult = critMult,
        adv = advantage,
        combo = attacker.combo,
        -- 'capped' antigo media redirecionamento, nao teto (o cap de dano foi
        -- REMOVIDO de proposito: chefe da e toma one-shot, decisao do usuario)
        redirected = split ~= nil,
        uncappedDamage = uncapped,
        defenseType = defenseKey,
        redirectedTo = split and split.guardian.name or nil,
        redirectedDamage = redirectedDamage,
        redirectedAbsorbed = redirectedAbsorbed,
    }
end

function M.updateBossPhase(unit)
    if not unit.boss or not M.isAlive(unit) then return nil end
    local changed
    for _, phase in ipairs(Config.bossPhases) do
        if M.hpPct(unit) <= phase.hpPct and unit.bossPhase < phase.phase then
            unit.bossPhase = phase.phase
            -- stack: as fases são reforços CUMULATIVOS (fase 3 soma na fase 2)
            Effects.apply(unit, "buff", { stat = "atk", mag = phase.atkBuff, dur = 999, stack = true })
            Effects.apply(unit, "crit", { mag = phase.critBuff, dur = 999, stack = true })
            unit.sp = math.min(unit.maxSp, unit.sp + phase.spGain)
            changed = phase.phase
        end
    end
    return changed
end

function M.resolveAction(battle, attacker, action, forcedTarget)
    action = action or "basic"
    if action == "skill" then action = "charged" end
    action = CharacterKits.overrideAction(attacker, action)
    forcedTarget = CharacterKits.targetOverride(battle, attacker, action) or forcedTarget
    local customEvent = CharacterKits.resolveAction(M, Effects, Config, battle, attacker, action, forcedTarget)
    if customEvent then return customEvent end
    local kit = attacker.kit or Skills.kitFor({ id = attacker.id or 1,
        damageType = attacker.damageType or 1 })
    local skill = action == "ultimate" and kit.ultimate
        or (action == "charged" and kit.charged) or kit.basic
    local event = {
        actor = attacker.name,
        actorTeam = attacker.team,
        actorSlot = attacker.slot,
        action = action,
        skillName = skill.name,
        hits = {},
    }
    local keyword = Skills.keywordOf(skill)

    if action == "ultimate" and keyword and M.isSupportKeyword(keyword) then
        local recipient = M.pickSupportTarget(battle, attacker, keyword)
        local desc = M.applySkillEffect(skill, attacker, recipient, recipient)
        event.target = recipient.name
        event.targetSlot = recipient.slot
        event.support = { keyword = keyword, amount = desc and desc.amount }
        attacker.sp = 0
        return event
    end

    local target = M.pickTarget(battle, attacker, forcedTarget)
    if not target then event.noTarget = true; return event end
    event.target, event.targetSlot = target.name, target.slot
    local incoming = CharacterKits.beforeIncoming(battle, attacker, target, action)
    local hit
    if incoming and incoming.prevented then
        -- `reason` identifica QUAL defesa anulou o golpe (instinto, infinity,
        -- sans, parasol, dodge, counter...). Sem isso a apresentacao nao tem
        -- como distinguir uma esquiva de um golpe que simplesmente zerou.
        hit = { damage = 0, prevented = true, reason = incoming.reason }
        local counter = incoming.counterBy or target
        if counter and M.isAlive(counter) then
            M.strike(counter, attacker, incoming.counterRatio or 100, false,
                { battle = battle, action = "counter" })
            counter.sp = math.min(counter.maxSp, counter.sp + 10)
        end
    else
        hit = M.strike(attacker, target, M.actionRatio(action, skill), skill.magic,
            { battle = battle, action = action, actionToken = event })
    end
    event.hits[1], event.damage = hit, hit.damage

    if action == "ultimate" and keyword and keyword ~= "combo" then
        M.applySkillEffect(skill, attacker, target)
        event.statusApplied = { keyword = keyword, on = target.name }
    elseif action == "ultimate" and keyword == "combo" then
        attacker.combo = attacker.combo + 1
        event.statusApplied = { keyword = keyword, on = attacker.name }
    end

    if action == "ultimate" then
        attacker.sp = 0
    elseif action == "charged" then
        attacker.charge = 0
        attacker.sp = math.min(attacker.maxSp, attacker.sp + Config.spPerCharged)
    else
        attacker.charge = math.min(attacker.maxCharge, attacker.charge + Config.chargePerBasic)
        attacker.sp = math.min(attacker.maxSp, attacker.sp + Config.spPerBasic)
    end
    if M.isAlive(target) then
        target.sp = math.min(target.maxSp, target.sp + Config.spWhenHit)
    end
    event.targetDead = not M.isAlive(target)
    return event
end

local function resolveUnitTurn(battle, unit, forcedAction, forcedTarget)
    if not M.isAlive(unit) then return nil end
    local wasStunned = Effects.isStunned(unit)
    local wasSilenced = Effects.isSilenced(unit)
    local tick = Effects.tick(unit)
    if not M.isAlive(unit) then
        return { actor = unit.name, actorTeam = unit.team, actorSlot = unit.slot,
            diedToDot = true, tick = tick }, tick
    end
    local phase = M.updateBossPhase(unit)
    if wasStunned then
        return { actor = unit.name, actorTeam = unit.team, actorSlot = unit.slot,
            stunned = true, tick = tick, bossPhase = phase }, tick
    end
    local action = forcedAction or M.decideAction(battle, unit)
    if wasSilenced and action == "ultimate" then
        action = unit.charge >= unit.maxCharge and "charged" or "basic"
    end
    local canAct, blockedReason = CharacterKits.beforeAction(battle, unit, action, M)
    if not canAct then
        local blocked = { actor = unit.name, actorTeam = unit.team, actorSlot = unit.slot,
            action = action, blocked = blockedReason, tick = tick, bossPhase = phase }
        CharacterKits.afterAction(battle, blocked)
        return blocked, tick
    end
    local event = M.resolveAction(battle, unit, action, forcedTarget)
    CharacterKits.tickUnit(unit)
    CharacterKits.afterAction(battle, event)
    event.tick, event.bossPhase = tick, phase
    return event, tick
end

function M.unitTurn(battle,unit,forcedAction,forcedTarget)
    if not M.isAlive(unit) then return nil end
    local before=BattleEvents.capture(battle,unit)
    local ok,event,tick=pcall(resolveUnitTurn,battle,unit,forcedAction,forcedTarget)
    if not ok then Health.finish(battle); error(event,0) end
    if event then event.domainEvents=BattleEvents.finish(before,unit,event) end
    return event,tick
end

-- Command: referencias por equipe/slot; nunca recebe um card ou sprite.
function M.execute(battle,command)
    local function find(ref)
        if not ref or (ref.team~="player" and ref.team~="enemy")then return nil end
        for _,u in ipairs(M.teamOf(battle,ref.team))do if u.slot==ref.slot then return u end end
    end
    if type(command)~="table" then return nil,"command" end
    local actor=find(command.actor)
    if not actor or not M.isAlive(actor)then return nil,"actor" end
    if command.action and command.action~="basic" and command.action~="charged"
        and command.action~="ultimate" then return nil,"action" end
    local target=find(command.target)
    if command.target and not target then return nil,"target" end
    return M.unitTurn(battle,actor,command.action,target)
end

function M.buildTurnOrder(battle)
    local order = {}
    for slot = 1, Config.teamSize do
        local player = battle.player[slot]
        local enemy = battle.enemy[slot]
        if M.isAlive(player) then order[#order + 1] = player end
        if M.isAlive(enemy) then order[#order + 1] = enemy end
    end
    return order
end

-- Corpo reanimado pelo Edo Tensei continua no slot dele, mas luta para o
-- invocador. Se contasse aqui, matar o time inteiro nunca encerraria a batalha.
local function standingFor(list)
    local count = 0
    for _, unit in ipairs(M.aliveMembers(list or {})) do
        if not CharacterKits.isReanimated(unit) then count = count + 1 end
    end
    return count
end

function M.checkOver(battle)
    if standingFor(battle.player) == 0 then
        battle.over, battle.winner = true, "enemy"
    elseif standingFor(battle.enemy) == 0 then
        battle.over, battle.winner = true, "player"
    end
    return battle.over
end

function M.teamHpPct(list)
    local current, maximum = 0, 0
    for _, unit in ipairs(list or {}) do
        current = current + math.max(0, unit.hp or 0)
        maximum = maximum + math.max(0, unit.maxHp or 0)
    end
    return maximum > 0 and current / maximum or 0
end

function M.simulate(playerUnits, enemyUnits, opts)
    opts = opts or {}
    local maxRounds = opts.maxRounds or Config.maxRounds
    local battle = M.newBattle(playerUnits, enemyUnits, opts)
    local events = {}
    for round = 1, maxRounds do
        battle.round = round
        for _, unit in ipairs(M.buildTurnOrder(battle)) do
            if M.isAlive(unit) then
                local event = M.unitTurn(battle, unit)
                if event and opts.collect then events[#events + 1] = event end
                if M.checkOver(battle) then break end
            end
        end
        if battle.over then break end
    end
    if not battle.over then
        battle.winner = M.teamHpPct(battle.player) >= M.teamHpPct(battle.enemy)
            and "player" or "enemy"
    end
    return {
        winner = battle.winner,
        rounds = battle.round,
        playerHpPct = M.teamHpPct(battle.player),
        enemyHpPct = M.teamHpPct(battle.enemy),
        events = events,
    }
end

return M
