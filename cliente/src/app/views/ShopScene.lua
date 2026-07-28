
local ShopScene = class("ShopScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")
local Layout = require("app.layout")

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

-- ícone de item à prova de asset faltando/corrompido (mesmo motivo da mochila)
local function safeItemIcon(parent, file, x, y, targetW, targetH)
    local s = ui.safeSprite(file, "roster_silhouette.png")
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
    ui.topBar(self, 90, "SHOP")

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
    local spacingX, spacingY = 154, 132
    local startX = cx - spacingX * (cols - 1) / 2
    local startY = display.top - 225
    local pageContainer = cc.Node:create()
    self:addChild(pageContainer)
    local pageLabel = label(self, "", cx, display.top - 132, 14, cc.c3b(225, 229, 238))

    local function renderPage(page)
        currentPage = page
        pageContainer:removeAllChildren()
        pageLabel:setString("Página " .. currentPage .. "/" .. totalPages)

        local firstIdx = (page - 1) * PAGE_SIZE + 1
        local lastIdx = math.min(page * PAGE_SIZE, #stock)
        for i = firstIdx, lastIdx do
            local it = stock[i]
            local posInPage = i - firstIdx
            local col = posInPage % cols
            local row = math.floor(posInPage / cols)
            local x = startX + col * spacingX
            local y = startY - row * spacingY
            local cardW, cardH = 142, 118
            rect(pageContainer, x - cardW / 2, y - cardH / 2, cardW, cardH,
                cc.c4b(255, 255, 255, 246), 1)
            outline(pageContainer, x - cardW / 2, y - cardH / 2, cardW, cardH,
                cc.c4f(0, 0, 0, 1), 2)
            local card = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                :onClicked(function()
                    playClick()
                    local balance = shared.playerCurrency[it.currency]
                    if balance < it.price then
                        toast(self, it.currency == "diamond" and "Diamantes insuficientes" or "Moeda insuficiente")
                        return
                    end
                    shared.playerCurrency[it.currency] = balance - it.price
                    shared.inventory[it.key] = (shared.inventory[it.key] or 0) + 1
                    if it.currency == "coin" then
                        coinLabel:setString(ui.formatAmount(shared.playerCurrency.coin))
                    else
                        diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
                    end
                    -- som real de compra (effect_9988) além do "cha-ching" de
                    -- moeda que já existia
                    audio.playSound("sounds/sfx_coin.mp3")
                    audio.playSound("sounds/sfx_purchase.mp3")
                    shared.save()
                    toast(self, "Comprou " .. it.name .. "! (" .. shared.inventory[it.key] .. " no inventário)")
                end)
            card:setOpacity(0)
            card:setScaleX(cardW / 130)
            card:setScaleY(cardH / 110)
            cc.Menu:create(card):move(x, y):addTo(pageContainer, 5)
            safeItemIcon(pageContainer, it.img, x, y + 18, 68, 56)
            label(pageContainer, it.name, x, y - 25, 12, ui.HIFI_BLACK):setLocalZOrder(4)
            icon(pageContainer, it.currency == "diamond" and "op_diamond.png" or "op_coin.png",
                x - 30, y - 47, 0.22):setLocalZOrder(4)
            local price = label(pageContainer, ui.formatAmount(it.price), x - 14, y - 47, 12, ui.HIFI_BLACK)
            price:setAnchorPoint(0, 0.5)
        end
    end

    local prevPageBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            renderPage(currentPage > 1 and currentPage - 1 or totalPages)
        end)
    prevPageBtn:setScale(0.4)
    prevPageBtn:setRotation(0)
    cc.Menu:create(prevPageBtn):move(cx - 130, display.top - 132):addTo(self)

    local nextPageBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            renderPage(currentPage < totalPages and currentPage + 1 or 1)
        end)
    nextPageBtn:setScale(0.4)
    nextPageBtn:setRotation(180)
    cc.Menu:create(nextPageBtn):move(cx + 130, display.top - 132):addTo(self)

    renderPage(1)

    ----------------------------------------------------------------
    -- refresh de loja (custo real 20/30/50/50/80/80/100) + misteriosa + mineração
    ----------------------------------------------------------------
    ui.creamPanel(self, cx - 220, display.bottom + 34, 440, 64, 1)
    local refreshLabel = label(self, "", cx - 130, display.bottom + 66, 11, cc.c3b(245, 245, 248))
    refreshLabel:setLocalZOrder(4)
    local function refreshRefreshLabel()
        local cost = ShopStock.refreshCost(shared.shopStock.count)
        refreshLabel:setString(cost and ("Atualizar " .. cost .. "d") or "Esgotado hoje")
    end
    refreshRefreshLabel()
    local refreshBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            playClick()
            local ok, cost, reason = ShopStock.doRefresh(shared, ITEMS)
            if not ok then
                toast(self, reason == "limit" and "Limite diário de atualizações atingido"
                    or ("Precisa de " .. cost .. " diamantes"))
                return
            end
            diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
            rebuildStock(); renderPage(1); refreshRefreshLabel()
            audio.playSound("sounds/sfx_coin.mp3")
            toast(self, "Loja atualizada!")
        end)
    refreshBtn:setScaleX(0.20)
    refreshBtn:setScaleY(0.22)
    cc.Menu:create(refreshBtn):move(cx - 130, display.bottom + 66):addTo(self, 3)

    local mysteryBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function()
            playClick()
            local COST = 100
            if shared.playerCurrency.diamond < COST then toast(self, "Precisa de 100 diamantes"); return end
            shared.playerCurrency.diamond = shared.playerCurrency.diamond - COST
            local it = ITEMS[math.random(#ITEMS)]
            shared.inventory[it.key] = (shared.inventory[it.key] or 0) + 1
            diamondLabel:setString(ui.formatAmount(shared.playerCurrency.diamond))
            shared.save()
            audio.playSound("sounds/sfx_purchase.mp3")
            toast(self, "Misteriosa: " .. it.name .. "!")
        end)
    mysteryBtn:setScaleX(0.20)
    mysteryBtn:setScaleY(0.22)
    cc.Menu:create(mysteryBtn):move(cx, display.bottom + 66):addTo(self, 3)
    label(self, "Misteriosa 100d", cx, display.bottom + 66, 11):setLocalZOrder(4)

    local miningBtn = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MiningScene") end)
    miningBtn:setScaleX(0.20)
    miningBtn:setScaleY(0.22)
    cc.Menu:create(miningBtn):move(cx + 130, display.bottom + 66):addTo(self, 3)
    label(self, "Mineração", cx + 130, display.bottom + 66, 11):setLocalZOrder(4)

    ----------------------------------------------------------------
    -- voltar pro hub
    ----------------------------------------------------------------
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return ShopScene
