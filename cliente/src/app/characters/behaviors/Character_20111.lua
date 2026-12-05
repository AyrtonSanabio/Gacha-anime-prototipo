local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["initialize_8"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20111 then unit.special.susanooAbsorbed = 0 end

end
M["team_9"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20111 and unit.special then
        local antes = unit.special.susanooShield or 0
        local agora = unit._shield or 0
        if agora < antes then
            unit.special.susanooAbsorbed = (unit.special.susanooAbsorbed or 0) + (antes - agora)
        end
        unit.special.susanooShield = agora
        if agora <= 0 and active(unit, "susanoo") then
            unit.special.susanoo = nil
            local guardado = math.floor((unit.special.susanooAbsorbed or 0) * .50)
            unit.special.susanooAbsorbed = 0
            if guardado > 0 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                local duro
                for _, foe in ipairs(foes) do
                    if foe.hp > 0 and (not duro or (foe.defPhysical or 0) > (duro.defPhysical or 0)) then
                        duro = foe
                    end
                end
                if duro then
                    duro.hp = math.max(0, duro.hp - guardado)
                    unit.special.susanooDump = guardado
                end
            end
        end
    end
end
return M
