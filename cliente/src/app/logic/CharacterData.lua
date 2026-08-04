--[[
CharacterData.lua

Estrutura de dados de personagem/unidade + fórmula de scaling de NPC por poder de combate.

Origem dos números (engenharia reversa legítima, projeto irmão A:/Projetos/gacha-engenharia-reversa):
- Schema de stats: SESSAO_COMPLETA_ENGENHARIA_REVERSA.md, seção 8, "Roster de personagens/unidades"
  (schema real de 77 colunas em ship_mould.txt / LocalDatas.lua linha 682; aqui usamos o subconjunto
  relevante pra stats de combate). Ranges de exemplo em M.sampleRoster foram tirados de
  roster_generic.csv (unidades reais "Branco", que são a esmagadora maioria do roster: 2046/2052).
- Fórmula de scaling: mesmo documento, seção 6.3, "FightModule.lua", trecho "Scaling de NPC por
  'poder de combate'" e "Scaling avançado (modo 'purificação')".

REGRA ÉTICA DO PROJETO: nenhum nome de personagem, franquia ou lore do jogo original aparece aqui.
Todos os exemplos usam nomes 100% genéricos (Unit_XX).
]]

local M = {}

-- ============================================================
-- Schema de stats de personagem/unidade
-- ============================================================
-- Campos documentados no schema real (ship_mould, 77 colunas). Mantivemos os campos
-- relevantes pra combate/exibição; campos puramente administrativos do jogo original
-- (facção temática, grupo de unidade interno, etc.) foram simplificados ou omitidos.
--
-- ratesGrowth* = crescimento do stat por nível (o jogo original aplica isso como
-- stat_final = stat_base + crescimento * (nivel - 1), mesma lógica documentada pro
-- despertar/tier de atributo na seção 8).
M.CharacterSchema = {
    id = "number",                  -- id único do template de unidade
    name = "string",                -- nome de exibição (SEMPRE genérico neste projeto)
    faction = "string",             -- facção/afiliação (livre, definida pelo design do jogo novo)
    unitType = "number",            -- tipo de unidade (1 = combatente normal, 2 = unidade auxiliar/pet, etc.)
    rarityCode = "number",          -- 0=Branco, 1=Verde, 2=Azul, 3=Roxo (códigos reais do jogo original)
    rarityName = "string",          -- nome de exibição da raridade
    stars = "number",               -- estrelas de qualidade
    recruitable = "boolean",        -- se aparece no gacha/recrutamento ou é só NPC de combate

    -- stats base (nível inicial)
    hpBase = "number",
    atkBase = "number",
    defPhysicalBase = "number",
    defMagicalBase = "number",
    critRateBase = "number",        -- fração 0-1
    critResistBase = "number",      -- fração 0-1
    dodgeBase = "number",           -- fração 0-1
    accuracyBase = "number",        -- fração 0-1
    blockBase = "number",           -- fração 0-1

    -- crescimento por nível (aplicado como base + growth*(nivel-1))
    growthHp = "number",
    growthAtk = "number",
    growthDefPhysical = "number",
    growthDefMagical = "number",

    -- skills
    normalSkillId = "number",
    ultimateSkillId = "number",

    -- economia/progressão
    recruitCost = "number",
    startingLevel = "number",
    damageType = "number",          -- 1 = físico, 2 = mágico (documentado no schema real)
}

-- letra de raridade (C/B/A/S) mostrada num canto do retrato -- mapeamento
-- direto sobre os 4 tiers de rarityName já usados no projeto inteiro
M.RARITY_LETTER = {
    Branco = "C",
    Verde  = "B",
    Azul   = "A",
    Roxo   = "S",
}

-- ============================================================
-- Roster de exemplo (nomes 100% genéricos, stats plausíveis
-- dentro dos ranges reais observados em roster_generic.csv)
-- ============================================================
-- roster importado (tools/import_cast.py) -- ver app/logic/roster_data.lua
-- (agregador: soma os rosters de todos os animes registrados em animes.lua)
M.sampleRoster = require("app.logic.roster_data")

-- ============================================================
-- Multi-anime (estrutura montada 2026-07-10; arte dos animes novos será
-- fornecida pelo usuário -- por enquanto só One Piece tem roster gerado)
-- ============================================================
M.ANIMES = require("app.logic.animes")

-- personagens de um anime (pra banner de recruit / filtro da galeria)
function M.byAnime(animeName)
    local out = {}
    for _, c in ipairs(M.sampleRoster) do
        if c.anime == animeName then out[#out + 1] = c end
    end
    return out
end

-- ============================================================
-- Classes: 5, definidas pelo usuário em 2026-07-10 (trocou "defesa" por
-- "skill/magia"). Os 86 atuais foram remapeados ALEATORIAMENTE (seed fixa
-- 20260710) -- o usuário vai ditar a classe correta de cada um depois.
-- ============================================================
M.CLASSES = {
    { key = "tank",      label = "Tank",        icon = "type_tank.png",      color = { 74, 139, 214 } },
    { key = "atk",       label = "Ataque",      icon = "type_atk.png",       color = { 222, 79, 62 } },
    { key = "skill",     label = "Skill/Magia", icon = "type_skill.png",     color = { 173, 92, 214 } },
    { key = "assassino", label = "Assassino",   icon = "type_assassino.png", color = { 82, 172, 112 } },
    { key = "suporte",   label = "Suporte",     icon = "type_suporte.png",   color = { 224, 164, 52 } },
}

-- Pentágono de vantagem (cada classe vence UMA, perde pra UMA; multiplicadores
-- de dano seguem os reais +25%/-20% do triângulo antigo):
--   tank > assassino  (armadura bloqueia adagas)
--   assassino > skill (mata o conjurador antes do cast)
--   skill > atk       (guerreiro não tem resistência mágica)
--   atk > suporte     (dano bruto esmaga o frágil)
--   suporte > tank    (atrito: cura supera o dano baixo do tank)
-- Critico por classe. As duas classes de dano sao as unicas que dependem do
-- golpe grande para existir; suporte e tank ganham por outras vias. Medido:
-- atk e a classe mais fraca do elenco (48,2% de forca media) apesar de ser a
-- maior, com 33 kits.
M.CLASS_CRIT_BONUS = {
    assassino = 0.15,
    atk = 0.08,
}

-- ============================================================
-- ELEMENTOS
-- ============================================================
-- Uma skill pode declarar `element`. O elemento faz duas coisas:
--
--   1. MARCA. Ao acertar, aplica no alvo o estado da tabela abaixo. Agua deixa
--      Molhado, gelo deixa Congelado, e assim por diante.
--   2. REACAO. Se o alvo ja carrega a marca certa, o golpe rende mais. Eletrico
--      contra Molhado e o caso classico: +50%.
--
-- A marca da agua reaproveita `soaked`, que ja existia no kit do Sasuke Praia --
-- assim o que ele ja fazia passa a alimentar o sistema sem precisar de estado
-- novo nem de reescrever o kit dele.
--
-- Para criar reacao nova basta acrescentar uma linha aqui: nenhum codigo de
-- combate precisa mudar.
M.ELEMENT_MARK = {
    agua = "soaked",
    gelo = "congelado",
    fogo = nil,          -- fogo ja tem a queimadura propria dos kits
    eletrico = "estatica",
    vento = nil,
}

M.ELEMENT_REACTIONS = {
    eletrico = { soaked = 1.50 },        -- corrente na agua
    fogo     = { estatica = 1.30 },      -- faisca acende
    gelo     = { soaked = 1.40 },        -- congela quem esta encharcado
    vento    = { congelado = 1.35 },     -- vento cortante em corpo rigido
}

M.CLASS_BEATS = {
    tank = "assassino",
    assassino = "skill",
    skill = "atk",
    atk = "suporte",
    suporte = "tank",
}

M.CLASS_LABEL = {}
for _, c in ipairs(M.CLASSES) do M.CLASS_LABEL[c.key] = c.label end

-- ============================================================
-- Posse de personagem (gacha concede; Crew/Formação usam)
-- ============================================================
-- Índice id -> personagem, montado uma vez no primeiro uso.
--
-- O roster é DADO imutável: os roster_*.lua são tabelas estáticas e nada no
-- jogo insere ou remove personagem em runtime (só há leitura indexada). Antes
-- getById varria os 264 personagens a CADA chamada, e ela é chamada de 21
-- lugares -- inclusive dentro de laços de formação, batalha e desmontagem, onde
-- o custo virava quadrático.
local _byId
local function byId()
    if not _byId then
        _byId = {}
        for _, c in ipairs(M.sampleRoster) do _byId[c.id] = c end
    end
    return _byId
end

function M.getById(id)
    return byId()[id]
end

-- Ponto de migracao para consumidores que precisam da definicao completa.
-- O require e tardio para evitar ciclo durante a montagem do registro.
function M.getDefinitionById(id)
    return require("app.characters.CharacterRegistry").get(id)
end

function M.isOwned(shared, id)
    for _, oid in ipairs(shared.ownedCharacters) do
        if oid == id then return true end
    end
    return false
end

-- fragmentos que uma duplicata rende (não documentado na eng. reversa -- valor
-- de design; o gacha real é server-side, seção 7 do relatório)
M.DUP_SHARDS = 20

-- concede um personagem ao jogador. Devolve "new" na primeira vez, ou "dup"
-- (repetido) creditando fragmentos em shared.characterShards[id].
function M.grant(shared, id)
    local character = M.getById(id)
    if not character or not character.recruitable then return nil, "invalid" end
    shared.ownedCharacters = shared.ownedCharacters or {}
    shared.characterShards = shared.characterShards or {}
    if M.isOwned(shared, id) then
        shared.characterShards[id] = (shared.characterShards[id] or 0) + M.DUP_SHARDS
        return "dup"
    end
    table.insert(shared.ownedCharacters, id)
    return "new"
end

-- ============================================================
-- Stat efetivo por nível (base + crescimento * (nivel-1))
-- ============================================================
function M.getStatAtLevel(character, level)
    level = tonumber(level) or character.startingLevel or 1
    level = math.max(1, math.floor(level))
    local n = level - 1
    return {
        hp = character.hpBase + (character.growthHp or 0) * n,
        atk = character.atkBase + (character.growthAtk or 0) * n,
        defPhysical = character.defPhysicalBase + (character.growthDefPhysical or 0) * n,
        defMagical = character.defMagicalBase + (character.growthDefMagical or 0) * n,
        critRate = character.critRateBase or 0,
        critResist = character.critResistBase or 0,
        dodge = character.dodgeBase or 0,
        accuracy = character.accuracyBase or 0,
        block = character.blockBase or 0,
    }
end

-- ============================================================
-- Poder de combate (CR) -- fórmula real do jogo-fonte, documentada em
-- loader/formula.lua (função getShipFight, ramo genérico das linhas 762-775):
-- soma ponderada de atributos * 7.5, arredondada pra baixo. Pesos reais do
-- jogo-fonte: HP 0.1, ATK 0.5, DEF-físico/DEF-mágico 0.75, crítico/
-- tenacidade/precisão/esquiva/bloqueio 1.5 cada. Esses 5 últimos são
-- guardados como percentual inteiro no jogo original (ex.: 19 = 19%); aqui
-- ficam como fração 0-1, então multiplicamos por 100 antes de aplicar o peso.
-- ============================================================
-- poder a partir de uma TABELA de stats (reusado pela progressão, que passa
-- stats efetivos já com nível/estrelas/pedras)
function M.combatPowerFromStats(st)
    local weighted = (st.hp or 0) * 0.1
        + (st.atk or 0) * 0.5
        + (st.defPhysical or 0) * 0.75
        + (st.defMagical or 0) * 0.75
        + ((st.critRate or 0) * 100) * 1.5
        + ((st.critResist or 0) * 100) * 1.5
        + ((st.accuracy or 0) * 100) * 1.5
        + ((st.dodge or 0) * 100) * 1.5
        + ((st.block or 0) * 100) * 1.5
    return math.floor(weighted * 7.5)
end

function M.getCombatPower(character, level)
    return M.combatPowerFromStats(M.getStatAtLevel(character, level))
end

-- soma o poder de uma lista de ids (equipe/formação) no mesmo nível de
-- referência -- equivalente a getUserFight() do jogo-fonte, que soma
-- hero_fight de cada nau da formação
function M.getTeamCombatPower(ids, level)
    local total = 0
    local indice = byId()
    for _, id in ipairs(ids) do
        local c = indice[id]
        if c then total = total + M.getCombatPower(c, level) end
    end
    return total
end

-- poder do bônus de equipamento (Equipment.getTotalBonus retorna {atk,def,hp}),
-- mesmos pesos/escala da fórmula acima -- soma direto no poder da equipe
function M.getBonusCombatPower(bonus)
    local weighted = (bonus.hp or 0) * 0.1
        + (bonus.atk or 0) * 0.5
        + (bonus.def or 0) * 0.75
    return math.floor(weighted * 7.5)
end

-- formata poder cru no mesmo estilo do resto do HUD ("18.2M"/"3442K")
function M.formatPower(n)
    -- abaixo de 1000 o formato "%dK" arredondava pra baixo e mostrava "0K" --
    -- personagem de nível baixo aparecia com poder zero no HUD.
    n = math.max(0, math.floor(tonumber(n) or 0))
    if n >= 1000000 then
        return string.format("%.1fM", n / 1000000)
    end
    if n >= 1000 then
        return string.format("%dK", math.floor(n / 1000))
    end
    return tostring(n)
end

-- ============================================================
-- Scaling de NPC por poder de combate
-- ============================================================
-- Documentado em FightModule.lua (seção 6.3 do relatório de engenharia reversa), dois modos:
--
--  1) Modo "trial": Atributo = ceil(A * poder^B + C)
--     Coeficientes A/B/C viriam de "config externa" (tabela por faixa de poder) que NÃO
--     foi capturada no material de origem — só a FORMA da fórmula foi documentada.
--
--  2) Modo "purificação" (scaling avançado): polinômio de 2º grau
--     Atributo = a*b^c * poder^d + e*f^g * poder + h*i^j
--     com piso de poder de combate em max(poder, 200). Os coeficientes a..j também
--     vêm de config externa não capturada. O documento ainda registra um bug conhecido
--     do jogo original nessa fórmula (cálculo de "finalLessenDamagePercent" reusa um
--     coeficiente errado) — não replicado aqui de propósito.
--
-- IMPORTANTE (honestidade sobre os dados): nenhum dos dois modos tem coeficientes
-- numéricos exatos documentados no material de origem — só a FORMA polinomial. As
-- constantes abaixo (POWER_EXPONENT, POWER_SCALE, POWER_FLAT, QUAD_*) são placeholders
-- de exemplo escolhidos para produzir uma curva plausível, e devem ser recalibrados
-- por playtest quando o jogo novo tiver economia própria definida.

