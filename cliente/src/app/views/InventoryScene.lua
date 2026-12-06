local ActionErrors = require("app.ui.ActionErrors")

local ViewBase = cc.load("mvc").ViewBase
local InventoryScene = class("InventoryScene", ViewBase)

-- MOCHILA redesenhada na referência "Backpack" (espec §9):
--   - placa de título no TOPO-ESQUERDO + recursos (moeda/energia/diamante)
--     com "+" no topo + X vermelho pra fechar (não mais seta à esquerda)
--   - painel de detalhe em PERGAMINHO à esquerda com nome colorido por
--     raridade, "Possui: N", DESCRIÇÃO/flavor do item e botões Vender/Usar
--     na BASE DO PAINEL
--   - grade central com moldura dupla por raridade + selo de quantidade
--   - seta de ORDENAÇÃO embaixo (cicla raridade -> quantidade -> nome)
--   - filtros em PLACAS DE MADEIRA penduradas em correntes à direita (texto)
-- (paginação por setas mantida no lugar do scroll por segurança -- scroll por
-- arrasto fica pra quando o usuário puder testar ao vivo)

local ui = require("app.ui")
local ResourceStrip = require("app.ui.ResourceStrip")
local ItemCardFrame = require("app.ui.ItemCardFrame")
local okArtBounds, ART_BOUNDS = pcall(require, "app.logic.art_bounds")
if not okArtBounds then ART_BOUNDS = {} end

function InventoryScene:showWithScene(transition, time, more)
    return ViewBase.showWithScene(self, transition or "PAGETURN", time or 0.46, more)
end

-- padrão visual "Adventure" (caixa branca de borda preta) -- agora vem do ui.lua
local INK = ui.INK

local RARITY_ORDER = { Branco = 0, Verde = 1, Azul = 2, Roxo = 3 }
local CATEGORIES = { "Todos", "Comida", "Pedras", "Stamina", "XP", "Artefatos", "Baús" }

local function rect(parent, x, y, w, h, color, z)
    local node = cc.LayerColor:create(color, w, h)
    node:setPosition(x, y)
    parent:addChild(node, z or 1)
    return node
end

local function outline(parent, x, y, w, h, color, z, width)
    local node = cc.DrawNode:create()
    local lineWidth = width or 1
    for inset = 0, lineWidth - 1 do
        node:drawRect(cc.p(x + inset, y + inset),
            cc.p(x + w - inset, y + h - inset), color)
    end
    parent:addChild(node, z or 2)
    return node
end

local function cardSprite(parent, file, x, y, w, h, z)
    local sprite = display.newSprite("hud/" .. file)
    local size = sprite:getContentSize()
    sprite:setAnchorPoint(0, 0)
    sprite:setPosition(x, y)
    sprite:setScaleX(w / size.width)
    sprite:setScaleY(h / size.height)
    parent:addChild(sprite, z or 1)
    return sprite
end

local function scale9Panel(parent, file, x, y, w, h, z)
    local sprite = cc.Scale9Sprite:create("hud/" .. file, cc.rect(100, 16, 184, 32))
    sprite:setAnchorPoint(0, 0)
    sprite:setPosition(x, y)
    sprite:setContentSize(cc.size(w, h))
    parent:addChild(sprite, z or 1)
    return sprite
end

local function mixColor(base, accent, amount)
    local keep = 1 - amount
    return cc.c4b(
        math.floor(base.r * keep + accent.r * amount),
        math.floor(base.g * keep + accent.g * amount),
        math.floor(base.b * keep + accent.b * amount),
        255
    )
end

