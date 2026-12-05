local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_1"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20064 then unit.special.muayMult = 1.0 end

end
M["after_hit_8"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    local dealt=ctx.dealt
    if attacker.id == 20064 and dealt > 0 then
        local dobra = sk.muayScale or (sk.muayScaleOnce and not event._muayOnce)
        if sk.muayScaleOnce then event._muayOnce = true end
        if dobra then
            attacker.special.muayMult = (attacker.special.muayMult or 1.0) * 2
            attacker.hp = math.max(1, attacker.hp - math.floor(attacker.maxHp * .02))
        end
    end
end
M["after_hit_9"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20064 and (sk.muayScale or sk.muayScaleOnce) then
        local ultimo = event.hits and event.hits[#event.hits]
        if ultimo and ultimo.prevented then
            attacker.special.muayMult = math.max(1.0, (attacker.special.muayMult or 1.0) / 2)
        end
    end
end
return M
