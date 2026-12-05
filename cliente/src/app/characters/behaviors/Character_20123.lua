local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_18"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20123 then
        -- bases guardadas para o ganho permanente do Principe Inabalavel
        unit.special.blueBaseAtk = unit.atk or 0
        unit.special.blueBaseDefP = unit.defPhysical or unit.def or 0
        unit.special.blueBaseDefM = unit.defMagical or unit.def or 0
        unit.special.blueLastHp = unit.hp
        unit.special.blueLoss = 0
    end
end
return M
