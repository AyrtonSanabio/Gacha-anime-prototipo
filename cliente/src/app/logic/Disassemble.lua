--[[
Disassemble.lua -- destruir personagens em troca de recursos (espec §4).

Regra do usuário (2026-07-10): devolve 70% DE TUDO que foi gasto pra upar.
O reembolso é DERIVADO do estado de progresso (charProgress): XP e estrelas
saem exatos da curva, e a magnitude de pedra é lida do contador registrado por
Progression.useStone -- personagens upados ANTES deste patch caem uma única vez
na aproximação antiga (padrão E2).

O que volta:
  - XP investido (soma da curva até o nível atual + xp parcial) -> 70% em
    potes xp_common (500 XP cada)
  - fragmentos gastos em estrela -> 70% de volta em characterShards[id]
  - pedras usadas -> 70% em stone_green1 (1 ponto de magnitude cada,
    aproximação documentada)
  - artefatos EQUIPADOS -> 100% de volta pro inventário (não foram "gastos")
  - valor-base do personagem em moedas, por raridade (destruir um personagem
    sem upgrade também rende algo, como na referência)

Proteção (padrão E1): personagem na FORMAÇÃO ativa não pode ser destruído.
]]

local M = {}

local Progression = require("app.logic.Progression")

M.MAX_SLOTS = 8 -- seleção de até 8 por vez (ref. foto: 4 preenchidos + 4 vazios)

-- moedas pela "carcaça" do personagem, por rarityCode (0..3)
M.BASE_COINS = { [0] = 5000, [1] = 15000, [2] = 40000, [3] = 100000 }

M.REFUND_RATE = 0.7
local XP_POT_VALUE = 500 -- xp_common

function M.inFormation(shared, id)
    for _, fid in ipairs(shared.formation.selectedIds or {}) do
        if fid == id then return true end
    end
    return false
end

function M.isLocked(shared, id)
    return shared.characterLocks and shared.characterLocks[id] == true
end

-- quanto o personagem devolve se for desmontado AGORA
function M.preview(shared, char)
    local p = shared.charProgress and shared.charProgress[char.id]
    local xpTotal, shardsSpent, magPoints = 0, 0, 0
    if p then
        for l = 1, (p.level or 1) - 1 do
            xpTotal = xpTotal + Progression.xpForNext(l)
        end
        xpTotal = xpTotal + (p.xp or 0)
        local maxExtra = math.max(0, Progression.MAX_STARS - (char.stars or 0))
        for k = 0, math.min(p.starPlus or 0, maxExtra) - 1 do
            shardsSpent = shardsSpent + Progression.starUpCost((char.stars or 0) + k)
        end
        -- magnitude de pedra registrada em charProgress (Progression.stonesSpent).
        -- A inversão antiga pelos bônus inflava a pedra vermelha em 1,6x, o que
        -- devolvia mais do que se gastava.
        magPoints = Progression.stonesSpent(p)
    end
    return {
        coins   = M.BASE_COINS[char.rarityCode or 0] or 5000,
        xpPots  = math.floor(M.REFUND_RATE * xpTotal / XP_POT_VALUE),
        shards  = math.floor(M.REFUND_RATE * shardsSpent),
        stones  = math.floor(M.REFUND_RATE * magPoints),
    }
end

-- desmonta uma lista de personagens. Devolve (ok, totais|motivo).
function M.execute(shared, chars)
    if #chars == 0 then return false, "nada selecionado" end
    if #chars > M.MAX_SLOTS then return false, "limite de seleção excedido" end
    local totals = { coins = 0, xpPots = 0, shards = 0, stones = 0, count = 0 }
    local seen = {}
    for _, char in ipairs(chars) do
        if not char or seen[char.id] then return false, "personagem repetido ou inválido" end
        seen[char.id] = true
        local owned = false
        for _, id in ipairs(shared.ownedCharacters or {}) do
            if id == char.id then owned = true; break end
        end
        if not owned then return false, "personagem não possuído" end
        if M.inFormation(shared, char.id) then
            return false, char.name .. " está na formação ativa"
        end
        if M.isLocked(shared, char.id) then
            return false, char.name .. " esta protegido"
        end
    end
    for _, char in ipairs(chars) do
        local r = M.preview(shared, char)
        totals.coins = totals.coins + r.coins
        totals.xpPots = totals.xpPots + r.xpPots
        totals.shards = totals.shards + r.shards
        totals.stones = totals.stones + r.stones
        totals.count = totals.count + 1

        -- Artefatos são instâncias: desmontar só remove o dono, preservando
        -- nível e identidade da peça no inventário.
        local eq = shared.charEquip[char.id]
        if eq then
            local EquipmentInstances = require("app.logic.EquipmentInstances")
            for _, instanceId in pairs(eq) do
                EquipmentInstances.unequip(shared, instanceId)
            end
            shared.charEquip[char.id] = nil
        end
        -- credita reembolsos
        shared.playerCurrency.coin = shared.playerCurrency.coin + r.coins
        if r.xpPots > 0 then
            shared.inventory.xp_common = (shared.inventory.xp_common or 0) + r.xpPots
        end
        if r.stones > 0 then
            shared.inventory.stone_green1 = (shared.inventory.stone_green1 or 0) + r.stones
        end
        if r.shards > 0 then
            shared.characterShards[char.id] = (shared.characterShards[char.id] or 0) + r.shards
        end
        -- remove o personagem
        for i, oid in ipairs(shared.ownedCharacters) do
            if oid == char.id then
                table.remove(shared.ownedCharacters, i)
                break
            end
        end
        shared.charProgress[char.id] = nil
        if shared.characterLocks then shared.characterLocks[char.id] = nil end
        if shared.profile and shared.profile.avatarId == char.id then
            shared.profile.avatarId = nil
        end
    end
    if shared.save then shared.save() end
    return true, totals
end

-- Quick select (padrão E4): os de MENOR raridade fora da formação, até 8
function M.quickSelect(shared)
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local cands = {}
    for _, id in ipairs(shared.ownedCharacters) do
        local c = CharacterRegistry.identity(id)
        if c and not M.inFormation(shared, id) and not M.isLocked(shared, id) then
            cands[#cands + 1] = c
        end
    end
    table.sort(cands, function(a, b)
        if a.rarityCode ~= b.rarityCode then return a.rarityCode < b.rarityCode end
        return a.id < b.id
    end)
    local out = {}
    for i = 1, math.min(M.MAX_SLOTS, #cands) do out[i] = cands[i] end
    return out
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "execute")
return M
