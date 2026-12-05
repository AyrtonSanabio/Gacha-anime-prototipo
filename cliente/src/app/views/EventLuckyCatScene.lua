local ActionErrors = require("app.ui.ActionErrors")

local EventLuckyCatScene = class("EventLuckyCatScene", cc.load("mvc").ViewBase)

-- GATO DA SORTE / maneki-neko (espec §11, evento simples de recompensa): toca o
-- gato e recebe uma "fortuna" aleatória. Reusa icon_lucky_cat + glow_sparkle.

local ui = require("app.ui")

function EventLuckyCatScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local EventGuide = require("app.widgets.EventGuide")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 170)
    ui.topBar(self, 90, "Gato da Sorte")
    EventGuide.mount(self, ui, Events, shared, "luckycat")

    -- brilho pulsante atrás do gato
    local glow = display.newSprite("hud/glow_sparkle.png", cx, cy + 20):addTo(self)
    glow:setScale(6); glow:setColor(ui.HIFI_YELLOW); glow:setOpacity(90)
    glow:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
    glow:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.FadeTo:create(1.2, 150), cc.FadeTo:create(1.2, 70))))

    local cat = ui.safeSprite("icon_lucky_cat.png")
    cat:setPosition(cx, cy + 20); cat:setScale(1.4); self:addChild(cat)
    ui.breathe(cat, 1.4)

    ui.mangaPanel(self, cx - 250, cy - 150, 500, 58, { z = 1, shadowAlpha = 72 })
    local resultLabel = ui.label(self, "Toque o gato para a sorte do dia", cx, cy - 120, 17, ui.HIFI_BLACK)
    local infoLabel = ui.label(self, "", cx, display.bottom + 70, 14, cc.c3b(210, 220, 240))
    local function refreshInfo()
        infoLabel:setString("Bênçãos grátis hoje: " .. Events.freeLeft(shared, "luckycat") .. "/" ..
            Events.FREE_PER_DAY.luckycat .. "     extra: " .. Events.EXTRA_COST.luckycat .. " diamantes")
    end
    refreshInfo()

    local function tap(confirmedPaid)
        if not ui.requestEventAttempt(self, shared, Events, "luckycat", confirmedPaid,
            function() tap(true) end, "Sem bênçãos grátis e diamantes insuficientes") then return end
        local prize = Events.weightedPick(Events.LUCKYCAT_PRIZES)
        local accepted, reason = Events.commitAttempt(shared, prize)
        if not accepted then
            Events.cancelAttempt(shared)
            ui.toast(self, ActionErrors.message(reason)); return
        end
        audio.playSound("sounds/sfx_star_up.mp3")
        cat:stopAllActions()
        cat:runAction(cc.Sequence:create(
            cc.ScaleTo:create(0.08, 1.6), cc.ScaleTo:create(0.12, 1.4),
            cc.CallFunc:create(function() ui.breathe(cat, 1.4) end)))
        -- faíscas
        for _ = 1, 5 do
            local s = display.newSprite("hud/glow_sparkle.png",
                cx + math.random(-60, 60), cy + 20 + math.random(-40, 60)):addTo(self)
            s:setScale(0.4 + math.random() * 0.8); s:setColor(ui.HIFI_YELLOW); s:setOpacity(0)
            s:setBlendFunc({ src = GL_SRC_ALPHA, dst = GL_ONE })
            s:runAction(cc.Sequence:create(cc.FadeTo:create(0.15, 200), cc.FadeOut:create(0.5),
                cc.CallFunc:create(function() s:removeFromParent() end)))
        end
        resultLabel:setString(prize.label)
        refreshInfo()
    end

    local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    hit:setOpacity(0); hit:setScaleX(2.0); hit:setScaleY(2.0)
    hit:onClicked(function() ui.playClick(); tap() end)
    cc.Menu:create(hit):move(cx, cy + 20):addTo(self, 5)

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventLuckyCatScene
