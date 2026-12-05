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
