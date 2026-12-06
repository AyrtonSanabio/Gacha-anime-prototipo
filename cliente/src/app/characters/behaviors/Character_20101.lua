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
M["initialize_14"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20101 then
        -- Par definido UMA vez, pelo slot vizinho; nunca refeito depois
        local allies = unit.team == "player" and battle.player or battle.enemy
        local best
        for _, ally in ipairs(allies) do
            if ally ~= unit and ally.hp > 0 then
                local distance = math.abs((ally.slot or 0) - (unit.slot or 0))
                if not best or distance < best.distance
                        or (distance == best.distance and (ally.slot or 0) < best.slot) then
                    best = { slot = ally.slot, distance = distance }
                end
            end
        end
        unit.special.pairSlot = best and best.slot or nil
    end
end
M["team_8"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20101 and unit.hp > 0 and not unit.special.pairLost then
        local slot = unit.special.pairSlot
        if slot then
            local found
            for _, ally in ipairs(team) do if ally.slot == slot then found = ally end end
            if found and found.hp <= 0 then
                unit.special.pairLost = true
                unit.atk = math.floor((unit.atk or 0) * 1.60)
            end
        end
    end
end
return M
