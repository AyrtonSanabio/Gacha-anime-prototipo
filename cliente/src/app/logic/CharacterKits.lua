-- Runtime dos kits. As definicoes estaticas vivem em app.characters.KitCatalog.
local M = {}
local K = require("app.characters.KitCatalog").all()

function M.get(id) return K[tonumber(id)] end

-- Quem ignora a protecao da linha de frente na escolha de alvo.
-- Hinata Rainha do Xadrez alcanca qualquer casa; Usopp e sniper e mira o fundo.
local ANY_ROW = { [20033] = "any", [20121] = "back", [20009] = "any", [20112] = "front" }

function M.rowRule(unit) return unit and ANY_ROW[unit.id] or nil end
function M.has(id) return K[tonumber(id)] ~= nil end

local SPECIAL_STATUS = {
    graceMark = { label="Marcado", short="MAR", polarity="negative", color={235,105,90} },
    wetMark = { label="Molhado", short="MOL", polarity="negative", color={90,175,245} },
    damageDown = { label="Dano reduzido", short="DAN", polarity="negative", color={225,105,105} },
    weakenIncoming = { label="Ataque enfraquecido", short="FRA", polarity="negative", color={220,125,125} },
    ultTax = { label="Ultimate mais cara", short="SP+", polarity="negative", color={220,120,120} },
    basicOnly = { label="Somente básico", short="BAS", polarity="negative", color={215,125,100} },
    confused = { label="Confusão", short="CON", polarity="negative", color={210,115,220} },
    devilContract = { label="Contrato", short="CTR", polarity="negative", color={195,80,105} },
    spGainDown = { label="Ganho de SP reduzido", short="SP-", polarity="negative", color={215,115,115} },
    noResource = { label="Sem SP/carga", short="0SP", polarity="negative", color={225,95,95} },
    healDown = { label="Cura reduzida", short="CUR", polarity="negative", color={215,105,105} },
    shieldDown = { label="Escudo reduzido", short="ESC", polarity="negative", color={215,105,105} },
    invertBuff = { label="Próximo buff invertido", short="INV", polarity="negative", color={205,105,190} },
    dodgeNext = { label="Esquiva preparada", short="ESQ", polarity="positive", color={110,205,165} },
    counterGuard = { label="Contra-ataque preparado", short="REV", polarity="positive", color={110,205,165} },
    teamCounter = { label="Proteção por contra-ataque", short="PRO", polarity="positive", color={105,195,225} },
    meditate = { label="Meditação", short="MED", polarity="positive", color={115,205,180} },
    damageBuff = { label="Dano aumentado", short="ATK", polarity="positive", color={120,220,145} },
    amplifyBuff = { label="Buffs ampliados", short="AMP", polarity="positive", color={120,215,155} },
    stealHealing = { label="Roubo de cura", short="RCR", polarity="positive", color={115,215,155} },
    guardianBasic = { label="Interposicao", short="20%", polarity="positive", color={105,195,225} },
    guardianWall = { label="Muralha", short="50%", polarity="positive", color={105,195,225} },
    guardianFortress = { label="Fortaleza", short="100%", polarity="positive", color={95,185,235} },
    plates = { label="Placas", short="PLC", polarity="positive", color={150,195,220} },
    warMachine = { label="Maquina de Guerra", short="80%", polarity="positive", color={225,155,90} },
    bluePressure = { label="Pressao Azul", short="AZL", polarity="positive", color={95,165,240} },
    blueTaunt = { label="Orgulho Blue", short="ATR", polarity="positive", color={95,165,240} },
    -- lote 2026-08-02
    contract = { label="Contrato", short="CTT", polarity="negative", color={120,150,255} },
    temperature = { label="Temperatura", short="TMP", polarity="negative", color={255,140,80} },
    amaterasu = { label="Chama Negra", short="AMT", polarity="negative", color={80,60,90} },
    pacified = { label="Pacificado", short="PAZ", polarity="negative", color={255,180,90} },
    healBlock = { label="Cura bloqueada", short="XCU", polarity="negative", color={215,105,105} },
    shadows = { label="Sombras", short="SMB", polarity="positive", color={110,95,160} },
    mahoraga = { label="Adaptacao", short="ADP", polarity="positive", color={150,130,200} },
    fury = { label="Furia", short="FUR", polarity="positive", color={255,215,80} },
    hype = { label="Empolgacao", short="EMP", polarity="positive", color={255,150,200} },
    sage = { label="Energia Natural", short="NAT", polarity="positive", color={140,220,140} },
    sageMode = { label="Modo Sabio", short="SAB", polarity="positive", color={255,180,90} },
    moons = { label="Luas", short="LUA", polarity="positive", color={190,210,255} },
    dodges = { label="Instinto", short="INS", polarity="positive", color={200,225,255} },
    ssjForm = { label="Super Saiyajin", short="SSJ", polarity="positive", color={255,215,80} },
    concentrate = { label="Concentracao", short="KI+", polarity="positive", color={120,190,255} },
    disguised = { label="Disfarcado", short="DSF", polarity="positive", color={150,200,255} },
    knockdown = { label="Quedas", short="KO", polarity="negative", color={235,120,90} },
    debt = { label="Divida", short="DIV", polarity="negative", color={200,170,90} },
    debtForced = { label="Cobrado", short="COB", polarity="negative", color={200,150,80} },
    cityBoss = { label="Dono da Cidade", short="DON", polarity="positive", color={210,180,100} },
    frankyRebuild = { label="Escudo reserva", short="RES", polarity="positive", color={120,200,230} },
    ember = { label="Brasa", short="BRA", polarity="negative", color={255,130,60} },
    parasite = { label="Parasita", short="PAR", polarity="negative", color={225,120,220} },
    homework = { label="Licao de Casa", short="LIC", polarity="negative", color={230,170,90} },
    parasol = { label="Guarda-Sol", short="SOL", polarity="positive", color={255,220,120} },
    shrine = { label="Santuario", short="SAN", polarity="negative", color={190,60,70} },
    hateMark = { label="Alvo do Odio", short="ODI", polarity="negative", color={200,70,90} },
}

function M.statusList(unit)
    local out = {}
    for key, state in pairs(unit.special or {}) do
        local meta = SPECIAL_STATUS[key]
        if meta and type(state) == "table" and (state.turns == nil or state.turns > 0) then
            out[#out + 1] = {
                key = key, label = meta.label, short = meta.short,
                polarity = meta.polarity, color = meta.color, dur = state.turns,
            }
        end
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

local function alive(combat, list) return combat.aliveMembers(list or {}) end

local function lowest(list, score)
    local best, value
    for _, unit in ipairs(list) do
        local current = score(unit)
        if best == nil or current < value then best, value = unit, current end
    end
    return best
end

local function addSp(unit, amount)
    unit.sp = math.max(0, math.min(unit.maxSp or 100, (unit.sp or 0) + amount))
end

local function heal(unit, pct)
    local amount = math.floor((unit.maxHp or 0) * pct)
    if M.adjustHealing then amount = M.adjustHealing(unit, amount) end
    unit.hp = math.min(unit.maxHp, unit.hp + amount)
    return amount
end

local function applyShield(Effects, unit, pct)
    return Effects.apply(unit, "shield", { mag = pct, dur = 2 })
end

local function effect(unit, key, value, turns)
    unit.special = unit.special or {}
    unit.special[key] = { value = value, turns = turns or 1 }
end

local function active(unit, key)
    local value = unit.special and unit.special[key]
    return value and (value.turns == nil or value.turns > 0) and value or nil
end

local NEGATIVE_FX = { stun = true, silence = true, control = true, burn = true,
    poison = true, bleed = true, debuff = true }

-- remove efeitos negativos do alvo; `limit` nil = todos
local function removeNegatives(unit, limit)
    local removed = 0
    for index = #(unit._fx or {}), 1, -1 do
        if NEGATIVE_FX[unit._fx[index].key] then
            table.remove(unit._fx, index)
            removed = removed + 1
            if limit and removed >= limit then break end
        end
    end
    return removed
end

-- Recursos acumulaveis genericos (Sombras, Furia, Empolgacao, Luas, Esquivas...).
-- Guardados como { value = n } sem `turns`, entao nao expiram no tickUnit.
local function stackValue(unit, key)
    local state = unit.special and unit.special[key]
    return state and state.value or 0
end

local function addStack(unit, key, amount, cap)
    if not amount or amount == 0 then return end
    unit.special = unit.special or {}
    local state = unit.special[key]
    if not state then state = { value = 0 }; unit.special[key] = state end
    state.value = state.value + amount
    if cap then state.value = math.min(cap, state.value) end
    if state.value < 0 then state.value = 0 end
end

local function clearStack(unit, key)
    if unit.special then unit.special[key] = nil end
end

-- quantos inimigos do time adversario ja cairam (Hinata Rainha do Xadrez)
local function fallenEnemies(unit)
    local battle = unit._battle
    if not battle then return 0 end
    local foes = unit.team == "player" and battle.enemy or battle.player
    local count = 0
    for _, foe in ipairs(foes) do if foe.hp <= 0 then count = count + 1 end end
    return count
end

-- Pressao Azul (Vegeta SSJ Blue): cargas permanentes, teto de 5
local BLUE_MAX = 5

local function bluePressure(unit)
    local state = unit.special and unit.special.bluePressure
    return state and state.value or 0
end

local function addBluePressure(unit, amount)
    if amount <= 0 then return end
    unit.special = unit.special or {}
    local state = unit.special.bluePressure
    if not state then state = { value = 0 }; unit.special.bluePressure = state end
    state.value = math.min(BLUE_MAX, state.value + amount)
