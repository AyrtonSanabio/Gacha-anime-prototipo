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
M["initialize_6"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20132 then
        unit.special.plates = { value = 6 }
        unit.special.modularArmed = true
    end
end
M["after_hit_10"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20132 then
        local plates = attacker.special.plates or { value = 0 }
        attacker.special.plates = plates
        local restore = sk.restorePlates or 0
        if sk.plateBasic then
            if attacker.special.lostPlate then
                restore = attacker.special.modularBasic and 2 or 1
                attacker.special.lostPlate = nil
                attacker.special.modularBasic = nil
            else
                applyShield(Effects, attacker, .05)
            end
        end
        if restore > 0 then
            local excess = math.max(0, plates.value + restore - 6)
            plates.value = math.min(6, plates.value + restore)
            if plates.value > 0 then attacker.special.modularArmed = true end
            if excess > 0 then applyShield(Effects, attacker, excess * .08) end
        end
        if sk.warMachine then attacker.special.warMachine = { turns = 2 } end
    end
end

M["incomingArmor_12"] = function(ctx)
    local target = ctx.target
    local attacker = ctx.attacker
    local action = ctx.action
    local actionToken = ctx.actionToken
    local mult = ctx.mult
    local function apply()
        if action ~= "dot" and action ~= "counter" then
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
                            Health.set(attacker, math.max(0, attacker.hp - math.floor(target.atk * .60)))
                        end
                        if plates.value == 0 and target.special.modularArmed then
                            target.special.modularArmed = false
                            Health.set(target, math.min(target.maxHp, target.hp + math.floor(target.maxHp * .10)))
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
    end
    local result, extra = apply()
    ctx.mult = mult
    ctx.actionToken = actionToken
    return result, extra
end

M.traits = { modularArmor = true }
return M
