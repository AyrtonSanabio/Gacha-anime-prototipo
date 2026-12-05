local ActionErrors = require("app.ui.ActionErrors")

local EventHammerScene = class("EventHammerScene", cc.load("mvc").ViewBase)

-- EVENTO DO MARTELO (espec §11): vários alvos aparecem; o jogador esmaga UM e
-- leva o prêmio sorteado dele. Reusa chest_bronze + fx_destruction. Cada esmagada
-- consome uma tentativa. Lógica/prêmios em app/logic/Events.lua.

local ui = require("app.ui")

function EventHammerScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local EventGuide = require("app.widgets.EventGuide")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 165)
    ui.topBar(self, 90, "Esmaga-Baú")
    EventGuide.mount(self, ui, Events, shared, "hammer")

    ui.sectionBand(self, cx - 250, cy + 150, 500, "Escolha um baú e esmague")
    local resultLabel = ui.label(self, "", cx, cy + 118, 16, cc.c3b(255, 230, 150))
    local infoLabel = ui.label(self, "", cx, display.bottom + 60, 14, cc.c3b(210, 220, 240))
    local function refreshInfo()
        infoLabel:setString("Marteladas grátis hoje: " .. Events.freeLeft(shared, "hammer") .. "/" ..
            Events.FREE_PER_DAY.hammer .. "     extra: " .. Events.EXTRA_COST.hammer .. " diamantes")
    end
    refreshInfo()

    local N = Events.HAMMER_TARGETS
    local cols = 3
    local cardW, cardH = 150, 120
    local gapX, gapY = 30, 26
    local totalW = cols * cardW + (cols - 1) * gapX
    local startX = cx - totalW / 2 + cardW / 2
    local startY = cy + 66

    local nodes = {}
    local busy = false

    local function smash(i, confirmedPaid)
        if busy then return end
        if nodes[i].done then return end
        if not ui.requestEventAttempt(self, shared, Events, "hammer", confirmedPaid,
            function() smash(i, true) end, "Sem marteladas grátis e diamantes insuficientes") then return end
        busy = true
        local node = nodes[i]
        node.done = true
        local prize = Events.weightedPick(Events.HAMMER_PRIZES)
        local accepted, reason = Events.commitAttempt(shared, prize)
        if not accepted then
            Events.cancelAttempt(shared)
            busy = false; node.done = false
            ui.toast(self, ActionErrors.message(reason)); return
        end
        audio.playSound("sounds/sfx_attack.mp3")

        -- efeito de destruição (aditivo) por cima do baú
        local fx = display.newSprite("hud/fx_destruction.png", node.x, node.y):addTo(self)
        fx:setScale(0.5); fx:setOpacity(0); fx:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
        fx:runAction(cc.Sequence:create(
            cc.Spawn:create(cc.FadeIn:create(0.06), cc.ScaleTo:create(0.18, 0.9)),
            cc.FadeOut:create(0.25), cc.CallFunc:create(function() fx:removeFromParent() end)))
        node.chest:runAction(cc.Sequence:create(cc.ScaleTo:create(0.08, 0.55),
            cc.FadeOut:create(0.2)))
        resultLabel:setString("Achou: " .. prize.label .. "!")
        audio.playSound("sounds/sfx_coin.mp3")
        refreshInfo()

        -- reinicia a bancada depois de um tempinho pra próxima martelada
        self:runAction(cc.Sequence:create(cc.DelayTime:create(0.9), cc.CallFunc:create(function()
            node.chest:setTexture("hud/chest_bronze.png")
            node.chest:setScale(node.baseScale); node.chest:setOpacity(255)
            node.done = false
            busy = false
        end)))
    end

    for i = 1, N do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local x = startX + col * (cardW + gapX)
        local y = startY - row * (cardH + gapY)
        ui.mangaPanel(self, x - cardW / 2, y - cardH / 2, cardW, cardH,
            { z = 1, shadowAlpha = 72 })
        local chest = ui.safeSprite("chest_bronze.png")
        chest:setPosition(x, y); self:addChild(chest)
        chest:setScale(0.7)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0); hit:setScaleX(cardW / 130); hit:setScaleY(cardH / 110)
        hit:onClicked(function() ui.playClick(); smash(i) end)
        cc.Menu:create(hit):move(x, y):addTo(self, 5)
        nodes[i] = { chest = chest, x = x, y = y, baseScale = 0.7, done = false }
    end

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventHammerScene
