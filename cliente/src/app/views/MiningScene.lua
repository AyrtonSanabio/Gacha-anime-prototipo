local StateService = require("app.services.StateService")

local MiningScene = class("MiningScene", cc.load("mvc").ViewBase)

-- Mineração (números reais, seção 8): 10 escavações GRÁTIS/dia; depois pagas,
-- custo dobrando 2,4,6,...,20 diamantes (teto 20). Cada escavação dá moedas e,
-- às vezes, uma pedra ou comida. Reseta por data real.

local ui = require("app.ui")

function MiningScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("adventure"), true)
    local shared = require("app.shared_state")

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_forge.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "Mineração")

    local panelX, panelY, panelW, panelH = cx - 320, display.bottom + 92, 640, 430
    ui.mangaPanel(self, panelX, panelY, panelW, panelH,
        { z = 1, title = "Expedição de mineração", titleSize = 12 })
    ui.label(self, "VEIO DE MINÉRIO", cx, panelY + panelH - 66, 21, cc.c3b(96, 66, 12)):setLocalZOrder(3)
    ui.label(self, "Escave para obter moedas e uma chance de materiais.", cx,
        panelY + panelH - 94, 14, cc.c3b(70, 62, 45)):setLocalZOrder(3)

    -- reset diário
    local today = os.date("%Y-%m-%d")
    if shared.mining.date ~= today then
        shared.mining.date = today
        shared.mining.freeUsed = 0
        shared.mining.paidUsed = 0
        StateService.commit(shared)
    end

    local function paidCost()
        return math.min(20, (shared.mining.paidUsed + 1) * 2)
    end

    local rewardIcons = {
        { file = "op_coin.png", label = "Moedas" },
        { file = "stone_blue3.png", label = "Pedras" },
        { file = "food_01.png", label = "Comida" },
    }
    for index, reward in ipairs(rewardIcons) do
        local x = cx - 110 + (index - 1) * 110
        ui.mangaPanel(self, x - 42, panelY + 236, 84, 86,
            { z = 2, shadowAlpha = 62 })
        local icon = ui.safeSprite(reward.file)
        local size = icon:getContentSize()
        icon:setScale(math.min(68 / size.width, 68 / size.height))
        icon:setPosition(x, panelY + 282)
        self:addChild(icon, 4)
        ui.label(self, reward.label, x, panelY + 246, 12, cc.c3b(45, 35, 20)):setLocalZOrder(4)
    end

    local chest = ui.safeSprite("chest_bronze.png")
    chest:setPosition(cx, panelY + 158)
    chest:setScale(1.32)
    self:addChild(chest, 3)

    ui.sectionBand(self, panelX + 34, panelY + 92, panelW - 68, "Tentativas de hoje")
    local info = ui.label(self, "", cx, panelY + 68, 14, cc.c3b(50, 76, 112))
    info:setLocalZOrder(4)
    local function refreshInfo()
        local free = math.max(0, 10 - shared.mining.freeUsed)
        info:setString("Grátis hoje: " .. free .. "/10    ·    escavação paga: " .. paidCost() .. " diamantes")
    end
    refreshInfo()

    local function dig(confirmedPaid)
        if shared.mining.freeUsed >= 10 then
            local cost = paidCost()
            if shared.playerCurrency.diamond < cost then
                ui.toast(self, "Diamantes insuficientes pra escavação paga")
                return
            end
            if confirmedPaid ~= true then
                ui.confirm(self, "Gastar " .. cost .. " diamantes nesta escavação?",
                    function() dig(true) end)
                return
            end
            StateService.spendCurrency(shared, "diamond", cost)
            shared.mining.paidUsed = shared.mining.paidUsed + 1
        else
            shared.mining.freeUsed = shared.mining.freeUsed + 1
        end
        local coin = math.random(1500, 9000)
        StateService.addCurrency(shared, "coin", coin)
        local extra = ""
        local r = math.random()
        if r < 0.30 then
            local colors = { "green", "blue", "purple", "yellow", "red" }
            local col = colors[math.random(#colors)]
            local key = "stone_" .. col .. tostring(math.random(1, 3))
            shared.inventory[key] = (shared.inventory[key] or 0) + 1
            extra = "  + pedra " .. col
        elseif r < 0.55 then
            -- comida tem TETO (Economy.RESOURCE_CAPS) -- antes acumulava sem fim
            local got = require("app.logic.Economy").grantResource(shared.playerCurrency, "food", 10)
            extra = got > 0 and "  + comida" or "  (despensa cheia)"
        end
        StateService.commit(shared)
        audio.playSound("sounds/sfx_coin.mp3")
        chest:stopAllActions()
        chest:setScale(1.05)
        chest:runAction(cc.Sequence:create(
            cc.ScaleTo:create(0.10, 1.25), cc.ScaleTo:create(0.12, 1.05)))
        -- pequeno "baque" na tela
        self:runAction(cc.Sequence:create(cc.MoveBy:create(0.04, cc.p(0, -4)), cc.MoveBy:create(0.04, cc.p(0, 4))))
        ui.toast(self, "Escavou! +" .. coin .. " moedas" .. extra)
        refreshInfo()
    end

    local digY = panelY + 45
    ui.actionButton(self, "Escavar", cx, digY, 260, 52, dig, { size = 17 })

    ui.backButton(self, function() self:getApp():enterScene("ShopScene") end)
end

return MiningScene
