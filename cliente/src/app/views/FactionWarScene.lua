
local FactionWarScene = class("FactionWarScene", cc.load("mvc").ViewBase)

-- Guerra de facção / 国战 (FactionWar.lua): ataque o guardião (id 1793), cada
-- ataque gasta 500 de suprimento e dá honra por faixa de kills (1 kill=300 ...
-- 501+=50/kill). Compre suprimento (100 diamantes = +1000).

local ui = require("app.ui")

function FactionWarScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic("sounds/bgm_battle.mp3", true)
    local shared = require("app.shared_state")
    local FW = require("app.logic.FactionWar")
    local CharacterData = require("app.logic.CharacterData")

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_conquest.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Guerra de Facção")
    local panelX, panelY, panelW, panelH = display.left + 74, display.bottom + 126, 456, 380
    ui.creamPanel(self, panelX, panelY, panelW, panelH, 1)
    ui.label(self, "GUERRA DE SUPRIMENTO", panelX + 34, panelY + panelH - 42, 17,
        cc.c3b(96, 66, 12), "left"):setLocalZOrder(3)
    ui.label(self, "Cada ataque consome " .. FW.RESPAWN_COST .. " de suprimento.",
        panelX + 34, panelY + panelH - 74, 14, cc.c3b(70, 62, 45), "left"):setLocalZOrder(3)

    local guardianCharacter = CharacterData.getById(30) or CharacterData.sampleRoster[1]
    local guardian, guardianScale = ui.plantFigure(self,
        guardianCharacter.fullbody or guardianCharacter.portrait,
        display.right - 210, display.bottom + 112, H * 0.58,
        { maxWidth = W * 0.34, maxWidthMode = "clip", clipAspectMin = 0.85 })
    ui.breathe(guardian, guardianScale, 0.3)
    ui.label(self, "GUARDIÃO #" .. FW.GUARDIAN_ID, display.right - 210, display.top - 118, 18,
        cc.c3b(255, 188, 140))

    local supplyLabel = ui.label(self, "", panelX + 34, panelY + 240, 18, cc.c3b(45, 35, 20), "left")
    local honorLabel = ui.label(self, "", panelX + 34, panelY + 202, 16, cc.c3b(96, 66, 12), "left")
    local killsLabel = ui.label(self, "", panelX + 34, panelY + 168, 16, cc.c3b(122, 52, 48), "left")
    for _, node in ipairs({ supplyLabel, honorLabel, killsLabel }) do node:setLocalZOrder(3) end
    local function refresh()
        local s = shared.factionWar
        supplyLabel:setString("Suprimento: " .. ui.formatAmount(s.supply or 0))
        honorLabel:setString("Honra: " .. ui.formatAmount(s.honor or 0))
        killsLabel:setString("Abates: " .. ui.formatAmount(s.kills or 0))
    end
    refresh()

    local function shakeGuardian()
        guardian:runAction(cc.Sequence:create(
            cc.MoveBy:create(0.05, cc.p(8, 0)), cc.MoveBy:create(0.05, cc.p(-16, 0)), cc.MoveBy:create(0.05, cc.p(8, 0))))
    end

    -- atacar
    local atkBtn = cc.MenuItemImage:create("hud/ui_button_premium_wide.png", "hud/ui_button_premium_wide.png")
        :onClicked(function()
            ui.playClick()
            local ok, honor = FW.attack(shared.factionWar)
            if not ok then
                ui.toast(self, "Sem suprimento -- compre mais (100 diamantes = +1000)")
                return
            end
            shared.save()
            audio.playSound("sounds/sfx_attack.mp3")
            shakeGuardian()
            ui.toast(self, "Abate! +" .. honor .. " honra")
            refresh()
        end)
    ui.fitNode(atkBtn, 180, 46)
    local attackX, actionY = panelX + 132, panelY + 64
    cc.Menu:create(atkBtn):move(attackX, actionY):addTo(self, 5)
    ui.label(self, "ATACAR", attackX, actionY, 15):setLocalZOrder(6)

    -- comprar suprimento
    local buyBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            ui.playClick()
            local ok, cost = FW.buySupply(shared.factionWar, shared.playerCurrency)
            if not ok then
                ui.toast(self, "Precisa de " .. cost .. " diamantes")
                return
            end
            shared.save()
            audio.playSound("sounds/sfx_coin.mp3")
            ui.toast(self, "+" .. FW.SUPPLY_BUY_AMOUNT .. " suprimento (-" .. cost .. " diamantes)")
            refresh()
        end)
    ui.fitNode(buyBtn, 180, 46)
    local buyX = panelX + panelW - 132
    cc.Menu:create(buyBtn):move(buyX, actionY):addTo(self, 5)
    ui.label(self, "+1000  ·  100d", buyX, actionY, 13):setLocalZOrder(6)

    ui.backButton(self, function() self:getApp():enterScene("GuildScene") end)
end

return FactionWarScene
