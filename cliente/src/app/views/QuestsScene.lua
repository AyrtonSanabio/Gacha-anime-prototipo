local QuestsScene = class("QuestsScene", cc.load("mvc").ViewBase)

-- Tela visual de missoes: duas areas claras, progresso em barras e recompensas
-- destacadas. A logica continua nos modulos Missions/Quests para nao conflitar
-- com trabalho de gameplay em paralelo.

local ui = require("app.ui")

local GOLD = ui.HIFI_YELLOW
local PANEL = ui.withAlpha(ui.HIFI_BLACK, 220)
local PANEL_2 = ui.withAlpha(ui.HIFI_DARK, 225)

local function panel(parent, x, y, w, h, title)
    -- container no padrão "Adventure": creme + borda preta forte (2px)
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
    local fill = cc.LayerColor:create(done and cc.c4b(96, 255, 140, 255)
        or ui.withAlpha(ui.HIFI_YELLOW, 240),
        math.max(2, w * pct), 8)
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
    if not enabled then btn:setColor(cc.c3b(95, 95, 105)) end
    cc.Menu:create(btn):move(x, y):addTo(parent, 5)
    ui.label(parent, text, x, y, 11, enabled and cc.c3b(255, 250, 220) or cc.c3b(170, 170, 178)):setLocalZOrder(6)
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
    local cx = display.cx

    ui.background(self, "bg_ia_quests.png")
    ui.dim(self, 172)
    ui.topBar(self, 82, "Missões")

    local leftX = display.left + 34
    local topY = display.top - 92
    local leftW = W * 0.44
    local rightX = leftX + leftW + 26
    local rightW = display.right - rightX - 34
    local panelH = H - 148

    panel(self, leftX, display.bottom + 44, leftW, panelH, "Diárias")
    panel(self, rightX, display.bottom + 44, rightW, panelH, "Sequências")

    ui.label(self, "Complete tarefas curtas para manter o ciclo diário.", leftX + 18, topY - 60, 12,
        cc.c3b(70, 62, 45), "left")

    local function refreshMission(i, labels)
        local m = Missions.DAILY[i]
        local prog = math.min(Missions.progress(shared, m.key), m.goal)
        local done = Missions.isDone(shared, m)
        local claimed = Missions.isClaimed(shared, i)
        labels.status:setString(claimed and "Resgatada" or (done and "Pronta" or "Em progresso"))
        labels.status:setColor(claimed and cc.c3b(120, 220, 120) or (done and GOLD or cc.c3b(170, 178, 195)))
        labels.count:setString(prog .. "/" .. m.goal)
    end

    for i, m in ipairs(Missions.DAILY) do
        local y = topY - 94 - (i - 1) * 82
        local row = cc.LayerColor:create(PANEL_2, leftW - 34, 66)
        row:setPosition(leftX + 17, y - 38)
        self:addChild(row)
        ui.label(self, m.text, leftX + 34, y - 8, 13, cc.c3b(230, 232, 240), "left")
        local count = ui.label(self, "", leftX + leftW - 138, y - 8, 12, cc.c3b(200, 220, 255), "right")
        local status = ui.label(self, "", leftX + 34, y - 48, 11, cc.c3b(170, 178, 195), "left")
        local prog = math.min(Missions.progress(shared, m.key), m.goal)
        local done = Missions.isDone(shared, m)
        progressBar(self, leftX + 34, y - 30, leftW - 230, prog / m.goal, done)
        ui.label(self, m.reward.label, leftX + leftW - 108, y - 30, 11, GOLD, "right")
        local labels = { status = status, count = count }
        refreshMission(i, labels)
        claimButton(self, leftX + leftW - 54, y - 31, Missions.isClaimed(shared, i) and "OK" or "Claim",
            done and not Missions.isClaimed(shared, i), function()
                if Missions.isClaimed(shared, i) then ui.toast(self, "Já resgatada"); return end
                if not Missions.isDone(shared, m) then ui.toast(self, "Missão ainda não concluída"); return end
                shared.events.taskClaimed[i] = true
                Events.applyReward(shared, m.reward)
                audio.playSound("sounds/sfx_coin.mp3")
                ui.toast(self, "Recompensa: " .. m.reward.label)
                refreshMission(i, labels)
            end)
    end

    ui.label(self, "Cadeias maiores dão uma recompensa final.", rightX + 18, topY - 60, 12,
        cc.c3b(70, 62, 45), "left")
    for li, line in ipairs(Quests.LINES) do
        local blockH = 154
        local y = topY - 98 - (li - 1) * (blockH + 22)
        local block = cc.LayerColor:create(PANEL_2, rightW - 34, blockH)
        block:setPosition(rightX + 17, y - blockH + 12)
        self:addChild(block)

        local complete = Quests.isComplete(shared, line)
        local claimed = Quests.isClaimed(shared, line)
        ui.label(self, line.name, rightX + 34, y - 10, 15, GOLD, "left")
        ui.label(self, claimed and "Resgatada" or (complete and "Completa" or "Em progresso"),
            rightX + rightW - 44, y - 10, 12,
            claimed and cc.c3b(120, 220, 120) or (complete and GOLD or cc.c3b(170, 178, 195)), "right")

        for si, st in ipairs(line.steps) do
            local prog = math.min(shared.events.taskProgress[st.key] or 0, st.goal)
            local done = prog >= st.goal
            local sy = y - 40 - (si - 1) * 30
            ui.label(self, (done and "OK  " or "•   ") .. st.text, rightX + 36, sy, 11,
                done and cc.c3b(140, 230, 150) or cc.c3b(210, 214, 225), "left")
            ui.label(self, prog .. "/" .. st.goal, rightX + rightW - 66, sy, 11, cc.c3b(190, 205, 230), "right")
            progressBar(self, rightX + 36, sy - 13, rightW - 178, prog / st.goal, done)
        end

        local rewardY = y - blockH + 38
        ui.label(self, "Final: " .. line.finalReward.label, rightX + 36, rewardY, 12, GOLD, "left")
        claimButton(self, rightX + rightW - 58, rewardY, claimed and "OK" or "Claim",
            complete and not claimed, function()
                local ok, reward = Quests.claim(shared, line)
                if not ok then
                    ui.toast(self, Quests.isClaimed(shared, line) and "Já resgatada" or "Complete todos os passos primeiro")
                    return
                end
                Events.applyReward(shared, reward)
                audio.playSound("sounds/sfx_coin.mp3")
                ui.toast(self, "Questline concluída: " .. reward.label)
                self:getApp():enterScene("QuestsScene")
            end)
    end

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return QuestsScene
