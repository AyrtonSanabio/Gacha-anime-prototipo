local ActionErrors = require("app.ui.ActionErrors")

local EventEggsScene = class("EventEggsScene", cc.load("mvc").ViewBase)

-- Minijogo dos OVOS: 3 ovos que você quebra com um martelo; cada ovo revela um
-- prêmio sorteado (Events.EGG_PRIZES). 3 quebras grátis/dia; extras custam
-- diamante. Cada ovo = 1 tentativa.

local ui = require("app.ui")

function EventEggsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, require("app.music").currentBackground())
    ui.dim(self, 150)
    ui.topBar(self, 90, "Quebra-Ovos")
    ui.sectionBand(self, cx - 260, display.top - 68, 520,
        "Quebre um ovo e revele a recompensa")

    local infoLabel = ui.label(self, "", cx, display.bottom + 120, 14, cc.c3b(210, 220, 240))
    local function refreshInfo()
        infoLabel:setString("Quebras grátis hoje: " .. Events.freeLeft(shared, "eggs") .. "/" ..
            Events.FREE_PER_DAY.eggs .. "   ·   extra: " .. Events.EXTRA_COST.eggs .. " diamantes")
    end
    refreshInfo()

    local broken = { false, false, false }
    local busy = false

    local function smashHammer(x, y, onHit)
        local h = cc.DrawNode:create()
        h:drawSolidRect(cc.p(-26, 8), cc.p(26, 30), cc.c4f(0.45, 0.47, 0.52, 1))   -- cabeça
        h:drawSolidRect(cc.p(-6, -34), cc.p(6, 12), cc.c4f(0.4, 0.28, 0.16, 1))     -- cabo
        h:setPosition(x + 60, y + 90)
        h:setRotation(60)
        self:addChild(h, ui.LAYER.PAINEL)
        h:runAction(cc.Sequence:create(
            cc.EaseSineIn:create(cc.RotateTo:create(0.18, -10)),
            cc.CallFunc:create(function() if onHit then onHit() end end),
            cc.DelayTime:create(0.15),
            cc.CallFunc:create(function() h:removeFromParent() end)
        ))
    end

    local function breakEgg(i, x, eggNode, confirmedPaid)
        if busy or broken[i] then return end
        if not ui.requestEventAttempt(self, shared, Events, "eggs", confirmedPaid,
            function() breakEgg(i, x, eggNode, true) end,
            "Sem quebras gratis e diamantes insuficientes") then return end
        busy = true
        broken[i] = true
        refreshInfo()
        local prize = Events.weightedPick(Events.EGG_PRIZES)
        smashHammer(x, cy, function()
            local accepted, reason = Events.commitAttempt(shared, prize)
            if not accepted then
                Events.cancelAttempt(shared)
                busy = false; broken[i] = nil; refreshInfo()
                ui.toast(self, ActionErrors.message(reason)); return
            end
            audio.playSound("sounds/sfx_coin.mp3")
            eggNode:stopAllActions()
            eggNode:runAction(cc.ScaleTo:create(0.15, 0.55, 0.7))
            local burst = display.newSprite("hud/chest_open_burst.png", x, cy):addTo(self, 300)
            burst:setScale(0.2)
            burst:runAction(cc.Sequence:create(
                cc.Spawn:create(cc.FadeOut:create(0.5), cc.ScaleTo:create(0.5, 1.3)),
                cc.CallFunc:create(function() burst:removeFromParent() end)
            ))
            ui.label(self, prize.label, x, cy - 60, 13, cc.c3b(150, 255, 170))
            busy = false
        end)
    end

    local eggXs = { cx - 150, cx, cx + 150 }
    for i = 1, 3 do
        local x = eggXs[i]
        local eggNode = cc.Node:create()
        eggNode:setPosition(x, cy)
        eggNode:setScaleY(1.25)
        self:addChild(eggNode)
        local egg = cc.DrawNode:create()
        egg:drawDot(cc.p(0, 0), 38, cc.c4f(0.86, 0.87, 0.92, 1))
        egg:drawDot(cc.p(-12, 12), 9, cc.c4f(1, 1, 1, 0.55))
        eggNode:addChild(egg)
        -- balanço leve pra parecer vivo
        eggNode:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.EaseSineInOut:create(cc.RotateTo:create(1.1 + i * 0.1, 5)),
            cc.EaseSineInOut:create(cc.RotateTo:create(1.1 + i * 0.1, -5))
        )))

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(0.75)
        hit:setScaleY(0.95)
        hit:onClicked(function()
            if busy or broken[i] then return end
            ui.playClick()
            breakEgg(i, x, eggNode)
        end)
        cc.Menu:create(hit):move(x, cy):addTo(self)
    end

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventEggsScene
