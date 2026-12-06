local ShopConfig=require("app.logic.ShopConfig")
local EconomyActions=require("app.services.PlayerEconomyService").new()
local ActionErrors=require("app.ui.ActionErrors")

local ShopScene = class("ShopScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")
local Layout = require("app.layout")
local ShopOfferArt = require("app.shop_offer_art")
local ItemCardFrame = require("app.ui.ItemCardFrame")

-- Referência estrutural: cocostudio/shop/shop.csb (grid de banners/itens com
-- botões de compra e preço com ícone de moeda ao lado) - ver decrypted/assets/res/
-- cocostudio/shop/. Fundo real (shop_bg.png, nebulosa genérica sem marca de
-- franquia). Itens são genéricos (poção/pergaminho/gema/arma) gerados como
-- placeholder, já que não há ícones de item isolados extraídos no dump.

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size, color)
end

local function icon(parent, file, x, y, scale)
    local s = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then s:setScale(scale) end
    return s
end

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

local SHOP_RARITY = {
    Branco = cc.c3b(188, 196, 210),
    Verde = cc.c3b(76, 198, 126),
    Azul = cc.c3b(76, 156, 245),
    Roxo = cc.c3b(188, 92, 238),
}

local function rarityColor(item)
    return SHOP_RARITY[item.rarity] or SHOP_RARITY.Branco
end

-- ícone de item à prova de asset faltando/corrompido (mesmo motivo da mochila)
local function safeItemIcon(parent, file, x, y, targetW, targetH)
    local s = ui.safeSprite(file, "roster_silhouette.png")
    local tint = ShopOfferArt.iconTint(file)
    if tint then s:setColor(cc.c3b(tint[1], tint[2], tint[3])) end
    s:setPosition(x, y)
    Layout.fitSprite(s, targetW or 48, targetH or 46)
    s:addTo(parent, 3)
    return s
end

-- som real de clique extraído do jogo-fonte (referencia_visual/sons/button/button_02.mp3)
local function playClick()
    audio.playSound("sounds/btn_click.mp3")
end

local function toast(parent, text)
    ui.toast(parent, text)
end

function ShopScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("market"), true)
    local ITEMS = require("app.items")
    local EquipmentInstances = require("app.logic.EquipmentInstances")
    local shared = require("app.shared_state")
    local ShopStock = require("app.logic.ShopStock")
    ShopStock.ensureDay(shared, ITEMS)
    local byKey = {}
    for _, it in ipairs(ITEMS) do byKey[it.key] = it end
    local stock = {}
    local function rebuildStock()
        stock = {}
        for _, k in ipairs(shared.shopStock.items) do
            if byKey[k] then stock[#stock + 1] = byKey[k] end
        end
    end
    rebuildStock()
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, "bg_ia_shop.png")
    ui.dim(self, 92)
    ui.topBar(self, 90, "MERCADO")

    local contentX = display.left + W * 0.16
    local contentW = W * 0.78
    local contentTop = display.top - 94
    local contentBottom = display.bottom + 104
    rect(self, contentX - 7, contentBottom - 7, contentW + 14,
        contentTop - contentBottom + 14, cc.c4b(0, 0, 0, 205), 1)
    rect(self, contentX, contentBottom, contentW,
        contentTop - contentBottom, cc.c4b(238, 233, 220, 246), 2)
    outline(self, contentX, contentBottom, contentW,
        contentTop - contentBottom, cc.c4f(0.04, 0.04, 0.04, 1), 3)
    rect(self, contentX, contentTop - 48, contentW, 48, cc.c4b(18, 19, 22, 255), 4)
    rect(self, contentX, contentTop - 48, 7, 48, cc.c4b(245, 194, 20, 255), 5)
    local stockTitle = label(self, "ESTOQUE DIARIO", contentX + 22,
        contentTop - 25, 18, ui.HIFI_WHITE)
    stockTitle:setAnchorPoint(0, 0.5)
    local stockHint = label(self, "TOQUE EM UM ITEM PARA COMPRAR", contentX + contentW - 18,
        contentTop - 25, 10, cc.c3b(190, 190, 190))
    stockHint:setAnchorPoint(1, 0.5)

    -- moeda do jogador (mesmo ícone real usado no HUD, saldo real de shared_state)
    icon(self, "op_coin.png", display.right - 230, display.top - 28, 0.34)
    local coinLabel = label(self, ui.formatAmount(shared.playerCurrency.coin), display.right - 208, display.top - 28, 15)
    coinLabel:setAnchorPoint(0, 0.5)
    icon(self, "op_diamond.png", display.right - 112, display.top - 28, 0.34)
    local diamondLabel = label(self, ui.formatAmount(shared.playerCurrency.diamond), display.right - 90, display.top - 28, 15)
    diamondLabel:setAnchorPoint(0, 0.5)

    -- itens em grade 7x3 por página (catálogo cresceu bastante -- pagina em
    -- vez de estourar a tela, mesmo padrão do Roster/Inventário), com compra
    -- real (desconta moeda/diamante de shared_state e soma no inventário --
    -- ver InventoryScene, botão Bag do HUD)
    local cols, rows = 5, 2
    local PAGE_SIZE = cols * rows
    local totalPages = math.max(1, math.ceil(#stock / PAGE_SIZE))
    local currentPage = 1
    local spacingX, spacingY = contentW * 0.185, H * 0.205
    local startX = contentX + contentW * 0.13
    local startY = contentTop - H * 0.19
    local pageContainer = cc.Node:create()
    -- O painel principal ocupa z=2..5. A grade no z padrao (0) ficava atras
    -- dele e parecia uma tela branca vazia, apesar de o estoque existir.
    self:addChild(pageContainer, 6)
    local pageLabel = label(self, "", contentX + contentW / 2,
        contentTop - 70, 13, cc.c3b(52, 48, 42))
    pageLabel:setLocalZOrder(7)

    local function renderPage(page)
        currentPage = page
        pageContainer:removeAllChildren()
        pageLabel:setString("Página " .. currentPage .. "/" .. totalPages)

        local firstIdx = (page - 1) * PAGE_SIZE + 1
        local lastIdx = math.min(page * PAGE_SIZE, #stock)
        if firstIdx > lastIdx then
            label(pageContainer, "ESTOQUE ESGOTADO", contentX + contentW / 2,
                contentBottom + (contentTop - contentBottom) * 0.48, 18,
                cc.c3b(96, 92, 88)):setLocalZOrder(8)
        end
        for i = firstIdx, lastIdx do
            local it = stock[i]
            local posInPage = i - firstIdx
            local col = posInPage % cols
            local row = math.floor(posInPage / cols)
            local x = startX + col * spacingX
            local y = startY - row * spacingY
            local cardW, cardH = math.min(142, spacingX - 10), math.min(122, spacingY - 8)
            local rarity = rarityColor(it)
            local cardBase = cc.c4b(
                math.floor(246 + rarity.r * 0.035),
                math.floor(243 + rarity.g * 0.035),
                math.floor(235 + rarity.b * 0.035), 255)
            rect(pageContainer, x - cardW / 2, y - cardH / 2, cardW, cardH,
                cardBase, 1)
            local frame=ItemCardFrame.create(pageContainer,x-cardW/2,y-cardH/2,cardW,cardH,2,true)
            if not frame then
                outline(pageContainer,x-cardW/2,y-cardH/2,cardW,cardH,
                    cc.c4f(rarity.r/255,rarity.g/255,rarity.b/255,1),2)
                rect(pageContainer,x-cardW/2,y+cardH/2-7,cardW,7,
                    cc.c4b(rarity.r,rarity.g,rarity.b,255),3)
                rect(pageContainer,x-cardW/2+5,y-cardH/2+5,cardW-10,25,
                    cc.c4b(24,25,28,244),3)
            end
            local card = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                :onClicked(function()
                    playClick()
                    local ok,reason=EconomyActions:buy(shared,it)
                    if not ok then toast(self,ActionErrors.message(reason));return end
                    if it.currency == "coin" then
                        coinLabel:setString(ui.formatAmount(shared.playerCurrency.coin))
                    else
                        diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
                    end
                    -- som real de compra (effect_9988) além do "cha-ching" de
                    -- moeda que já existia
                    audio.playSound("sounds/sfx_coin.mp3")
                    audio.playSound("sounds/sfx_purchase.mp3")
                    local owned = it.gearSlot and EquipmentInstances.countByKey(shared, it.key)
                        or shared.inventory[it.key]
                    toast(self, "Comprou " .. it.name .. "! (" .. owned .. " no inventário)")
                end)
            card:setOpacity(0)
            card:setScaleX(cardW / 130)
            card:setScaleY(cardH / 110)
            cc.Menu:create(card):move(x, y):addTo(pageContainer, 5)
            safeItemIcon(pageContainer,it.img,x,
                frame and frame.content.y+frame.content.height/2 or y+20,
                72,frame and math.min(60,frame.content.height-12) or 60)
            local itemName=label(pageContainer,it.name,x,frame and frame.name.y or y-21,
                frame and 11 or 12,ui.HIFI_BLACK)
            itemName:setLocalZOrder(4)
            if frame then ItemCardFrame.fitLabel(itemName,frame.name.width) end
            icon(pageContainer,it.currency=="diamond" and "op_diamond.png" or "op_coin.png",
                frame and frame.footer.x+7 or x-30,frame and frame.footer.y or y-47,
                frame and .14 or .22):setLocalZOrder(4)
            local price=label(pageContainer,ui.formatAmount(it.price),
                frame and frame.badge.x or x-14,frame and frame.badge.y or y-47,
                frame and 10 or 12,frame and ui.HIFI_BLACK or ui.HIFI_WHITE)
            price:setLocalZOrder(4)
            if frame then
                ItemCardFrame.fitLabel(price,frame.badge.width)
                local currency=label(pageContainer,it.currency=="diamond" and "DIAM." or "MOEDAS",
                    frame.footer.x+19,frame.footer.y,8,ui.HIFI_WHITE)
                currency:setAnchorPoint(0,.5);currency:setLocalZOrder(4)
            else price:setAnchorPoint(0,.5) end
            local rarityName = label(pageContainer, string.upper(it.rarity or "COMUM"),
                x + cardW / 2 - 7, y + cardH / 2 - (frame and 10 or 15), 8, rarity)
            rarityName:setAnchorPoint(1, 0.5)
            rarityName:setLocalZOrder(4)
        end
    end

    local prevPageBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            renderPage(currentPage > 1 and currentPage - 1 or totalPages)
        end)
    prevPageBtn:setScale(0.4)
    prevPageBtn:setRotation(0)
    cc.Menu:create(prevPageBtn):move(contentX + contentW / 2 - 110,
        contentTop - 70):addTo(self, 6)

    local nextPageBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            renderPage(currentPage < totalPages and currentPage + 1 or 1)
        end)
    nextPageBtn:setScale(0.4)
    nextPageBtn:setRotation(180)
    cc.Menu:create(nextPageBtn):move(contentX + contentW / 2 + 110,
        contentTop - 70):addTo(self, 6)

    renderPage(1)

    ----------------------------------------------------------------
    -- refresh de loja (custo real 20/30/50/50/80/80/100) + misteriosa + mineração
    ----------------------------------------------------------------
    local dockW = math.min(560, W * 0.54)
    local dockY = display.bottom + 66
    rect(self, cx - dockW / 2 - 5, dockY - 31, dockW + 10, 62,
        cc.c4b(0, 0, 0, 215), 6)
    rect(self, cx - dockW / 2, dockY - 26, dockW, 52,
        cc.c4b(238, 233, 220, 255), 7)
    outline(self, cx - dockW / 2, dockY - 26, dockW, 52,
        cc.c4f(0, 0, 0, 1), 8)
    local refreshLabel = label(self, "", cx - dockW * 0.31, dockY, 11, ui.HIFI_BLACK)
    refreshLabel:setLocalZOrder(10)
    local function refreshRefreshLabel()
        local cost = ShopStock.refreshCost(shared.shopStock.count)
        refreshLabel:setString(cost and ("Atualizar " .. cost .. "d") or "Esgotado hoje")
    end
    refreshRefreshLabel()
    local refreshBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            playClick()
            local ok, reason = EconomyActions:refresh(shared, ITEMS)
            if not ok then
                toast(self, ActionErrors.message(reason))
                return
            end
            diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
            rebuildStock(); renderPage(1); refreshRefreshLabel()
            audio.playSound("sounds/sfx_coin.mp3")
            toast(self, "Loja atualizada!")
        end)
    refreshBtn:setScaleX(0.20)
    refreshBtn:setScaleY(0.22)
    cc.Menu:create(refreshBtn):move(cx - dockW * 0.31, dockY):addTo(self, 9)

    local mysteryBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            playClick()
            local ok,it=EconomyActions:mystery(shared,ITEMS)
            if not ok then toast(self,ActionErrors.message(it));return end
            diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
            audio.playSound("sounds/sfx_purchase.mp3")
            toast(self, "Misteriosa: " .. it.name .. "!")
        end)
    mysteryBtn:setScaleX(0.20)
    mysteryBtn:setScaleY(0.22)
    cc.Menu:create(mysteryBtn):move(cx, dockY):addTo(self, 9)
    label(self, "CAIXA MISTERIOSA  " .. ShopConfig.mysteryCost .. "d", cx, dockY, 11, ui.HIFI_BLACK):setLocalZOrder(10)

    local miningBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MiningScene") end)
    miningBtn:setScaleX(0.20)
    miningBtn:setScaleY(0.22)
    cc.Menu:create(miningBtn):move(cx + dockW * 0.31, dockY):addTo(self, 9)
    label(self, "MINERACAO", cx + dockW * 0.31, dockY, 11, ui.HIFI_BLACK):setLocalZOrder(10)

    ----------------------------------------------------------------
    -- voltar pro hub
    ----------------------------------------------------------------
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return ShopScene
