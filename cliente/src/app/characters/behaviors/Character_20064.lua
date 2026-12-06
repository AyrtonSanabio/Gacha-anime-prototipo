local Health = require("app.logic.BattleHealth")
local KitUtils = require("app.characters.CharacterKitUtils")
local U = KitUtils
local BattleRandom = require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack = U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield,removeNegatives = U.stackValue,U.applyShield,U.removeNegatives
local alive,lowest,fallenEnemies = U.alive,U.lowest,U.fallenEnemies
local function bluePressure(unit)
    local state=unit.special and unit.special.bluePressure
    return state and state.value or 0
end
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
            Health.set(attacker, math.max(1, attacker.hp - math.floor(attacker.maxHp * .02)))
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

M["outgoingPrimary_1"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * (attacker.special.muayMult or 1.0)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { muayScaling = true }
return M