-- Modo "trial": Atributo = ceil(A * poder^B + C)
M.TRIAL_SCALING = {
    A = 1.5,
    B = 1.05,
    C = 0,
}

-- Modo "purificação": Atributo = a*b^c*poder^d + e*f^g*poder + h*i^j
-- (mantido com a mesma forma a*b^c e h*i^j do documento original, ainda que aqui
-- colapsem em constantes simples — placeholders, não coeficientes reais)
M.PURIFICATION_SCALING = {
    a = 1, b = 1, c = 0, d = 1.15,   -- termo quadrático/potência: coeficiente_quad * poder^d
    e = 1, f = 1, g = 0,             -- termo linear: coeficiente_lin * poder
    h = 0, i = 1, j = 0,             -- termo constante
}

M.MIN_POWER_FLOOR = 200 -- "piso de poder de combate" documentado (max(poder, 200))

--- Modo "trial": Atributo = ceil(A * poder^B + C)
function M.scaleNpcByPowerTrial(basePower, coeffs)
    coeffs = coeffs or M.TRIAL_SCALING
    local power = math.max(basePower or 0, M.MIN_POWER_FLOOR)
    return math.ceil(coeffs.A * (power ^ coeffs.B) + coeffs.C)
end

--- Modo "purificação": polinômio de 2º grau completo, forma documentada no original.
function M.scaleNpcByPowerPurification(basePower, coeffs)
    coeffs = coeffs or M.PURIFICATION_SCALING
    local power = math.max(basePower or 0, M.MIN_POWER_FLOOR)
    local quadTerm = coeffs.a * (coeffs.b ^ coeffs.c) * (power ^ coeffs.d)
    local linTerm = coeffs.e * (coeffs.f ^ coeffs.g) * power
    local flatTerm = coeffs.h * (coeffs.i ^ coeffs.j)
    return math.ceil(quadTerm + linTerm + flatTerm)
end

--- Escala um NPC/inimigo completo a partir do poder de combate do jogador.
-- targetDifficulty ajusta a agressividade do scaling (1.0 = neutro, >1 = mais difícil).
-- mode: "trial" (padrão) ou "purification".
function M.scaleNpcByPower(basePlayerPower, targetDifficulty, mode)
    targetDifficulty = targetDifficulty or 1.0
    mode = mode or "trial"

    local effectivePower = (basePlayerPower or 0) * targetDifficulty

    local scaledAtk, scaledHp, scaledDef
    if mode == "purification" then
        scaledAtk = M.scaleNpcByPowerPurification(effectivePower)
        scaledHp = M.scaleNpcByPowerPurification(effectivePower * 4) -- HP tende a escalar mais que ATK/DEF
        scaledDef = M.scaleNpcByPowerPurification(effectivePower * 0.4)
    else
        scaledAtk = M.scaleNpcByPowerTrial(effectivePower)
        scaledHp = M.scaleNpcByPowerTrial(effectivePower * 4)
        scaledDef = M.scaleNpcByPowerTrial(effectivePower * 0.4)
    end

    return {
        mode = mode,
        inputPower = basePlayerPower,
        targetDifficulty = targetDifficulty,
        hp = scaledHp,
        atk = scaledAtk,
        defPhysical = scaledDef,
    }
