local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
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
        unit.hp = 1
        unit.atk = math.floor((unit.atk or 0) * .80)
    end
end
return M
