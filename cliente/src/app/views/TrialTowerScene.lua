
local TrialTowerScene = class("TrialTowerScene", cc.load("mvc").ViewBase)

-- Torre de Desafio (espec §7): andares sequenciais cada vez mais fortes. Vença o
-- andar (poder da equipe vs poder do andar) pra subir e ganhar recompensa. Andar
-- atual/melhor persistem. A cada 10 andares há um CHEFE (mais forte) e um MARCO
-- de recompensa. Lógica em app/logic/TrialTower.lua.

local ui = require("app.ui")

function TrialTowerScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic("sounds/bgm_battle.mp3", true)
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local TrialTower = require("app.logic.TrialTower")
    local CharacterData = require("app.logic.CharacterData")
    TrialTower.ensure(shared)

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_hall_of_fame.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Torre de Desafio")

    local panelX, panelY, panelW, panelH = display.left + 88, display.bottom + 116, 438, 404
    ui.creamPanel(self, panelX, panelY, panelW, panelH, 1)
    ui.label(self, "ANDAR", panelX + 42, panelY + panelH - 42, 16, cc.c3b(96, 66, 12), "left"):setLocalZOrder(3)
    local floorLbl = ui.titleLabel(self, "", panelX + 112, panelY + panelH - 112, 72, cc.c3b(45, 35, 20))
    floorLbl:setLocalZOrder(3)
    local statLbl = ui.label(self, "", panelX + 42, panelY + 224, 18, cc.c3b(45, 35, 20), "left")
    local powLbl = ui.label(self, "", panelX + 42, panelY + 184, 14, cc.c3b(70, 62, 45), "left")
    local bestLbl = ui.label(self, "", panelX + 42, panelY + 152, 13, cc.c3b(96, 66, 12), "left")
    local msLbl = ui.label(self, "", panelX + 42, panelY + 120, 13, cc.c3b(50, 76, 112), "left")
    for _, node in ipairs({ statLbl, powLbl, bestLbl, msLbl }) do node:setLocalZOrder(3) end

    local guardianCharacter = CharacterData.getById(30) or CharacterData.sampleRoster[1]
    local guardian, guardianScale = ui.plantFigure(self,
        guardianCharacter.fullbody or guardianCharacter.portrait,
        display.right - 205, display.bottom + 112, H * 0.58,
        { maxWidth = W * 0.34, maxWidthMode = "clip", clipAspectMin = 0.85 })
    ui.breathe(guardian, guardianScale, 0.15)
    ui.label(self, "GUARDIÃO DO ANDAR", display.right - 205, display.top - 118, 17,
        cc.c3b(255, 205, 120))

    local function refresh()
        local floor = shared.trialTower.floor
        local fp = TrialTower.floorPower(floor)
        local boss = TrialTower.isBossFloor(floor)
        floorLbl:setString(tostring(floor))
        statLbl:setString(boss and "Andar de CHEFE" or "Desafio comum")
        powLbl:setString("Poder exigido: " .. ui.formatAmount(fp) .. "  ·  Seu poder: "
            .. ui.formatAmount(Progression.teamPower(shared, shared.formation.selectedIds)))
        bestLbl:setString("Melhor andar alcançado: " .. (shared.trialTower.best or floor))
        local ni, ms = TrialTower.nextMilestone(shared)
        if ni then
            msLbl:setString("Próximo marco: andar " .. ms.floor .. "  ·  " .. ms.reward.label)
        else
            msLbl:setString("Todos os marcos da torre batidos!")
        end
    end
    refresh()

    local function challenge()
        local pp = Progression.teamPower(shared, shared.formation.selectedIds)
        local res = TrialTower.challenge(shared, pp)
        if res.won then
            local extra = res.diamondBonus > 0 and ("  +" .. res.diamondBonus .. " diamantes") or ""
            audio.playSound("sounds/sfx_victory.mp3")
            guardian:runAction(cc.Sequence:create(
                cc.MoveBy:create(0.05, cc.p(12, 0)), cc.MoveBy:create(0.05, cc.p(-12, 0))))
            local msTxt = res.milestone and ("  ·  MARCO liberado!") or ""
            ui.toast(self, "Andar " .. res.floor .. (res.isBoss and " (CHEFE)" or "") ..
                " limpo! +" .. res.coin .. " moedas" .. extra .. msTxt)
        else
            audio.playSound("sounds/sfx_defeat.mp3")
            ui.toast(self, "Fraco demais pro andar " .. res.floor .. " (precisa de " .. res.needed ..
                " de poder). Upe a equipe!")
        end
        refresh()
    end

    local btn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function() ui.playClick(); challenge() end)
    ui.fitNode(btn, 260, 50)
    local buttonX, buttonY = panelX + panelW / 2, panelY + 54
    cc.Menu:create(btn):move(buttonX, buttonY):addTo(self, 5)
    ui.label(self, "DESAFIAR ANDAR", buttonX, buttonY, 15):setLocalZOrder(6)

    ui.backButton(self, function() self:getApp():enterScene("ModesScene") end)
end

return TrialTowerScene
