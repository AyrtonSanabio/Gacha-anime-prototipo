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
M["turn_7"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 29 and unit.hp > 0 and unit._battle then
        local rodada = unit._battle.round or 1
        if unit.special.climaRodada ~= rodada then
            unit.special.climaRodada = rodada
            local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
            local clima = ((rodada - 1) % 3) + 1
            for _, a in ipairs(aliados) do
                if a.hp > 0 then
                    if clima == 1 then
                        Health.set(a, math.min(a.maxHp, a.hp + math.floor(a.maxHp * .04)))
                    elseif clima == 2 then
                        effect(a, "dodgeNext", .35, 1)
                    else
                        effect(a, "crit", .15, 1)
                    end
                end
            end
        end
    end
end
return M