end

local MIND_FX = { confused = true, stun = true, silence = true, control = true }

-- Mente Inabalavel (Luffy Monge): nenhum efeito negativo cola nele, e cada um
-- impedido vira SP e cura -- no maximo uma vez por acao inimiga.
local function monkWard(target, key)
    if target.id ~= 20057 or not NEGATIVE_FX[key] then return false end
    target.special = target.special or {}
    if not target.special.wardUsed then
        target.special.wardUsed = true
        addSp(target, 8)
        target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .04))
    end
    return true
end

function M.transformEffect(target, key, opts)
    if monkWard(target, key) then return "__blocked", opts end
    -- Mahoraga: adaptacao permanente ao ultimo tipo sofrido
    local adapted = target.special and target.special.mahoraga
    if adapted and adapted.value == key then return "__blocked", opts end
    if target.special then target.special.lastDebuffKey = key end
    -- Rede Mental Yamanaka: a equipe da Ino nao sofre tecnica mental
    if MIND_FX[key] and target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20034 and ally.hp > 0 then return "__blocked", opts end
        end
    end
    if target.id == 20130 and (active(target, "guardianWall") or active(target, "guardianFortress"))
            and (key == "stun" or key == "silence" or key == "control") then
        return "__blocked", opts
    end
    if (key == "buff" or key == "crit") and active(target, "invertBuff") then
        local original = key
        target.special.invertBuff = nil
        key = "debuff"
        opts.stat = opts.stat or (original == "crit" and "crit" or "atk")
    end
    if key == "buff" and target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            local amp = active(ally, "amplifyBuff")
            if amp then opts.mag = (opts.mag or 0) * (1 + amp.value); break end
        end
    end
    return key, opts
end

function M.adjustHealing(target, amount)
    -- Rasenshuriken: corte que nao cicatriza
    if active(target, "healBlock") then return 0 end
    local down = active(target, "healDown")
    if down then amount = math.floor(amount * (1 - down.value)) end
    -- Gojo Onsen: cada Temperatura reduz 10% da cura
    local temp = stackValue(target, "temperature")
    if temp > 0 then amount = math.floor(amount * math.max(.4, 1 - temp * .08)) end
    -- Megumi: cacador de mortos-vivos
    local battle = target._battle
    if battle then
        local foes = target.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.id == 20076 and foe.hp > 0 then amount = math.floor(amount * .55); break end
        end
    end
    if amount > 0 then
        target.special = target.special or {}
        target.special.healedThisRound = true
    end
    local battle = target._battle
    if battle and amount > 0 then
        local enemy = target.team == "player" and battle.enemy or battle.player
        for _, nami in ipairs(enemy) do
            if nami.id == 20085 and nami.hp > 0 then
                local allies = nami.team == "player" and battle.player or battle.enemy
                local recipient = lowest(alive({ aliveMembers = function(list) return list end }, allies), function(unit) return unit.hp / unit.maxHp end)
                if recipient then
                    local share = active(nami, "stealHealing") and .30 or .50
                    recipient.hp = math.min(recipient.maxHp, recipient.hp + math.floor(amount * share))
                end
                break
            end
        end
    end
    return amount
end

function M.adjustShield(target, amount)
    local down = active(target, "shieldDown")
    return down and math.floor(amount * (1 - down.value)) or amount
end

function M.prepareBattle(battle)
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            local custom = M.get(unit.id)
            unit.special = {}
            if custom then
                unit.type = custom.class or unit.type
                local cost = custom.ultimate.spCost or 100
                unit.maxSp = cost
                unit.sp = math.min(unit.sp or 0, cost)
                if unit.id == 20064 then unit.special.muayMult = .25 end
                if unit.id == 20046 then unit.special.capoeiraStep = 1 end
                if unit.id == 20049 then unit.special.freedom = 0 end
                if unit.id == 20065 then unit.special.gifts = 0 end
                if unit.id == 20126 then unit.special.preyThreshold = 8 end
                if unit.id == 20132 then
                    unit.special.plates = { value = 6 }
                    unit.special.modularArmed = true
                end
                if unit.id == 20032 then unit.special.gentleStep = 1 end
                if unit.id == 20018 then
                    unit.special.gohanBase = unit.atk or 0
                    unit.atk = math.floor((unit.atk or 0) * .80)
                end
                if unit.id == 20134 then
                    local foes = unit.team == "player" and battle.enemy or battle.player
                    local pick
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and (not pick or (foe.atk or 0) > (pick.atk or 0)) then pick = foe end
                    end
                    unit.special.rivalSlot = pick and pick.slot or nil
                end
                if unit.id == 20108 then
                    local allies = unit.team == "player" and battle.player or battle.enemy
                    local best
                    for _, ally in ipairs(allies) do
                        if ally ~= unit and ally.hp > 0 and (not best or (ally.atk or 0) > (best.atk or 0)) then best = ally end
                    end
                    if best then
                        unit.special.bondSlot = best.slot
                        unit.special.bondAtk = best.atk or 0
                        unit.atk = (unit.atk or 0) + math.floor((best.atk or 0) * .25)
                    end
                end
                if unit.id == 20055 then unit.special.lives = { value = 3 } end
                if unit.id == 20017 then
                    unit._shield = math.floor(unit.maxHp * .25)
                    unit._shieldTurns = 99
                    unit.special.frankyArmed = true
                end
                if unit.id == 20101 then
                    -- Par definido UMA vez, pelo slot vizinho; nunca refeito depois
                    local allies = unit.team == "player" and battle.player or battle.enemy
                    local best
                    for _, ally in ipairs(allies) do
                        if ally ~= unit and ally.hp > 0 then
                            local distance = math.abs((ally.slot or 0) - (unit.slot or 0))
                            if not best or distance < best.distance
                                    or (distance == best.distance and (ally.slot or 0) < best.slot) then
                                best = { slot = ally.slot, distance = distance }
                            end
                        end
                    end
                    unit.special.pairSlot = best and best.slot or nil
                end
                if unit.id == 20019 then unit.special.disguised = { value = 1 } end
                if unit.id == 20029 then
                    -- Lenda dos Saiyajins: comeca 15% mais fraco, fora de forma
                    unit.special.ssjBaseAtk = unit.atk or 0
                    unit.atk = math.floor((unit.atk or 0) * 1)
                end
                if unit.id == 20118 then unit.special.catalogSlot = nil end
                if unit.id == 20123 then
                    -- bases guardadas para o ganho permanente do Principe Inabalavel
                    unit.special.blueBaseAtk = unit.atk or 0
                    unit.special.blueBaseDefP = unit.defPhysical or unit.def or 0
                    unit.special.blueBaseDefM = unit.defMagical or unit.def or 0
                    unit.special.blueLastHp = unit.hp
                    unit.special.blueLoss = 0
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local frontDef = 0
        for _, unit in ipairs(team) do
            if unit.slot <= 3 and unit.id ~= 20127 and unit.hp > 0 then
                frontDef = frontDef + (unit.defPhysical or unit.def or 0)
            end
        end
        for _, unit in ipairs(team) do
            if unit.id == 20127 then
                local borrowed = math.floor(frontDef * .25)
                unit.defPhysical = (unit.defPhysical or unit.def or 0) + borrowed
                unit.defMagical = (unit.defMagical or unit.def or 0) + borrowed
                unit.def = unit.defPhysical
                unit.atk = unit.atk + math.floor(borrowed * .40)
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20126 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                local candidates = {}
                for _, foe in ipairs(foes) do if foe.hp > 0 then candidates[#candidates + 1] = foe end end
                if #candidates > 0 then unit.special.preySlot = candidates[math.random(#candidates)].slot end
            end
        end
    end
end

-- Par fixo do Naruto Valentine: definido uma unica vez, nunca refeito.
function M.pairedAlly(battle, unit)
    if not unit.special then return nil end
    local slot = unit.special.pairSlot
    if not slot then return nil end
    local allies = unit.team == "player" and battle.player or battle.enemy
    for _, ally in ipairs(allies) do
        if ally.slot == slot and ally.hp > 0 then return ally end
    end
    return nil
end

-- Efeitos de inicio/fim de turno do lote 2026-08-02 (dano continuo, regeneracao
-- e custos proprios). Roda no tickUnit, antes das duracoes serem decrementadas.
local function tickNewKits(unit)
    if unit.hp <= 0 then return end
    unit.special = unit.special or {}
    unit.special.healedThisRound = nil
    unit.special.knockedLast = nil
    unit.special.wardUsed = nil
    unit.special.debtPaidThisAction = nil
    if unit.id == 20131 then unit.special.infinityUsed = nil end
    if unit.id == 20037 then unit.special.lightUsed = nil end

    -- Santuario Malevolente: o dominio corta sozinho, toda rodada, sem acao.
    if active(unit, "shrine") then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .09))
    end
    -- Licao de Casa: quem age sem ter estudado, paga na hora de responder.
    if active(unit, "homework") then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .04))
    end

    -- Gojo Onsen: Temperatura queima e o dono se cura de parte
    local temp = stackValue(unit, "temperature")
    if temp > 0 then
        local burn = math.floor(unit.maxHp * .010 * temp)
        unit.hp = math.max(1, unit.hp - burn)
        local battle = unit._battle
        if battle then
            local foes = unit.team == "player" and battle.enemy or battle.player
            for _, foe in ipairs(foes) do
                if foe.id == 20025 and foe.hp > 0 then
                    foe.hp = math.min(foe.maxHp, foe.hp + math.floor(burn * .05)); break
                end
            end
        end
    end
    -- Itachi: Chamas Negras dobram a cada rodada e nao saem
    local flames = stackValue(unit, "amaterasu")
    if flames > 0 then
        local mult = unit.special.amaterasuMult or 1
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .04 * flames * mult))
        unit.special.amaterasuMult = math.min(16, mult * 2)
    end
    if unit.id == 20035 then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .06))  -- doenca terminal
    end
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10))
    end
    if unit.id == 20029 then
        if active(unit, "ssjForm") then
            unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .01))
        elseif (unit.sp or 0) >= math.floor((unit.maxSp or 100) * .60) or unit.hp / unit.maxHp < .70 then
            effect(unit, "ssjForm", true, 99)
            unit.atk = math.floor((unit.special.ssjBaseAtk or unit.atk) * 1)
        end
    end
