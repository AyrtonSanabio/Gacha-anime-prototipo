local ActionErrors = require("app.ui.ActionErrors")

local EventTreasureScene = class("EventTreasureScene", cc.load("mvc").ViewBase)

-- CAÇA AO TESOURO (espec §11, press-your-luck): abre baús em sequência; cada um
-- soma moedas crescentes, mas há chance CRESCENTE de bomba que zera a rodada.
-- Sacar a qualquer hora garante o acumulado. Reusa bg_fga_treasure + chest_bronze
-- + chest_open_burst + fx_destruction. Config em app/logic/Events.lua.

local ui = require("app.ui")

function EventTreasureScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local EventGuide = require("app.widgets.EventGuide")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_fga_treasure.png")
    ui.dim(self, 155)
    ui.topBar(self, 90, "Caça ao Tesouro")
    EventGuide.mount(self, ui, Events, shared, "treasure")
    ui.sectionBand(self, cx - 260, cy + 178, 520, "Expedição de alto risco")
    ui.mangaPanel(self, cx - 280, display.bottom + 36, 560, 96,
        { z = 0, shadowAlpha = 72 })

    local chest = ui.safeSprite("chest_bronze.png")
    chest:setPosition(cx, cy + 30); chest:setScale(1.0); self:addChild(chest)
    ui.breathe(chest, 1.0)

    local potLabel = ui.label(self, "", cx, cy + 150, 22, cc.c3b(255, 225, 120))
    local riskLabel = ui.label(self, "", cx, cy - 90, 14, cc.c3b(255, 180, 150))
    local statusLabel = ui.label(self, "Comece uma expedição!", cx, cy - 120, 16, cc.c3b(230, 235, 245))
    local infoLabel = ui.label(self, "", cx, display.bottom + 58, 13, cc.c3b(200, 210, 235))

    local pot = 0
    local chestIndex = 0
    local running = false

    local function refreshInfo()
        infoLabel:setString("Expedições grátis hoje: " .. Events.freeLeft(shared, "treasure") .. "/" ..
            Events.FREE_PER_DAY.treasure .. "     extra: " .. Events.EXTRA_COST.treasure .. " diamantes")
    end
    local function refresh()
        potLabel:setString("Acumulado: " .. pot .. " moedas")
        if running then
            local nextRisk = math.floor(Events.treasureBombChance(chestIndex + 1) * 100)
            riskLabel:setString("Risco do próximo baú: " .. nextRisk .. "%   ·   próximo vale ~" ..
                Events.treasureChestValue(chestIndex + 1))
        else
            riskLabel:setString("")
        end
    end
    refreshInfo(); refresh()

    local openBtn, bankBtn, startBtn

    local function endRun(banked)
        running = false
        local reward = banked and pot > 0 and { kind = "coin", amount = pot } or nil
        local accepted, reason = Events.commitAttempt(shared, reward)
        if not accepted then
            Events.cancelAttempt(shared)
            pot = 0; chestIndex = 0; openBtn:setVisible(false); bankBtn:setVisible(false); startBtn:setVisible(true); refresh()
            ui.toast(self, ActionErrors.message(reason)); return
        end
        if banked and pot > 0 then
            statusLabel:setString("Sacou " .. pot .. " moedas!")
            statusLabel:setColor(cc.c3b(150, 255, 150))
            audio.playSound("sounds/sfx_coin.mp3")
        end
        pot = 0; chestIndex = 0
        openBtn:setVisible(false); bankBtn:setVisible(false); startBtn:setVisible(true)
        refresh()
    end

    local function openNext()
        if not running then return end
        chestIndex = chestIndex + 1
        local bomb = math.random() < Events.treasureBombChance(chestIndex)
        if bomb then
            audio.playSound("sounds/sfx_defeat.mp3")
            local fx = display.newSprite("hud/fx_destruction.png", cx, cy + 30):addTo(self)
            fx:setScale(0.6); fx:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
            fx:runAction(cc.Sequence:create(cc.ScaleTo:create(0.2, 1.1), cc.FadeOut:create(0.3),
                cc.CallFunc:create(function() fx:removeFromParent() end)))
            statusLabel:setString("BOMBA! Perdeu o acumulado...")
            statusLabel:setColor(cc.c3b(255, 150, 150))
            endRun(false)
            return
        end
        pot = pot + Events.treasureChestValue(chestIndex)
        audio.playSound("sounds/sfx_star_up.mp3")
        local burst = ui.safeSprite("chest_open_burst.png")
        burst:setPosition(cx, cy + 30); burst:setScale(0.8); burst:setOpacity(0)
        burst:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE }); self:addChild(burst)
        burst:runAction(cc.Sequence:create(cc.FadeIn:create(0.1), cc.FadeOut:create(0.4),
            cc.CallFunc:create(function() burst:removeFromParent() end)))
        statusLabel:setString("Baú " .. chestIndex .. " aberto! +" .. Events.treasureChestValue(chestIndex))
        statusLabel:setColor(cc.c3b(255, 230, 150))
        if chestIndex >= Events.TREASURE.maxChests then
            statusLabel:setString("Tesouro máximo! Sacando " .. pot .. " moedas")
            endRun(true)
        end
        refresh()
    end

    local function startRun(confirmedPaid)
        if not ui.requestEventAttempt(self, shared, Events, "treasure", confirmedPaid,
            function() startRun(true) end, "Sem expedições grátis e diamantes insuficientes") then return end
        running = true; pot = 0; chestIndex = 0
        statusLabel:setString("Expedição! Abra baús ou saque."); statusLabel:setColor(cc.c3b(230, 235, 245))
        startBtn:setVisible(false); openBtn:setVisible(true); bankBtn:setVisible(true)
        refreshInfo(); refresh()
    end

    startBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); startRun() end)
    ui.fitNode(startBtn, 190, 46)
    cc.Menu:create(startBtn):move(cx, display.bottom + 100):addTo(self)
    ui.label(self, "EXPEDIÇÃO", cx, display.bottom + 100, 14):setLocalZOrder(3)

    openBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() ui.playClick(); openNext() end)
    openBtn:setScaleX(0.20); openBtn:setScaleY(0.22); openBtn:setVisible(false)
    cc.Menu:create(openBtn):move(cx - 90, display.bottom + 100):addTo(self)
    ui.label(self, "ABRIR", cx - 90, display.bottom + 62, 13, cc.c3b(255, 220, 150))

    bankBtn = cc.MenuItemImage:create("hud/recruit_btn_x1.png", "hud/recruit_btn_x1.png")
        :onClicked(function() ui.playClick(); endRun(true) end)
    bankBtn:setScale(0.8); bankBtn:setVisible(false)
    cc.Menu:create(bankBtn):move(cx + 90, display.bottom + 100):addTo(self)
    ui.label(self, "SACAR", cx + 90, display.bottom + 62, 13, cc.c3b(150, 230, 150))

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventTreasureScene
