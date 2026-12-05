local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_10"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20134 then
        local foes = unit.team == "player" and battle.enemy or battle.player
        local pick
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and (not pick or (foe.atk or 0) > (pick.atk or 0)) then pick = foe end
        end
        unit.special.rivalSlot = pick and pick.slot or nil
    end
end
return M
