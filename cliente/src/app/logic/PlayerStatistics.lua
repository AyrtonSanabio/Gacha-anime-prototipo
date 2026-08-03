-- Estatisticas persistentes da conta. Este modulo acumula fatos; cenas apenas
-- consomem snapshots prontos e nao conhecem as regras de gravacao.
local M = {}

M.VERSION = 1
M.RESOURCE_KEYS = { "coin", "diamond", "energy", "food" }

local function nonNegativeInteger(value)
    return math.max(0, math.floor(tonumber(value) or 0))
end

local function ensureTable(parent, key)
    if type(parent[key]) == "table" then return parent[key], false end
    parent[key] = {}
    return parent[key], true
end

local function ensureNumber(parent, key, default)
    local value = tonumber(parent[key])
    if value ~= nil and value >= 0 then
        parent[key] = math.floor(value)
        return false
    end
    parent[key] = default or 0
    return true
end

function M.defaultState()
    return {
        version = M.VERSION,
        trackingStartedAt = 0,
        legacySeeded = false,
        resourcesSpent = { coin = 0, diamond = 0, energy = 0, food = 0 },
        battles = {
            total = 0,
            recorded = 0,
            wins = 0,
            losses = 0,
            totalTeamDamage = 0,
            longestRounds = 0,
            currentWinStreak = 0,
            longestWinStreak = 0,
            largestHit = { damage = 0, characterId = 0 },
            characters = {},
        },
    }
end

-- seedLegacy preserva os poucos contadores que ja existiam antes deste modulo.
-- Moedas, diamantes e comida nao tinham historico; eles comecam em zero.
function M.migrate(state, options)
    assert(type(state) == "table", "estado ausente")
    options = options or {}
    local changed = false
    local stats
    stats, changed = ensureTable(state, "statistics")

    if stats.version ~= M.VERSION then
        stats.version = M.VERSION
        changed = true
    end
    if nonNegativeInteger(stats.trackingStartedAt) == 0 then
        stats.trackingStartedAt = nonNegativeInteger(options.now or os.time())
        changed = true
    end

    local resources, createdResources = ensureTable(stats, "resourcesSpent")
    changed = changed or createdResources
    for _, key in ipairs(M.RESOURCE_KEYS) do
        changed = ensureNumber(resources, key, 0) or changed
    end

    local battles, createdBattles = ensureTable(stats, "battles")
    changed = changed or createdBattles
    for _, key in ipairs({
        "total", "recorded", "wins", "losses", "totalTeamDamage",
        "longestRounds", "currentWinStreak", "longestWinStreak",
    }) do
        changed = ensureNumber(battles, key, 0) or changed
    end
    local largestHit, createdLargestHit = ensureTable(battles, "largestHit")
    changed = changed or createdLargestHit
    changed = ensureNumber(largestHit, "damage", 0) or changed
    changed = ensureNumber(largestHit, "characterId", 0) or changed
    local _, createdCharacters = ensureTable(battles, "characters")
    changed = changed or createdCharacters

    if options.seedLegacy and stats.legacySeeded ~= true then
        local progress = state.events and state.events.taskProgress or {}
        battles.total = math.max(battles.total, nonNegativeInteger(progress.battlesFought))
        resources.energy = math.max(resources.energy, nonNegativeInteger(progress.energySpent))
        stats.legacySeeded = true
        changed = true
    elseif stats.legacySeeded == nil then
        stats.legacySeeded = false
        changed = true
    end

    return changed
end

function M.recordResourceSpent(state, resource, amount)
    amount = nonNegativeInteger(amount)
    if amount <= 0 then return 0 end
    M.migrate(state)
    local resources = state.statistics.resourcesSpent
    if resources[resource] == nil then return 0 end
    resources[resource] = nonNegativeInteger(resources[resource]) + amount
    return resources[resource]
end

local function characterBattleEntry(battles, id)
    local key = tostring(nonNegativeInteger(id))
    local entry = battles.characters[key]
    if type(entry) ~= "table" then
        entry = { battles = 0, damageDealt = 0, damageReceived = 0 }
        battles.characters[key] = entry
    end
    entry.battles = nonNegativeInteger(entry.battles)
    entry.damageDealt = nonNegativeInteger(entry.damageDealt)
    entry.damageReceived = nonNegativeInteger(entry.damageReceived)
    return entry
end

function M.recordBattle(state, report, playerWon, rounds)
    M.migrate(state)
    local battles = state.statistics.battles
    battles.total = nonNegativeInteger(battles.total) + 1
    battles.recorded = nonNegativeInteger(battles.recorded) + 1
    battles.longestRounds = math.max(nonNegativeInteger(battles.longestRounds),
        nonNegativeInteger(rounds))

    if playerWon then
        battles.wins = nonNegativeInteger(battles.wins) + 1
        battles.currentWinStreak = nonNegativeInteger(battles.currentWinStreak) + 1
        battles.longestWinStreak = math.max(nonNegativeInteger(battles.longestWinStreak),
            battles.currentWinStreak)
    else
        battles.losses = nonNegativeInteger(battles.losses) + 1
        battles.currentWinStreak = 0
    end

    local teamDamage = 0
    for _, row in ipairs((report and report.player) or {}) do
        local entry = characterBattleEntry(battles, row.id)
        local dealt = nonNegativeInteger(row.damageDealt)
        local received = nonNegativeInteger(row.damageReceived)
        entry.battles = entry.battles + 1
        entry.damageDealt = entry.damageDealt + dealt
        entry.damageReceived = entry.damageReceived + received
        teamDamage = teamDamage + dealt
    end
    battles.totalTeamDamage = nonNegativeInteger(battles.totalTeamDamage) + teamDamage

    local maxHit = report and report.maxHit
    if maxHit and maxHit.team == "player"
        and nonNegativeInteger(maxHit.damage) > nonNegativeInteger(battles.largestHit.damage) then
        battles.largestHit.damage = nonNegativeInteger(maxHit.damage)
        battles.largestHit.characterId = nonNegativeInteger(maxHit.characterId)
    end
    return battles
end

local function identityFor(registry, id)
    if registry and type(registry.identity) == "function" then
        return registry.identity(id)
    end
    return nil
end

local function sortedCollectionCounts(counts, order)
    local rows, seen = {}, {}
    for _, key in ipairs(order or {}) do
        if not seen[key] then
            rows[#rows + 1] = { label = key, count = nonNegativeInteger(counts[key]) }
            seen[key] = true
        end
    end
    local remaining = {}
    for key in pairs(counts) do
        if not seen[key] then remaining[#remaining + 1] = key end
    end
    table.sort(remaining)
    for _, key in ipairs(remaining) do
        rows[#rows + 1] = { label = key, count = nonNegativeInteger(counts[key]) }
    end
    return rows
end

local function collectionSnapshot(state, registry)
    local rarityCounts, animeCounts = {}, {}
    local rarityOrder, rarityCodes = {}, {}
    local animeOrder = {}

    if registry and type(registry.roster) == "function" then
        for _, character in ipairs(registry.roster()) do
            local rarity = tostring(character.rarityName or "Sem raridade")
            local code = tonumber(character.rarityCode) or 999
            if rarityCodes[rarity] == nil or code < rarityCodes[rarity] then
                rarityCodes[rarity] = code
            end
        end
        for rarity in pairs(rarityCodes) do rarityOrder[#rarityOrder + 1] = rarity end
        table.sort(rarityOrder, function(a, b)
            if rarityCodes[a] == rarityCodes[b] then return a < b end
            return rarityCodes[a] < rarityCodes[b]
        end)
    end
    if registry and type(registry.animes) == "function" then
        for _, anime in ipairs(registry.animes()) do
            animeOrder[#animeOrder + 1] = anime.name
            animeCounts[anime.name] = 0
        end
    end

    local total = 0
    for _, id in ipairs(state.ownedCharacters or {}) do
        local character = identityFor(registry, id)
        if character then
            total = total + 1
            local rarity = tostring(character.rarityName or "Sem raridade")
            local anime = tostring(character.anime or "Sem anime")
            rarityCounts[rarity] = nonNegativeInteger(rarityCounts[rarity]) + 1
            animeCounts[anime] = nonNegativeInteger(animeCounts[anime]) + 1
        end
    end
    return {
        total = total,
        byRarity = sortedCollectionCounts(rarityCounts, rarityOrder),
        byAnime = sortedCollectionCounts(animeCounts, animeOrder),
    }
end

local function damageLeader(battles, registry, field)
    local best
    for id, row in pairs(battles.characters or {}) do
        local participated = nonNegativeInteger(row.battles)
        if participated > 0 then
            local average = nonNegativeInteger(row[field]) / participated
            local numericId = nonNegativeInteger(id)
            if not best or average > best.average
                or (average == best.average and numericId < best.id) then
                local character = identityFor(registry, numericId)
                best = {
                    id = numericId,
                    name = character and character.name or ("ID " .. numericId),
                    average = math.floor(average + 0.5),
                }
            end
        end
    end
    return best
end

function M.dashboard(state, registry, now)
    M.migrate(state, { now = now })
    local stats = state.statistics
    local battles = stats.battles
    local largestId = nonNegativeInteger(battles.largestHit.characterId)
    local largestCharacter = identityFor(registry, largestId)
    local recorded = nonNegativeInteger(battles.recorded)
    local resources = {}
    for _, key in ipairs(M.RESOURCE_KEYS) do
        resources[key] = nonNegativeInteger(stats.resourcesSpent[key])
    end

    return {
        trackingStartedAt = nonNegativeInteger(stats.trackingStartedAt),
        accountDays = math.max(0, math.floor(((now or os.time())
            - nonNegativeInteger(state.accountCreatedAt or now or os.time())) / 86400)),
        battlesFought = nonNegativeInteger(battles.total),
        worldBossDamage = nonNegativeInteger(state.worldBoss and state.worldBoss.totalDamage),
        resourcesSpent = resources,
        collection = collectionSnapshot(state, registry),
        battle = {
            hasData = recorded > 0,
            recorded = recorded,
            wins = nonNegativeInteger(battles.wins),
            losses = nonNegativeInteger(battles.losses),
            averageTeamDamage = recorded > 0
                and math.floor(nonNegativeInteger(battles.totalTeamDamage) / recorded + 0.5) or 0,
            topDamageDealer = damageLeader(battles, registry, "damageDealt"),
            topDamageReceiver = damageLeader(battles, registry, "damageReceived"),
            largestHit = {
                damage = nonNegativeInteger(battles.largestHit.damage),
                characterId = largestId,
                characterName = largestCharacter and largestCharacter.name or nil,
            },
            longestRounds = nonNegativeInteger(battles.longestRounds),
            longestWinStreak = nonNegativeInteger(battles.longestWinStreak),
        },
    }
end

return M
