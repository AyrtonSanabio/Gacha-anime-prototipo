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
M["initialize_17"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20118 then unit.special.catalogSlot = nil end

end
M["after_hit_5"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20118 then
        -- Catalogo: acumula no mesmo alvo, zera ao trocar
        if attacker.special.catalogSlot ~= target.slot then
            attacker.special.catalogSlot = target.slot
            clearStack(attacker, "catalog")
        end
        addStack(attacker, "catalog", 1)
    end
end

M["outgoingPrimary_1"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * (1 + stackValue(attacker, "catalog") * .06)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { catalogDamage = true }
return M
