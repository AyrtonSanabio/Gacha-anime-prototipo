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
        { scene = "EventRouletteScene",  name = "Roleta da Sorte",       icon = "icon_event_roulette.png", key = "roulette" },
        { scene = "EventEggsScene",      name = "Quebra-Ovos",           icon = "chest_bronze.png",        key = "eggs" },
        { scene = "EventFindPrizeScene", name = "Ache o Premio",         icon = "icon_pack.png",           key = "find" },
        { scene = "EventRpsScene",       name = "Pedra Papel Tesoura",   icon = "rps_rock.png",             key = "rps" },
        { scene = "EventDiceScene",      name = "Dados da Sorte",        icon = "event_die_6.png",          key = "dice" },
        { scene = "EventHammerScene",    name = "Esmaga-Bau",            icon = "chest_bronze.png",        key = "hammer" },
        { scene = "EventLuckyCatScene",  name = "Gato da Sorte",         icon = "icon_lucky_cat.png",      key = "luckycat" },
        { scene = "EventTreasureScene",  name = "Caca ao Tesouro",       icon = "chest_open_burst.png",    key = "treasure" },
        { scene = "EventHiLoScene",      name = "Maior ou Menor",        icon = "op_diamond.png",          key = "hilo" },
    }

    -- A arte concentra os personagens na esquerda; a grade ocupa apenas a
    -- metade direita e e centralizada matematicamente dentro dessa regiao.
    local gridLeft = display.left + W * 0.535
    local gridRight = display.right - 28
    local gridWidth = gridRight - gridLeft
    local cardW = math.min(158, (gridWidth - 24) / 3)
    local eventGrid = Layout.grid(gridLeft, gridRight, display.top - 120,
        cardW, 92, 3, 3, 12, 14)

    local yellow = cc.c3b(255, 214, 54)
    local paleYellow = cc.c3b(255, 235, 155)
    ui.label(self, "Eventos Especiais", gridLeft, display.top - 94, 18, yellow, "left")

    for i, game in ipairs(games) do
        local x, y = Layout.gridPos(eventGrid, i)
        local panel = cc.LayerColor:create(cc.c4b(12, 12, 14, 218),
            eventGrid.cardW, eventGrid.cardH)
        panel:setPosition(x - eventGrid.cardW / 2, y - eventGrid.cardH / 2)
        self:addChild(panel, 1)
        ui.blackBorder(self, x - eventGrid.cardW / 2, y - eventGrid.cardH / 2,
            eventGrid.cardW, eventGrid.cardH, 2)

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
        icon:setPosition(x - eventGrid.cardW / 2 + 26, y)
        icon:setScale(Layout.scaleFor(icon, 40))
        self:addChild(icon, 3)

        ui.label(self, game.name, x - eventGrid.cardW / 2 + 48,
            y + 12, 11, yellow, "left"):setLocalZOrder(4)
        ui.label(self, "gratis " .. Events.freeLeft(shared, game.key) .. "/" .. Events.FREE_PER_DAY[game.key],
            x - eventGrid.cardW / 2 + 48, y - 12, 10, paleYellow, "left"):setLocalZOrder(4)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return EventsScene
