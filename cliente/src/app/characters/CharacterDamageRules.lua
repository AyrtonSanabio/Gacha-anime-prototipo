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
    return (unit and unit.id == 20127) and stackValue(unit, "berserk") or 0
end
M.berserkRage = berserkRage

function M.outgoingMultiplier(attacker, target)
    local mult = 1
    if attacker.id == 20040 then
        mult = mult * (1 + math.floor((1 - attacker.hp / attacker.maxHp) * 10 + .0001) * .15)
    elseif attacker.id == 20064 then
        mult = mult * (attacker.special.muayMult or 1.0)
    elseif attacker.id == 20067 and (target.type == "suporte" or target.type == "skill") then
        mult = mult * (target.hp / target.maxHp < .5 and 1.45 or 1.30)
    elseif attacker.id == 20070 and attacker.hp / attacker.maxHp > .70 then
        mult = mult * 1.08
    elseif attacker.id == 20123 then
        mult = mult * (1 + bluePressure(attacker) * .05)
    elseif attacker.id == 20020 then
        mult = mult * (1 + stackValue(attacker, "fury") * .10)
    elseif attacker.id == 20093 then
        mult = mult * (1 + stackValue(attacker, "hypeBonus") * .08)
    elseif attacker.id == 20100 then
        mult = mult * (attacker.hp / attacker.maxHp > .50 and 1.30 or 1)
    elseif attacker.id == 20033 then
        mult = mult * (1 + fallenEnemies(attacker) * .10)
    elseif attacker.id == 20118 then
        mult = mult * (1 + stackValue(attacker, "catalog") * .06)
    elseif attacker.id == 20027 and target.type == "skill" then
        mult = mult * 1.25
    end
    if attacker.id == 20029 and active(attacker, "ssjForm") then mult = mult * 4.0 end
    -- Furia 1: +25% de ATK.
    if berserkRage(attacker) >= 1 then mult = mult * 1.25 end
    if attacker.id == 20105 then mult = mult * (1 + stackValue(target, "ember") * .50) end
    if attacker.id == 20113 and active(target, "soaked") then mult = mult * 1.30 end
    if attacker.id == 20134 and attacker.special then
        mult = mult * (target.slot == attacker.special.rivalSlot and 1.80 or .85)
    end
    -- Marca Coletiva: o Alvo do Odio sofre mais de TODA a equipe do Sasuke,
    -- nao so dele. O proprio Sasuke soma o bonus de odio acumulado por cima.
    if active(target, "hateMark") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20116 and ally.hp > 0 then
                mult = mult * 1.20
                if attacker.id == 20116 then
                    mult = mult * (1 + stackValue(attacker, "hate") * .25)
                end
                break
            end
        end
    end
    if attacker.id == 20099 and active(attacker, "sageMode") then mult = mult * 1.25 end
    if attacker.id == 20099 then mult = mult * ((target._shield or 0) > 0 and 1.35 or 1.12) end
    if active(attacker, "concentrate") then
        local state = attacker.special.concentrate
        mult = mult * (1 + (state.value or 1.20))
        attacker.special.concentrate = nil
    end
    if active(attacker, "pacified") then mult = mult * .60 end
    local debts = stackValue(attacker, "debt")
    if debts > 0 and target.id ~= 20012 and attacker._battle then
        local defenders = target.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20012 and ally.hp > 0 then
                mult = mult * math.max(.50, 1 - debts * .05)
                if not attacker.special.debtPaidThisAction then
                    attacker.special.debtPaidThisAction = true
                    addSp(ally, 5)
                    ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .015 * debts))
                end
                break
            end
        end
    end
    if active(target, "contract") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20023 and ally.hp > 0 and active(ally, "contractOpen") then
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
            if ally.id == 20038 and ally.hp > 0 then temLaw = true; break end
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
            if ally.id == 20090 and ally.hp > 0 then mult = mult * .90; break end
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
    if target.id == 20018 and target._battle then
        local foes = target.team == "player" and target._battle.enemy or target._battle.player
        local maior = 0
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and (foe.atk or 0) > maior then maior = foe.atk or 0 end
        end
        if (target.atk or 0) < maior then mult = mult * .70 end
    end
    local enemyCount = 0
    if target.id == 20125 and target._battle then
        for _, unit in ipairs(target.team == "player" and target._battle.enemy or target._battle.player) do
            if unit.hp > 0 then enemyCount = enemyCount + 1 end
        end
        mult = mult * math.max(.72, 1 - math.max(0, enemyCount - 1) * .03)
    end
    if target.id == 20123 then
        mult = mult * math.max(.20, 1 - bluePressure(target) * .04)
        if active(target, "blueTaunt") and action ~= "dot" then addSp(target, 8) end
    end
    if target.id == 20019 and active(target, "disguised") then mult = mult * .70 end
    if target.id == 20111 and (target._shield or 0) <= 0 then mult = mult * 1.20 end
    if target.id == 20007 and action ~= "dot" then mult = mult * .70 end
    if target.id == 20056 and action ~= "dot" and action ~= "counter" then
        mult = mult * 1.20
        actionToken = actionToken or {}
        if attacker and attacker.hp > 0 and not actionToken._wetThorns then
            actionToken._wetThorns = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .40))
        end
    end
    if target.id == 20014 and target._battle and action ~= "dot" then
        local share = active(target, "parasiteShare") and .60 or .35
        local foes = target.team == "player" and target._battle.enemy or target._battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and active(foe, "parasite") then
                actionToken = actionToken or {}
                if not actionToken._parasite then
                    actionToken._parasite = true
                    foe.hp = math.max(0, foe.hp - math.floor((target.atk or 0) * share))
                end
                mult = mult * (1 - share * .5)
                break
            end
        end
    end
    if target.id == 20018 and action ~= "dot" and target.special then
        actionToken = actionToken or {}
        if not actionToken._gohanRage then
            actionToken._gohanRage = true
            target.atk = (target.atk or 0) + math.floor((target.special.gohanBase or 0) * .24)
        end
    end
    if target.id == 20023 and attacker and attacker.hp > 0 then effect(attacker, "contract", true, 3) end
    if active(target, "borrowedBody") then mult = mult * 1.30 end
    if active(target, "pairLink") then mult = mult * (1 - (active(target, "pairLink").value or .30)) end
    if target.id == 20099 and active(target, "sageMode") and attacker and attacker.hp > 0
            and action ~= "counter" and action ~= "dot" then
        actionToken = actionToken or {}
        if not actionToken._sageCounter then
            actionToken._sageCounter = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .80))
        end
    end
    local meditating = active(target, "meditate")
    if meditating then mult = mult * (1 - (meditating.value or .40)) end
    if active(target, "weakenIncoming") then mult = mult * (1 - active(target, "weakenIncoming").value) end
    if target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20039 and ally.hp > 0 then mult = mult * .94; break end
        end
    end
    if target.id == 20132 and action ~= "dot" and action ~= "counter" then
        local plates = target.special and target.special.plates
        actionToken = actionToken or {}
        actionToken._kaidoPlates = actionToken._kaidoPlates or {}
        local actionReduction = actionToken._kaidoPlates[target]
        if actionReduction then
            mult = mult * actionReduction
        elseif plates and plates.value > 0 then
            plates.value = plates.value - 1
            target.special.lostPlate = true
            local war = active(target, "warMachine")
            actionReduction = war and .35 or .55
            actionToken._kaidoPlates[target] = actionReduction
            mult = mult * actionReduction
            if war and attacker and attacker.hp > 0 then
                attacker.hp = math.max(0, attacker.hp - math.floor(target.atk * .60))
            end
            if plates.value == 0 and target.special.modularArmed then
                target.special.modularArmed = false
                target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .10))
                addSp(target, 15)
                target.special.modularBasic = true
                for index, state in ipairs(target._fx or {}) do
                    if state.key == "stun" or state.key == "silence" or state.key == "control"
                            or state.key == "burn" or state.key == "poison" or state.key == "bleed"
                            or state.key == "debuff" then
                        table.remove(target._fx, index)
                        break
                    end
                end
            end
        end
    end
    return mult
end

function M.splitIncomingDamage(target, raw)
    -- Instinto Superior, limiar de morte: golpe que tiraria mais de 40% da vida
    -- maxima e lido antes de acertar e esquivado de forma automatica, sem rolar
    -- dado. E o que faz dele o counter natural de quem mata de uma vez: quanto
    -- maior o golpe, mais certa fica a esquiva. Precisa ficar aqui, e nao em
    -- beforeIncoming, porque so aqui o dano ja esta calculado.
    if target.id == 20030 and raw > math.floor((target.maxHp or 1) * .40) then
        target.special = target.special or {}
        addStack(target, "dodges", 1)
        target.special.dodgedRecently = true
        addSp(target, 15)
        return { targetDamage = 0, dodged = true, reason = "instinto" }
    end
    -- Luffy Molhado guarda tudo que absorveu; a ultimate devolve em area.
    if target.id == 20056 and raw > 0 then
        target.special = target.special or {}
        target.special.soakedDamage = (target.special.soakedDamage or 0) + raw
    end
    local battle = target._battle
    if not battle or raw <= 0 then return nil end
    local meditating = active(target, "meditate")
    if meditating and target.id == 20057 then
        local value = meditating.value or .40
        if value > 0 and value < 1 then
            target.special.stored = (target.special.stored or 0) + math.floor(raw * value / (1 - value))
        end
    end
    local team = target.team == "player" and battle.player or battle.enemy
    -- Interposicao do Zoro Gutts: transfere 40% e reduz a parcela em 40%.
    for _, ally in ipairs(team) do
        if ally.id == 20127 and ally.hp > 0 and ally ~= target then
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
        if ally.id == 20130 and ally.hp > 0 and ally ~= target then guardian = ally; break end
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
    return target and target.id == 20099 and active(target, "sageMode") ~= nil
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
