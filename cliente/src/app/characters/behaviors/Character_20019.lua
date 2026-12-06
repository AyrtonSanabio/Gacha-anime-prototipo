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
M["initialize_15"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20019 then unit.special.disguised = { value = 1 } end

end

M["incomingArmor_4"] = function(ctx)
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if active(target, "disguised") then
            mult = mult * .70
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { hiddenIdentity = true }
return M
