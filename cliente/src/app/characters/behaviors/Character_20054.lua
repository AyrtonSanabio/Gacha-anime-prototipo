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
M["chooseTarget_1"] = function(ctx)
    local battle = ctx.battle
    local attacker = ctx.attacker
    local function apply()
        if true then
            local foes = attacker.team == "player" and battle.enemy or battle.player
                    local melhor
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and (not melhor or (foe.atk or 0) > (melhor.atk or 0)) then melhor = foe end
                    end
                    if melhor then return melhor end
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { strongestTarget = true }
return M
