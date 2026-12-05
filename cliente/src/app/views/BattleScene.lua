local StateService = require("app.services.StateService")
--[[
BattleScene.lua

PALCO DE BATALHA (reescrito 2026-07-23): os dois times aparecem de CORPO INTEIRO
em tamanho grande, se enfrentando no mesmo palco, conforme a foto de referencia
do usuario. A geometria (posicao, altura, escada de profundidade, espelhamento)
mora em app/logic/BattleStage.lua -- aqui so se consome. A analise proporcional
da referencia esta em docs/PALCO_DE_BATALHA_2026-07-23.md.

O que NAO mudou: Combat/Skills/Effects/BattleConfig e a cinematica de ataque
(combat_animation.lua). A batalha resolve exatamente como antes; mudou so a
apresentacao.
]]

local ViewBase = cc.load("mvc").ViewBase
local BattleScene = class("BattleScene", ViewBase)

local ui = require("app.ui")
local Combat = require("app.logic.Combat")
local Config = require("app.logic.BattleConfig")
local Effects = require("app.logic.Effects")
local Skills = require("app.logic.Skills")
local CombatAnimation = require("app.combat_animation")
local CombatAudio = require("app.logic.CombatAudio")
local ReactionPlayer = require("app.logic.CombatReactionPlayer")
local CameraDirector = require("app.logic.CombatCameraDirector")
local ScreenFxDirector = require("app.logic.CombatScreenFxDirector")
local PresentationController = require("app.logic.CombatPresentationController")
local Stage = require("app.logic.BattleStage")
local BattleFacing = require("app.logic.BattleFacing")
local BattleTeamBuilder = require("app.battle.BattleTeamBuilder")
local BattleHudFactory = require("app.battle.BattleHudFactory")
local BattleReport = require("app.logic.BattleReport")
local BattlePreview = require("app.logic.BattlePreview")
local BattleSelection = require("app.battle.BattleSelection")
local BattleChoicePanel = require("app.battle.BattleChoicePanel")
local PlayerStatistics = require("app.logic.PlayerStatistics")
local BattleReportOverlay = require("app.views.BattleReportOverlay")
local HudIdle = require("app.hud_idle_data")
local StatusCatalog = require("app.characters.CharacterStatusCatalog")

-- Cores dos realces de chao. Regra do projeto: destaque de personagem e SEMPRE
-- brilho, nunca moldura retangular (docs/PALCO_DE_BATALHA_2026-07-23.md, sec. 4).
local GLOW = {
    ready    = { 0.98, 0.80, 0.26 },   -- pode agir nesta rodada
    ultimate = { 1.00, 0.30, 0.24 },   -- ultimate carregada
    target   = { 1.00, 0.55, 0.10 },   -- alvo valido da escolha atual
}

local TEAM_TINT = {
    player = { hp = cc.c4b(78, 205, 105, 255), text = cc.c3b(220, 240, 255) },
    enemy  = { hp = cc.c4b(228, 82, 82, 255),  text = cc.c3b(255, 220, 215) },
}

local stringSeed = BattleTeamBuilder.seed
local makeTextButton = BattleHudFactory.textButton
local formatCombatNumber = BattleHudFactory.formatNumber
local footGlow = BattleHudFactory.footGlow
local setGlow = BattleHudFactory.setGlow
local targetArrow = BattleHudFactory.targetArrow

function BattleScene:showWithScene(transition, time, more)
    return ViewBase.showWithScene(self, transition or "PAGETURN", time or 0.46, more)
end

