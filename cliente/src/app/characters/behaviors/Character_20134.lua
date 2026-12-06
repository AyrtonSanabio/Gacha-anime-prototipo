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
M["initialize_10"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20134 then
        local foes = unit.team == "player" and battle.enemy or battle.player
        local pick
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and (not pick or (foe.atk or 0) > (pick.atk or 0)) then pick = foe end
        end
        unit.special.rivalSlot = pick and pick.slot or nil
    end
end

M["outgoingPrimary_5"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if attacker.special then
            mult = mult * (target.slot == attacker.special.rivalSlot and 1.80 or .85)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { rivalry = true }
return M
