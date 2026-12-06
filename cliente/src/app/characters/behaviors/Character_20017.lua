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
M["initialize_13"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20017 then
        unit._shield = math.floor(unit.maxHp * .25)
        unit._shieldTurns = 99
        unit.special.frankyArmed = true
    end
end
M["team_6"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20017 and unit.special.frankyArmed and (unit._shield or 0) <= 0 then
        unit.special.frankyArmed = nil
        Health.set(unit, math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .08)))
        addSp(unit, 15)
        unit.special.giftDouble = true
    end
end
M.traits = { shieldRebuildSource = true }
return M
