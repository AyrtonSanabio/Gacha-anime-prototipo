-- Estado compartilhado entre cenas (o framework mvc não repassa parâmetros no
-- enterScene) - ex.: qual personagem foi selecionado no roster, moeda/pity do
-- jogador, progresso de equipamento/guilda/eventos/correio/amigos.
--
-- PERSISTÊNCIA (app/persistence.lua): o subconjunto listado em PERSISTED_KEYS é
-- salvo em disco e recarregado no boot -- moeda/stamina/diamante/comida,
-- volume/música/fundo, pity e progresso sobrevivem ao fechar o app. Chame
-- `require("app.shared_state").save()` depois de mexer em qualquer um deles.
local Persistence = require("app.persistence")
local StateMerge = require("app.logic.StateMerge")
local CharacterData = require("app.logic.CharacterData")
local PlayerStatistics = require("app.logic.PlayerStatistics")
local Mailbox = require("app.logic.Mailbox")
local MailTriggers = require("app.logic.MailTriggers")

local state = {
    selectedCharacter = nil,

    playerCurrency = {
        coin = 82799000,
        -- alto de proposito pra facilitar TESTE (build pessoal) -- usuario pediu
        diamond = 100000000,
        -- energia = stamina/resistência do jogo-fonte (体力), o mesmo recurso;
        -- o botão Fight cobra daqui.
        energy = 6555,
        -- "comida" com teto, recurso visto no HUD do jogo original (ex. 16/141)
        food = 141,
    },

    -- pityState no formato esperado por Economy.rollGacha (rollsSinceRare/luckAccumulated)
    gachaPity = {
        rollsSinceRare = 0,
        luckAccumulated = 0,
    },

    -- recrutamento multi-anime (Recruit.lua): freeAt["<slug>__<pool>"] =
    -- os.time() do último grátis usado (cooldown de 2h por pool, decisão do
    -- usuário 2026-07-10). recruitAnime = banner aberto (efêmero, não salva).
    recruit = {
        freeAt = {},
    },
    recruitAnime = nil,

    -- Belly Market (loja temporária, BellyMarket.lua): claimed[i] = número da
    -- janela de 30 min em que a oferta i foi pega (renova a cada janela)
    bellyMarket = {
        claimed = {},
    },

    -- Profile (espec §2): nome editável, avatar = retrato de personagem
    -- possuído, id de conta gerado uma vez, códigos já resgatados
    profile = {
        name = "Capitão",
        avatarId = nil,
        accountId = nil,
        redeemed = {},
    },

    -- ARTEFATOS equipados por personagem (espec §3/D1): [charId] = { slots
    -- 1..4 -> chave do item }; equipar consome do inventário, tirar devolve
    charEquip = {},

    -- equipamento por slot: tier 0-18 (branco->lendário, Equipment.lua),
    -- awaken 0-5 (despertar). Valores iniciais batem com o que a
    -- EquipmentScene já mostrava hardcoded antes da Fase 3.
    equipment = {
        Weapon    = { tier = 5, awaken = 0 },
        Armor     = { tier = 4, awaken = 0 },
        Helmet    = { tier = 3, awaken = 0 },
        Boots     = { tier = 2, awaken = 0 },
        Accessory = { tier = 1, awaken = 0 },
        Ring      = { tier = 0, awaken = 0 },
    },

    -- sistemas avançados de guilda (Guild.lua, numeros reais do union_config.txt)
    guild = {
        date = "",               -- reset diário por data real (masmorra/envelope)
        dungeonAttemptsUsed = 0,
        energySlotsUnlocked = 4,
        energyLastCollect = nil, -- os.time() da última coleta (nil = nunca coletou)
        redEnvelopeClaimed = false,
        warPoints = 0,
        warRoundsUsed = 0,
    },

    -- guerra de facção / 国战 (app/logic/FactionWar.lua)
    factionWar = { supply = 6000, honor = 0, kills = 0 },

    -- modos extras (Fase 7): arena PvP / world boss / torre de desafio / exploração
    arena = { date = "", attemptsToday = 0, rank = 5000 },
    -- worldBoss: dano acumulado da "temporada" e marcos de recompensa já pegos
    -- (App/logic/WorldBoss.lua). bossHp/attacksToday resetam por dia.
    worldBoss = { date = "", bossHp = 50000000, attacksToday = 0, totalDamage = 0, milestonesClaimed = {} },
    -- trialTower: andar atual + melhor andar já alcançado + marcos resgatados
    trialTower = { floor = 1, best = 1, milestonesClaimed = {} },
    explore = { date = "", searchesUsed = 0 },

    -- CAMPANHA (app/logic/Campaign.lua): fases limpas (por id) e maior índice
    -- global desbloqueado. Progresso não-econômico, persiste.
    campaign = { cleared = {}, unlockedIndex = 1 },

    -- RENDA OFFLINE (app/logic/OfflineRewards.lua): quando o jogador foi visto
    -- pela última vez. O módulo ancora nisso pra calcular o que rendeu fora.
    offline = { lastSeen = nil },

    -- Contadores permanentes da conta e das batalhas. A coleta comeca na
    -- versao em que PlayerStatistics entrou; saves antigos sao migrados.
    statistics = PlayerStatistics.defaultState(),

    -- eventos: tarefas diárias (o login de 7 dias virou dailyLogin abaixo,
    -- por DATA real; loginDayClaimed antigo foi aposentado)
    events = {
        taskProgress = { battlesFought = 0, recruitsDone = 0, energySpent = 0, itemsOpened = 0 },
        taskClaimed = { false, false, false, false },
    },

    -- LOGIN DIÁRIO por DATA REAL (app/logic/DailyLogin.lua): um resgate por dia
    -- de calendário, avançando pelas 7 recompensas. lastClaimDate no formato
    -- "YYYY-MM-DD"; dayIndex = quantos dias já foram resgatados.
    dailyLogin = {
        lastClaimDate = "",
        dayIndex = 0,
    },

    -- estado dos minijogos de evento (roleta / ovos-martelo / achar-o-prêmio):
    -- tentativas grátis por dia, resetadas quando a data real muda (Events.lua)
    eventState = {
        date = "",
        roulette = { used = 0 },
        eggs = { used = 0 },
        find = { used = 0 },
        rps = { used = 0 },
    },

    -- MISSÕES DIÁRIAS (app/logic/Missions.lua): só a data de reset mora aqui;
    -- o progresso vem de events.taskProgress e o resgate de events.taskClaimed.
    missions = { date = "" },

    -- QUESTLINES DIÁRIAS (app/logic/Quests.lua): quais linhas já tiveram a
    -- recompensa final resgatada (o passo atual é derivado do taskProgress).
    quests = { lineClaimed = {} },

    -- LOJA com refresh (app/logic/ShopStock.lua): estoque rolado, reseta por dia
    shopStock = { date = "", count = 0, items = {} },

    -- MINERAÇÃO: 10 escavações grátis/dia + pagas (custo dobrando), reseta por dia
    mining = { date = "", freeUsed = 0, paidUsed = 0 },

    -- correio: resgate persistente por índice de mensagem
    mail = Mailbox.defaultState(),

    -- amigos: presente diário por índice de amigo
    friends = {
        giftDate = "",
        giftClaimed = { false, false, false, false },
    },

    -- chat: lista de mensagens real (persiste durante a sessão -- mensagens
    -- enviadas pelo jogador ficam na lista, não é só mockup estático)
    chat = {
        messages = {
            { text = "alguem ja pegou o boss de hoje?", me = false },
            { text = "ainda nao, bora fazer squad",     me = false },
            { text = "bora, me chama",                  me = true  },
            { text = "consegui S rank no evento!",      me = false },
        },
    },

    -- configurações: volume (0.0-1.0) e faixa de música atual, aplicadas de
    -- verdade via audio.setMusicVolume/setSoundsVolume (SettingsScene.lua)
    settings = {
        musicVolume = 1.0,
        soundVolume = 1.0,
        trackIndex = 1,
        backgroundIndex = 1,
        -- guarda o volume de antes de mutar, pra restaurar ao desmutar
        musicVolumeBeforeMute = 1.0,
        musicMuted = false,
    },

    -- time selecionado na RosterScene (ids de CharacterData.sampleRoster) --
    -- default = todos os heróis recrutáveis atuais, mesmo comportamento que
    -- a FormationScene já tinha antes da tela de Roster existir
    -- formação: Formation.lua cria/mantém formation.slots (grid de 6, 0=vazio)
    -- a partir daqui na 1ª vez; selectedIds é o espelho (só os não-vazios) que
    -- o hub/poder/batalha leem.
    formation = {
        selectedIds = { 5, 6, 7, 9, 13, 10 },
    },

    -- personagens que o jogador POSSUI (ganhos no gacha). Começa com o time
    -- inicial. A Crew/Formação só deixa usar quem está aqui; o gacha adiciona.
    ownedCharacters = { 5, 6, 7, 9, 10, 13 },
    -- fragmentos de duplicata: recrutar alguém repetido vira fragmentos
    -- (id do personagem -> quantidade)
    characterShards = {},

    -- progressão por personagem (app/logic/Progression.lua): nível/XP, estrelas
    -- extras e bônus de atributo das pedras. [id] = { level, xp, starPlus, hpB, atkB, defB, critB }
    charProgress = {},

    -- personagens protegidos contra desmontagem acidental
    characterLocks = {},

    -- inventário: comprar na Shop incrementa aqui de verdade, e a
    -- InventoryScene (botão Bag do HUD) mostra essas mesmas quantidades
    inventory = {
        food_01 = 12,
        food_02 = 12,
        food_03 = 12,
        food_04 = 12,
        food_05 = 12,
        food_06 = 12,
        food_07 = 12,
        food_08 = 12,
        food_10 = 12,
        food_11 = 12,
        food_12 = 12,
        food_13 = 12,
        food_14 = 12,
        food_15 = 12,
        food_16 = 12,
        food_17 = 12,
        food_18 = 12,
        food_19 = 12,
        food_20 = 12,
        food_21 = 12,
        food_22 = 12,
        food_23 = 12,
        food_24 = 12,
        food_25 = 12,
        food_26 = 12,
        food_27 = 12,
        food_28 = 12,
        food_29 = 12,
        food_30 = 12,
        food_31 = 12,
        food_32 = 12,
        food_33 = 12,
        food_34 = 12,
        food_35 = 12,
        food_36 = 12,
        food_37 = 12,
        food_38 = 12,
        food_39 = 12,
        food_40 = 12,
        food_41 = 12,
        food_42 = 12,
        food_43 = 12,
        food_44 = 12,
        food_45 = 12,
        food_46 = 12,
        food_47 = 12,
        food_48 = 12,
        food_49 = 12,
        food_50 = 12,
        food_51 = 12,
        food_52 = 12,
        food_53 = 12,
        food_54 = 12,
        food_55 = 12,
        stone_green1 = 8,
        stone_green2 = 8,
        stone_green3 = 8,
        stone_blue1 = 8,
        stone_blue2 = 8,
        stone_blue3 = 8,
        stone_purple1 = 8,
        stone_purple2 = 8,
        stone_purple3 = 8,
        stone_yellow1 = 8,
        stone_yellow2 = 8,
        stone_yellow3 = 8,
        stone_red1 = 8,
        stone_red2 = 8,
        stone_red3 = 8,
        stamina_1 = 15,
        stamina_2 = 15,
        stamina_3 = 15,
        xp_low = 10,
        xp_common = 10,
        xp_big = 10,
        xp_large = 10,
        xp_giant = 10,
        xp_ultra = 10,
        artifact_001 = 4,
        artifact_002 = 4,
        artifact_003 = 4,
        artifact_004 = 4,
        artifact_005 = 4,
        artifact_006 = 4,
        artifact_007 = 4,
        artifact_008 = 4,
        artifact_009 = 4,
        artifact_010 = 4,
        artifact_011 = 4,
        artifact_012 = 4,
        artifact_013 = 4,
        artifact_014 = 4,
        artifact_015 = 4,
        artifact_016 = 4,
        artifact_017 = 4,
        artifact_018 = 4,
        artifact_019 = 4,
        artifact_020 = 4,
        artifact_023 = 4,
        artifact_024 = 4,
        artifact_025 = 4,
        artifact_028 = 4,
        artifact_029 = 4,
        artifact_030 = 4,
        artifact_031 = 4,
        artifact_032 = 4,
        artifact_033 = 4,
        artifact_034 = 4,
        artifact_035 = 4,
        artifact_036 = 4,
        artifact_037 = 4,
        artifact_038 = 4,
        artifact_039 = 4,
        artifact_040 = 4,
        artifact_041 = 4,
        artifact_042 = 4,
        artifact_043 = 4,
        artifact_044 = 4,
        artifact_045 = 4,
        artifact_046 = 4,
        artifact_047 = 4,
        artifact_048 = 4,
        artifact_049 = 4,
        artifact_050 = 4,
        artifact_051 = 4,
        artifact_052 = 4,
        artifact_053 = 4,
        artifact_054 = 4,
        artifact_055 = 4,
        artifact_056 = 4,
        artifact_057 = 4,
        artifact_058 = 4,
        artifact_059 = 4,
        artifact_060 = 4,
        artifact_061 = 4,
        artifact_062 = 4,
        artifact_063 = 4,
        artifact_064 = 4,
        artifact_065 = 4,
        artifact_066 = 4,
        artifact_067 = 4,
        artifact_068 = 4,
        artifact_069 = 4,
        artifact_070 = 4,
        artifact_071 = 4,
        artifact_074 = 4,
        artifact_075 = 4,
        artifact_076 = 4,
        artifact_077 = 4,
        artifact_078 = 4,
        artifact_079 = 4,
        artifact_080 = 4,
        artifact_081 = 4,
        artifact_082 = 4,
        artifact_083 = 4,
        artifact_084 = 4,
        artifact_085 = 4,
        artifact_086 = 4,
        artifact_087 = 4,
        artifact_088 = 4,
        artifact_089 = 4,
        artifact_090 = 4,
        artifact_091 = 4,
        artifact_094 = 4,
        artifact_095 = 4,
        artifact_096 = 4,
        artifact_097 = 4,
        artifact_098 = 4,
        artifact_099 = 4,
        artifact_100 = 4,
        artifact_101 = 4,
        artifact_102 = 4,
        artifact_103 = 4,
        artifact_104 = 4,
        chest_bronze = 2,
        chest_gift = 2,
        chest_premium = 2,
    },
}

-- ============================================================
-- Persistência: hidrata o estado do disco no boot e salva quando muda.
-- ============================================================

-- deep-merge: parte dos defaults e sobrepõe o que veio do save. Campos/itens
-- adicionados DEPOIS de o save ter sido gravado continuam vindo dos defaults,
-- então atualizar o jogo nunca zera nem perde progresso já salvo.
-- só este subconjunto vai pro disco (nada de funções nem estado efêmero de UI)
local PERSISTED_KEYS = {
    "playerCurrency", "settings", "gachaPity", "recruit", "accountCreatedAt", "bellyMarket", "profile", "charEquip", "equipment",
    "inventory", "events", "mail", "friends", "guild", "formation",
    "dailyLogin", "eventState", "ownedCharacters", "characterShards",
    "missions", "quests", "charProgress", "characterLocks", "shopStock", "mining", "factionWar",
    "arena", "worldBoss", "trialTower", "explore", "campaign", "offline", "statistics",
}

local function gatherPersistent()
    local out = {}
    for _, key in ipairs(PERSISTED_KEYS) do
        out[key] = state[key]
    end
    return out
end

local saved = Persistence.load()
local statisticsNeedsLegacySeed = saved ~= nil and type(saved.statistics) ~= "table"
local mailNeedsLegacySeed = saved == nil
    or type(saved.mail) ~= "table"
    or type(saved.mail.messages) ~= "table"
if saved then
    StateMerge.deepMerge(state, saved)
end

local bootNeedsSave = false

if PlayerStatistics.migrate(state, {
    seedLegacy = statisticsNeedsLegacySeed,
    now = os.time(),
}) then
    bootNeedsSave = true
end

if Mailbox.migrate(state, {
    seedDefaults = mailNeedsLegacySeed,
    now = os.time(),
}) then
    bootNeedsSave = true
end

if MailTriggers.sync(state, os.time()) then
    bootNeedsSave = true
end

-- Remove do save referências a personagens que deixaram o catálogo. Dados de
-- progresso permanecem guardados para permitir uma futura reativação da skin.
local activeCharacterIds = {}
for _, character in ipairs(CharacterData.sampleRoster) do
    activeCharacterIds[character.id] = true
end

local function filterActiveCharacterIds(ids)
    local filtered = {}
    for _, id in ipairs(ids or {}) do
        if activeCharacterIds[id] then filtered[#filtered + 1] = id end
    end
    return filtered
end

local ownedCount = #(state.ownedCharacters or {})
state.ownedCharacters = filterActiveCharacterIds(state.ownedCharacters)
if #state.ownedCharacters ~= ownedCount then bootNeedsSave = true end

if state.formation then
    if state.formation.slots then
        for position, id in ipairs(state.formation.slots) do
            if id ~= 0 and not activeCharacterIds[id] then
                state.formation.slots[position] = 0
                bootNeedsSave = true
            end
        end
    end
    local selectedCount = #(state.formation.selectedIds or {})
    state.formation.selectedIds = filterActiveCharacterIds(state.formation.selectedIds)
    if #state.formation.selectedIds ~= selectedCount then bootNeedsSave = true end
end

-- MIGRAÇÃO dos slots de equipamento tipados (2026-07-16): saves antigos
-- tinham 4 slots genéricos; reposiciona cada artefato no slot do seu tipo
-- (anel/capacete/bota/peitoral/luva/colar) ou devolve pro inventário.
do
    local Progression = require("app.logic.Progression")
    local ITEMS = require("app.items")
    if Progression.migrateCharEquip(state, ITEMS) then bootNeedsSave = true end
end

-- data de criação da conta (login semanal: 1º mês = personagem completo por
-- semana; depois só fragmentos). Saves antigos ganham a data de agora.
if not state.accountCreatedAt then
    state.accountCreatedAt = os.time()
    bootNeedsSave = true
end

-- ID de conta: 16 dígitos, gerado UMA vez e permanente (padrão C3)
if not state.profile.accountId then
    local seed = os.time() + math.floor((os.clock() * 100000) % 100000)
    local rng = seed
    local digits = {}
    for i = 1, 16 do
        rng = (rng * 1103515245 + 12345) % 2147483648
        digits[i] = tostring(rng % 10)
    end
    -- primeiro dígito nunca zero
    if digits[1] == "0" then digits[1] = "7" end
    state.profile.accountId = table.concat(digits)
    bootNeedsSave = true
end

-- Salva o estado atual no disco. Chamada onde moeda/stamina/diamante/comida/
-- volume/música/fundo/progresso mudam.
function state.save()
    Mailbox.purgeExpired(state, os.time())
    MailTriggers.sync(state, os.time())
    Persistence.save(gatherPersistent())
end

if bootNeedsSave then state.save() end

return state
