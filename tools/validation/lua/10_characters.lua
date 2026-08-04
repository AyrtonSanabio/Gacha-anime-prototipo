test("roster_schema", function()
    local ids = {}
    local validClass = { tank=true, atk=true, skill=true, assassino=true, suporte=true }
    assert(#CharacterData.sampleRoster > 0)
    for _, c in ipairs(CharacterData.sampleRoster) do
        assert(type(c.id) == "number" and not ids[c.id], "id duplicado " .. tostring(c.id))
        ids[c.id] = true
        assert(type(c.name) == "string" and c.name ~= "")
        assert(c.rarityCode >= 0 and c.rarityCode <= 3)
        assert(validClass[c.charType], "classe inválida em " .. tostring(c.id))
        assert(c.hpBase > 0 and c.atkBase > 0 and c.defPhysicalBase >= 0)
        assert(c.critRateBase >= 0 and c.critRateBase <= 1)
        assert(type(c.portrait) == "string" and type(c.fullbody) == "string")
        assert(ArtBounds[c.portrait], "sem limites alfa: " .. c.portrait)
        assert(ArtBounds[c.fullbody], "sem limites alfa: " .. c.fullbody)
        local kit = Skills.kitFor(c)
        for _, key in ipairs({ "basic", "charged", "ultimate", "passive" }) do
            local skill = kit[key]
            assert(type(skill.name) == "string" and skill.name ~= "",
                "skill sem nome: " .. tostring(c.id) .. "/" .. key)
            assert(type(skill.desc) == "string" and skill.desc ~= "",
                "skill sem descricao: " .. tostring(c.id) .. "/" .. key)
        end
    end
end)

test("new_tank_kits", function()
    local Combat = require("app.logic.Combat")

    local whitebeard = Combat.makeRawUnit({ id=20130, name="Barba Branca", slot=1,
        team="player", type="tank", hp=15000, atk=2500, defPhysical=900, defMagical=850 })
    local ally = Combat.makeRawUnit({ id=9001, name="Aliado", slot=2,
        team="player", type="atk", hp=10000, atk=2000, defPhysical=500, defMagical=500 })
    local enemy = Combat.makeRawUnit({ id=9002, name="Inimigo", slot=1,
        team="enemy", type="atk", hp=12000, atk=3000, defPhysical=500, defMagical=500 })
    local battle = Combat.newBattle({ whitebeard, ally }, { enemy })
    ally.hp = math.floor(ally.maxHp * .50)
    Combat.resolveAction(battle, whitebeard, "basic", enemy)
    local allyBefore, guardianBefore = ally.hp, whitebeard.hp
    local redirected = Combat.strike(enemy, ally, 100, false,
        { battle=battle, action="basic", actionToken={} })
    assert(redirected.redirectedTo == whitebeard.name and whitebeard.hp < guardianBefore,
        "Guardiao Absoluto nao recebeu a parcela transferida")
    assert(ally.hp < allyBefore and redirected.redirectedDamage > 0,
        "aliado protegido nao recebeu a divisao esperada")

    local kaido = Combat.makeRawUnit({ id=20132, name="Kaido", slot=1,
        team="player", type="tank", hp=15500, atk=2500, defPhysical=980, defMagical=920 })
    local attacker = Combat.makeRawUnit({ id=9003, name="Agressor", slot=1,
        team="enemy", type="atk", hp=12000, atk=3000, defPhysical=500, defMagical=500 })
    local plateBattle = Combat.newBattle({ kaido }, { attacker })
    local token = {}
    local first = Combat.strike(attacker, kaido, 100, false,
        { battle=plateBattle, action="basic", actionToken=token })
    local second = Combat.strike(attacker, kaido, 100, false,
        { battle=plateBattle, action="basic", actionToken=token })
    assert(kaido.special.plates.value == 5, "multi-hit consumiu mais de uma Placa")
    assert(first.damage > 0 and second.damage > 0, "reducao de Placas anulou dano indevidamente")
end)

test("character_registry", function()
    assert(CharacterRegistry.selfTest())
    for _, classDefinition in ipairs(CharacterRegistry.classes()) do
        assert(CharacterRegistry.classDefinition(classDefinition.key) == classDefinition)
        assert(type(classDefinition.icon) == "string" and type(classDefinition.color) == "table")
    end
    assert(#CharacterRegistry.all() == #CharacterData.sampleRoster)
    assert(#CharacterRegistry.roster() == #CharacterData.sampleRoster)
    assert(#CharacterRegistry.animes() > 0 and #CharacterRegistry.classes() == 5)
    local validClass = { tank=true, atk=true, skill=true, assassino=true, suporte=true }
    for _, character in ipairs(CharacterData.sampleRoster) do
        local definition = CharacterRegistry.get(character.id)
        assert(CharacterRegistry.identity(character.id) == character)
        assert(definition.identity == character)
        assert(validClass[definition.combat.class])
        assert(definition.presentation.fullbody == character.fullbody)
    end
    local firstAnime = CharacterRegistry.animes()[1]
    for _, character in ipairs(CharacterRegistry.byAnime(firstAnime.name)) do
        assert(character.anime == firstAnime.name, "indice de anime contaminado")
    end
end)

test("character_collection_service", function()
    assert(require("app.services.CharacterCollectionService").selfTest())
end)

test("character_kit_utils", function()
    assert(require("app.characters.CharacterKitUtils").selfTest())
    assert(require("app.characters.CharacterDamageRules").selfTest())
    local StatusCatalog = require("app.characters.CharacterStatusCatalog")
    local statuses = StatusCatalog.statusList({ special = {
        graceMark = { turns = 2 },
        dodgeNext = { turns = 1 },
        hateMark = { turns = 3 },
        debt = { turns = 2 },
    } })
    assert(#statuses == 4 and statuses[1].label < statuses[2].label)
    for _, status in ipairs(statuses) do
        assert(status.icon and status.polarity and status.color,
            "estado especial sem apresentacao no catalogo")
    end
    local markers = StatusCatalog.activeMarkers({ special = {
        hateMark = { turns = 3 }, debt = { turns = 2 },
    } })
    assert(#markers == 2 and markers[1].marker and markers[2].marker,
        "marcas de combate sem arte dedicada")

    local Effects = require("app.logic.Effects")
    local controlled = { hp = 100, maxHp = 100 }
    Effects.clear(controlled)
    Effects.apply(controlled, "stun")
    Effects.apply(controlled, "burn")
    local active = Effects.activeList(controlled)
    assert(#active == 2 and active[1].icon and active[1].polarity and active[1].color,
        "keyword sem metadados visuais centralizados")

    local AudioProfiles = require("app.logic.CombatAudioProfiles")
    local normal = AudioProfiles.impactPlan("impact_physical", { action="basic" },
        { id=1, anime="One Piece" })
    local critical = AudioProfiles.feedbackPlan("critical")
    local miss = AudioProfiles.feedbackPlan("miss")
    assert(#normal > 0 and #critical == 1 and #miss == 1,
        "assinaturas sonoras de contato incompletas")
    assert(normal[1] ~= critical[1] and critical[1] ~= miss[1] and normal[1] ~= miss[1],
        "normal, critico e erro precisam soar diferentes")
end)

test("sasuke_the_last_ultimate_is_offensive", function()
    local Combat = require("app.logic.Combat")
    local sasuke = Combat.makeRawUnit({ id=20115, name="Sasuke Uchiha (The Last)", slot=1,
        team="player", type="suporte", hp=9000, atk=2300,
        defPhysical=500, defMagical=520, damageType=2 })
    local enemy = Combat.makeRawUnit({ id=99001, name="Alvo", slot=1,
        team="enemy", type="tank", hp=18000, atk=1800,
        defPhysical=650, defMagical=650 })
    local battle = Combat.newBattle({ sasuke }, { enemy })
    sasuke.sp = sasuke.maxSp
    local before = enemy.hp
    local event = Combat.resolveAction(battle, sasuke, "ultimate", enemy)
    assert(sasuke.type == "assassino", "kit do Sasuke The Last nao corrigiu a classe")
    assert(event and not event.support and event.targetSlot == enemy.slot,
        "ultimate do Sasuke The Last nao escolheu o inimigo")
    assert(event.damage > 0 and enemy.hp < before and #event.hits == 4,
        "ultimate do Sasuke The Last ainda nao executa os quatro ataques")
end)

test("combat_animation_profiles", function()
    local Animation = require("app.combat_animation")
    local expected = {
        -- GERADO por update_validate.py: espelha PROFILES/CHARACTER_ANIMATIONS reais
        20002, 20004, 20006, 20008, 20011, 20012, 20013, 20016, 20017, 20018, 20020, 20023, 20025, 20029, 20030,
        20031, 20032, 20034, 20035, 20037, 20039, 20040, 20041, 20044,
        20049, 20050, 20052, 20055, 20056, 20057, 20066, 20067, 20068, 20075,
        20077, 20078, 20079, 20080, 20081, 20083, 20085, 20088, 20089, 20090,
        20094, 20095, 20099, 20100, 20102, 20105, 20107, 20108, 20109,
        20112, 20113, 20115, 20116, 20117, 20123, 20124, 20125, 20126, 20127,
        20128, 20130, 20131, 20132, 20133, 20134, 20136,
    }
    local count = 0
    for _ in pairs(Animation.PROFILES) do count = count + 1 end
    assert(count == #expected, "quantidade inesperada de perfis animados")
    for _, id in ipairs(expected) do
        assert(Animation.PROFILES[id], "personagem sem perfil exclusivo: " .. tostring(id))
    end
    assert(Animation.profileFor({id=20125,name="Roronoa Zoro (Carnaval)",type="atk"}).style == "sword",
        "Zoro nao recebeu o perfil generico de espada")
    local zoro = {id=20125,name="Roronoa Zoro (Carnaval)",type="atk"}
    assert(Animation.effectFor(zoro, {action="basic",skillName="Ataque"}) == "sword_diagonal")
    assert(Animation.effectFor(zoro, {action="ultimate",skillName="Santoryu"}) == "sword_cross")
    assert(Animation.effectFor({id=900001,name="Tank",type="tank"},
        {action="basic",skillName="Ataque"}) == "shockwave")
    assert(Animation.effectFor({id=900002,name="Mago",type="skill"},
        {action="ultimate",skillName="Bola de Fogo"}) == "fire")
    assert(Animation.effectFor({id=900003,name="Medico",type="suporte"},
        {support={keyword="heal"}}) == "healing")
    assert(Animation.effectFor({id=900004,name="Guardiao",type="suporte"},
        {support={keyword="shield"}}) == "shield_form")
    local expectedAnimations = {
        -- GERADO por update_validate.py: espelha PROFILES/CHARACTER_ANIMATIONS reais
        20002, 20004, 20006, 20008, 20011, 20012, 20013, 20016, 20017, 20018, 20020, 20023, 20025, 20029, 20030,
        20031, 20032, 20034, 20035, 20037, 20039, 20040, 20041, 20044,
        20049, 20050, 20052, 20055, 20056, 20057, 20066, 20067, 20068, 20075,
        20077, 20078, 20079, 20080, 20081, 20083, 20085, 20088, 20089, 20090,
        20094, 20095, 20099, 20100, 20102, 20105, 20107, 20108, 20109,
        20112, 20113, 20115, 20116, 20117, 20123, 20124, 20125, 20126, 20127,
        20128, 20130, 20131, 20132, 20133, 20134, 20136,
    }
    local animationCount = 0
    for _ in pairs(Animation.CHARACTER_ANIMATIONS) do animationCount = animationCount + 1 end
    assert(animationCount == #expectedAnimations, "quantidade inesperada de animacoes completas")
    local names = {}
    for _, id in ipairs(expectedAnimations) do
        local animation = Animation.animationFor({id=id})
        assert(animation and #animation.frames == 6,
            "animacao completa ausente: " .. tostring(id))
        assert(animation.sequence[5] == 5,
            "quadro de contato fora do impacto: " .. tostring(id))
        assert(not names[animation.name], "nome de animacao duplicado: " .. animation.name)
        names[animation.name] = true
    end
    local eggheadBasic = Animation.animationFor({id=20049}, {action="basic"})
    local eggheadUltimate = Animation.animationFor({id=20049}, {action="ultimate"})
    assert(eggheadBasic and #eggheadBasic.frames == 6, "Egghead sem ataque basico")
    assert(eggheadUltimate and eggheadUltimate.name ~= eggheadBasic.name,
        "variantes do Egghead apontam para a mesma animacao")
    assert(Animation.animationFor({id=20050}) ~= nil, "Luffy Elbaf sem animacao")
    assert(Animation.animationFor({id=20045}) == nil, "animacao aplicada ao personagem errado")
    for _, class in ipairs({"tank", "atk", "skill", "assassino", "suporte"}) do
        local mock = { id=900000, name="Teste", type=class,
            fullbody="roster_silhouette.png", kit={basic={name="Ataque"}} }
        assert(Animation.hasProfile(mock), "classe sem animacao: " .. class)
    end
end)
