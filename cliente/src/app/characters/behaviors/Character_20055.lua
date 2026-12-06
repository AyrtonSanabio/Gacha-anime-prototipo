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
M["initialize_12"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20055 then unit.special.lives = { value = 3 } end

end
M["team_14"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20055 and unit.hp <= 0 and stackValue(unit, "lives") > 0 then
        addStack(unit, "lives", -1)
        Health.set(unit, 1)
        unit.atk = math.floor((unit.atk or 0) * .80)
    end
end
return M
