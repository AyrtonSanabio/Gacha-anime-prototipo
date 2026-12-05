test("battle_result_once_per_battle", function()
    local Service = require("app.services.BattleResultService")
    local saves = 0
    local shared = { playerCurrency = { coin = 0 }, save = function() saves = saves + 1 end }
    local service = Service.new()
    local report = { player = {}, enemy = {} }
    local result = service:finish(shared, { mode = "quick" }, {}, true, 3, report)
    assert(result.playerWon and result.report == report and shared.playerCurrency.coin == 650)
    assert(saves == 1 and shared.events.taskProgress.battlesFought == 1)
    assert(shared.statistics.battles.wins == 1)
    assert(service:finish(shared, {}, {}, false, 4, report) == result)
    assert(saves == 1 and shared.playerCurrency.coin == 650 and shared.statistics.battles.total == 1)

    result = Service.new():finish(shared, { mode = "friend", friendName = "Teste" }, {}, true, 2, report)
    assert(require("app.battle.BattleResultPresenter").text(result.outcome):find("Teste", 1, true) and shared.playerCurrency.coin == 650)
    result = Service.new():finish(shared, { mode = "quick" }, {}, false, 2, report)
    assert(not result.playerWon and shared.playerCurrency.coin == 650)
    assert(shared.statistics.battles.losses == 1 and saves == 3)

    shared.arena = { date = os.date("%Y-%m-%d"), attemptsToday = 0, rank = 5000 }
    local arena = Service.new()
    arena:finish(shared, { mode = "arena" }, {}, false, 1, report)
    arena:finish(shared, { mode = "arena" }, {}, false, 1, report)
    assert(shared.arena.attemptsToday == 1 and saves == 4)
end)