end

function M.tickUnit(unit)
    tickNewKits(unit)
    local fortress = active(unit, "guardianFortress")
    if fortress and fortress.turns == 1 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor((fortress.damageReceived or 0) * .30))
        unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
        unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
    end
    for key, state in pairs(unit.special or {}) do
        if type(state) == "table" and state.turns then
            state.turns = state.turns - 1
            if state.turns <= 0 then unit.special[key] = nil end
        end
    end
end

function M.outgoingMultiplier(attacker, target)
    local mult = 1
    if attacker.id == 20040 then
        mult = mult * (1 + math.floor((1 - attacker.hp / attacker.maxHp) * 10 + .0001) * .10)
    elseif attacker.id == 20064 then
        mult = mult * (attacker.special.muayMult or .25)
    elseif attacker.id == 20067 and (target.type == "suporte" or target.type == "skill") then
        mult = mult * (target.hp / target.maxHp < .5 and 1.45 or 1.30)
    elseif attacker.id == 20070 and attacker.hp / attacker.maxHp > .70 then
        mult = mult * 1.08
    elseif attacker.id == 20123 then
        mult = mult * (1 + bluePressure(attacker) * .05)
    elseif attacker.id == 20020 then
        mult = mult * (1 + stackValue(attacker, "fury") * .10)          -- Gohan SSJ2
    elseif attacker.id == 20093 then
        mult = mult * (1 + stackValue(attacker, "hypeBonus") * .10)     -- Naruto Carnaval
    elseif attacker.id == 20100 then
        mult = mult * (attacker.hp / attacker.maxHp > .50 and 1.30 or 1) -- Seis Caminhos
    elseif attacker.id == 20033 then
        mult = mult * (1 + fallenEnemies(attacker) * .10)               -- Hinata Xadrez
    elseif attacker.id == 20118 then
        mult = mult * (1 + stackValue(attacker, "catalog") * .06)       -- Tashigi
    elseif attacker.id == 20027 and target.type == "skill" then
        mult = mult * 1.25                                              -- Duelo de Rajadas
    end
    if attacker.id == 20029 and active(attacker, "ssjForm") then mult = mult * 1.70 end
    if attacker.id == 20105 then mult = mult * (1 + stackValue(target, "ember") * .15) end
    if attacker.id == 20134 and attacker.special then
        mult = mult * (target.slot == attacker.special.rivalSlot and 1.50 or .80)
    end
    if attacker.id == 20116 and active(target, "hateMark") then mult = mult * 1.15 end
    if attacker.id == 20099 and active(attacker, "sageMode") then mult = mult * 1.25 end
    if attacker.id == 20099 then mult = mult * ((target._shield or 0) > 0 and 1.35 or 1.12) end
    if active(attacker, "concentrate") then
        local state = attacker.special.concentrate
        mult = mult * (1 + (state.value or 1.20))
        attacker.special.concentrate = nil
    end
    if active(attacker, "pacified") then mult = mult * .60 end
    -- Divida do Crocodile: o devedor bate menos nos ALIADOS dele, nunca nele.
    local debts = stackValue(attacker, "debt")
    if debts > 0 and target.id ~= 20012 and attacker._battle then
        local defenders = target.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20012 and ally.hp > 0 then
                mult = mult * math.max(.50, 1 - debts * .05)
                if not attacker.special.debtPaidThisAction then
                    attacker.special.debtPaidThisAction = true
                    addSp(ally, 5)
                    ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .015 * debts))
                end
                break
            end
        end
    end
    -- Contrato Aberto (Gojo Mafia): a equipe inteira bate mais no alvo marcado
    if active(target, "contract") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20023 and ally.hp > 0 and active(ally, "contractOpen") then
                mult = mult * 1.50; break
            end
        end
    end
    if active(target, "graceMark") then mult = mult * 1.20 end
    if active(target, "wetMark") then mult = mult * 1.15 end
    if active(attacker, "damageBuff") then mult = mult * (1 + active(attacker, "damageBuff").value) end
    if active(attacker, "damageDown") then mult = mult * (1 - active(attacker, "damageDown").value) end
    if target._battle and (attacker.sp or 0) >= 30 then
        local defenders = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20090 and ally.hp > 0 then mult = mult * .90; break end
        end
    end
    return mult
end

function M.incomingMultiplier(target, attacker, action, actionToken)
    local mult = 1
    local enemyCount = 0
    if target.id == 20039 then mult = mult end
    if target.id == 20125 and target._battle then
        for _, unit in ipairs(target.team == "player" and target._battle.enemy or target._battle.player) do
            if unit.hp > 0 then enemyCount = enemyCount + 1 end
        end
        mult = mult * math.max(.72, 1 - math.max(0, enemyCount - 1) * .03)
    end
    if target.id == 20123 then
        mult = mult * math.max(.20, 1 - bluePressure(target) * .04)
        if active(target, "blueTaunt") and action ~= "dot" then addSp(target, 8) end
    end
    if target.id == 20019 and active(target, "disguised") then mult = mult * .70 end
    if target.id == 20007 and action ~= "dot" then mult = mult * .70 end
    if target.id == 20056 and action ~= "dot" and action ~= "counter" then
        mult = mult * 1.20
        actionToken = actionToken or {}
        if attacker and attacker.hp > 0 and not actionToken._wetThorns then
            actionToken._wetThorns = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .40))
        end
    end
    if target.id == 20014 and target._battle and action ~= "dot" then
        local share = active(target, "parasiteShare") and .60 or .35
        local foes = target.team == "player" and target._battle.enemy or target._battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and active(foe, "parasite") then
                actionToken = actionToken or {}
                if not actionToken._parasite then
                    actionToken._parasite = true
                    foe.hp = math.max(0, foe.hp - math.floor((target.atk or 0) * share))
                end
                mult = mult * (1 - share * .5)
                break
            end
        end
    end
    if target.id == 20018 and action ~= "dot" and target.special then
        actionToken = actionToken or {}
        if not actionToken._gohanRage then
            actionToken._gohanRage = true
            target.atk = (target.atk or 0) + math.floor((target.special.gohanBase or 0) * .16)
        end
    end
    -- Ninguem Toca no Chefe: quem bate no Gojo Mafia sai marcado
    if target.id == 20023 and attacker and attacker.hp > 0 then effect(attacker, "contract", true, 3) end
    if target.id == 20034 and active(target, "possessing") then mult = mult * 2 end
    if active(target, "pairLink") then mult = mult * (1 - (active(target, "pairLink").value or .30)) end
    -- Modo Sabio: revida cada ataque recebido, uma vez por acao do agressor.
    if target.id == 20099 and active(target, "sageMode") and attacker and attacker.hp > 0
            and action ~= "counter" and action ~= "dot" then
        actionToken = actionToken or {}
        if not actionToken._sageCounter then
            actionToken._sageCounter = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .80))
        end
    end
    local meditating = active(target, "meditate")
    if meditating then mult = mult * (1 - (meditating.value or .40)) end
    if active(target, "weakenIncoming") then mult = mult * (1 - active(target, "weakenIncoming").value) end
    if target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20039 and ally.hp > 0 then mult = mult * .94; break end
        end
    end
    if target.id == 20132 and action ~= "dot" and action ~= "counter" then
        local plates = target.special and target.special.plates
        actionToken = actionToken or {}
        actionToken._kaidoPlates = actionToken._kaidoPlates or {}
        local actionReduction = actionToken._kaidoPlates[target]
        if actionReduction then
            mult = mult * actionReduction
        elseif plates and plates.value > 0 then
            plates.value = plates.value - 1
            target.special.lostPlate = true
            local war = active(target, "warMachine")
            actionReduction = war and .35 or .55
            actionToken._kaidoPlates[target] = actionReduction
            mult = mult * actionReduction
            if war and attacker and attacker.hp > 0 then
                attacker.hp = math.max(0, attacker.hp - math.floor(target.atk * .60))
            end
            if plates.value == 0 and target.special.modularArmed then
                target.special.modularArmed = false
                target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .10))
                addSp(target, 15)
                target.special.modularBasic = true
                for index, state in ipairs(target._fx or {}) do
                    if state.key == "stun" or state.key == "silence" or state.key == "control"
                            or state.key == "burn" or state.key == "poison" or state.key == "bleed"
                            or state.key == "debuff" then
                        table.remove(target._fx, index)
                        break
                    end
                end
            end
        end
    end
    return mult
end

