local StateService = require("app.services.StateService")
local BellyMarketScene = class("BellyMarketScene", cc.load("mvc").ViewBase)

-- Belly Market: modal alegre com personagem/tesouros escapando da moldura.

local ui = require("app.ui")
local ActionErrors = require("app.ui.ActionErrors")
local ShopOfferArt = require("app.shop_offer_art")
local MarketShowcaseData = require("app.market_showcase_data")
local ItemCardFrame = require("app.ui.ItemCardFrame")

local function rect(parent, x, y, w, h, color, z)
    local n = cc.LayerColor:create(color, w, h)
    n:setPosition(x, y)
    parent:addChild(n, z or 1)
    return n
end

local function outline(parent, x, y, w, h, color, z)
    local d = cc.DrawNode:create()
    d:drawRect(cc.p(x, y), cc.p(x + w, y + h), color)
    parent:addChild(d, z or 2)
    return d
end

local function findByName(roster, token)
    token = string.lower(token)
    for _, c in ipairs(roster) do
        if string.find(string.lower(c.name or ""), token, 1, true) then return c end
    end
end

function BellyMarketScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("market"), true)

    local shared = require("app.shared_state")
    local BM = require("app.logic.BellyMarket")
    local Music = require("app.music")
    local CharacterData = require("app.logic.CharacterData")
    local HudIdleData = require("app.hud_idle_data")
    local W, H = display.width, display.height
    local showcase = MarketShowcaseData.nextEntry()
    local featured = CharacterData.getById(showcase.characterId)

    ui.background(self, showcase.background)
    ui.dim(self, 150)
    ui.topBar(self, 90, "BELLY MARKET")

    local panelX = display.left + W * 0.08
    local panelY = display.bottom + H * 0.13
    local panelW = W * 0.84
    local panelH = H * 0.72

    local modalFrame = ui.safeSprite("ui_recruit_result_container_x10.png")
    local msz = modalFrame:getContentSize()
    modalFrame:setScaleX(panelW / msz.width)
    modalFrame:setScaleY(panelH / msz.height)
    modalFrame:setPosition(panelX + panelW / 2, panelY + panelH / 2)
    self:addChild(modalFrame, 3)

    local titleX = panelX + panelW * 0.67
    local titleBandW = panelW * 0.56
    rect(self, titleX - titleBandW / 2, panelY + panelH - 100,
        titleBandW, 58, cc.c4b(42, 27, 66, 246), 6)
    rect(self, titleX - titleBandW / 2, panelY + panelH - 46,
        titleBandW, 4, cc.c4b(255, 204, 76, 255), 7)
    ui.label(self, "BELLY MARKET", titleX, panelY + panelH - 62, 25,
        cc.c3b(255, 238, 188), nil, "semibold"):setLocalZOrder(8)
    local renewLabel = ui.label(self, "", titleX, panelY + panelH - 86, 12,
        cc.c3b(212, 190, 255), nil, "semibold")
    renewLabel:setLocalZOrder(8)

    local resourceLabels = {}
    local resources = {
        { key = "coin", icon = "op_coin.png", x = display.right - 316 },
        { key = "energy", icon = "op_energy.png", x = display.right - 204 },
        { key = "diamond", icon = "op_diamond.png", x = display.right - 92 },
    }
    for _, spec in ipairs(resources) do
        rect(self, spec.x - 48, display.top - 74, 102, 30,
            cc.c4b(16, 18, 28, 226), 18)
        local icon = ui.safeSprite(spec.icon)
        icon:setPosition(spec.x - 31, display.top - 59)
        ui.fitNode(icon, 22, 22)
        self:addChild(icon, 20)
        resourceLabels[spec.key] = ui.label(self, "", spec.x - 13,
            display.top - 59, 12, cc.c3b(255, 244, 202), "left", "semibold")
        resourceLabels[spec.key]:setLocalZOrder(20)
    end

    -- Tesouro falso/temporario ate entrar arte definitiva.
    for i = 1, 8 do
        local coin = ui.safeSprite("op_coin.png")
        coin:setPosition(panelX + 70 + i * 20, panelY + 42 + (i % 3) * 8)
        coin:setScale(0.35 + (i % 2) * 0.08)
        coin:setRotation(i * 17)
        self:addChild(coin, 8)
        coin:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.EaseSineInOut:create(cc.MoveBy:create(0.7 + i * 0.03, cc.p(0, 3))),
            cc.EaseSineInOut:create(cc.MoveBy:create(0.7 + i * 0.03, cc.p(0, -3)))
        )))
    end

    -- A entrada diz qual personagem e qual sequencia usar. `hud_main` aproveita
    -- a idle alinhada quadro a quadro; personagens ainda sem folha dedicada
    -- continuam entrando no rodizio com a arte de corpo inteiro.
    local figureX = panelX + panelW * 0.15
    local figureY = panelY + 70
    local figureH = panelH * 0.82
    local maxFigureW = panelW * 0.34
    local figure
    if featured and showcase.sequence == "hud_main" and HudIdleData[featured.id] then
        figure = ui.plantHudIdle(self, HudIdleData[featured.id], figureX, figureY,
            figureH, { maxWidth = maxFigureW })
    end
    if not figure and featured then
        figure = ui.plantFigure(self, featured.fullbody or featured.portrait,
            figureX, figureY, figureH, { maxWidth = maxFigureW })
        if figure then ui.animateMainHudFigure(figure) end
    end
    if featured then
        ui.contrastPanel(self, figureX - panelW * 0.145, panelY + 30,
            panelW * 0.29, 30, { z = 10 })
        ui.label(self, string.upper(featured.name), figureX, panelY + 45, 11,
            cc.c3b(255, 238, 188), nil, "semibold"):setLocalZOrder(11)
    end

    local msgFrame = ui.safeSprite("ui_button_premium_wide.png")
    local msgSz = msgFrame:getContentSize()
    local msgW = panelW * 0.48
    local msgX = panelX + panelW * 0.69
    msgFrame:setScaleX(msgW / msgSz.width)
    msgFrame:setScaleY(62 / msgSz.height)
    msgFrame:setPosition(msgX, panelY + 48)
    self:addChild(msgFrame, 6)
    ui.contrastPanel(self, msgX - msgW / 2, panelY + 17, msgW, 62, { z = 7 })
    local msgLeft = msgX - msgW / 2 + 18
    ui.label(self, "Tesouros frescos acabaram de chegar.", msgLeft, panelY + 55, 13,
        cc.c3b(250, 246, 235), "left"):setLocalZOrder(9)
    ui.label(self, "Pegue antes da proxima troca.", msgLeft, panelY + 34, 12,
        cc.c3b(220, 224, 232), "left"):setLocalZOrder(9)

    local btnLabels, cardIcons = {}, {}
    local function refresh()
        for key, label in pairs(resourceLabels) do
            label:setString(ui.formatAmount(shared.playerCurrency[key] or 0))
        end
        for i = 1, 3 do
            local claimed = BM.isClaimed(shared, i)
            local offer = BM.OFFERS[i]
            if claimed then
                btnLabels[i]:setString("PEGO")
                btnLabels[i]:setColor(cc.c3b(145, 235, 155))
                cardIcons[i]:setOpacity(115)
            else
                btnLabels[i]:setString(offer.price == 0 and "GRATIS" or (offer.price .. " diam."))
                btnLabels[i]:setColor(cc.c3b(250, 246, 235))
                cardIcons[i]:setOpacity(255)
            end
        end
        renewLabel:setString("renova em " .. math.ceil(BM.secondsToRenew() / 60) .. " min")
    end

    local offerAreaX = panelX + panelW * 0.42
    local offerY = panelY + panelH * 0.47
    local cardW, cardH = panelW * 0.16, panelH * 0.43
    local offerColors = {
        cc.c3b(245, 184, 58),
        cc.c3b(74, 164, 244),
        cc.c3b(188, 92, 232),
    }
    for i, offer in ipairs(BM.OFFERS) do
        local x = offerAreaX + (i - 1) * (cardW + 34)
        local accent = offerColors[i]
        local frame=ItemCardFrame.create(self,x,offerY-cardH/2,cardW,cardH,6)
        if frame then
            rect(self,x,offerY-cardH/2,cardW,cardH,cc.c4b(250,250,248,255),5)
        else
            local cardFrame=ui.safeSprite("ui_hero_card_panel.png")
            local csz=cardFrame:getContentSize()
            cardFrame:setScaleX(cardW/csz.width);cardFrame:setScaleY(cardH/csz.height)
            cardFrame:setPosition(x+cardW/2,offerY)
            cardFrame:setColor(cc.c3b(math.floor(214+accent.r*.12),
                math.floor(214+accent.g*.12),math.floor(214+accent.b*.12)))
            self:addChild(cardFrame,6)
        end
        rect(self, x + 8, offerY + cardH / 2 - 48, cardW - 16, 42,
            cc.c4b(accent.r, accent.g, accent.b, 255), 8)
        ui.label(self, "OFERTA " .. string.format("%02d", i), x + cardW / 2,
            offerY + cardH / 2 - (frame and 27 or 17), 9, cc.c3b(38, 28, 48), nil,
            "semibold"):setLocalZOrder(9)
        if frame then
            ui.label(self,"MOEDAS",frame.footer.x,frame.footer.y,9,ui.HIFI_WHITE,
                "left","semibold"):setLocalZOrder(9)
            local amount=ui.label(self,ui.formatAmount(offer.coins),frame.badge.x,
                frame.badge.y,10,ui.HIFI_BLACK,nil,"semibold")
            amount:setLocalZOrder(9);ItemCardFrame.fitLabel(amount,frame.badge.width)
        else
            ui.label(self,ui.formatAmount(offer.coins).." MOEDAS",x+cardW/2,
                offerY+cardH/2-36,13,cc.c3b(38,28,48),nil,"semibold"):setLocalZOrder(9)
        end

        local ic = ui.safeSprite(offer.icon)
        local tint = ShopOfferArt.iconTint(offer.icon)
        if tint then ic:setColor(cc.c3b(tint[1], tint[2], tint[3])) end
        ic:setPosition(x + cardW / 2, offerY - 8)
        local isz = ic:getContentSize()
        ic:setScale(math.min((cardW * 0.72) / isz.width, (cardH * 0.48) / isz.height))
        self:addChild(ic, 9)
        local iconScale = ic:getScale()
        ic:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.EaseSineInOut:create(cc.ScaleTo:create(0.9 + i * 0.08, iconScale * 1.04)),
            cc.EaseSineInOut:create(cc.ScaleTo:create(1.05 + i * 0.08, iconScale))
        )))
        cardIcons[i] = ic

        local btnY = offerY - cardH / 2 - 34
        local btnFrame = ui.safeSprite("ui_button_small.png")
        local bsz = btnFrame:getContentSize()
        btnFrame:setScaleX((cardW - 8) / bsz.width)
        btnFrame:setScaleY(38 / bsz.height)
        btnFrame:setPosition(x + cardW / 2, btnY)
        btnFrame:setColor(accent)
        self:addChild(btnFrame, 8)
        btnLabels[i] = ui.label(self, "", x + cardW / 2, btnY, 14, cc.c3b(250, 246, 235))
        btnLabels[i]:setLocalZOrder(10)

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX((cardW - 8) / 130)
        hit:setScaleY(38 / 110)
        hit:onClicked(function()
            ui.playClick()
            local ok, res = BM.claim(shared, i)
            if not ok then
                ui.toast(self, ActionErrors.message(res))
                return
            end
            StateService.commit(shared)
            audio.playSound("sounds/sfx_purchase.mp3")
            ui.toast(self, "+" .. ui.formatAmount(res) .. " moedas")
            refresh()
        end)
        cc.Menu:create(hit):move(x + cardW / 2, btnY):addTo(self, 12)
    end

    refresh()
    self:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.DelayTime:create(5), cc.CallFunc:create(refresh))))

    local closeBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() ui.playClick(); self:getApp():enterScene("MainScene") end)
    closeBtn:setScale(0.86)
    cc.Menu:create(closeBtn):move(panelX + panelW - 28, panelY + panelH - 30):addTo(self, 20)
end

return BellyMarketScene
