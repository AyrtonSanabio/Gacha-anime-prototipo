local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["incoming_3"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20006 and attacker then
        target.special = target.special or {}
        target.special.sansSeen = target.special.sansSeen or {}
        local key = tostring(attacker.team) .. "_" .. tostring(attacker.slot)
        -- as duas esquivas recarregam a cada 3 rodadas: antes acabavam nos
        -- primeiros golpes da batalha e a passiva nunca mais existia.
        local rodada = (target._battle and target._battle.round) or 1
        local ciclo = math.floor((rodada - 1) / 3)
        if target.special.sansCycle ~= ciclo then
            target.special.sansCycle = ciclo
            target.special.sansSeen = {}
            target.special.sansCount = 0
        end
        local used = target.special.sansCount or 0
        if not target.special.sansSeen[key] and used < 2 then
            target.special.sansSeen[key] = true
            target.special.sansCount = used + 1
            addSp(target, 12)
            return { prevented = true, reason = "sans" }
        end
    end
end
return M
