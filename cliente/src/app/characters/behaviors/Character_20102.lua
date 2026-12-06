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
M["team_1"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20102 and unit.hp > 0 then orochimaruAlive[unit.team] = true end

end

M["deathRule_1"] = function(ctx)
    local unit = ctx.unit
    local function apply()
        if true then
            unit.special.cheatedDeath = true
                                Health.set(unit, math.floor(unit.maxHp * .30))
                                removeNegatives(unit)
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { snowOnDeath = true }
return M
