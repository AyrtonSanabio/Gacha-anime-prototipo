local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["incoming_5"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20036 and not (target.special or {}).visionUsed then
        target.special = target.special or {}
        target.special.visionUsed = true
        target.special.dodgedRecently = true
        addStack(target, "visions", 1)
        target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .05))
        return { prevented = true, reason = "presciencia" }
    end
end
M["turn_3"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20036 then unit.special.visionUsed = nil end

end
return M
