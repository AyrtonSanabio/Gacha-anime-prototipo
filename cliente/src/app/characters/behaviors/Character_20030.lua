local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["incoming_6"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20030 and attacker.id ~= 20099 then
        local chance = .50 + stackValue(target, "dodges") * .01
        if BattleRandom.draw(battle) < chance then
            addStack(target, "dodges", 1)
            target.special.dodgedRecently = true
            addSp(target, 15)
            return { prevented = true, reason = "instinto" }
        end
    end
end
return M
