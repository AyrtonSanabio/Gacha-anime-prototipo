test("status_controls_never_hidden_by_positive_buffs", function()
    local Presentation = require("app.logic.BattleStatusPresentation")
    local effects = {}
    for index = 1, 5 do effects[index] = { key = "buff", polarity = "positive", dur = 2 } end
    effects[6] = { key = "stun", polarity = "negative", dur = 1 }
    effects[7] = { key = "silence", polarity = "negative", dur = 2 }
    local summary = Presentation.summarize(effects, 4)
    assert(summary.stunned and summary.silenced)
    assert(summary.negativeCount == 2 and summary.positiveCount == 5)
    assert(summary.visible[1] == effects[6] and summary.visible[2] == effects[7])
    assert(summary.visible[3] == effects[1] and summary.hiddenCount == 3)
    assert(effects[1].key == "buff" and effects[6].key == "stun", "consulta nao reordena o estado real")
    summary = Presentation.summarize(effects, 1)
    assert(summary.stunned and summary.silenced and summary.hiddenCount == 6)
    summary = Presentation.summarize({}, 4)
    assert(not summary.stunned and summary.negativeCount == 0 and summary.hiddenCount == 0)
end)

test("preview_explains_controls_and_costs_without_spending", function()
    local Combat = require("app.logic.Combat")
    local Kits = require("app.logic.CharacterKits")
    local Effects = require("app.logic.Effects")
    local Preview = require("app.logic.BattlePreview")
    local a = Combat.makeRawUnit({ id = -1, name = "A", hp = 1000, team = "player", slot = 1 })
    local b = Combat.makeRawUnit({ id = -2, name = "B", hp = 1000, team = "enemy", slot = 1 })
    local battle = Combat.newBattle({ a }, { b })
    a.maxHp, a.hp = 1000, 100
    a.special = { devilContract = { value = true, turns = 99 } }
    local text = table.concat(Preview.actionWarnings(a, "ultimate"), "\n")
    assert(text:find("150 de vida", 1, true) and text:find("PERIGO", 1, true))
    assert(a.hp == 100 and a.special.devilContract.turns == 99)
    local status = table.concat(Preview.statusLines(a), "\n")
    assert(status:find("persistente", 1, true) and not status:find("true", 1, true))
    assert(not status:find("99 acao", 1, true))
    local canAct, reason = Kits.beforeAction(battle, a, "ultimate")
    assert(not canAct and reason == "contract" and a.hp == 0)

    a.hp, a.special = 1000, { giftTrap = { value = true, turns = 1 } }
    assert(table.concat(Preview.actionWarnings(a, "basic"), "\n"):find("120 de vida", 1, true))
    canAct = Kits.beforeAction(battle, a, "basic")
    assert(canAct and a.hp == 880 and a.special.giftTrap == nil)
    Effects.apply(a, "stun", { dur = 1 })
    text = Preview.actionText(battle, a, "basic", b)
    local warningPosition = text:find("ATENCAO", 1, true)
    local descriptionPosition = text:find(a.kit.basic.desc, 1, true)
    assert(warningPosition < descriptionPosition and a._fx[1].dur == 1)
    a.special = { devilContract = { value = true, turns = 99 } }
    assert(not table.concat(Preview.actionWarnings(a, "ultimate"), "\n"):find("cobra", 1, true),
        "atordoamento encerra a acao antes de cobrar o contrato")
    a._fx = {}
    a.special = { possessing = { value = true, turns = 1 }, giftTrap = { value = true, turns = 1 } }
    assert(not table.concat(Preview.actionWarnings(a, "basic"), "\n"):find("explode", 1, true),
        "mente fora do corpo encerra a acao antes do embrulho")
    a.special = { exhausted = { value = true, turns = 1 } }
    assert(table.concat(Preview.actionWarnings(a, "basic"), "\n"):find("Exausto", 1, true))
end)

test("choice_layout_keeps_text_and_buttons_separate", function()
    local Layout = require("app.logic.BattleChoiceLayout")
    for _, size in ipairs({ {960,640}, {1136,640}, {640,480}, {480,360}, {320,240} }) do
        for count = 0, 2 do
            local view = Layout.calculate({ width = size[1], height = size[2], left = 40, bottom = 12 }, count)
            local panel, body, cancel = view.panel, view.body, view.cancel
            assert(panel.x >= 40 and panel.y >= 12)
            assert(panel.x + panel.w <= 40 + size[1] and panel.y + panel.h <= 12 + size[2])
            assert(body.h > 0 and body.w > 0 and body.y + body.h < view.hint.y)
            assert(view.hint.y < view.title.top - view.title.h)
            assert(cancel.y - cancel.h/2 > panel.y)
            local previousTop = cancel.y + cancel.h/2
            for i = count, 1, -1 do
                local button = view.options[i]
                assert(button.y - button.h/2 > previousTop)
                previousTop = button.y + button.h/2
            end
            assert(previousTop < body.y)
        end
    end
end)

test("status_chip_count_and_icons_use_shared_model", function()
    local Model = require("app.logic.BattleStatusPresentation")
    assert(Model.chipValue({ value = true, dur = 99 }) == nil)
    assert(Model.chipValue({ value = false, dur = 2 }) == 2)
    assert(Model.chipValue({ value = 5, dur = 2 }) == 5)
    assert(Model.chipValue({ value = "burn" }) == nil)
    assert(Model.iconFor({ key = "shield" }) == "status_shield.png")
    assert(Model.iconFor({ key = "buff", stat = "defMagical" }) == "status_def_up.png")
    assert(Model.iconFor({ key = "buff", stat = "atk" }) == nil)
end)
