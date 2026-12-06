local Health = require("app.logic.BattleHealth")
local Behaviors=require("app.characters.CharacterBehaviorRegistry")
-- Modificadores especiais aplicados no caminho quente de dano.
local KitUtils = require("app.characters.CharacterKitUtils")

local M = {}
local active = KitUtils.active
local stackValue = KitUtils.stackValue
local fallenEnemies = KitUtils.fallenEnemies
local addSp = KitUtils.addSp
local addStack = KitUtils.addStack
local effect = KitUtils.effect

local function bluePressure(unit)
    local state = unit.special and unit.special.bluePressure
    return state and state.value or 0
end

-- Escada de Furia Berserker do Zoro Gutts. Cada degrau cobra alguma coisa, e o
-- quinto so acontece se ele abater o time inteiro e continuar de pe.
local function berserkRage(unit)
    return (unit and Behaviors.hasTrait(unit, "rageLadder")) and stackValue(unit, "berserk") or 0
end
M.berserkRage = berserkRage

function M.outgoingMultiplier(attacker, target)
    local mult = 1
    do
        local ctx={attacker=attacker, target=target, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_1", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={attacker=attacker, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_2", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    -- Furia 1: +25% de ATK.
    if berserkRage(attacker) >= 1 then mult = mult * 1.25 end
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_3", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_4", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={attacker=attacker, target=target, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_5", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    -- Marca Coletiva: o Alvo do Odio sofre mais de TODA a equipe do Sasuke,
    -- nao so dele. O proprio Sasuke soma o bonus de odio acumulado por cima.
    if active(target, "hateMark") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if Behaviors.hasTrait(ally, "hate") and ally.hp > 0 then
                mult = mult * 1.20
                if Behaviors.hasTrait(attacker, "hate") then
                    mult = mult * (1 + stackValue(attacker, "hate") * .25)
                end
                break
            end
        end
    end
    do
        local ctx={attacker=attacker, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_6", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("outgoingPrimary_7", attacker, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    if active(attacker, "concentrate") then
        local state = attacker.special.concentrate
        mult = mult * (1 + (state.value or 1.20))
        attacker.special.concentrate = nil
    end
    if active(attacker, "pacified") then mult = mult * .60 end
    local debts = stackValue(attacker, "debt")
    if debts > 0 and not Behaviors.hasTrait(target, "debtCollector") and attacker._battle then
        local defenders = target.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(defenders) do
            if Behaviors.hasTrait(ally, "debtCollector") and ally.hp > 0 then
                mult = mult * math.max(.50, 1 - debts * .05)
                if not attacker.special.debtPaidThisAction then
                    attacker.special.debtPaidThisAction = true
                    addSp(ally, 5)
                    Health.set(ally, math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .015 * debts)))
                end
                break
            end
        end
    end
    if active(target, "contract") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if Behaviors.hasTrait(ally, "contractSource") and ally.hp > 0 and active(ally, "contractOpen") then
                mult = mult * 1.50
                break
            end
        end
    end
    -- Sala de Operacao: o inimigo com maior ATK ja esta sendo dissecado.
    if attacker._battle then
        local defensores = target.team == "player" and attacker._battle.player or attacker._battle.enemy
        local temLaw = false
        for _, ally in ipairs(defensores) do
            if Behaviors.hasTrait(ally, "surgery") and ally.hp > 0 then temLaw = true; break end
        end
        if temLaw then
            local atacantes = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
            local maior
            for _, unit in ipairs(atacantes) do
                if unit.hp > 0 and (not maior or (unit.atk or 0) > (maior.atk or 0)) then maior = unit end
            end
            if maior == attacker then mult = mult * .80 end
        end
    end
    if active(target, "graceMark") then mult = mult * 1.20 end
    if active(target, "wetMark") then mult = mult * 1.15 end
    if active(attacker, "damageBuff") then mult = mult * (1 + active(attacker, "damageBuff").value) end
    if active(attacker, "damageDown") then mult = mult * (1 - active(attacker, "damageDown").value) end
    if target._battle and (attacker.sp or 0) >= 30 then
        local defenders = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(defenders) do
            if Behaviors.hasTrait(ally, "spAura") and ally.hp > 0 then mult = mult * .90; break end
        end
    end
    return mult
end

function M.incomingMultiplier(target, attacker, action, actionToken)
    -- Furia 3 (Armadura Rasgada): ele passa a sofrer 20% mais dano. E o preco do
    -- degrau que dobra a conversao de vida perdida em ATK.
    local mult = berserkRage(target) >= 3 and 1.20 or 1
    -- Postura de Revide: enquanto a postura esta de pe, o dano recebido cai.
    -- Precisa ficar aqui e nao em beforeIncoming, porque aquele hook so sabe
    -- ANULAR um golpe -- quem trata reducao parcial e este.
    local postura = active(target, "counterGuard")
    if postura and postura.reduction then mult = mult * (1 - postura.reduction) end
    -- Crianca Relutante: enquanto o ATK dele for menor que o do inimigo mais
    -- forte, sofre 30% menos dano. A protecao se desliga sozinha conforme a
    -- escada dele sobe -- quanto mais perigoso fica, menos e protegido.
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_1", target, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    local enemyCount = 0
    do
        local ctx={target=target, mult=mult, enemyCount=enemyCount}
        local result,extra=Behaviors.dispatch("incomingArmor_2", target, ctx)
        mult=ctx.mult
        enemyCount=ctx.enemyCount
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, action=action, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_3", target, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_4", target, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_5", target, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={action=action, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_6", target, ctx)
        mult=ctx.mult
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, attacker=attacker, action=action, actionToken=actionToken, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_7", target, ctx)
        mult=ctx.mult
        actionToken=ctx.actionToken
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, action=action, actionToken=actionToken, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_8", target, ctx)
        mult=ctx.mult
        actionToken=ctx.actionToken
        if result ~= nil then return result,extra end
    end
    do
        local ctx={target=target, action=action, actionToken=actionToken}
        local result,extra=Behaviors.dispatch("incomingArmor_9", target, ctx)
        actionToken=ctx.actionToken
        if result ~= nil then return result,extra end
    end
    do
        local ctx={attacker=attacker}
        local result,extra=Behaviors.dispatch("incomingArmor_10", target, ctx)
        if result ~= nil then return result,extra end
    end
    if active(target, "borrowedBody") then mult = mult * 1.30 end
    if active(target, "pairLink") then mult = mult * (1 - (active(target, "pairLink").value or .30)) end
    do
        local ctx={target=target, attacker=attacker, action=action, actionToken=actionToken}
        local result,extra=Behaviors.dispatch("incomingArmor_11", target, ctx)
        actionToken=ctx.actionToken
        if result ~= nil then return result,extra end
    end
    local meditating = active(target, "meditate")
    if meditating then mult = mult * (1 - (meditating.value or .40)) end
    if active(target, "weakenIncoming") then mult = mult * (1 - active(target, "weakenIncoming").value) end
    if target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if Behaviors.hasTrait(ally, "teamRevive") and ally.hp > 0 then mult = mult * .94; break end
        end
    end
    do
        local ctx={target=target, attacker=attacker, action=action, actionToken=actionToken, mult=mult}
        local result,extra=Behaviors.dispatch("incomingArmor_12", target, ctx)
        mult=ctx.mult
        actionToken=ctx.actionToken
        if result ~= nil then return result,extra end
    end
    return mult
