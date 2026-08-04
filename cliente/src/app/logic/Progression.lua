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
-- ([charId] = { [slotIdx 1..6] = instanceId }).
-- ============================================================
local EquipmentInstances = require("app.logic.EquipmentInstances")
M.EQUIP_PCT = EquipmentInstances.config.rarityPct
M.GEAR_SLOTS = EquipmentInstances.GEAR_SLOTS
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
    return EquipmentInstances.gearSlotIndex(gearSlot)
end

-- true se o item pode ocupar o slot idx
function M.itemFitsSlot(item, idx)
    return EquipmentInstances.itemFitsSlot(item, idx)
end

function M.equipBonusPct(shared, id)
    EquipmentInstances.migrate(shared)
    return EquipmentInstances.characterBonus(shared, id).pct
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
    EquipmentInstances.migrate(shared)
    local equipBonus = EquipmentInstances.characterBonus(shared, character.id)
    if equipBonus.pct > 0 then
        st.hp = st.hp * (1 + equipBonus.pct)
        st.atk = st.atk * (1 + equipBonus.pct)
        st.defPhysical = st.defPhysical * (1 + equipBonus.pct)
        st.defMagical = st.defMagical * (1 + equipBonus.pct)
    end
    st.hp = st.hp + equipBonus.hp
    st.atk = st.atk + equipBonus.atk
    st.defPhysical = st.defPhysical + equipBonus.def
    st.defMagical = st.defMagical + equipBonus.def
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

-- Poder somado da equipe. effectiveStats já inclui exatamente as mesmas peças
-- individuais que o combate usa; não existe mais bônus global duplicado.
function M.teamPower(shared, ids)
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local total = 0
    for _, id in ipairs(ids) do
        local c = CharacterRegistry.identity(id)
        if c then total = total + M.charPower(shared, c) end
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
