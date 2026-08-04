test("curated_skins_and_filters", function()
    local SkinThemes = require("app.logic.SkinThemes")
    local validCategories = {}
    for _, filter in ipairs(SkinThemes.CATEGORY_DEFS) do
        if filter.key then validCategories[filter.key] = true end
    end

    local curatedCount = 0
    local jjkCount = 0
    local removedSkinIds = {
        [20045]=true, [20058]=true, [20059]=true, [20060]=true, [20061]=true,
        [20062]=true, [20063]=true, [20071]=true, [20073]=true,
    }
    for _, c in ipairs(CharacterData.sampleRoster) do
        assert(not (c.id >= 106 and c.id <= 157), "skin artificial antiga de One Piece")
        assert(not (c.id >= 1001 and c.id <= 1022), "skin artificial antiga de Naruto")
        assert(not (c.id >= 2001 and c.id <= 2007), "skin artificial antiga de Dragon Ball")
        assert(not (c.id >= 3001 and c.id <= 3002), "skin artificial antiga de JJK")
        assert(not removedSkinIds[c.id], "skin reservada ainda ativa: " .. tostring(c.id))

        if c.assetOrigin == "user_ready_folder" then
            curatedCount = curatedCount + 1
            assert(type(c.baseCharacter) == "string" and c.baseCharacter ~= "")
            assert(type(c.skinTheme) == "string" and c.skinTheme ~= "")
            assert(validCategories[c.skinCategory], "categoria desconhecida: " .. tostring(c.skinCategory))
            assert(type(c.sourceFile) == "string" and c.sourceFile ~= "")
        end
        if c.anime == "Jujutsu Kaisen" then jjkCount = jjkCount + 1 end
    end

    -- 2026-08-03: Gojo Muay Thai (20024) saiu do elenco. 264 -> 263.
    -- 2026-08-03: Luffy Taekwondo (20072) saiu do elenco. 256 -> 255.
    -- 2026-08-03: Luffy (Muay Thai) (95) saiu do elenco, duplicata sem kit do
    -- 20064 que aparecia com o mesmo nome na interface. 255 -> 254.
    assert(#CharacterData.sampleRoster == 254, "total ativo inesperado")
    assert(curatedCount == 115, "total de skins prontas inesperado")
    assert(jjkCount == 7, "Jujutsu Kaisen deveria ter 7 skins")
end)

test("state_merge", function()
    local Merge = require("app.logic.StateMerge")
    local defaults = {
        owned = { 5, 6, 7, 9, 10, 13 },
        formation = { selectedIds = { 5, 6, 7 }, label = "default" },
        settings = { volume = 1, newField = true },
    }
    local saved = {
        owned = { 5, 6 },
        formation = { selectedIds = { 6 } },
        settings = {
            volume = 0.4,
            trackIndex = 7,
            backgroundIndex = 3,
            musicVolume = 0.6,
            soundVolume = 0.8,
        },
    }
    local merged = Merge.deepMerge(defaults, saved)
    assert(#merged.owned == 2 and merged.owned[3] == nil)
    assert(#merged.formation.selectedIds == 1 and merged.formation.selectedIds[2] == nil)
    assert(merged.settings.volume == 0.4 and merged.settings.newField == true)
    assert(merged.settings.trackIndex == 7 and merged.settings.backgroundIndex == 3,
        "musica e fundo escolhidos nao sobreviveram ao merge do save")
    assert(merged.settings.musicVolume == 0.6 and merged.settings.soundVolume == 0.8,
        "volumes escolhidos nao sobreviveram ao merge do save")
    local emptied = Merge.deepMerge({ ids = { 1, 2, 3 } }, { ids = {} })
    assert(#emptied.ids == 0 and emptied.ids[1] == nil)
end)

test("formation_detail_navigation", function()
    local Formation = require("app.logic.Formation")
    local ids = {
        CharacterData.sampleRoster[1].id,
        CharacterData.sampleRoster[2].id,
        CharacterData.sampleRoster[3].id,
    }
    local shared = {
        formation = { slots = { ids[1], 0, ids[2], 0, ids[3], 0 } },
        ownedCharacters = ids,
    }
    assert(Formation.adjacentActiveId(shared, ids[1], 1) == ids[2])
    assert(Formation.adjacentActiveId(shared, ids[1], -1) == ids[3])
    assert(Formation.adjacentActiveId(shared, ids[3], 1) == ids[1])
end)

test("item_schema", function()
    local keys = {}
    for _, item in ipairs(ITEMS) do
        assert(not keys[item.key], "item duplicado " .. tostring(item.key))
        keys[item.key] = true
        assert(item.price >= 0)
        assert(item.currency == "coin" or item.currency == "diamond")
        if item.category == "Comida" or item.category == "Stamina" then
            assert(item.staminaRestore and item.staminaRestore > 0)
        elseif item.category == "XP" then
            assert(item.xpValue and item.xpValue > 0)
        elseif item.category == "Pedras" then
            assert(item.stoneColor and item.stoneLevel)
        end
    end
end)

test("offline_rewards", function()
    local Offline = require("app.logic.OfflineRewards")
    local HORA = 3600
    local function novoShared(agora)
        return { playerCurrency = { coin = 0 }, formation = { selectedIds = {} },
                 charProgress = {}, offline = { lastSeen = agora }, save = function() end }
    end
    local t0 = 1000000

    -- abaixo do piso nao paga, mas REANCORA (senao o tempo de sessao aberta
    -- viraria renda offline na proxima entrada)
    local s = novoShared(t0)
    local pago = Offline.claim(s, 0, t0 + 60)
    assert(not pago and s.playerCurrency.coin == 0, "pagou abaixo do piso")
    assert(s.offline.lastSeen == t0 + 60, "nao reancorou abaixo do piso")

    -- pagamento normal cresce com o tempo
    local s2 = novoShared(t0)
    local ok, r2 = Offline.claim(s2, 0, t0 + 2 * HORA)
    assert(ok and r2.coins > 0 and s2.playerCurrency.coin == r2.coins)
    local s3 = novoShared(t0)
    local _, r3 = Offline.claim(s3, 0, t0 + 4 * HORA)
    assert(r3.coins > r2.coins, "renda nao cresce com o tempo")

    -- TETO: 30 dias fora nao pode pagar mais que o teto configurado
    local s4 = novoShared(t0)
    local _, r4 = Offline.claim(s4, 0, t0 + 30 * 24 * HORA)
    local sTeto = novoShared(t0)
    local _, rTeto = Offline.claim(sTeto, 0, t0 + Offline.MAX_ACCUM_HOURS * HORA)
    assert(r4.capped and r4.coins == rTeto.coins, "teto de acumulo offline furou")

    -- poder da equipe aumenta a renda, mas com teto proprio
    local sA, sB = novoShared(t0), novoShared(t0)
    local _, rA = Offline.claim(sA, 0, t0 + HORA)
    local _, rB = Offline.claim(sB, 500000, t0 + HORA)
    assert(rB.coins > rA.coins, "poder nao influencia a renda")
    assert(Offline.powerMultiplier(10 ^ 9) <= Offline.POWER_BONUS_MAX + 1e-9,
        "multiplicador por poder sem teto")

    -- relogio pra tras nao gera renda (usuario mexeu na data do sistema)
    local s5 = novoShared(t0)
    local ok5, r5 = Offline.claim(s5, 0, t0 - 10 * HORA)
    assert(not ok5 and r5.coins == 0 and s5.playerCurrency.coin == 0,
        "relogio pra tras gerou moeda")
end)

test("recruit_featured_banner", function()
    -- Banner em destaque com prazo: sem servidor, a janela precisa ser
    -- calculavel so com o relogio local, senao cada boot sortearia um destaque
    -- diferente e a contagem regressiva mentiria.
    local Recruit = require("app.logic.Recruit")
    local Economy = require("app.logic.Economy")
    local DIA = 86400
    local t0 = Recruit.BANNER_EPOCH
    local total = #CharacterData.ANIMES

    -- a rotacao percorre TODOS os animes e volta ao inicio
    local vistos = {}
    for semana = 0, total - 1 do
        local b = Recruit.featuredBanner(t0 + semana * Recruit.BANNER_ROTATION_DAYS * DIA + 3600)
        assert(b, "sem banner em destaque na semana " .. semana)
        vistos[b.name] = true
    end
    local distintos = 0
    for _ in pairs(vistos) do distintos = distintos + 1 end
    assert(distintos == total, "a rotacao nao cobre todos os animes")
    assert(Recruit.featuredBanner(t0 + total * Recruit.BANNER_ROTATION_DAYS * DIA + 3600).name
        == Recruit.featuredBanner(t0 + 3600).name, "a rotacao nao fecha o ciclo")

    -- deterministico: mesmo instante, mesmo destaque
    assert(Recruit.featuredBanner(t0 + 9 * DIA).name == Recruit.featuredBanner(t0 + 9 * DIA).name)

    -- datas ANTES da ancora nao podem quebrar (modulo negativo)
    assert(Recruit.featuredBanner(t0 - 3 * DIA) ~= nil, "quebrou antes da ancora")

    -- a contagem regressiva decresce dentro da janela e nunca fica negativa
    local _, r1 = Recruit.featuredIndexAt(t0 + 1 * DIA)
    local _, r2 = Recruit.featuredIndexAt(t0 + 5 * DIA)
    assert(r2 < r1 and r2 >= 0, "contagem regressiva incoerente")

    -- rate-up SO no destaque; fora dele, config padrao (nil)
    local destaque = Recruit.featuredBanner(t0 + 3600).name
    local cfg = Recruit.pityConfigFor(destaque, t0 + 3600)
    assert(cfg and cfg.baseRareChance
        == Economy.DEFAULT_PITY.baseRareChance * Recruit.FEATURED_RARE_MULTIPLIER,
        "destaque sem rate-up")
    assert(Recruit.pityConfigFor(Recruit.ALL_ANIME_NAME, t0 + 3600) == nil,
        "rate-up vazando fora do destaque")

    local themes = Recruit.themedBanners(t0 + 3600)
    assert(#themes == 8, "catalogo de banners tematicos incompleto")
    local active = 0
    for _, entry in ipairs(themes) do
        if entry.active then active = active + 1 end
        local selection = Recruit.themeSelection(entry.definition.key)
        assert(Recruit.themeFor(selection) == entry.definition)
        assert(#Recruit.rosterForSelection(selection) > 0,
            entry.definition.key .. " sem elenco ativo")
        assert(#Recruit.candidates(selection, nil, 0, nil) > 0,
            entry.definition.key .. " nao entrou no sorteio")
    end
    assert(active == 1, "rodizio tematico deve ter exatamente um evento ativo")

    -- nenhum anime pode ficar BLOQUEADO pelo prazo: destaque muda taxa, nao acesso
    for _, anime in ipairs(CharacterData.ANIMES) do
        if Recruit.hasCandidates(anime.name, nil) then
            local shared = { gachaPity = { rollsSinceRare = 0, luckAccumulated = 0 },
                             ownedCharacters = {}, characterShards = {} }
            assert(Recruit.rollOne(shared, anime.name, "premium", nil),
                anime.name .. " ficou irrecrutavel fora do destaque")
        end
    end
end)

test("recruit_consistency", function()
    local Recruit = require("app.logic.Recruit")
    local allOwned = {}
    for _, character in ipairs(CharacterData.sampleRoster) do
        if character.recruitable then allOwned[#allOwned + 1] = character.id end
    end
    local complete = Recruit.collectionProgress({ ownedCharacters = allOwned }, Recruit.ALL_ANIME_NAME)
    assert(complete.total > 0 and complete.owned == complete.total and complete.remaining == 0,
        "colecao completa do recruit foi calculada como incompleta")
    local classes = { false, "tank", "atk", "skill", "assassino", "suporte" }
    for _, anime in ipairs(CharacterData.ANIMES) do
        for _, pool in ipairs(Recruit.POOL_ORDER) do
            for _, filter in ipairs(classes) do
                local shared = {
                    gachaPity={ rollsSinceRare=0, luckAccumulated=0 },
                    ownedCharacters={}, characterShards={}
                }
                local classFilter = filter or nil
                local available = Recruit.hasCandidates(anime.name, classFilter)
                if available then
                    for i = 1, 120 do
                        local result = Recruit.rollOne(shared, anime.name, pool, classFilter)
                        assert(result, anime.name .. " sem resultado")
                        assert(classFilter == nil or result.character.charType == classFilter,
                            anime.name .. " ignorou o filtro de classe")
                        assert(result.isRare == (result.character.rarityCode >= 2),
                            anime.name .. " reveal não combina com tier")
                        assert(shared.gachaPity.rollsSinceRare >= 0)
                    end
                else
                    local result, reason = Recruit.rollOne(shared, anime.name, pool, classFilter)
                    assert(result == nil and reason == "classe sem elenco")
                end
            end
        end
    end
    local invalidShared = { ownedCharacters={}, characterShards={} }
    local status, reason = CharacterData.grant(invalidShared, -999)
    assert(status == nil and reason == "invalid" and #invalidShared.ownedCharacters == 0)
end)

test("event_limits", function()
    local Events = require("app.logic.Events")
    local EventMissions = require("app.logic.EventMissions")
    local saves = 0
    local shared = {
        eventState={}, playerCurrency={coin=0,diamond=1000,energy=0}, inventory={},
        save=function() saves=saves+1 end
    }
    Events.ensureDay(shared)
    local free = Events.freeLeft(shared, "rps")
    saves = 0
    for i = 1, free do
        assert(Events.spendAttempt(shared, "rps"))
        assert(saves == i - 1)
        assert(Events.commitAttempt(shared))
    end
    assert(saves == free)
    local before = shared.playerCurrency.diamond
    local needsConfirm, _, confirmReason = Events.spendAttempt(shared, "rps")
    assert(not needsConfirm and confirmReason == "confirmation_required")
    assert(Events.spendAttempt(shared, "rps", true))
    assert(shared.playerCurrency.diamond == before)
    assert(Events.commitAttempt(shared, {kind="coin", amount=50}))
    assert(shared.playerCurrency.diamond < before and shared.playerCurrency.coin == 50)
    local invalid, _, reason = Events.spendAttempt(shared, "missing")
    assert(not invalid and reason == "unknown_event")
    assert(not Events.applyReward(shared, { kind="coin", amount=-5 }))
    assert(not Events.applyRewards(shared, {{kind="coin",amount=5},{kind="invalid",amount=1}}))
    local savesBeforeBatch = saves
    assert(Events.applyRewards(shared, {{kind="coin",amount=5},{kind="energy",amount=2}}, true))
    assert(shared.playerCurrency.coin == 55 and shared.playerCurrency.energy == 2)
    assert(saves == savesBeforeBatch)
    assert(Events.spendAttempt(shared, "dice"))
    Events.cancelAttempt(shared)
    assert(shared._pendingEventAttempt == nil)
    assert(Events.weightedPick({}) == nil)
    assert(Events.hiloGuess(6, 9, true))
    assert(not Events.hiloGuess(6, 4, true))
    assert(Events.hiloGuess(6, 4, false))
    assert(not Events.hiloGuess(6, 9, false))
    assert(Events.hiloGuess(6, 6, true) and Events.hiloGuess(6, 6, false))
    assert(not Events.hiloGuess(nil, 6, true))
    for _, key in ipairs({ "dice", "hammer", "luckycat", "treasure", "hilo" }) do
        local presentation = Events.presentationFor(key)
        assert(presentation and presentation.rule ~= "" and #presentation.prizes > 0,
            key .. " sem regra ou premios visiveis")
    end
    assert(EventMissions.validateDefinitions())
    local legacy = { ownedCharacters={}, characterShards={} }
    local initial = EventMissions.progress(legacy, "dice")
    assert(initial.attempts == 0 and initial.untilDraw == 10 and legacy.eventMissions,
        "save antigo nao migrou o progresso de evento")
    for i = 1, 9 do
        assert(#EventMissions.recordAttempt(legacy, "dice", function() return 0 end) == 0)
    end
    local draw = EventMissions.recordAttempt(legacy, "dice", function() return 0 end)
    assert(#draw == 1 and draw[1].source == "draw" and draw[1].characterId == 20003,
        "sorteio persistente nao respeitou intervalo e peso")
    legacy.eventMissions.dice.attempts = 99
    local guarantee = EventMissions.recordAttempt(legacy, "dice", function() return 0 end)
    assert(#guarantee == 2 and guarantee[2].source == "guarantee"
        and guarantee[2].characterId == EventMissions.definition("dice").guarantee.characterId,
        "meta longa nao concedeu personagem garantido")
    assert(EventMissions.progress(legacy, "dice").untilGuarantee == 0)
end)

test("arena_and_disassemble_guards", function()
    local Arena = require("app.logic.Arena")
    local BattleTeamBuilder = require("app.battle.BattleTeamBuilder")
    local Dis = require("app.logic.Disassemble")
    local saves = 0
    local c1, c2 = CharacterData.sampleRoster[1], CharacterData.sampleRoster[2]
    local shared = {
        arena={date=os.date("%Y-%m-%d"),attemptsToday=0,rank=5000},
        playerCurrency={coin=0,diamond=0}, ownedCharacters={c1.id,c2.id},
        formation={selectedIds={c1.id}}, characterLocks={[c2.id]=true},
        charProgress={}, characterShards={}, charEquip={}, inventory={},
        profile={avatarId=c2.id}, save=function() saves=saves+1 end,
    }
    local ok, result = Arena.resolveBattle(shared, {name="Rival"}, true,
        function(low, high) return low end)
    assert(ok and result.won and result.coin == Arena.COIN_MIN)
    assert(shared.arena.attemptsToday == 1 and shared.playerCurrency.coin == Arena.COIN_MIN)
    local migrated = { arena={date=os.date("%Y-%m-%d"),attemptsToday=0,winsToday=3,rank=50} }
    Arena.ensureDay(migrated)
    assert(migrated.arena.attemptsToday == 3 and migrated.arena.winsToday == nil)
    local balancedA = Arena.challengePower(123456, "balanced")
    local balancedB = Arena.challengePower(123456, "balanced")
    assert(balancedA == balancedB and balancedA == math.floor(123456 * Arena.RISKS[2].multiplier),
        "mesma dificuldade deve produzir poder reproduzivel")
    local rival = CharacterData.sampleRoster[1]
    local arenaTeam = BattleTeamBuilder.enemy(CharacterData, {
        mode = "arena", enemy = { id = rival.id },
    }, 9, 6)
    assert(#arenaTeam == 1 and arenaTeam[1].id == rival.id,
        "Arena deve enfrentar somente o personagem escolhido")
    assert(#Dis.quickSelect(shared) == 0)
    local blocked, lockReason = Dis.execute(shared, {c2})
    assert(not blocked and lockReason:find("protegido"))
    shared.characterLocks[c2.id] = nil
    local removed = Dis.execute(shared, {c2})
    assert(removed and #shared.ownedCharacters == 1 and shared.profile.avatarId == nil)
    assert(saves == 2)
end)

test("daily_and_market", function()
    local Daily = require("app.logic.DailyLogin")
    local Monthly = require("app.logic.MonthlyLogin")
    local LoginRewards = require("app.data.LoginRewardData")
    local Market = require("app.logic.BellyMarket")
    local shared = {
        accountCreatedAt=os.time(), dailyLogin={weekKey=Daily.weekKey(),dayIndex=0,lastClaimDate=""},
        playerCurrency={coin=0,diamond=1000}, bellyMarket={claimed={}}, save=function() end
    }
    local ok, day = Daily.claim(shared)
    assert(ok and day == 1 and not Daily.canClaim(shared))
    local claimed, amount = Market.claim(shared, 1, 3600)
    assert(claimed and amount > 0)
    assert(not Market.claim(shared, 1, 3600))
    assert(Daily.accountWeek({ accountCreatedAt=os.time() + 999999 }, os.time()) == 0)

    local created = os.time({year=2026,month=7,day=10,hour=23,min=30,sec=0})
    local weekLater = os.time({year=2026,month=7,day=17,hour=1,min=0,sec=0})
    assert(Daily.accountDay({accountCreatedAt=created}, weekLater) == 7)
    local migrationSaves = 0
    local migrated = { accountCreatedAt=created,
        dailyLogin={weekKey="2026-W28",dayIndex=3,lastClaimDate=""},
        save=function() migrationSaves=migrationSaves+1 end }
    assert(Daily.ensureWeek(migrated, weekLater))
    assert(migrated.dailyLogin.weekKey == "account-W1" and migrated.dailyLogin.dayIndex == 3)
    assert(migrationSaves == 1)
    migrated.dailyLogin.weekKey = "account-W0"
    assert(Daily.ensureWeek(migrated, weekLater) and migrated.dailyLogin.dayIndex == 0)

    local plan = Monthly.plan({ accountCreatedAt=os.time(), dailyLogin={dayIndex=0} })
    for week, entry in ipairs(plan) do
        assert(entry.character.id == LoginRewards.firstMonthWeeklyCharacterIds[week],
            "calendario mensal divergiu da fonte de recompensas")
        local weeklyState = {
            accountCreatedAt=os.time() - (week - 1) * 7 * 86400,
            dailyLogin={dayIndex=0},
        }
        assert(Daily.weekPrize(weeklyState).character.id == entry.character.id,
            "premio anunciado divergiu do calendario mensal")
    end
end)

test("guild_limits", function()
    local Guild = require("app.logic.Guild")
    local guild = { date=os.date("%Y-%m-%d"), dungeonAttemptsUsed=0,
        energySlotsUnlocked=4, energyLastCollect=881, redEnvelopeClaimed=false,
        warPoints=0, warRoundsUsed=0 }
    local income, changed = Guild.collectEnergyIncome(guild, 1000)
    assert(changed and income == 2000 and guild.energyLastCollect == 941)
    local noIncome, unchanged = Guild.collectEnergyIncome(guild, 970)
    assert(noIncome == 0 and not unchanged and guild.energyLastCollect == 941)
    for i = 1, Guild.WAR_MAX_ROUNDS do
        local ok, won, points, remaining = Guild.attemptWar(guild, 100, 50)
        assert(ok and won and points == Guild.WAR_WIN_POINTS)
        assert(remaining == Guild.WAR_MAX_ROUNDS - i)
    end
    local blocked, reason = Guild.attemptWar(guild, 100, 50)
    assert(not blocked and reason == "sem rodadas restantes")
    assert(guild.warPoints == Guild.WAR_MAX_ROUNDS * Guild.WAR_WIN_POINTS)
end)

test("friends_local_accounts", function()
    local Friends = require("app.logic.Friends")
    assert(Friends.selfTest())
    local CharacterData = require("app.logic.CharacterData")
    local BattleTeamBuilder = require("app.battle.BattleTeamBuilder")
    local ids = {}
    for index = 1, 6 do ids[index] = CharacterData.sampleRoster[index].id end
    local team = BattleTeamBuilder.enemy(CharacterData, {
        mode = "friend", enemyTeam = ids,
    }, 1, 6)
    assert(#team == 6 and team[1].id == ids[1] and team[6].id == ids[6],
        "batalha amistosa deve preservar a formacao salva")
end)

test("shop_tower_boss_campaign", function()
    local Shop = require("app.logic.ShopStock")
    local Tower = require("app.logic.TrialTower")
    local Boss = require("app.logic.WorldBoss")
    local BossData = require("app.logic.WorldBossData")
    local Formation = require("app.logic.Formation")
    local Campaign = require("app.logic.Campaign")
    local CampaignBackgroundData = require("app.logic.CampaignBackgroundData")
    local saves = 0
    local shared = {
        playerCurrency={coin=0,diamond=100000,energy=0}, inventory={},
        shopStock={date="",count=0,items={}},
        trialTower={floor=10,best=10,milestonesClaimed={}},
        worldBoss={date=os.date("%Y-%m-%d"),bossHp=Boss.BOSS_MAX,attacksToday=0,totalDamage=0,milestonesClaimed={}},
        campaign={cleared={},unlockedIndex=1}, formation={selectedIds={CharacterData.sampleRoster[1].id}},
        charProgress={}, characterShards={}, save=function() saves=saves+1 end
    }
    Boss.ensureDay(shared)
    assert(Boss.currentBoss(shared).id == shared.worldBoss.bossId and #BossData.BOSSES >= 3,
        "chefe diario deve vir do rodizio curado")
    local mainId = shared.formation.selectedIds[1]
    local bossFormation = Boss.formationShared(shared)
    Formation.place(bossFormation, 1, CharacterData.sampleRoster[2].id)
    assert(shared.formation.selectedIds[1] == mainId
        and shared.worldBoss.formation.slots[1] == CharacterData.sampleRoster[2].id,
        "formacao do World Boss nao pode alterar a principal")
    Shop.ensureDay(shared, ITEMS)
    assert(#shared.shopStock.items == math.min(Shop.SLOTS, #ITEMS))
    local oldDiamond = shared.playerCurrency.diamond
    assert(Shop.doRefresh(shared, ITEMS))
    assert(shared.playerCurrency.diamond < oldDiamond)
    for i = 2, Shop.MAX_REFRESHES do assert(Shop.doRefresh(shared, ITEMS)) end
    local limitOk, _, limitReason = Shop.doRefresh(shared, ITEMS)
    assert(not limitOk and limitReason == "limit" and Shop.refreshCost(Shop.MAX_REFRESHES) == nil)
    local coinBeforeTower = shared.playerCurrency.coin
    local diamondBeforeTower = shared.playerCurrency.diamond
    saves = 0
    local tower = Tower.challenge(shared, Tower.floorPower(10))
    assert(tower.won and tower.milestone and shared.inventory.xp_big == 2)
    assert(shared.playerCurrency.coin == coinBeforeTower + tower.coin)
    assert(shared.playerCurrency.diamond == diamondBeforeTower + tower.diamondBonus)
    assert(saves == 1 and shared.trialTower.milestonesClaimed[tower.milestone])
    for i = 1, Boss.FREE_ATTACKS do assert(Boss.attack(shared, 10000)) end
    assert(not Boss.attack(shared, 10000))
    shared.worldBoss.attacksToday = 0
    assert(not Boss.attack(shared, -100))
    shared.worldBoss.bossHp = 10
    local coinBeforeKill = shared.playerCurrency.coin
    local killing = Boss.attack(shared, 1000000)
    assert(killing and killing.dmg == 10 and shared.worldBoss.bossHp == 0)
    assert(shared.playerCurrency.coin == coinBeforeKill + killing.coin + killing.bonus)
    shared.worldBoss.totalDamage = Boss.MILESTONES[1].dmg
    saves = 0
    local claimed = Boss.claimMilestone(shared, 1)
    assert(claimed and saves == 1 and shared.worldBoss.milestonesClaimed[1])
    shared.trialTower.floor = -50
    Tower.ensure(shared)
    assert(shared.trialTower.floor == 1 and Tower.floorPower(-2) == Tower.floorPower(1))
    local firstId = Campaign.flatStages()[1].stage.id
    local originalBackgroundCount = #CampaignBackgroundData.POOL
    CampaignBackgroundData.POOL[#CampaignBackgroundData.POOL + 1] = {
        id = "test_background", group = "test", file = "test.png",
    }
    assert(Campaign.backgroundForIndex(originalBackgroundCount + 1).id == "test_background",
        "nova paisagem deve entrar no rodizio sem alterar codigo")
    CampaignBackgroundData.POOL[#CampaignBackgroundData.POOL] = nil
    assert(Campaign.battleSetupFor(Campaign.flatStages()[1]).targetPower == Campaign.flatStages()[1].stage.power)
    local reward, first = Campaign.completeStage(shared, firstId)
    assert(first and reward)
    local replay = Campaign.completeStage(shared, firstId)
    assert(replay == nil and saves > 0)
end)

test("tower_roguelike_and_explore_battles", function()
    local Tower = require("app.logic.TrialTower")
    local Explore = require("app.logic.AdventureExplore")
    local saves = 0
    local shared = {
        playerCurrency={coin=0,diamond=200,energy=0,food=0}, inventory={},
        trialTower={floor=3,best=3,milestonesClaimed={},blessings={}},
        explore={date=os.date("%Y-%m-%d"),searchesUsed=0},
        save=function() saves=saves+1 end,
    }

    local tower = Tower.resolveBattle(shared, true)
    assert(tower.won and tower.floor == 3 and tower.blessing,
        "andar 3 deve liberar uma escolha roguelike")
    assert(shared.trialTower.floor == 4 and shared.trialTower.pendingBlessing)
    local chosen, blessing = Tower.chooseBlessing(shared, "fury")
    assert(chosen and blessing.id == "fury" and not shared.trialTower.pendingBlessing)
    local stats = Tower.applyBlessings(shared,
        {atk=100,hp=100,defPhysical=100,defMagical=100,critRate=0})
    assert(math.floor(stats.atk + 0.5) == 115, "Furia da Torre nao foi aplicada")
    shared.trialTower.pendingBlessing = true
    assert(Tower.chooseBlessing(shared, "reserve"))
    assert(Tower.startingSpBonus(shared) == 15, "Reserva deve carregar SP no proximo andar")

    local blessingSnapshot = shared.trialTower.blessings.reserve
    local lossFloor = shared.trialTower.floor
    local lost = Tower.resolveBattle(shared, false)
    assert(not lost.won and lost.continueCost == Tower.continuationCost(lossFloor))
    assert(next(shared.trialTower.blessings) == nil and shared.trialTower.pendingContinuation,
        "derrota deve zerar bencaos e guardar a opcao de continuar")
    local diamondsBeforeContinue = shared.playerCurrency.diamond
    assert(Tower.continueAfterLoss(shared))
    assert(shared.trialTower.blessings.reserve == blessingSnapshot
        and shared.trialTower.floor == lossFloor
        and shared.playerCurrency.diamond == diamondsBeforeContinue - Tower.continuationCost(lossFloor),
        "continuacao paga deve preservar andar e bencaos")
    Tower.resolveBattle(shared, false)
    assert(Tower.declineContinuation(shared) and next(shared.trialTower.blessings) == nil,
        "recusar continuacao deve manter as bencaos zeradas")

    assert(Explore.begin(shared))
    assert(shared.explore.pending and shared.explore.searchesUsed == 0,
        "Explorar deve abrir batalha antes de consumir a tentativa")
    local loss = Explore.resolveBattle(shared, false)
    assert(not loss.won and shared.explore.searchesUsed == 1 and not shared.explore.pending)
    shared.explore.searchesUsed = Explore.FREE_PER_DAY
    local needsConfirm, reason = Explore.begin(shared)
    assert(not needsConfirm and reason == "confirm")
    local diamonds = shared.playerCurrency.diamond
    assert(Explore.begin(shared, true))
    Explore.resolveBattle(shared, false)
    assert(shared.playerCurrency.diamond == diamonds - Explore.EXTRA_COST,
        "expedicao extra deve descontar diamantes ao resolver a batalha")
    assert(saves > 0)
end)