end

function M.splitIncomingDamage(target, raw)
    -- Instinto Superior, limiar de morte: golpe que tiraria mais de 40% da vida
    -- maxima e lido antes de acertar e esquivado de forma automatica, sem rolar
    -- dado. E o que faz dele o counter natural de quem mata de uma vez: quanto
    -- maior o golpe, mais certa fica a esquiva. Precisa ficar aqui, e nao em
    -- beforeIncoming, porque so aqui o dano ja esta calculado.
    do
        local ctx={target=target, raw=raw}
        local result,extra=Behaviors.dispatch("splitDamage_1", target, ctx)
        if result ~= nil then return result,extra end
    end
    -- Luffy Molhado guarda tudo que absorveu; a ultimate devolve em area.
    do
        local ctx={target=target, raw=raw}
        local result,extra=Behaviors.dispatch("splitDamage_2", target, ctx)
        if result ~= nil then return result,extra end
    end
    local battle = target._battle
    if not battle or raw <= 0 then return nil end
    local meditating = active(target, "meditate")
    do
        local ctx={target=target, raw=raw, meditating=meditating}
        local result,extra=Behaviors.dispatch("splitDamage_3", target, ctx)
        if result ~= nil then return result,extra end
    end
    local team = target.team == "player" and battle.player or battle.enemy
    -- Interposicao do Zoro Gutts: transfere 40% e reduz a parcela em 40%.
    for _, ally in ipairs(team) do
        if Behaviors.hasTrait(ally, "rageLadder") and ally.hp > 0 and ally ~= target then
            local guarda = active(ally, "guardingAlly")
            if guarda and guarda.slot == target.slot then
                ally.special.guardingAlly = nil
                local levado = math.max(1, math.floor(raw * .40 * .60))
                return {
                    guardian = ally,
                    targetDamage = math.floor(raw * .60),
                    guardianDamage = levado,
                }
            end
        end
    end
    local guardian
    for _, ally in ipairs(team) do
        if Behaviors.hasTrait(ally, "fortress") and ally.hp > 0 and ally ~= target then guardian = ally; break end
    end
    if not guardian then return nil end
    local transfer, reduction, source
    local fortress = active(guardian, "guardianFortress")
    local wall = active(guardian, "guardianWall")
    local basic = active(guardian, "guardianBasic")
    if fortress then transfer, reduction, source = 1, .65, fortress
    elseif wall and wall.slots and wall.slots[target.slot] then transfer, reduction, source = .50, .50, wall
    elseif basic and basic.slot == target.slot then transfer, reduction, source = .20, .50, basic end
    if not transfer then return nil end
    local redirected = math.max(1, math.floor(raw * transfer * (1 - reduction)))
    if wall then addSp(guardian, 5) end
    if fortress then fortress.damageReceived = (fortress.damageReceived or 0) + redirected end
    return {
        guardian = guardian,
        targetDamage = math.floor(raw * (1 - transfer)),
        guardianDamage = redirected,
        immortal = fortress ~= nil,
    }
end

function M.blocksCrit(target)
    return target and Behaviors.hasTrait(target, "sage") and active(target, "sageMode") ~= nil
end

function M.isReanimated(unit)
    return unit and unit.hp > 0 and active(unit, "edoTensei") ~= nil
end

function M.selfTest()
    -- Luffy Angry com metade da vida: 5 faixas de 10% perdidas x 15% = 1,75.
    -- (era 1,5 quando o bonus por faixa valia 10%; mudou em 2026-08-03)
    local attacker = { id=20040, hp=50, maxHp=100, special={} }
    local target = { id=1, hp=100, maxHp=100, type="atk", special={} }
    assert(M.outgoingMultiplier(attacker, target) == 1.75)
    assert(M.incomingMultiplier(target, attacker, "basic", {}) == 1)
    assert(M.splitIncomingDamage(target, 100) == nil)
    assert(not M.blocksCrit(target) and not M.isReanimated(target))
    return true
end

return M
