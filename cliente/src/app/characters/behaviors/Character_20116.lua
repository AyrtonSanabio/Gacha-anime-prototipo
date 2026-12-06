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
M["team_12"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20116 and unit.hp > 0 and unit.special.hateSlot then
        local foes = unit.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.slot == unit.special.hateSlot and foe.hp <= 0 then
                -- Odio que Encadeia: a queda do alvo alimenta o proximo.
                unit.special.hateSlot = nil
                Health.set(unit, unit.maxHp)
                unit.sp = unit.maxSp or 100
                addStack(unit, "hate", 1)
                local proximo
                for _, outro in ipairs(foes) do
                    if outro.hp > 0 and (not proximo or outro.hp / outro.maxHp < proximo.hp / proximo.maxHp) then
                        proximo = outro
                    end
                end
                if proximo then
                    effect(proximo, "hateMark", true, 99)
                    unit.special.hateSlot = proximo.slot
                end
                break
            end
        end
    end
end
M.traits = { hate = true }
return M
