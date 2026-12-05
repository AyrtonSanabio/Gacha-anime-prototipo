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

test("inspection_preserves_pause_and_resumes_once", function()
    local Inspection = require("app.battle.BattleInspection")
    local paused, panel, resumed = false, nil, 0
    local inspector = Inspection.new({
        isPaused = function() return paused end,
        setPaused = function(value) paused = value end,
        showPanel = function(value) panel = value end,
        resume = function() resumed = resumed + 1 end,
    })
    assert(inspector:show("Dados", "Estados") and paused)
    assert(not inspector:show("Duplicado", ""))
    panel.onCancel()
    panel.onCancel()
    assert(not paused and resumed == 1)
    paused = true
    assert(inspector:show("Pausado", "Estados"))
    panel.onCancel()
    assert(paused and resumed == 1, "fechar consulta nao desfaz pausa manual")
end)

test("player_target_policy_matches_forced_and_random_targets", function()
    local Combat = require("app.logic.Combat")
    local Preview = require("app.logic.BattlePreview")
    local Selection = require("app.battle.BattleSelection")
    local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 1000, team = "player", slot = 1 })
    local ally = Combat.makeRawUnit({ id = -3, name = "Aliado", hp = 1000, team = "player", slot = 2 })
    local b = Combat.makeRawUnit({ id = 20132, name = "Provocador", hp = 1000, team = "enemy", slot = 1 })
    local battle = Combat.newBattle({ a, ally }, { b })
    b.special.warMachine = { value = true, turns = 2 }
    local policy = Combat.playerTargetPolicy(battle, a, "basic")
    assert(not policy.needsChoice and policy.targets[1] == b)
    local s = Selection.new(battle, {})
    assert(s:selectActor(a) and s:selectAction("basic") and not s:needsTarget())
    local plan = s:confirm()
    assert(plan.action == "basic" and plan.target == nil)
    assert(Preview.actionText(battle, a, "basic"):find("Alvo imposto", 1, true))
    b.special.warMachine = nil
    a.special.confused = { value = true, turns = 2 }
    local originalRandom = math.random
    math.random = function() error("consulta sorteou um alvo") end
    local ok, err = pcall(function()
        policy = Combat.playerTargetPolicy(battle, a, "basic")
        assert(not policy.needsChoice and policy.targets[1] == ally)
        assert(Preview.actionText(battle, a, "basic"):find("sera sorteado", 1, true))
    end)
    math.random = originalRandom
    assert(ok, err)
end)

test("choice_controller_direct_attack_without_popups", function()
    local Combat = require("app.logic.Combat")
    local Selection = require("app.battle.BattleSelection")
    local Controller = require("app.battle.BattleChoiceController")
    local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 10000, team = "player", slot = 1 })
    local b = Combat.makeRawUnit({ id = -2, name = "B", hp = 10000, team = "enemy", slot = 1 })
    local battle = Combat.newBattle({ a }, { b })
    local acted, accept, plan, blocked, commits = {}, nil, nil, false, 0
    local ctx = { battle = battle, selection = Selection.new(battle, acted),
        isBlocked = function() return blocked end,
        showPanel = function() error("ataque nao pode abrir popup") end,
        chooseTarget = function(unit, callback) assert(unit == a); accept = callback end,
        commit = function(value) plan = value; commits = commits + 1 end,
        restart = function() error("fluxo valido nao deve reiniciar") end }
    local controller = Controller.new(ctx)
    a.sp = a.maxSp
    controller:selectActor(a)
    assert(accept and plan == nil and not acted[1], "toque no atacante vai direto ao alvo")
    accept(a)
    assert(plan == nil and not acted[1], "alvo invalido nao gasta turno")
    ctx.selection:cancel()
    assert(a.sp == a.maxSp and not acted[1], "cancelar antes do alvo nao gasta recursos")
    controller:selectActor(a)
    blocked = true
    accept(b)
    assert(plan == nil and not acted[1])
    blocked = false
    accept(b)
    assert(plan.actor == a and plan.target == b and plan.action == "ultimate" and acted[1])
    assert(commits == 1, "toque no alvo executa sem confirmacao adicional")
    accept(b)
    assert(commits == 1, "callback repetido nao duplica a acao")

    acted, plan, accept = {}, nil, nil
    ctx.selection = Selection.new(battle, acted)
    ctx.autoPlay = true
    controller = Controller.new(ctx)
    controller:selectActor(a)
    assert(plan.action == "ultimate" and acted[1])

    acted, plan, accept = {}, nil, nil
    a.kit.ultimate = { cat = "heal", name = "Cura", desc = "Cura um aliado." }
    ctx.selection = Selection.new(battle, acted)
    ctx.autoPlay = false
    controller = Controller.new(ctx)
    controller:selectActor(a)
    assert(plan.action == "ultimate" and plan.target == nil and acted[1] and accept == nil,
        "suporte executa no toque do personagem, como antes")

    acted, plan, accept = {}, nil, nil
    a.sp, a.charge = 0, a.maxCharge
    ctx.selection = Selection.new(battle, acted)
    controller = Controller.new(ctx)
    controller:selectActor(a)
    accept(b)
    assert(plan.action == "charged", "carregado continua automatico quando pronto")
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