end

-- ============================================================
-- Self-test
-- ============================================================
function M.selfTest()
    print("=== CharacterData.selfTest ===")

    print("-- amostra do roster --")
    for i = 1, 3 do
        local c = M.sampleRoster[i]
        print(string.format(
            "%s | rarity=%s stars=%d | hp=%d atk=%d defF=%d defM=%d critRate=%.2f",
            c.name, c.rarityName, c.stars, c.hpBase, c.atkBase, c.defPhysicalBase, c.defMagicalBase, c.critRateBase
        ))
    end

    print("-- stat no nivel 20 (Unit_01) --")
    local statsLvl20 = M.getStatAtLevel(M.sampleRoster[1], 20)
    print(string.format("hp=%.1f atk=%.1f defF=%.1f", statsLvl20.hp, statsLvl20.atk, statsLvl20.defPhysical))

    print("-- NPC escalado por poder de combate (modo trial) --")
    for _, power in ipairs({ 1000, 10000, 100000 }) do
        local npc = M.scaleNpcByPower(power, 1.0, "trial")
        print(string.format(
            "poder=%d -> hp=%d atk=%d defF=%d",
            power, npc.hp, npc.atk, npc.defPhysical
        ))
    end

    print("-- NPC escalado por poder de combate (modo purificacao, dificuldade 1.3x) --")
    for _, power in ipairs({ 1000, 10000, 100000 }) do
        local npc = M.scaleNpcByPower(power, 1.3, "purification")
        print(string.format(
            "poder=%d -> hp=%d atk=%d defF=%d",
            power, npc.hp, npc.atk, npc.defPhysical
        ))
    end

    print("=== fim do self-test ===")
end

return M
