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
M["prepare_stats_1"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    if unit.id == 20107 then
        unit.special.royalBaseAtk = unit.atk or 0
        unit.special.royalHp = unit.hp
    end
end

M["observeAction_1"] = function(ctx)
    local battle = ctx.battle
    local unit = ctx.unit
    local function apply()
        if unit.special and unit.hp > 0 then
            local rodada = battle.round or 1
                            if unit.special.royalRound ~= rodada then
                                if unit.special.royalRound and unit.hp >= (unit.special.royalHp or unit.hp) then
                                    unit.atk = (unit.atk or 0) + math.floor((unit.special.royalBaseAtk or 0) * .20)
                                end
                                unit.special.royalRound = rodada
                                unit.special.royalHp = unit.hp
                            end
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { royal = true }
return M
