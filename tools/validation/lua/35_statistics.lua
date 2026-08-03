test("player_statistics_migration_and_aggregation", function()
    local Statistics = require("app.logic.PlayerStatistics")
    local now = 2000000
    local old = {
        accountCreatedAt = now - 3 * 86400,
        events = { taskProgress = { battlesFought = 7, energySpent = 45 } },
        worldBoss = { totalDamage = 123456 },
        ownedCharacters = {},
    }
    assert(Statistics.migrate(old, { seedLegacy = true, now = now }))
    assert(old.statistics.version == Statistics.VERSION)
    assert(old.statistics.battles.total == 7)
    assert(old.statistics.resourcesSpent.energy == 45)
    assert(old.statistics.resourcesSpent.coin == 0)
    assert(not Statistics.migrate(old, { seedLegacy = true, now = now }),
        "migracao deveria ser idempotente")

    assert(Statistics.recordResourceSpent(old, "diamond", 25) == 25)
    assert(Statistics.recordResourceSpent(old, "invalid", 10) == 0)
    local StateService = require("app.services.StateService")
    old.playerCurrency = { coin = 100, diamond = 100, energy = 100, food = 10 }
    assert(StateService.spendCurrency(old, "coin", 30))
    assert(old.playerCurrency.coin == 70 and old.statistics.resourcesSpent.coin == 30)
    assert(not StateService.spendCurrency(old, "food", 20))
    assert(old.statistics.resourcesSpent.food == 0)
    Statistics.recordBattle(old, {
        player = {
            { id = 11, damageDealt = 1200, damageReceived = 300 },
            { id = 12, damageDealt = 800, damageReceived = 900 },
        },
        maxHit = { team = "player", characterId = 11, damage = 700 },
    }, true, 9)
    Statistics.recordBattle(old, {
        player = {
            { id = 11, damageDealt = 600, damageReceived = 500 },
            { id = 12, damageDealt = 1400, damageReceived = 200 },
        },
        maxHit = { team = "player", characterId = 12, damage = 900 },
    }, false, 12)

    local identities = {
        [11] = { id = 11, name = "Onze", rarityName = "Azul", rarityCode = 2, anime = "A" },
        [12] = { id = 12, name = "Doze", rarityName = "Roxo", rarityCode = 3, anime = "B" },
    }
    old.ownedCharacters = { 11, 12 }
    local registry = {
        identity = function(id) return identities[id] end,
        roster = function() return { identities[11], identities[12] } end,
        animes = function() return { { name = "A" }, { name = "B" } } end,
    }
    local dashboard = Statistics.dashboard(old, registry, now)
    assert(dashboard.accountDays == 3 and dashboard.worldBossDamage == 123456)
    assert(dashboard.collection.total == 2)
    assert(dashboard.battle.hasData and dashboard.battle.recorded == 2)
    assert(dashboard.battle.wins == 1 and dashboard.battle.losses == 1)
    assert(dashboard.battle.averageTeamDamage == 2000)
    assert(dashboard.battle.longestRounds == 12 and dashboard.battle.longestWinStreak == 1)
    assert(dashboard.battle.largestHit.damage == 900
        and dashboard.battle.largestHit.characterId == 12)
end)
