test("state_service", function()
    assert(require("app.services.StateService").selfTest())
end)

test("battle_team_builder", function()
    local Builder = require("app.battle.BattleTeamBuilder")
    local Formation = { slots = function() return { 20039, 20040, 20041, 20042, 20043, 20044 } end }
    local player = Builder.player({}, Formation, CharacterData)
    local enemyA = Builder.enemy(CharacterData, nil, Builder.seed("same"), 6)
    local enemyB = Builder.enemy(CharacterData, nil, Builder.seed("same"), 6)
    assert(#player == 6 and #enemyA == 6 and #enemyB == 6)
    local seen = {}
    for slot, character in ipairs(enemyA) do
        assert(not seen[character.id])
        seen[character.id] = true
        assert(enemyB[slot].id == character.id)
    end
end)

test("initial_sp_applied_to_both_teams", function()
    -- Antes este teste travava initialSp == 90, que era um valor de TESTE (a 10
    -- SP da ultimate). O que precisa valer sempre e o INVARIANTE: o SP inicial
    -- vem do config e e aplicado igualmente aos dois times, depois de
    -- CharacterKits.prepareBattle. O numero em si e balanceamento.
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local CharacterData = require("app.logic.CharacterData")
    local a = Combat.makeUnit(CharacterData.sampleRoster[1], nil, "player", 1)
    local b = Combat.makeUnit(CharacterData.sampleRoster[2], nil, "enemy", 1)
    local battle = Combat.newBattle({ a }, { b })
    assert(type(Config.initialSp) == "number"
        and Config.initialSp >= 0 and Config.initialSp <= 100,
        "SP inicial configurado incorretamente")
    local expectedA = math.floor(a.maxSp * Config.initialSpRatio + 0.5)
    local expectedB = math.floor(b.maxSp * Config.initialSpRatio + 0.5)
    assert(battle.player[1].sp == expectedA and battle.enemy[1].sp == expectedB,
        "os dois times devem iniciar com metade do custo da propria ultimate")
end)

test("formation_row_config", function()
    local Config = require("app.logic.BattleConfig")
    local Combat = require("app.logic.Combat")
    local Formation = require("app.logic.Formation")
    assert(Config.rowForSlot(1) == "front" and Config.rowForSlot(3) == "front")
    assert(Config.rowForSlot(4) == "back" and Config.rowForSlot(6) == "back")
    assert(type(Config.formationRows.front.effectText) == "string"
        and type(Config.formationRows.back.effectText) == "string")
    assert(Formation.rowLabel(1) == Config.formationRows.front.label)
    assert(Formation.rowLabel(4) == Config.formationRows.back.label)
    assert(Formation.pairedPosition(2) == 5 and Formation.pairedPosition(5) == 2)
    local front = Combat.makeRawUnit({ id = 1, hp = 100, slot = 3 })
    local back = Combat.makeRawUnit({ id = 2, hp = 100, slot = 4 })
    assert(front.row == "front" and back.row == "back")
end)

test("damage_fuzz", function()
    local Damage = require("app.logic.DamageFormula")
    for i = 1, 5000 do
        local damage = Damage.computeCommonDamage(
            { atk=math.random(1,100000) }, { def=math.random(0,80000) },
            math.random(50,500), nil, math.random()<0.2, math.random()<0.2)
        assert(damage == damage and damage >= 0 and damage < math.huge)
    end
end)

test("critical_monotonicity", function()
    local Economy = require("app.logic.Economy")
    local wasCrit, base = Economy.rollCritical(0, 0.50)
    assert(not wasCrit and base == 1.0)
    local crit, raised = Economy.rollCritical(0, 0.80)
    assert(crit and raised == 1.2)
    local _, withBonus = Economy.rollCritical(0.50, 0.50)
    assert(withBonus >= base)
    for step = 0, 100 do
        local roll = step / 100
        local _, low = Economy.rollCritical(0.05, roll)
        local _, high = Economy.rollCritical(0.35, roll)
        assert(high >= low, "critico maior reduziu o multiplicador")
    end
end)

test("effect_turn_order", function()
    local Combat = require("app.logic.Combat")
    local Effects = require("app.logic.Effects")
    local actor = Combat.makeRawUnit({ id=1, name="Actor", hp=1000, atk=200, def=50, team="player" })
    local target = Combat.makeRawUnit({ id=2, name="Target", hp=1000, atk=100, def=50, team="enemy" })
    local battle = Combat.newBattle({ actor }, { target })

    Effects.apply(actor, "stun", { dur=1 })
    local before = target.hp
    local stunned = Combat.unitTurn(battle, actor, "basic", target)
    assert(stunned.stunned and target.hp == before, "stun de 1 turno nao bloqueou a acao")

    actor.sp = actor.maxSp
    Effects.apply(actor, "silence", { dur=1 })
    local silenced = Combat.unitTurn(battle, actor, "ultimate", target)
    assert(silenced.action == "basic", "silencio permitiu ultimate")

    local burning = { hp=1000, maxHp=1000 }
    Effects.apply(burning, "burn", { dur=1, mag=0.5, sourceAtk=100 })
    local burnTick = Effects.tick(burning)
    assert(burnTick.dot == 40, "queimadura ignorou teto de 40% do ataque")
end)

test("kizaru_interrupt_is_non_lethal", function()
    local Combat = require("app.logic.Combat")
    local victim = Combat.makeRawUnit({ id=1, name="Conjurador", hp=1000,
        atk=100, def=0, team="player" })
    local kizaru = Combat.makeRawUnit({ id=20037, name="Kizaru", hp=1000,
        atk=100000, def=0, team="enemy" })
    local battle = Combat.newBattle({ victim }, { kizaru })
    victim.hp = 10
    victim.sp = victim.maxSp
    local event = Combat.unitTurn(battle, victim, "ultimate", kizaru)
    assert(event.blocked == "interrompido", "Kizaru nao interrompeu o golpe fatal")
    assert(victim.hp == 1 and Combat.isAlive(victim),
        "interrupcao do Kizaru matou o conjurador sem executar uma acao")
end)

test("combat_balance_and_keywords", function()
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local Effects = require("app.logic.Effects")
    local Skills = require("app.logic.Skills")

    local pacingUnit = Combat.makeRawUnit({ id=998, hp=10000, atk=1000,
        def=100, team="player" })
    assert(pacingUnit.maxHp == math.floor(10000 * Config.combatHpMultiplier),
        "multiplicador global de vida nao foi aplicado uma unica vez")

    for _, skill in ipairs(Skills.CATALOG) do
        local keyword = Skills.keywordOf(skill)
        assert(skill.cat == "attack" or Effects.KEYWORDS[keyword],
            "skill com palavra-chave desconhecida: " .. tostring(skill.cat))
    end
    local invalid = { hp=100, maxHp=100 }
    local rejected = Effects.apply(invalid, "nao_existe")
    assert(not rejected.applied and rejected.reason == "unknown_keyword" and invalid._fx == nil)

    local shielded = { hp=1000, maxHp=1000 }
    Effects.apply(shielded, "shield", { mag=0.25, dur=2 })
    assert(Effects.shieldAmount(shielded) == 250)
    Effects.tick(shielded)
    assert(Effects.shieldAmount(shielded) == 250, "escudo expirou cedo")
    Effects.tick(shielded)
    assert(Effects.shieldAmount(shielded) == 0, "escudo nao expirou")

    local controlled = { hp=100, maxHp=100 }
    Effects.apply(controlled, "silence", { dur=1 })
    assert(Effects.isSilenced(controlled) and not Effects.isStunned(controlled),
        "silencio foi tratado como atordoamento")

    local charger = Combat.makeRawUnit({ id=11, name="Carga", hp=3000, atk=400,
        def=100, type="atk", team="player" })
    local chargeTarget = Combat.makeRawUnit({ id=12, name="Alvo", hp=6000, atk=200,
        def=100, type="atk", team="enemy" })
    local chargeBattle = Combat.newBattle({ charger }, { chargeTarget })
    charger.sp = 0
    Combat.resolveAction(chargeBattle, charger, "basic", chargeTarget)
    Combat.resolveAction(chargeBattle, charger, "basic", chargeTarget)
    assert(charger.charge == charger.maxCharge and Combat.decideAction(chargeBattle, charger) == "charged")
    local charged = Combat.resolveAction(chargeBattle, charger, nil, chargeTarget)
    assert(charged.action == "basic", "acao nil deve continuar basica")
    local chargedAuto = Combat.unitTurn(chargeBattle, charger, nil, chargeTarget)
    assert(chargedAuto.action == "charged" and charger.charge == 0,
        "ataque carregado nao disparou automaticamente")
    assert(charger.kit.skill == nil and charger.kit.charged and charger.kit.passive,
        "personagem ainda possui skill normal no kit")

    local support = Combat.makeRawUnit({ id=21, name="Suporte", hp=4000, atk=500,
        def=150, type="suporte", team="player" })
    local supportTarget = Combat.makeRawUnit({ id=22, name="Inimigo", hp=4000, atk=500,
        def=150, type="suporte", team="enemy" })
    support.kit.ultimate = Skills.byId(14)
    local supportBattle = Combat.newBattle({ support }, { supportTarget })
    support.sp = support.maxSp
    local beforeSupport = supportTarget.hp
    local supportEvent = Combat.resolveAction(supportBattle, support, "ultimate", supportTarget)
    assert(supportEvent.support and supportTarget.hp == beforeSupport,
        "ultimate de suporte causou dano direto")
    assert(Effects.shieldAmount(support) > 0)

    local player = { hp=50000, maxHp=50000, atk=8000, def=2500,
        critRate=0, type="atk", sp=0, maxSp=100, combo=0 }
    local boss = Combat.scaleOpponent(player, 1.65, { boss=true, critRate=0.12 })
    boss.type, boss.sp, boss.maxSp, boss.combo = "atk", 0, 100, 0
    assert(boss.atk < player.maxHp, "ataque do boss recebeu o poder total do time")
    assert(boss.hp > player.maxHp and boss.critRate == 0.12)
    local hit = Combat.strike(boss, player, 500, false)
    assert(not hit.capped, "personagem comum recebeu o teto exclusivo de chefes")
    assert(hit.damage == hit.uncappedDamage,
        "dano contra personagem comum nao usou o resultado integral")

    local bossTarget = Combat.makeRawUnit({ id=99, name="Chefe alvo", hp=10000,
        atk=500, def=0, type="skill", team="enemy", boss=true })
    local bossHit = Combat.strike(player, bossTarget, 5000, false)
    assert(not bossHit.capped, "chefe recebeu um teto de dano exclusivo")
    assert(bossHit.damage == bossHit.uncappedDamage,
        "chefe nao seguiu a mesma formula de dano dos personagens")
    local fixedEnemy = Combat.scaleOpponentBase({hp=10000,atk=2000,
        defPhysical=500,defMagical=400,critRate=0.05}, 2, {})
    assert(fixedEnemy.hp > 10000 and fixedEnemy.atk > 2000)
    assert(fixedEnemy.statScale == 2, "escala fixa do inimigo perdeu o poder-alvo")
end)

test("combat_6x6_ai_and_defenses", function()
    local Combat = require("app.logic.Combat")
    local Skills = require("app.logic.Skills")
    local Effects = require("app.logic.Effects")
    local player, enemy = {}, {}
    for slot = 1, 6 do
        player[slot] = Combat.makeRawUnit({ id=slot, name="P"..slot, slot=slot,
            hp=5000, atk=700, defPhysical=400, defMagical=250, type="atk", team="player" })
        enemy[slot] = Combat.makeRawUnit({ id=100+slot, name="E"..slot, slot=slot,
            hp=5000, atk=650, defPhysical=400, defMagical=250, type="atk", team="enemy" })
    end
    local battle = Combat.newBattle(player, enemy)
    assert(#Combat.buildTurnOrder(battle) == 12, "fila nao possui 12 unidades")
    local available = Combat.availableActors(battle, "player", { [1]=true, [4]=true })
    assert(#available == 4, "selecao manual ignorou quem ja agiu")
    player[2].hp = 0
    available = Combat.availableActors(battle, "player", { [1]=true, [4]=true })
    assert(#available == 3, "selecao manual ofereceu personagem derrotado")
    player[2].hp = player[2].maxHp
    enemy[2].hp = 1000
    enemy[5].hp = 100
    assert(Combat.pickTarget(battle, player[1]).slot == 2,
        "ataque comum ignorou a linha de frente")
    assert(Combat.pickTarget(battle, player[1], enemy[5]).slot == 2,
        "selecao manual atravessou a linha de frente")
    assert(#Combat.validTargets(battle, player[1]) == 3,
        "alvos manuais comuns nao ficaram limitados a frente")
    player[1].type = "assassino"
    assert(Combat.pickTarget(battle, player[1]).slot == 5,
        "assassino nao buscou alvo fragil na retaguarda")
    assert(Combat.pickTarget(battle, player[1], enemy[5]).slot == 5,
        "assassino nao aceitou alvo manual na retaguarda")

    local physicalTarget = Combat.makeRawUnit({ id=300, hp=10000, atk=1,
        defPhysical=1600, defMagical=100, type="atk", team="enemy" })
    local magicTarget = Combat.makeRawUnit({ id=301, hp=10000, atk=1,
        defPhysical=1600, defMagical=100, type="atk", team="enemy" })
    local striker = Combat.makeRawUnit({ id=302, hp=5000, atk=1000,
        defPhysical=100, defMagical=100, type="atk", team="player" })
    local physical = Combat.strike(striker, physicalTarget, 100, false)
    local magical = Combat.strike(striker, magicTarget, 100, true)
    assert(magical.damage > physical.damage and magical.defenseType == "defMagical",
        "dano magico nao usou defesa magica")

    local healer = player[3]
    healer.kit.ultimate = Skills.byId(11)
    healer.sp = healer.maxSp
    player[6].hp = 100
    local supportEvent = Combat.resolveAction(battle, healer, "ultimate")
    assert(supportEvent.targetSlot == 6 and player[6].hp > 100,
        "IA de cura nao escolheu aliado mais ferido")

    local boss = enemy[1]
    boss.boss = true
    boss.hp = boss.maxHp * 0.25
    local phase = Combat.updateBossPhase(boss)
    assert(phase == 3 and boss.bossPhase == 3 and Effects.has(boss, "buff")
        and Effects.has(boss, "crit"), "fases do boss nao foram aplicadas")
end)

test("combat_6x6_boss_balance", function()
    local Combat = require("app.logic.Combat")
    local Config = require("app.logic.BattleConfig")
    local types = { "tank", "atk", "skill", "assassino", "suporte", "atk" }
    local wins, rounds, charged, ultimates = 0, 0, 0, 0
    local configuredInitialSp = Config.initialSp
    local configuredInitialSpRatio = Config.initialSpRatio
    Config.initialSp = 0
    Config.initialSpRatio = nil
    math.randomseed(20260714)

    for run = 1, 200 do
        local player, enemy = {}, {}
        for slot = 1, Config.teamSize do
            player[slot] = Combat.makeRawUnit({
                id=slot, name="P"..slot, slot=slot, team="player", type=types[slot],
                hp=10000 + slot*250, atk=2400 + slot*70,
                defPhysical=650 + slot*15, defMagical=560 + slot*20, critRate=0.12,
            })
            local difficulty = slot == 1 and 1.65
                or 1.65 * Config.enemy.bossMinionDifficultyFactor
            local scaled = Combat.scaleOpponent(player[slot], difficulty, {
                boss=slot == 1, critRate=slot == 1 and 0.12 or 0.05,
            })
            scaled.id, scaled.name, scaled.slot = 100 + slot, "E"..slot, slot
            scaled.team, scaled.type, scaled.boss = "enemy", types[7-slot], slot == 1
            enemy[slot] = Combat.makeRawUnit(scaled)
        end

        local result = Combat.simulate(player, enemy, { collect=true })
        if result.winner == "player" then wins = wins + 1 end
        rounds = rounds + result.rounds
        for _, event in ipairs(result.events) do
            if event.action == "charged" then charged = charged + 1 end
            if event.action == "ultimate" then ultimates = ultimates + 1 end
        end
    end

    local averageRounds = rounds / 200
    Config.initialSp = configuredInitialSp
    Config.initialSpRatio = configuredInitialSpRatio
    assert(wins >= 60 and wins <= 150,
        "boss final 6x6 saiu da faixa jogavel: " .. wins .. "/200")
    -- Faixa alargada em 2026-08-03 junto com combatHpMultiplier 1.5 -> 3.0.
    -- Com o HP triplicado a luta de chefe passou de 12,4 para 22,9 rodadas;
    -- o piso continua guardando contra chefe que derrete em poucos turnos.
    assert(averageRounds >= 12 and averageRounds <= 28,
        "duracao media do boss saiu da faixa: " .. averageRounds)
    assert(charged > 0 and ultimates > 0,
        "simulacao nao usou ataque carregado e ultimate")
end)

test("combat_fuzz", function()
    local Combat = require("app.logic.Combat")
    local types = { "tank", "atk", "skill", "assassino", "suporte" }
    for i = 1, 500 do
        local player, enemy = {}, {}
        for slot = 1, 6 do
            player[slot] = Combat.makeRawUnit({
                id=slot, name="P"..slot, type=types[math.random(#types)],
                hp=math.random(3000,30000), atk=math.random(500,6000), def=math.random(100,1800),
                critRate=math.random()*0.3, team="player"
            })
            enemy[slot] = Combat.makeRawUnit({
                id=100+slot, name="E"..slot, type=types[math.random(#types)],
                hp=math.random(3000,30000), atk=math.random(500,6000), def=math.random(100,1800),
                critRate=math.random()*0.3, team="enemy"
            })
        end
        local result = Combat.simulate(player, enemy, { maxRounds=40 })
        assert(result.winner == "player" or result.winner == "enemy")
        assert(result.rounds >= 1 and result.rounds <= 40)
        assert(result.playerHpPct >= 0 and result.playerHpPct <= 1)
        assert(result.enemyHpPct >= 0 and result.enemyHpPct <= 1)
    end
end)

test("combat_timeline_scheduler_v4", function()
    local Compiler = require("app.logic.CombatMoveCompiler")
    local Scheduler = require("app.logic.CombatTimelineScheduler")
    local Presets = require("app.logic.CombatPresentationPresets")
    local definition = {
        duration=1,
        phases={ startup={0,.2}, active={.2,.7}, recovery={.7,1} },
        poses={ {time=0,frame=1}, {time=1,frame=1} },
        motion={ {time=0,x=0}, {time=1,x=0} },
        events={
            {time=.2,type="hold",duration=.1},
            {time=.4,type="contact",primary=true,strength="heavy",reaction="knockback"},
            {time=.45,type="camera",preset="heavyHit"},
            {time=.6,type="fx",cue="impact_physical"},
            {time=.6,type="screen_fx",mode="white_flash",timeDomain="real"},
        },
    }
    local compiled, errors = Compiler.compile(definition, "test")
    assert(compiled and not errors)
    assert(compiled.events[2].hitstop == .095)
    assert(compiled.events[3].mode == "impact" and compiled.events[3].zoom > 1)
    local schedule = Scheduler.schedule(compiled, 1)
    assert(math.abs(schedule[2]._playbackTime - .5) < .0001)
    local realEvent
    for _, event in ipairs(schedule) do
        if event.type == "screen_fx" then realEvent = event end
    end
    assert(realEvent and math.abs(realEvent._playbackTime - .6) < .0001,
        "eventos no dominio real nao devem herdar pausas")
    assert(math.abs(Scheduler.duration(compiled, 1) - 1.195) < .0001)
    assert(math.abs(Scheduler.logicalAtPlayback(compiled, .25, 1) - .2) < .0001)
    local trace = Scheduler.trace(compiled, 1)
    assert(#trace == #compiled.events and trace[1].playbackTime <= trace[#trace].playbackTime)
    assert(trace[1].logicalTime == .2 and trace[1].type == "hold")
    local light = Presets.resolveImpact({strength="light"})
    local ultimate = Presets.resolveImpact({strength="ultimate"})
    assert(light.hitstop < ultimate.hitstop)
    assert(light.screenFx.opacity < ultimate.screenFx.opacity)
    assert(ultimate.camera.zoom > light.camera.zoom)
end)

test("battle_report_stats", function()
    local BattleReport = require("app.logic.BattleReport")
    local player = {
        id=1, name="Jogador", team="player", slot=1,
        hp=1000, maxHp=1000, portrait="roster_silhouette.png",
    }
    local enemy = {
        id=2, name="Inimigo", team="enemy", slot=1,
        hp=1000, maxHp=1000, portrait="roster_silhouette.png",
    }
    local report = BattleReport.new({player}, {enemy})
    report:record(player, {
        {unit=enemy, before=1000, after=740},
        {unit=player, before=1000, after=920},
    })
    report:record(enemy, {
        {unit=player, before=920, after=700},
    })
    local snapshot = report:snapshot()
    assert(snapshot.player[1].damageDealt == 260)
    assert(snapshot.player[1].damageReceived == 300)
    assert(snapshot.player[1].remainingHp == 700)
    assert(snapshot.enemy[1].damageDealt == 220)
    assert(snapshot.enemy[1].damageReceived == 260)
    assert(snapshot.enemy[1].remainingHp == 740)
    assert(snapshot.maxValue == 300)
    assert(snapshot.maxHit.damage == 260 and snapshot.maxHit.characterId == 1
        and snapshot.maxHit.team == "player")
end)

test("indirect_damage_attribution", function()
    local BattleReport = require("app.logic.BattleReport")
    local Effects = require("app.logic.Effects")
    local source = {
        id=10, name="Aplicador", team="player", slot=1,
        hp=1000, maxHp=1000, atk=500,
    }
    local victim = {
        id=20, name="Vitima", team="enemy", slot=1,
        hp=1000, maxHp=1000,
    }
    local report = BattleReport.new({source}, {victim})
    Effects.apply(victim, "burn", {
        mag=.10,
        dur=2,
        source={id=source.id, name=source.name, team=source.team, slot=source.slot},
        sourceAtk=source.atk,
    })
    local before = victim.hp
    local tick = Effects.tick(victim)
    assert(tick.dot == 100 and tick.events[1].source.id == source.id)
    report:record(victim, {
        {unit=victim, before=before, after=victim.hp},
    }, {
        {source=tick.events[1].source, target=victim, amount=tick.events[1].amount},
    })
    local snapshot = report:snapshot()
    assert(snapshot.player[1].damageDealt == 100,
        "dano continuo deve creditar quem aplicou o efeito")
    assert(snapshot.enemy[1].damageReceived == 100)
    assert(snapshot.enemy[1].damageDealt == 0,
        "vitima nao pode receber credito pelo proprio dano continuo")

    local direct = {
        id=11, name="Golpeador", team="player", slot=2,
        hp=1000, maxHp=1000,
    }
    local mixedVictim = {
        id=21, name="Alvo Misto", team="enemy", slot=1,
        hp=800, maxHp=1000,
    }
    local mixed = BattleReport.new({source, direct}, {mixedVictim})
    mixed:record(direct, {
        {unit=mixedVictim, before=1000, after=800},
    }, {
        {source=source, target=mixedVictim, amount=50},
    })
    local mixedSnapshot = mixed:snapshot()
    assert(mixedSnapshot.player[1].damageDealt == 50)
    assert(mixedSnapshot.player[2].damageDealt == 150,
        "parcela indireta nao pode ficar com o ator do golpe direto")
    assert(mixedSnapshot.enemy[1].damageReceived == 200)
end)
