local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_13"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20017 then
        unit._shield = math.floor(unit.maxHp * .25)
        unit._shieldTurns = 99
        unit.special.frankyArmed = true
    end
end
M["team_6"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20017 and unit.special.frankyArmed and (unit._shield or 0) <= 0 then
        unit.special.frankyArmed = nil
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .08))
        addSp(unit, 15)
        unit.special.giftDouble = true
    end
end
return M