function M.splitIncomingDamage(target, raw)
    local battle = target._battle
    if not battle or raw <= 0 then return nil end
    -- Meditacao Absoluta guarda o dano que deixou de sofrer para devolver na ultimate.
    local meditating = active(target, "meditate")
    if meditating and target.id == 20057 then
        local value = meditating.value or .40
        if value > 0 and value < 1 then
            target.special.stored = (target.special.stored or 0) + math.floor(raw * value / (1 - value))
        end
    end
    local team = target.team == "player" and battle.player or battle.enemy
    local guardian
    for _, ally in ipairs(team) do
        if ally.id == 20130 and ally.hp > 0 and ally ~= target then guardian = ally; break end
    end
    if not guardian then return nil end
    local transfer, reduction, source
    local fortress = active(guardian, "guardianFortress")
    local wall = active(guardian, "guardianWall")
    local basic = active(guardian, "guardianBasic")
    if fortress then transfer, reduction, source = 1, .65, fortress
    elseif wall and wall.slots and wall.slots[target.slot] then transfer, reduction, source = .50, .50, wall
    elseif basic and basic.slot == target.slot then transfer, reduction, source = .20, .50, basic end
    if not transfer then return nil end
    local redirected = math.max(1, math.floor(raw * transfer * (1 - reduction)))
    if wall then addSp(guardian, 5) end
    if fortress then fortress.damageReceived = (fortress.damageReceived or 0) + redirected end
    return { guardian = guardian, targetDamage = math.floor(raw * (1 - transfer)),
        guardianDamage = redirected, immortal = fortress ~= nil }
end

-- Modo Sabio: le o ataque antes dele sair, entao nada nele e critico.
function M.blocksCrit(target)
    return target and target.id == 20099 and active(target, "sageMode") ~= nil
end

-- Corpo sob Edo Tensei: continua no slot original, mas nao conta como membro
-- vivo do time dele para a condicao de vitoria.
function M.isReanimated(unit)
    return unit and unit.hp > 0 and active(unit, "edoTensei") ~= nil
end

function M.beforeAction(battle, unit, action, combat)
    local contract = active(unit, "devilContract")
    if contract and (action == "charged" or action == "ultimate") then
        local pct = action == "ultimate" and .15 or .08
        unit.hp = math.max(0, unit.hp - math.floor(unit.maxHp * pct))
        if unit.hp <= 0 then return false, "contract" end
    end
    -- Ino esta com a mente fora do corpo: perde a proxima acao.
    if active(unit, "possessing") then return false, "possessing" end
    -- Velocidade da Luz: Kizaru dispara antes da ultimate inimiga sair.
    if action == "ultimate" and combat then
        local foes = unit.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.id == 20037 and foe.hp > 0 and not (foe.special or {}).lightUsed then
                foe.special = foe.special or {}
                foe.special.lightUsed = true
                combat.strike(foe, unit, 150, false, { battle = battle, action = "interrupt" })
                if unit.hp <= 0 then return false, "interrompido" end
                break
            end
        end
    end
    return true
end

function M.targetOverride(battle, attacker, action)
    if action == "basic" or action == "charged" then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and foe.id == 20132 and active(foe, "warMachine") then return foe end
        end
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and foe.id == 20123 and active(foe, "blueTaunt") then return foe end
        end
        if active(attacker, "debtForced") then
            for _, foe in ipairs(foes) do
                if foe.hp > 0 and foe.id == 20012 then return foe end
            end
        end
    end
    -- Reanimado pelo Edo Tensei ataca o proprio time, sem sair do slot.
    if active(attacker, "edoTensei") then
        local former = attacker.team == "player" and battle.player or battle.enemy
        local candidates = {}
        for _, ally in ipairs(former) do
            if ally.hp > 0 and ally ~= attacker and not active(ally, "edoTensei") then
                candidates[#candidates + 1] = ally
            end
        end
        if #candidates > 0 then
            return lowest(candidates, function(unit) return unit.hp / unit.maxHp end)
        end
    end
    -- Identidade Secreta: enquanto disfarcado, o Gohan Escolar nao e escolhido
    -- como alvo de ultimate por ninguem.
    if action == "ultimate" then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        local hidden, others = nil, {}
        for _, foe in ipairs(foes) do
            if foe.hp > 0 then
                if foe.id == 20019 and active(foe, "disguised") then hidden = foe
                else others[#others + 1] = foe end
            end
        end
        if hidden and #others > 0 then
            return lowest(others, function(unit) return unit.hp / unit.maxHp end)
        end
    end
    if action ~= "ultimate" and active(attacker, "confused") then
        local allies = attacker.team == "player" and battle.player or battle.enemy
        local candidates = {}
        for _, ally in ipairs(allies) do
            if ally.hp > 0 and ally ~= attacker then candidates[#candidates + 1] = ally end
        end
        if #candidates > 0 then return candidates[math.random(#candidates)] end
    end
    return nil
end

-- Reacoes de equipe do lote 2026-08-02: Furia do Gohan, Empolgacao do Carnaval,
-- regeneracao da Sakura, morte do Par e sobrevivencias unicas.
local function afterActionNewKits(battle)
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
                if total % 5 == 0 then addStack(unit, "hypeBonus", 1) end
            end
            -- Gohan: sofre pelos aliados
            if unit.id == 20020 and unit.hp > 0 then
                for _, ally in ipairs(team) do
                    if ally ~= unit then
                        local last = unit.special["gohanHp" .. ally.slot]
                        if last and ally.hp < last then addStack(unit, "fury", 2, 12) end
                        if last and last > 0 and ally.hp <= 0 then addStack(unit, "fury", 4, 12) end
                        unit.special["gohanHp" .. ally.slot] = ally.hp
                    end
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
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.roninBase or 0) * .30 * (fallen - counted))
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
                        unit.special.hateSlot = nil
                        unit.hp = unit.maxHp
                        unit.sp = unit.maxSp or 100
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
            -- Sobrevivencias de uma vez: Usopp mente, Orochimaru troca de corpo
            if unit.hp <= 0 and not unit.special.cheatedDeath then
                if unit.id == 20121 then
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

function M.afterAction(battle, event)
    afterActionNewKits(battle)
    -- Vegeta SSJ Blue: converte vida perdida acumulada em DEF/ATK permanentes
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20123 and unit.special then
                local last = unit.special.blueLastHp or unit.hp
                if unit.hp < last then
                    unit.special.blueLoss = (unit.special.blueLoss or 0) + (last - unit.hp)
                end
                unit.special.blueLastHp = unit.hp
                local step = math.max(1, math.floor(unit.maxHp * .10))
                while (unit.special.blueLoss or 0) >= step do
                    unit.special.blueLoss = unit.special.blueLoss - step
                    unit.defPhysical = (unit.defPhysical or unit.def or 0) + math.floor((unit.special.blueBaseDefP or 0) * .04)
                    unit.defMagical = (unit.defMagical or unit.def or 0) + math.floor((unit.special.blueBaseDefM or 0) * .04)
                    unit.def = unit.defPhysical
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.blueBaseAtk or 0) * .03)
                end
                if not unit.special.bluePride and unit.hp > 0 and unit.hp / unit.maxHp < .30 then
                    unit.special.bluePride = true
                    removeNegatives(unit)
                    unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
                    unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local angel
        for _, unit in ipairs(team) do
            if unit.id == 20039 and unit.hp > 0 and not unit.special.reviveUsed then angel = unit; break end
        end
        if angel then
            for _, ally in ipairs(team) do
                if ally.hp <= 0 and ally ~= angel then
                    ally.hp = math.max(1, math.floor(ally.maxHp * .25))
                    ally._shield = math.floor(ally.maxHp * .15)
                    ally._shieldTurns = 2
                    angel.special.reviveUsed = true
                    if event then event.revived = ally.name end
                    break
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local guardian
        for _, unit in ipairs(team) do if unit.id == 20130 and unit.hp > 0 then guardian = unit; break end end
        if guardian then
            guardian.special.lastShield = guardian.special.lastShield or {}
            for _, ally in ipairs(team) do
                if ally ~= guardian and ally.hp > 0 and ally.hp / ally.maxHp < .40
                        and not guardian.special.lastShield[ally.slot] then
                    guardian.special.lastShield[ally.slot] = true
                    ally._shield = math.max(ally._shield or 0, math.floor(guardian.maxHp * .12))
                    ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
                    for index, state in ipairs(ally._fx or {}) do
                        if state.key == "stun" or state.key == "silence" or state.key == "control"
                                or state.key == "burn" or state.key == "poison" or state.key == "bleed"
                                or state.key == "debuff" then table.remove(ally._fx, index); break end
                    end
                    addSp(guardian, 10)
                end
            end
        end
    end
end

function M.beforeIncoming(battle, attacker, target, action)
    -- Roxo do Gojo Batalha nao pode ser esquivado nem anulado
    -- Mihawk nunca erra: esquiva, bloqueio e anulacao nao funcionam contra ele.
    local unstoppable = (attacker.id == 20131 and action == "ultimate") or attacker.id == 20077
    -- Guarda-Sol da Nami Praia: anula a proxima ultimate inimiga.
    if action == "ultimate" and active(target, "parasol") then
        target.special.parasol = nil
        local battle_ = target._battle
        if battle_ then
            local allies = target.team == "player" and battle_.player or battle_.enemy
            for _, ally in ipairs(allies) do
                if ally.id == 20088 and ally.hp > 0 then addSp(ally, 20) end
                if ally.hp > 0 then ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .08)) end
            end
        end
        return { prevented = true, reason = "parasol" }
    end
    -- Brook Sans esquiva o PRIMEIRO ataque de cada inimigo, uma vez por inimigo.
    if not unstoppable and target.id == 20006 and attacker then
        target.special = target.special or {}
        target.special.sansSeen = target.special.sansSeen or {}
        local key = tostring(attacker.team) .. "_" .. tostring(attacker.slot)
        local used = target.special.sansCount or 0
        if not target.special.sansSeen[key] and used < 2 then
            target.special.sansSeen[key] = true
            target.special.sansCount = used + 1
            addSp(target, 12)
            return { prevented = true, reason = "sans" }
        end
    end
    -- Infinito: o primeiro ataque de cada rodada simplesmente nao chega
    if not unstoppable and target.id == 20131 and not (target.special or {}).infinityUsed then
        target.special = target.special or {}
        target.special.infinityUsed = true
        if math.random() < .70 then
            addSp(target, 10)
            return { prevented = true, reason = "infinity" }
        end
    end
    -- Instinto Superior: esquiva que cresce a cada esquiva
    if not unstoppable and target.id == 20030 and attacker.id ~= 20099 then
        local chance = math.min(.45, .20 + stackValue(target, "dodges") * .05)
        if math.random() < chance then
            addStack(target, "dodges", 1)
            target.special.dodgedRecently = true
            addSp(target, 15)
            return { prevented = true, reason = "instinto" }
        end
    end
    if active(target, "dodgeNext") and math.random() < active(target, "dodgeNext").value then
        target.special.dodgeNext = nil
        if target.id == 20030 then addStack(target, "dodges", 1); target.special.dodgedRecently = true end
        return { prevented = true, reason = "dodge", counterBy = target,
            counterRatio = target.id == 20030 and 100 or nil }
    end
    local guard = active(target, "counterGuard")
    if guard and action == "basic" then
        target.special.counterGuard = nil
        return { prevented = true, counterRatio = guard.counterRatio or 100 }
    end
    local team = target.team == "player" and battle.player or battle.enemy
    for _, ally in ipairs(team) do
        local teamCounter = active(ally, "teamCounter")
        if teamCounter and (action == "basic" or action == "charged") then
            return { prevented = true, counterRatio = 40, counterBy = ally }
        end
    end
    return nil
end

local function consume(attacker, action, skill, Config)
    if action == "ultimate" then
        attacker.sp = math.max(0, attacker.sp - (skill.spCost or attacker.maxSp or 100))
    elseif action == "charged" then
        attacker.charge = 0
        if not active(attacker, "noResource") then
            local factor = 1 - (active(attacker, "spGainDown") and active(attacker, "spGainDown").value or 0)
            if attacker.id == 20080 then factor = factor * 1.25 end
            addSp(attacker, Config.spPerCharged * factor)
        end
    else
        if not active(attacker, "noResource") then
            local factor = 1 - (active(attacker, "spGainDown") and active(attacker, "spGainDown").value or 0)
            attacker.charge = math.min(attacker.maxCharge, attacker.charge + Config.chargePerBasic * factor)
            if attacker.id == 20080 then factor = factor * 1.25 end
            addSp(attacker, Config.spPerBasic * factor)
        end
    end
end

local function customRatio(attacker, target, action, sk, combat)
    local ratio = sk.ratio or 0
    if sk.alternating then
        local step = attacker.special.capoeiraStep or 1
        ratio = sk.alternating[step]
        attacker.special.capoeiraStep = step == #sk.alternating and 1 or step + 1
    end
    if sk.consumeFreedom then
        ratio = ratio + (attacker.special.freedom or 0) * sk.consumeFreedom
        attacker.special.freedom = 0
    end
    if sk.perAliveAlly then ratio = ratio + math.max(0, #alive(combat, combat.teamOf(attacker._battle, attacker.team)) - 1) * sk.perAliveAlly end
    if sk.perAliveEnemy then ratio = ratio + #alive(combat, combat.enemyTeamOf(attacker._battle, attacker.team)) * sk.perAliveEnemy end
    if sk.targetAtk then ratio = ratio + ((target.atk or 0) / math.max(1, attacker.atk or 1)) * sk.targetAtk * 100 end
    if sk.allyAtk then
        local allies = alive(combat, combat.teamOf(attacker._battle, attacker.team))
        local strongest = lowest(allies, function(unit) return -(unit.atk or 0) end)
        ratio = ratio + ((strongest and strongest.atk or 0) / math.max(1, attacker.atk)) * sk.allyAtk * 100
    end
    if sk.defRatio then ratio = ratio + ((attacker.defPhysical or attacker.def or 0) / math.max(1, attacker.atk)) * sk.defRatio * 100 end
    -- Kamehameha: rajada feita para furar tank
    if sk.tankRatio and target.type == "tank" then ratio = sk.tankRatio end
    -- Goku SSJ: valores proprios enquanto transformado
    if sk.ssjRatio and active(attacker, "ssjForm") then ratio = sk.ssjRatio end
    -- Instinto Superior: basico mais forte logo apos esquivar
    if sk.afterDodge and attacker.special and attacker.special.dodgedRecently then
        ratio = sk.afterDodge
        attacker.special.dodgedRecently = nil
    end
    if sk.consumeDodges then
        ratio = ratio + stackValue(attacker, "dodges") * sk.consumeDodges
        clearStack(attacker, "dodges")
    end
    if sk.consumeShadows then
        ratio = ratio + stackValue(attacker, "shadows") * sk.consumeShadows
    end
    if sk.consumeFury then
        ratio = ratio + stackValue(attacker, "fury") * sk.consumeFury
        clearStack(attacker, "fury")
    end
    if sk.consumeHype then
        ratio = ratio + stackValue(attacker, "hype") * sk.consumeHype
        clearStack(attacker, "hype")
    end
    if sk.perFallen then ratio = ratio + fallenEnemies(attacker) * sk.perFallen end
    if sk.petrify then
        local hasBuff = false
        for _, state in ipairs(target._fx or {}) do
            if state.key == "buff" or state.key == "crit" or state.key == "shield" then hasBuff = true; break end
        end
        if not hasBuff then ratio = sk.petrify end
    end
    if sk.hateStrike and active(target, "hateMark") then ratio = sk.hateStrike end
    if sk.avenge and attacker.special and attacker.special.bondLost then ratio = sk.avenge end
    if sk.gokuBond and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            local base = ally.baseCharacter or ""
            if ally.hp > 0 and ally ~= attacker and (base == "Goku" or ally.id == 20029 or ally.id == 20030 or ally.id == 20027) then
                ratio = ratio * (1 + sk.gokuBond); break
            end
        end
    end
    return ratio
end

-- Dano do golpe que ACABOU de ser registrado. `event.damage` so e preenchido no
-- fim de resolveAction, entao ler event.damage aqui devolvia nil e desligava
-- silenciosamente muayScale, healDamage e o roubo de vida das marcas.
local function lastHitDamage(event)
    local hit = event.hits and event.hits[#event.hits]
    return (hit and hit.damage) or 0
end

local function applyAfterHit(combat, Effects, battle, attacker, target, action, sk, event)
    if sk.trueMaxHp and target.hp > 0 then
        local extra = math.floor(target.maxHp * sk.trueMaxHp)
        target.hp = math.max(0, target.hp - extra)
        event.damage = (event.damage or 0) + extra
        event.trueDamage = (event.trueDamage or 0) + extra
    end
    if sk.elbafBasic then
        local key = "elbaf_" .. tostring(target.team) .. "_" .. tostring(target.slot)
        attacker.special[key] = (attacker.special[key] or 0) + 1
        if attacker.special[key] % 3 == 0 and target.hp > 0 then
            local extra = math.floor(target.maxHp * .12)
            target.hp = math.max(0, target.hp - extra)
            event.damage = (event.damage or 0) + extra
            event.trueDamage = (event.trueDamage or 0) + extra
        end
    end
    if sk.freedom then attacker.special.freedom = math.min(5, (attacker.special.freedom or 0) + sk.freedom) end
    if sk.gifts then
        attacker.special.gifts = (attacker.special.gifts or 0) + sk.gifts
        while attacker.special.gifts >= 3 do
            attacker.special.gifts = attacker.special.gifts - 3
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then applyShield(Effects, ally, .12); addSp(ally, 15) end
        end
    end
    -- ---- lote 2026-08-02 ----
    if sk.contract then effect(target, "contract", true, sk.contract) end
    if sk.contractOpen then effect(attacker, "contractOpen", true, sk.contractOpen) end
    if sk.contractDrain and active(target, "contract") then
        addSp(target, -sk.contractDrain)
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.sp or 0 end)
        if ally then addSp(ally, sk.contractDrain) end
    end
    if sk.ember then
        addStack(target, "ember", sk.ember, 6)
        if stackValue(target, "ember") >= 3 and not active(target, "emberBurn") then
            effect(target, "emberBurn", true, 3)
            effect(target, "healBlock", true, 2)
            Effects.apply(target, "burn", { mag = .06, dur = 3 })
        end
    end
    if sk.spStrongest or sk.buffStrongest or sk.royalOrder then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local best
        for _, ally in ipairs(allies) do
            if ally ~= attacker and (not best or (ally.atk or 0) > (best.atk or 0)) then best = ally end
        end
        if best then
            if sk.spStrongest then addSp(best, sk.spStrongest) end
            if sk.buffStrongest then effect(best, "damageBuff", sk.buffStrongest, 2) end
            if sk.royalOrder and not attacker.special.royalUsed then
                attacker.special.royalUsed = true
                best.sp = best.maxSp or 100
                event.royalOrder = best.name
            end
        end
    end
    if sk.healBond then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            if ally.slot == (attacker.special or {}).bondSlot then heal(ally, sk.healBond) end
        end
    end
    if sk.parasite then effect(target, "parasite", true, sk.parasite) end
    if sk.parasiteShare then effect(attacker, "parasiteShare", sk.parasiteShare, 3) end
    if sk.homework then effect(target, "homework", true, sk.homework) end
    if sk.parasol then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then effect(ally, "parasol", true, 3) end
    end
    if sk.parasolAll then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            effect(ally, "parasol", true, 3)
        end
    end
    if sk.shrine then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            effect(foe, "shrine", true, sk.shrine)
        end
        event.shrine = true
    end
    if sk.hateMark then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if foe.special then foe.special.hateMark = nil end
        end
        effect(target, "hateMark", true, 99)
        attacker.special.hateSlot = target.slot
    end
    if sk.solarBurn and target.hp > 0 then
        local missing = 1 - (target.hp / target.maxHp)
        Effects.apply(target, "burn", { mag = sk.solarBurn + math.min(4, math.floor(missing * 10)) * .005, dur = 3 })
    end
    if sk.petrify or sk.petrifyAll then
        local list = sk.petrifyAll and alive(combat, combat.enemyTeamOf(battle, attacker.team)) or { target }
        for _, foe in ipairs(list) do
            local hasBuff = false
            for _, state in ipairs(foe._fx or {}) do
                if state.key == "buff" or state.key == "crit" or state.key == "shield" then hasBuff = true; break end
            end
            if hasBuff then Effects.apply(foe, "stun", { dur = 1 }) end
        end
    end
    if sk.debt then addStack(target, "debt", sk.debt, 4) end
    if sk.debtEnforce and stackValue(target, "debt") >= 4 then effect(target, "debtForced", true, 2) end
    if sk.superGift then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then
            local pct = sk.superGift * (attacker.special.giftDouble and 2 or 1)
            attacker.special.giftDouble = nil
            ally._shield = math.min(math.floor(attacker.maxHp * .12),
                (ally._shield or 0) + math.floor(attacker.maxHp * pct))
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
        end
    end
    if sk.workshop then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            if (ally._shield or 0) > 0 then ally._shield = math.floor(ally._shield * 1.30)
            else ally._shield = math.floor(attacker.maxHp * sk.workshop) end
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
        end
    end
    if sk.franky then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            ally._shield = math.max(ally._shield or 0, math.floor(attacker.maxHp * sk.franky))
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
            if sk.rebuild then effect(ally, "frankyRebuild", math.floor(attacker.maxHp * .05), sk.rebuild) end
        end
    end
    if sk.cityBoss then effect(attacker, "cityBoss", true, 2) end
    if sk.temperature then addStack(target, "temperature", sk.temperature, 4) end
    if sk.detonateTemp then
        local stacks = stackValue(target, "temperature")
        if stacks > 0 and target.hp > 0 then
            local extra = math.floor(target.maxHp * sk.detonateTemp * stacks)
            target.hp = math.max(0, target.hp - extra)
            event.damage = (event.damage or 0) + extra
            event.trueDamage = (event.trueDamage or 0) + extra
            clearStack(target, "temperature")
        end
    end
    if sk.amaterasu then
        addStack(target, "amaterasu", sk.amaterasu, 9)
        target.special.amaterasuMult = target.special.amaterasuMult or 1
    end
    if sk.shadows then addStack(attacker, "shadows", sk.shadows, 5) end
    if sk.consumeShadows and not event._shadowsSpent then
        event._shadowsSpent = true
        if sk.mahoraga and stackValue(attacker, "shadows") >= 5 and attacker.special.lastDebuffKey then
            attacker.special.mahoraga = { value = attacker.special.lastDebuffKey }
        end
        clearStack(attacker, "shadows")
    end
    if sk.vsHealed and target.special and target.special.healedThisRound and target.hp > 0 then
        local extra = math.floor(target.maxHp * sk.vsHealed)
        target.hp = math.max(0, target.hp - extra)
        event.damage = (event.damage or 0) + extra
        event.trueDamage = (event.trueDamage or 0) + extra
    end
    if sk.healBlock then effect(target, "healBlock", true, sk.healBlock) end
    if sk.pacify then effect(target, "pacified", true, sk.pacify) end
    if sk.hype then addStack(attacker, "hype", sk.hype) end
    if sk.sageEnergy then addStack(attacker, "sage", sk.sageEnergy, 3) end
    if sk.sageMode and stackValue(attacker, "sage") >= 2 then
        effect(attacker, "sageMode", true, 99)
        clearStack(attacker, "sage")
    end
    if sk.moon then addStack(attacker, "moons", sk.moon, 3) end
    if sk.stripBuffs then
        for index = #(target._fx or {}), 1, -1 do
            local key = target._fx[index].key
            if key == "buff" or key == "crit" or key == "shield" or key == "rage" then table.remove(target._fx, index) end
        end
    end
    if sk.atkSteal and target.hp > 0 then
        local stolen = math.floor((target.atk or 0) * sk.atkSteal)
        if stolen > 0 then
            target.atk = math.max(1, target.atk - stolen)
            attacker.atk = (attacker.atk or 0) + stolen
            addStack(target, "disarmed", 1)
        end
    end
    if sk.meitoSteal and stackValue(target, "disarmed") >= 3 and target.hp > 0 then
        local stolen = math.floor((target.atk or 0) * sk.meitoSteal)
        target.atk = math.max(1, target.atk - stolen)
        attacker.atk = (attacker.atk or 0) + stolen
    end
    if attacker.id == 20118 then
        -- Catalogo: acumula no mesmo alvo, zera ao trocar
        if attacker.special.catalogSlot ~= target.slot then
            attacker.special.catalogSlot = target.slot
            clearStack(attacker, "catalog")
        end
        addStack(attacker, "catalog", 1)
    end
    if sk.knockdown and target.hp > 0 then
        local previous = stackValue(target, "knockdown")
        local chance = sk.knockdown + previous * .20
        if not target.special.knockedLast and math.random() <= chance then
            Effects.apply(target, "stun", { dur = 1 })
            addStack(target, "knockdown", 1)
            target.special.knockedLast = true
            event.knockdown = true
        else
            target.special.knockedLast = nil
        end
    end
    if sk.koExecute and stackValue(target, "knockdown") >= sk.koExecute and target.hp > 0 then
        target.hp = 0
        event.executed = true
    end
    if sk.drainCharge and target.hp > 0 then
        target.charge = math.max(0, (target.charge or 0) - math.floor((target.maxCharge or 100) * sk.drainCharge))
    end
    if sk.spPerHitDrain then addSp(target, -sk.spPerHitDrain) end
    if sk.burn then
        Effects.apply(target, "burn", { mag = sk.burn.mag, dur = sk.burn.dur })
        if attacker.id == 20002 then
            target.special = target.special or {}
            target.special.burnedByAce = true
        end
    end
    if sk.poison then Effects.apply(target, "poison", { mag = sk.poison.mag, dur = sk.poison.dur }) end
    if sk.mateExecute and target.hp > 0 and target.hp / target.maxHp < sk.mateExecute then
        target.hp = 0
        event.executed = true
    end
    if sk.chargeOnKill and target.hp <= 0 then attacker.charge = attacker.maxCharge end
    if sk.reveal and active(attacker, "disguised") then
        clearStack(attacker, "disguised")
        attacker.atk = math.floor((attacker.atk or 0) * 1.40)
    end
    if sk.markGrace then effect(target, "graceMark", true, 2) end
    if sk.markWet then effect(target, "wetMark", true, 2) end
    if sk.devilContract then effect(target, "devilContract", true, 2) end
    if sk.confuse or (sk.confuseChance and math.random() <= sk.confuseChance) then
        effect(target, "confused", true, 2)
    end
    if sk.spGainDown then effect(target, "spGainDown", sk.spGainDown, 2) end
    if sk.noResource then effect(target, "noResource", true, 1) end
    if sk.classDebuff then
        if target.type == "tank" then Effects.apply(target, "debuff", { stat="def", mag=.20, dur=1 })
        elseif target.type == "atk" then Effects.apply(target, "debuff", { stat="atk", mag=.15, dur=1 })
        elseif target.type == "assassino" then Effects.apply(target, "debuff", { stat="crit", mag=.20, dur=1 })
        else addSp(target, -20) end
    end
    if sk.stealBuff then
        local stolen = 0
        for index = #(target._fx or {}), 1, -1 do
            local state = target._fx[index]
            if state.key == "buff" or state.key == "crit" then
                table.remove(target._fx, index)
                attacker._fx[#attacker._fx + 1] = state
                stolen = stolen + 1
                if stolen >= sk.stealBuff then break end
            end
        end
    end
    if sk.ultTax then target.maxSp = target.maxSp + sk.ultTax end
    if sk.drainSp then
        addSp(target, -sk.drainSp)
        if attacker.id == 20004 then addSp(attacker, math.floor(sk.drainSp * .5)) end
    end
    if sk.weaken then effect(target, "damageDown", sk.weaken, 1) end
    if sk.reflectWeaken then effect(target, "weakenIncoming", sk.reflectWeaken, 2) end
    if sk.dodgeNext then effect(attacker, "dodgeNext", sk.dodgeNext, 2) end
    if sk.counterGuard then effect(attacker, "counterGuard", sk.counterRatio or 100, 3); attacker.special.counterGuard.counterRatio = sk.counterRatio end
    if sk.teamCounter then effect(attacker, "teamCounter", true, 6) end
    if sk.meditate then effect(attacker, "meditate", sk.meditate, 2) end
    if sk.preyThreshold and target.slot == attacker.special.preySlot then
        attacker.special.preyThreshold = math.min(40, (attacker.special.preyThreshold or 8) + sk.preyThreshold)
    end
    if sk.preyExecute and target.slot == attacker.special.preySlot and target.hp / target.maxHp <= (attacker.special.preyThreshold or 8) / 100 then
        target.hp = 0; event.executed = true; heal(attacker, .25); addSp(attacker, 50)
    end
    if sk.executeReset and target.hp <= 0 then
        attacker.sp = attacker.maxSp
        attacker.charge = attacker.maxCharge
        event.extraAction = true
    end
    if sk.swapTarget and target then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        for _, other in ipairs(foes) do
            if other ~= target and ((other.slot <= 3) ~= (target.slot <= 3)) then
                target.slot, other.slot = other.slot, target.slot
                target.row = target.slot <= 3 and "front" or "back"
                other.row = other.slot <= 3 and "front" or "back"
                break
            end
        end
    end
    -- efeitos proprios que valem UMA vez por acao (applyAfterHit roda por golpe)
    if not event._selfApplied then
        event._selfApplied = true
        if sk.selfShield then
            local pct = sk.selfShield
            if sk.selfShieldLow and attacker.hp / attacker.maxHp < .50 then pct = sk.selfShieldLow end
            applyShield(Effects, attacker, pct)
        end
        if sk.selfHealOnce then heal(attacker, sk.selfHealOnce) end
        if sk.bluePressure then addBluePressure(attacker, sk.bluePressure) end
        if sk.bluePressureLow and attacker.hp / attacker.maxHp < .50 then
            addBluePressure(attacker, sk.bluePressureLow)
        end
        if sk.blueTaunt then effect(attacker, "blueTaunt", true, 2) end
        if sk.selfSp then addSp(attacker, sk.selfSp) end
        if sk.remeditate then heal(attacker, .10); effect(attacker, "meditate", sk.remeditate, 2) end
        if sk.concentrate then effect(attacker, "concentrate", 1.20, 3) end
        if sk.cleanseSelf then removeNegatives(attacker) end
        if sk.cleanseAll then
            for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do removeNegatives(ally) end
        end
        if sk.cleanseLowest then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then removeNegatives(ally, sk.cleanseLowest) end
        end
        if sk.pairBuff or sk.pairLink then
            local mate = M.pairedAlly(battle, attacker)
            if mate then
                if sk.pairBuff then
                    applyShield(Effects, mate, .12)
                    effect(mate, "damageBuff", .15, 2)
                end
                if sk.pairLink then
                    effect(mate, "pairLink", .30, 3)
                    effect(attacker, "pairLink", .30, 3)
                    effect(mate, "damageBuff", .25, 3)
                    effect(attacker, "damageBuff", .25, 3)
                end
            end
        end
        if sk.pacifyTop then
            local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
            table.sort(foes, function(a, b) return (a.sp or 0) > (b.sp or 0) end)
            for index = 1, math.min(sk.pacifyTop, #foes) do effect(foes[index], "pacified", true, 2) end
        end
        -- Shintenshin: o alvo dispara a propria ultimate contra o time dele.
        if sk.possess and target and target.hp > 0 then
            local former = target.team == "player" and battle.player or battle.enemy
            local candidates = {}
            for _, ally in ipairs(former) do
                if ally.hp > 0 and ally ~= target then candidates[#candidates + 1] = ally end
            end
            if #candidates > 0 then
                local victim = lowest(candidates, function(unit) return unit.hp / unit.maxHp end)
                local borrowed = target.kit and target.kit.ultimate
                local ratio = (borrowed and borrowed.ratio) or 220
                local hit = combat.strike(target, victim, ratio, borrowed and borrowed.magic,
                    { battle = battle, action = "ultimate", actionToken = event })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + (hit.damage or 0)
                event.possessed = target.name
                target.sp = 0
            end
            effect(attacker, "possessing", true, 2)
        end
        -- Edo Tensei: levanta o primeiro caido do campo, no proprio slot dele.
        if sk.edoTensei then
            local best
            for _, team in ipairs({ battle.enemy, battle.player }) do
                for _, unit in ipairs(team) do
                    if unit.hp <= 0 and not (unit.special or {}).edoUsed then
                        local order = (unit.special or {}).fellAt or math.huge
                        if not best or order < best.order then best = { unit = unit, order = order } end
                    end
                end
            end
            if best then
                local raised = best.unit
                raised.special = raised.special or {}
                raised.special.edoUsed = true
                raised.special.edoMaster = attacker.team
                raised.hp = math.floor(raised.maxHp * .50)
                raised.sp = 0
                raised.charge = 0
                removeNegatives(raised)
                effect(raised, "edoTensei", true, sk.edoTensei)
                event.reanimated = raised.name
            end
        end
    end
    if attacker.id == 20097 then addSp(attacker, 3) end  -- Multidao de Um So
    if sk.selfHeal then heal(attacker, sk.selfHeal) end
    local dealt = lastHitDamage(event)
    if sk.healDamage and dealt > 0 then
        local amount = math.min(math.floor(dealt * sk.healDamage), math.floor(attacker.maxHp * (sk.healCap or 1)))
        attacker.hp = math.min(attacker.maxHp, attacker.hp + amount)
    end
    -- Ritmo do Nak Muay: cada ACAO ofensiva que acerta dobra a escala (uma vez
    -- por acao, nao por golpe -- ver regra de contagem em KITS_LUFFY_COMPLETOS.md).
    if attacker.id == 20064 and sk.muayScale and dealt > 0 and not event._muayScaled then
        event._muayScaled = true
        attacker.special.muayMult = (attacker.special.muayMult or .25) * 2
    end
    if active(target, "graceMark") and dealt > 0 then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .10)) end
    if active(target, "wetMark") and dealt > 0 then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .08)); addSp(attacker, 6) end
    if sk.guardianBasic or sk.guardianWall then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local candidates = {}
        for _, ally in ipairs(allies) do if ally ~= attacker then candidates[#candidates + 1] = ally end end
        table.sort(candidates, function(a, b) return a.hp / a.maxHp < b.hp / b.maxHp end)
        if sk.guardianBasic and candidates[1] then
            attacker.special.guardianBasic = { turns = 2, slot = candidates[1].slot }
        elseif sk.guardianWall then
            local slots = {}
            if candidates[1] then slots[candidates[1].slot] = true end
            if candidates[2] then slots[candidates[2].slot] = true end
            attacker.special.guardianWall = { turns = 2, slots = slots }
        end
    end
    if sk.guardianFortress then
        attacker.special.guardianFortress = { turns = 2, damageReceived = 0 }
    end
    if attacker.id == 20132 then
        local plates = attacker.special.plates or { value = 0 }
        attacker.special.plates = plates
        local restore = sk.restorePlates or 0
        if sk.plateBasic then
            if attacker.special.lostPlate then
                restore = attacker.special.modularBasic and 2 or 1
                attacker.special.lostPlate = nil
                attacker.special.modularBasic = nil
            else
                applyShield(Effects, attacker, .05)
            end
        end
        if restore > 0 then
            local excess = math.max(0, plates.value + restore - 6)
            plates.value = math.min(6, plates.value + restore)
            if plates.value > 0 then attacker.special.modularArmed = true end
            if excess > 0 then applyShield(Effects, attacker, excess * .08) end
        end
        if sk.warMachine then attacker.special.warMachine = { turns = 2 } end
    end
end

local function teamEffects(combat, Effects, battle, attacker, sk)
    local allies = alive(combat, combat.teamOf(battle, attacker.team))
    local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
    for _, ally in ipairs(allies) do
        if sk.allHeal then heal(ally, sk.allHeal) end
        if sk.allSp then addSp(ally, sk.allSp) end
        if sk.allShield then applyShield(Effects, ally, sk.allShield) end
        if sk.allAtkBuff then effect(ally, "damageBuff", sk.allAtkBuff, 2) end
        if sk.allCrit then Effects.apply(ally, "crit", { mag = sk.allCrit, dur = 2 }) end
    end
    if sk.spLowest then
        local ally = lowest(allies, function(unit) return unit.sp or 0 end)
        if ally then addSp(ally, sk.spLowest) end
    end
    if sk.shieldLowest then
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then applyShield(Effects, ally, sk.shieldLowest) end
    end
    for _, foe in ipairs(foes) do
        if sk.enemySp then addSp(foe, sk.enemySp) end
        if sk.allEnemyWeaken then effect(foe, "damageDown", sk.allEnemyWeaken, 2) end
        if sk.aliceLock then effect(foe, "basicOnly", true, 2) end
        if sk.allConfuse then effect(foe, "confused", true, 2) end
        if sk.allDevilContract then effect(foe, "devilContract", true, 2) end
        if sk.spGainDown then effect(foe, "spGainDown", sk.spGainDown, 2) end
        if sk.noResource then effect(foe, "noResource", true, 1) end
    end
end

function M.overrideAction(unit, action)
    if active(unit, "basicOnly") and action ~= "basic" then return "basic", true end
    return action, false
end

function M.resolveAction(combat, Effects, Config, battle, attacker, action, forcedTarget)
    local custom = M.get(attacker.id)
    if not custom then return nil end
    local sk = action == "ultimate" and custom.ultimate or (action == "charged" and custom.charged or custom.basic)
    local event = { actor = attacker.name, actorTeam = attacker.team, actorSlot = attacker.slot,
        action = action, skillName = sk.name, hits = {}, custom = true }
    attacker._battle = battle
    local target = M.targetOverride(battle, attacker, action)
        or combat.pickTarget(battle, attacker, forcedTarget)
    if sk.holdIfNoDebuff or sk.holdIfNoHeal then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local canUse = sk.holdIfNoHeal and lowest(allies, function(unit) return unit.hp / unit.maxHp end).hp / lowest(allies, function(unit) return unit.hp / unit.maxHp end).maxHp < (sk.healBelow or .6)
        if sk.holdIfNoDebuff then
            canUse = false
            for _, ally in ipairs(allies) do if #(ally._fx or {}) > 0 then canUse = true; break end end
        end
        if not canUse then action = "basic"; sk = custom.basic; event.action = action; event.skillName = sk.name end
    end
    local targets = {}
    if sk.allEnemies then targets = alive(combat, combat.enemyTeamOf(battle, attacker.team))
    elseif target then targets[1] = target end
    if #targets == 0 and (sk.ratio or 0) > 0 then event.noTarget = true; return event end
    local total = 0
    local ratios = sk.hits or { sk.ratio or 0 }
    if sk.bounce then ratios = sk.bounce end
    if sk.comboChances then
        ratios = { sk.ratio }
        for _, chance in ipairs(sk.comboChances) do if math.random() <= chance then ratios[#ratios + 1] = 90 else break end end
    end
    if sk.bounce then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        targets = {}
        for i = 1, #ratios do targets[i] = foes[((i - 1) % #foes) + 1] end
    end
    -- Respingos posicionais: nenhum deles MOVE personagem, so escolhe quem sofre.
    if sk.frontAll or sk.othersSplash or sk.adjacentSplash or sk.columnSplash then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        local picked, values = {}, {}
        if sk.frontAll then
            for _, foe in ipairs(foes) do
                if (foe.slot or 1) <= 3 then picked[#picked + 1] = foe; values[#values + 1] = sk.ratio end
            end
            if #picked == 0 then
                for _, foe in ipairs(foes) do picked[#picked + 1] = foe; values[#values + 1] = sk.ratio end
            end
        elseif target then
            picked[1], values[1] = target, sk.ratio
            for _, foe in ipairs(foes) do
                if foe ~= target then
                    local extra
                    if sk.othersSplash then extra = sk.othersSplash
                    elseif sk.adjacentSplash and math.abs((foe.slot or 1) - (target.slot or 1)) == 1 then
                        extra = sk.adjacentSplash
                    elseif sk.columnSplash and (foe.slot or 0) == (target.slot or 0) + 3 then
                        extra = sk.columnSplash
                    end
                    if extra then picked[#picked + 1] = foe; values[#values + 1] = extra end
                end
            end
        end
        if #picked > 0 then targets, ratios = picked, values end
    end
    -- Hinata Patins: a sequencia de palmas dobra a cada basico (2,4,8,16,32,64).
    if sk.gentleFist then
        local step = attacker.special.gentleStep or 1
        local count = math.min(64, 2 ^ step)
        ratios = {}
        for i = 1, count do ratios[i] = sk.gentleFist / math.max(1, count / 2) end
        attacker.special.gentleStep = count >= 64 and 1 or step + 1
        targets = {}
        for i = 1, #ratios do targets[i] = target end
    end
    -- Luffy Monge: a palma depois da meditacao vale mais e quebra o transe.
    if sk.meditateBonus and active(attacker, "meditate") then
        for index = 1, #ratios do ratios[index] = sk.meditateBonus end
        attacker.special.meditate = nil
        heal(attacker, .05)
    end
    -- Retorno do Espirito: devolve parte do dano guardado durante o transe.
    if sk.spendStored then
        local stored = (attacker.special or {}).stored or 0
        if stored > 0 and attacker.atk and attacker.atk > 0 then
            ratios[1] = ratios[1] + (stored * sk.spendStored / attacker.atk) * 100
        end
        attacker.special.stored = 0
    end
    -- Kamaitachi com as tres luas abertas: o leque inteiro de uma vez.
    if sk.moonFinisher and stackValue(attacker, "moons") >= 3 then
        for index = 1, #ratios do ratios[index] = ratios[index] * 1.60 end
        clearStack(attacker, "moons")
        event.moonFinisher = true
    end
    if sk.sixtyFour then
        ratios = {}
        for i = 1, 64 do ratios[i] = sk.sixtyFour end
        targets = {}
        for i = 1, 64 do targets[i] = target end
    end
    if (sk.ratio or 0) > 0 or sk.hits or sk.bounce or sk.comboChances then
        for index, hitRatio in ipairs(ratios) do
            local hitTarget = sk.allEnemies and nil or targets[index] or targets[1]
            local hitTargets = sk.allEnemies and targets or { hitTarget }
            for _, victim in ipairs(hitTargets) do
                if victim and victim.hp > 0 then
                    local first = index == 1
                    local ratio = customRatio(attacker, victim, action, { ratio = hitRatio,
                        alternating = sk.alternating, consumeFreedom = first and sk.consumeFreedom or nil,
                        perAliveAlly = sk.perAliveAlly, perAliveEnemy = sk.perAliveEnemy,
                        targetAtk = sk.targetAtk, allyAtk = sk.allyAtk, defRatio = sk.defRatio,
                        tankRatio = first and sk.tankRatio or nil, ssjRatio = sk.ssjRatio,
                        afterDodge = first and sk.afterDodge or nil,
                        consumeDodges = first and sk.consumeDodges or nil,
                        consumeShadows = first and sk.consumeShadows or nil,
                        consumeFury = first and sk.consumeFury or nil,
                        consumeHype = first and sk.consumeHype or nil,
                        perFallen = first and sk.perFallen or nil,
                        petrify = sk.petrify, hateStrike = sk.hateStrike, avenge = sk.avenge,
                        gokuBond = sk.gokuBond }, combat)
                    local hitIgnoreDef = sk.ignoreDef
                    if sk.ssjIgnoreDef and active(attacker, "ssjForm") then hitIgnoreDef = sk.ssjIgnoreDef end
                    if sk.lowHpIgnoreDef and victim.hp / victim.maxHp < .40 then hitIgnoreDef = sk.lowHpIgnoreDef end
                    if sk.lastHitIgnoreDef and index == #ratios then hitIgnoreDef = sk.lastHitIgnoreDef end
                    if attacker.id == 20032 then hitIgnoreDef = math.max(hitIgnoreDef or 0, .25) end
                    local incoming = M.beforeIncoming(battle, attacker, victim, action)
                    local hit
                    if incoming and incoming.prevented then
                        hit = { damage = 0, prevented = true }
                        local counter = incoming.counterBy or victim
                        if counter and counter.hp > 0 then combat.strike(counter, attacker, incoming.counterRatio or 100, false, { battle = battle, action = "counter" }); addSp(counter, 10) end
                    else
                        hit = combat.strike(attacker, victim, ratio, sk.magic, { battle = battle, action = action,
                            actionToken = event,
                            ignoreDef = hitIgnoreDef,
                            bypassShield = sk.bypassShield or attacker.id == 20032,
                            forceCrit = sk.forceCrit, critMult = sk.critMult, critBonus = sk.critBonus })
                    end
                    event.hits[#event.hits + 1] = hit
                    total = total + (hit.damage or 0)
                    applyAfterHit(combat, Effects, battle, attacker, victim, action, sk, event)
                end
            end
        end
        if sk.returnHit and target and target.hp > 0 then
            local hit = combat.strike(attacker, target, sk.returnHit, sk.magic,
                { battle=battle, action=action, actionToken=event, bypassShield=true })
            event.hits[#event.hits + 1] = hit; total = total + hit.damage
        end
    else
        if sk.stun and target then Effects.apply(target, "stun", { dur = sk.stun }) end
        if sk.selfHeal then heal(attacker, sk.selfHeal) end
        if sk.healLowest then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then heal(ally, sk.healLowest) end
        end
        if sk.transferDebuff and target then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            for _, ally in ipairs(allies) do
                if #(ally._fx or {}) > 0 then
                    local state = table.remove(ally._fx, 1)
                    target._fx[#target._fx + 1] = state
                    break
                end
            end
        end
        if sk.repeatAllyUlt and target then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local candidates = {}
            for _, ally in ipairs(allies) do if ally ~= attacker then candidates[#candidates + 1] = ally end end
            if #candidates > 0 then
                local singer = candidates[math.random(#candidates)]
                local copied = singer.kit and singer.kit.ultimate
                local ratio = ((copied and (copied.ratio or combat.actionRatio("ultimate", copied))) or 220) * sk.repeatAllyUlt
                local hit = combat.strike(singer, target, ratio, copied and copied.magic, { battle=battle, action="ultimate" })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + hit.damage
                event.copiedUltimate = singer.name
            end
        end
        if sk.enemyAtkShield then
            local totalAtk = 0
            for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do totalAtk = totalAtk + foe.atk end
            attacker._shield = math.max(attacker._shield or 0, math.floor(totalAtk * sk.enemyAtkShield))
            attacker._shieldTurns = 2
        end
        applyAfterHit(combat, Effects, battle, attacker, target or attacker, action, sk, event)
    end
    event.damage = math.max(total, event.damage or 0)
    event.target = target and target.name or attacker.name
    event.targetSlot = target and target.slot or attacker.slot
    teamEffects(combat, Effects, battle, attacker, sk)
    if sk.teamInvert then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do effect(foe, "invertBuff", true, 2) end
        effect(attacker, "amplifyBuff", sk.amplifyBuff or .25, 1)
    elseif sk.invertBuff and target then
        effect(target, "invertBuff", true, 2)
    end
    if sk.stealHealing then effect(attacker, "stealHealing", sk.stealHealing, 2) end
    consume(attacker, action, sk, Config)
    if target and target.hp > 0 and event.damage > 0 then addSp(target, Config.spWhenHit) end
    event.targetDead = target and target.hp <= 0 or false
    return event
end

return M
