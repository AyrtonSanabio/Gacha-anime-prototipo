local Config = require("app.data.EquipmentInstanceConfig")
local LegacyEquipment = require("app.logic.Equipment")

local M = {}
M.config = Config
M.GEAR_SLOTS = Config.slots
M.GEAR_LABEL = {}
for _, slot in ipairs(Config.slots) do M.GEAR_LABEL[slot.key] = slot.label end

local _catalog
local function catalog()
    if _catalog then return _catalog end
    _catalog = { byKey = {}, firstBySlot = {} }
    for _, item in ipairs(require("app.items")) do
        _catalog.byKey[item.key] = item
        if item.category == "Artefatos" and item.gearSlot
            and not _catalog.firstBySlot[item.gearSlot] then
            _catalog.firstBySlot[item.gearSlot] = item
        end
    end
    return _catalog
end

function M.gearSlotIndex(gearSlot)
    for index, slot in ipairs(Config.slots) do
        if slot.key == gearSlot then return index end
    end
end

function M.itemFitsSlot(item, slotIndex)
    local slot = Config.slots[slotIndex]
    return slot and item and item.gearSlot == slot.key or false
end

local function state(shared)
    shared.equipmentInstances = type(shared.equipmentInstances) == "table"
        and shared.equipmentInstances or {}
    local equipment = shared.equipmentInstances
    equipment.version = tonumber(equipment.version) or 0
    equipment.nextId = math.max(1, math.floor(tonumber(equipment.nextId) or 1))
    equipment.items = type(equipment.items) == "table" and equipment.items or {}
    shared.charEquip = type(shared.charEquip) == "table" and shared.charEquip or {}
    shared.inventory = type(shared.inventory) == "table" and shared.inventory or {}
    return equipment
end

local function newInstance(shared, key, level, owner, legacyBonus)
    local equipment = state(shared)
    local id = "gear:" .. equipment.nextId
    equipment.nextId = equipment.nextId + 1
    equipment.items[id] = {
        id = id,
        key = key,
        level = math.max(1, math.min(Config.maxLevel, math.floor(tonumber(level) or 1))),
        owner = owner and tonumber(owner) or nil,
        legacyBonus = legacyBonus,
    }
    return equipment.items[id]
end

function M.get(shared, instanceId)
    return state(shared).items[tostring(instanceId or "")]
end

function M.itemFor(instance)
    return instance and catalog().byKey[instance.key] or nil
end

function M.upgradeCost(level)
    level = math.max(1, math.floor(tonumber(level) or 1))
    return math.floor(Config.upgrade.baseCoin * level ^ Config.upgrade.exponent)
end

function M.bonusPct(instance)
    local item = M.itemFor(instance)
    if not item then return 0 end
    local base = Config.rarityPct[item.rarity] or Config.rarityPct.Branco
    return base * (1 + (math.max(1, tonumber(instance.level) or 1) - 1) * Config.levelGrowth)
end

function M.characterBonus(shared, characterId)
    local result = { pct = 0, atk = 0, def = 0, hp = 0 }
    local equipped = shared.charEquip and shared.charEquip[characterId]
    if not equipped then return result end
    for _, instanceId in pairs(equipped) do
        local instance = M.get(shared, instanceId)
        if instance then
            result.pct = result.pct + M.bonusPct(instance)
            local legacy = instance.legacyBonus or {}
            result.atk = result.atk + (tonumber(legacy.atk) or 0)
            result.def = result.def + (tonumber(legacy.def) or 0)
            result.hp = result.hp + (tonumber(legacy.hp) or 0)
        end
    end
    return result
end

function M.all(shared)
    local out = {}
    for _, instance in pairs(state(shared).items) do out[#out + 1] = instance end
    table.sort(out, function(a, b)
        if (a.owner == nil) ~= (b.owner == nil) then return a.owner == nil end
        if a.level ~= b.level then return a.level > b.level end
        return a.id < b.id
    end)
    return out
end

function M.availableForSlot(shared, slotIndex)
    local out = {}
    for _, instance in ipairs(M.all(shared)) do
        if instance.owner == nil and M.itemFitsSlot(M.itemFor(instance), slotIndex) then
            out[#out + 1] = instance
        end
    end
    return out
end

function M.countByKey(shared, key)
    local count = 0
    for _, instance in pairs(state(shared).items) do
        if instance.key == key then count = count + 1 end
    end
    return count
end

local function clearReference(shared, instanceId)
    for charId, equipped in pairs(shared.charEquip or {}) do
        for slotIndex, currentId in pairs(equipped) do
            if currentId == instanceId then equipped[slotIndex] = nil end
        end
        if next(equipped) == nil then shared.charEquip[charId] = nil end
    end
end

function M.equip(shared, instanceId, characterId, slotIndex)
    local instance = M.get(shared, instanceId)
    local item = M.itemFor(instance)
    characterId = tonumber(characterId)
    if not instance or not characterId or not M.itemFitsSlot(item, slotIndex) then return false end
    clearReference(shared, instance.id)
    shared.charEquip[characterId] = shared.charEquip[characterId] or {}
    local displacedId = shared.charEquip[characterId][slotIndex]
    if displacedId and displacedId ~= instance.id then
        local displaced = M.get(shared, displacedId)
        if displaced then displaced.owner = nil end
    end
    shared.charEquip[characterId][slotIndex] = instance.id
    instance.owner = characterId
    return true, displacedId
end

function M.unequip(shared, instanceId)
    local instance = M.get(shared, instanceId)
    if not instance then return false end
    clearReference(shared, instance.id)
    instance.owner = nil
    return true
end

function M.upgrade(shared, instanceId)
    local instance = M.get(shared, instanceId)
    if not instance then return false, "not_found" end
    if instance.level >= Config.maxLevel then return false, "max" end
    local cost = M.upgradeCost(instance.level)
    local StateService = require("app.services.StateService")
    if not StateService.spendCurrency(shared, "coin", cost) then return false, "coin", cost end
    instance.level = instance.level + 1
    return true, instance.level, cost
end

function M.grant(shared, key, count)
    local item = catalog().byKey[key]
    count = math.max(0, math.floor(tonumber(count) or 1))
    if not item or item.category ~= "Artefatos" then return false end
    for _ = 1, count do newInstance(shared, key, 1) end
    return true
end

local function legacyFlat(slotName, slot)
    local raw = LegacyEquipment.getSlotBonus(slot)
    local stat = LegacyEquipment.SLOT_STAT[slotName]
    if stat == "hp" then return { hp = raw * 10 } end
    if stat == "def" then return { def = raw } end
    return { atk = raw }
end

local function ownerCandidates(shared)
    local out, seen = {}, {}
    local formation = shared.formation or {}
    for _, id in ipairs(formation.slots or formation.selectedIds or {}) do
        id = tonumber(id)
        if id and id ~= 0 and not seen[id] then out[#out + 1], seen[id] = id, true end
    end
    for _, id in ipairs(shared.ownedCharacters or {}) do
        id = tonumber(id)
        if id and not seen[id] then out[#out + 1], seen[id] = id, true end
    end
    return out
end

local function placeLegacyPiece(shared, slotName, oldSlot)
    if LegacyEquipment.getSlotBonus(oldSlot) <= 0 then return end
    local gearKey = Config.legacySlotToGear[slotName]
    local item = catalog().firstBySlot[gearKey]
    if not item then return end
    local slotIndex = M.gearSlotIndex(gearKey)
    local owners = ownerCandidates(shared)
    local owner
    for _, candidate in ipairs(owners) do
        if not (shared.charEquip[candidate] and shared.charEquip[candidate][slotIndex]) then
            owner = candidate
            break
        end
    end
    local inherited = legacyFlat(slotName, oldSlot)
    if owner then
        local instance = newInstance(shared, item.key, 1, nil, inherited)
        M.equip(shared, instance.id, owner, slotIndex)
        return
    end

    -- Se todos os donos possíveis já ocupam este slot, absorve o bônus na
    -- peça equipada em vez de criar poder sem dono. Assim até saves com uma
    -- única formação completamente equipada preservam o poder da conta.
    local fallbackOwner = owners[1]
    local equippedId = fallbackOwner and shared.charEquip[fallbackOwner]
        and shared.charEquip[fallbackOwner][slotIndex]
    local equipped = equippedId and M.get(shared, equippedId)
    if equipped then
        equipped.legacyBonus = equipped.legacyBonus or {}
        for stat, amount in pairs(inherited) do
            equipped.legacyBonus[stat] = (tonumber(equipped.legacyBonus[stat]) or 0) + amount
        end
        return
    end

    newInstance(shared, item.key, 1, nil, inherited)
end

local function migrateInventoryArtifacts(shared)
    local pending = {}
    for key, count in pairs(shared.inventory) do
        local item = catalog().byKey[key]
        if item and item.category == "Artefatos" and tonumber(count) and count > 0 then
            pending[#pending + 1] = { key = key, count = count }
        end
    end
    for _, entry in ipairs(pending) do
        M.grant(shared, entry.key, entry.count)
        shared.inventory[entry.key] = nil
    end
    return #pending > 0
end

-- Migração idempotente do inventário fungível, charEquip por chave e bônus de
-- conta. Toda peça antiga vira uma instância; o bônus de tier é carregado por
-- peças individuais equipadas, portanto shared.equipment pode ser aposentado.
function M.migrate(shared)
    local equipment = state(shared)
    local changed = false
    if equipment.version < Config.version then
        local oldEquip = shared.charEquip
        shared.charEquip = {}
        for charId, slots in pairs(oldEquip or {}) do
            for slotIndex, key in pairs(slots) do
                local item = catalog().byKey[key]
                if item and item.category == "Artefatos" then
                    local instance = newInstance(shared, key, 1)
                    local target = M.gearSlotIndex(item.gearSlot) or tonumber(slotIndex)
                    M.equip(shared, instance.id, tonumber(charId), target)
                end
            end
        end
        migrateInventoryArtifacts(shared)
        for slotName, slot in pairs(shared.equipment or {}) do
            if Config.legacySlotToGear[slotName] then placeLegacyPiece(shared, slotName, slot) end
        end
        shared.equipment = nil
        equipment.version = Config.version
        changed = true
    else
        -- Compras feitas por fluxos legados também são absorvidas sem exigir reboot.
        changed = migrateInventoryArtifacts(shared) or changed
    end
    return changed
end

return M
