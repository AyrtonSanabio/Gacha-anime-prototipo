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
M["initialize_5"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20126 then unit.special.preyThreshold = 20 end

end
M["prepare_stats_3"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    if unit.id == 20126 then
        local foes = unit.team == "player" and battle.enemy or battle.player
        local candidates = {}
        for _, foe in ipairs(foes) do if foe.hp > 0 then candidates[#candidates + 1] = foe end end
        if #candidates > 0 then unit.special.preySlot = candidates[BattleRandom.draw(battle, #candidates)].slot end
    end
end
return M
