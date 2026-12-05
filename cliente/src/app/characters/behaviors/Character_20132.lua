local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_6"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20132 then
        unit.special.plates = { value = 6 }
        unit.special.modularArmed = true
    end
end
M["after_hit_10"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20132 then
        local plates = attacker.special.plates or { value = 0 }
        attacker.special.plates = plates
        local restore = sk.restorePlates or 0
        if sk.plateBasic then
            if attacker.special.lostPlate then
                restore = attacker.special.modularBasic and 2 or 1
                attacker.special.lostPlate = nil
                attacker.special.modularBasic = nil
            else
                applyShield(Effects, attacker, .05)
            end
        end
        if restore > 0 then
            local excess = math.max(0, plates.value + restore - 6)
            plates.value = math.min(6, plates.value + restore)
            if plates.value > 0 then attacker.special.modularArmed = true end
            if excess > 0 then applyShield(Effects, attacker, excess * .08) end
        end
        if sk.warMachine then attacker.special.warMachine = { turns = 2 } end
    end
end
return M
