test("inventory_transactions", function()
    local Actions = require("app.logic.InventoryActions")
    local saves = 0
    local shared = {
        inventory={ food_01=2, chest_test=1, xp_low=1 },
        playerCurrency={ coin=100, diamond=10, energy=20 },
        events={ taskProgress={} }, save=function() saves=saves+1 end,
    }
    local food = { key="food_01", category="Comida", price=500, currency="coin", staminaRestore=25 }
    local used, result = Actions.useDirect(shared, food)
    assert(used and result.kind == "stamina" and shared.inventory.food_01 == 1)
    assert(shared.playerCurrency.energy == 45 and saves == 1)

    local chest = { key="chest_test", category="Baús", price=10, currency="diamond" }
    local opened, reward = Actions.useDirect(shared, chest, function(low, high) return high end)
    assert(opened and reward.amount == 60 and shared.inventory.chest_test == 0)
    assert(shared.playerCurrency.diamond == 70 and shared.events.taskProgress.itemsOpened == 1)

    local xp = { key="xp_low", category="XP", price=500, currency="coin", xpValue=200 }
    local routed, reason = Actions.useDirect(shared, xp)
    assert(not routed and reason == "character_detail" and shared.inventory.xp_low == 1)

    local sold, sale = Actions.sell(shared, food)
    assert(sold and sale.amount == 250 and shared.inventory.food_01 == 0)
    assert(shared.playerCurrency.coin == 350)
    local empty, emptyReason = Actions.sell(shared, food)
    assert(not empty and emptyReason == "empty" and shared.inventory.food_01 == 0)
end)

test("equipment_progression", function()
    local Equipment = require("app.logic.Equipment")
    local EquipmentInstances = require("app.logic.EquipmentInstances")
    local Progression = require("app.logic.Progression")
    local previous = -1
    for tier = 0, Equipment.TIER_MAX do
        local value = Equipment.tierCoefficient(tier)
        assert(value >= previous)
        previous = value
    end
    local c = CharacterData.sampleRoster[1]
    local shared = { charProgress={}, characterShards={}, charEquip={}, equipment={} }
    Progression.addXp(shared, c.id, 1000000000)
    assert(Progression.get(shared, c.id).level == Progression.MAX_LEVEL)
    assert(Progression.addXp(shared, c.id, -100) == 0)
    assert(not Progression.useStone(shared, c.id, "invalid", 3))
    Progression.useStone(shared, c.id, "red", 3)
    assert(Progression.get(shared, c.id).hpB > 0)
    shared.characterShards[c.id] = 100000
    local upgrades = 0
    while true do
        local ok = Progression.starUp(shared, c)
        if not ok then break end
        upgrades = upgrades + 1
    end
    assert(upgrades >= 1 and Progression.totalStars(shared, c.id, c.stars) == Progression.MAX_STARS)
    local capped, _, capReason = Progression.starUp(shared, c)
    assert(not capped and capReason == "max")

    local items = require("app.items")
    local artifact
    for _, item in ipairs(items) do
        if item.category == "Artefatos" then artifact = item break end
    end
    assert(artifact, "catalogo sem artefato para testar migracao")
    local legacy = {
        inventory = { [artifact.key] = 2 },
        charEquip = { [c.id] = { [1] = artifact.key } },
        equipment = {
            Weapon={tier=5,awaken=0}, Armor={tier=4,awaken=0},
            Helmet={tier=3,awaken=0}, Boots={tier=2,awaken=0},
            Accessory={tier=1,awaken=0}, Ring={tier=0,awaken=0},
        },
        formation = { selectedIds = { c.id } },
        ownedCharacters = { c.id },
        playerCurrency = { coin = 1000000 },
        charProgress = {}, characterShards = {},
    }
    local legacyAccountBonus = CharacterData.getBonusCombatPower(
        Equipment.getTotalBonus(legacy.equipment))
    local basePower = Progression.charPower({
        inventory={}, charEquip={}, equipmentInstances={version=1,nextId=1,items={}},
        charProgress={}, characterShards={}, ownedCharacters={},
    }, c)
    assert(EquipmentInstances.migrate(legacy), "save antigo nao foi migrado")
    assert(legacy.equipment == nil and legacy.equipmentInstances.version == 1)
    local all = EquipmentInstances.all(legacy)
    assert(#all >= 7, "nenhum item antigo pode sumir na conversao")
    assert(Progression.teamPower(legacy, { c.id }) >= basePower + legacyAccountBonus,
        "poder total caiu apos absorver tiers antigos")

    local sameKey = {}
    for _, instance in ipairs(all) do
        if instance.key == artifact.key then sameKey[#sameKey + 1] = instance end
    end
    assert(#sameKey >= 2, "contagem fungivel nao virou instancias")
    sameKey[1].level, sameKey[2].level = 3, 9
    assert(sameKey[1].level ~= sameKey[2].level,
        "pecas da mesma chave precisam aceitar niveis diferentes")
    local targetSlot = EquipmentInstances.gearSlotIndex(artifact.gearSlot)
    local targetId = CharacterData.sampleRoster[2].id
    local originalLevel = sameKey[2].level
    assert(EquipmentInstances.equip(legacy, sameKey[2].id, targetId, targetSlot))
    assert(sameKey[2].owner == targetId and sameKey[2].level == originalLevel,
        "mover peca alterou o nivel")
    local beforeUpgrade = Progression.charPower(legacy, CharacterData.sampleRoster[2])
    assert(EquipmentInstances.upgrade(legacy, sameKey[2].id))
    local afterUpgrade = Progression.charPower(legacy, CharacterData.sampleRoster[2])
    assert(afterUpgrade > beforeUpgrade, "upgrade nao alterou o poder exibido")
end)

test("formation", function()
    local Formation = require("app.logic.Formation")
    local saves = 0
    local shared = { formation={selectedIds={}}, save=function() saves=saves+1 end }
    for i = 1, 6 do assert(Formation.addFirstEmpty(shared, i)) end
    assert(not Formation.addFirstEmpty(shared, 7))
    assert(Formation.count(shared) == 6)
    assert(Formation.isComplete(shared))
    assert(Formation.pairedPosition(1) == 4 and Formation.pairedPosition(6) == 3)
    assert(Formation.pairedPosition(0) == nil)
    local moved, destination = Formation.moveToOppositeRow(shared, 1)
    assert(moved and destination == 4, "nao moveu personagem para a outra linha")
    local swapped = Formation.slots(shared)
    assert(swapped[1] == 4 and swapped[4] == 1, "troca frente/retaguarda incorreta")
    assert(not Formation.moveToOppositeRow(shared, 0), "aceitou origem de linha invalida")
    Formation.remove(shared, 3)
    assert(Formation.count(shared) == 5 and saves >= 7)
    local ready, reason = Formation.validateForBattle(shared)
    assert(not ready and type(reason) == "string")
    assert(not Formation.place(shared, 0, 99))
    assert(not Formation.place(shared, 7, 99))
    assert(not Formation.clear(shared, -1))
    local guarded = { formation={selectedIds={}}, ownedCharacters={1}, save=function() end }
    assert(Formation.addFirstEmpty(guarded, 1))
    assert(not Formation.addFirstEmpty(guarded, 2))
    local variants = { formation={selectedIds={9,10}}, ownedCharacters={9,10}, save=function() end }
    assert(Formation.count(variants) == 2 and Formation.isPlaced(variants, 9))
    assert(Formation.addFirstEmpty(variants, 10))
    assert(Formation.count(variants) == 2 and Formation.isPlaced(variants, 10))
    local registry = require("app.characters.CharacterRegistry")
    local canonicalIds = {}
    for i = 1, 6 do canonicalIds[i] = registry.roster()[i].id end
    local canonical = { formation={selectedIds=canonicalIds}, ownedCharacters=canonicalIds }
    assert(Formation.validateForBattle(canonical, registry),
        "registro canonico nao validou formacao completa")
    local invalid = { formation={selectedIds={999999,1,2,3,4,5}} }
    assert(not Formation.validateForBattle(invalid, registry),
        "registro canonico aceitou personagem inexistente")
end)

test("lookup_indexes_and_formatting", function()
    -- Indices id->personagem e chave->item substituiram varreduras lineares em
    -- caminho quente. O que precisa continuar valendo e o CONTRATO: mesma
    -- resposta que a varredura daria, inclusive pra id/chave inexistente.
    local Progression = require("app.logic.Progression")
    for _, c in ipairs(CharacterData.sampleRoster) do
        local achado = CharacterData.getById(c.id)
        assert(achado ~= nil and achado.id == c.id, "getById perdeu o id " .. tostring(c.id))
    end
    assert(CharacterData.getById(-1) == nil, "getById devia devolver nil pra id inexistente")
    assert(CharacterData.getById(nil) == nil, "getById devia devolver nil pra id nil")

    local ITENS = require("app.items")
    local porChave = Progression.itemByKey()
    for _, it in ipairs(ITENS) do
        assert(porChave[it.key] == it, "indice de item divergiu em " .. tostring(it.key))
    end
    assert(porChave["__nao_existe__"] == nil)

    -- equipBonusPct: soma a % de cada artefato equipado, ignorando chave morta
    local alvo = CharacterData.sampleRoster[1]
    local primeiro
    for _, item in ipairs(ITENS) do
        if item.category == "Artefatos" then primeiro = item break end
    end
    assert(primeiro, "catalogo sem artefato")
    local shared = { charEquip = { [alvo.id] = { [1] = primeiro.key, [2] = "__morto__" } } }
    local esperado = Progression.EQUIP_PCT[primeiro.rarity] or 0.01
    local obtido = Progression.equipBonusPct(shared, alvo.id)
    assert(math.abs(obtido - esperado) < 1e-9,
        string.format("equipBonusPct=%.4f esperado=%.4f", obtido, esperado))
    assert(Progression.equipBonusPct({ charEquip = {} }, alvo.id) == 0)

    -- getTeamCombatPower some com id inexistente em vez de quebrar
    local p = CharacterData.getTeamCombatPower({ alvo.id, -999 }, 1)
    assert(p == CharacterData.getCombatPower(alvo, 1), "getTeamCombatPower divergiu")

    -- formatPower: abaixo de 1000 mostrava "0K"
    assert(CharacterData.formatPower(0) == "0", CharacterData.formatPower(0))
    assert(CharacterData.formatPower(999) == "999", CharacterData.formatPower(999))
    assert(CharacterData.formatPower(1500) == "1K", CharacterData.formatPower(1500))
    assert(CharacterData.formatPower(2500000) == "2.5M", CharacterData.formatPower(2500000))

    local ids = { CharacterData.sampleRoster[1].id, CharacterData.sampleRoster[2].id }
    local levelShared = { charProgress = {
        [ids[1]] = { level = 10 },
        [ids[2]] = { level = 20 },
    } }
    assert(Progression.teamLevel(levelShared, ids) == 15,
        "nivel medio da formacao divergiu")
    assert(Progression.teamLevel(levelShared, {}) == 0,
        "formacao vazia deve ter nivel zero")

    local SkillIcons = require("app.logic.SkillIcons")
    assert(SkillIcons.path(20018, "ultimate") == "skills/20018_ultimate.png")
    assert(SkillIcons.fallback("passive") == "roster_star_small.png")
end)
