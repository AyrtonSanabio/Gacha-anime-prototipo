local QuestsScene = class("QuestsScene", cc.load("mvc").ViewBase)

local ui = require("app.ui")

local GOLD = ui.HIFI_YELLOW
local PANEL = ui.withAlpha(ui.HIFI_BLACK, 220)
local CARD = cc.c4b(255, 252, 241, 248)
local CARD_ALT = cc.c4b(244, 247, 252, 248)
local INK = cc.c3b(35, 38, 46)
local MUTED = cc.c3b(94, 101, 116)
local GREEN = cc.c3b(39, 157, 91)

local function panel(parent, x, y, w, h, title)
    local bg = cc.LayerColor:create(ui.CREAM, w, h)
    bg:setPosition(x, y)
    parent:addChild(bg)
    local edge = cc.DrawNode:create()
    edge:drawRect(cc.p(x, y), cc.p(x + w, y + h), cc.c4f(0.04, 0.04, 0.05, 1))
    edge:drawRect(cc.p(x + 1, y + 1), cc.p(x + w - 1, y + h - 1), cc.c4f(0.04, 0.04, 0.05, 1))
    parent:addChild(edge)
    if title then
        ui.label(parent, title, x + 18, y + h - 24, 18, cc.c3b(60, 42, 8), "left")
    end
    return bg
end

local function progressBar(parent, x, y, w, pct, done)
    pct = math.max(0, math.min(1, pct or 0))
    local bg = cc.LayerColor:create(PANEL, w, 8)
    bg:setPosition(x, y)
    parent:addChild(bg)
    local fill = cc.LayerColor:create(done and cc.c4b(53, 190, 111, 255)
        or ui.withAlpha(ui.HIFI_YELLOW, 240), math.max(2, w * pct), 8)
    fill:setPosition(x, y)
    parent:addChild(fill)
end

local function claimButton(parent, x, y, text, enabled, onClick)
    local btn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            ui.playClick()
            if onClick then onClick() end
        end)
    btn:setScale(0.17)
    if enabled then
        btn:setColor(cc.c3b(255, 202, 52))
        btn:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.EaseSineInOut:create(cc.ScaleTo:create(0.65, 0.18)),
            cc.EaseSineInOut:create(cc.ScaleTo:create(0.65, 0.17)))))
    else
        btn:setColor(cc.c3b(145, 145, 150))
    end
    cc.Menu:create(btn):move(x, y):addTo(parent, 5)
    ui.label(parent, text, x, y, 11,
        enabled and cc.c3b(35, 28, 12) or cc.c3b(90, 90, 96)):setLocalZOrder(6)
end

local function statePill(parent, x, y, text, state)
    local color = state == "ready" and cc.c4b(255, 196, 38, 255)
        or (state == "claimed" and cc.c4b(62, 181, 111, 255)
        or cc.c4b(103, 116, 142, 255))
    local width = math.max(78, #text * 7 + 24)
    local bg = cc.LayerColor:create(color, width, 22)
    bg:setPosition(x - width, y - 11)
    parent:addChild(bg, 4)
    ui.label(parent, text, x - width / 2, y, 10,
        state == "ready" and cc.c3b(36, 28, 10) or cc.c3b(255, 255, 255)):setLocalZOrder(5)
end

function QuestsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local Events = require("app.logic.Events")
    local Missions = require("app.logic.Missions")
    local Quests = require("app.logic.Quests")
    Missions.ensureDay(shared)

    local W, H = display.width, display.height
    ui.background(self, "bg_ia_quests.png")
    ui.dim(self, 128)
    ui.topBar(self, 82, "Missoes")

    local leftX = display.left + 34
    local topY = display.top - 92
    local leftW = W * 0.44
    local rightX = leftX + leftW + 26
    local rightW = display.right - rightX - 34
    local panelH = H - 148

    panel(self, leftX, display.bottom + 44, leftW, panelH, "Diarias")
    panel(self, rightX, display.bottom + 44, rightW, panelH, "Sequencias")

    local dailyDone, dailyClaimable = 0, 0
    for i, mission in ipairs(Missions.DAILY) do
        if Missions.isDone(shared, mission) then dailyDone = dailyDone + 1 end
        if Missions.isDone(shared, mission) and not Missions.isClaimed(shared, i) then
            dailyClaimable = dailyClaimable + 1
        end
    end
    local summary = cc.LayerColor:create(cc.c4b(25, 31, 45, 245), leftW - 34, 48)
    summary:setPosition(leftX + 17, topY - 80)
    self:addChild(summary, 2)
    ui.label(self, "PROGRESSO DIARIO", leftX + 34, topY - 56, 11,
        cc.c3b(255, 206, 65), "left"):setLocalZOrder(3)
    ui.label(self, dailyDone .. "/" .. #Missions.DAILY .. " concluidas", leftX + 34, topY - 75, 13,
        cc.c3b(246, 248, 253), "left"):setLocalZOrder(3)
    if dailyClaimable > 0 then
        statePill(self, leftX + leftW - 30, topY - 64,
            dailyClaimable .. " para resgatar", "ready")
    end

    local function refreshMission(i, labels)
        local mission = Missions.DAILY[i]
        local prog = math.min(Missions.progress(shared, mission.key), mission.goal)
        local done = Missions.isDone(shared, mission)
        local claimed = Missions.isClaimed(shared, i)
        labels.status:setString(claimed and "Resgatada" or (done and "Pronta" or "Em progresso"))
        labels.status:setColor(claimed and GREEN or (done and cc.c3b(153, 94, 5) or MUTED))
        labels.count:setString(prog .. "/" .. mission.goal)
    end

    for i, mission in ipairs(Missions.DAILY) do
        local y = topY - 124 - (i - 1) * 76
        local row = cc.LayerColor:create(i % 2 == 0 and CARD_ALT or CARD, leftW - 34, 62)
        row:setPosition(leftX + 17, y - 38)
        self:addChild(row)
        local rail = cc.LayerColor:create(cc.c4b(255, 190, 32, 255), 5, 62)
        rail:setPosition(leftX + 17, y - 38)
        self:addChild(rail, 2)
        ui.label(self, mission.text, leftX + 34, y - 8, 13, INK, "left")
        local count = ui.label(self, "", leftX + leftW - 128, y - 8, 12, MUTED, "right")
        local status = ui.label(self, "", leftX + 34, y - 47, 10, MUTED, "left")
        local prog = math.min(Missions.progress(shared, mission.key), mission.goal)
        local done = Missions.isDone(shared, mission)
        progressBar(self, leftX + 34, y - 30, leftW - 230, prog / mission.goal, done)
        ui.label(self, mission.reward.label, leftX + leftW - 102, y - 30, 11,
            cc.c3b(153, 94, 5), "right")
        local labels = { status = status, count = count }
        refreshMission(i, labels)
        claimButton(self, leftX + leftW - 54, y - 31,
            Missions.isClaimed(shared, i) and "OK" or "Claim",
            done and not Missions.isClaimed(shared, i), function()
                if Missions.isClaimed(shared, i) then ui.toast(self, "Ja resgatada"); return end
                if not Missions.isDone(shared, mission) then
                    ui.toast(self, "Missao ainda nao concluida"); return
                end
                shared.events.taskClaimed[i] = true
                Events.applyReward(shared, mission.reward)
                audio.playSound("sounds/sfx_coin.mp3")
                ui.toast(self, "Recompensa: " .. mission.reward.label)
                refreshMission(i, labels)
            end)
    end

    ui.label(self, "Conclua os objetivos e libere o premio final.", rightX + 18, topY - 60, 12,
        cc.c3b(70, 62, 45), "left")
    for lineIndex, line in ipairs(Quests.LINES) do
        local blockH = 154
        local y = topY - 98 - (lineIndex - 1) * (blockH + 22)
        local block = cc.LayerColor:create(lineIndex % 2 == 0 and CARD_ALT or CARD, rightW - 34, blockH)
        block:setPosition(rightX + 17, y - blockH + 12)
        self:addChild(block)

        local complete = Quests.isComplete(shared, line)
        local claimed = Quests.isClaimed(shared, line)
        local blockRail = cc.LayerColor:create(complete and cc.c4b(51, 183, 104, 255)
            or cc.c4b(52, 126, 214, 255), 5, blockH)
        blockRail:setPosition(rightX + 17, y - blockH + 12)
        self:addChild(blockRail, 2)
        ui.label(self, line.name, rightX + 34, y - 10, 15, INK, "left")
        statePill(self, rightX + rightW - 34, y - 10,
            claimed and "Resgatada" or (complete and "Completa" or "Em progresso"),
            claimed and "claimed" or (complete and "ready" or "progress"))

        for stepIndex, step in ipairs(line.steps) do
            local prog = math.min(shared.events.taskProgress[step.key] or 0, step.goal)
            local done = prog >= step.goal
            local sy = y - 40 - (stepIndex - 1) * 30
            ui.label(self, (done and "OK  " or "-   ") .. step.text,
                rightX + 36, sy, 11, done and GREEN or INK, "left")
            ui.label(self, prog .. "/" .. step.goal, rightX + rightW - 66, sy, 11, MUTED, "right")
            progressBar(self, rightX + 36, sy - 13, rightW - 178, prog / step.goal, done)
        end

        local rewardY = y - blockH + 38
        ui.label(self, "PREMIO FINAL  " .. line.finalReward.label,
            rightX + 36, rewardY, 12, cc.c3b(153, 94, 5), "left")
        claimButton(self, rightX + rightW - 58, rewardY, claimed and "OK" or "Claim",
            complete and not claimed, function()
                local ok, reward = Quests.claim(shared, line)
                if not ok then
                    ui.toast(self, Quests.isClaimed(shared, line)
                        and "Ja resgatada" or "Complete todos os passos primeiro")
                    return
                end
                Events.applyReward(shared, reward)
                audio.playSound("sounds/sfx_coin.mp3")
                ui.toast(self, "Questline concluida: " .. reward.label)
                self:getApp():enterScene("QuestsScene")
            end)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return QuestsScene
