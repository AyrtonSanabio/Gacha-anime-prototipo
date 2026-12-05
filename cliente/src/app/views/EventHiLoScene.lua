local ActionErrors = require("app.ui.ActionErrors")

local EventHiLoScene = class("EventHiLoScene", cc.load("mvc").ViewBase)

-- MAIOR OU MENOR (espec §11, evento de escolha/press-your-luck): carta de 1..13;
-- adivinhe se a próxima é MAIOR ou MENOR. Acerto multiplica o pote; erro zera.
-- Sacar garante o pote. Config em app/logic/Events.lua.

local ui = require("app.ui")

local function cardNode(parent, x, y)
    ui.mangaPanel(parent, x - 45, y - 60, 90, 120, { shadowAlpha = 80 })
    return ui.label(parent, "?", x, y, 56, cc.c3b(30, 30, 45), nil, "display")
end

function EventHiLoScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local EventGuide = require("app.widgets.EventGuide")
    Events.ensureDay(shared)
    -- Uma tentativa reservada em outra tela nao deve bloquear este evento.
    Events.cancelAttempt(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 165)
    ui.topBar(self, 90, "Maior ou Menor")
    EventGuide.mount(self, ui, Events, shared, "hilo")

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
    local higherText, lowerText, bankText, startText

    local function setControl(button, label, visible, enabled)
        button:setVisible(visible)
        button:setEnabled(enabled)
        label:setVisible(visible)
    end

    local function setPlayButtons(on)
        setControl(higherBtn, higherText, on, on)
        setControl(lowerBtn, lowerText, on, on)
        -- SACAR só libera depois do 1º acerto -- sem isso dava pra iniciar a
        -- rodada e sacar o pote inicial na hora, sem jogar nada
        setControl(bankBtn, bankText, on and streak > 0, on and streak > 0)
        setControl(startBtn, startText, not on, not on)
    end

    local function endRun(banked)
        running = false
        local reward = banked and pot > 0 and { kind = "coin", amount = pot } or nil
        local accepted, reason = Events.commitAttempt(shared, reward)
        if not accepted then
            Events.cancelAttempt(shared)
            pot = 0; streak = 0; setPlayButtons(false); refresh()
            ui.toast(self, ActionErrors.message(reason)); return
        end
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
        local correct = Events.hiloGuess(current, nextCard, higher)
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
                setControl(bankBtn, bankText, true, true)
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
    startBtn:setPosition(cx, display.bottom + 104)

    higherBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() ui.playClick(); guess(true) end)
    ui.fitNode(higherBtn, 190, 48)
    higherBtn:setColor(cc.c3b(125, 205, 140))
    higherBtn:setPosition(cx - 120, display.bottom + 104)

    lowerBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() ui.playClick(); guess(false) end)
    ui.fitNode(lowerBtn, 190, 48)
    lowerBtn:setColor(cc.c3b(220, 125, 125))
    lowerBtn:setPosition(cx + 120, display.bottom + 104)

    bankBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); endRun(true) end)
    ui.fitNode(bankBtn, 156, 36)
    bankBtn:setPosition(cx, display.bottom + 62)

    -- Um unico menu controla todos os hitboxes. Menus sobrepostos com itens
    -- invisiveis disputavam o mesmo toque no runtime antigo do Quick/Cocos.
    cc.Menu:create(startBtn, higherBtn, lowerBtn, bankBtn):move(0, 0):addTo(self, 5)
    startText = ui.label(self, "JOGAR", cx, display.bottom + 104, 14, cc.c3b(30, 25, 18))
    higherText = ui.label(self, "MAIOR", cx - 120, display.bottom + 104, 16, cc.c3b(255, 255, 255))
    lowerText = ui.label(self, "MENOR", cx + 120, display.bottom + 104, 16, cc.c3b(255, 255, 255))
    bankText = ui.label(self, "SACAR", cx, display.bottom + 62, 14, cc.c3b(30, 25, 18))
    for _, label in ipairs({ startText, higherText, lowerText, bankText }) do
        label:setLocalZOrder(6)
    end
    setPlayButtons(false)

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventHiLoScene
