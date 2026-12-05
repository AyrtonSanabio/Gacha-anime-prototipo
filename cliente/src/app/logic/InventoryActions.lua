-- Acoes transacionais da mochila, separadas da view para serem testaveis.
local M = {}

local CHARACTER_DETAIL_CATEGORIES = { XP = true, Pedras = true, Artefatos = true }

local function ownedCount(shared, item)
    shared.inventory = shared.inventory or {}
    return math.max(0, math.floor(tonumber(shared.inventory[item.key]) or 0))
end

local function persist(shared)
    if type(shared.save) == "function" then shared.save() end
end

local function validItem(item)
    return type(item) == "table" and type(item.key) == "string" and item.key ~= ""
end

function M.sell(shared, item)
    if not validItem(item) then return false, "invalid_item" end
    local count = ownedCount(shared, item)
    if count <= 0 then return false, "empty" end
    local currency = item.currency
    if currency ~= "coin" and currency ~= "diamond" then return false, "invalid_currency" end

    shared.playerCurrency = shared.playerCurrency or {}
    local value = math.max(0, math.floor((tonumber(item.price) or 0) * 0.5))
    shared.inventory[item.key] = count - 1
    shared.playerCurrency[currency] = math.max(0, tonumber(shared.playerCurrency[currency]) or 0) + value
    persist(shared)
    return true, { kind = "sold", amount = value, currency = currency, remaining = count - 1 }
end

function M.useDirect(shared, item, randomInteger)
    if not validItem(item) then return false, "invalid_item" end
    local count = ownedCount(shared, item)
    if count <= 0 then return false, "empty" end
    if CHARACTER_DETAIL_CATEGORIES[item.category] then return false, "character_detail" end

    if item.category == "Baús" then
        local currency = item.currency
        if currency ~= "coin" and currency ~= "diamond" then return false, "invalid_currency" end
        local base = math.max(1, math.floor(tonumber(item.price) or 1))
        local low, high = base * 3, base * 6
        local reward = randomInteger and randomInteger(low, high) or math.random(low, high)
        reward = math.max(low, math.min(high, math.floor(tonumber(reward) or low)))

        shared.playerCurrency = shared.playerCurrency or {}
        shared.events = shared.events or {}
        shared.events.taskProgress = shared.events.taskProgress or {}
        shared.inventory[item.key] = count - 1
        shared.playerCurrency[currency] = math.max(0, tonumber(shared.playerCurrency[currency]) or 0) + reward
        shared.events.taskProgress.itemsOpened = math.max(0,
            math.floor(tonumber(shared.events.taskProgress.itemsOpened) or 0)) + 1
        persist(shared)
        return true, { kind = "chest", amount = reward, currency = currency, remaining = count - 1 }
    end

    local stamina = tonumber(item.staminaRestore)
    if stamina and stamina > 0 then
        shared.playerCurrency = shared.playerCurrency or {}
        shared.inventory[item.key] = count - 1
        shared.playerCurrency.energy = math.max(0, tonumber(shared.playerCurrency.energy) or 0) + stamina
        persist(shared)
        return true, { kind = "stamina", amount = stamina, remaining = count - 1 }
    end

    return false, "unsupported"
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "sell")
PersistedActions.wrap(M, "useDirect")
return M
