--[[
Formation.lua

Grid de formação de 6 posições (documentado na eng. reversa como 3x2 por lado):
    slot 1  slot 4
    slot 2  slot 5
    slot 3  slot 6
Slots 1-3 = linha de FRENTE (melee, tomam mais dano), 4-6 = RETAGUARDA.

Fonte da verdade = shared.formation.slots (array de 6, 0 = vazio). Mantém
shared.formation.selectedIds em sincronia (só os ids não-vazios) porque o hub /
poder / batalha já leem selectedIds -- assim nada quebra.
]]

local M = {}
local BattleConfig = require("app.logic.BattleConfig")
M.MAX = BattleConfig.teamSize

local function validPosition(pos)
    return type(pos) == "number" and pos % 1 == 0 and pos >= 1 and pos <= M.MAX
end

local function validId(id)
    return type(id) == "number" and id % 1 == 0 and id >= 0
end

local function isOwned(shared, id)
    if id == 0 or shared.ownedCharacters == nil then return true end
    for _, ownedId in ipairs(shared.ownedCharacters) do
        if ownedId == id then return true end
    end
    return false
end

local function ensure(shared)
    shared.formation = shared.formation or {}
    local f = shared.formation
    if not f.slots then
        -- migração: saves antigos só tinham selectedIds
        f.slots = {}
        for i = 1, M.MAX do
            f.slots[i] = (f.selectedIds and f.selectedIds[i]) or 0
        end
    end
    local seen = {}
    for i = 1, M.MAX do
        local id = f.slots[i]
        if not validId(id) or id == 0 or seen[id] or not isOwned(shared, id) then
            f.slots[i] = 0
        else
            seen[id] = true
        end
    end
    f.selectedIds = {}
    for _, id in ipairs(f.slots) do
        if id ~= 0 then f.selectedIds[#f.selectedIds + 1] = id end
    end
    return f
end

function M.slots(shared)
    return ensure(shared).slots
end

function M.activeIds(shared)
    local out = {}
    for _, id in ipairs(M.slots(shared)) do
        if id ~= 0 then out[#out + 1] = id end
    end
    return out
end

function M.syncSelected(shared)
    shared.formation.selectedIds = M.activeIds(shared)
    if shared.save then shared.save() end
end

function M.slotIndexOf(shared, id)
    for i, v in ipairs(M.slots(shared)) do
        if v == id then return i end
    end
    return nil
end

function M.isPlaced(shared, id)
    return M.slotIndexOf(shared, id) ~= nil
end

function M.count(shared)
    return #M.activeIds(shared)
end

function M.validateForBattle(shared, characterSource)
    local slots = M.slots(shared)
    local resolveCharacter = characterSource and
        (characterSource.identity or characterSource.getById)
    for i = 1, M.MAX do
        local id = slots[i]
        if not id or id == 0 then
            return false, "Preencha os 6 slots da formacao antes de lutar"
        end
        if resolveCharacter and not resolveCharacter(id) then
            return false, "A formacao possui um personagem invalido no slot " .. i
        end
    end
    return true
end

function M.isComplete(shared)
    return M.validateForBattle(shared)
end

-- coloca id na posição pos; se o id já estava em outro slot, troca os dois.
function M.place(shared, pos, id)
    if not validPosition(pos) or not validId(id) or not isOwned(shared, id) then return false end
    local slots = M.slots(shared)
    if id ~= 0 then
        local existing = M.slotIndexOf(shared, id)
        if existing and existing ~= pos then
            slots[existing] = slots[pos]
        end
    end
    slots[pos] = id
    M.syncSelected(shared)
    return true
end

function M.clear(shared, pos)
    if not validPosition(pos) then return false end
    M.slots(shared)[pos] = 0
    M.syncSelected(shared)
    return true
end

function M.remove(shared, id)
    local i = M.slotIndexOf(shared, id)
    if i then
        M.slots(shared)[i] = 0
        M.syncSelected(shared)
    end
end

-- coloca no primeiro slot vazio (usado pelo "adicionar" da Crew). false = cheio.
function M.addFirstEmpty(shared, id)
    if not validId(id) or id == 0 or not isOwned(shared, id) then return false end
    if M.isPlaced(shared, id) then return true end
    local slots = M.slots(shared)
    for i = 1, M.MAX do
        if slots[i] == 0 then
            slots[i] = id
            M.syncSelected(shared)
            return true
        end
    end
    return false
end

function M.rowLabel(pos)
    if not validPosition(pos) then return nil end
    return BattleConfig.formationRows[BattleConfig.rowForSlot(pos)].label
end

function M.pairedPosition(pos)
    if not validPosition(pos) then return nil end
    return BattleConfig.pairedFormationSlot(pos)
end

-- Move o ocupante para a mesma coluna da outra linha. Se o destino estiver
-- ocupado, os dois personagens trocam de lugar em uma unica operacao.
function M.moveToOppositeRow(shared, pos)
    local paired = M.pairedPosition(pos)
    if not paired then return false end
    local slots = M.slots(shared)
    if slots[pos] == 0 then return false end
    slots[pos], slots[paired] = slots[paired], slots[pos]
    M.syncSelected(shared)
    return true, paired
end

function M.adjacentActiveId(shared, currentId, delta)
    local active = M.activeIds(shared)
    if #active == 0 then return nil end
    local currentIndex = 1
    for index, id in ipairs(active) do
        if id == currentId then currentIndex = index break end
    end
    local direction = (tonumber(delta) or 1) < 0 and -1 or 1
    local targetIndex = ((currentIndex - 1 + direction) % #active) + 1
    return active[targetIndex]
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "syncSelected")
PersistedActions.wrap(M, "place")
PersistedActions.wrap(M, "clear")
PersistedActions.wrap(M, "remove")
PersistedActions.wrap(M, "addFirstEmpty")
PersistedActions.wrap(M, "moveToOppositeRow")
return M
