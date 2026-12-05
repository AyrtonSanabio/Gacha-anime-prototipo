local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["team_3"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20020 and unit.hp > 0 then
        for _, ally in ipairs(team) do
            if ally ~= unit then
                local last = unit.special["gohanHp" .. ally.slot]
                if last and ally.hp < last then addStack(unit, "fury", 2) end
                if last and last > 0 and ally.hp <= 0 then addStack(unit, "fury", 4) end
                unit.special["gohanHp" .. ally.slot] = ally.hp
            end
        end
    end
end
return M
