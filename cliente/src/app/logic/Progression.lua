--[[
Progression.lua

Progressão de personagem (dá função aos itens novos):
  - NÍVEL: potes de XP dão XP; sobe de nível pela curva (arredondamento ×0.7,
    padrão documentado na eng. reversa, getTotalCostExperience).
  - PEDRAS: cada cor sobe um atributo permanente (green=HP, blue=ATK,
    purple=DEF, yellow=CRIT, red=tudo); nível/cor da pedra escala o bônus.
  - ESTRELA: sobe consumindo fragmentos de duplicata (characterShards);
    cada estrela extra dá +8% nos stats.

Estado por personagem em shared.charProgress[id] = { level, xp, starPlus,
hpB, atkB, defB, critB }. Persistido.
]]

local M = {}

M.MAX_LEVEL = 120
M.MAX_STARS = 6

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

-- XP pra ir do nível L pro L+1 (curva crescente com fator ×0.7)
function M.xpForNext(level)
    level = math.max(1, math.min(M.MAX_LEVEL, math.floor(finiteNumber(level, 1))))
    return math.floor((100 + level * level * 8) * 0.7)
end

function M.get(shared, id)
    shared.charProgress = shared.charProgress or {}
    local p = shared.charProgress[id]
    if not p then
        p = { level = 1, xp = 0, starPlus = 0, hpB = 0, atkB = 0, defB = 0, critB = 0 }
        shared.charProgress[id] = p
    end
    p.level = math.max(1, math.min(M.MAX_LEVEL, math.floor(finiteNumber(p.level, 1))))
    p.xp = math.max(0, math.floor(finiteNumber(p.xp, 0)))
    p.starPlus = math.max(0, math.floor(finiteNumber(p.starPlus, 0)))
    p.hpB = math.max(0, finiteNumber(p.hpB, 0))
    p.atkB = math.max(0, finiteNumber(p.atkB, 0))
    p.defB = math.max(0, finiteNumber(p.defB, 0))
    p.critB = math.max(0, finiteNumber(p.critB, 0))
    M.stonesSpent(p)
    return p
end

-- Magnitude de pedra JÁ INVESTIDA no personagem. Registrada por useStone e
-- usada pelo reembolso da desmontagem.
--
-- Antes o reembolso invertia os bônus (hpB/30 + atkB/8 + defB/5 + critB/0.004).
-- A inversão é exata pra green/blue/purple/yellow, mas a pedra RED grava nos
-- três acumuladores ao mesmo tempo (15/4/3 por ponto), então a soma devolvia
-- 15/30 + 4/8 + 3/5 = 1,6x a magnitude gasta -- 1,12x já com os 70% de
-- reembolso, ou seja um loop infinito de atributo. Registrando a magnitude
-- direto o reembolso passa a ser sempre menor que o gasto.
--
-- Saves anteriores ao registro caem UMA VEZ na aproximação antiga (migração
-- preguiçosa, mesmo padrão E2 do resto do projeto); depois disso o valor é
-- exato e o loop está fechado.
function M.stonesSpent(p)
    if p.stoneMag == nil then
        p.stoneMag = (p.hpB or 0) / 30 + (p.atkB or 0) / 8
            + (p.defB or 0) / 5 + (p.critB or 0) / 0.004
    end
    p.stoneMag = math.max(0, finiteNumber(p.stoneMag, 0))
    return p.stoneMag
end

-- adiciona XP (de um pote); sobe o quanto der. Devolve níveis ganhos.
function M.addXp(shared, id, amount)
    local p = M.get(shared, id)
    amount = math.floor(finiteNumber(amount, 0))
    if amount <= 0 or p.level >= M.MAX_LEVEL then return 0 end
    local gained = 0
    p.xp = p.xp + amount
    while p.level < M.MAX_LEVEL and p.xp >= M.xpForNext(p.level) do
        p.xp = p.xp - M.xpForNext(p.level)
        p.level = p.level + 1
        gained = gained + 1
    end
    if p.level >= M.MAX_LEVEL then p.xp = 0 end
    return gained
end

-- pedra -> bônus permanente. color: green/blue/purple/yellow/red; level 1..3.
M.STONE_RANK = { green = 1, blue = 2, purple = 3, yellow = 4, red = 5 }
function M.useStone(shared, id, color, level)
    if not M.STONE_RANK[color] then return false end
    local p = M.get(shared, id)
    level = math.max(1, math.min(3, math.floor(finiteNumber(level, 1))))
    local mag = M.STONE_RANK[color] * level  -- 1..15
    p.stoneMag = M.stonesSpent(p) + mag
    if color == "green" then
        p.hpB = p.hpB + mag * 30
    elseif color == "blue" then
        p.atkB = p.atkB + mag * 8
    elseif color == "purple" then
        p.defB = p.defB + mag * 5
    elseif color == "yellow" then
        p.critB = p.critB + mag * 0.004
    elseif color == "red" then
        p.hpB = p.hpB + mag * 15
        p.atkB = p.atkB + mag * 4
        p.defB = p.defB + mag * 3
    end
    return true
end

-- estrelas totais = base do personagem + as ganhas
function M.totalStars(shared, id, baseStars)
    local base = math.max(0, math.floor(tonumber(baseStars) or 0))
    local p = M.get(shared, id)
    local maxExtra = math.max(0, M.MAX_STARS - base)
    p.starPlus = math.min(p.starPlus, maxExtra)
    return math.min(M.MAX_STARS, base + p.starPlus)
end

-- custo (em fragmentos) pra subir a próxima estrela
function M.starUpCost(currentStars)
    return currentStars * 30
end

-- sobe uma estrela consumindo fragmentos. Devolve (ok, custo).
function M.starUp(shared, character)
    local id = character.id
    local total = M.totalStars(shared, id, character.stars)
    if total >= M.MAX_STARS then
        return false, 0, "max"
    end
    local cost = M.starUpCost(total)
    if (shared.characterShards[id] or 0) < cost then
        return false, cost, "shards"
    end
    shared.characterShards[id] = shared.characterShards[id] - cost
    M.get(shared, id).starPlus = M.get(shared, id).starPlus + 1
    return true, cost
end

-- ============================================================
-- ARTEFATOS equipados (6 slots TIPADOS por personagem, decisão do usuário
-- 2026-07-16): cada slot aceita SÓ itens do seu tipo (item.gearSlot). Cada
-- artefato dá % em HP/ATK/DEF conforme a raridade. Estado em shared.charEquip
-- ([charId] = { [slotIdx 1..6] = itemKey }).
-- ============================================================
M.EQUIP_PCT = { Branco = 0.01, Verde = 0.02, Azul = 0.035, Roxo = 0.05 }
M.GEAR_SLOTS = {
    { key = "anel",     label = "Anel" },
    { key = "capacete", label = "Capacete" },
    { key = "bota",     label = "Bota" },
    { key = "peitoral", label = "Peitoral" },
    { key = "luva",     label = "Luva" },
    { key = "colar",    label = "Colar" },
}
M.EQUIP_SLOTS = #M.GEAR_SLOTS
M.GEAR_LABEL = {}
for _, slot in ipairs(M.GEAR_SLOTS) do M.GEAR_LABEL[slot.key] = slot.label end

-- Índice chave -> item, montado uma vez no primeiro uso.
--
-- app/items.lua também é dado estático (nada insere/remove item em runtime).
-- Antes equipBonusPct varria os 177 itens POR SLOT EQUIPADO, e ela roda dentro
-- de effectiveStats, que teamPower chama por personagem: uma única leitura do
-- poder da equipe custava ~6.400 iterações. Com o índice vira consulta direta.
local _itemByKey
local function itemByKey()
    if not _itemByKey then
        _itemByKey = {}
        for _, it in ipairs(require("app.items")) do _itemByKey[it.key] = it end
    end
    return _itemByKey
end

M.itemByKey = itemByKey

-- índice do slot que aceita este tipo (nil = tipo desconhecido)
function M.gearSlotIndex(gearSlot)
    for index, slot in ipairs(M.GEAR_SLOTS) do
        if slot.key == gearSlot then return index end
    end
end

-- true se o item pode ocupar o slot idx
function M.itemFitsSlot(item, idx)
    local slot = M.GEAR_SLOTS[idx]
    return slot ~= nil and item ~= nil and item.gearSlot == slot.key
end

-- MIGRAÇÃO (idempotente, roda no boot): saves antigos tinham 4 slots
-- genéricos com qualquer artefato. Reposiciona cada item equipado no slot do
-- seu tipo; sem vaga ou sem tipo, devolve pro inventário. Devolve true se
-- mudou algo (pra quem chamou decidir salvar).
function M.migrateCharEquip(shared, ITEMS)
    local byKey = {}
    for _, it in ipairs(ITEMS) do byKey[it.key] = it end
    local changed = false
    for charId, eq in pairs(shared.charEquip or {}) do
        -- fase 1: tira TODOS os deslocados dos slots (senão um destino ainda
        -- ocupado por item que também vai sair causaria devolução indevida)
        local moved = {}
        for slotIdx, key in pairs(eq) do
            local item = byKey[key]
            local wanted = item and M.gearSlotIndex(item.gearSlot) or nil
            if item == nil or wanted == nil then
                -- item sumiu do catálogo ou sem tipo: devolve
                if item ~= nil then
                    shared.inventory[key] = (shared.inventory[key] or 0) + 1
                end
                eq[slotIdx] = nil
                changed = true
            elseif wanted ~= slotIdx then
                moved[#moved + 1] = { to = wanted, key = key }
                eq[slotIdx] = nil
                changed = true
            end
        end
        -- fase 2: realoca no slot do tipo; sem vaga, devolve pro inventário
        for _, mv in ipairs(moved) do
            if eq[mv.to] == nil then
                eq[mv.to] = mv.key
            else
                shared.inventory[mv.key] = (shared.inventory[mv.key] or 0) + 1
            end
        end
        if next(eq) == nil then shared.charEquip[charId] = nil end
    end
    return changed
end

function M.equipBonusPct(shared, id)
    local eq = shared.charEquip and shared.charEquip[id]
    if not eq then return 0 end
    local porChave = itemByKey()
    local pct = 0
    for _, key in pairs(eq) do
        local it = porChave[key]
        if it then pct = pct + (M.EQUIP_PCT[it.rarity] or 0.01) end
    end
    return pct
end

-- stats EFETIVOS (nível + estrelas + pedras + vínculos + artefatos + passiva).
-- Devolve (st, level).
function M.effectiveStats(shared, character)
    local CharacterData = require("app.logic.CharacterData")
    local p = M.get(shared, character.id)
    local maxExtra = math.max(0, M.MAX_STARS - (character.stars or 0))
    p.starPlus = math.min(p.starPlus, maxExtra)
    local st = CharacterData.getStatAtLevel(character, p.level)
    local starMul = 1 + p.starPlus * 0.08
    st.hp = st.hp * starMul + p.hpB
    st.atk = st.atk * starMul + p.atkB
    st.defPhysical = st.defPhysical * starMul + p.defB
    st.defMagical = (st.defMagical or 0) * starMul + p.defB
    st.critRate = (st.critRate or 0) + p.critB
    -- bônus de VÍNCULOS ativos (Bonds.lua)
    local Bonds = require("app.logic.Bonds")
    local bhp, batk, bdef = Bonds.bonusFor(shared, character.id)
    st.hp = st.hp + bhp
    st.atk = st.atk + batk
    st.defPhysical = st.defPhysical + bdef
    st.defMagical = st.defMagical + bdef
    -- ARTEFATOS equipados (% em HP/ATK/DEF)
    local epct = M.equipBonusPct(shared, character.id)
    if epct > 0 then
        st.hp = st.hp * (1 + epct)
        st.atk = st.atk * (1 + epct)
        st.defPhysical = st.defPhysical * (1 + epct)
        st.defMagical = st.defMagical * (1 + epct)
    end
    -- PASSIVA do kit, deterministica por id.
    local pv = require("app.logic.Skills").passiveFor(character)
    if pv.stat == "hp" then st.hp = st.hp * (1 + pv.pct)
    elseif pv.stat == "atk" then st.atk = st.atk * (1 + pv.pct)
    elseif pv.stat == "def" then
        st.defPhysical = st.defPhysical * (1 + pv.pct)
        st.defMagical = st.defMagical * (1 + pv.pct)
    elseif pv.stat == "crit" then st.critRate = st.critRate + pv.pct
    elseif pv.stat == "hybrid" then
        st.hp = st.hp * (1 + pv.pct)
        st.atk = st.atk * (1 + pv.pct)
    end
    return st, p.level
end

-- poder de combate de UM personagem usando stats efetivos
function M.charPower(shared, character)
    local CharacterData = require("app.logic.CharacterData")
    return CharacterData.combatPowerFromStats((M.effectiveStats(shared, character)))
end

-- poder somado de uma lista de ids (equipe) + bônus global de EQUIPAMENTO.
-- O BattleScene aplica Equipment.getTotalBonus nos stats reais de combate,
-- então o poder da conta inclui esse bônus AQUI (fonte única) -- HUD,
-- Ranking, Formação, Arena, Torre, WorldBoss e Campanha leem o mesmo número.
function M.teamPower(shared, ids)
    local CharacterData = require("app.logic.CharacterData")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local total = 0
    for _, id in ipairs(ids) do
        local c = CharacterRegistry.identity(id)
        if c then total = total + M.charPower(shared, c) end
    end
    if total > 0 and shared.equipment then
        local Equipment = require("app.logic.Equipment")
        total = total + CharacterData.getBonusCombatPower(Equipment.getTotalBonus(shared.equipment))
    end
    return total
end

-- Nivel medio da formacao ativa. O perfil usa esta leitura derivada em vez de
-- manter um segundo "nivel da conta" sem relacao com a progressao real.
function M.teamLevel(shared, ids)
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local total, count = 0, 0
    for _, id in ipairs(ids or {}) do
        if CharacterRegistry.identity(id) then
            total = total + M.get(shared, id).level
            count = count + 1
        end
    end
    if count == 0 then return 0 end
    return math.floor(total / count)
end

return M
