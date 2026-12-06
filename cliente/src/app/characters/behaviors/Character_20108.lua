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
M["initialize_11"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20108 then
        local allies = unit.team == "player" and battle.player or battle.enemy
        local best
        for _, ally in ipairs(allies) do
            if ally ~= unit and ally.hp > 0 and (not best or (ally.atk or 0) > (best.atk or 0)) then best = ally end
        end
        if best then
            unit.special.bondSlot = best.slot
            unit.special.bondAtk = best.atk or 0
            unit.atk = (unit.atk or 0) + math.floor((best.atk or 0) * .25)
        end
    end
end
M["team_11"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20108 and unit.hp > 0 and not unit.special.bondLost and unit.special.bondSlot then
        for _, ally in ipairs(team) do
            if ally.slot == unit.special.bondSlot and ally.hp <= 0 then
                unit.special.bondLost = true
                unit.atk = (unit.atk or 0) + math.floor((unit.special.bondAtk or 0) * .30)
            end
        end
    end
end
return M
