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
M["team_16"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20094 and unit.hp > 0 then
        local foes = unit.team == "player" and battle.enemy or battle.player
        local dead = 0
        for _, foe in ipairs(foes) do if foe.hp <= 0 then dead = dead + 1 end end
        if dead > (unit.special.mealsCounted or 0) then
            unit.special.mealsCounted = dead
            Health.set(unit, math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .20)))
            unit.charge = unit.maxCharge
        end
    end
end
return M
