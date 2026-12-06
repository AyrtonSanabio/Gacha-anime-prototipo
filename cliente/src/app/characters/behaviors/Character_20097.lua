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
M["after_hit_6"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20097 then addSp(attacker, 3) end

end
return M