function BattleScene:onCreate()
    local CharacterData = require("app.logic.CharacterData")
    local Formation = require("app.logic.Formation")
    local Progression = require("app.logic.Progression")
    local shared = require("app.shared_state")

    local pending = shared.pendingBattle or {
        mode = "quick", returnScene = "MainScene",
        enemy = { targetPower = Config.quickFightPower },
    }
    local W, H, cx = display.width, display.height, display.cx

    audio.playMusic("sounds/bgm_battle.mp3", true)
    local battlefieldRoot = cc.Node:create()
    self:addChild(battlefieldRoot)
    local background = display.newSprite("hud/battle_arena_bg.png"):addTo(battlefieldRoot)
    background:setPosition(display.cx, display.cy)
    local bgSize = background:getContentSize()
    background:setScaleX(W / math.max(1, bgSize.width))
    background:setScaleY(H / math.max(1, bgSize.height))
    -- escurecimento mais leve que o do layout de cards: agora a arte dos
    -- personagens e o assunto principal da tela e nao pode ficar apagada.
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 96), W, H)
    dim:setPosition(display.left, display.bottom)
    battlefieldRoot:addChild(dim)

    -- Efeitos de tela pertencem ao palco, mas ficam abaixo do HUD de retratos.
    -- Assim um flash reforca o impacto sem apagar HP, SP ou selecao de alvo.
    local screenFxLayer = cc.LayerColor:create(cc.c4b(255, 255, 255, 255), W, H)
    screenFxLayer:setPosition(display.left, display.bottom)
    screenFxLayer:setOpacity(0)
    screenFxLayer:setVisible(false)
    self:addChild(screenFxLayer, 58)
    local cameraDirector = CameraDirector.new(battlefieldRoot)
    local screenFxDirector = ScreenFxDirector.new(screenFxLayer)
    local presentation = PresentationController.new({
        camera = cameraDirector,
        screen = screenFxDirector,
    })

    local formationOk, formationReason = Formation.validateForBattle(shared, CharacterData)
    if not formationOk then
        shared.pendingBattle = nil
        ui.toast(self, formationReason, { duration = 1.8, w = 520 })
        self:runAction(cc.Sequence:create(
            cc.DelayTime:create(1.0),
            cc.CallFunc:create(function() ui.enterPageScene(self, "FormationScene") end)))
        return
    end
    shared.pendingBattle = nil

    local playerChars = BattleTeamBuilder.player(shared, Formation, CharacterData)
    local playerUnits, playerLevels = {}, {}
    -- playerPower e enemyBasePower precisam da MESMA base (stats de ficha):
    -- medir o jogador pela unidade de combate inflava o poder com o
    -- combatHpMultiplier e puxava a escala do inimigo (ate ATK) pra cima.
    local playerPower = 0
    for slot = 1, Config.teamSize do
        local character = playerChars[slot]
        local stats, level = Progression.effectiveStats(shared, character)
        if pending.mode == "tower" then
            require("app.logic.TrialTower").applyBlessings(shared, stats)
        end
        playerLevels[slot] = level
        playerPower = playerPower + CharacterData.combatPowerFromStats(stats)
        playerUnits[slot] = Combat.makeUnit(character, stats, "player", slot)
    end

    local seed = stringSeed(pending and pending.stageId or os.date("%Y%m%d"))
    local enemyChars = BattleTeamBuilder.enemy(CharacterData, pending, seed, Config.teamSize)
    local isBossBattle = pending and pending.enemy and pending.enemy.boss == true
    local enemyBaseStats, enemyBasePower = {}, 0
    for slot, character in ipairs(enemyChars) do
        local enemyLevel = pending.enemyLevels and pending.enemyLevels[slot] or playerLevels[slot]
        enemyBaseStats[slot] = CharacterData.getStatAtLevel(character, enemyLevel)
        enemyBasePower = enemyBasePower + CharacterData.combatPowerFromStats(enemyBaseStats[slot])
    end
    -- Poder-alvo do MODO vale pra toda batalha que o fornecer (campanha comum,
    -- arena, quick fight) -- antes so o chefe usava e as demais escalavam pro
    -- poder do jogador, anulando a progressao (contrato COMBATE_6X6.md).
    local targetPower = (pending.enemy and pending.enemy.targetPower) or playerPower
    local enemyStatScale = targetPower / math.max(1, enemyBasePower)
    local enemyUnits = {}
    for slot, character in ipairs(enemyChars) do
        local boss = isBossBattle and slot == 1
        local slotScale = boss and enemyStatScale
            or enemyStatScale * (isBossBattle and Config.enemy.bossMinionDifficultyFactor or 1)
        local scaled = Combat.scaleOpponentBase(enemyBaseStats[slot], slotScale, {
            boss = boss,
            critRate = boss and (pending.enemy.critRate or 0.12) or 0.05,
        })
        scaled.id = character.id
        scaled.name = character.name
        scaled.type = character.charType or "atk"
        scaled.damageType = character.damageType or 1
        scaled.portrait = character.portrait
        scaled.fullbody = character.fullbody
        scaled.rarityName = character.rarityName
        scaled.slot = slot
        scaled.team = "enemy"
        scaled.boss = boss
        scaled.level = pending.enemyLevels and pending.enemyLevels[slot] or playerLevels[slot]
        scaled.kit = Skills.kitFor(character)
        enemyUnits[slot] = Combat.makeRawUnit(scaled)
    end

    local battle = Combat.newBattle(playerUnits, enemyUnits)
    local battleReport = BattleReport.new(playerUnits, enemyUnits)
    if pending.mode == "tower" then
        local bonus = require("app.logic.TrialTower").startingSpBonus(shared)
        for _, unit in ipairs(playerUnits) do
            unit.sp = math.min(unit.maxSp, unit.sp + bonus)
        end
    end
    -- Hook de captura, mesma familia de GACHA_TEST_SCENE/GACHA_TEST_SAVE_DIR que
    -- tools/capture_scenes.py ja usa. Sem ele a batalha congela no primeiro turno
    -- do jogador esperando um toque, e nenhuma captura mostra o combate rolando.
    -- Desligado no jogo normal (a variavel simplesmente nao existe).
    local autoPlay = os.getenv and os.getenv("GACHA_TEST_AUTOPLAY") == "1"
    local testSequenceRaw = os.getenv and os.getenv("GACHA_TEST_COMBAT_SEQUENCE") or nil
    local testCharacterId = tonumber(os.getenv and os.getenv("GACHA_TEST_COMBAT_CHARACTER") or "")
    local testActions = {}
    for action in tostring(testSequenceRaw or ""):gmatch("[^,%s]+") do
        if action == "basic" or action == "charged" or action == "ultimate" then
            testActions[#testActions + 1] = action
        end
    end
    local testSequenceActive = testCharacterId ~= nil and #testActions > 0
    local testStartedAt
    local testNow = os.clock
    pcall(function()
        local socket = require("socket")
        if socket and socket.gettime then testNow = socket.gettime end
    end)
    local function testTrace(...)
        if not testSequenceActive and not autoPlay then return end
        local now = testNow()
        testStartedAt = testStartedAt or now
        require("app.log").write("COMBAT_TEST", string.format("%.3f", now - testStartedAt), ...)
    end
    local battleOver, resultPending, paused, fast = false, false, false, false
    local order, orderIndex = {}, 1
    local round = 1
    local cards = { player = {}, enemy = {} }
    local history = {}
    local playerActed = {}
    local awaitingPlayerChoice = false
    local awaitingTargetChoice = false
    local selectedAttacker
    local validTargetSet = {}
    local playerChoiceCallback
    local targetChoiceCallback
    -- guardado separado de playerChoiceCallback: e o que o cancelamento devolve
    -- quando o jogador desiste da escolha de alvo e volta a escolher o atacante.
    local activePlayerChoice
    local selection
    local choicePanel
    local cancelTargetChoice
    local combatAnimation = CombatAnimation.create(self, ui, { playerUnits, enemyUnits })

    -- ============================================================
    -- HUD: retratos compactos em duas fileiras centrais. HP e ultimate saem dos
    -- pes dos personagens, liberando o palco e oferecendo alvos de toque estaveis.
    -- ============================================================
    local screen = {
        left = display.left, right = display.right, bottom = display.bottom,
        width = W, height = H,
    }
    local bands = Stage.hudBands(screen)
    local bottomBandH = math.max(40, bands.bottomY - display.bottom)

    ui.topBar(self, math.max(90, display.top - bands.topY))
    local bottomBand = cc.LayerColor:create(cc.c4b(6, 9, 16, 150), W, bottomBandH)
    bottomBand:setPosition(display.left, display.bottom)
    self:addChild(bottomBand, 58)

    local roundLabel = ui.titleLabel(self, "ROUND 1 / " .. Config.maxRounds,
        cx, display.top - 26, 19, cc.c3b(255, 226, 140))
    roundLabel:setLocalZOrder(62)
    local aliveLabel = ui.label(self, "6  x  6", cx, display.top - 48, 13,
        cc.c3b(255, 225, 120))
    aliveLabel:setLocalZOrder(62)
    local queueLabel = ui.label(self, "Fila: preparando...", cx, display.top - 68, 11,
        cc.c3b(225, 232, 245))
    queueLabel:setLocalZOrder(62)

    -- Log de combate: 3 linhas translucidas no canto superior esquerdo, abaixo
    -- do botao voltar. Deixou de ser um painel opaco no centro da tela.
    local historyLabels = {}
    for i = 1, 3 do
        historyLabels[i] = ui.label(self, "", display.left + 16,
            display.top - 76 - (i - 1) * 21, 11, cc.c3b(225, 228, 235), "left")
        historyLabels[i]:setLocalZOrder(62)
    end

    -- Banner fino do nome da habilidade. O DANO deixou de morar aqui: agora sobe
    -- flutuando sobre a cabeca do alvo, que e onde a acao esta acontecendo.
    local feedbackRoot = cc.Node:create()
    feedbackRoot:setPosition(cx, display.top - 102)
    feedbackRoot:setVisible(false)
    self:addChild(feedbackRoot, 64)
    local feedbackBg = cc.LayerColor:create(cc.c4b(8, 10, 16, 214), 460, 42)
    feedbackBg:setPosition(-230, -21)
    feedbackRoot:addChild(feedbackBg)
    local feedbackBorder = cc.DrawNode:create()
    feedbackBorder:drawSegment(cc.p(-230, -21), cc.p(230, -21), 1.2, cc.c4f(1, 0.82, 0.28, 0.9))
    feedbackBorder:drawSegment(cc.p(-230, 21), cc.p(230, 21), 1.2, cc.c4f(1, 0.82, 0.28, 0.9))
    feedbackRoot:addChild(feedbackBorder, 1)
    local feedbackSkill = ui.titleLabel(feedbackRoot, "", 0, 9, 15, cc.c3b(255, 226, 146))
    local feedbackDetail = ui.label(feedbackRoot, "", 0, -10, 10, cc.c3b(232, 234, 240))

    local actionLabel = ui.titleLabel(self, "Aguarde sua vez para escolher o atacante",
        cx, display.bottom + bottomBandH + 10, 13, cc.c3b(255, 232, 170))
    actionLabel:setLocalZOrder(62)

    local function showDetails(unit)
        BattleChoicePanel.show(self, {
            title = "HABILIDADES E ESTADOS",
            message = BattlePreview.details(unit), options = {}, cancelText = "FECHAR",
        })
    end

    -- O Goku SSJ troca de arte conforme o estado da transformacao. Enquanto
    -- transformado usa a folha dourada, e no turno de exaustao a arte abatida.
    -- Fora desses dois estados volta ao idle animado normal.
    local ARTE_POR_ESTADO = {
        [20029] = { ssjForm = "skin_ready_029_ssj.png", exhausted = "skin_ready_029_exausto.png" },
    }
    local function arteDoEstado(unit)
        local mapa = ARTE_POR_ESTADO[tonumber(unit.id)]
        if not mapa then return nil end
        local sp = unit.special or {}
        -- exausto tem precedencia: os dois nunca coexistem, mas se coexistissem
        -- o estado que o jogador precisa enxergar e o de vulnerabilidade.
        if sp.exhausted then return mapa.exhausted end
        if sp.ssjForm then return mapa.ssjForm end
        return nil
    end

    -- Troca a figura dentro do idleNode ja existente, sem remontar o card.
    -- CRITICO: card.figure precisa passar a apontar para a figura nova. As
    -- animacoes de ataque e de reacao a golpe rodam runAction em card.figure --
    -- se ele continuar apontando para o no que removeAllChildren destruiu, o
    -- primeiro golpe depois da troca trava a batalha.
    local function trocarArte(card, arquivo)
        if card.arteAtual == arquivo then return end
        card.arteAtual = arquivo
        card.idleNode:stopAllActions()
        card.idleNode:removeAllChildren()
        card.idleNode:setScale(1)
        card.idleNode:setOpacity(255)
        local spec = card.spec
        local figura
        if arquivo then
            figura = ui.plantFigure(card.idleNode, arquivo, 0, 0, spec.height,
                { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
        else
            local idleData = Stage.MOTION.idleFrames and HudIdle[tonumber(card.unit.id)] or nil
            if idleData then
                figura = ui.plantHudIdle(card.idleNode, idleData, 0, 0, spec.height,
                    { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
            end
            if not figura then
                figura = ui.plantFigure(card.idleNode, card.unit.fullbody or card.unit.portrait
                    or "roster_silhouette.png", 0, 0, spec.height,
                    { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
            end
            if figura and Stage.MOTION.breathe then
                ui.animateMainHudFigure(card.idleNode, 1, spec.slot * 0.13)
            end
        end
        -- se a arte nova falhar, e melhor manter a figura antiga viva do que
        -- deixar card.figure apontando para nada
        if figura then card.figure = figura end
    end

    -- Marcas declaradas no catalogo flutuam sobre o alvo. A cena nao conhece a
    -- lista de personagens nem reinventa cor, simbolo ou arte de cada marca.
    local function atualizarMarca(card, unit)
        local markers = Combat.isAlive(unit) and StatusCatalog.activeMarkers(unit) or {}
        local signatureParts = {}
        for _, status in ipairs(markers) do
            signatureParts[#signatureParts + 1] = status.key .. ":" .. tostring(status.dur or "")
        end
        local signature = table.concat(signatureParts, "|")
        if card.markSignature == signature then return end
        card.markSignature = signature
        if card.markNode then card.markNode:removeFromParent(); card.markNode = nil end
        if #markers == 0 then return end

        local root = cc.Node:create()
        root:setPosition(0, (card.figH or 120) + 48)
        card.readRoot:addChild(root, 13)
        for index, status in ipairs(markers) do
            local marker = status.marker
            local color = status.color or { 225, 105, 105 }
            local x = (index - (#markers + 1) / 2) * 38
            local iconRoot = cc.Node:create()
            iconRoot:setPosition(x, 0)
            root:addChild(iconRoot)
            if marker.asset then
                local sprite = ui.safeSprite(marker.asset)
                sprite:setScale(34 / math.max(1, sprite:getContentSize().height))
                iconRoot:addChild(sprite)
            elseif marker.shape == "coin" then
                local disc = cc.DrawNode:create()
                disc:drawDot(cc.p(0, 0), 16,
                    cc.c4f(color[1] / 255, color[2] / 255, color[3] / 255, 0.94))
                iconRoot:addChild(disc)
            else
                local wide = marker.shape == "page" or marker.shape == "square"
                local plate = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238),
                    wide and 32 or 25, wide and 25 or 25)
                plate:setPosition(wide and -16 or -12.5, -12.5)
                if marker.shape == "diamond" then plate:setRotation(45) end
                iconRoot:addChild(plate)
            end
            ui.titleLabel(iconRoot, marker.glyph, 0, 0, 9, cc.c3b(20, 18, 22))
            iconRoot:runAction(cc.RepeatForever:create(cc.Sequence:create(
                cc.EaseSineInOut:create(cc.MoveBy:create(0.65, cc.p(0, 5))),
                cc.EaseSineInOut:create(cc.MoveBy:create(0.65, cc.p(0, -5))))))
        end
        card.markNode = root
    end

    -- Estados defensivos ganham arte propria em vez do quadradinho colorido.
    -- A chave e o key do efeito; buff so cai em def_up quando o atributo e DEF.
    local ICONE_STATUS = {
        shield = "status_shield.png",
        frankyRebuild = "status_shield.png",
        susanoo = "status_shield.png",
        shieldDown = "status_shield_broken.png",
        undying = "status_immune.png",
        deathWard = "status_immune.png",
    }
    local function iconeDe(effect)
        if effect.key == "buff" and (effect.stat == "def" or effect.stat == "defPhysical"
                or effect.stat == "defMagical") then
            return "status_def_up.png"
        end
        return ICONE_STATUS[effect.key]
    end

    -- Numero que vai no chip. Acumulo guarda { value = N } e estado booleano
    -- guarda value = true -- pegar `value` cru imprimia "SSJtrue" no chip e, no
    -- caminho do icone, comparava booleano com numero e derrubava o refreshCard
    -- inteiro: sem brilho de alvo e sem toque, a batalha travava.
    -- Duracoes de 90+ sao "ate o fim da batalha" e nao viram numero.
    local function contagemDe(effect)
        if type(effect.value) == "number" and effect.value > 1 then return effect.value end
        if type(effect.dur) == "number" and effect.dur > 0 and effect.dur < 90 then
            return effect.dur
        end
        return nil
    end

    local function addStatusBadges(card, unit)
        card.statusRoot:removeAllChildren()
        local effects = Effects.activeList(unit)
        local count = math.min(4, #effects)
        local negativeCount, positiveCount = 0, 0
        local stunned, silenced
        for index = 1, count do
            local effect = effects[index]
            local negative = effect.polarity == "negative"
            if negative then negativeCount = negativeCount + 1 else positiveCount = positiveCount + 1 end
            stunned = stunned or effect.key == "stun" or effect.key == "control"
            silenced = silenced or effect.key == "silence"
            local x = (index - (count + 1) / 2) * 30
            -- Lua 5.1 nao tem goto: o caminho do sprite e o do chip ficam num
            -- if/else, e o sprite so vence se o asset existir de fato.
            local arquivo = iconeDe(effect)
            local sprite = arquivo and ui.assetUsable(arquivo) and ui.safeSprite(arquivo) or nil
            if sprite then
                sprite:setScale(22 / math.max(1, sprite:getContentSize().height))
                sprite:setPosition(x, 0)
                card.statusRoot:addChild(sprite)
                local numero = contagemDe(effect)
                if numero then
                    ui.titleLabel(card.statusRoot, tostring(numero), x + 10, -8, 8,
                        cc.c3b(250, 250, 250))
                end
            else
                local color = effect.color or (negative and { 225, 105, 105 } or { 115, 210, 150 })
                local chip = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238), 28, 18)
                chip:setPosition(x - 14, -9)
                card.statusRoot:addChild(chip)
                local numero = contagemDe(effect)
                local text = (effect.icon or effect.short or "FX")
                    .. (numero and tostring(numero) or "")
                ui.titleLabel(card.statusRoot, text, x, 0, 8, cc.c3b(18, 18, 18))
            end
        end

        if negativeCount > 0 then
            card.hudFrame:setColor(cc.c3b(210, 76, 82))
        elseif positiveCount > 0 then
            card.hudFrame:setColor(cc.c3b(80, 184, 125))
        else
            card.hudFrame:setColor(card.hudBaseColor)
        end

        card.controlRoot:removeAllChildren()
        card.controlRoot:setVisible(stunned or silenced or false)
        if stunned or silenced then
            local meta = Effects.KEYWORDS[stunned and "stun" or "silence"]
            local color = meta.color
            local plate = cc.LayerColor:create(cc.c4b(color[1], color[2], color[3], 238), 82, 22)
            plate:setPosition(-41, -11)
            card.controlRoot:addChild(plate)
            ui.titleLabel(card.controlRoot, stunned and "!!! ATORDOADO" or "X SILENCIO",
                0, 0, 9, cc.c3b(18, 18, 24))
        end
        if unit.boss then
            ui.label(card.statusRoot, "BOSS F" .. tostring(unit.bossPhase), 0, 17, 9,
                cc.c3b(255, 190, 80))
        end
    end

    -- ============================================================
    -- Um lutador do palco: figura de corpo inteiro plantada pelos pes, sombra e
    -- realces de chao. Tres wrappers empilhados
    -- (body / hover / idle) pra investida, levitacao de selecao e respiro
    -- rodarem juntos sem uma acao cancelar a outra.
    -- ============================================================
    -- Leitura sobre o campo (status/seta) e HUD de retratos sao camadas separadas.
    -- A cinematica continua acima delas (z 55+).
    local readLayer = cc.Node:create()
    battlefieldRoot:addChild(readLayer, 50)
    local portraitHudLayer = cc.Node:create()
    self:addChild(portraitHudLayer, 61)

    local hudCardW, hudCardH, hudGap = 78, 50, 7
    local hudRowW = hudCardW * Config.teamSize + hudGap * (Config.teamSize - 1)
    local hudFirstX = cx - hudRowW / 2 + hudCardW / 2
    local hudPlayerY = display.bottom + 29
    local hudEnemyY = display.bottom + 86

    local function createFighter(unit, spec, enemy)
        -- Normaliza a arte-fonte antes de aplicar o lado do time. Isso corrige
        -- perfis que ja vieram olhando para a esquerda.
        spec.mirrored = BattleFacing.shouldMirror(unit, enemy)
        local root = cc.Node:create()
        root:setPosition(spec.x, spec.feetY)
        root:setCascadeOpacityEnabled(true)
        battlefieldRoot:addChild(root, spec.z)

        -- halo da cor do time no chao: reforca "dois times se enfrentando" sem
        -- recorrer a moldura, e ancora a figura no palco junto com a sombra.
        local halo = cc.Node:create()
        halo:setScaleY(0.30)
        root:addChild(halo, 0)
        local haloDraw = cc.DrawNode:create()
        haloDraw:drawDot(cc.p(0, 0), spec.maxWidth * 0.54,
            enemy and cc.c4f(1, 0.26, 0.22, 0.14) or cc.c4f(0.30, 0.62, 1, 0.14))
        halo:addChild(haloDraw)

        local shadow = ui.icon(root, "shadow_soft.png", 0, 3)
        ui.fitNode(shadow, spec.maxWidth * 0.86, spec.maxWidth * 0.86 * 0.32)
        shadow:setLocalZOrder(0)
        shadow:setOpacity(195)

        local glowReady = footGlow(root, spec.maxWidth * 0.40, GLOW.ready, 1)
        local glowUltimate = footGlow(root, spec.maxWidth * 0.46, GLOW.ultimate, 1)
        local glowTarget = footGlow(root, spec.maxWidth * 0.44, GLOW.target, 1)

        local body = cc.Node:create()
        root:addChild(body, 4)
        local hover = cc.Node:create()
        body:addChild(hover)
        local idleNode = cc.Node:create()
        hover:addChild(idleNode)
        -- coreografias como a do assassino desaparecem no meio do golpe; sem
        -- cascata, o FadeTo no wrapper nao chegaria ao sprite.
        body:setCascadeOpacityEnabled(true)
        hover:setCascadeOpacityEnabled(true)
        idleNode:setCascadeOpacityEnabled(true)

        -- Idle dedicada (folha 03_HUD_MAIN) so quando o palco pede movimento
        -- continuo; com Stage.MOTION.idleFrames desligado todo mundo entra com a
        -- arte de corpo inteiro parada. Espelhado no time inimigo, pra os dois
        -- times ficarem de frente um pro outro.
        local figure, figScale, figW, figH
        local arteEstado = arteDoEstado(unit)
        local idleData = not arteEstado and Stage.MOTION.idleFrames
            and HudIdle[tonumber(unit.id)] or nil
        if arteEstado then
            figure, figScale, figW, figH = ui.plantFigure(idleNode, arteEstado, 0, 0,
                spec.height, { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
        end
        if not figure and idleData then
            figure, figScale, figW, figH = ui.plantHudIdle(idleNode, idleData, 0, 0,
                spec.height, { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
        end
        if not figure then
            local art = unit.fullbody or unit.portrait or "roster_silhouette.png"
            figure, figScale, figW, figH = ui.plantFigure(idleNode, art, 0, 0,
                spec.height, { maxWidth = spec.maxWidth, mirrored = spec.mirrored })
            if Stage.MOTION.breathe then
                -- o respiro roda no NODE, nunca no sprite: ScaleTo uniforme num
                -- sprite espelhado zeraria o scaleX negativo e desviraria a arte.
                ui.animateMainHudFigure(idleNode, 1, spec.slot * 0.13)
            end
        end
        figH = figH or spec.height
        figW = figW or spec.maxWidth

        -- Tudo que e LEITURA no campo vive numa camada compartilhada. Vida e SP
        -- ficam exclusivamente nos retratos centralizados no rodape.
        local tint = TEAM_TINT[enemy and "enemy" or "player"]
        local readRoot = cc.Node:create()
        readRoot:setPosition(spec.x, spec.feetY)
        readLayer:addChild(readRoot, spec.z)

        local arrow = targetArrow(readRoot, figH + 34, 9)

        local statusRoot = cc.Node:create()
        statusRoot:setPosition(0, figH + 14)
        readRoot:addChild(statusRoot, 11)
        local controlRoot = cc.Node:create()
        controlRoot:setPosition(0, figH * 0.56)
        controlRoot:setVisible(false)
        readRoot:addChild(controlRoot, 12)

        local ultimateTag = ui.titleLabel(readRoot, "ULT", 0, figH + 34, 12, cc.c3b(255, 96, 84))
        ultimateTag:setLocalZOrder(12)
        ultimateTag:setVisible(false)

        local function onTap()
            if paused then return end
            if awaitingTargetChoice and targetChoiceCallback then
                if enemy then
                    if validTargetSet[unit] then targetChoiceCallback(unit) end
                else
                    -- tocar no proprio time durante a escolha de alvo CANCELA e
                    -- volta pra escolha do atacante. Sem isso, um toque errado
                    -- prendia o jogador ate acertar um inimigo valido.
                    cancelTargetChoice()
                end
                return
            end
            if not enemy and awaitingPlayerChoice and playerChoiceCallback then
                playerChoiceCallback(unit)
                return
            end
            showDetails(unit)
        end

        -- Area de toque do personagem: colada no TRONCO, nao no retangulo
        -- inteiro da arte. O bounding box cheio de uma pose aberta invadia o
        -- vizinho e roubava o toque dele -- com as figuras se sobrepondo, era a
        -- principal causa de errar quem se queria escolher.
        local hitArea = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hitArea:setOpacity(0)
        hitArea:setScaleX(math.max(figW * 0.62, 52) / 130)
        hitArea:setScaleY(math.max(figH * 0.76, 60) / 110)
        hitArea:onClicked(onTap)
        -- o menu fica no root do lutador: a prioridade de toque segue a ordem do
        -- grafo de cena, entao quem esta na frente (z maior) recebe o toque
        -- primeiro mesmo com as figuras se sobrepondo.
        local bodyMenu = cc.Menu:create(hitArea):move(0, figH * 0.46):addTo(root, 20)

        -- Retrato central: moldura, rosto, HP e ultimate. Nao exibe nome nem
        -- numero de vida; a leitura durante a luta fica nas duas barras.
        local hudX = hudFirstX + (spec.slot - 1) * (hudCardW + hudGap)
        local hudY = enemy and hudEnemyY or hudPlayerY
        local hudRoot = cc.Node:create()
        hudRoot:setPosition(hudX, hudY)
        portraitHudLayer:addChild(hudRoot, enemy and 2 or 3)

        local hudUltimateGlow = cc.LayerColor:create(cc.c4b(232, 52, 44, 238),
            hudCardW + 8, hudCardH + 8)
        hudUltimateGlow:setPosition(-hudCardW / 2 - 4, -hudCardH / 2 - 4)
        hudUltimateGlow:setVisible(false)
        hudRoot:addChild(hudUltimateGlow, 0)
        local hudHighlight = cc.LayerColor:create(cc.c4b(245, 190, 52, 245),
            hudCardW + 6, hudCardH + 6)
        hudHighlight:setPosition(-hudCardW / 2 - 3, -hudCardH / 2 - 3)
        hudHighlight:setVisible(false)
        hudRoot:addChild(hudHighlight, 1)
        local hudTarget = cc.LayerColor:create(cc.c4b(255, 115, 28, 250),
            hudCardW + 8, hudCardH + 8)
        hudTarget:setPosition(-hudCardW / 2 - 4, -hudCardH / 2 - 4)
        hudTarget:setVisible(false)
        hudRoot:addChild(hudTarget, 1)

        local hudBaseColor = enemy and cc.c3b(150, 54, 52) or cc.c3b(55, 105, 158)
        local hudFrame = cc.LayerColor:create(cc.c4b(hudBaseColor.r, hudBaseColor.g,
            hudBaseColor.b, 255), hudCardW + 2, hudCardH + 2)
        hudFrame:setPosition(-hudCardW / 2 - 1, -hudCardH / 2 - 1)
        hudRoot:addChild(hudFrame, 2)
        local hudBg = cc.LayerColor:create(cc.c4b(8, 11, 18, 246), hudCardW, hudCardH)
        hudBg:setPosition(-hudCardW / 2, -hudCardH / 2)
        hudRoot:addChild(hudBg, 3)

        local portraitX, portraitY = -hudCardW / 2 + 3, -hudCardH / 2 + 9
        local portraitW, portraitH = hudCardW - 6, hudCardH - 12
        local portraitClip = ui.rectClip(hudRoot, portraitX, portraitY,
            portraitW, portraitH, 4)
        local portrait = ui.safeSprite(unit.portrait or unit.fullbody or "roster_silhouette.png")
        local portraitSize = portrait:getContentSize()
        local portraitScale = math.max(portraitW / math.max(1, portraitSize.width),
            portraitH / math.max(1, portraitSize.height))
        portrait:setAnchorPoint(0.5, 1)
        portrait:setScale(portraitScale)
        portrait:setPosition(portraitW / 2, portraitH + 2)
        portraitClip:addChild(portrait)

        local plateW = hudCardW - 6
        local barFrames = {}
        local function hudBar(y, h, fillColor)
            local frame = cc.LayerColor:create(cc.c4b(2, 3, 6, 255), plateW, h)
            frame:setPosition(-plateW / 2, y)
            hudRoot:addChild(frame, 6)
            barFrames[#barFrames + 1] = frame
            local fill = cc.LayerColor:create(fillColor, plateW, h)
            fill:setPosition(-plateW / 2, y)
            hudRoot:addChild(fill, 7)
            return fill
        end
        -- HP sobe 1px para abrir a faixa do escudo entre ela e o SP.
        local hpY = -hudCardH / 2 + 6
        local hpFill = hudBar(hpY, 4, tint.hp)
        -- A faixa clara fica atras do HP atual e desce um pouco depois dele.
        -- Essa memoria visual deixa o tamanho do golpe legivel sem texto extra.
        local hpLagFill = cc.LayerColor:create(cc.c4b(255, 218, 112, 235), plateW, 4)
        hpLagFill:setPosition(-plateW / 2, hpY)
        hudRoot:addChild(hpLagFill, 6)
        hpFill:setLocalZOrder(7)
        -- Escudo: faixa branca fina logo abaixo da vida. So aparece quando ha
        -- escudo, e a largura e proporcional ao escudo sobre a vida maxima --
        -- assim da para comparar de bater o olho quanto ele esta absorvendo.
        local shieldFrame = cc.LayerColor:create(cc.c4b(2, 3, 6, 255), plateW, 2)
        shieldFrame:setPosition(-plateW / 2, -hudCardH / 2 + 4)
        shieldFrame:setVisible(false)
        hudRoot:addChild(shieldFrame, 6)
        local shieldFill = cc.LayerColor:create(cc.c4b(240, 244, 250, 255), plateW, 2)
        shieldFill:setPosition(-plateW / 2, -hudCardH / 2 + 4)
        shieldFill:setVisible(false)
        hudRoot:addChild(shieldFill, 7)
        local spFill = hudBar(-hudCardH / 2 + 1, 3, cc.c4b(85, 145, 255, 255))
        local hudDeadShade = cc.LayerColor:create(cc.c4b(12, 8, 10, 190),
            hudCardW, hudCardH)
        hudDeadShade:setPosition(-hudCardW / 2, -hudCardH / 2)
        hudDeadShade:setVisible(false)
        hudRoot:addChild(hudDeadShade, 8)
        local hudDeadMark = ui.titleLabel(hudRoot, "X", 0, 2, 24, cc.c3b(225, 74, 70))
        hudDeadMark:setLocalZOrder(9)
        hudDeadMark:setVisible(false)

        local hudHit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hudHit:setOpacity(0)
        hudHit:setScaleX((hudCardW + 8) / 130)
        hudHit:setScaleY((hudCardH + 8) / 110)
        hudHit:onClicked(onTap)
        local hudMenu = cc.Menu:create(hudHit):move(0, 0):addTo(hudRoot, 20)

        return {
            root = root,
            unit = unit,
            spec = spec,
            arteAtual = arteEstado,
            body = body,
            hover = hover,
            idleNode = idleNode,
            figure = figure,
            figH = figH,
            figW = figW,
            plateW = plateW,
            readRoot = readRoot,
            plateBg = hudBg,
            barFrames = barFrames,
            hpFill = hpFill,
            shieldFrame = shieldFrame,
            shieldFill = shieldFill,
            hpLagFill = hpLagFill,
            spFill = spFill,
            portrait = portrait,
            hudRoot = hudRoot,
            hudFrame = hudFrame,
            hudBaseColor = hudBaseColor,
            hudHighlight = hudHighlight,
            hudTarget = hudTarget,
            hudUltimateGlow = hudUltimateGlow,
            hudDeadShade = hudDeadShade,
            hudDeadMark = hudDeadMark,
            hudHit = hudHit,
            hudMenu = hudMenu,
            bodyHit = hitArea,
            bodyMenu = bodyMenu,
            onTap = onTap,
            statusRoot = statusRoot,
            controlRoot = controlRoot,
            glowReady = glowReady,
            glowUltimate = glowUltimate,
            glowTarget = glowTarget,
            arrow = arrow,
            ultimateTag = ultimateTag,
            halo = halo,
            shadow = shadow,
            enemy = enemy,
            dead = false,
            deathPending = false,
            combatState = "idle",
            timelineHandle = nil,
            visualHp = unit.hp,
        }
    end

    local playerSpecs = Stage.slots("player", screen, Config.teamSize)
    local enemySpecs = Stage.slots("enemy", screen, Config.teamSize)
    for slot = 1, Config.teamSize do
        cards.player[slot] = createFighter(playerUnits[slot], playerSpecs[slot], false)
        -- Modos como Arena podem trazer menos de seis oponentes. O palco deve
        -- refletir a equipe real, sem tentar criar um lutador a partir de nil.
        if enemyUnits[slot] then
            cards.enemy[slot] = createFighter(enemyUnits[slot], enemySpecs[slot], true)
        end
    end

    -- Um unico listener decide os toques de combate. Os Menu transparentes dos
    -- doze lutadores podem se sobrepor conforme a pose/escala do asset e, nesse
    -- runtime antigo do Cocos, um Menu sem item valido ainda pode ganhar a disputa
    -- do toque. A camada central so captura quando existe uma escolha ativa e
    -- resolve exclusivamente cards que a regra atual permite selecionar.
    local battleInputCard
    local function selectableCards()
        if paused or battleOver then return nil end
        if awaitingTargetChoice then return cards.enemy end
        if awaitingPlayerChoice then return cards.player end
        return nil
    end

    local function cardIsSelectable(card)
        if not card or card.dead or not Combat.isAlive(card.unit) then return false end
        if awaitingTargetChoice then return card.enemy and validTargetSet[card.unit] == true end
        if awaitingPlayerChoice then
            return not card.enemy and not playerActed[card.unit.slot]
        end
        return false
    end

    local function pointInside(node, worldPoint, centerX, centerY, width, height)
        local point = node:convertToNodeSpace(worldPoint)
        return math.abs(point.x - centerX) <= width * .5
            and math.abs(point.y - centerY) <= height * .5, point
    end

    local function cardAt(worldPoint)
        local team = selectableCards()
        if not team then return nil end

        -- O retrato tem limites exatos e nao se sobrepoe ao vizinho.
        for _, card in ipairs(team) do
            if cardIsSelectable(card) then
                local inside = pointInside(card.hudRoot, worldPoint, 0, 0,
                    hudCardW + 10, hudCardH + 10)
                if inside then return card end
            end
        end

        -- No palco as artes podem se cruzar. Entre todos os retangulos que
        -- contiverem o toque, vence o tronco cujo centro estiver mais proximo.
        local best, bestDistance
        for _, card in ipairs(team) do
            if cardIsSelectable(card) then
                local width = math.max(card.figW * .72, 66)
                local height = math.max(card.figH * .82, 72)
                local centerY = card.figH * .45
                local inside, point = pointInside(card.root, worldPoint, 0, centerY,
                    width, height)
                if inside then
                    local distance = (point.x / width) ^ 2
                        + ((point.y - centerY) / height) ^ 2
                    if not bestDistance or distance < bestDistance then
                        best, bestDistance = card, distance
                    end
                end
            end
        end
        return best
    end

    local inputNode = cc.Node:create()
    self:addChild(inputNode, 200)
    local battleInput = cc.EventListenerTouchOneByOne:create()
    battleInput:setSwallowTouches(true)
    battleInput:registerScriptHandler(function(touch)
        battleInputCard = cardAt(touch:getLocation())
        return battleInputCard ~= nil
    end, cc.Handler.EVENT_TOUCH_BEGAN)
    battleInput:registerScriptHandler(function(touch)
        local card = battleInputCard
        battleInputCard = nil
        if not card or cardAt(touch:getLocation()) ~= card then return end
        card.onTap()
    end, cc.Handler.EVENT_TOUCH_ENDED)
    cc.Director:getInstance():getEventDispatcher()
        :addEventListenerWithSceneGraphPriority(battleInput, inputNode)

    local function floatNumber(card, text, color, big)
        if card.feedbackLabel and card.feedbackLabel:getParent() then
            card.feedbackLabel:removeFromParent()
        end
        local label = ui.titleLabel(card.root, text, 0, card.figH * 0.62,
            big and 27 or 20, color)
        card.feedbackLabel = label
        label:setLocalZOrder(45)
        label:setScale(0.45)
        label:runAction(cc.Sequence:create(
            cc.Spawn:create(
                cc.EaseBackOut:create(cc.ScaleTo:create(0.16, 1.0)),
                cc.MoveBy:create(0.16, cc.p(0, 18))),
            cc.DelayTime:create(0.40),
            cc.Spawn:create(cc.MoveBy:create(0.30, cc.p(0, 28)), cc.FadeOut:create(0.30)),
            cc.CallFunc:create(function()
                if card.feedbackLabel == label then card.feedbackLabel = nil end
            end),
            cc.RemoveSelf:create()))
    end

    local function setHpWidth(card, fill, hp)
        local ratio = math.max(0, math.min(1, tonumber(hp or 0) / math.max(1, card.unit.maxHp)))
        fill:setContentSize(cc.size(card.plateW * ratio, 4))
    end

    local function animateHpWidth(card, fill, fromHp, toHp, delay, duration)
        fill:stopAllActions()
        setHpWidth(card, fill, fromHp)
        local actions = {}
        if delay and delay > 0 then actions[#actions + 1] = cc.DelayTime:create(delay) end
        local steps = 7
        for step = 1, steps do
            local progress = step / steps
            actions[#actions + 1] = cc.DelayTime:create(duration / steps)
            actions[#actions + 1] = cc.CallFunc:create(function()
                local eased = 1 - (1 - progress) * (1 - progress)
                setHpWidth(card, fill, fromHp + (toHp - fromHp) * eased)
            end)
        end
        fill:runAction(cc.Sequence:create(unpack(actions)))
    end

    local function presentHpChange(card, fromHp, toHp)
        card.visualHp = toHp
        if toHp >= fromHp then
            animateHpWidth(card, card.hpLagFill, fromHp, toHp, 0, .18)
            animateHpWidth(card, card.hpFill, fromHp, toHp, .03, .22)
        else
            animateHpWidth(card, card.hpFill, fromHp, toHp, 0, .16)
            animateHpWidth(card, card.hpLagFill, fromHp, toHp, .12, .30)
        end
    end

    local function killFighter(card)
        if card.dead then return end
        if card.timelineHandle then
            card.timelineHandle:cancel("death")
            card.timelineHandle = nil
        end
        card.dead = true
        card.deathPending = false
        card.combatState = "dead"
        card.hovering = false
        card.bodyHit:setEnabled(false)
        card.hudHit:setEnabled(false)
        card.readRoot:setVisible(false)
        setGlow(card.glowReady, false)
        setGlow(card.glowUltimate, false)
        setGlow(card.glowTarget, false)
        card.halo:setVisible(false)

        -- A morte e um estado formal e usa a mesma saida para qualquer causa.
        ReactionPlayer.playDeath(card, card.enemy and 1 or -1)

        -- O retrato continua como registro da vaga, mas morto e nao clicavel.
        card.portrait:setColor(cc.c3b(92, 92, 98))
        card.portrait:setOpacity(82)
        card.hudDeadShade:setVisible(true)
        card.hudDeadMark:setVisible(true)
        card.hudFrame:setColor(cc.c3b(86, 54, 58))
        card.hpFill:setContentSize(cc.size(0, 4))
        card.hpLagFill:setContentSize(cc.size(0, 4))
        card.spFill:setVisible(false)
        card.hudHighlight:setVisible(false)
        card.hudTarget:setVisible(false)
        card.hudUltimateGlow:setVisible(false)
    end

    local function refreshCard(card)
        local unit = card.unit
        local alive = Combat.isAlive(unit)
        setHpWidth(card, card.hpFill, card.visualHp)
        setHpWidth(card, card.hpLagFill, card.visualHp)
        card.spFill:setContentSize(cc.size(
            card.plateW * math.max(0, math.min(1, unit.sp / unit.maxSp)), 3))
        local escudo = (alive and (unit._shield or 0)) or 0
        card.shieldFrame:setVisible(escudo > 0)
        card.shieldFill:setVisible(escudo > 0)
        if escudo > 0 then
            local fatia = math.max(0, math.min(1, escudo / math.max(1, unit.maxHp)))
            card.shieldFill:setContentSize(cc.size(card.plateW * fatia, 2))
        end

        if not alive then
            if not card.deathPending then killFighter(card) end
            setGlow(card.glowReady, false)
            setGlow(card.glowUltimate, false)
            setGlow(card.glowTarget, false)
            card.arrow:setVisible(false)
            card.ultimateTag:setVisible(false)
            card.statusRoot:removeAllChildren()
            return
        end

        local ultimateReady = not card.enemy and unit.sp >= unit.maxSp
            and not Effects.isSilenced(unit)
        local playerSelectable = not card.enemy and awaitingPlayerChoice and not paused
            and not playerActed[unit.slot]
        -- quem ja foi escolhido continua marcado enquanto o alvo nao sai: sem
        -- isso o jogador perdia de vista quem ia atacar no meio da escolha.
        local isAttacker = selectedAttacker == unit
        local targetSelectable = false
        if card.enemy and awaitingTargetChoice and selectedAttacker and not paused then
            targetSelectable = validTargetSet[unit] == true
        end

        setGlow(card.glowUltimate, ultimateReady and not isAttacker, 0.42, 1.16)
        setGlow(card.glowReady, (playerSelectable and not ultimateReady) or isAttacker,
            isAttacker and 0.34 or 0.62, isAttacker and 1.22 or 1.12)
        setGlow(card.glowTarget, targetSelectable, 0.30, 1.20)
        card.arrow:setVisible(targetSelectable)
        card.ultimateTag:setVisible(ultimateReady)

        -- O retrato e o alvo de toque garantido e repete a leitura do chao.
        local highlighted = playerSelectable or targetSelectable or isAttacker
        card.highlighted = highlighted
        card.hudHighlight:setVisible(highlighted and not targetSelectable)
        card.hudTarget:setVisible(targetSelectable)
        card.hudUltimateGlow:setVisible(ultimateReady and not highlighted)
        card.plateBg:setColor(highlighted and cc.c3b(38, 34, 16) or cc.c3b(8, 11, 18))
        card.plateBg:setOpacity(highlighted and 250 or 246)
        local choiceActive = awaitingPlayerChoice or awaitingTargetChoice
        local interactive = not choiceActive or playerSelectable or targetSelectable or isAttacker
        card.bodyHit:setEnabled(interactive)
        card.hudHit:setEnabled(interactive)

        -- levitacao leve enquanto o personagem esta disponivel pra escolha.
        -- Com Stage.MOTION.selectionHover desligado o personagem fica parado e o
        -- brilho no chao (+ seta, no caso do alvo) carrega o destaque sozinho.
        local shouldHover = Stage.MOTION.selectionHover
            and (playerSelectable or targetSelectable) or false
        if shouldHover ~= card.hovering then
            card.hovering = shouldHover
            card.hover:stopAllActions()
            if shouldHover then
                card.hover:runAction(cc.RepeatForever:create(cc.Sequence:create(
                    cc.EaseSineInOut:create(cc.MoveBy:create(0.55, cc.p(0, 9))),
                    cc.EaseSineInOut:create(cc.MoveBy:create(0.55, cc.p(0, -9))))))
            else
                card.hover:runAction(cc.EaseSineOut:create(cc.MoveTo:create(0.18, cc.p(0, 0))))
            end
        end
        trocarArte(card, arteDoEstado(unit))
        atualizarMarca(card, unit)
        addStatusBadges(card, unit)
    end

    local function refreshAliveLabel()
        local function count(team)
            local alive = 0
            for _, card in ipairs(team) do
                if not card.dead and tonumber(card.visualHp or 0) > 0 then alive = alive + 1 end
            end
            return alive
        end
        aliveLabel:setString(string.format("%d  x  %d",
            count(cards.player), count(cards.enemy)))
    end

    local function refreshAll()
        for _, team in pairs(cards) do
            for _, card in ipairs(team) do refreshCard(card) end
        end
        refreshAliveLabel()
    end

    local function captureVisualHp()
        local snapshot = {}
        for _, team in pairs(cards) do
            for _, card in ipairs(team) do
                snapshot[#snapshot + 1] = { card = card, hp = card.unit.hp }
            end
        end
        return snapshot
    end

    local function holdResolvedHp(snapshot)
        local changes = {}
        for _, entry in ipairs(snapshot or {}) do
            local card, before = entry.card, entry.hp
            local after = card.unit.hp
            if before ~= after then
                card.visualHp = before
                if after <= 0 and not card.dead then card.deathPending = true end
                changes[#changes + 1] = { card = card, before = before, after = after }
            end
        end
        return changes
    end

    local function collectIndirectDamage(event, actingUnit)
        local collected = {}
        for _, dot in ipairs((event and event.tick and event.tick.events) or {}) do
            collected[#collected + 1] = {
                source = dot.source,
                target = actingUnit,
                amount = dot.amount,
                kind = dot.key,
            }
        end
        for _, team in ipairs({ battle.player, battle.enemy }) do
            for _, target in ipairs(team) do
                for _, damage in ipairs(target._indirectDamageEvents or {}) do
                    collected[#collected + 1] = {
                        source = damage.source,
                        target = target,
                        amount = damage.amount,
                        kind = damage.kind,
                    }
                end
                target._indirectDamageEvents = nil
            end
        end
        return collected
    end

    local function addHistory(text, color)
        table.insert(history, 1, { text = text, color = color or cc.c3b(225, 228, 235) })
        while #history > #historyLabels do table.remove(history) end
        for index, label in ipairs(historyLabels) do
            local entry = history[index]
            label:setString(entry and entry.text or "")
            label:setColor(entry and entry.color or cc.c3b(225, 228, 235))
        end
    end

    local blockedLabels = {
        interrompido = "ultimate interrompida",
        contract = "contrato consumiu a vida",
        possessing = "corpo sob possessao",
    }

    local function eventText(event)
        if event.diedToDot then return event.actor .. " caiu por dano continuo" end
        if event.stunned then return event.actor .. " perdeu o turno (controle)" end
        if event.blocked then
            return string.format("%s teve a acao bloqueada: %s", event.actor,
                blockedLabels[event.blocked] or tostring(event.blocked))
        end
        if event.support then
            local meta = Effects.KEYWORDS[event.support.keyword] or {}
            return string.format("ULT %s > %s: %s%s", event.actor, event.target,
                meta.label or event.support.keyword,
                event.support.amount and (" +" .. event.support.amount) or "")
        end
        local action = event.action == "ultimate" and "ULT"
            or (event.action == "charged" and "CARGA" or "ATQ")
        local hit = event.hits and event.hits[1]
        local defense = hit and hit.defenseType == "defMagical" and "MAG" or "FIS"
        local suffix = event.statusApplied and
            (" +" .. ((Effects.KEYWORDS[event.statusApplied.keyword] or {}).label or
                event.statusApplied.keyword)) or ""
        return string.format("%s %s > %s: -%d %s%s", action, event.actor,
            event.target or "?", event.damage or 0, defense, suffix)
    end

    -- Golpe integralmente anulado (Instinto Superior, Infinito, Sans, Guarda-Sol,
    -- contra-ataque). Combat propaga `reason` em cada hit; se TODOS vieram
    -- anulados, nada encostou no alvo e a apresentacao precisa dizer isso em vez
    -- de tocar impacto num acerto que nao existiu.
    local DODGE_LABEL = {
        instinto = "ESQUIVOU", infinity = "INFINITO", sans = "NAO VALE A PENA",
        parasol = "GUARDA-SOL", dodge = "ESQUIVOU", counter = "CONTRA-ATAQUE",
    }

    local function dodgedReason(event)
        local hits = event and event.hits
        if not hits or #hits == 0 then return nil end
        for _, hit in ipairs(hits) do
            if not hit.prevented then return nil end
        end
        return hits[1].reason or "dodge"
    end

    local function showCombatFeedback(event, duration)
        feedbackRoot:stopAllActions()
        feedbackRoot:setVisible(true)
        feedbackSkill:setString(event.skillName or "ACAO")

        local hitCount, absorbed = 0, 0
        for _, hit in ipairs(event.hits or {}) do
            hitCount = hitCount + 1
            absorbed = absorbed + (hit.absorbed or 0)
        end
        local details = {}
        if event.target then details[#details + 1] = "Alvo: " .. event.target end
        local esquiva = dodgedReason(event)
        if esquiva then
            details[#details + 1] = "ERROU (" .. (DODGE_LABEL[esquiva] or "ESQUIVOU") .. ")"
        elseif hitCount > 1 then details[#details + 1] = tostring(hitCount) .. " acertos" end
        local hasCritical = false
        for _, hit in ipairs(event.hits or {}) do hasCritical = hasCritical or hit.crit == true end
        if hasCritical then details[#details + 1] = "CRITICO" end
        if absorbed > 0 then details[#details + 1] = "Escudo absorveu " .. formatCombatNumber(absorbed) end
        if event.executed then details[#details + 1] = "EXECUCAO" end
        if event.revived then details[#details + 1] = event.revived .. " reviveu" end
        if event.blocked then
            details[#details + 1] = string.upper(blockedLabels[event.blocked]
                or tostring(event.blocked))
        end
        if event.reanimated then details[#details + 1] = event.reanimated .. " reanimado" end
        if event.possessed then details[#details + 1] = event.possessed .. " possuido" end
        if event.knockdown then details[#details + 1] = "DERRUBADO" end
        if event.royalOrder then details[#details + 1] = "Ordem para " .. event.royalOrder end
        if event.shrine then details[#details + 1] = "SANTUARIO ATIVO" end
        if event.statusApplied then
            local meta = Effects.KEYWORDS[event.statusApplied.keyword] or {}
            details[#details + 1] = meta.label or event.statusApplied.keyword
        end
        feedbackDetail:setString(#details > 0 and table.concat(details, "  |  ") or "Acao concluida")
        feedbackRoot:runAction(cc.Sequence:create(
            cc.DelayTime:create(duration or Config.feedbackDuration),
            cc.Hide:create()))
    end

    local function refreshQueue()
        if awaitingTargetChoice then
            queueLabel:setString("Toque no inimigo com o brilho laranja "
                .. "(ou num aliado para trocar o atacante)")
            return
        end
        if awaitingPlayerChoice then
            queueLabel:setString("Sua vez: brilho dourado = disponivel, vermelho = ultimate pronta")
            return
        end
        local names = {}
        for index = orderIndex, math.min(#order, orderIndex + 5) do
            if Combat.isAlive(order[index]) then
                names[#names + 1] = order[index].team == "player"
                    and "SUA ESCOLHA" or ui.compactCharacterName(order[index])
            end
        end
        queueLabel:setString("Proximos: " .. (#names > 0 and table.concat(names, " > ") or "novo round"))
    end

    -- Desfaz a escolha do atacante e devolve o turno para a etapa anterior. O
    -- atacante NAO entra em playerActed enquanto o alvo nao e confirmado, entao
    -- cancelar nao consome a acao dele.
    cancelTargetChoice = function()
        if not awaitingTargetChoice or battleOver then return end
        if choicePanel then choicePanel.close(); choicePanel = nil end
        if selection then selection:cancel() end
        awaitingTargetChoice = false
        targetChoiceCallback = nil
        selectedAttacker = nil
        validTargetSet = {}
        awaitingPlayerChoice = true
        playerChoiceCallback = activePlayerChoice
        actionLabel:setString("SUA VEZ: toque em quem vai atacar")
        refreshAll()
        refreshQueue()
    end

    -- ============================================================
    -- Apresentacao do turno no palco. Com os personagens grandes, um ataque sem
    -- cinematica dedicada nao pode ser so um tremor: o atacante avanca de fato
    -- na direcao do alvo e o alvo recua levando o golpe.
    -- ============================================================
    -- Golpe do personagem no palco: troca a figura ocioso pela folha de quadros
    -- do ataque dedicado e devolve a ocioso no fim. Sem isso, ataque basico e
    -- carregado -- que deixaram de ir pra cinematica -- ficariam sem animacao
    -- nenhuma, so com a investida.
    local function playStageAttack(card, unit, event, targetCard, dir, travel,
        impactCallbacks)
        presentation:cancel("new_action")
        impactCallbacks = impactCallbacks or {}
        local callbacks = presentation:callbacks({
            actorCard = card,
            targetCard = targetCard,
            direction = dir,
            effectFor = function()
                return CombatAnimation.effectFor(unit, event)
            end,
            onPrimaryContact = impactCallbacks.onPrimaryContact,
            onContact = impactCallbacks.onContact,
            onHitstop = impactCallbacks.onHitstop,
            onStateChange = function(state)
                if not card.dead then card.combatState = state end
                testTrace(event.action, "STATE", state)
            end,
            onCancel = function()
                card.timelineHandle = nil
                if not card.dead then
                    card.combatState = "idle"
                    card.idleNode:setVisible(true)
                end
            end,
            onComplete = function()
                if not card.dead then card.combatState = "idle" end
                card.timelineHandle = nil
                if not card.dead then card.idleNode:setVisible(true) end
                if impactCallbacks.onComplete then impactCallbacks.onComplete() end
            end,
        })

        local sprite, duration, timelineDriven, handle = CombatAnimation.playStageAttack(
            card.hover, ui, unit, event, card.figH, card.spec.mirrored, {
                motionNode = card.body,
                eventNode = card.root,
                side = dir,
                travel = travel,
                onContact = callbacks.onContact,
                onHitstop = callbacks.onHitstop,
                onFx = callbacks.onFx,
                onFxWindow = callbacks.onFxWindow,
                onCamera = callbacks.onCamera,
                onScreenFx = callbacks.onScreenFx,
                onStateChange = callbacks.onStateChange,
                onCancel = callbacks.onCancel,
                onComplete = callbacks.onComplete,
            })
        if not sprite then return false end
        presentation:track(handle)
        card.timelineHandle = handle
        card.idleNode:setVisible(false)
        return { framed = true, timelineDriven = timelineDriven, duration = duration }
    end

    local function animateEvent(unit, event, hpChanges)
        local actorCard = cards[unit.team][unit.slot]
        local targetCard
        if event.targetSlot then
            local targetTeam = event.support and unit.team
                or (unit.team == "player" and "enemy" or "player")
            targetCard = cards[targetTeam][event.targetSlot]
        end

        local critical = false
        for _, hit in ipairs(event.hits or {}) do critical = critical or hit.crit == true end
        local missReason = dodgedReason(event)
        local impactCommitted = false
        local function showFeedback()
            if not targetCard then return end
            if missReason then
                floatNumber(targetCard, "ERROU", cc.c3b(120, 205, 255), true)
            elseif event.support then
                local meta = Effects.KEYWORDS[event.support.keyword] or {}
                floatNumber(targetCard,
                    "+" .. string.upper(meta.label or event.support.keyword or "EFEITO"),
                    cc.c3b(120, 245, 160), false)
            elseif (event.damage or 0) > 0 then
                floatNumber(targetCard, (critical and "CRITICO  -" or "-")
                    .. formatCombatNumber(event.damage),
                    critical and cc.c3b(255, 208, 60) or cc.c3b(255, 116, 96), critical)
            elseif event.stunned then
                floatNumber(targetCard, "ATORDOADO", cc.c3b(198, 180, 255), false)
            end
        end
        local function commitImpact(marker)
            if impactCommitted then return end
            impactCommitted = true
            if missReason then
                CombatAudio.feedback("miss")
            elseif critical then
                CombatAudio.feedback("critical")
            end
            for _, change in ipairs(hpChanges or {}) do
                presentHpChange(change.card, change.before, change.after)
                if change.after <= 0 and not change.card.dead then
                    local deathDelay = math.max(.04, tonumber(marker and marker.hitstop or 0) + .035)
                    change.card.root:runAction(cc.Sequence:create(
                        cc.DelayTime:create(deathDelay),
                        cc.CallFunc:create(function()
                            if not change.card.dead then killFighter(change.card) end
                        end)))
                end
            end
            refreshAliveLabel()
            showFeedback()
        end
        local function commitPrimary(marker, impact)
            testTrace(event.action, "PRIMARY", "frame", marker and marker.frame or "?",
                "logical", marker and marker.time or "?")
            commitImpact(marker, impact)
        end

        local cinematicPlayed = false
        local stageAttack
        local presentationDuration = 0
        if targetCard and Config.cinematicActions[event.action] then
            -- A cinematica usa copias dedicadas do atacante e do alvo. Esconde
            -- as figuras do palco durante a tomada para elas nao parecerem
            -- clones, restaurando-as inclusive se a timeline for cancelada.
            local cinematicCards = { actorCard }
            if targetCard ~= actorCard then cinematicCards[#cinematicCards + 1] = targetCard end
            local function setCinematicStageVisible(visible)
                for _, card in ipairs(cinematicCards) do
                    if card and card.idleNode and (not visible or not card.dead) then
                        card.idleNode:setVisible(visible)
                    end
                end
            end
            setCinematicStageVisible(false)
            local played, duration = combatAnimation:play(unit, targetCard.unit, event, {
                onPrimaryContact = commitPrimary,
                onCancel = function() setCinematicStageVisible(true) end,
                onComplete = function()
                    commitImpact({ primary = true })
                    setCinematicStageVisible(true)
                end,
            })
            cinematicPlayed = played == true
            presentationDuration = tonumber(duration or 0)
            if not cinematicPlayed then setCinematicStageVisible(true) end
        end

        local dir = unit.team == "player" and 1 or -1
        if cinematicPlayed then
            actorCard.figure:runAction(cc.Sequence:create(
                cc.TintTo:create(.08, 255, 220, 120), cc.TintTo:create(.18, 255, 255, 255)))
        elseif not actorCard.dead then
            -- Som do dano continuo: um por tipo, mesmo que varios efeitos
            -- tenham queimado no mesmo tick, para nao empilhar audio.
            local jaSoou = {}
            for _, dot in ipairs((event.tick and event.tick.events) or {}) do
                if not jaSoou[dot.key] then
                    jaSoou[dot.key] = true
                    CombatAudio.feedback(dot.key)
                end
            end
            local acting = not event.stunned and not event.diedToDot
            actorCard.body:stopAllActions()
            actorCard.body:setPosition(0, 0)
            actorCard.body:setScale(1)
            actorCard.body:setOpacity(255)
            local travel = event.action == "ultimate" and 110 or 84
            -- A timeline dedicada ja move o corpo e sincroniza os contatos. O
            -- adaptador legado continua usando a coreografia por classe.
            stageAttack = acting and playStageAttack(actorCard, unit, event,
                targetCard, dir, travel, {
                    onPrimaryContact = commitPrimary,
                    onContact = function(marker)
                        testTrace(event.action, "CONTACT", "frame", marker and marker.frame or "?",
                            "logical", marker and marker.time or "?",
                            marker and marker.primary and "primary" or "secondary")
                    end,
                    onComplete = function() commitImpact({ primary = true }) end,
                })
            presentationDuration = stageAttack and stageAttack.duration or 0
            local framed = stageAttack and stageAttack.framed
            if acting and not (stageAttack and stageAttack.timelineDriven)
                and not CombatAnimation.playStageChoreography(
                actorCard.body, unit, event, travel) then
                actorCard.body:runAction(cc.Sequence:create(
                    cc.EaseSineOut:create(cc.MoveBy:create(0.11, cc.p(-dir * 14, 0))),
                    cc.EaseCubicActionOut:create(cc.MoveBy:create(0.10, cc.p(dir * 72, 0))),
                    cc.EaseSineOut:create(cc.MoveTo:create(0.24, cc.p(0, 0)))))
            end
            if not framed then
                actorCard.figure:runAction(cc.Sequence:create(
                    cc.TintTo:create(.08, 255, 232, 170), cc.TintTo:create(.22, 255, 255, 255)))
            end
        end

        local timelineDriven = stageAttack and stageAttack.timelineDriven
        if targetCard and not targetCard.dead and not timelineDriven and not cinematicPlayed then
            if event.support then
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.14),
                    cc.TintTo:create(.08, 120, 255, 170), cc.TintTo:create(.26, 255, 255, 255)))
            elseif dodgedReason(event) then
                -- Esquiva: em vez de apanhar (recuo + clarao vermelho), o alvo
                -- desliza para tras e volta, e clareia em azul. A leitura tem
                -- que ser oposta a de quem levou o golpe.
                targetCard.body:stopAllActions()
                targetCard.body:setPosition(0, 0)
                targetCard.body:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.30),
                    cc.EaseSineOut:create(cc.MoveBy:create(0.10, cc.p(-dir * 34, 0))),
                    cc.EaseSineIn:create(cc.MoveTo:create(0.20, cc.p(0, 0)))))
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.30),
                    cc.TintTo:create(.06, 165, 225, 255), cc.TintTo:create(.22, 255, 255, 255)))
            else
                targetCard.body:stopAllActions()
                targetCard.body:setPosition(0, 0)
                targetCard.body:runAction(cc.Sequence:create(
                    cc.DelayTime:create(cinematicPlayed and 0 or 0.37),
                    cc.MoveBy:create(0.05, cc.p(dir * 13, 0)),
                    cc.MoveBy:create(0.06, cc.p(-dir * 20, 0)),
                    cc.EaseSineOut:create(cc.MoveTo:create(0.14, cc.p(0, 0)))))
                targetCard.figure:runAction(cc.Sequence:create(
                    cc.DelayTime:create(cinematicPlayed and 0 or 0.37),
                    cc.TintTo:create(.04, 255, 95, 80), cc.TintTo:create(.16, 255, 255, 255)))
            end
            -- impacto NO PALCO: mesma folha de efeito da cinematica, tocada na
            -- posicao do alvo e dimensionada pela altura dele (a profundidade
            -- reduz o personagem, o efeito tem que acompanhar).
            if not cinematicPlayed then
                local esquivaFx = dodgedReason(event)
                local effect = esquivaFx and "speed_trail"
                    or (event.support and "healing")
                    or CombatAnimation.effectFor(unit, event)
                local fxSize = targetCard.figH * (event.action == "charged" and 1.35 or 1.15)
                targetCard.root:runAction(cc.Sequence:create(
                    cc.DelayTime:create(esquivaFx and 0.30 or (event.support and 0.22 or 0.37)),
                    cc.CallFunc:create(function()
                        if not esquivaFx then CombatAudio.impact(effect, event, unit) end
                        if effect then
                            CombatAnimation.playFx(targetCard.root, effect, 0,
                                targetCard.figH * 0.52, fxSize, 30, dir > 0)
                        end
                    end)))
            end
        end

        -- Personagens ainda no adaptador legado nao possuem marcador de
        -- contato. Eles recebem um contato sintetico no exato instante em que
        -- a reacao e o FX antigos ja acontecem. Timelines v4 e cinematicas
        -- chamam commitImpact diretamente pelo marcador primario.
        if targetCard and not timelineDriven and not cinematicPlayed then
            local legacyDelay = event.support and .22 or .37
            presentationDuration = math.max(presentationDuration, legacyDelay + .36)
            targetCard.root:runAction(cc.Sequence:create(
                cc.DelayTime:create(legacyDelay),
                cc.CallFunc:create(function()
                    local marker = {
                        primary = true,
                        strength = event.action == "ultimate" and "ultimate" or "heavy",
                        reaction = event.support and "guard" or "medium",
                        hitstop = event.action == "ultimate" and .13 or .06,
                    }
                    screenFxDirector:play({ mode = "white_flash", opacity = 96,
                        inDuration = .012, duration = .025, outDuration = .085 })
                    cameraDirector:play({ preset = "heavyHit", mode = "impact",
                        strength = .62, zoom = 1.035, duration = .18 }, {
                        direction = dir, actorCard = actorCard, targetCard = targetCard,
                    })
                    commitImpact(marker)
                end)))
        elseif not targetCard and not impactCommitted then
            commitImpact({ primary = true })
        end
        return {
            cinematicPlayed = cinematicPlayed,
            duration = math.max(.12, presentationDuration),
        }
    end

    local function showResult(playerWon)
        resultPending = false
        battleOver = true
        awaitingPlayerChoice, awaitingTargetChoice = false, false
        playerChoiceCallback, targetChoiceCallback = nil, nil
        audio.playSound(playerWon and "sounds/sfx_victory.mp3" or "sounds/sfx_defeat.mp3")
        local nextScene = pending and pending.returnScene or "MainScene"
        local resultText
        if pending.mode == "tower" then
            local towerResult = require("app.logic.TrialTower").resolveBattle(shared, playerWon)
            if towerResult.won then
                resultText = "Andar " .. towerResult.floor .. " concluido | +"
                    .. towerResult.coin .. " moedas"
                if towerResult.diamondBonus > 0 then
                    resultText = resultText .. " | +" .. towerResult.diamondBonus .. " diamantes"
                end
                if towerResult.blessing then resultText = resultText .. " | novo poder liberado" end
            else
                resultText = "A escalada parou no andar " .. towerResult.floor
            end
        elseif pending.mode == "explore" then
            resultText = require("app.logic.AdventureExplore")
                .resolveBattle(shared, playerWon).message
        elseif pending.mode == "arena" then
            local Arena = require("app.logic.Arena")
            local ok, arenaResult = Arena.resolveBattle(shared, pending.arena, playerWon, nil, true)
            if ok and arenaResult.won then
                resultText = "+" .. arenaResult.coin .. " moedas | rank melhorou " .. arenaResult.rankChange
            elseif ok then
                resultText = "Rank caiu " .. arenaResult.rankChange .. " posicoes"
            else
                resultText = "Limite diario da Arena atingido"
            end
        elseif pending.mode == "friend" then
            resultText = playerWon and ("Vitoria amistosa contra " .. (pending.friendName or "amigo"))
                or ("Derrota amistosa contra " .. (pending.friendName or "amigo"))
        elseif playerWon and pending.mode == "campaign" and pending.stageId then
            local reward, firstClear = require("app.logic.Campaign").completeStage(shared, pending.stageId, true)
            if firstClear and reward then
                resultText = "+" .. reward.coin .. " moedas | +" .. reward.xp .. " XP por personagem"
                if reward.diamond then resultText = resultText .. " | +" .. reward.diamond .. " diamantes" end
            else
                resultText = "Replay concluido: sem novas recompensas"
            end
        elseif playerWon then
            local coinReward = 500 + round * 50
            local xpReward = 300 + round * 40
            StateService.addCurrency(shared, "coin", coinReward)
            for _, character in ipairs(playerChars) do
                Progression.addXp(shared, character.id, xpReward)
            end
            resultText = "+" .. coinReward .. " moedas | +" .. xpReward .. " XP por personagem"
        else
            resultText = "Ajuste a formacao ou fortaleca a equipe."
        end
        local reportSnapshot = battleReport:snapshot()
        PlayerStatistics.recordBattle(shared, reportSnapshot, playerWon, round)
        shared.events.taskProgress.battlesFought = shared.events.taskProgress.battlesFought + 1
        StateService.commit(shared)
        BattleReportOverlay.show(self, ui, {
            playerWon = playerWon,
            resultText = resultText,
            report = reportSnapshot,
            onContinue = function() ui.enterPageScene(self, nextScene) end,
        })
    end

    local scheduled = false
    local processNext
    local runTestAction
    local function scheduleNext(delay)
        if battleOver or resultPending or paused or scheduled
            or awaitingPlayerChoice or awaitingTargetChoice then return end
        scheduled = true
        self:runAction(cc.Sequence:create(
            cc.DelayTime:create(delay or (fast and Config.fastActionInterval or Config.actionInterval)),
            cc.CallFunc:create(function()
                scheduled = false
                processNext()
            end)))
    end

    local function resolveTurn(unit, forcedTarget, forcedAction)
        local hpSnapshot = captureVisualHp()
        local event = Combat.unitTurn(battle, unit, forcedAction, forcedTarget)
        local presentationResult = { cinematicPlayed = false, duration = 0 }
        if event then
            testTrace(event.action or forcedAction or "none", "ACTION_START", unit.name)
            local hpChanges = holdResolvedHp(hpSnapshot)
            battleReport:record(unit, hpChanges, collectIndirectDamage(event, unit))
            local text = eventText(event)
            actionLabel:setString(text)
            addHistory(text, unit.team == "player" and cc.c3b(150, 205, 255) or cc.c3b(255, 155, 150))
            if event.bossPhase then
                addHistory(unit.name .. " entrou na fase " .. event.bossPhase,
                    cc.c3b(255, 190, 90))
            end
            local acting = not event.stunned and not event.diedToDot
            if acting then
                testTrace(event.action, "AUDIO_START_BEGIN")
                CombatAudio.start(unit, event)
                testTrace(event.action, "AUDIO_START_END")
            end
            testTrace(event.action or forcedAction or "none", "PRESENTATION_BEGIN")
            presentationResult = animateEvent(unit, event, hpChanges)
            testTrace(event.action or forcedAction or "none", "PRESENTATION_READY",
                string.format("%.3f", tonumber(presentationResult.duration or 0)))
            showCombatFeedback(event, presentationResult.cinematicPlayed
                and Config.cinematicFeedbackDuration or nil)
        end
        refreshAll()
        if Combat.checkOver(battle) then
            resultPending = true
            awaitingPlayerChoice, awaitingTargetChoice = false, false
            playerChoiceCallback, targetChoiceCallback = nil, nil
            self:runAction(cc.Sequence:create(
                cc.DelayTime:create(math.max(.30,
                    tonumber(presentationResult.duration or 0) + .12)),
                cc.CallFunc:create(function()
                    showResult(battle.winner == "player")
                end)))
            return
        end
        if testSequenceActive then
            local delay = math.max(.35, tonumber(presentationResult.duration or 0) + .65)
            testTrace(forcedAction or "none", "NEXT_SCHEDULED", string.format("%.3f", delay))
            self:runAction(cc.Sequence:create(
                cc.DelayTime:create(delay),
                cc.CallFunc:create(function()
                    if runTestAction then runTestAction() end
                end)))
            return
        end
        if orderIndex > #order then round = round + 1 end
        refreshQueue()
        -- so a acao que REALMENTE foi para a cinematica ganha o intervalo longo;
        -- o que resolve no palco mantem o ritmo normal do combate.
        local baseDelay = fast and Config.fastActionInterval or Config.actionInterval
        if presentationResult.cinematicPlayed then
            baseDelay = fast and Config.cinematicFastActionInterval
                or Config.cinematicActionInterval
        end
        -- O proximo turno nunca pode cancelar uma timeline valida. O intervalo
        -- de design continua sendo o piso, mas a duracao real da apresentacao
        -- vence quando for maior.
        scheduleNext(math.max(baseDelay,
            tonumber(presentationResult.duration or 0) + .10))
    end

    processNext = function()
        if battleOver or resultPending or paused or awaitingPlayerChoice
            or awaitingTargetChoice then return end
        if #order == 0 or orderIndex > #order then
            if round > Config.maxRounds then
                showResult(Combat.teamHpPct(playerUnits) >= Combat.teamHpPct(enemyUnits))
                return
            end
            battle.round = round
            order = Combat.buildTurnOrder(battle)
            orderIndex = 1
            playerActed = {}
            roundLabel:setString("ROUND " .. round .. " / " .. Config.maxRounds)
        end

        local unit = order[orderIndex]
        orderIndex = orderIndex + 1
        if unit and Combat.isAlive(unit) then
            if unit.team == "player" then
                local choices = Combat.availableActors(battle, "player", playerActed)
                if #choices > 0 then
                    awaitingPlayerChoice = true
                    testTrace("CHOICE_READY", "actors", #choices)
                    actionLabel:setString("SUA VEZ: toque em quem vai atacar")
                    selection = BattleSelection.new(battle, playerActed)
                    activePlayerChoice = function(chosen)
                        if not awaitingPlayerChoice or paused or battleOver
                            or not selection:selectActor(chosen) then return end
                        local function executeChoice()
                            if paused or battleOver or resultPending then return end
                            local plan = selection:confirm()
                            if not plan then cancelTargetChoice(); return end
                            awaitingPlayerChoice, awaitingTargetChoice = false, false
                            playerChoiceCallback, targetChoiceCallback = nil, nil
                            selectedAttacker, validTargetSet = nil, {}
                            refreshAll()
                            resolveTurn(plan.actor, plan.target, plan.action)
                        end
                        local function confirmChoice(target)
                            if target and not selection:selectTarget(target) then return end
                            local skill = chosen.kit[selection.action]
                            choicePanel = BattleChoicePanel.show(self, {
                                title = ui.compactCharacterName(chosen) .. " - " .. skill.name,
                                message = BattlePreview.actionText(battle, chosen, selection.action, target),
                                options = { { text = "CONFIRMAR ACAO", run = executeChoice } },
                                cancelText = "TROCAR ACAO", onCancel = function()
                                    if awaitingTargetChoice then cancelTargetChoice() end
                                    awaitingPlayerChoice = true
                                    activePlayerChoice(chosen)
                                end,
                            })
                        end
                        local function chooseAction(action)
                            if paused or battleOver or not selection:selectAction(action) then return end
                            if not selection:needsTarget() then
                                confirmChoice()
                                return
                            end
                            awaitingPlayerChoice = false
                            awaitingTargetChoice = true
                            selectedAttacker = chosen
                            validTargetSet = {}
                            for _, candidate in ipairs(Combat.validTargets(battle, chosen)) do
                                validTargetSet[candidate] = true
                            end
                            playerChoiceCallback = nil
                            actionLabel:setString("ESCOLHA O ALVO DE " .. ui.compactCharacterName(chosen))
                            targetChoiceCallback = function(target)
                                if paused or battleOver or not awaitingTargetChoice then return end
                                confirmChoice(target)
                            end
                            refreshAll()
                            refreshQueue()
                            if autoPlay then
                                local candidates = Combat.validTargets(battle, chosen)
                                if selection:selectTarget(candidates[1]) then executeChoice() end
                            end
                        end
                        if autoPlay then
                            local action = Combat.playerActions(battle, chosen)[1]
                            if selection:selectAction(action) and not selection:needsTarget() then
                                executeChoice()
                            else
                                chooseAction(action)
                            end
                            return
                        end
                        local options = {}
                        for _, action in ipairs(Combat.playerActions(battle, chosen)) do
                            local selectedAction = action
                            options[#options + 1] = {
                                text = action == "ultimate" and "USAR ULTIMATE"
                                    or ((chosen.sp >= chosen.maxSp and "GUARDAR ULTIMATE - " or "")
                                        .. (action == "charged" and "CARREGADO" or "BASICO")),
                                secondary = action ~= "ultimate",
                                run = function() chooseAction(selectedAction) end,
                            }
                        end
                        choicePanel = BattleChoicePanel.show(self, {
                            title = ui.compactCharacterName(chosen),
                            message = BattlePreview.actionText(battle, chosen, Combat.playerActions(battle, chosen)[1])
                                .. "\nVoce pode voltar antes de confirmar sem gastar o turno.",
                            options = options,
                            onCancel = function() selection:cancel() end,
                        })
                    end
                    playerChoiceCallback = activePlayerChoice
                    refreshAll()
                    refreshQueue()
                    if autoPlay then
                        self:runAction(cc.Sequence:create(
                            cc.DelayTime:create(0.45),
                            cc.CallFunc:create(function()
                                if playerChoiceCallback then playerChoiceCallback(choices[1]) end
                            end)))
                    end
                    return
                end
            else
                resolveTurn(unit)
                return
            end
        end
        refreshAll()
        if orderIndex > #order then round = round + 1 end
        refreshQueue()
        scheduleNext()
    end

    -- Desistir: encerra a batalha em andamento como DERROTA e abre o relatorio
    -- com as estatisticas ate a rodada atual. Passa pelo mesmo showResult do fim
    -- normal, entao registro em PlayerStatistics, contagem de batalhas e commit
    -- do estado acontecem igual -- nada de caminho paralelo.
    -- Confirmacao em dois toques porque a acao e irreversivel e custa a batalha.
    local desistirArmado = false
    makeTextButton(self, "DESISTIR", display.right - 298,
        display.bottom + 28, 110, 48,
        function(label)
            if battleOver or resultPending then return end
            if not desistirArmado then
                desistirArmado = true
                label:setString("CONFIRMA?")
                return
            end
            label:setString("DESISTIR")
            paused = false
            showResult(false)
        end, { danger = true })

    local pauseLabel
    pauseLabel = makeTextButton(self, "PAUSAR", display.right - 180,
        display.bottom + 28, 110, 48,
        function(label)
            paused = not paused
            label:setString(paused and "CONTINUAR" or "PAUSAR")
            refreshAll()
            if not paused and not awaitingPlayerChoice and not awaitingTargetChoice then
                scheduleNext(0.1)
            end
        end)
    makeTextButton(self, "VEL. 1x", display.right - 62,
        display.bottom + 28, 110, 48,
        function(label)
            fast = not fast
            label:setString(fast and "VEL. 2x" or "VEL. 1x")
        end)

    makeTextButton(self, "INSPECIONAR", display.left + 80,
        display.bottom + 28, 132, 48, function()
            if battleOver or resultPending then return end
            local wasPaused = paused
            paused = true
            local lines = {}
            for _, team in ipairs({ playerUnits, enemyUnits }) do
                lines[#lines + 1] = team == playerUnits and "SUA EQUIPE" or "INIMIGOS"
                for _, member in ipairs(team) do
                    if Combat.isAlive(member) then lines[#lines + 1] = BattlePreview.details(member) end
                end
            end
            BattleChoicePanel.show(self, { title = "EQUIPE - ARRASTE PARA LER",
                message = table.concat(lines, "\n\n"), options = {}, cancelText = "FECHAR",
                onCancel = function()
                    paused = wasPaused
                    if not paused then scheduleNext(0.1) end
                end })
        end)

    local returnScene = pending and pending.returnScene or "MainScene"
    ui.backButton(self, function()
        -- Retirada na Arena conta como DERROTA: sem isso dava pra sair antes
        -- do fim e repetir sem consumir tentativa nem perder rank.
        if pending.mode == "arena" and not battleOver then
            ui.confirm(self, "Desistir conta como DERROTA na Arena. Sair?", function()
                local Arena = require("app.logic.Arena")
                Arena.resolveBattle(shared, pending.arena, false, nil, true)
                StateService.commit(shared)
                ui.enterPageScene(self, returnScene)
            end)
            return
        end
        ui.enterPageScene(self, returnScene)
    end)
    refreshAll()
    addHistory("Toque no seu personagem e depois no alvo destacado.")
    if testSequenceActive then
        local testUnit
        for _, unit in ipairs(playerUnits) do
            if unit.id == testCharacterId then testUnit = unit; break end
        end
        local testTarget = Combat.aliveMembers(enemyUnits)[1]
        if not testUnit or not testTarget then
            testTrace("SETUP_FAIL", testUnit and "missing_target" or "missing_character")
        else
            -- O alvo reforcado impede o ensaio de encerrar antes da terceira acao.
            -- Isto existe apenas no processo aberto pela ferramenta de teste.
            testTarget.maxHp = math.max(testTarget.maxHp, testUnit.atk * 100)
            testTarget.hp = testTarget.maxHp
            local testIndex = 0
            runTestAction = function()
                testIndex = testIndex + 1
                local action = testActions[testIndex]
                if not action then
                    testTrace("SEQUENCE_COMPLETE", testUnit.name)
                    return
                end
                testTrace(action, "RUN_REQUEST", testIndex)
                resolveTurn(testUnit, testTarget, action)
            end
            testTrace("SEQUENCE_START", testUnit.name, table.concat(testActions, ","))
            self:runAction(cc.Sequence:create(
                cc.DelayTime:create(.8),
                cc.CallFunc:create(runTestAction)))
        end
    else
        scheduleNext(0.8)
    end
end

return BattleScene
