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
M["initialize_9"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20018 then
        unit.special.gohanBase = unit.atk or 0
        unit.atk = math.floor((unit.atk or 0) * .80)
    end
end

M["incomingArmor_1"] = function(ctx)
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if target._battle then
            local foes = target.team == "player" and target._battle.enemy or target._battle.player
                    local maior = 0
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and (foe.atk or 0) > maior then maior = foe.atk or 0 end
                    end
                    if (target.atk or 0) < maior then mult = mult * .70 end
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M["incomingArmor_9"] = function(ctx)
    local target = ctx.target
    local action = ctx.action
    local actionToken = ctx.actionToken
    local function apply()
        if action ~= "dot" and target.special then
            actionToken = actionToken or {}
                    if not actionToken._gohanRage then
                        actionToken._gohanRage = true
                        target.atk = (target.atk or 0) + math.floor((target.special.gohanBase or 0) * .24)
                    end
        end
    end
    local result, extra = apply()
    ctx.actionToken = actionToken
    return result, extra
end

M.traits = { reluctantFighter = true }
return M
