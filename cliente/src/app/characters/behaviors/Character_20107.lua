local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["prepare_stats_1"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    if unit.id == 20107 then
        unit.special.royalBaseAtk = unit.atk or 0
        unit.special.royalHp = unit.hp
    end
end
return M
