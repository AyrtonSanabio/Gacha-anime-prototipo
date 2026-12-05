test("player_can_hold_ultimate", function()
    local Combat = require("app.logic.Combat")
    local Effects = require("app.logic.Effects")
    local function fixture()
        local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 10000, atk = 10, team = "player", slot = 1 })
        local b = Combat.makeRawUnit({ id = -2, name = "B", hp = 10000, atk = 10, team = "enemy", slot = 1 })
        local battle = Combat.newBattle({ a }, { b })
        a.sp = a.maxSp
        return battle, a, b
    end
    local battle, a, b = fixture()
    local actions = Combat.playerActions(battle, a)
    assert(actions[1] == "ultimate" and actions[2] == "basic")
    assert(a.sp == a.maxSp and a.charge == 0 and b.hp == b.maxHp)
    assert(Combat.decideAction(battle, a) == "ultimate", "IA preserva a prioridade da ultimate")
    local event = Combat.unitTurn(battle, a, actions[2], b)
    assert(event.action == "basic" and a.sp == a.maxSp, "guardar nao gasta SP")
    a.charge = a.maxCharge
    actions = Combat.playerActions(battle, a)
    assert(actions[2] == "charged")
    event = Combat.unitTurn(battle, a, actions[2], b)
    assert(event.action == "charged" and a.charge == 0 and a.sp == a.maxSp)
    event = Combat.unitTurn(battle, a, "ultimate", b)
    assert(event.action == "ultimate" and a.sp == 0)

    battle, a, b = fixture()
    Effects.apply(a, "silence", { dur = 2 })
    assert(#Combat.playerActions(battle, a) == 1 and Combat.playerActions(battle, a)[1] == "basic")
    a._fx = {}
    a.special = { basicOnly = { turns = 2 } }
    assert(#Combat.playerActions(battle, a) == 1 and Combat.playerActions(battle, a)[1] == "basic")
    a.hp = 0
    assert(#Combat.playerActions(battle, a) == 0)
end)
