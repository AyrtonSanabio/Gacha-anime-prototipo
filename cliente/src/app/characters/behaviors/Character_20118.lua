local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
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
return M
