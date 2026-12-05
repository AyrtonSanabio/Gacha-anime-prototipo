local ActionErrors = require("app.ui.ActionErrors")

local EventFindPrizeScene = class("EventFindPrizeScene", cc.load("mvc").ViewBase)

-- Minijogo ACHAR O PRÊMIO: 3 caixas, uma esconde o prêmio grande
-- (Events.FIND_GRAND), as outras consolação. Elas embaralham; você escolhe uma
-- e revela. 1 tentativa grátis/dia; extra custa diamante.

local ui = require("app.ui")

function EventFindPrizeScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, require("app.music").currentBackground())
    ui.dim(self, 150)
    ui.topBar(self, 90, "Ache o Prêmio")
    ui.mangaPanel(self, cx - 280, display.top - 88, 560, 42,
        { z = 1, shadowAlpha = 70 })

    local statusLabel = ui.label(self, "Observe... as caixas vão embaralhar", cx, display.top - 67, 14, ui.HIFI_BLACK)
    local infoLabel = ui.label(self, "", cx, display.bottom + 120, 14, cc.c3b(210, 220, 240))
    local function refreshInfo()
        infoLabel:setString("Grátis hoje: " .. Events.freeLeft(shared, "find") .. "/" ..
            Events.FREE_PER_DAY.find .. "   ·   extra: " .. Events.EXTRA_COST.find .. " diamantes")
    end
    refreshInfo()

    local positions = { cx - 160, cx, cx + 160 }
    local boxY = cy

    -- rewards: 1 grande + 2 consolação, embaralhados
    local rewards = { Events.FIND_GRAND, Events.FIND_CONSOLATION, Events.FIND_CONSOLATION }
    for i = #rewards, 2, -1 do
        local j = math.random(i)
        rewards[i], rewards[j] = rewards[j], rewards[i]
    end

    local canPick = false
    local picked = false
    local atPos = {}      -- atPos[posIdx] = box
    local boxes = {}

    local function revealAll(chosen)
        for _, b in ipairs(boxes) do
            ui.label(self, b.reward.label, b.node:getPositionX(), boxY - 66, 12,
                b.reward == Events.FIND_GRAND and ui.HIFI_YELLOW or cc.c3b(180, 190, 205))
        end
        ui.label(self, chosen.reward == Events.FIND_GRAND and "Você achou o prêmio grande!" or "Quase! Fica a consolação",
            cx, display.top - 62, 15,
            chosen.reward == Events.FIND_GRAND and cc.c3b(150, 255, 170) or cc.c3b(230, 200, 150))
    end

    local function pick(box, node, confirmedPaid)
        if not canPick or picked then return end
        if not ui.requestEventAttempt(self, shared, Events, "find", confirmedPaid,
            function() pick(box, node, true) end,
            "Sem tentativa gratis e diamantes insuficientes") then return end
        picked = true
        canPick = false
        local accepted, reason = Events.commitAttempt(shared, box.reward)
        if not accepted then
            Events.cancelAttempt(shared)
            picked = false; canPick = true
            ui.toast(self, ActionErrors.message(reason)); return
        end
        audio.playSound("sounds/sfx_coin.mp3")
        refreshInfo()
        node:runAction(cc.Sequence:create(
            cc.MoveBy:create(0.12, cc.p(0, 20)), cc.MoveBy:create(0.12, cc.p(0, -20))))
        revealAll(box)
    end

    for i = 1, 3 do
        local node = cc.Node:create()
        node:setPosition(positions[i], boxY)
        self:addChild(node)
        ui.icon(node, "chest_bronze.png", 0, 8, 0.9)
        local box = { node = node, reward = rewards[i], posIdx = i }
        boxes[i] = box
        atPos[i] = box

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:onClicked(function()
            if not canPick or picked then return end
            ui.playClick()
            pick(box, node)
        end)
        cc.Menu:create(hit):move(0, 0):addTo(node)
    end

    ----------------------------------------------------------------
    -- embaralhamento: 5 trocas de posição, encadeadas
    ----------------------------------------------------------------
    local function swap(a, b, dur)
        local b1, b2 = atPos[a], atPos[b]
        b1.node:runAction(cc.EaseSineInOut:create(cc.MoveTo:create(dur, cc.p(positions[b], boxY))))
        b2.node:runAction(cc.EaseSineInOut:create(cc.MoveTo:create(dur, cc.p(positions[a], boxY))))
        atPos[a], atPos[b] = b2, b1
    end

    local seq = { cc.DelayTime:create(0.8) }
    for k = 1, 5 do
        local a = math.random(3)
        local b = a % 3 + 1
        seq[#seq + 1] = cc.CallFunc:create(function() swap(a, b, 0.3) end)
        seq[#seq + 1] = cc.DelayTime:create(0.34)
    end
    seq[#seq + 1] = cc.CallFunc:create(function()
        canPick = true
        statusLabel:setString("Escolha uma caixa!")
    end)
    self:runAction(cc.Sequence:create(unpack(seq)))

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventFindPrizeScene
