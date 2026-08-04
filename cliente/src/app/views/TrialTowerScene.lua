local StateService = require("app.services.StateService")
local TrialTowerScene = class("TrialTowerScene", cc.load("mvc").ViewBase)

local ui = require("app.ui")

function TrialTowerScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic("sounds/bgm_battle.mp3", true)
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local TrialTower = require("app.logic.TrialTower")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Formation = require("app.logic.Formation")
    TrialTower.ensure(shared)

    local W, H, cx, cy = display.width, display.height, display.cx, display.cy
    ui.background(self, "bg_hall_of_fame.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Torre de Desafio")

    local panelX, panelY, panelW, panelH = display.left + 88,
        display.bottom + 116, 438, 404
    ui.mangaPanel(self, panelX, panelY, panelW, panelH,
        { z = 1, title = "PROGRESSO DA TORRE", titleSize = 11 })
    ui.label(self, "ANDAR", panelX + 42, panelY + panelH - 42, 16,
        cc.c3b(96, 66, 12), "left"):setLocalZOrder(3)
    local floorLbl = ui.titleLabel(self, "", panelX + 112,
        panelY + panelH - 112, 72, cc.c3b(45, 35, 20))
    floorLbl:setLocalZOrder(3)
    local statLbl = ui.label(self, "", panelX + 42, panelY + 224, 18,
        cc.c3b(45, 35, 20), "left")
    local powLbl = ui.label(self, "", panelX + 42, panelY + 184, 14,
        cc.c3b(70, 62, 45), "left")
    local bestLbl = ui.label(self, "", panelX + 42, panelY + 152, 13,
        cc.c3b(96, 66, 12), "left")
    local msLbl = ui.label(self, "", panelX + 42, panelY + 120, 13,
        cc.c3b(50, 76, 112), "left")
    for _, node in ipairs({ statLbl, powLbl, bestLbl, msLbl }) do
        node:setLocalZOrder(3)
    end

    local guardianCharacter = CharacterRegistry.identity(30) or CharacterRegistry.roster()[1]
    local guardian, guardianScale = ui.plantFigure(self,
        guardianCharacter.fullbody or guardianCharacter.portrait,
        display.right - 205, display.bottom + 112, H * 0.58,
        { maxWidth = W * 0.34, maxWidthMode = "clip", clipAspectMin = 0.85 })
    ui.breathe(guardian, guardianScale, 0.15)
    ui.label(self, "GUARDIAO DO ANDAR", display.right - 205,
        display.top - 118, 17, cc.c3b(255, 205, 120))

    local function refresh()
        local floor = shared.trialTower.floor
        floorLbl:setString(tostring(floor))
        statLbl:setString(TrialTower.isBossFloor(floor)
            and "Andar de CHEFE" or "Desafio comum")
        powLbl:setString("Poder inimigo: " .. ui.formatAmount(TrialTower.floorPower(floor))
            .. "  |  Seu poder: " .. ui.formatAmount(
                Progression.teamPower(shared, shared.formation.selectedIds)))
        bestLbl:setString("Melhor andar: " .. (shared.trialTower.best or floor))
        local _, milestone = TrialTower.nextMilestone(shared)
        msLbl:setString(milestone and ("Proximo marco: andar " .. milestone.floor
            .. "  |  " .. milestone.reward.label)
            or "Todos os marcos concluidos")
    end
    refresh()

    local activeBlessings = TrialTower.activeBlessings(shared)
    ui.label(self, "BENCAOS ATIVAS", panelX + 244, panelY + 242, 12,
        cc.c3b(122, 76, 20), "left"):setLocalZOrder(4)
    if #activeBlessings == 0 then
        ui.label(self, "Nenhuma nesta escalada", panelX + 244, panelY + 218, 10,
            cc.c3b(90, 84, 72), "left"):setLocalZOrder(4)
    else
        for i, blessing in ipairs(activeBlessings) do
            local y = panelY + 220 - (i - 1) * 28
            ui.label(self, blessing.name .. " x" .. blessing.stacks,
                panelX + 244, y, 10, cc.c3b(45, 35, 20), "left"):setLocalZOrder(4)
            ui.label(self, blessing.desc, panelX + 244, y - 12, 8,
                cc.c3b(85, 72, 52), "left"):setLocalZOrder(4)
        end
    end

    local function challenge()
        if shared.trialTower.pendingBlessing then
            ui.toast(self, "Escolha primeiro um poder para continuar")
            return
        end
        local ready, reason = Formation.validateForBattle(shared, CharacterRegistry)
        if not ready then ui.toast(self, reason, { w = 520 }); return end
        local floor = shared.trialTower.floor
        shared.pendingBattle = {
            mode = "tower", towerFloor = floor, stageId = "tower_" .. floor,
            returnScene = "TrialTowerScene",
            enemy = {
                targetPower = TrialTower.floorPower(floor),
                boss = TrialTower.isBossFloor(floor),
            },
        }
        StateService.commit(shared)
        self:getApp():enterScene("BattleScene")
    end

    ui.actionButton(self, "BATALHAR NO ANDAR", panelX + panelW / 2,
        panelY + 54, 260, 50, challenge, { size = 14 })

    if shared.trialTower.pendingContinuation then
        local pending = shared.trialTower.pendingContinuation
        local cost = TrialTower.continuationCost(pending.floor)
        local veil = cc.LayerColor:create(cc.c4b(7, 9, 18, 225), W, H)
        veil:setPosition(display.left, display.bottom)
        self:addChild(veil, 50)
        ui.mangaPanel(self, cx - 270, cy - 120, 540, 240,
            { z = 51, title = "ESCALADA INTERROMPIDA", titleSize = 12 })
        ui.label(self, "As bencaos foram zeradas.", cx, cy + 58, 15,
            cc.c3b(55, 42, 30)):setLocalZOrder(53)
        ui.label(self, "Continue no andar " .. pending.floor
            .. " e recupere todas por " .. cost .. " diamantes.",
            cx, cy + 25, 12, cc.c3b(70, 62, 50)):setLocalZOrder(53)
        ui.actionButton(self, "CONTINUAR  " .. cost .. " DIAMANTES",
            cx - 125, cy - 50, 230, 52, function()
                local ok, reason = TrialTower.continueAfterLoss(shared)
                if not ok then ui.toast(self, reason); return end
                self:getApp():enterScene("TrialTowerScene")
            end, { z = 54, size = 12 })
        ui.actionButton(self, "ACEITAR DERROTA", cx + 135, cy - 50, 210, 52, function()
            TrialTower.declineContinuation(shared)
            self:getApp():enterScene("TrialTowerScene")
        end, { z = 54, size = 11, neutral = true })
    end

    if shared.trialTower.pendingBlessing and not shared.trialTower.pendingContinuation then
        local veil = cc.LayerColor:create(cc.c4b(7, 9, 18, 225), W, H)
        veil:setPosition(display.left, display.bottom)
        self:addChild(veil, 40)
        ui.mangaPanel(self, cx - 330, cy - 128, 660, 256,
            { z = 41, title = "ESCOLHA UM PODER DA TORRE", titleSize = 12 })
        ui.label(self, "O bonus permanece durante toda esta escalada.", cx,
            cy + 82, 14, cc.c3b(45, 35, 20)):setLocalZOrder(43)
        local offered, choices = {}, {}
        local seed = shared.trialTower.floor * 7
        for offset = 1, #TrialTower.BLESSINGS * 2 do
            local index = ((seed + offset * 3) % #TrialTower.BLESSINGS) + 1
            local blessing = TrialTower.BLESSINGS[index]
            if not offered[blessing.id] and #choices < 3 then
                offered[blessing.id] = true
                choices[#choices + 1] = blessing
            end
        end
        for i, blessing in ipairs(choices) do
            local x = cx + (i - 2) * 200
            ui.actionButton(self, blessing.name, x, cy + 8, 174, 54, function()
                if TrialTower.chooseBlessing(shared, blessing.id) then
                    self:getApp():enterScene("TrialTowerScene")
                end
            end, { z = 45, size = 13 })
            ui.label(self, blessing.desc, x, cy - 38, 11,
                cc.c3b(55, 48, 42)):setLocalZOrder(46)
            ui.label(self, "Nivel atual " .. (shared.trialTower.blessings[blessing.id] or 0),
                x, cy - 61, 10, cc.c3b(120, 82, 20)):setLocalZOrder(46)
        end
    end

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return TrialTowerScene
