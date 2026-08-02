
local EventHiLoScene = class("EventHiLoScene", cc.load("mvc").ViewBase)

-- MAIOR OU MENOR (espec §11, evento de escolha/press-your-luck): carta de 1..13;
-- adivinhe se a próxima é MAIOR ou MENOR. Acerto multiplica o pote; erro zera.
-- Sacar garante o pote. Config em app/logic/Events.lua.

local ui = require("app.ui")
local Fonts = require("app.fonts")

local function cardNode(parent, x, y)
    ui.mangaPanel(parent, x - 45, y - 60, 90, 120, { shadowAlpha = 80 })
    local n = Fonts.createTitleLabel("?", 56)
    n:setPosition(x, y); n:setColor(cc.c3b(30, 30, 45)); parent:addChild(n)
    return n
end

function EventHiLoScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)
    -- Uma tentativa reservada em outra tela nao deve bloquear este evento.
    Events.cancelAttempt(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 165)
    ui.topBar(self, 90, "Maior ou Menor")

    local cardLabel = cardNode(self, cx, cy + 40)
    local potLabel = ui.label(self, "", cx, cy + 140, 20, cc.c3b(255, 225, 120))
    local statusLabel = ui.label(self, "Comece uma rodada!", cx, cy - 60, 16, cc.c3b(230, 235, 245))
    local infoLabel = ui.label(self, "", cx, display.bottom + 56, 13, cc.c3b(200, 210, 235))

    local current = nil
    local pot = 0
    local streak = 0
    local running = false

    local function refreshInfo()
        infoLabel:setString("Rodadas grátis hoje: " .. Events.freeLeft(shared, "hilo") .. "/" ..
            Events.FREE_PER_DAY.hilo .. "     extra: " .. Events.EXTRA_COST.hilo .. " diamantes")
    end
    local function refresh()
        potLabel:setString(running and ("Pote: " .. pot .. " moedas  ·  sequência " .. streak) or "")
    end
    refreshInfo(); refresh()

    local higherBtn, lowerBtn, bankBtn, startBtn

    local function setPlayButtons(on)
        higherBtn:setVisible(on); lowerBtn:setVisible(on)
        higherBtn:setEnabled(on); lowerBtn:setEnabled(on)
        -- SACAR só libera depois do 1º acerto -- sem isso dava pra iniciar a
        -- rodada e sacar o pote inicial na hora, sem jogar nada
        bankBtn:setVisible(on and streak > 0)
        bankBtn:setEnabled(on and streak > 0)
        startBtn:setVisible(not on)
        startBtn:setEnabled(not on)
    end

    local function endRun(banked)
        running = false
        local reward = banked and pot > 0 and { kind = "coin", amount = pot } or nil
        Events.commitAttempt(shared, reward)
        if banked and pot > 0 then
            statusLabel:setString("Sacou " .. pot .. " moedas!"); statusLabel:setColor(cc.c3b(150, 255, 150))
            audio.playSound("sounds/sfx_coin.mp3")
        end
        pot = 0; streak = 0
        setPlayButtons(false); refresh()
    end

    local function guess(higher)
        if not running then return end
        local nextCard = Events.hiloCard()
        cardLabel:setString(tostring(nextCard))
        local correct
        if nextCard == current then
            correct = true -- empate conta como acerto (casa generosa)
        elseif higher then
            correct = nextCard > current
        else
            correct = nextCard < current
        end
        current = nextCard
        if correct then
            streak = streak + 1
            pot = math.floor(pot * Events.HILO.winMult)
            audio.playSound("sounds/sfx_star_up.mp3")
            statusLabel:setString("Acertou! Pote subiu."); statusLabel:setColor(cc.c3b(255, 230, 150))
            if streak >= Events.HILO.maxStreak then
                statusLabel:setString("Sequência máxima! Sacando " .. pot)
                endRun(true)
            else
                bankBtn:setVisible(true)
                bankBtn:setEnabled(true)
            end
        else
            audio.playSound("sounds/sfx_defeat.mp3")
            statusLabel:setString("Errou! Perdeu o pote."); statusLabel:setColor(cc.c3b(255, 150, 150))
            endRun(false)
        end
        refresh()
    end

    local function startRun(confirmedPaid)
        if not ui.requestEventAttempt(self, shared, Events, "hilo", confirmedPaid,
            function() startRun(true) end, "Sem rodadas grátis e diamantes insuficientes") then return end
        running = true; pot = Events.HILO.startPot; streak = 0
        current = Events.hiloCard()
        cardLabel:setString(tostring(current))
        statusLabel:setString("A próxima é maior ou menor?"); statusLabel:setColor(cc.c3b(230, 235, 245))
        setPlayButtons(true); refreshInfo(); refresh()
    end

    ui.mangaPanel(self, cx - 270, display.bottom + 38, 540, 92,
        { z = 0, shadowAlpha = 72 })
    startBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); startRun() end)
    ui.fitNode(startBtn, 190, 46)
    cc.Menu:create(startBtn):move(cx, display.bottom + 104):addTo(self)
    ui.label(self, "JOGAR", cx, display.bottom + 104, 14):setLocalZOrder(3)

    higherBtn = cc.MenuItemLabel:create(Fonts.createBodyLabel("▲ MAIOR", 18, true))
        :onClicked(function() ui.playClick(); guess(true) end)
    higherBtn:setColor(cc.c3b(150, 230, 150)); higherBtn:setVisible(false)
    higherBtn:setEnabled(false)
    cc.Menu:create(higherBtn):move(cx - 120, display.bottom + 104):addTo(self)

    lowerBtn = cc.MenuItemLabel:create(Fonts.createBodyLabel("▼ MENOR", 18, true))
        :onClicked(function() ui.playClick(); guess(false) end)
    lowerBtn:setColor(cc.c3b(255, 170, 170)); lowerBtn:setVisible(false)
    lowerBtn:setEnabled(false)
    cc.Menu:create(lowerBtn):move(cx + 120, display.bottom + 104):addTo(self)

    bankBtn = cc.MenuItemLabel:create(Fonts.createBodyLabel("SACAR", 17, true))
        :onClicked(function() ui.playClick(); endRun(true) end)
    bankBtn:setColor(cc.c3b(255, 225, 120)); bankBtn:setVisible(false)
    bankBtn:setEnabled(false)
    cc.Menu:create(bankBtn):move(cx, display.bottom + 62):addTo(self)

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventHiLoScene
