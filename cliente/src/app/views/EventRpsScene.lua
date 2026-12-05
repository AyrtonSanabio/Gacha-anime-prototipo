local ActionErrors = require("app.ui.ActionErrors")

local EventRpsScene = class("EventRpsScene", cc.load("mvc").ViewBase)

local ui = require("app.ui")

local CHOICES = {
    { key = "rock",     label = "Pedra",   icon = "rps_rock.png" },
    { key = "paper",    label = "Papel",   icon = "rps_paper.png" },
    { key = "scissors", label = "Tesoura", icon = "rps_scissors.png" },
}

local BEATS = { rock = "scissors", paper = "rock", scissors = "paper" }

local function labelFor(key)
    for _, c in ipairs(CHOICES) do
        if c.key == key then return c.label end
    end
    return key
end

local function choiceFor(key)
    for _, c in ipairs(CHOICES) do
        if c.key == key then return c end
    end
end

function EventRpsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("events"), true)

    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    Events.ensureDay(shared)

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 165)
    ui.topBar(self, 90, "Pedra Papel Tesoura")
    ui.sectionBand(self, cx - 260, cy + 72, 520, "Escolha sua jogada")

    local infoLabel = ui.label(self, "", cx, display.bottom + 122, 14, cc.c3b(210, 220, 240))
    local resultLabel = ui.label(self, "Escolha uma jogada", cx, cy + 25, 20, cc.c3b(255, 230, 150))
    local detailLabel = ui.label(self, "Vitoria: +10.000 moedas", cx, cy - 4, 13, cc.c3b(180, 200, 230))

    local function refreshInfo()
        local free = Events.freeLeft(shared, "rps")
        infoLabel:setString("Jogadas gratis hoje: " .. free .. "/" .. Events.FREE_PER_DAY.rps ..
            "     extra: " .. Events.EXTRA_COST.rps .. " diamantes")
    end
    refreshInfo()

    local animating = false
    local choiceButtons = {}
    local roundNode

    local function play(choice, confirmedPaid)
        if animating then return end
        if not ui.requestEventAttempt(self, shared, Events, "rps", confirmedPaid,
            function() play(choice, true) end, "Sem jogadas gratis e diamantes insuficientes") then return end

        local enemy = CHOICES[math.random(#CHOICES)].key
        animating = true
        for _, button in ipairs(choiceButtons) do button:setEnabled(false) end
        if roundNode then roundNode:removeFromParent() end
        roundNode = cc.Node:create()
        self:addChild(roundNode, 4)

        local playerWrap = cc.Node:create()
        playerWrap:setPosition(cx - 235, cy + 115)
        playerWrap:setScale(0.18)
        playerWrap:setVisible(false)
        roundNode:addChild(playerWrap)
        local playerSprite = ui.safeSprite(choiceFor(choice).icon)
        ui.fitNode(playerSprite, 96, 96)
        playerWrap:addChild(playerSprite)

        local enemyWrap = cc.Node:create()
        enemyWrap:setPosition(cx + 235, cy + 115)
        enemyWrap:setScale(0.18)
        enemyWrap:setVisible(false)
        roundNode:addChild(enemyWrap)
        local enemySprite = ui.safeSprite(choiceFor(enemy).icon)
        ui.fitNode(enemySprite, 96, 96)
        enemyWrap:addChild(enemySprite)

        local playerCaption = ui.label(roundNode, "VOCE", cx - 120, cy + 184, 12, cc.c3b(150, 220, 255))
        local enemyCaption = ui.label(roundNode, "OPONENTE", cx + 120, cy + 184, 12, cc.c3b(255, 170, 170))
        playerCaption:setVisible(false)
        enemyCaption:setVisible(false)
        resultLabel:setString("PEDRA...")
        resultLabel:setColor(cc.c3b(255, 230, 150))
        detailLabel:setString("Prepare sua jogada")

        local function revealResult()
            local msg
            local reward = choice ~= enemy and BEATS[choice] == enemy and {kind="coin",amount=10000,label="10.000 moedas"} or nil
            local accepted, reason = Events.commitAttempt(shared, reward)
            if not accepted then
                Events.cancelAttempt(shared)
                animating = false; for _, button in ipairs(choiceButtons) do button:setEnabled(true) end
                ui.toast(self, ActionErrors.message(reason)); return
            end
            if choice == enemy then
                msg = "EMPATE!"
                resultLabel:setColor(cc.c3b(255, 230, 150))
                audio.playSound("sounds/sfx_select.mp3")
            elseif BEATS[choice] == enemy then
                msg = "VOCE VENCEU! +10.000 moedas"
                resultLabel:setColor(cc.c3b(150, 255, 150))
                audio.playSound("sounds/sfx_coin.mp3")
            else
                msg = "VOCE PERDEU!"
                resultLabel:setColor(cc.c3b(255, 150, 150))
                audio.playSound("sounds/sfx_hit_1.mp3")
            end
            resultLabel:setString(msg)
            detailLabel:setString(labelFor(choice) .. "  x  " .. labelFor(enemy))
            refreshInfo()
            animating = false
            for _, button in ipairs(choiceButtons) do button:setEnabled(true) end
        end

        self:runAction(cc.Sequence:create(
            cc.DelayTime:create(0.32),
            cc.CallFunc:create(function() resultLabel:setString("PAPEL...") end),
            cc.DelayTime:create(0.32),
            cc.CallFunc:create(function() resultLabel:setString("TESOURA!") end),
            cc.DelayTime:create(0.30),
            cc.CallFunc:create(function()
                resultLabel:setString("JA!")
                playerWrap:setVisible(true)
                enemyWrap:setVisible(true)
                playerCaption:setVisible(true)
                enemyCaption:setVisible(true)
                playerWrap:runAction(cc.Spawn:create(
                    cc.EaseSineOut:create(cc.MoveTo:create(0.28, cc.p(cx - 120, cy + 115))),
                    cc.EaseSineOut:create(cc.ScaleTo:create(0.28, 1))))
                enemyWrap:runAction(cc.Spawn:create(
                    cc.EaseSineOut:create(cc.MoveTo:create(0.28, cc.p(cx + 120, cy + 115))),
                    cc.EaseSineOut:create(cc.ScaleTo:create(0.28, 1))))
            end),
            cc.DelayTime:create(0.42),
            cc.CallFunc:create(revealResult)
        ))
    end

    local startX = cx - 180
    for i, c in ipairs(CHOICES) do
        local x = startX + (i - 1) * 180
        local item = cc.MenuItemImage:create("hud/" .. c.icon, "hud/" .. c.icon)
            :onClicked(function() ui.playClick(); play(c.key) end)
        item:setScale(0.9)
        choiceButtons[#choiceButtons + 1] = item
        cc.Menu:create(item):move(x, cy - 85):addTo(self)
        ui.label(self, c.label, x, cy - 162, 16, cc.c3b(255, 230, 160))
    end

    ui.backButton(self, function()
        Events.cancelAttempt(shared)
        self:getApp():enterScene("EventsScene")
    end)
end

return EventRpsScene
