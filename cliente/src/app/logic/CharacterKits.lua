-- Runtime dos kits. As definicoes estaticas vivem em app.characters.KitCatalog.
local M = {}
local K = require("app.characters.KitCatalog").all()

function M.get(id) return K[tonumber(id)] end

-- Quem ignora a protecao da linha de frente na escolha de alvo.
-- Hinata Rainha do Xadrez alcanca qualquer casa; Usopp e sniper e mira o fundo.
local ANY_ROW = { [20033] = "any", [20121] = "back", [20009] = "any", [20112] = "front" }

function M.rowRule(unit) return unit and ANY_ROW[unit.id] or nil end
function M.has(id) return K[tonumber(id)] ~= nil end

local StatusCatalog = require("app.characters.CharacterStatusCatalog")
local KitUtils = require("app.characters.CharacterKitUtils")
M.statusList = StatusCatalog.statusList
local alive = KitUtils.alive
local lowest = KitUtils.lowest
local addSp = KitUtils.addSp
local function heal(unit, pct)
    return KitUtils.heal(unit, pct, M.adjustHealing)
end
local applyShield = KitUtils.applyShield
local effect = KitUtils.effect
local active = KitUtils.active
local removeNegatives = KitUtils.removeNegatives
local stackValue = KitUtils.stackValue
local addStack = KitUtils.addStack
local clearStack = KitUtils.clearStack
local fallenEnemies = KitUtils.fallenEnemies

local function queueIndirectDamage(target, source, amount, kind)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount <= 0 or source == nil then return end
    target._indirectDamageEvents = target._indirectDamageEvents or {}
    target._indirectDamageEvents[#target._indirectDamageEvents + 1] = {
        source = KitUtils.sourceRef(source),
        amount = amount,
        kind = kind or "indirect",
    }
end

local function automaticDamage(target, amount, minimumHp, source, kind)
    local before = math.max(0, target.hp or 0)
    target.hp = math.max(minimumHp or 0, before - math.max(0, math.floor(amount or 0)))
    local dealt = math.max(0, before - target.hp)
    queueIndirectDamage(target, source, dealt, kind)
    return dealt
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
    if target.id ~= 20057 or not KitUtils.isNegative(key) then return false end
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
    -- Armadura de Chakra: com o Susanoo de pe, controle nao pega.
    if target.id == 20111 and (target._shield or 0) > 0
            and (key == "stun" or key == "silence" or key == "control" or key == "confused") then
        return "__blocked", opts
    end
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
    -- Furia 2 (Nao Sente Mais): controle nenhum segura o Zoro Gutts.
    if target.id == 20127 and stackValue(target, "berserk") >= 2
            and (key == "stun" or key == "silence" or key == "control" or key == "fear") then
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
    -- Furia 2 corta a cura dele pela metade; a Furia 4 fecha de vez. Ele deixa
    -- de ser sustentavel pelo time exatamente quando fica mais perigoso.
    if target.id == 20127 then
        local raiva = stackValue(target, "berserk")
        if raiva >= 4 then return 0 end
        if raiva >= 2 then amount = math.floor(amount * .50) end
    end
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
    -- Etiqueta Reversa nos DOIS sentidos: quando um ALIADO da Nami e curado, o
    -- inimigo de mais vida devolve a gentileza. O gatilho antigo dependia de o
    -- inimigo curar, o que podia nunca acontecer.
    if battle and amount > 0 then
        local proprios = target.team == "player" and battle.player or battle.enemy
        for _, nami in ipairs(proprios) do
            if nami.id == 20085 and nami.hp > 0 and nami ~= target then
                local foes = nami.team == "player" and battle.enemy or battle.player
                local maisVida
                for _, foe in ipairs(foes) do
                    if foe.hp > 0 and (not maisVida or foe.hp > maisVida.hp) then maisVida = foe end
                end
                if maisVida then
                    maisVida.hp = math.max(0, maisVida.hp - math.floor(amount * .25))
                end
                break
            end
        end
    end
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

    -- ============================================================
    -- Codigo da Familia (Crocodile Mafioso 2). Tres partes, todas aqui porque
    -- adjustHealing e o funil unico por onde passa TODA cura do jogo.
    -- ============================================================
    if target.id == 20012 then
        -- Enquanto O Dono da Cidade estiver de pe, a cura que ele recebe rende mais.
        if active(target, "cityBoost") then amount = math.floor(amount * 1.25) end
        target.special = target.special or {}
        -- Transbordo: o que passaria da vida maxima vira escudo em vez de sumir.
        local sobra = (target.hp or 0) + amount - (target.maxHp or 0)
        if sobra > 0 then
            target._shield = (target._shield or 0) + sobra
            target._shieldTurns = math.max(target._shieldTurns or 0, 2)
        end
        -- Cobranca de juros: a cada 2x a propria vida em cura recebida, a vida
        -- maxima cresce 50%. O limiar sobe junto com a vida, entao a escada
        -- desacelera sozinha em vez de explodir.
        local acumulado = (target.special.dizimo or 0) + amount
        local limiar = (target.maxHp or 1) * 2
        while acumulado >= limiar do
            acumulado = acumulado - limiar
            local ganho = math.floor((target.maxHp or 0) * .50)
            target.maxHp = (target.maxHp or 0) + ganho
            target.hp = (target.hp or 0) + ganho
            limiar = (target.maxHp or 1) * 2
        end
        target.special.dizimo = acumulado
    elseif battle and amount > 0 then
        -- Dizimo: toda cura que um ALIADO recebe pinga 25% nele. Aplicado direto
        -- na vida e nao por adjustHealing, senao o dizimo se realimentaria.
        local proprios = target.team == "player" and battle.player or battle.enemy
        for _, croc in ipairs(proprios) do
            if croc.id == 20012 and croc.hp > 0 then
                local pingo = math.floor(amount * .25)
                if pingo > 0 then
                    croc.special = croc.special or {}
                    local sobraC = croc.hp + pingo - croc.maxHp
                    if sobraC > 0 then
                        croc._shield = (croc._shield or 0) + sobraC
                        croc._shieldTurns = math.max(croc._shieldTurns or 0, 2)
                    end
                    croc.hp = math.min(croc.maxHp, croc.hp + pingo)
                    croc.special.dizimo = (croc.special.dizimo or 0) + pingo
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
                if unit.id == 20064 then unit.special.muayMult = 1.0 end
                if unit.id == 20046 then unit.special.capoeiraStep = 1 end
                if unit.id == 20049 then unit.special.freedom = 0 end
                if unit.id == 20065 then unit.special.gifts = 0 end
                if unit.id == 20126 then unit.special.preyThreshold = 20 end
                if unit.id == 20132 then
                    unit.special.plates = { value = 6 }
                    unit.special.modularArmed = true
                end
                if unit.id == 20032 then unit.special.gentleStep = 1 end
                if unit.id == 20111 then unit.special.susanooAbsorbed = 0 end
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
    -- Zoro Gutts: a passiva antiga tomava emprestado 25% da DEF dos aliados da
    -- frente e convertia parte em ATK. Como o numero vinha de fora, multiplicar
    -- os atributos dele nao mudava quase nada (inclinacao de dano 0,47 contra
    -- 0,85 do elenco). Agora a escada e propria: dano sofrido vira ATK.
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20107 then
                unit.special.royalBaseAtk = unit.atk or 0
                unit.special.royalHp = unit.hp
            end
            if unit.id == 20127 then
                unit.special.gutsBaseAtk = unit.atk or 0
                unit.special.gutsLastHp = unit.hp
                unit.special.gutsLoss = 0
                unit.special.gutsAbsorbed = 0
                unit.special.gutsShield = 0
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
    if unit.id == 20131 then unit.special.infinityUsed = 0 end
    if unit.id == 20037 then unit.special.lightUsed = nil end
    if unit.id == 20036 then unit.special.visionUsed = nil end

    -- Santuario Malevolente: o dominio corta sozinho, toda rodada, sem acao.
    -- 20% da vida maxima, direto -- nao passa pela formula de defesa nem por
    -- escudo, que e o ponto do dominio "sem barreira".
    local shrine = active(unit, "shrine")
    if shrine then
        automaticDamage(unit, unit.maxHp * .20, 1, shrine.source, "shrine")
    end
    -- Licao de Casa: quem age sem ter estudado, paga na hora de responder.
    local homework = active(unit, "homework")
    if homework then
        automaticDamage(unit, unit.maxHp * .04, 1, homework.source, "homework")
    end

    -- Gojo Onsen: Temperatura queima e o dono se cura de parte
    local temp = stackValue(unit, "temperature")
    if temp > 0 then
        local burn = math.floor(unit.maxHp * .010 * temp)
        local temperature = active(unit, "temperature")
        automaticDamage(unit, burn, 1, temperature and temperature.source, "temperature")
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
        local amaterasu = active(unit, "amaterasu")
        automaticDamage(unit, unit.maxHp * .04 * flames * mult, 1,
            amaterasu and amaterasu.source, "amaterasu")
        unit.special.amaterasuMult = math.min(16, mult * 2)
    end
    if unit.id == 20035 then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .06))  -- doenca terminal
    end
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10))
    end
    -- Comeco da Jornada: tres acoes acendem o Gear Second por 2 rodadas. Dentro
    -- dele cada acao sai dobrada e cobra 5% da vida (o custo esta no calculo dos
    -- golpes, junto com os cortes extras do Zoro Pre-Timeskip).
    if unit.id == 20043 and unit.hp > 0 then
        unit.special.gearCount = (unit.special.gearCount or 0) + 1
        if unit.special.gearCount >= 3 and not active(unit, "gear2") then
            unit.special.gearCount = 0
            effect(unit, "gear2", true, 4)
        end
    end
    -- Bastao Climatico: o clima gira por rodada e da identidade a um kit que
    -- se descrevia como "propositalmente simples" e morria em 53% das batalhas
    -- antes da rodada 3.
    if unit.id == 29 and unit.hp > 0 and unit._battle then
        local rodada = unit._battle.round or 1
        if unit.special.climaRodada ~= rodada then
            unit.special.climaRodada = rodada
            local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
            local clima = ((rodada - 1) % 3) + 1
            for _, a in ipairs(aliados) do
                if a.hp > 0 then
                    if clima == 1 then
                        a.hp = math.min(a.maxHp, a.hp + math.floor(a.maxHp * .04))
                    elseif clima == 2 then
                        effect(a, "dodgeNext", .35, 1)
                    else
                        effect(a, "crit", .15, 1)
                    end
                end
            end
        end
    end
    -- Bateria da Tripulacao: cada aliado que AGE enquanto o desfile esta ativo
    -- soma 5% ao proprio buff. E a primeira mecanica do jogo em que a escolha de
    -- companheiros muda o resultado -- ate aqui o combate era estritamente
    -- aditivo e nenhuma dupla rendia mais junta.
    if unit.hp > 0 and unit._battle then
        local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
        local temDesfile = false
        for _, a in ipairs(aliados) do
            if a.id == 20047 and a.hp > 0 then temDesfile = true; break end
        end
        if temDesfile then
            for _, a in ipairs(aliados) do
                local buff = active(a, "damageBuff")
                if buff then buff.value = math.min(1.0, (buff.value or 0) + .05) end
            end
        end
    end
    -- Kage Bunshin: cada acao soma 1 Clone, ate 3. O clone e um numero, nao uma
    -- unidade em campo -- ao receber um golpe, um clone e gasto e o golpe some.
    -- a vida inflada do Acordo volta quando o efeito cai
    if unit.id == 20012 and unit.special and unit.special.cityHpBonus
            and not active(unit, "cityBoost") then
        local ganho = unit.special.cityHpBonus
        unit.special.cityHpBonus = nil
        unit.maxHp = math.max(1, (unit.maxHp or 1) - ganho)
        unit.hp = math.max(1, math.min(unit.hp or 1, unit.maxHp))
    end
    if unit.id == 20095 and unit.hp > 0 then
        local atual = stackValue(unit, "clones")
        if atual < 3 then addStack(unit, "clones", 1) end
    end
    if unit.id == 20029 then
        if active(unit, "ssjForm") then
            -- Custo escalonado: 8%, 16%, 32%, 64%. Os primeiros turnos sao
            -- baratos e a janela existe de verdade; o fim e insustentavel.
            local rodadas = (unit.special.ssjRounds or 0) + 1
            unit.special.ssjRounds = rodadas
            local custo = .08 * (2 ^ (rodadas - 1))
            unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * custo))
            if rodadas >= 4 then
                -- Exaustao: volta a forma base, perde a acao seguinte e recupera
                -- apenas parte da vida.
                unit.special.ssjForm = nil
                unit.special.ssjRounds = 0
                unit.critRate = unit.special.ssjBaseCrit or .05
                -- duracao 2: o proprio tickUnit decrementa logo abaixo, entao 1 se
                -- cancelaria no mesmo instante. beforeAction limpa o restante.
                effect(unit, "exhausted", true, 2)
                unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .25))
            end
        elseif not active(unit, "exhausted")
                and ((unit.sp or 0) >= math.floor((unit.maxSp or 100) * .60)
                     or unit.hp / unit.maxHp < .70) then
            effect(unit, "ssjForm", true, 99)
            unit.special.ssjRounds = 0
            unit.special.ssjBaseCrit = unit.special.ssjBaseCrit or unit.critRate
            unit.atk = math.floor((unit.special.ssjBaseAtk or unit.atk) * 1)
            unit.critRate = 1.0  -- transformado, todo golpe crita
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

local ElementMark = require("app.logic.CharacterData").ELEMENT_MARK
local ElementReact = require("app.logic.CharacterData").ELEMENT_REACTIONS

-- Reacao elemental: multiplica o ratio quando o elemento do golpe encontra a
-- marca certa no alvo. Fica no ratio e nao no multiplicador de dano porque
-- assim aparece no numero da skill e o jogador consegue ler o efeito.
local function reacaoElemental(sk, target)
    if not sk or not sk.element or not target then return 1 end
    local tabela = ElementReact[sk.element]
    if not tabela then return 1 end
    for marca, mult in pairs(tabela) do
        if active(target, marca) then return mult end
    end
    return 1
end

local DamageRules = require("app.characters.CharacterDamageRules")
M.outgoingMultiplier = DamageRules.outgoingMultiplier
M.incomingMultiplier = DamageRules.incomingMultiplier
M.splitIncomingDamage = DamageRules.splitIncomingDamage
M.blocksCrit = DamageRules.blocksCrit
M.isReanimated = DamageRules.isReanimated

function M.beforeAction(battle, unit, action, combat)
    local contract = active(unit, "devilContract")
    if contract and (action == "charged" or action == "ultimate") then
        local pct = action == "ultimate" and .15 or .08
        unit.hp = math.max(0, unit.hp - math.floor(unit.maxHp * pct))
        if unit.hp <= 0 then return false, "contract" end
    end
    -- Ino esta com a mente fora do corpo: perde a proxima acao.
    if active(unit, "possessing") then return false, "possessing" end
    -- O embrulho do Luffy Natal estoura na cara de quem ia agir.
    if active(unit, "giftTrap") then
        unit.special.giftTrap = nil
        unit.hp = math.max(0, unit.hp - math.floor(unit.maxHp * .12))
        if unit.hp <= 0 then return false, "presente" end
    end
    -- Zoro Gutts: guarda quem ja estava caido ANTES da acao dele, para o
    -- contador de Furia creditar so os abates desta acao.
    if unit.id == 20127 then
        local mortos = {}
        local foes = unit._battle and (unit.team == "player" and unit._battle.enemy or unit._battle.player)
        for _, foe in ipairs(foes or {}) do if foe.hp <= 0 then mortos[foe.slot] = true end end
        unit.special.gutsDeadBefore = mortos
    end
    -- Goku exausto: gasta um turno se recuperando depois da transformacao.
    -- tickUnit nao roda quando a acao e bloqueada, entao a exaustao se consome
    -- aqui mesmo -- do contrario ela nunca expiraria e ele travava de vez.
    if active(unit, "exhausted") then
        unit.special.exhausted = nil
        return false, "exausto"
    end
    -- Velocidade da Luz: Kizaru dispara antes da ultimate inimiga sair.
    if action == "ultimate" and combat then
        local foes = unit.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.id == 20037 and foe.hp > 0 and not (foe.special or {}).lightUsed then
                foe.special = foe.special or {}
                foe.special.lightUsed = true
                combat.strike(foe, unit, 150, false, { battle = battle, action = "interrupt" })
                if unit.hp <= 0 then
                    -- A passiva interrompe a ultimate, mas nao pode produzir uma
                    -- morte sem acao nem feedback para o jogador.
                    unit.hp = 1
                    return false, "interrompido"
                end
                break
            end
        end
    end
    return true
end

function M.targetOverride(battle, attacker, action)
    -- Jiu Jitsu: o dano dele e "proprio + parte do ATK do alvo". O kit inteiro
    -- foi desenhado para o alvo forte e ate agora batia em quem calhasse.
    if attacker.id == 20054 then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        local melhor
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and (not melhor or (foe.atk or 0) > (melhor.atk or 0)) then melhor = foe end
        end
        if melhor then return melhor end
    end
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

