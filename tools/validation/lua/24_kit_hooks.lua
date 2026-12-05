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

test("character_team_reactions_keep_stacks_and_fall_order", function()
    local Reactions = require("app.characters.CharacterTeamReactions")
    local carnival = { id = 20093, hp = 1000, maxHp = 1000, team = "player", slot = 1 }
    local fallen = { id = -1, hp = 0, maxHp = 1000, team = "enemy", slot = 1 }
    local battle = { player = { carnival }, enemy = { fallen }, round = 1 }
    for _ = 1, 3 do Reactions.afterAction(battle) end
    assert(carnival.special.hype.value == 3 and carnival.special.hypeBonus.value == 1)
    assert(fallen.special.fellAt == 1 and battle._fallOrder == 1,
        "mesma queda nao pode ser contada novamente")
end)
