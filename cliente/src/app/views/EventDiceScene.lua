local ActionErrors = require("app.ui.ActionErrors")

local EventDiceScene = class("EventDiceScene", cc.load("mvc").ViewBase)

-- EVENTO DE DADOS (espec §11): jogador e "casa" rolam 2d6; maior soma vence
-- moedas proporcionais. Dupla dá bônus. Lógica/prêmios em app/logic/Events.lua.

local ui = require("app.ui")

local function die(parent, x, y)
    local node = cc.Node:create()
    node:setPosition(x, y)
    node.faces = {}
    for value = 1, 6 do
        local sprite = ui.safeSprite("event_die_" .. value .. ".png")
        ui.fitNode(sprite, 64, 64)
        sprite:setVisible(value == 1)
        node:addChild(sprite)
        node.faces[value] = sprite
    end
    parent:addChild(node)
    return node
end

local function setDie(node, value)
    for face, sprite in ipairs(node.faces) do
        sprite:setVisible(face == value)
    end
end

function EventDiceScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local EventGuide = require("app.widgets.EventGuide")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 165)
    ui.topBar(self, 90, "Dados da Sorte")
    EventGuide.mount(self, ui, Events, shared, "dice")
    ui.sectionBand(self, cx - 250, cy + 128, 500, "Duelo de dados")

    ui.label(self, "VOCÊ", cx - 150, cy + 96, 15, cc.c3b(150, 220, 255))
    ui.label(self, "CASA", cx + 150, cy + 96, 15, cc.c3b(255, 170, 170))
    local pd1 = die(self, cx - 185, cy + 40)
    local pd2 = die(self, cx - 115, cy + 40)
    local hd1 = die(self, cx + 115, cy + 40)
    local hd2 = die(self, cx + 185, cy + 40)
    ui.label(self, "x", cx, cy + 40, 24, cc.c3b(230, 230, 235))

    ui.mangaPanel(self, cx - 250, cy - 82, 500, 82, { z = 1, shadowAlpha = 76 })
    local resultLabel = ui.label(self, "Role os dados!", cx, cy - 30, 22, ui.HIFI_BLACK)
    local detailLabel = ui.label(self, "Maior soma vence · dupla dá bônus", cx, cy - 62, 13, ui.HIFI_BLACK)
    local infoLabel = ui.label(self, "", cx, display.bottom + 118, 14, cc.c3b(210, 220, 240))

    local function refreshInfo()
        infoLabel:setString("Jogadas grátis hoje: " .. Events.freeLeft(shared, "dice") .. "/" ..
            Events.FREE_PER_DAY.dice .. "     extra: " .. Events.EXTRA_COST.dice .. " diamantes")
    end
    refreshInfo()

    local rolling = false
    local function play(confirmedPaid)
        if rolling then return end
        if not ui.requestEventAttempt(self, shared, Events, "dice", confirmedPaid,
            function() play(true) end, "Sem jogadas grátis e diamantes insuficientes") then return end
        rolling = true
        audio.playSound("sounds/sfx_select.mp3")
        -- animação curta de "rolagem" antes de fixar os valores
        local a1, a2 = Events.diceRoll()
        local h1, h2 = Events.diceRoll()
        local ticks = 0
        local shuffle
        shuffle = cc.RepeatForever:create(cc.Sequence:create(cc.DelayTime:create(0.08),
            cc.CallFunc:create(function()
                setDie(pd1, math.random(1, 6)); setDie(pd2, math.random(1, 6))
                setDie(hd1, math.random(1, 6)); setDie(hd2, math.random(1, 6))
                ticks = ticks + 1
                if ticks >= 8 then
                    self:stopAction(shuffle)
                    setDie(pd1, a1); setDie(pd2, a2)
                    setDie(hd1, h1); setDie(hd2, h2)
                    local res, reward = Events.diceResolve(a1, a2, h1, h2)
                    local accepted, reason = Events.commitAttempt(shared, reward)
                    if not accepted then
                        Events.cancelAttempt(shared)
                        rolling = false; refreshInfo()
                        ui.toast(self, ActionErrors.message(reason)); return
                    end
                    if res == "win" then
                        resultLabel:setString("VOCÊ VENCEU! +" .. reward.amount .. " moedas")
                        resultLabel:setColor(cc.c3b(150, 255, 150)); audio.playSound("sounds/sfx_coin.mp3")
                    elseif res == "tie" then
                        resultLabel:setString("Empate · +" .. reward.amount .. " moedas")
                        resultLabel:setColor(cc.c3b(255, 230, 150)); audio.playSound("sounds/sfx_select.mp3")
                    else
                        resultLabel:setString("A casa venceu · +" .. reward.amount .. " (consolação)")
                        resultLabel:setColor(cc.c3b(255, 170, 170)); audio.playSound("sounds/sfx_hit_1.mp3")
                    end
                    detailLabel:setString("Você " .. (a1 + a2) .. "  x  " .. (h1 + h2) .. " Casa")
                    refreshInfo()
                    rolling = false
                end
            end)))
        self:runAction(shuffle)
    end

    ui.actionButton(self, "Rolar", cx, display.bottom + 74, 190, 46, play, { size = 15 })

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventDiceScene
