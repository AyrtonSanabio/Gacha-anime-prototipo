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
            if unit.id == 20102 and unit.hp > 0 then orochimaruAlive[unit.team] = true end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if not unit.special then unit.special = {} end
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
            if unit.id == 20093 and unit.hp > 0 then
                addStack(unit, "hype", 1)
                local total = (unit.special.hypeTotal or 0) + 1
                unit.special.hypeTotal = total
                if total % 3 == 0 then addStack(unit, "hypeBonus", 1) end
            end
            -- Gohan: sofre pelos aliados
            if unit.id == 20020 and unit.hp > 0 then
                for _, ally in ipairs(team) do
                    if ally ~= unit then
                        local last = unit.special["gohanHp" .. ally.slot]
                        if last and ally.hp < last then addStack(unit, "fury", 2) end
                        if last and last > 0 and ally.hp <= 0 then addStack(unit, "fury", 4) end
                        unit.special["gohanHp" .. ally.slot] = ally.hp
                    end
                end
            end
            -- Chopper: cura de graca no inicio da rodada, sobre a vida faltante
            if unit.id == 20010 and unit.hp > 0 then
                local pior, piorPct
                for _, ally in ipairs(team) do
                    local pct = ally.hp / math.max(1, ally.maxHp)
                    if ally.hp > 0 and (not pior or pct < piorPct) then pior, piorPct = ally, pct end
                end
                if pior and pior.hp < pior.maxHp then
                    local faltando = pior.maxHp - pior.hp
                    pior.hp = math.min(pior.maxHp, pior.hp + math.floor(faltando * .02))
                end
            end
            -- Sakura: regeneracao dos aliados muito feridos
            if unit.id == 20109 and unit.hp > 0 then
                for _, ally in ipairs(team) do
                    if ally.hp > 0 and ally.hp / ally.maxHp < .40 then
                        ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .05))
                    end
                end
            end
            -- Franky: escudo pessoal quebrado vira cura, SP e presente dobrado
            if unit.id == 20017 and unit.special.frankyArmed and (unit._shield or 0) <= 0 then
                unit.special.frankyArmed = nil
                unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .08))
                addSp(unit, 15)
                unit.special.giftDouble = true
            end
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
            if unit.id == 20034 and unit.hp > 0 then addSp(unit, 5) end
            -- Naruto Valentine: perda do Par vira raiva permanente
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
            -- Susanoo: soma o que o escudo absorveu e, ao quebrar, despeja
            -- metade no inimigo com a maior defesa.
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
            -- Zoro Ronin Negro: cada queda em campo o deixa mais forte
            if unit.id == 20136 and unit.hp > 0 then
                local fallen = 0
                for _, side in ipairs({ battle.player, battle.enemy }) do
                    for _, other in ipairs(side) do if other.hp <= 0 then fallen = fallen + 1 end end
                end
                local counted = unit.special.roninCounted or 0
                if fallen > counted then
                    unit.special.roninBase = unit.special.roninBase or unit.atk or 0
                    unit.special.roninCounted = fallen
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.roninBase or 0) * .50 * (fallen - counted))
                end
            end
            -- Sabo Valentine: a queda do Irmao vira heranca
            if unit.id == 20108 and unit.hp > 0 and not unit.special.bondLost and unit.special.bondSlot then
                for _, ally in ipairs(team) do
                    if ally.slot == unit.special.bondSlot and ally.hp <= 0 then
                        unit.special.bondLost = true
                        unit.atk = (unit.atk or 0) + math.floor((unit.special.bondAtk or 0) * .30)
                    end
                end
            end
            -- Sasuke Valentine: a morte do Alvo do Odio restaura tudo
            if unit.id == 20116 and unit.hp > 0 and unit.special.hateSlot then
                local foes = unit.team == "player" and battle.enemy or battle.player
                for _, foe in ipairs(foes) do
                    if foe.slot == unit.special.hateSlot and foe.hp <= 0 then
                        -- Odio que Encadeia: a queda do alvo alimenta o proximo.
                        unit.special.hateSlot = nil
                        unit.hp = unit.maxHp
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
            -- Ace: a queimadura salta do morto para o vizinho vivo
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
            -- Luffy Miau: sete vidas, cada uma cobra 20% do ATK
            if unit.id == 20055 and unit.hp <= 0 and stackValue(unit, "lives") > 0 then
                addStack(unit, "lives", -1)
                unit.hp = 1
                unit.atk = math.floor((unit.atk or 0) * .80)
            end
            -- Fora de perigo (Cirurgia de Emergencia) e o resgate do Chopper
            if unit.hp <= 0 and active(unit, "deathWard") then
                unit.hp = 1
                unit.special.deathWard = nil
            end
            -- Furia 5: nao cai por 3 rodadas. Ao contrario do deathWard, nao se
            -- consome no primeiro golpe -- e o efeito de "quase deus".
            if unit.hp <= 0 and active(unit, "undying") then unit.hp = 1 end
            -- a Furia inteira morre com ele: sobreviver e o preco da escada.
            if unit.id == 20127 and unit.hp <= 0 and unit.special then
                clearStack(unit, "berserk")
                unit.special.gutsWarDog = nil
            end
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
            if unit.id == 20094 and unit.hp > 0 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                local dead = 0
                for _, foe in ipairs(foes) do if foe.hp <= 0 then dead = dead + 1 end end
                if dead > (unit.special.mealsCounted or 0) then
                    unit.special.mealsCounted = dead
                    unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .20))
                    unit.charge = unit.maxCharge
                end
            end
        end
    end
end

return M
