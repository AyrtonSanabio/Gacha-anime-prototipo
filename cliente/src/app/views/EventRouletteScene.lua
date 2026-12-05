local ActionErrors = require("app.ui.ActionErrors")

local EventRouletteScene = class("EventRouletteScene", cc.load("mvc").ViewBase)

-- Minijogo de ROLETA: roda de 8 fatias (Events.ROULETTE_PRIZES) que gira e
-- desacelera até parar num prêmio sorteado por peso. 1 giro grátis/dia; extras
-- custam diamante (Events.EXTRA_COST). O ponteiro fica fixo no topo.

local ui = require("app.ui")

local function deg2rad(d) return d * math.pi / 180 end

function EventRouletteScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, require("app.music").currentBackground())
    ui.dim(self, 150)
    ui.topBar(self, 90, "Roleta da Sorte")
    ui.sectionBand(self, cx - 250, display.top - 68, 500, "Prêmios da rodada")

    local prizes = Events.ROULETTE_PRIZES
    local N = #prizes
    local segAng = 360 / N
    local R = 128

    ----------------------------------------------------------------
    -- roda (nó que gira) com fatias coloridas + rótulos
    ----------------------------------------------------------------
    local wheel = cc.Node:create()
    wheel:setPosition(cx, cy - 5)
    self:addChild(wheel)

    local SECTOR_A = cc.c4f(0.20, 0.23, 0.40, 1)
    local SECTOR_B = cc.c4f(0.34, 0.26, 0.46, 1)
    local RARE     = cc.c4f(0.55, 0.42, 0.15, 1) -- fatias de diamante alto / baú ouro

    local dn = cc.DrawNode:create()
    wheel:addChild(dn)
    for i = 1, N do
        local a0 = (i - 1) * segAng
        local a1 = i * segAng
        local p = prizes[i]
        local col = (i % 2 == 0) and SECTOR_A or SECTOR_B
        if (p.kind == "diamond" and p.amount >= 100) or (p.kind == "item" and p.item == "chest_gold") then
            col = RARE
        end
        -- leque de triângulos aproximando a fatia (arco em passos)
        local steps = 5
        for s = 0, steps - 1 do
            local t0 = deg2rad(a0 + (a1 - a0) * s / steps)
            local t1 = deg2rad(a0 + (a1 - a0) * (s + 1) / steps)
            dn:drawTriangle(
                cc.p(0, 0),
                cc.p(R * math.sin(t0), R * math.cos(t0)),
                cc.p(R * math.sin(t1), R * math.cos(t1)),
                col
            )
        end
        -- rótulo no meio da fatia
        local mid = deg2rad(a0 + segAng / 2)
        local lx, ly = 0.64 * R * math.sin(mid), 0.64 * R * math.cos(mid)
        ui.label(wheel, p.label, lx, ly, 11, cc.c3b(255, 240, 210))
    end
    -- aro + cubo central
    local ring = cc.DrawNode:create()
    ring:drawCircle(cc.p(0, 0), R, 0, 48, false, 1, 1, cc.c4f(1, 0.85, 0.4, 1))
    wheel:addChild(ring)
    ui.icon(self, "roster_star_small.png", cx, cy - 5, 1.1)

    -- ponteiro fixo no topo (triângulo apontando pra baixo)
    local pointer = cc.DrawNode:create()
    pointer:drawTriangle(cc.p(-14, 18), cc.p(14, 18), cc.p(0, -10), cc.c4f(1, 0.8, 0.2, 1))
    pointer:setPosition(cx, cy - 5 + R + 6)
    self:addChild(pointer)

    ----------------------------------------------------------------
    -- estado de giro + info de tentativas
    ----------------------------------------------------------------
    local wheelRotation = 0
    local spinning = false

    local infoLabel = ui.label(self, "", cx, display.bottom + 120, 14, cc.c3b(210, 220, 240))
    local function refreshInfo()
        local free = Events.freeLeft(shared, "roulette")
        infoLabel:setString("Grátis hoje: " .. free .. "/" .. Events.FREE_PER_DAY.roulette ..
            "   ·   extra: " .. Events.EXTRA_COST.roulette .. " diamantes")
    end
    refreshInfo()

    local function showResult(prize)
        local root = cc.Node:create()
        root:setCascadeOpacityEnabled(true)
        self:addChild(root, ui.LAYER.MODAL)
        local d = cc.LayerColor:create(cc.c4b(0, 0, 0, 180), display.width, display.height)
        d:setPosition(display.left, display.bottom)
        root:addChild(d)
        ui.label(root, "Você ganhou", cx, cy + 40, 20, ui.HIFI_YELLOW)
        ui.label(root, (prize.label:gsub("\n", " ")), cx, cy - 5, 24, cc.c3b(150, 255, 170))
        root:runAction(cc.Sequence:create(
            cc.DelayTime:create(1.8), cc.FadeOut:create(0.4),
            cc.CallFunc:create(function() root:removeFromParent() end)
        ))
    end

    ----------------------------------------------------------------
    -- botão de girar
    ----------------------------------------------------------------
    local function spin(confirmedPaid)
        if spinning then return end
        if not ui.requestEventAttempt(self, shared, Events, "roulette", confirmedPaid,
            function() spin(true) end, "Sem giros gratis e diamantes insuficientes") then return end
        spinning = true
        refreshInfo()

        local prize, idx = Events.weightedPick(prizes)
        local center = (idx - 1) * segAng + segAng / 2
        local jitter = math.random(-15, 15)
        local delta = 5 * 360 + ((-center - wheelRotation) % 360) + jitter
        wheelRotation = wheelRotation + delta

        audio.playSound("sounds/sfx_select.mp3")
        wheel:runAction(cc.Sequence:create(
            cc.EaseSineOut:create(cc.RotateBy:create(2.6, delta)),
            cc.CallFunc:create(function()
                local accepted, reason = Events.commitAttempt(shared, prize)
                if not accepted then
                    Events.cancelAttempt(shared)
                    spinning = false
                    ui.toast(self, ActionErrors.message(reason)); return
                end
                audio.playSound("sounds/sfx_coin.mp3")
                showResult(prize)
                spinning = false
            end)
        ))
    end

    local spinBtn = cc.MenuItemImage:create("hud/btn_event_roulette_spin.png", "hud/btn_event_roulette_spin.png")
        :onClicked(function()
            if spinning then return end
            ui.playClick()
            spin()
        end)
    spinBtn:setScale(0.58)
    cc.Menu:create(spinBtn):move(cx, display.bottom + 70):addTo(self)
    ui.label(self, "GIRAR", cx, display.bottom + 24, 14, cc.c3b(255, 230, 150))

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventRouletteScene
