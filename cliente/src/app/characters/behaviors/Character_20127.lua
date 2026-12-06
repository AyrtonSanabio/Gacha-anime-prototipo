local Health = require("app.logic.BattleHealth")
local KitUtils = require("app.characters.CharacterKitUtils")
local U = KitUtils
local BattleRandom = require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack = U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield,removeNegatives = U.stackValue,U.applyShield,U.removeNegatives
local alive,lowest,fallenEnemies = U.alive,U.lowest,U.fallenEnemies
local function bluePressure(unit)
    local state=unit.special and unit.special.bluePressure
    return state and state.value or 0
end
local M={}
M["prepare_stats_2"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    if unit.id == 20127 then
        unit.special.gutsBaseAtk = unit.atk or 0
        unit.special.gutsLastHp = unit.hp
        unit.special.gutsLoss = 0
        unit.special.gutsAbsorbed = 0
        unit.special.gutsShield = 0
    end
end
M["after_hit_1"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20127 and attacker.special then
        local antes = attacker.special.gutsDeadBefore or {}
        local foes = attacker.team == "player" and battle.enemy or battle.player
        local novos = 0
        for _, foe in ipairs(foes) do
            if foe.hp <= 0 and not antes[foe.slot] then
                novos = novos + 1
                antes[foe.slot] = true
            end
        end
        if novos > 0 then
            local atual = stackValue(attacker, "berserk")
            addStack(attacker, "berserk", math.min(novos, 5 - atual))
            local raiva = stackValue(attacker, "berserk")
            event.berserkRage = raiva
            -- Furia 5 (O Cao de Guerra): so acontece se ele abater os cinco e
            -- continuar de pe. Por isso pode ser absurdo -- e tem prazo.
            if raiva >= 5 and not attacker.special.gutsWarDog then
                attacker.special.gutsWarDog = true
                effect(attacker, "undying", true, 3)
                event.warDog = true
            end
        end
        -- Execucao da Furia 5: alvo abaixo de 20% cai, e ele golpeia de novo na hora.
        if stackValue(attacker, "berserk") >= 5 and target and target.hp > 0
                and target.hp / math.max(1, target.maxHp) < .20 then
            Health.set(target, 0)
            event.executed = target.name
            local foes = attacker.team == "player" and battle.enemy or battle.player
            for _, foe in ipairs(foes) do
                if foe.hp > 0 and foe ~= target then
                    local extra = combat.strike(attacker, foe, 100, nil,
                        { battle = battle, action = "basic", actionToken = event })
                    event.hits[#event.hits + 1] = extra
                    event.damage = (event.damage or 0) + (extra.damage or 0)
                    break
                end
            end
        end
    end
end
M["team_15"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20127 and unit.hp <= 0 and unit.special then
        clearStack(unit, "berserk")
        unit.special.gutsWarDog = nil
    end
end

M["effectWard_3"] = function(ctx)
    local target = ctx.target
    local key = ctx.key
    local opts = ctx.opts
    local function apply()
        if stackValue(target, "berserk") >= 2
            and (key == "stun" or key == "silence" or key == "control" or key == "fear") then
            return "__blocked", opts
        end
    end
    local result, extra = apply()
    return result, extra
end

M["healingRule_1"] = function(ctx)
    local target = ctx.target
    local amount = ctx.amount
    local function apply()
        if true then
            local raiva = stackValue(target, "berserk")
                    if raiva >= 4 then return 0 end
                    if raiva >= 2 then amount = math.floor(amount * .50) end
        end
    end
    local result, extra = apply()
    ctx.amount = amount
    return result, extra
end

M["prepareAction_1"] = function(ctx)
    local unit = ctx.unit
    local function apply()
        if true then
            local mortos = {}
                    local foes = unit._battle and (unit.team == "player" and unit._battle.enemy or unit._battle.player)
                    for _, foe in ipairs(foes or {}) do if foe.hp <= 0 then mortos[foe.slot] = true end end
                    unit.special.gutsDeadBefore = mortos
        end
    end
    local result, extra = apply()
    return result, extra
end

M["observeAction_2"] = function(ctx)
    local battle = ctx.battle
    local unit = ctx.unit
    local function apply()
        if unit.special then
            -- Armadura Cobra o Preco: 10% da vida maxima perdida (acumulada,
                            -- nao atual) vira +15% do ATK base. Sem teto: ele ja e o kit que
                            -- menos morre cedo no elenco, entao apanhar e o recurso dele.
                            local last = unit.special.gutsLastHp or unit.hp
                            if unit.hp < last then
                                unit.special.gutsLoss = (unit.special.gutsLoss or 0) + (last - unit.hp)
                            end
                            unit.special.gutsLastHp = unit.hp
                            local passo = math.max(1, math.floor(unit.maxHp * .10))
                            while (unit.special.gutsLoss or 0) >= passo do
                                unit.special.gutsLoss = unit.special.gutsLoss - passo
                                -- Furia 3 dobra a taxa: 10% da vida perdida vale +30%.
                                local taxa = stackValue(unit, "berserk") >= 3 and .30 or .15
                                unit.atk = (unit.atk or 0) + math.floor((unit.special.gutsBaseAtk or 0) * taxa)
                            end
                            -- Furia do Berserker: o escudo devolve o que absorveu quando quebra
                            local antes = unit.special.gutsShield or 0
                            local agora = unit._shield or 0
                            if agora < antes then
                                unit.special.gutsAbsorbed = (unit.special.gutsAbsorbed or 0) + (antes - agora)
                            end
                            unit.special.gutsShield = agora
                            if agora <= 0 and (unit.special.gutsAbsorbed or 0) > 0 then
                                local guardado = unit.special.gutsAbsorbed
                                unit.special.gutsAbsorbed = 0
                                local foes = unit.team == "player" and battle.enemy or battle.player
                                local frente = {}
                                for _, foe in ipairs(foes) do
                                    if foe.hp > 0 and (foe.row or "front") == "front" then frente[#frente + 1] = foe end
                                end
                                if #frente == 0 then for _, foe in ipairs(foes) do if foe.hp > 0 then frente[#frente + 1] = foe end end end
                                local fatia = math.floor(guardado / math.max(1, #frente))
                                for _, foe in ipairs(frente) do Health.set(foe, math.max(0, foe.hp - fatia)) end
                            end
        end
    end
    local result, extra = apply()
    return result, extra
end

M["basicRatio_1"] = function(ctx)
    local attacker = ctx.attacker
    local action = ctx.action
    local ratio = ctx.ratio
    local function apply()
        if action == "basic" and stackValue(attacker, "berserk") >= 1 then
            ratio = math.max(ratio, 100)
        end
    end
    local result, extra = apply()
    ctx.ratio = ratio
    return result, extra
end

M.traits = { rageLadder = true }
return M
