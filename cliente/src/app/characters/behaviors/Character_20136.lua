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
M["team_10"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20136 and unit.hp > 0 then
        local fallen = 0
        for _, side in ipairs({ battle.player, battle.enemy }) do
            for _, other in ipairs(side) do if other.hp <= 0 then fallen = fallen + 1 end end
        end
        local counted = unit.special.roninCounted or 0
        if fallen > counted then
            unit.special.roninBase = unit.special.roninBase or unit.atk or 0
            unit.special.roninCounted = fallen
            unit.atk = (unit.atk or 0) + math.floor((unit.special.roninBase or 0) * .50 * (fallen - counted))
        end
    end
end
return M
