local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["incoming_4"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20131 and ((target.special or {}).infinityUsed or 0) < 2 then
        target.special = target.special or {}
        target.special.infinityUsed = (target.special.infinityUsed or 0) + 1
        if BattleRandom.draw(battle) < .70 then
            addSp(target, 10)
            return { prevented = true, reason = "infinity" }
        end
    end
end
M["turn_1"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20131 then unit.special.infinityUsed = 0 end

end
return M
