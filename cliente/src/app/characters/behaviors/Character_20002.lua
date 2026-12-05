local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["team_13"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20002 and unit.hp > 0 then
        local foes = unit.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.hp <= 0 and foe.special and foe.special.burnedByAce and not foe.special.burnSpread then
                foe.special.burnSpread = true
                local closest, dist
                for _, other in ipairs(foes) do
                    if other.hp > 0 then
                        local d = math.abs((other.slot or 0) - (foe.slot or 0))
                        if not closest or d < dist then closest, dist = other, d end
                    end
                end
                if closest then
                    closest._fx = closest._fx or {}
                    closest._fx[#closest._fx + 1] = { key = "burn", mag = .06, dur = 3 }
                end
            end
        end
    end
end
return M
