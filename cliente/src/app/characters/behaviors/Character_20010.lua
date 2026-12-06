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
M["team_4"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20010 and unit.hp > 0 then
        local pior, piorPct
        for _, ally in ipairs(team) do
            local pct = ally.hp / math.max(1, ally.maxHp)
            if ally.hp > 0 and (not pior or pct < piorPct) then pior, piorPct = ally, pct end
        end
        if pior and pior.hp < pior.maxHp then
            local faltando = pior.maxHp - pior.hp
            Health.set(pior, math.min(pior.maxHp, pior.hp + math.floor(faltando * .02)))
        end
    end
end
M.traits = { flameStacks = true }
return M