function M.afterAction(battle, event)
    afterActionNewKits(battle)
    -- Vegeta SSJ Blue: converte vida perdida acumulada em DEF/ATK permanentes
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            -- Comando Revolucionario: rodada fechada sem tomar dano vira ATK.
            -- "nao ser atingido" e medido por vida que nao caiu, que e o sinal
            -- que existe aqui sem instrumentar o caminho de dano.
            if unit.id == 20107 and unit.special and unit.hp > 0 then
                local rodada = battle.round or 1
                if unit.special.royalRound ~= rodada then
                    if unit.special.royalRound and unit.hp >= (unit.special.royalHp or unit.hp) then
                        unit.atk = (unit.atk or 0) + math.floor((unit.special.royalBaseAtk or 0) * .20)
                    end
                    unit.special.royalRound = rodada
                    unit.special.royalHp = unit.hp
                end
            end
            if unit.id == 20127 and unit.special then
                -- Armadura Cobra o Preco: 10% da vida maxima perdida (acumulada,
                -- nao atual) vira +15% do ATK base. Sem teto: ele ja e o kit que
                -- menos morre cedo no elenco, entao apanhar e o recurso dele.
                local last = unit.special.gutsLastHp or unit.hp
                if unit.hp < last then
                    unit.special.gutsLoss = (unit.special.gutsLoss or 0) + (last - unit.hp)
                end
                unit.special.gutsLastHp = unit.hp
                local passo = math.max(1, math.floor(unit.maxHp * .10))
                while (unit.special.gutsLoss or 0) >= passo do
                    unit.special.gutsLoss = unit.special.gutsLoss - passo
                    -- Furia 3 dobra a taxa: 10% da vida perdida vale +30%.
                    local taxa = stackValue(unit, "berserk") >= 3 and .30 or .15
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.gutsBaseAtk or 0) * taxa)
                end
                -- Furia do Berserker: o escudo devolve o que absorveu quando quebra
                local antes = unit.special.gutsShield or 0
                local agora = unit._shield or 0
                if agora < antes then
                    unit.special.gutsAbsorbed = (unit.special.gutsAbsorbed or 0) + (antes - agora)
                end
                unit.special.gutsShield = agora
                if agora <= 0 and (unit.special.gutsAbsorbed or 0) > 0 then
                    local guardado = unit.special.gutsAbsorbed
                    unit.special.gutsAbsorbed = 0
                    local foes = unit.team == "player" and battle.enemy or battle.player
                    local frente = {}
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and (foe.row or "front") == "front" then frente[#frente + 1] = foe end
                    end
                    if #frente == 0 then for _, foe in ipairs(foes) do if foe.hp > 0 then frente[#frente + 1] = foe end end end
                    local fatia = math.floor(guardado / math.max(1, #frente))
                    for _, foe in ipairs(frente) do foe.hp = math.max(0, foe.hp - fatia) end
                end
            end
            if unit.id == 20123 and unit.special then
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
    local skAtual = attacker.kit and attacker.kit[action]
    -- Wado, o primeiro passo do Ciclo das Tres Espadas, nao erra.
    local wado = attacker.id == 56 and (attacker.special or {}).zoroStep == 1
    local unstoppable = (attacker.id == 20131 and action == "ultimate") or attacker.id == 20077
        or (skAtual and (skAtual.flawless or skAtual.unstoppable)) == true or wado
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
    -- Naruto gasta um Clone para anular o golpe.
    if not unstoppable and target.id == 20095 and stackValue(target, "clones") > 0 then
        addStack(target, "clones", -1)
        return { prevented = true, reason = "clone" }
    end
    -- Sasuke The Last some do lugar ate a propria proxima acao.
    if not unstoppable and target.id == 20115 and active(target, "phased") then
        target.special.phased = nil
        return { prevented = true, reason = "passo dimensional" }
    end
    -- Brook Sans esquiva o PRIMEIRO ataque de cada inimigo, uma vez por inimigo.
    if not unstoppable and target.id == 20006 and attacker then
        target.special = target.special or {}
        target.special.sansSeen = target.special.sansSeen or {}
        local key = tostring(attacker.team) .. "_" .. tostring(attacker.slot)
        -- as duas esquivas recarregam a cada 3 rodadas: antes acabavam nos
        -- primeiros golpes da batalha e a passiva nunca mais existia.
        local rodada = (target._battle and target._battle.round) or 1
        local ciclo = math.floor((rodada - 1) / 3)
        if target.special.sansCycle ~= ciclo then
            target.special.sansCycle = ciclo
            target.special.sansSeen = {}
            target.special.sansCount = 0
        end
        local used = target.special.sansCount or 0
        if not target.special.sansSeen[key] and used < 2 then
            target.special.sansSeen[key] = true
            target.special.sansCount = used + 1
            addSp(target, 12)
            return { prevented = true, reason = "sans" }
        end
    end
    -- Infinito: o primeiro ataque de cada rodada simplesmente nao chega
    if not unstoppable and target.id == 20131 and ((target.special or {}).infinityUsed or 0) < 2 then
        target.special = target.special or {}
        target.special.infinityUsed = (target.special.infinityUsed or 0) + 1
        if math.random() < .70 then
            addSp(target, 10)
            return { prevented = true, reason = "infinity" }
        end
    end
    -- Presciencia do Katakuri: ele enxerga o golpe antes. O primeiro ataque de
    -- cada rodada simplesmente nao acerta -- sem rolagem.
    if not unstoppable and target.id == 20036 and not (target.special or {}).visionUsed then
        target.special = target.special or {}
        target.special.visionUsed = true
        target.special.dodgedRecently = true
        addStack(target, "visions", 1)
        target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .05))
        return { prevented = true, reason = "presciencia" }
    end
    -- Instinto Superior: esquiva que cresce a cada esquiva
    if not unstoppable and target.id == 20030 and attacker.id ~= 20099 then
        local chance = .50 + stackValue(target, "dodges") * .01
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
        -- o contra-ataque vinha de um id hardcoded; agora sai da propria flag do
        -- kit, entao qualquer personagem com counterOnDodge responde ao esquivar.
        local resposta = active(target, "dodgeNext")
        return { prevented = true, reason = "dodge", counterBy = target,
            counterRatio = (resposta and resposta.counterRatio)
                or (target.id == 20030 and 100 or nil) }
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
    -- Ciclo das Tres Espadas: Wado nao erra, Kitetsu crita mais, Enma fura
    -- defesa. A flag existia no kit e nada a lia -- o basico dele era um golpe
    -- comum de 100%, sem ciclo nenhum.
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
    -- Sasuke Cavaleiro bate mais forte com a armadura de pe
    if sk.susanooRatio and (attacker._shield or 0) > 0 then ratio = sk.susanooRatio end
    -- Katakuri converte Visoes em dano
    if sk.consumeVisions then
        ratio = ratio + stackValue(attacker, "visions") * sk.consumeVisions
        clearStack(attacker, "visions")
    end
    -- Kizaru: o laser tripla contra quem esta atras de escudo
    if sk.vsShield and (target._shield or 0) > 0 then ratio = ratio * sk.vsShield end
    -- Luffy Futebol: soma o ATK de TODOS os aliados vivos, nao so o maior
    if sk.allyAtkSum and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        local soma = 0
        for _, ally in ipairs(allies) do
            if ally.hp > 0 and ally ~= attacker then soma = soma + (ally.atk or 0) end
        end
        ratio = ratio + (soma / math.max(1, attacker.atk or 1)) * sk.allyAtkSum * 100
    end
    -- Sasuke Praia: seco leva menos
    if sk.dryRatio and not active(target, "soaked") then ratio = sk.dryRatio end
    -- Luffy Molhado: despeja o que absorveu
    if sk.spendSoaked then
        local guardado = (attacker.special or {}).soakedDamage or 0
        if guardado > 0 then
            ratio = ratio + (guardado * sk.spendSoaked / math.max(1, attacker.atk or 1)) * 100
        end
        attacker.special.soakedDamage = 0
    end
    if sk.petrify then
        local hasBuff = false
        for _, state in ipairs(target._fx or {}) do
            if state.key == "buff" or state.key == "crit" or state.key == "shield" then hasBuff = true; break end
        end
        if not hasBuff then ratio = sk.petrify end
    end
    -- Furia Berserker 1 (Sangue na Lamina): o basico dele era o mais fraco do
    -- elenco (70%). Com uma carga ele passa a bater como um basico normal.
    if attacker.id == 20127 and action == "basic" and stackValue(attacker, "berserk") >= 1 then
        ratio = math.max(ratio, 100)
    end
    ratio = ratio * reacaoElemental(sk, target)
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

-- A queimadura das Brasas vale 3% da vida maxima POR BRASA e precisa ser
-- reaplicada sempre que a contagem muda -- inclusive na cadeia da ultimate, que
-- antes so empilhava Brasa e deixava a queimadura no valor antigo. Era por isso
-- que ele acumulava 7 Brasas e continuava queimando como se tivesse 3.
-- E dano verdadeiro: Effects.tick desconta direto da vida, sem passar pela
-- formula de defesa.
local function atualizaQueimadura(Effects, target, attacker)
    local brasas = stackValue(target, "ember")
    if brasas <= 0 then return end
    -- Queima desde a PRIMEIRA Brasa, todo inicio de turno: 5% da vida maxima por
    -- Brasa acesa. Nao ha patamar minimo -- o portao de 3 era do kit antigo.
    effect(target, "emberBurn", true, 3)
    Effects.apply(target, "burn", {
        mag = .05 * brasas,
        dur = 3,
        source = KitUtils.sourceRef(attacker),
        sourceAtk = attacker and attacker.atk or nil,
    })
    -- o bloqueio de cura continua exigindo 3, que e o unico limiar que sobrou
    if brasas >= 3 then effect(target, "healBlock", true, 2) end
end

local function applyAfterHit(combat, Effects, battle, attacker, target, action, sk, event)
    -- Furia do Berserker: 1 carga por inimigo abatido nesta acao, ate 5.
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
    if sk.trueMaxHp and target.hp > 0 then
        local extra = math.floor(target.maxHp * sk.trueMaxHp)
        target.hp = math.max(0, target.hp - extra)
        event.damage = (event.damage or 0) + extra
        event.trueDamage = (event.trueDamage or 0) + extra
    end
    if sk.elbafBasic then
        local key = "elbaf_" .. tostring(target.team) .. "_" .. tostring(target.slot)
        attacker.special[key] = (attacker.special[key] or 0) + 1
        if attacker.special[key] % 2 == 0 and target.hp > 0 then
            local extra = math.floor(target.maxHp * .12)
            target.hp = math.max(0, target.hp - extra)
            event.damage = (event.damage or 0) + extra
            event.trueDamage = (event.trueDamage or 0) + extra
        end
    end
    if sk.freedom then attacker.special.freedom = math.min(5, (attacker.special.freedom or 0) + sk.freedom) end
    -- Passo Dimensional: o basico dele "teleporta ate o alvo" e isso nunca
    -- significou nada. Agora ele some ate a propria proxima acao.
    if attacker.id == 20115 and action == "basic" then effect(attacker, "phased", true, 9) end
    if sk.gifts then
        attacker.special.gifts = (attacker.special.gifts or 0) + sk.gifts
        while attacker.special.gifts >= 3 do
            attacker.special.gifts = attacker.special.gifts - 3
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then applyShield(Effects, ally, .12); addSp(ally, 15) end
            -- Lista do bom e do mau: o mesmo lote de presentes deixa um embrulho
            -- no inimigo mais perigoso, que estoura quando ele for agir.
            local alvo
            for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
                if not alvo or (foe.atk or 0) > (alvo.atk or 0) then alvo = foe end
            end
            if alvo then effect(alvo, "giftTrap", true, 9) end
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
    -- Susanoo: dobra o escudo. O custo de 6% da vida maxima sai do PROPRIO
    -- ESCUDO quando ha escudo de pe, e so cai na vida quando nao ha. Antes o
    -- custo era sempre na vida, e como a punicao por ficar sem escudo e sofrer
    -- mais dano, dobrar virava espiral de morte: 33,5% das batalhas ele morria
    -- antes da rodada 3.
    if sk.susanooGrow and not event._susanoo then
        event._susanoo = true
        local atual = attacker._shield or 0
        local custo = math.floor(attacker.maxHp * .06)
        local primeiro = atual <= 0
        local novo = atual > 0 and atual * 2 or math.floor(attacker.maxHp * .35)
        if primeiro then
            -- erguer do zero custa vida, mas devolve folego: sem isso ele nunca
            -- sobrevive ao proprio ciclo de reerguer o Susanoo.
            attacker.hp = math.max(1, attacker.hp - custo)
            attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(attacker.maxHp * .15))
        else
            novo = math.max(0, novo - custo)
        end
        attacker._shield = novo
        attacker._shieldTurns = 999
        effect(attacker, "susanoo", true, 999)
    end
    -- A marca do elemento entra junto com o golpe.
    if sk.element and target and target.hp > 0 then
        local marca = ElementMark[sk.element]
        if marca then effect(target, marca, true, 3) end
    end
    if sk.soak then effect(target, "soaked", true, sk.soak) end
    if sk.soakAll then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            effect(foe, "soaked", true, sk.soakAll)
        end
    end
    if sk.emberChain then
        local ultimo = event.hits and event.hits[#event.hits]
        addStack(target, "ember", (ultimo and ultimo.crit) and 2 or 1)
        atualizaQueimadura(Effects, target)
    end
    if sk.rerival and target.hp <= 0 and attacker.special then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        local novo
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and (not novo or (foe.atk or 0) > (novo.atk or 0)) then novo = foe end
        end
        attacker.special.rivalSlot = novo and novo.slot or nil
    end
    -- Furia Super Saiyajin: "se ainda nao transformou, transforma na hora e
    -- ataca de novo". A transformacao acontecia por outro caminho (o tick), mas
    -- o golpe extra prometido no texto nunca existiu.
    if sk.ssjTrigger and attacker.id == 20029 and target and target.hp > 0 then
        if not active(attacker, "ssjForm") and not active(attacker, "exhausted") then
            effect(attacker, "ssjForm", true, 99)
            attacker.special.ssjRounds = 0
            attacker.special.ssjBaseCrit = attacker.special.ssjBaseCrit or attacker.critRate
            attacker.critRate = 1.0
            local extra = combat.strike(attacker, target, sk.ratio or 335, sk.magic,
                { battle = battle, action = action, actionToken = event })
            event.hits[#event.hits + 1] = extra
            event.damage = (event.damage or 0) + (extra.damage or 0)
            event.ssjBurst = true
        end
    end
    if sk.temperatureAll then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            addStack(foe, "temperature", sk.temperatureAll, nil, attacker)
        end
    end
    if sk.ember then
        -- critico acende o dobro de Brasas
        local ultimo = event.hits and event.hits[#event.hits]
        addStack(target, "ember", sk.ember * ((ultimo and ultimo.crit) and 2 or 1))
        atualizaQueimadura(Effects, target, attacker)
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
            if sk.royalOrder then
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
    if sk.homework then effect(target, "homework", true, sk.homework, attacker) end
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
            effect(foe, "shrine", true, sk.shrine, attacker)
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
        Effects.apply(target, "burn", {
            mag = sk.solarBurn + math.min(4, math.floor(missing * 10)) * .005,
            dur = 3,
            source = KitUtils.sourceRef(attacker),
            sourceAtk = attacker.atk,
        })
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
    -- Acordo Irrecusavel: infla a propria vida maxima por um turno. O ganho fica
    -- guardado para ser desfeito quando o efeito cair -- sem isso a vida
    -- inflaria de novo a cada carregado e nunca voltaria.
    if sk.cityBoost and attacker.id == 20012 then
        if not active(attacker, "cityBoost") then
            local ganho = math.floor((attacker.maxHp or 0) * .10)
            attacker.special.cityHpBonus = ganho
            attacker.maxHp = (attacker.maxHp or 0) + ganho
            attacker.hp = (attacker.hp or 0) + ganho
        end
        effect(attacker, "cityBoost", true, 2)
    end
    if sk.debt then addStack(target, "debt", sk.debt, 4) end
    if sk.debtEnforce and stackValue(target, "debt") >= 2 then effect(target, "debtForced", true, 2) end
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
    if sk.temperature then addStack(target, "temperature", sk.temperature, 4, attacker) end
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
        addStack(target, "amaterasu", sk.amaterasu, 9, attacker)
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
        Effects.apply(target, "burn", {
            mag = sk.burn.mag,
            dur = sk.burn.dur,
            source = KitUtils.sourceRef(attacker),
            sourceAtk = attacker.atk,
        })
        if attacker.id == 20002 then
            target.special = target.special or {}
            target.special.burnedByAce = true
        end
    end
    if sk.poison then
        Effects.apply(target, "poison", {
            mag = sk.poison.mag,
            dur = sk.poison.dur,
            source = KitUtils.sourceRef(attacker),
            sourceAtk = attacker.atk,
        })
    end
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
        -- Banquete: o saque acumula em vez de virar efeito solto. E se o alvo
        -- nao tinha bonus nenhum, ele leva SP -- o kit deixa de sair vazio.
        if stolen > 0 then
            addStack(attacker, "loot", stolen)
        else
            addSp(target, -10)
            addSp(attacker, 10)
        end
    end
    if sk.ultTax then target.maxSp = target.maxSp + sk.ultTax end
    if sk.drainSp then
        addSp(target, -sk.drainSp)
        if attacker.id == 20004 then addSp(attacker, math.floor(sk.drainSp * .5)) end
    end
    if sk.weaken then effect(target, "damageDown", sk.weaken, 1) end
    if sk.reflectWeaken then effect(target, "weakenIncoming", sk.reflectWeaken, 2) end
    if sk.counterOnDodge and sk.dodgeNext then
        effect(attacker, "dodgeNext", sk.dodgeNext, 3)
        attacker.special.dodgeNext.counterRatio = sk.counterOnDodge
    end
    if sk.dodgeNext then effect(attacker, "dodgeNext", sk.dodgeNext, 2) end
    -- Interposicao: escolhe o aliado mais ferido e intercepta o proximo golpe
    -- dele. A flag existia no kit desde sempre e nenhuma linha a lia: o
    -- carregado do Zoro Gutts era um passe de turno, sem dano e sem efeito.
    if sk.guardAlly then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ferido
        for _, ally in ipairs(allies) do
            if ally ~= attacker and (not ferido or ally.hp / ally.maxHp < ferido.hp / ferido.maxHp) then
                ferido = ally
            end
        end
        if ferido then
            effect(attacker, "guardingAlly", ferido.slot, 3)
            attacker.special.guardingAlly.slot = ferido.slot
        end
    end
    if sk.counterGuard then
        effect(attacker, "counterGuard", sk.counterRatio or 100, 3)
        attacker.special.counterGuard.counterRatio = sk.counterRatio
        attacker.special.counterGuard.reduction = sk.counterReduction
    end
    if sk.teamCounter then effect(attacker, "teamCounter", true, 6) end
    if sk.meditate then effect(attacker, "meditate", sk.meditate, 2) end
    if sk.preyThreshold and target.slot == attacker.special.preySlot then
        attacker.special.preyThreshold = math.min(40, (attacker.special.preyThreshold or 8) + sk.preyThreshold)
    end
    if sk.preyExecute and target.slot == attacker.special.preySlot and target.hp / target.maxHp <= (attacker.special.preyThreshold or 8) / 100 then
        target.hp = 0; event.executed = true; heal(attacker, .25); addSp(attacker, 50)
        -- "escolhe nova presa" estava so no texto do kit: a presa nunca era
        -- trocada, entao depois da primeira execucao o preySlot apontava para um
        -- morto e todo o kit condicional dele parava de funcionar pelo resto da
        -- batalha. O limiar acumulado nao zera de proposito.
        local vivos = {}
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if foe ~= target then vivos[#vivos + 1] = foe end
        end
        if #vivos > 0 then
            attacker.special.preySlot = vivos[math.random(#vivos)].slot
        end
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
        if sk.selfHealLow and attacker.hp / attacker.maxHp < .50 then heal(attacker, sk.selfHealLow) end
        if sk.bluePressure then addBluePressure(attacker, sk.bluePressure) end
        if sk.bluePressureLow and attacker.hp / attacker.maxHp < .50 then
            addBluePressure(attacker, sk.bluePressureLow)
        end
        if sk.blueTaunt then effect(attacker, "blueTaunt", true, 2) end
        -- Shambles: Law assume os atributos de quem esta batendo mais forte em
        -- campo, dos dois times. E a resposta natural a quem escala sozinho.
        if sk.swapStats and battle then
            local melhor
            for _, lado in ipairs({ battle.player, battle.enemy }) do
                for _, unit in ipairs(lado) do
                    if unit.hp > 0 and unit ~= attacker
                            and (not melhor or (unit.atk or 0) > (melhor.atk or 0)) then
                        melhor = unit
                    end
                end
            end
            if melhor then
                attacker.atk, melhor.atk = melhor.atk, attacker.atk
                attacker.defPhysical, melhor.defPhysical = melhor.defPhysical, attacker.defPhysical
                attacker.defMagical, melhor.defMagical = melhor.defMagical, attacker.defMagical
                attacker.def, melhor.def = attacker.defPhysical, melhor.defPhysical
                event.swapped = melhor.name
                -- Corpo emprestado: os atributos sao dele, o corpo nao.
                effect(attacker, "borrowedBody", true, 99)
            end
        end
        if sk.selfSp then addSp(attacker, sk.selfSp) end
        if sk.remeditate then heal(attacker, .10); effect(attacker, "meditate", sk.remeditate, 2) end
        if sk.concentrate then effect(attacker, "concentrate", 1.20, 3) end
        if sk.cleanseSelf then removeNegatives(attacker) end
        -- Cura de emergencia: percentual da vida QUE FALTA, nao da maxima.
        if sk.healMissingLowest then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then
                local faltando = math.max(0, (ally.maxHp or 0) - (ally.hp or 0))
                local cura = math.floor(faltando * sk.healMissingLowest)
                if M.adjustHealing then cura = M.adjustHealing(ally, cura) end
                ally.hp = math.min(ally.maxHp, ally.hp + cura)
                event.healed = cura
            end
        end
        if sk.healMissingAll then
            for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
                local faltando = math.max(0, (ally.maxHp or 0) - (ally.hp or 0))
                local cura = math.floor(faltando * sk.healMissingAll)
                if M.adjustHealing then cura = M.adjustHealing(ally, cura) end
                ally.hp = math.min(ally.maxHp, ally.hp + cura)
            end
        end
        if sk.deathWard then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then effect(ally, "deathWard", true, sk.deathWard) end
        end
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
                -- O golpe emprestado ganha um bonus igual ao ATK da Ino. strike
                -- calcula sobre o ATK de quem desfere, entao o bonus vira ratio
                -- relativo ao possuido: com ATK alto ela faz a ultimate dele
                -- bater MAIS FORTE do que ele mesmo bateria.
                ratio = ratio + math.floor((attacker.atk or 0) / math.max(1, target.atk or 1) * 200)
                local hit = combat.strike(target, victim, ratio, borrowed and borrowed.magic,
                    { battle = battle, action = "ultimate", actionToken = event })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + (hit.damage or 0)
                event.possessed = target.name
                target.sp = 0
            end
            -- a Ino nao perde mais a acao: esse era o preco do dano dobrado,
            -- que ja saiu do kit. sobrou so punicao sem contrapartida.
            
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
    -- Goku SSJ se sustenta com o proprio dano enquanto esta transformado.
    if attacker.id == 20029 and active(attacker, "ssjForm") and dealt > 0 then
        attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .05))
    end
    if sk.healDamage and dealt > 0 then
        local amount = math.min(math.floor(dealt * sk.healDamage), math.floor(attacker.maxHp * (sk.healCap or 1)))
        attacker.hp = math.min(attacker.maxHp, attacker.hp + amount)
    end
    -- Ritmo do Nak Muay. `muayScale` dobra a cada GOLPE (carregado e ultimate);
    -- `muayScaleOnce` dobra uma vez por acao (basico). A escada nao tem teto,
    -- mas cada duplicacao cobra 2% da vida maxima -- ele se consome subindo.
    if attacker.id == 20064 and dealt > 0 then
        local dobra = sk.muayScale or (sk.muayScaleOnce and not event._muayOnce)
        if sk.muayScaleOnce then event._muayOnce = true end
        if dobra then
            attacker.special.muayMult = (attacker.special.muayMult or 1.0) * 2
            attacker.hp = math.max(1, attacker.hp - math.floor(attacker.maxHp * .02))
        end
    end
    -- Quebra de ritmo: golpe esquivado, bloqueado ou anulado zera a escada.
    if attacker.id == 20064 and (sk.muayScale or sk.muayScaleOnce) then
        local ultimo = event.hits and event.hits[#event.hits]
        if ultimo and ultimo.prevented then
            attacker.special.muayMult = math.max(1.0, (attacker.special.muayMult or 1.0) / 2)
        end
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
    -- "varios alvos no MESMO golpe" (area) e coisa diferente de "um alvo por
    -- golpe" (bounce). Confundir os dois fazia os 4 golpes do Sasuke The Last
    -- virarem 16, e o contrato do kit dele pegou isso.
    local areaNoMesmoGolpe = sk.allEnemies or sk.rowAll or false
    if sk.allEnemies then targets = alive(combat, combat.enemyTeamOf(battle, attacker.team))
    elseif sk.pierceRow and target then
        -- Roxo atravessa: pega o alvo e alguem da fileira oposta, entao sempre
        -- acerta um da frente e um do fundo.
        targets[1] = target
        local oposta = (target.row or "front") == "front" and "back" or "front"
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if foe ~= target and (foe.row or "front") == oposta then targets[2] = foe; break end
        end
        if not targets[2] then
            for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
                if foe ~= target then targets[2] = foe; break end
            end
        end
    elseif sk.lineSplash and target then
        -- alvo principal mais UM da mesma fileira, cada um com o proprio ratio.
        targets[1] = target
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if foe ~= target and (foe.row or "front") == (target.row or "front") then
                targets[2] = foe
                break
            end
        end
    elseif attacker.id == 20128 and stackValue(attacker, "loot") >= 5 and target then
        areaNoMesmoGolpe = true
        -- cinco bonus roubados viram um banquete: o golpe atinge todo mundo.
        clearStack(attacker, "loot")
        targets = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        if #targets == 0 then targets[1] = target end
    elseif (sk.rowAll or (attacker.id == 20127 and stackValue(attacker, "berserk") >= 4
            and (action == "basic" or action == "charged"))) and target then
        areaNoMesmoGolpe = true
        -- toda a fileira do alvo. nao move ninguem de lugar: so escolhe quem leva.
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if (foe.row or "front") == (target.row or "front") then targets[#targets + 1] = foe end
        end
        if #targets == 0 then targets[1] = target end
    elseif target then targets[1] = target end
    if #targets == 0 and (sk.ratio or 0) > 0 then event.noTarget = true; return event end
    local total = 0
    local ratios = sk.hits or { sk.ratio or 0 }
    if sk.lineSplash then ratios = { sk.ratio or 0, sk.lineSplash } end
    if sk.pierceRow then ratios = { sk.ratio or 0, sk.pierceRow } end
    -- Ciclo das Tres Espadas: Wado nao erra, Kitetsu crita mais, Enma fura
    -- defesa. A flag estava no kit e nenhuma linha a lia -- o basico dele era um
    -- golpe comum de 100%, sem ciclo nenhum.
    local zoroCritBonus, zoroIgnoreDef = 0, nil
    if sk.zoroCycle and attacker.special then
        local passo = ((attacker.special.zoroStep or 0) % 3) + 1
        attacker.special.zoroStep = passo
        if passo == 2 then zoroCritBonus = .20
        elseif passo == 3 then ratios = { 120 }; zoroIgnoreDef = .20 end
    end
    -- Golpes extras. Copia obrigatoria: sk.hits e a tabela COMPARTILHADA do
    -- catalogo -- crescer nela vazaria para todas as batalhas seguintes.
    local function comExtras(base, quantos, valor)
        local out = {}
        for i, r in ipairs(base) do out[i] = r end
        for _ = 1, quantos do out[#out + 1] = valor end
        return out
    end
    -- Espadachim Iniciante: cada 25% da vida perdida ensina um corte novo.
    if attacker.id == 14 and action == "basic" then
        local perdido = 1 - (attacker.hp / math.max(1, attacker.maxHp))
        ratios = comExtras(ratios, math.min(3, math.floor(perdido / .25)), 35)
    end
    -- Gear Second: enquanto ativo, cada acao sai dobrada e cobra 5% da vida.
    if attacker.id == 20043 and active(attacker, "gear2") then
        local dobrado = {}
        for _, r in ipairs(ratios) do dobrado[#dobrado + 1] = r; dobrado[#dobrado + 1] = r end
        ratios = dobrado
        attacker.hp = math.max(1, attacker.hp - math.floor(attacker.maxHp * .05))
    end
    if sk.bounce then ratios = sk.bounce end
    if sk.comboChances then
        ratios = { sk.ratio }
        -- a ginga continua tambem pelo critico: liga a passiva dele (cada golpe
        -- extra rola critico proprio) a algo, o que antes nao acontecia.
        local extra = attacker.id == 20046 and (attacker.critRate or 0) or 0
        for _, chance in ipairs(sk.comboChances) do
            if math.random() <= chance + extra then ratios[#ratios + 1] = 90 else break end
        end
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
    -- Sabo Boxe: golpes em cadeia enquanto acertar. O teto de 20 existe so para
    -- garantir que a rodada termine -- nao e regra de design.
    if sk.emberChain then
        ratios = { sk.ratio }
        while #ratios < 20 and math.random() <= sk.emberChain do
            ratios[#ratios + 1] = sk.ratio
        end
        targets = {}
        for i = 1, #ratios do targets[i] = target end
    end
    -- Sasuke Praia: a corrente salta entre todos os Encharcados
    if sk.chainSoaked and target and active(target, "soaked") then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        local picked, values = { target }, { sk.ratio }
        -- a corrente salta no maximo para 2 alem do alvo: 3 no total.
        for _, foe in ipairs(foes) do
            if foe ~= target and active(foe, "soaked") and #picked < 3 then
                picked[#picked + 1] = foe
                values[#values + 1] = sk.chainSoaked
            end
        end
        targets, ratios = picked, values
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
            local varios = areaNoMesmoGolpe
            -- Desfile de Laminas: o alvo escolhido leva um bonus, e esse bonus
            -- cresce com quantos outros inimigos foram atingidos. As duas flags
            -- estavam no kit e nenhuma linha as lia.
            local bonusEscolhido = 0
            if index == 1 and (sk.selectedBonus or sk.perOtherHit) then
                bonusEscolhido = (sk.selectedBonus or 0)
                    + (sk.perOtherHit or 0) * math.max(0, #targets - 1)
            end
            local hitTarget = varios and nil or targets[index] or targets[1]
            local hitTargets = varios and targets or { hitTarget }
            for _, victim in ipairs(hitTargets) do
                if victim and victim.hp > 0 then
                    local first = index == 1
                    local ratioBase = hitRatio
                    if bonusEscolhido > 0 and target and victim == target then
                        ratioBase = ratioBase + bonusEscolhido
                    end
                    local ratio = customRatio(attacker, victim, action, { ratio = ratioBase,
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
                        susanooRatio = sk.susanooRatio,
                        consumeVisions = first and sk.consumeVisions or nil,
                        vsShield = sk.vsShield, allyAtkSum = sk.allyAtkSum,
                        dryRatio = sk.dryRatio,
                        spendSoaked = first and sk.spendSoaked or nil,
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
                        hit = { damage = 0, prevented = true, reason = incoming.reason }
                        local counter = incoming.counterBy or victim
                        if counter and counter.hp > 0 then combat.strike(counter, attacker, incoming.counterRatio or 100, false, { battle = battle, action = "counter" }); addSp(counter, 10) end
                    else
                        hit = combat.strike(attacker, victim, ratio, sk.magic, { battle = battle, action = action,
                            actionToken = event,
                            ignoreDef = hitIgnoreDef or zoroIgnoreDef,
                            bypassShield = sk.bypassShield or attacker.id == 20032,
                            forceCrit = sk.forceCrit
                                or (attacker.id == 20116 and active(victim, "hateMark") ~= nil)
                                or (sk.critAfterDodge and (attacker.special or {}).dodgedRecently ~= nil),
                            critMult = sk.critMult,
                            critBonus = (sk.critBonus or 0) + zoroCritBonus
                                + (attacker.id == 20133 and .15 or 0) })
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
                -- aliado de MAIOR ATK, nao sorteado. era loteria: podia copiar
                -- a ultimate de um curandeiro ou de um kit de ratio 0.
                local singer = candidates[1]
                for _, ally in ipairs(candidates) do
                    if (ally.atk or 0) > (singer.atk or 0) then singer = ally end
                end
                local copied = singer.kit and singer.kit.ultimate
                local ratio = ((copied and (copied.ratio or combat.actionRatio("ultimate", copied))) or 220) * sk.repeatAllyUlt
                -- Bonus igual ao ATK da Nami, convertido em ratio sobre o ATK do
                -- aliado copiado. E o que faz o ATK dela importar: sem isso o
                -- Bis so devolve numero de outra pessoa.
                ratio = ratio + math.floor((attacker.atk or 0) / math.max(1, singer.atk or 1) * 100)
                local hit = combat.strike(singer, target, ratio, copied and copied.magic, { battle=battle, action="ultimate" })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + hit.damage
                event.copiedUltimate = singer.name
            end
        end
        if sk.selfShield then
            -- escudo sobre a propria vida: numero proprio, ao contrario do
            -- enemyAtkShield antigo, que dependia do ATK dos inimigos.
            attacker._shield = math.max(attacker._shield or 0, math.floor(attacker.maxHp * sk.selfShield))
            attacker._shieldTurns = math.max(attacker._shieldTurns or 0, 3)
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
        -- Se o alvo nao tem bonus nenhum para inverter, a bruxa OFERECE a pocao:
        -- aplica o bonus e inverte na mesma acao. Sem isso o kit inteiro dependia
        -- de o inimigo se buffar sozinho, e ela era a pior do elenco.
        local temBonus = false
        for _, state in ipairs(target._fx or {}) do
            if state.key == "buff" or state.key == "crit" then temBonus = true; break end
        end
        if temBonus then
            effect(target, "invertBuff", true, 2)
        else
            effect(target, "debuff", .25, 2)
        end
    end
    if sk.stealHealing then effect(attacker, "stealHealing", sk.stealHealing, 2) end
    consume(attacker, action, sk, Config)
    if target and target.hp > 0 and event.damage > 0 then addSp(target, Config.spWhenHit) end
    event.targetDead = target and target.hp <= 0 or false
    return event
end

return M
