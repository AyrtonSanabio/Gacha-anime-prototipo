local Behaviors=require("app.characters.CharacterBehaviorRegistry")
-- Reacoes de equipe depois de cada acao: quedas, acumulos e passivas de grupo.
local M = {}
local Utils = require("app.characters.CharacterKitUtils")
local active, effect = Utils.active, Utils.effect
local stackValue, addStack, clearStack = Utils.stackValue, Utils.addStack, Utils.clearStack
local addSp, removeNegatives = Utils.addSp, Utils.removeNegatives

function M.afterAction(battle)
    battle._fallOrder = battle._fallOrder or 0
    local orochimaruAlive = { player = false, enemy = false }
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            Behaviors.dispatch("team_1", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if not unit.special then unit.special = {} end
            Behaviors.dispatch("afterAction",unit,{unit=unit,battle=battle,team=team})
            -- ordem de queda: o Edo Tensei levanta o PRIMEIRO caido do campo
            if unit.hp <= 0 and not unit.special.fellAt then
                battle._fallOrder = battle._fallOrder + 1
                unit.special.fellAt = battle._fallOrder
            end
            -- o corpo reanimado cai de novo no fim do prazo ou com o invocador
            if unit.special.edoMaster and unit.hp > 0 then
                if not active(unit, "edoTensei") or not orochimaruAlive[unit.special.edoMaster] then
                    unit.hp = 0
                    unit.special.edoMaster = nil
                end
            end
            -- Empolgacao: qualquer acao no campo alimenta o Naruto Carnaval
            Behaviors.dispatch("team_2", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Gohan: sofre pelos aliados
            Behaviors.dispatch("team_3", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Chopper: cura de graca no inicio da rodada, sobre a vida faltante
            Behaviors.dispatch("team_4", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Sakura: regeneracao dos aliados muito feridos
            Behaviors.dispatch("team_5", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Franky: escudo pessoal quebrado vira cura, SP e presente dobrado
            Behaviors.dispatch("team_6", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- General Franky Noel: primeiro escudo destruido de cada aliado volta
            local rebuild = active(unit, "frankyRebuild")
            if rebuild and (unit._shield or 0) <= 0 and unit.hp > 0 then
                unit._shield = rebuild.value or 0
                unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
                unit.special.frankyRebuild = nil
                for _, ally in ipairs(team) do
                    if ally.id == 20017 and ally.hp > 0 then addSp(ally, 8); break end
                end
            end
            -- Ino: cada acao aliada alimenta a Rede Mental
            Behaviors.dispatch("team_7", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Naruto Valentine: perda do Par vira raiva permanente
            Behaviors.dispatch("team_8", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Susanoo: soma o que o escudo absorveu e, ao quebrar, despeja
            -- metade no inimigo com a maior defesa.
            Behaviors.dispatch("team_9", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Zoro Ronin Negro: cada queda em campo o deixa mais forte
            Behaviors.dispatch("team_10", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Sabo Valentine: a queda do Irmao vira heranca
            Behaviors.dispatch("team_11", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Sasuke Valentine: a morte do Alvo do Odio restaura tudo
            Behaviors.dispatch("team_12", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Ace: a queimadura salta do morto para o vizinho vivo
            Behaviors.dispatch("team_13", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Luffy Miau: sete vidas, cada uma cobra 20% do ATK
            Behaviors.dispatch("team_14", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            -- Fora de perigo (Cirurgia de Emergencia) e o resgate do Chopper
            if unit.hp <= 0 and active(unit, "deathWard") then
                unit.hp = 1
                unit.special.deathWard = nil
            end
            -- Furia 5: nao cai por 3 rodadas. Ao contrario do deathWard, nao se
            -- consome no primeiro golpe -- e o efeito de "quase deus".
            if unit.hp <= 0 and active(unit, "undying") then unit.hp = 1 end
            -- a Furia inteira morre com ele: sobreviver e o preco da escada.
            Behaviors.dispatch("team_15", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
            if unit.hp <= 0 then
                for _, ally in ipairs(team) do
                    if ally.id == 20010 and ally.hp > 0 and ally.special
                            and not ally.special.rescueUsed then
                        ally.special.rescueUsed = true
                        unit.hp = math.floor(unit.maxHp * .15)
                        break
                    end
                end
            end
            -- Sobrevivencias de uma vez: Usopp mente, Orochimaru troca de corpo
            if unit.hp <= 0 and not unit.special.cheatedDeath then
                if unit.id == 20036 then
                    unit.special.cheatedDeath = true
                    unit.hp = 1
                elseif unit.id == 20121 then
                    unit.special.cheatedDeath = true
                    unit.hp = 1
                elseif unit.id == 20102 then
                    unit.special.cheatedDeath = true
                    unit.hp = math.floor(unit.maxHp * .30)
                    removeNegatives(unit)
                end
            end
            -- Naruto Doceria: abate restaura folego
            Behaviors.dispatch("team_16", unit, {battle=battle, unit=unit, team=team, orochimaruAlive=orochimaruAlive})
        end
    end
end

return M
