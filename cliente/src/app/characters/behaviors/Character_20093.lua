local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["team_2"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20093 and unit.hp > 0 then
        addStack(unit, "hype", 1)
        local total = (unit.special.hypeTotal or 0) + 1
        unit.special.hypeTotal = total
        if total % 3 == 0 then addStack(unit, "hypeBonus", 1) end
    end
end
return M