local function animateItemIcon(icon, baseX, baseY, phase, emphasized, liftLimit)
    local baseScale = icon:getScale()
    local scalePeak = baseScale * (emphasized and 1.04 or 1.025)
    local lift = math.min(emphasized and 3 or 2,liftLimit or 3)
    local delay = ((phase or 0) % 5) * 0.11
    icon:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.DelayTime:create(delay),
        cc.Spawn:create(
            cc.EaseSineInOut:create(cc.ScaleTo:create(0.82, scalePeak)),
            cc.EaseSineInOut:create(cc.MoveTo:create(0.82, cc.p(baseX, baseY + lift)))
        ),
        cc.Spawn:create(
            cc.EaseSineInOut:create(cc.ScaleTo:create(1.0, baseScale)),
            cc.EaseSineInOut:create(cc.MoveTo:create(1.0, cc.p(baseX, baseY)))
        ),
        cc.DelayTime:create(0.35 + delay)
    )))
end

-- flavor/descrição por item (gerada dos campos -- os 174 itens do catálogo
-- não têm texto próprio; isto dá a linha de descrição da referência)
local function flavorFor(it)
    if it.staminaRestore then
        return "Recupera " .. it.staminaRestore .. " de stamina ao usar.",
            "Vou lutar por mais 10.000 anos!"
    elseif it.category == "XP" then
        return "Dá XP pro personagem no detalhe (Nível +).",
            "O sabor do treinamento condensado."
    elseif it.category == "Pedras" then
        return "Sobe um atributo permanente de um personagem.",
            "Lapidada nas minas mais fundas."
    elseif it.category == "Comida" then
        return "Ingrediente da tripulação (recurso de comida).",
            "Cheiro de banquete no convés."
    elseif it.category == "Artefatos" then
        return "Equipável num slot de artefato do personagem.",
            "Relíquia de uma era esquecida."
    elseif it.category == "Baús" then
        return "Abra pra ganhar moedas ou diamantes.",
            "O que será que tem dentro?"
    end
    return "Item da mochila.", ""
end

function InventoryScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local ITEMS = require("app.items")
    local InventoryActions = require("app.logic.InventoryActions")
    local EquipmentInstances = require("app.logic.EquipmentInstances")
    local shared = require("app.shared_state")
    EquipmentInstances.migrate(shared)
    local function itemCount(item)
        if item.gearSlot then return EquipmentInstances.countByKey(shared, item.key) end
        return shared.inventory[item.key] or 0
    end
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, "background_mochila.png")
    ui.dim(self, 84)
    ui.topBar(self, 76, "Mochila")
    ResourceStrip.create(self, shared, {
        keys = { "diamond", "energy", "food" },
        right = display.right - 20,
        y = display.top - 29,
        itemWidth = 106,
    })
    ui.backButton(self, function()
        ui.enterPageScene(self, "MainScene", true)
    end)

    local function safeItemIcon(parent, file, x, y, scale)
        local s = ui.safeSprite(file, "roster_silhouette.png")
        s:setPosition(x, y)
        if type(scale) == "table" then
            local sz = s:getContentSize()
            local bounds = ART_BOUNDS[file]
            local visibleW = bounds and bounds.w or sz.width
            local visibleH = bounds and bounds.h or sz.height
            if bounds then
                -- Centraliza e dimensiona pela arte realmente visivel, ignorando
                -- margens transparentes diferentes em cada PNG de item.
                s:setAnchorPoint(bounds.ax, bounds.ay + bounds.h / (2 * sz.height))
            end
            s:setScale(math.min((scale.w or 64) / visibleW, (scale.h or 64) / visibleH))
        elseif scale then
            s:setScale(scale)
        end
        s:addTo(parent)
        return s
    end

    ----------------------------------------------------------------
    -- estado da tela
    ----------------------------------------------------------------
    local activeCategory = "Todos"
    local sortMode = 1 -- 1 = raridade, 2 = quantidade, 3 = nome
    local SORT_NAMES = { "raridade", "quantidade", "nome" }
    local currentPage = 1
    local selectedKey = nil
    local cardBorderInfo = {}

    local function findItem(key)
        for _, it in ipairs(ITEMS) do
            if it.key == key then return it end
        end
    end

    local function filteredItems()
        local out = {}
        for _, it in ipairs(ITEMS) do
            local count = itemCount(it)
            if count > 0 and (activeCategory == "Todos" or it.category == activeCategory) then
                out[#out + 1] = it
            end
        end
        table.sort(out, function(a, b)
            if sortMode == 1 then
                local ra, rb = RARITY_ORDER[a.rarity] or 0, RARITY_ORDER[b.rarity] or 0
                if ra ~= rb then return ra > rb end
            elseif sortMode == 2 then
                local ca, cb = itemCount(a), itemCount(b)
                if ca ~= cb then return ca > cb end
            end
            return a.name < b.name
        end)
        return out
    end

    ----------------------------------------------------------------
    -- painel de detalhe em PERGAMINHO (esquerda): nome colorido, ícone,
    -- Possui, DESCRIÇÃO + flavor, botões Vender/Usar na base do painel
    ----------------------------------------------------------------
    -- Tres blocos com o mesmo intervalo horizontal entre suas caixas:
    -- detalhe | grade 4x5 | filtros, com respiro uniforme entre blocos.
    local layoutGap = 24
    local panelX = display.left + 38
    local panelW = 252
    local panelTop = display.top - 92
    local panelH = H - 150
    local panelBottom = panelTop - panelH
    cardSprite(self, "ui_crew_detail_manga.png", panelX, panelBottom, panelW, panelH, 1)
    cardSprite(self, "ui_crew_detail_manga_overlay.png", panelX, panelBottom, panelW, panelH, 3)
    outline(self, panelX, panelBottom, panelW, panelH, cc.c4f(0.03, 0.03, 0.03, 1), 4, 2)
    local pcx = panelX + panelW / 2

    local detailContainer = cc.Node:create()
    self:addChild(detailContainer, 2)

    local renderPage -- forward

    local function refreshDetail(it)
        detailContainer:removeAllChildren()
        if not it then
            ui.label(detailContainer, "Nenhum item nesta categoria", pcx, panelTop - 72, 15, ui.HIFI_BLACK)
            ui.label(detailContainer, "A mochila mostra apenas itens que voce possui.",
                pcx, panelTop - 100, 11, ui.HIFI_DARK)
            return
        end
        local rarity = ui.rarityColor(it.rarity)
        ui.label(detailContainer, it.name, pcx, panelTop - 25, 18, rarity)

        local artX, artY, artW, artH = panelX + 18, panelTop - 205, panelW - 36, 154
        rect(detailContainer, artX, artY, artW, artH,
            mixColor(ui.HIFI_WHITE, rarity, 0.10), 1)
        outline(detailContainer, artX, artY, artW, artH,
            cc.c4f(rarity.r / 255, rarity.g / 255, rarity.b / 255, 1), 2, 2)
        local detailIconY = artY + artH / 2 + 5
        local detailIcon = safeItemIcon(detailContainer, it.img, pcx, detailIconY,
            { w = 138, h = 126 })
        detailIcon:setLocalZOrder(2)
        animateItemIcon(detailIcon, pcx, detailIconY, 0, true)
        local count = itemCount(it)
        rect(detailContainer, artX + artW - 58, artY, 58, 24, cc.c4b(20, 20, 20, 235), 3)
        ui.label(detailContainer, "x" .. count, artX + artW - 8, artY + 12, 12,
            ui.HIFI_YELLOW, "right"):setLocalZOrder(4)
        ui.label(detailContainer, it.rarity .. "  /  " .. it.category, pcx, panelTop - 225,
            12, ui.HIFI_BLACK)

        local rarityLine = cc.DrawNode:create()
        rarityLine:drawSegment(cc.p(panelX + 24, panelTop - 244),
            cc.p(panelX + panelW - 24, panelTop - 244), 2,
            cc.c4f(rarity.r / 255, rarity.g / 255, rarity.b / 255, 1))
        detailContainer:addChild(rarityLine, 2)

        local desc = flavorFor(it)
        ui.label(detailContainer, "DESCRICAO", panelX + 22, panelTop - 278, 11,
            ui.HIFI_BLACK, "left")
        local descLabel = ui.label(detailContainer, desc, pcx, panelTop - 310,
            12, ui.HIFI_BLACK)
        descLabel:setDimensions(panelW - 36, 42)
        descLabel:setHorizontalAlignment(cc.TEXT_ALIGNMENT_CENTER)
        descLabel:setVerticalAlignment(cc.VERTICAL_TEXT_ALIGNMENT_CENTER)
        local detailRows = {
            { "QUANTIDADE", "x" .. count },
            { "RARIDADE", string.upper(it.rarity) },
            { "CATEGORIA", string.upper(it.category) },
        }
        if it.gearSlot then
            local Progression = require("app.logic.Progression")
            detailRows[#detailRows + 1] =
                { "SLOT", string.upper(Progression.GEAR_LABEL[it.gearSlot] or it.gearSlot) }
        end
        for i, row in ipairs(detailRows) do
            local rowY = panelBottom + 145 - (i - 1) * 30
            ui.label(detailContainer, row[1], panelX + 20, rowY, 10,
                ui.HIFI_BLACK, "left")
            ui.label(detailContainer, row[2], panelX + panelW - 20, rowY, 10,
                ui.HIFI_BLACK, "right")
        end

        local btnY = panelBottom + 30
        local defs = {
            { cap = it.category == "Baús" and "Abrir" or "Usar", x = pcx + panelW * 0.22, main = true },
            { cap = "Vender", x = pcx - panelW * 0.22, main = false },
        }
        for _, bd in ipairs(defs) do
            local buttonW, buttonH = panelW * 0.40, 34
            local bg = cardSprite(detailContainer, "ui_crew_action_manga.png",
                bd.x - buttonW / 2, btnY - buttonH / 2, buttonW, buttonH, 2)
            if bd.main then bg:setColor(ui.HIFI_YELLOW) end
            outline(detailContainer, bd.x - buttonW / 2, btnY - buttonH / 2,
                buttonW, buttonH, cc.c4f(0.03, 0.03, 0.03, 1), 3, 1)
            ui.label(detailContainer, bd.cap, bd.x, btnY, 13, ui.HIFI_BLACK):setLocalZOrder(4)
            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(buttonW / 130)
            hit:setScaleY(0.33)
            hit:onClicked(function()
                ui.playClick()
                if it.gearSlot then
                    self:getApp():enterScene("EquipmentScene")
                    return
                end
                local c = itemCount(it)
                if c <= 0 then
                    ui.toast(self, bd.main and "Você não tem esse item" or "Nada pra vender")
                    return
                end
                if not bd.main then
                    -- VENDER (metade do preco), com validacao e persistencia atomica.
                    local sold, result = InventoryActions.sell(shared, it)
                    if not sold then
                        ui.toast(self, ActionErrors.message(result))
                        return
                    end
                    audio.playSound("sounds/sfx_coin.mp3")
                    ui.toast(self, "Vendido! +" .. result.amount ..
                        (result.currency == "diamond" and " diamantes" or " moedas"))
                    refreshDetail(it)
                    renderPage(currentPage)
                    return
                end
                -- Materiais de progressão pertencem ao detalhe do personagem.
                -- Nunca desconte aqui: antes estes itens sumiam sem aplicar efeito.
                if it.category == "XP" or it.category == "Pedras" or it.category == "Artefatos" then
                    local targetId = shared.formation.selectedIds[1] or shared.ownedCharacters[1]
                    if not targetId then
                        ui.toast(self, "Recrute um personagem antes de usar este item")
                        return
                    end
                    shared.selectedCharacter = { id = targetId, returnScene = "InventoryScene" }
                    ui.enterPageScene(self, "CharacterDetailScene")
                    return
                end

                -- USAR / ABRIR: só desconta quando existe um efeito implementado.
                if it.category == "Baús" then
                    local used, result = InventoryActions.useDirect(shared, it)
                    if not used then ui.toast(self, ActionErrors.message(result)); return end
                    audio.playSound("sounds/sfx_coin.mp3")
                    local burst = display.newSprite("hud/chest_open_burst.png", pcx, panelTop - 132):addTo(detailContainer)
                    burst:setScale(0.1)
                    burst:setOpacity(0)
                    burst:runAction(cc.Sequence:create(
                        cc.Spawn:create(cc.FadeIn:create(0.15), cc.ScaleTo:create(0.25, 1.4)),
                        cc.DelayTime:create(0.2),
                        cc.FadeOut:create(0.3),
                        cc.CallFunc:create(function() burst:removeFromParent() end)
                    ))
                    ui.toast(self, "Abriu " .. it.name .. "! +" .. result.amount ..
                        (result.currency == "diamond" and " diamantes" or " moedas"))
                    self:runAction(cc.Sequence:create(
                        cc.DelayTime:create(0.7),
                        cc.CallFunc:create(function()
                            refreshDetail(it)
                            renderPage(currentPage)
                        end)
                    ))
                elseif it.staminaRestore then
                    local used, result = InventoryActions.useDirect(shared, it)
                    if not used then ui.toast(self, ActionErrors.message(result)); return end
                    audio.playSound("sounds/sfx_coin.mp3")
                    ui.toast(self, "Usou " .. it.name .. ": +" .. result.amount .. " stamina")
                    refreshDetail(it)
                    renderPage(currentPage)
                else
                    ui.toast(self, "Este item ainda não tem uso direto")
                end
            end)
            cc.Menu:create(hit):move(bd.x, btnY):addTo(detailContainer, 3)
        end
    end

    ----------------------------------------------------------------
    -- Grade central: cards de papel manga, raridade discreta e foco amarelo.
    ----------------------------------------------------------------
    local cols, rows = 4, 5
    local PAGE_SIZE = cols * rows
    local cardW, cardH = 106, 88
    local spacingX, spacingY = 112, 91
    local startY = panelTop - cardH / 2 - 19
    local gridCenterX = display.cx
    local gridLeft = gridCenterX - spacingX * (cols - 1) / 2
    local gridRight = gridLeft + spacingX * (cols - 1)
    local pageContainer = cc.Node:create()
    self:addChild(pageContainer)
    local pageLabelY = display.top - 84
    local pagePanelX = gridCenterX - 186
    scale9Panel(self, "ui_crew_info_manga.png", pagePanelX, pageLabelY - 17, 276, 34, 3)
    scale9Panel(self, "ui_crew_info_manga_overlay.png", pagePanelX, pageLabelY - 17, 276, 34, 4)
    outline(self, pagePanelX, pageLabelY - 17, 276, 34,
        cc.c4f(0.03, 0.03, 0.03, 1), 5, 1)
    local pageLabel = ui.label(self, "", gridCenterX - 48, pageLabelY, 12, ui.HIFI_BLACK)
    pageLabel:setLocalZOrder(6)

    local function configureGlow(glow, isSelected)
        local glowLow = isSelected and 205 or 62
        local glowHigh = isSelected and 255 or 235
        local scaleLow = isSelected and 2.4 or 1.15
        local scaleHigh = isSelected and 3.8 or 3.0
        glow:stopAllActions()
        glow:setColor(isSelected and cc.c3b(255, 236, 145) or cc.c3b(255, 255, 255))
        glow:setOpacity(glowLow)
        glow:setScale(scaleLow)
        glow:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.Spawn:create(
                cc.FadeTo:create(0.4, glowHigh),
                cc.ScaleTo:create(0.4, scaleHigh)
            ),
            cc.DelayTime:create(0.18),
            cc.Spawn:create(
                cc.FadeTo:create(0.62, glowLow),
                cc.ScaleTo:create(0.62, scaleLow)
            ),
            cc.DelayTime:create(0.8)
        )))
    end

    local function drawCardBorder(border,x,y,isSelected,frame)
        if frame then ItemCardFrame.selection(border,frame.bounds,isSelected);return end
        border:clear()
        local color = isSelected and cc.c4f(1, 0.78, 0, 1) or INK
        border:drawRect(cc.p(x-cardW/2,y-cardH/2),cc.p(x+cardW/2,y+cardH/2),color)
        if isSelected then
            for inset=2,3 do
                border:drawRect(cc.p(x-cardW/2+inset,y-cardH/2+inset),
                    cc.p(x+cardW/2-inset,y+cardH/2-inset),color)
            end
        end
    end

    local function refreshCardHighlight()
        for _, info in pairs(cardBorderInfo) do
            local isSelected = info.key == selectedKey
            info.bg:setColor(isSelected and mixColor(ui.HIFI_WHITE, ui.HIFI_YELLOW, 0.24) or ui.HIFI_WHITE)
            configureGlow(info.glow, isSelected)
            info.icon:stopAllActions()
            info.icon:setScale(info.iconScale)
            info.icon:setPosition(info.x,info.iconY)
            animateItemIcon(info.icon,info.x,info.iconY,info.phase,isSelected,info.liftLimit)
            drawCardBorder(info.node,info.x,info.y,isSelected,info.frame)
        end
    end

    renderPage = function(page, direction)
        local list = filteredItems()
        local totalPages = math.max(1, math.ceil(#list / PAGE_SIZE))
        currentPage = math.max(1, math.min(page, totalPages))
        pageContainer:removeAllChildren()
        pageContainer:stopAllActions()
        cardBorderInfo = {}
        if #list == 0 then
            pageContainer:setPosition(0, 0)
            selectedKey = nil
            pageLabel:setString("Sem itens nesta categoria")
            refreshDetail(nil)
            return
        end
        local selectedVisible = false
        for _, it in ipairs(list) do
            if it.key == selectedKey then selectedVisible = true; break end
        end
        if not selectedVisible then
            selectedKey = list[1].key
            refreshDetail(list[1])
        end
        pageLabel:setString("Pagina " .. currentPage .. "/" .. totalPages .. "  |  " .. #list .. " itens")

        local startX = gridLeft
        local firstIdx = (currentPage - 1) * PAGE_SIZE + 1
        local lastIdx = math.min(currentPage * PAGE_SIZE, #list)
        for i = firstIdx, lastIdx do
            local it = list[i]
            local posInPage = i - firstIdx
            local col = posInPage % cols
            local row = math.floor(posInPage / cols)
            local x = startX + col * spacingX
            local y = startY - row * spacingY
            local count = itemCount(it)
            local isSelected = it.key == selectedKey
            local cardColor = isSelected and mixColor(ui.HIFI_WHITE, ui.HIFI_YELLOW, 0.24) or ui.HIFI_WHITE
            local cardBg = cc.LayerColor:create(ui.withAlpha(cardColor, 248), cardW, cardH)
            cardBg:setPosition(x - cardW / 2, y - cardH / 2)
            pageContainer:addChild(cardBg)
            local frame=ItemCardFrame.create(pageContainer,x-cardW/2,y-cardH/2,cardW,cardH,1)
            local itemIconY=frame and (frame.content.y+frame.content.height/2) or y+5

            local iconShadow = ui.safeSprite("shadow_soft.png")
            local shadowSize = iconShadow:getContentSize()
            iconShadow:setScaleX(62 / shadowSize.width)
            iconShadow:setScaleY(14 / shadowSize.height)
            iconShadow:setPosition(x + 2, frame and itemIconY-20 or y-24)
            iconShadow:setOpacity(58)
            pageContainer:addChild(iconShadow)

            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(cardW / 130)
            hit:setScaleY(cardH / 110)
            hit:onClicked(function()
                ui.playClick()
                selectedKey = it.key
                refreshDetail(it)
                refreshCardHighlight()
            end)
            cc.Menu:create(hit):move(x, y):addTo(pageContainer,5)

            local border = cc.DrawNode:create()
            drawCardBorder(border,x,y,isSelected,frame)
            pageContainer:addChild(border,3)
            -- A arte original cabe na janela da moldura, inclusive durante o pulso.
            local itemIcon = safeItemIcon(pageContainer, it.img, x, itemIconY,
                {w=84,h=frame and math.min(72,frame.content.height-4) or 72})
            local iconScale=itemIcon:getScale()
            local liftLimit=frame and 1 or nil
            animateItemIcon(itemIcon,x,itemIconY,posInPage,isSelected,liftLimit)

            -- Reflexo desenhado sobre a arte, como uma estrela incidindo no item.
            local glow = display.newSprite("hud/glow_sparkle.png",
                x + cardW / 2 - 14, frame and frame.content.y+4 or y-cardH/2+9):addTo(pageContainer,2)
            configureGlow(glow, isSelected)

            cardBorderInfo[i] = {
                node = border,
                bg = cardBg,
                glow = glow,
                icon = itemIcon,
                x = x,
                y = y,
                phase = posInPage,
                key = it.key,
                frame=frame,iconY=itemIconY,iconScale=iconScale,liftLimit=liftLimit,
            }

            if not frame then
                local badgeBg=cc.LayerColor:create(cc.c4b(20,20,20,235),32,18)
                badgeBg:setPosition(x+cardW/2-30,y-cardH/2);pageContainer:addChild(badgeBg)
            end
            local countLabel=ui.label(pageContainer,tostring(count),
                frame and frame.badge.x or x+cardW/2-14,
                frame and frame.badge.y or y-cardH/2+9,11,
                count>0 and (frame and ui.HIFI_BLACK or ui.HIFI_YELLOW) or cc.c3b(140,140,145))
            countLabel:setLocalZOrder(4)
            if frame then ItemCardFrame.fitLabel(countLabel,frame.badge.width) end
        end

        -- A grade se comporta como uma pagina de manga, sem trocar o fade
        -- global: paginas seguintes entram pela direita e anteriores pela esquerda.
        if direction and direction ~= 0 then
            local offset = direction > 0 and W * 0.16 or -W * 0.16
            pageContainer:setPosition(offset, 0)
            pageContainer:runAction(cc.EaseSineOut:create(cc.MoveTo:create(0.24, cc.p(0, 0))))
        else
            pageContainer:setPosition(0, 0)
        end
    end

    -- setas de página: ficam no vão externo, nunca sobre uma carta.
    local gridCenterY = startY - spacingY * (rows - 1) / 2
    for _, def in ipairs({
        { dx = -1, x = gridLeft - cardW / 2 - 16 },
        { dx = 1, x = gridRight + cardW / 2 + 16 },
    }) do
        local arrow = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        arrow:setScale(0.20)
        arrow:setRotation(def.dx == 1 and 180 or 0)
        arrow:onClicked(function()
            ui.playClick()
            renderPage(currentPage + def.dx, def.dx)
        end)
        cc.Menu:create(arrow):move(def.x, gridCenterY):addTo(self, 4)
    end

    local sortX, sortW, sortH = gridCenterX + 138, 96, 34
    cardSprite(self, "ui_crew_action_manga.png", sortX - sortW / 2,
        pageLabelY - sortH / 2, sortW, sortH, 4)
    outline(self, sortX - sortW / 2, pageLabelY - sortH / 2, sortW, sortH,
        cc.c4f(0.03, 0.03, 0.03, 1), 5, 1)
    local sortLabel = ui.label(self, "Ordem: " .. SORT_NAMES[sortMode],
        sortX, pageLabelY, 10, ui.HIFI_BLACK)
    sortLabel:setLocalZOrder(6)
    local sortArrow = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    sortArrow:setOpacity(0)
    sortArrow:setScaleX(sortW / 130)
    sortArrow:setScaleY(sortH / 110)
    cc.Menu:create(sortArrow):move(sortX, pageLabelY):addTo(self, 7)
    sortArrow:onClicked(function()
        ui.playClick()
        sortMode = sortMode % 3 + 1
        renderPage(1)
        sortLabel:setString("Ordem: " .. SORT_NAMES[sortMode])
        ui.toast(self, "Ordenando por " .. SORT_NAMES[sortMode])
    end)

    ----------------------------------------------------------------
    -- Filtros manga reutilizam o componente aprovado na tela Crew.
    ----------------------------------------------------------------
    local plaqueBgs, plaqueLbls, plaqueIcons = {}, {}, {}
    local function refreshFilters()
        for i, cat in ipairs(CATEGORIES) do
            local active = cat == activeCategory
            plaqueBgs[i]:setColor(active and ui.HIFI_YELLOW or ui.HIFI_WHITE)
            plaqueLbls[i]:setColor(active and ui.HIFI_BLACK or ui.HIFI_DARK)
            plaqueIcons[i]:setColor(active and ui.HIFI_BLACK or ui.HIFI_DARK)
        end
    end
    local filterW = W * 0.125
    local filterX = display.right - filterW / 2 - 38
    local filterH = 42
    local filterStep = 52
    local filterGroupH = filterH + (#CATEGORIES - 1) * filterStep
    local filterFirstY = panelBottom + panelH / 2 + (filterGroupH - filterH) / 2
    ui.label(self, "Categoria", filterX, filterFirstY + filterH / 2 + 18,
        14, ui.HIFI_YELLOW)
    local function categoryIcon(category)
        if category == "Todos" then return "icon_quest.png" end
        for _, item in ipairs(ITEMS) do
            if item.category == category then return item.img end
        end
        return "icon_quest.png"
    end
    for i, cat in ipairs(CATEGORIES) do
        local y = filterFirstY - (i - 1) * filterStep
        local pw, ph = filterW, filterH
        local bg = cardSprite(self, "ui_crew_filter_manga.png",
            filterX - pw / 2, y - ph / 2, pw, ph, 2)
        cardSprite(self, "ui_crew_filter_manga_overlay.png",
            filterX - pw / 2, y - ph / 2, pw, ph, 3)
        outline(self, filterX - pw / 2, y - ph / 2, pw, ph,
            cc.c4f(0.03, 0.03, 0.03, 1), 4, 1)
        plaqueBgs[i] = bg
        local icon = ui.safeSprite(categoryIcon(cat))
        icon:setPosition(filterX - pw * 0.34, y)
        local iconSize = icon:getContentSize()
        icon:setScale(math.min(26 / iconSize.width, 26 / iconSize.height))
        icon:setColor(cat == activeCategory and ui.HIFI_BLACK or ui.HIFI_DARK)
        self:addChild(icon, 5)
        plaqueIcons[i] = icon
        plaqueLbls[i] = ui.label(self, cat, filterX - pw * 0.20, y, 13,
            ui.HIFI_DARK, "left")
        plaqueLbls[i]:setLocalZOrder(5)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(pw / 130)
        hit:setScaleY(ph / 110)
        hit:onClicked(function()
            ui.playClick()
            activeCategory = cat
            refreshFilters()
            renderPage(1)
        end)
        cc.Menu:create(hit):move(filterX, y):addTo(self, 4)
    end

    refreshFilters()
    renderPage(1)
    refreshDetail(findItem(selectedKey))
end

return InventoryScene
