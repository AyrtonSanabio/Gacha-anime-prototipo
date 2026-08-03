local GalleryScene = class("GalleryScene", cc.load("mvc").ViewBase)

local ui = require("app.ui")
local SkinThemes = require("app.logic.SkinThemes")

local TIER_LETTER = ui.RARITY_LETTER -- fonte única (CharacterData.RARITY_LETTER)

local function rect(parent, x, y, w, h, color, z)
    local node = cc.LayerColor:create(color, w, h)
    node:setPosition(x, y)
    parent:addChild(node, z or 1)
    return node
end

local function outline(parent, x, y, w, h, color, z)
    local node = cc.DrawNode:create()
    node:drawRect(cc.p(x, y), cc.p(x + w, y + h), color)
    parent:addChild(node, z or 2)
    return node
end

local function invisibleHit(parent, x, y, w, h, callback, z)
    local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    hit:setOpacity(0)
    hit:setScaleX(w / 130)
    hit:setScaleY(h / 110)
    hit:onClicked(callback)
    cc.Menu:create(hit):move(x, y):addTo(parent, z or 8)
end

function GalleryScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)

    local shared = require("app.shared_state")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local CharacterCollection = require("app.services.CharacterCollectionService")
    local Progression = require("app.logic.Progression")
    local W, H = display.width, display.height

    local margin, sideW, sectionGap = 34, 148, 16
    local contentX = display.left + margin
    local contentY = display.bottom + 52
    local contentW = W - margin * 2 - sideW - sectionGap
    local contentH = H * 0.60
    local sideX = contentX + contentW + sectionGap
    local filterY, filterH = display.top - 190, 120

    ui.background(self, "bg_hall_of_fame.png")
    ui.dim(self, 150)
    ui.topBar(self, 70, "Herois")

    for _, panel in ipairs({
        { contentX, filterY, contentW, filterH },
        { contentX, contentY, contentW, contentH },
        { sideX, contentY, sideW, contentH },
    }) do
        rect(self, panel[1], panel[2], panel[3], panel[4], cc.c4b(255, 255, 255, 246), 1)
        outline(self, panel[1], panel[2], panel[3], panel[4], cc.c4f(0, 0, 0, 1), 2)
    end

    local animeFilter, skinThemeFilter, classFilter = nil, nil, nil
    local currentPage = 1
    local filterNode = cc.Node:create():addTo(self, 4)
    local gridNode = ui.rectClip(self, contentX, contentY, contentW, contentH, 3)
    local counterLabel = ui.label(self, "", contentX + contentW / 2, filterY + 108, 11, ui.HIFI_BLACK)
    counterLabel:setLocalZOrder(7)

    local function isOwned(id)
        return CharacterCollection.isOwned(shared, id)
    end

    local function filteredList()
        local out = {}
        for _, character in ipairs(CharacterRegistry.roster()) do
            if (not animeFilter or character.anime == animeFilter)
                and (not skinThemeFilter or SkinThemes.categoryFor(character) == skinThemeFilter)
                and (not classFilter or character.charType == classFilter) then
                out[#out + 1] = character
            end
        end
        table.sort(out, function(a, b)
            if a.rarityCode ~= b.rarityCode then return a.rarityCode > b.rarityCode end
            return a.id < b.id
        end)
        return out
    end

    local renderGrid
    local renderFilters

    local function filterButton(parent, labelText, x, y, w, h, active, iconFile, callback)
        local color = active and cc.c4b(24, 24, 26, 246) or cc.c4b(255, 255, 255, 246)
        rect(parent, x - w / 2, y - h / 2, w, h, color, 1)
        outline(parent, x - w / 2, y - h / 2, w, h, cc.c4f(0, 0, 0, 1), 2)
        if iconFile then
            ui.icon(parent, iconFile, x - w * 0.30, y, 0.72):setLocalZOrder(3)
        end
        ui.label(parent, labelText, x + (iconFile and 10 or 0), y, 12,
            active and ui.HIFI_YELLOW or ui.HIFI_BLACK):setLocalZOrder(3)
        invisibleHit(parent, x, y, w, h, callback, 5)
    end

    local animeDefs = { { key = nil, label = "Todos" } }
    for _, anime in ipairs(CharacterRegistry.animes()) do
        animeDefs[#animeDefs + 1] = { key = anime.name, label = anime.name }
    end
    local themeDefs = SkinThemes.CATEGORY_DEFS
    local classDefs = { { key = nil, label = "TODOS" } }
    for _, classDef in ipairs(CharacterRegistry.classes()) do
        classDefs[#classDefs + 1] = {
            key = classDef.key, label = classDef.label, icon = classDef.icon,
        }
    end

    renderFilters = function()
        filterNode:removeAllChildren()

        local animeGap = 8
        local animeW = (contentW - 32 - (#animeDefs - 1) * animeGap) / #animeDefs
        for i, def in ipairs(animeDefs) do
            local x = contentX + 16 + animeW / 2 + (i - 1) * (animeW + animeGap)
            filterButton(filterNode, def.label, x, filterY + 84, animeW, 28,
                animeFilter == def.key, nil, function()
                    ui.playClick(); animeFilter = def.key; currentPage = 1
                    renderFilters(); renderGrid()
                end)
        end

        local themeGap, themeColumns = 6, 6
        local themeW = (contentW - 32 - (themeColumns - 1) * themeGap) / themeColumns
        for i, def in ipairs(themeDefs) do
            local column = (i - 1) % themeColumns
            local row = math.floor((i - 1) / themeColumns)
            local x = contentX + 16 + themeW / 2 + column * (themeW + themeGap)
            local y = filterY + 52 - row * 29
            filterButton(filterNode, def.label, x, y, themeW, 24,
                skinThemeFilter == def.key, nil, function()
                    ui.playClick(); skinThemeFilter = def.key; currentPage = 1
                    renderFilters(); renderGrid()
                end)
        end

        local buttonW, buttonH, classGap = sideW - 20, 44, 12
        local totalH = #classDefs * buttonH + (#classDefs - 1) * classGap
        for i, def in ipairs(classDefs) do
            local x = sideX + sideW / 2
            local y = contentY + (contentH + totalH) / 2 - buttonH / 2
                - (i - 1) * (buttonH + classGap)
            filterButton(filterNode, def.label, x, y, buttonW, buttonH,
                classFilter == def.key, def.icon, function()
                    ui.playClick(); classFilter = def.key; currentPage = 1
                    renderFilters(); renderGrid()
                end)
        end
    end

    local COLS, ROWS, PAGE = 4, 2, 8
    local cardW = math.min(194, (contentW - 60) / COLS)
    local cardH = math.min(180, (contentH - 16) / ROWS)
    local gapX, gapY = 20, 16
    local usedW = COLS * cardW + (COLS - 1) * gapX
    local usedH = ROWS * cardH + (ROWS - 1) * gapY
    local firstX = (contentW - usedW) / 2 + cardW / 2
    local firstY = contentH - (contentH - usedH) / 2 - cardH / 2

    renderGrid = function()
        gridNode:removeAllChildren()
        local list = filteredList()
        local totalPages = math.max(1, math.ceil(#list / PAGE))
        currentPage = math.max(1, math.min(currentPage, totalPages))
        local ownedCount = 0
        for _, character in ipairs(list) do
            if isOwned(character.id) then ownedCount = ownedCount + 1 end
        end
        counterLabel:setString("Obtidos " .. ownedCount .. "/" .. #list
            .. "  |  Pagina " .. currentPage .. "/" .. totalPages)

        local first = (currentPage - 1) * PAGE + 1
        for i = first, math.min(first + PAGE - 1, #list) do
            local character = list[i]
            local index = i - first
            local col, row = index % COLS, math.floor(index / COLS)
            local x = firstX + col * (cardW + gapX)
            local y = firstY - row * (cardH + gapY)
            local owned = isOwned(character.id)

            rect(gridNode, x - cardW / 2, y - cardH / 2, cardW, cardH,
                cc.c4b(255, 255, 255, 250), 1)
            outline(gridNode, x - cardW / 2, y - cardH / 2, cardW, cardH,
                cc.c4f(0, 0, 0, 1), 4)

            local artW, artH = cardW - 16, cardH - 48
            local artClip = ui.rectClip(gridNode, x - artW / 2,
                y - cardH / 2 + 36, artW, artH, 2)
            local figure = ui.plantFigure(artClip,
                character.fullbody or character.portrait or "roster_silhouette.png",
                artW / 2, 2, artH - 4, { maxWidth = artW - 8 })
            if not owned then
                figure:setColor(cc.c3b(72, 74, 82)); figure:setOpacity(150)
            end

            rect(gridNode, x - cardW / 2 + 6, y + cardH / 2 - 27,
                24, 21, cc.c4b(24, 24, 26, 240), 5)
            ui.label(gridNode, TIER_LETTER[character.rarityName] or "?",
                x - cardW / 2 + 18, y + cardH / 2 - 16, 13,
                ui.rarityColor(character.rarityName)):setLocalZOrder(6)
            ui.icon(gridNode, character.typeIcon or "type_atk.png",
                x + cardW / 2 - 18, y + cardH / 2 - 17, 0.72):setLocalZOrder(6)

            rect(gridNode, x - cardW / 2 + 1, y - cardH / 2 + 35,
                cardW - 2, 1, cc.c4b(0, 0, 0, 255), 5)
            local name = ui.compactCharacterName(character)
            if owned then
                name = name .. "  Lv." .. tostring(Progression.get(shared, character.id).level)
            end
            ui.label(gridNode, name, x, y - cardH / 2 + 23, 11,
                owned and ui.HIFI_BLACK or cc.c3b(110, 110, 116)):setLocalZOrder(6)

            local stars = math.min(Progression.totalStars(shared, character.id, character.stars), Progression.MAX_STARS)
            local starSpacing = 14
            local starStart = x - (stars - 1) * starSpacing / 2
            for star = 1, stars do
                local sprite = display.newSprite("hud/roster_star_small.png",
                    starStart + (star - 1) * starSpacing, y - cardH / 2 + 8):addTo(gridNode, 6)
                sprite:setScale(0.48)
                if not owned then sprite:setColor(cc.c3b(90, 90, 100)) end
            end

            invisibleHit(gridNode, x, y, cardW, cardH, function()
                ui.playClick()
                if owned then
                    shared.selectedCharacter = { id = character.id, returnScene = "GalleryScene" }
                    self:getApp():enterScene("CharacterDetailScene")
                else
                    ui.toast(self, character.name .. " -- consiga no Recruit (" .. character.anime .. ")")
                end
            end, 8)
        end
    end

    local function changePage(delta)
        local pages = math.max(1, math.ceil(#filteredList() / PAGE))
        currentPage = currentPage + delta
        if currentPage < 1 then currentPage = pages end
        if currentPage > pages then currentPage = 1 end
        renderGrid()
    end

    local prev = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function() ui.playClick(); changePage(-1) end)
    prev:setScale(0.28)
    cc.Menu:create(prev):move(contentX + contentW / 2 - 180, filterY + 108):addTo(self, 8)
    local nextButton = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function() ui.playClick(); changePage(1) end)
    nextButton:setScale(0.28); nextButton:setRotation(180)
    cc.Menu:create(nextButton):move(contentX + contentW / 2 + 180, filterY + 108):addTo(self, 8)

    renderFilters()
    renderGrid()
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return GalleryScene
