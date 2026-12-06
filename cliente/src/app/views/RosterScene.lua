local RosterScene = class("RosterScene", cc.load("mvc").ViewBase)

-- Crew/Roster: layout inspirado em colecao gacha landscape.
-- Filtros laterais, cards verticais e foco em leitura rapida de personagem.

local ui = require("app.ui")
local PilotTheme = require("app.ui.PilotTheme")
local GeneratedArt = require("app.ui.GeneratedArt")
local GENERATED_PORTRAIT = PilotTheme.active() and GeneratedArt.get("UI_CARD_PORTRAIT") ~= nil

local MAX_TEAM_SIZE = 6
local CARD_ASPECT = PilotTheme.active() and .72 or (120 / 205)
local COLS, ROWS = 4, 2
local PER_PAGE = COLS * ROWS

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

local function cardSprite(parent, file, x, y, w, h, z)
    if GENERATED_PORTRAIT then
        if file=="ui_crew_card_manga.png" then
            return rect(parent,x,y,w,h,cc.c4b(255,255,255,255),z)
        elseif file=="ui_crew_card_manga_overlay.png" then
            local frame=GeneratedArt.panel(parent,"UI_CARD_PORTRAIT",x,y,w,h,z)
            if frame then return frame end
        end
    end
    if PilotTheme.active() and w>=PilotTheme.config.panel.minimumWidth then
        if file:find("_overlay.png",1,true) then
            local empty=cc.Sprite:create()
            parent:addChild(empty,z or 1)
            return empty
        end
        local panel=PilotTheme.panel(parent,x,y,w,h,z)
        if panel then return panel end
    end
    local s = display.newSprite("hud/" .. file)
    local size = s:getContentSize()
    s:setAnchorPoint(0, 0)
    s:setPosition(x, y)
    s:setScaleX(w / size.width)
    s:setScaleY(h / size.height)
    parent:addChild(s, z or 1)
    return s
end

local function scale9Panel(parent, file, x, y, w, h, z)
    if PilotTheme.active() then
        if file:find("_overlay.png",1,true) then return nil end
        local panel=PilotTheme.panel(parent,x,y,w,h,z)
        if panel then return panel end
    end
    local s = cc.Scale9Sprite:create("hud/" .. file, cc.rect(100, 16, 184, 32))
    s:setAnchorPoint(0, 0)
    s:setPosition(x, y)
    s:setContentSize(cc.size(w, h))
    parent:addChild(s, z or 1)
    return s
end

local function rarityLetter(name)
    return ui.RARITY_LETTER[name] or "?"
end

local function starColor(owned,focused)
    if not owned then return cc.c3b(120,120,120) end
    if PilotTheme.replacement("roster_star_small.png") then return cc.c3b(255,255,255) end
    return focused and ui.HIFI_YELLOW or cc.c3b(24,24,24)
end

-- O piloto usa retratos na grade e conserva o corpo inteiro no detalhe.
-- Sem os PNGs do tema, permanece a apresentacao anterior por corpo inteiro.
local function fullBodyFigure(parent, character, x, clipW, clipH, grayscale)
    if PilotTheme.active() and character.portrait then
        local file=character.portrait
        local grayFile="crew_gray/"..file
        if grayscale and ui.assetUsable(grayFile) then file=grayFile end
        rect(parent,0,0,clipW,clipH,cc.c4b(215,228,242,255),0)
        local figure=display.newSprite("hud/"..file)
        local size=figure:getContentSize()
        figure:setAnchorPoint(.5,1)
        figure:setPosition(x,clipH-3)
        figure:setScale(math.min((clipW-4)/size.width,(clipH-6)/size.height))
        parent:addChild(figure,1)
        return figure
    end
    local file = character.fullbody or character.portrait or "roster_silhouette.png"
    local displayFile = grayscale and ("crew_gray/" .. file) or file
    if grayscale and not ui.assetUsable(displayFile) then
        displayFile = file
    end
    local figure = ui.plantFigure(parent, displayFile, x, 2, clipH - 4, {
        maxWidth = clipW - 6,
        boundsFile = file,
    })
    return figure
end

function RosterScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)

    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local CharacterCollection = require("app.services.CharacterCollectionService")
    local Progression = require("app.logic.Progression")
    local Formation = require("app.logic.Formation")
    local shared = require("app.shared_state")

    local W, H = display.width, display.height
    local cx = display.cx
    local GRID_GAP_X = 12
    local GRID_GAP_Y = 18
    local DETAIL_GAP = 18
    local DETAIL_W = PilotTheme.active() and PilotTheme.config.roster.detailWidth or 148
    local contentLeft = display.left + 154
    local contentRight = display.right - 144
    local availableGridW = contentRight - contentLeft - DETAIL_GAP - DETAIL_W
    local maxCardWByWidth = (availableGridW - (COLS - 1) * GRID_GAP_X) / COLS
    local maxCardHByHeight = (H - 104 - 68 - GRID_GAP_Y) / ROWS
    local CARD_W = math.floor(math.max(72, math.min(148, maxCardWByWidth, maxCardHByHeight * CARD_ASPECT)))
    local CARD_H = math.floor(CARD_W / CARD_ASPECT)
    local GRID_W = COLS * CARD_W + (COLS - 1) * GRID_GAP_X
    local GROUP_W = GRID_W + DETAIL_GAP + DETAIL_W
    local groupX = contentLeft + math.max(0, (contentRight - contentLeft - GROUP_W) / 2)

    ui.background(self, PilotTheme.background("bg_ia_crew.png"))
    ui.dim(self, PilotTheme.active() and PilotTheme.config.roster.backgroundDim or 108)
    local _, topBarLayout = ui.topBar(self, 76, "COLECAO")

    local all = {}
    for _, c in ipairs(CharacterRegistry.roster()) do
        if c.recruitable then all[#all + 1] = c end
    end

    local animeFilter = "Todos"
    local roleFilter = "Todos"
    local currentPage = 1
    local totalPages = 1
    local viewedId = all[1] and all[1].id

    local leftFilters = {
        { label = "Todos", value = "Todos", icon = "icon_quest.png" },
    }
    for _, anime in ipairs(CharacterRegistry.animes()) do
        leftFilters[#leftFilters + 1] = { label = anime.name, value = anime.name, icon = "op_recruit.png" }
    end

    local rightFilters = {
        { label = "Todos", value = "Todos", icon = "icon_quest.png" },
        { label = "Tank", value = "tank", icon = "type_tank.png" },
        { label = "Ataque", value = "atk", icon = "type_atk.png" },
        { label = "Skill", value = "skill", icon = "type_skill.png" },
        { label = "Assassino", value = "assassino", icon = "type_assassino.png" },
        { label = "Suporte", value = "suporte", icon = "type_suporte.png" },
    }

    local gridNode = cc.Node:create()
    self:addChild(gridNode, 5)
    local filterNode = cc.Node:create()
    self:addChild(filterNode, 6)
    local infoNode = cc.Node:create()
    self:addChild(infoNode, 7)
    local detailNode = cc.Node:create()
    self:addChild(detailNode, 8)

    local countLabel = ui.label(self, "", cx, topBarLayout.contentY, 12,
        cc.c3b(238, 235, 224), nil, "semibold")
    local pagePanelX, pagePanelY = display.right - 150, display.top - 73
    scale9Panel(self, "ui_crew_info_manga.png", pagePanelX, pagePanelY, 136, 34, 8)
    scale9Panel(self, "ui_crew_info_manga_overlay.png", pagePanelX, pagePanelY, 136, 34, 9)
    local pageLabel = ui.label(self, "", display.right - 82, display.top - 56, 11,
        ui.HIFI_BLACK, nil, "semibold")
    pageLabel:setLocalZOrder(11)

    local function isOwned(id) return CharacterCollection.isOwned(shared, id) end
    local function isSelected(id) return Formation.isPlaced(shared, id) end

    local function filtered()
        local out = {}
        for _, c in ipairs(all) do
            local animeOk = animeFilter == "Todos" or c.anime == animeFilter
            local roleOk = roleFilter == "Todos" or c.charType == roleFilter
            if animeOk and roleOk then out[#out + 1] = c end
        end
        return out
    end

    local function findChar(id)
        for _, c in ipairs(all) do
            if c.id == id then return c end
        end
        return all[1]
    end

    local renderPage
    local cardViews = {}

    local function setCardFocused(view, focused)
        if not view then return end
        view.node:setScale(focused and 1.015 or 1)
        view.node:setLocalZOrder(focused and 2 or 1)
        view.focusOutline:setVisible(focused)
        for _, star in ipairs(view.stars) do
            star:setColor(starColor(view.owned,focused))
        end
    end

    local function refreshDetail(c)
        infoNode:removeAllChildren()
        detailNode:removeAllChildren()
        if not c then return end
        local owned = isOwned(c.id)
        local selected = isSelected(c.id)
        local panelX = groupX + GRID_W + DETAIL_GAP
        local panelY = display.bottom + 112
        local panelW = DETAIL_W
        local panelH = H - 222
        local y = display.bottom + 30
        local infoX = groupX
        local infoW = GROUP_W
        local infoRight = infoX + infoW
        local infoY, infoH = display.bottom + 10, 42
        scale9Panel(infoNode, "ui_crew_info_manga.png", infoX, infoY, infoW, infoH, 1)
        scale9Panel(infoNode, "ui_crew_info_manga_overlay.png", infoX, infoY, infoW, infoH, 2)
        rect(infoNode, infoX + 96, infoY + 7, 1, infoH - 14, cc.c4b(20, 20, 20, 105), 3)
        rect(infoNode, infoRight - 96, infoY + 7, 1, infoH - 14, cc.c4b(20, 20, 20, 105), 3)
        ui.label(infoNode, c.name, infoX + 18, y + 1, 16, ui.HIFI_BLACK,
            "left", "semibold"):setLocalZOrder(4)
        local progression = Progression.get(shared, c.id)
        local st = Progression.effectiveStats(shared, c)
        ui.label(infoNode, c.anime .. " / " .. c.rarityName .. " / Lv." .. progression.level,
            infoX + infoW * 0.34, y + 1, 11, ui.HIFI_DARK, "left"):setLocalZOrder(4)

        ui.label(infoNode, "PWR " .. tostring(Progression.charPower(shared, c)),
            infoRight - 132, y + 1, 12, ui.HIFI_BLACK, "right", "semibold"):setLocalZOrder(4)
        local statusText = not owned and "NAO RECRUTADO"
            or (selected and "NA EQUIPE" or "DISPONIVEL")
        local statusColor = not owned and cc.c3b(142, 46, 38)
            or (selected and cc.c3b(35, 100, 52) or ui.HIFI_DARK)
        ui.label(infoNode, statusText, infoRight - 16, y + 1, 11,
            statusColor, "right", "semibold"):setLocalZOrder(4)

        cardSprite(detailNode, "ui_crew_detail_manga.png", panelX, panelY, panelW, panelH, 1)

        local statsH = panelH * 0.33
        local portraitH = panelH * 0.56
        local detailInsetX = math.max(6, math.floor(panelW * 0.057))
        local detailClipW = panelW - detailInsetX * 2
        local detailClipH = portraitH - 6
        local detailClip = ui.rectClip(detailNode, panelX + detailInsetX, panelY + statsH + 3,
            detailClipW, detailClipH, 3)
        -- O painel vertical e o local de leitura da arte completa.
        local detailArt = ui.plantFigure(detailClip, c.fullbody or c.portrait or "roster_silhouette.png",
            detailClipW / 2, 0, detailClipH * 1.02)

        cardSprite(detailNode, "ui_crew_detail_manga_overlay.png", panelX, panelY, panelW, panelH, 5)

        -- Nome limpo sobre o painel, sem a placa escura/contornada que competia
        -- com a arte. O anime fica fora deste container para nao cobrir a imagem.
        ui.label(detailNode, ui.compactCharacterName(c), panelX + panelW / 2,
            panelY + panelH * 0.945, 15, cc.c3b(24, 24, 24), nil,
            "semibold"):setLocalZOrder(6)

        local rows = {
            { "HP", math.floor(st.hp) },
            { "ATK", math.floor(st.atk) },
            { "DEF", math.floor(st.defPhysical) },
            { "CRIT", string.format("%.0f%%", st.critRate * 100) },
        }
        local statsBottom = panelY + 10
        local statsTop = panelY + statsH - 3
        local statRowH = (statsTop - statsBottom) / #rows
        for i, row in ipairs(rows) do
            local yy = statsTop - (i - 0.5) * statRowH
            ui.label(detailNode, row[1], panelX + 16, yy, 10,
                ui.HIFI_DARK, "left"):setLocalZOrder(6)
            ui.label(detailNode, tostring(row[2]), panelX + panelW - 16, yy, 12,
                ui.HIFI_BLACK, "right", "semibold"):setLocalZOrder(6)
            if i < #rows then
                rect(detailNode, panelX + 14, yy - statRowH / 2,
                    panelW - 28, 1, cc.c4b(20, 20, 20, 52), 5)
            end
        end
    end

    local function filterButton(parent, spec, x, y, w, h, active, onClick)
        local paper = cardSprite(parent, "ui_crew_filter_manga.png", x, y, w, h, 1)
        paper:setOpacity(active and 255 or 224)
        if active and not PilotTheme.active() then paper:setColor(ui.HIFI_YELLOW) end
        local overlay = cardSprite(parent, "ui_crew_filter_manga_overlay.png", x, y, w, h, 2)
        overlay:setOpacity(active and 255 or 210)
        if active then
            rect(parent, x+7, y + 7, 3, h - 14, cc.c4b(255,208,0,255), 3)
        end
        if spec.icon then
            local ic,generatedSpec = PilotTheme.sprite(spec.icon)
            ic = ic or ui.safeSprite(spec.icon)
            ic:setPosition(x + w * 0.15, y + h / 2)
            local iconTarget = h * 0.57
            ic:setScale(math.min(iconTarget / ic:getContentSize().width,
                iconTarget / ic:getContentSize().height))
            ic:setColor(generatedSpec and cc.c3b(255,255,255)
                or (active and ui.HIFI_BLACK or ui.HIFI_DARK))
            parent:addChild(ic, 3)
        end
        ui.label(parent, spec.label, x + w * 0.36, y + h / 2, active and 13 or 12,
            active and ui.HIFI_BLACK or ui.HIFI_DARK, "left", "semibold")
            :setLocalZOrder(3)
        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(w / 130)
        hit:setScaleY(h / 110)
        hit:onClicked(onClick)
        cc.Menu:create(hit):move(x + w / 2, y + h / 2):addTo(parent, 5)
    end

    local function renderFilters()
        filterNode:removeAllChildren()
        local leftX = display.left + 18
        local rightX = display.right - 132
        local function startY(count)
            local total = (count - 1) * 50 + 38
            return display.cy + total / 2 - 38
        end
        local leftStartY = startY(#leftFilters)
        local rightStartY = startY(#rightFilters)
        local headingColor = cc.c3b(240, 236, 222)
        local leftHeadingY = leftStartY + 58
        local rightHeadingY = rightStartY + 58
        ui.label(filterNode, "ANIME", leftX + 61, leftHeadingY, 12,
            headingColor, nil, "semibold")
        ui.label(filterNode, "CLASSE", rightX + 61, rightHeadingY, 12,
            headingColor, nil, "semibold")
        rect(filterNode, leftX + 43, leftHeadingY - 13, 36, 2,
            cc.c4b(255, 208, 0, 230), 2)
        rect(filterNode, rightX + 43, rightHeadingY - 13, 36, 2,
            cc.c4b(255, 208, 0, 230), 2)

        for i, spec in ipairs(leftFilters) do
            local y = leftStartY - (i - 1) * 50
            filterButton(filterNode, spec, leftX, y, 122, 38, animeFilter == spec.value, function()
                ui.playClick()
                animeFilter = spec.value
                currentPage = 1
                local list = filtered()
                viewedId = list[1] and list[1].id or viewedId
                renderFilters()
                renderPage()
                refreshDetail(findChar(viewedId))
            end)
        end

        for i, spec in ipairs(rightFilters) do
            local y = rightStartY - (i - 1) * 50
            filterButton(filterNode, spec, rightX, y, 122, 38, roleFilter == spec.value, function()
                ui.playClick()
                roleFilter = spec.value
                currentPage = 1
                local list = filtered()
                viewedId = list[1] and list[1].id or viewedId
                renderFilters()
                renderPage()
                refreshDetail(findChar(viewedId))
            end)
        end
    end

    renderPage = function()
        gridNode:removeAllChildren()
        cardViews = {}
        local list = filtered()
        totalPages = math.max(1, math.ceil(#list / PER_PAGE))
        currentPage = math.max(1, math.min(currentPage, totalPages))
        local ownedCount = 0
        for _, c in ipairs(list) do
            if isOwned(c.id) then ownedCount = ownedCount + 1 end
        end
        countLabel:setString("OBTIDOS " .. ownedCount .. "/" .. #list
            .. "   |   EQUIPE " .. Formation.count(shared) .. "/" .. MAX_TEAM_SIZE)
        pageLabel:setString("PAGINA " .. currentPage .. " / " .. totalPages)

        local startX = groupX
        local startY = display.top - 104
        local gapX, gapY = GRID_GAP_X, GRID_GAP_Y
        local first = (currentPage - 1) * PER_PAGE + 1

        for i = first, math.min(first + PER_PAGE - 1, #list) do
            local c = list[i]
            local idx = i - first
            local col = idx % COLS
            local row = math.floor(idx / COLS)
            local x = startX + col * (CARD_W + gapX)
            local y = startY - row * (CARD_H + gapY)
            local owned = isOwned(c.id)
            local selected = isSelected(c.id)
            local focused = viewedId == c.id
            local rarity = ui.rarityColor(c.rarityName)

            local cardBottom = y - CARD_H
            local cardNode = cc.Node:create()
            cardNode:setPosition(x + CARD_W / 2, cardBottom + CARD_H / 2)
            cardNode:setScale(focused and 1.015 or 1)
            gridNode:addChild(cardNode, focused and 2 or 1)
            local cardLeft = -CARD_W / 2
            local cardFloor = -CARD_H / 2
            local cardTop = CARD_H / 2
            local footerH = math.floor(CARD_H * 0.20)
            local frameInsetX = PilotTheme.active() and PilotTheme.config.roster.portraitInset
                or math.max(4, math.floor(CARD_W * 20 / 528))
            local frameTopInset = PilotTheme.active() and PilotTheme.config.roster.portraitTopInset
                or math.max(4, math.floor(CARD_H * 25 / 900))
            local artX, artY = cardLeft + frameInsetX, cardFloor + footerH + 2
            local artW = CARD_W - frameInsetX * 2
            local artH = CARD_H - footerH - frameTopInset - 2

            rect(cardNode, cardLeft + 3, cardFloor - 3, CARD_W, CARD_H, cc.c4b(0, 0, 0, 105), 0)
            cardSprite(cardNode, "ui_crew_card_manga.png", cardLeft, cardFloor, CARD_W, CARD_H, 1)

            local artClip = ui.rectClip(cardNode, artX, artY, artW, artH, 2)
            -- Personagens obtidos permanecem coloridos o tempo todo. O foco e
            -- comunicado por escala, contorno e estrelas, nao por retirar cor
            -- do restante do elenco. Apenas unidades bloqueadas ficam cinza.
            local pic = fullBodyFigure(artClip, c, artW / 2, artW, artH, not owned)
            if not owned then
                pic:setColor(cc.c3b(118, 118, 118))
                pic:setOpacity(178)
            end

            cardSprite(cardNode, "ui_crew_card_manga_overlay.png", cardLeft, cardFloor, CARD_W, CARD_H, 4)

            local focusOutline = outline(cardNode, cardLeft - 2, cardFloor - 2,
                CARD_W + 4, CARD_H + 4, cc.c4f(1, 0.816, 0, 1), 6)
            focusOutline:setVisible(focused)

            ui.label(cardNode, ui.compactCharacterName(c), 0,
                cardFloor + (GENERATED_PORTRAIT and PilotTheme.config.roster.generatedNameY or footerH - 14), 11,
                owned and ui.HIFI_BLACK or cc.c3b(105, 105, 112)):setLocalZOrder(6)
            local starCount = math.min(c.stars or 3, 5)
            local starSpacing = math.max(15, math.floor(CARD_W * 0.125))
            local starStartX = -(starCount - 1) * starSpacing / 2
            local stars = {}
            for s = 1, starCount do
                local star = ui.icon(cardNode, "roster_star_small.png", starStartX + (s - 1) * starSpacing,
                    cardFloor + (GENERATED_PORTRAIT and PilotTheme.config.roster.generatedStarY or 15),
                    GENERATED_PORTRAIT and PilotTheme.config.roster.generatedStarScale or .52)
                star:setColor(starColor(owned,focused))
                if not owned then star:setOpacity(62) end
                star:setLocalZOrder(5)
                stars[#stars + 1] = star
            end

            rect(cardNode, cardLeft + 6, cardTop - 29, 25, 23, cc.c4b(8, 8, 8, 245), 5)
            rect(cardNode, cardLeft + 6, cardTop - 31, 25, 2, cc.c4b(rarity.r, rarity.g, rarity.b, 255), 5)
            ui.label(cardNode, rarityLetter(c.rarityName), cardLeft + 18.5, cardTop - 17.5, 13,
                cc.c3b(248, 248, 243)):setLocalZOrder(6)
            if selected then
                local badgeW, badgeH = 42, 16
                rect(cardNode, cardLeft + CARD_W - badgeW - 7, cardTop - badgeH - 7,
                    badgeW, badgeH, cc.c4b(46, 122, 63, 250), 6)
                ui.label(cardNode, "EQUIPE", cardLeft + CARD_W - badgeW / 2 - 7,
                    cardTop - badgeH / 2 - 7, 8, ui.HIFI_WHITE, nil,
                    "semibold"):setLocalZOrder(7)
            end
            if not owned then
                rect(cardNode, cardLeft + 9, cardTop - 90, CARD_W - 18, 23, cc.c4b(10, 10, 10, 220), 6)
                ui.label(cardNode, "NAO OBTIDO", 0, cardTop - 78.5, 10,
                    cc.c3b(245, 243, 235), nil, "semibold"):setLocalZOrder(7)
            end

            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(CARD_W / 130)
            hit:setScaleY(CARD_H / 110)
            hit:onClicked(function()
                ui.playClick()
                require("app.logic.CharacterAudio").playFor(c)
                local previousId = viewedId
                viewedId = c.id
                refreshDetail(c)
                setCardFocused(cardViews[previousId], false)
                setCardFocused(cardViews[viewedId], true)
            end)
            cc.Menu:create(hit):move(0, 0):addTo(cardNode, 8)
            cardViews[c.id] = {
                node = cardNode,
                focusOutline = focusOutline,
                stars = stars,
                owned = owned,
            }
        end

    end

    -- O paginador fica fora de gridNode: renderPage apaga a grade inteira.
    local prev = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            ui.playClick()
            currentPage = currentPage > 1 and currentPage - 1 or totalPages
            renderPage()
        end)
    prev:setScale(0.25); prev:setRotation(0); prev:setColor(ui.HIFI_BLACK)
    cc.Menu:create(prev):move(display.right - 132, display.top - 56):addTo(self, 12)

    local nextButton = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            ui.playClick()
            currentPage = currentPage < totalPages and currentPage + 1 or 1
            renderPage()
        end)
    nextButton:setScale(0.25); nextButton:setRotation(180); nextButton:setColor(ui.HIFI_BLACK)
    cc.Menu:create(nextButton):move(display.right - 32, display.top - 56):addTo(self, 12)

    renderFilters()
    renderPage()
    refreshDetail(findChar(viewedId))

    local function actionButton(label, y, onClick, primary)
        return ui.actionButton(self, label, display.left + 79, y, 122, 36, onClick,
            { z = 10, secondary = not primary, size = 14 })
    end

    actionButton("Formacao", display.bottom + 34, function()
        self:getApp():enterScene("FormationScene")
    end, true)
    actionButton("Desmontar", display.bottom + 76, function()
        self:getApp():enterScene("DisassembleScene")
    end, false)

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return RosterScene
