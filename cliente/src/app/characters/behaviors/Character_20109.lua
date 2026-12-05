local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["team_5"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20109 and unit.hp > 0 then
        for _, ally in ipairs(team) do
            if ally.hp > 0 and ally.hp / ally.maxHp < .40 then
                ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .05))
            end
        end
    end
end
return M
