local EventsScene = class("EventsScene", cc.load("mvc").ViewBase)

-- Hub de eventos: nove minijogos em uma grade dedicada. O login semanal ja
-- possui atalho proprio na HUD principal e nao e repetido nesta tela.

local ui = require("app.ui")
local Layout = require("app.layout")

function EventsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)

    local shared = require("app.shared_state")
    require("app.logic.Events").cancelAttempt(shared)
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)

    local W = display.width
    ui.background(self, "bg_event_banquet.png")
    ui.dim(self, 72)
    ui.topBar(self, 90, "Eventos")

    local games = {
        { scene = "EventRouletteScene",  name = "Roleta da Sorte",       icon = "icon_event_roulette.png", key = "roulette", tag = "SORTE" },
        { scene = "EventEggsScene",      name = "Quebra-Ovos",           icon = "chest_bronze.png",        key = "eggs", tag = "PREMIO" },
        { scene = "EventFindPrizeScene", name = "Ache o Premio",         icon = "icon_pack.png",           key = "find", tag = "MEMORIA" },
        { scene = "EventRpsScene",       name = "Pedra Papel Tesoura",   icon = "rps_rock.png",             key = "rps", tag = "DUELO" },
        { scene = "EventDiceScene",      name = "Dados da Sorte",        icon = "event_die_6.png",          key = "dice", tag = "SORTE" },
        { scene = "EventHammerScene",    name = "Esmaga-Bau",            icon = "chest_bronze.png",        key = "hammer", tag = "FORCA" },
        { scene = "EventLuckyCatScene",  name = "Gato da Sorte",         icon = "icon_lucky_cat.png",      key = "luckycat", tag = "BONUS" },
        { scene = "EventTreasureScene",  name = "Caca ao Tesouro",       icon = "chest_open_burst.png",    key = "treasure", tag = "MAPA" },
        { scene = "EventHiLoScene",      name = "Maior ou Menor",        icon = "op_diamond.png",          key = "hilo", tag = "RISCO" },
    }

    -- A arte concentra os personagens na esquerda; a grade ocupa apenas a
    -- metade direita e e centralizada matematicamente dentro dessa regiao.
    local gridLeft = display.left + W * 0.535
    local gridRight = display.right - 28
    local gridWidth = gridRight - gridLeft
    local cardW = math.min(158, (gridWidth - 24) / 3)
    local boardBottom = display.bottom + 38
    local boardTop = display.top - 86
    local board = cc.LayerColor:create(cc.c4b(235, 229, 214, 242),
        gridWidth + 24, boardTop - boardBottom)
    board:setPosition(gridLeft - 12, boardBottom)
    self:addChild(board, 1)
    ui.blackBorder(self, gridLeft - 12, boardBottom, gridWidth + 24,
        boardTop - boardBottom, 3)

    local boardHeader = cc.LayerColor:create(cc.c4b(18, 19, 22, 255),
        gridWidth + 16, 48)
    boardHeader:setPosition(gridLeft - 8, boardTop - 52)
    self:addChild(boardHeader, 2)
    local boardAccent = cc.LayerColor:create(cc.c4b(245, 194, 20, 255), 7, 48)
    boardAccent:setPosition(gridLeft - 8, boardTop - 52)
    self:addChild(boardAccent, 3)

    local eventGrid = Layout.grid(gridLeft, gridRight, boardTop - 78,
        cardW, 92, 3, 3, 12, 14)

    local yellow = cc.c3b(255, 214, 54)
    local paleYellow = cc.c3b(255, 235, 155)
    ui.label(self, "AGENDA DE EVENTOS", gridLeft + 8, boardTop - 29,
        18, cc.c3b(245, 245, 242), "left"):setLocalZOrder(4)
    ui.label(self, "9 ATIVIDADES", gridRight - 8, boardTop - 29,
        10, cc.c3b(185, 185, 182), "right"):setLocalZOrder(4)

    for i, game in ipairs(games) do
        local x, y = Layout.gridPos(eventGrid, i)
        local panel = cc.LayerColor:create(cc.c4b(28, 29, 32, 248),
            eventGrid.cardW, eventGrid.cardH)
        panel:setPosition(x - eventGrid.cardW / 2, y - eventGrid.cardH / 2)
        self:addChild(panel, 1)
        ui.blackBorder(self, x - eventGrid.cardW / 2, y - eventGrid.cardH / 2,
            eventGrid.cardW, eventGrid.cardH, 2)
        local accent = cc.LayerColor:create(
            i == 1 and cc.c4b(245, 194, 20, 255) or cc.c4b(174, 47, 40, 255),
            eventGrid.cardW, 6)
        accent:setPosition(x - eventGrid.cardW / 2, y + eventGrid.cardH / 2 - 6)
        self:addChild(accent, 3)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(eventGrid.cardW / 130)
        hit:setScaleY(eventGrid.cardH / 110)
        hit:onClicked(function()
            ui.playClick()
            self:getApp():enterScene(game.scene)
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 3)

        local icon = ui.safeSprite(game.icon)
        icon:setPosition(x - eventGrid.cardW / 2 + 30, y + 4)
        icon:setScale(Layout.scaleFor(icon, 44))
        self:addChild(icon, 3)

        ui.label(self, string.format("%02d  %s", i, game.tag),
            x - eventGrid.cardW / 2 + 56, y + 25, 8,
            cc.c3b(165, 165, 162), "left"):setLocalZOrder(4)
        ui.label(self, game.name, x - eventGrid.cardW / 2 + 56,
            y + 7, 11, yellow, "left"):setLocalZOrder(4)
        local free = Events.freeLeft(shared, game.key)
        local total = Events.FREE_PER_DAY[game.key]
        ui.label(self, "GRATIS  " .. free .. "/" .. total,
            x - eventGrid.cardW / 2 + 56, y - 15, 9,
            free > 0 and paleYellow or cc.c3b(150, 150, 150), "left"):setLocalZOrder(4)
        ui.label(self, "JOGAR  >", x + eventGrid.cardW / 2 - 10,
            y - 34, 8, cc.c3b(220, 220, 215), "right"):setLocalZOrder(4)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return EventsScene
