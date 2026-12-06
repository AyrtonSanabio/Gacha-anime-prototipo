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
M["turn_6"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20043 and unit.hp > 0 then
        unit.special.gearCount = (unit.special.gearCount or 0) + 1
        if unit.special.gearCount >= 3 and not active(unit, "gear2") then
            unit.special.gearCount = 0
            effect(unit, "gear2", true, 4)
        end
    end
end

M["hitSequence_2"] = function(ctx)
    local attacker = ctx.attacker
    local ratios = ctx.ratios
    local function apply()
        if active(attacker, "gear2") then
            local dobrado = {}
                    for _, r in ipairs(ratios) do dobrado[#dobrado + 1] = r; dobrado[#dobrado + 1] = r end
                    ratios = dobrado
                    Health.set(attacker, math.max(1, attacker.hp - math.floor(attacker.maxHp * .05)))
        end
    end
    local result, extra = apply()
    ctx.ratios = ratios
    return result, extra
end

M.traits = { gearSecond = true }
return M
