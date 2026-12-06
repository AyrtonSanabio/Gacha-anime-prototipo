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
M["team_3"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20020 and unit.hp > 0 then
        for _, ally in ipairs(team) do
            if ally ~= unit then
                local last = unit.special["gohanHp" .. ally.slot]
                if last and ally.hp < last then addStack(unit, "fury", 2) end
                if last and last > 0 and ally.hp <= 0 then addStack(unit, "fury", 4) end
                unit.special["gohanHp" .. ally.slot] = ally.hp
            end
        end
    end
end

M["outgoingPrimary_1"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * (1 + stackValue(attacker, "fury") * .10)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { furyDamage = true }
return M
