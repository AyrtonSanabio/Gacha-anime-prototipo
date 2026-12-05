local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["prepare_stats_2"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    if unit.id == 20127 then
        unit.special.gutsBaseAtk = unit.atk or 0
        unit.special.gutsLastHp = unit.hp
        unit.special.gutsLoss = 0
        unit.special.gutsAbsorbed = 0
        unit.special.gutsShield = 0
    end
end
M["after_hit_1"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if attacker.id == 20127 and attacker.special then
        local antes = attacker.special.gutsDeadBefore or {}
        local foes = attacker.team == "player" and battle.enemy or battle.player
        local novos = 0
        for _, foe in ipairs(foes) do
            if foe.hp <= 0 and not antes[foe.slot] then
                novos = novos + 1
                antes[foe.slot] = true
            end
        end
        if novos > 0 then
            local atual = stackValue(attacker, "berserk")
            addStack(attacker, "berserk", math.min(novos, 5 - atual))
            local raiva = stackValue(attacker, "berserk")
            event.berserkRage = raiva
            -- Furia 5 (O Cao de Guerra): so acontece se ele abater os cinco e
            -- continuar de pe. Por isso pode ser absurdo -- e tem prazo.
            if raiva >= 5 and not attacker.special.gutsWarDog then
                attacker.special.gutsWarDog = true
                effect(attacker, "undying", true, 3)
                event.warDog = true
            end
        end
        -- Execucao da Furia 5: alvo abaixo de 20% cai, e ele golpeia de novo na hora.
        if stackValue(attacker, "berserk") >= 5 and target and target.hp > 0
                and target.hp / math.max(1, target.maxHp) < .20 then
            target.hp = 0
            event.executed = target.name
            local foes = attacker.team == "player" and battle.enemy or battle.player
            for _, foe in ipairs(foes) do
                if foe.hp > 0 and foe ~= target then
                    local extra = combat.strike(attacker, foe, 100, nil,
                        { battle = battle, action = "basic", actionToken = event })
                    event.hits[#event.hits + 1] = extra
                    event.damage = (event.damage or 0) + (extra.damage or 0)
                    break
                end
            end
        end
    end
end
M["team_15"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local team=ctx.team
    local orochimaruAlive=ctx.orochimaruAlive
    if unit.id == 20127 and unit.hp <= 0 and unit.special then
        clearStack(unit, "berserk")
        unit.special.gutsWarDog = nil
    end
end
return M
