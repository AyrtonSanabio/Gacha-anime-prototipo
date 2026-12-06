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
M["initialize_18"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20123 then
        -- bases guardadas para o ganho permanente do Principe Inabalavel
        unit.special.blueBaseAtk = unit.atk or 0
        unit.special.blueBaseDefP = unit.defPhysical or unit.def or 0
        unit.special.blueBaseDefM = unit.defMagical or unit.def or 0
        unit.special.blueLastHp = unit.hp
        unit.special.blueLoss = 0
    end
end

M["outgoingPrimary_1"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * (1 + bluePressure(attacker) * .05)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M["incomingArmor_3"] = function(ctx)
    local target = ctx.target
    local action = ctx.action
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * math.max(.20, 1 - bluePressure(target) * .04)
                    if active(target, "blueTaunt") and action ~= "dot" then addSp(target, 8) end
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M["observeAction_3"] = function(ctx)
    local unit = ctx.unit
    local function apply()
        if unit.special then
            local last = unit.special.blueLastHp or unit.hp
                            if unit.hp < last then
                                unit.special.blueLoss = (unit.special.blueLoss or 0) + (last - unit.hp)
                            end
                            unit.special.blueLastHp = unit.hp
                            local step = math.max(1, math.floor(unit.maxHp * .12))
                            while (unit.special.blueLoss or 0) >= step do
                                unit.special.blueLoss = unit.special.blueLoss - step
                                unit.defPhysical = (unit.defPhysical or unit.def or 0) + math.floor((unit.special.blueBaseDefP or 0) * .12)
                                unit.defMagical = (unit.defMagical or unit.def or 0) + math.floor((unit.special.blueBaseDefM or 0) * .12)
                                unit.def = unit.defPhysical
                                unit.atk = (unit.atk or 0) + math.floor((unit.special.blueBaseAtk or 0) * .05)
                            end
                            if not unit.special.bluePride and unit.hp > 0 and unit.hp / unit.maxHp < .30 then
                                unit.special.bluePride = true
                                removeNegatives(unit)
                                unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
                                unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
                            end
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { bluePressure = true }
return M
