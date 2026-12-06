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
M["incomingArmor_8"] = function(ctx)
    local target = ctx.target
    local action = ctx.action
    local actionToken = ctx.actionToken
    local mult = ctx.mult
    local function apply()
        if target._battle and action ~= "dot" then
            local share = active(target, "parasiteShare") and .60 or .35
                    local foes = target.team == "player" and target._battle.enemy or target._battle.player
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and active(foe, "parasite") then
                            actionToken = actionToken or {}
                            if not actionToken._parasite then
                                actionToken._parasite = true
                                Health.set(foe, math.max(0, foe.hp - math.floor((target.atk or 0) * share)))
                            end
                            mult = mult * (1 - share * .5)
                            break
                        end
                    end
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    ctx.actionToken = actionToken
    return result, extra
end

M.traits = { parasite = true }
return M
