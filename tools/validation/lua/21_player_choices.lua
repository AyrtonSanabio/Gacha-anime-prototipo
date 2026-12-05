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

test("battle_preview_is_read_only", function()
    local Combat = require("app.logic.Combat")
    local Effects = require("app.logic.Effects")
    local Preview = require("app.logic.BattlePreview")
    local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 10000, team = "player", slot = 1 })
    local b = Combat.makeRawUnit({ id = -2, name = "B", hp = 10000, team = "enemy", slot = 1 })
    local battle = Combat.newBattle({ a }, { b })
    Effects.apply(a, "silence", { dur = 2 })
    a.special = { debt = { value = 3 } }
    local originalRandom = math.random
    math.random = function() error("previa nao pode usar RNG") end
    local ok, err = pcall(function()
        local text = Preview.actionText(battle, a, "basic", b)
        assert(text:find("Nao gasta o SP", 1, true) and text:find("Alvo escolhido: B", 1, true))
        local details = Preview.details(a)
        assert(details:find("2 acao", 1, true) and details:find("valor: 3", 1, true))
        assert(details:find("Nao pode usar ultimate", 1, true))
    end)
    math.random = originalRandom
    assert(ok, err)
    assert(a._fx[1].dur == 2 and a.special.debt.value == 3 and b.hp == b.maxHp)
end)

test("battle_selection_cancel_and_confirm", function()
    local Combat = require("app.logic.Combat")
    local Selection = require("app.battle.BattleSelection")
    local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 10000, team = "player", slot = 1 })
    local b = Combat.makeRawUnit({ id = -2, name = "B", hp = 10000, team = "enemy", slot = 1 })
    local battle = Combat.newBattle({ a }, { b })
    a.sp = a.maxSp
    local acted = {}
    local s = Selection.new(battle, acted)
    assert(not s:selectActor(b) and not s:selectAction("ultimate"))
    assert(s:selectActor(a) and not s:selectAction("invalida"))
    assert(s:selectAction("basic") and s:needsTarget())
    assert(not s:selectTarget(a) and s:confirm() == nil)
    assert(s:selectTarget(b))
    s:cancel()
    assert(not acted[1] and a.sp == a.maxSp and s:confirm() == nil)
    assert(s:selectActor(a) and s:selectAction("basic") and s:selectTarget(b))
    b.hp = 0
    assert(s:confirm() == nil and not acted[1])
    b.hp = b.maxHp
    local plan = s:confirm()
    assert(plan.actor == a and plan.target == b and plan.action == "basic")
    assert(acted[1] and s:confirm() == nil and not s:selectActor(a))
    assert(a.sp == a.maxSp and b.hp == b.maxHp, "confirmar entrega um plano; nao resolve combate")
end)
