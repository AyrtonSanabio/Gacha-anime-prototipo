test("character_turn_hooks_keep_lifecycle", function()
    local Kits = require("app.logic.CharacterKits")
    local a = { id = 20095, hp = 1000, maxHp = 1000, sp = 0, maxSp = 100,
        special = { basicOnly = { turns = 2, value = true } } }
    Kits.tickUnit(a)
    assert(a.special.clones.value == 1 and a.special.basicOnly.turns == 1)
    Kits.tickUnit(a)
    assert(a.special.clones.value == 2 and a.special.basicOnly == nil)
    Kits.tickUnit(a)
    Kits.tickUnit(a)
    assert(a.special.clones.value == 3, "clones preservam o teto")
    local b = { id = -1, hp = 500, maxHp = 1000,
        special = { guardianFortress = { turns = 1, damageReceived = 100 } } }
    Kits.tickUnit(b)
    assert(b.hp == 530 and b._shield == 150 and b._shieldTurns == 2)
    assert(b.special.guardianFortress == nil)
end)
