
local FormationScene = class("FormationScene", cc.load("mvc").ViewBase)

-- Grid tático de 6 posições (Formation.lua): coluna FRENTE (slots 1-3) e
-- RETAGUARDA (4-6), como o jogo-fonte (3x2 por lado). Toque num slot vazio pra
-- escolher um personagem possuído; toque num ocupado pra removê-lo. A equipe
-- montada aqui é a que luta (BattleScene lê Formation.activeIds).

local ui = require("app.ui")
local Layout = require("app.layout")
local BattleConfig = require("app.logic.BattleConfig")

local function panel(parent, x, y, w, h, fill, z)
    local bg = cc.LayerColor:create(fill or cc.c4b(248, 246, 238, 235), w, h)
    bg:setPosition(x - w / 2, y - h / 2)
    parent:addChild(bg, z or 1)
    local border = cc.DrawNode:create()
    border:drawRect(cc.p(x - w / 2, y - h / 2), cc.p(x + w / 2, y + h / 2),
        cc.c4f(0.04, 0.04, 0.04, 1))
    parent:addChild(border, (z or 1) + 1)
    return bg
end

local function plaque(parent, text, x, y, w, h, active, z)
    panel(parent, x, y, w, h,
        active and cc.c4b(255, 208, 0, 245) or cc.c4b(248, 246, 238, 235), z or 1)
    local label = ui.label(parent, text, x, y, 11, ui.HIFI_BLACK)
    label:setLocalZOrder((z or 1) + 2)
    return label
end

local function mangaButton(parent, label, x, y, w, h, onClick, z)
    local button = cc.MenuItemImage:create(
        "hud/ui_crew_action_manga.png",
        "hud/ui_crew_action_manga.png"
    ):onClicked(onClick)
    local size = button:getContentSize()
    button:setScaleX(w / size.width)
    button:setScaleY(h / size.height)
    cc.Menu:create(button):move(x, y):addTo(parent, z or 10)
    local text = ui.label(parent, label, x, y, 12, ui.HIFI_BLACK)
    text:setLocalZOrder((z or 10) + 1)
    return button
end

function FormationScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local Formation = require("app.logic.Formation")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local CharacterCollectionService = require("app.services.CharacterCollectionService")
    local Progression = require("app.logic.Progression")

    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_formation_manga_deep.png")
    ui.dim(self, 38)
    ui.topBar(self, 90, "Formação")
    local teamSummary = plaque(self, "", cx, display.top - 59, 300, 23, false, 3)
    local instructionLabel = ui.label(self,
        "Selecione um slot vazio ou toque num personagem para trocar/remover",
        cx, display.top - 84, 11, ui.HIFI_BLACK)
    instructionLabel:setLocalZOrder(6)

    -- Perspectiva de campo: retaguarda alta/fechada e frente baixa/aberta.
    local frontFeetY = display.bottom + H * 0.19
    local backFeetY = display.bottom + H * 0.47
    local frontXs = { cx - W * 0.23, cx, cx + W * 0.23 }
    local backXs = { cx - W * 0.17, cx, cx + W * 0.17 }
    local function slotGeometry(i)
        local front = BattleConfig.isFrontSlot(i)
        local row = BattleConfig.formationRows[front and "front" or "back"]
        local column = i - row.firstSlot + 1
        return {
            front = front,
            x = (front and frontXs or backXs)[column],
            feetY = front and frontFeetY or backFeetY,
            targetHeight = H * (front and 0.39 or 0.31),
            maxWidth = W * (front and 0.19 or 0.145),
        }
    end

    local gridNode = cc.Node:create()
    self:addChild(gridNode)
    local pickerNode = nil
    local slotActionNode = nil
    local focusedSlot = nil

    local refreshGrid
    local openPicker
    local openSlotActions

    refreshGrid = function()
        gridNode:removeAllChildren()
        local slots = Formation.slots(shared)
        local activeIds = Formation.activeIds(shared)
        teamSummary:setString("Equipe " .. #activeIds .. "/6  |  PWR "
            .. ui.formatAmount(Progression.teamPower(shared, activeIds)))

        panel(gridNode, cx, backFeetY - 4, W * 0.58, 18, cc.c4b(248, 246, 238, 82), 0)
        panel(gridNode, cx, frontFeetY - 4, W * 0.72, 18, cc.c4b(248, 246, 238, 82), 0)
        local frontRow = BattleConfig.formationRows.front
        local backRow = BattleConfig.formationRows.back
        local effectW = math.min(306, W * 0.31)
        local effectX = display.left + 146 + effectW / 2
        plaque(gridNode, backRow.label, display.left + 77, backFeetY - 4, 112, 22, false, 2)
        plaque(gridNode, backRow.effectText, effectX, backFeetY - 4, effectW, 22, false, 2)
        plaque(gridNode, frontRow.label, display.left + 62, frontFeetY - 4, 82, 22, false, 2)
        plaque(gridNode, frontRow.effectText, effectX, frontFeetY - 4, effectW, 22, false, 2)

        local backLayer = cc.Node:create()
        local frontLayer = cc.Node:create()
        gridNode:addChild(backLayer, 10)
        gridNode:addChild(frontLayer, 20)

        -- A retaguarda é criada primeiro para a frente sempre ocluir corretamente.
        for _, i in ipairs({ 4, 5, 6, 1, 2, 3 }) do
            local slotIndex = i
            local geometry = slotGeometry(slotIndex)
            local x, feetY = geometry.x, geometry.feetY
            local layer = geometry.front and frontLayer or backLayer
            local id = slots[slotIndex]
            local slotBase = ui.safeSprite("ui_formation_slot_manga.png")
            slotBase:setPosition(x, feetY + 1)
            local slotSize = slotBase:getContentSize()
            slotBase:setScaleX((W * (geometry.front and 0.20 or 0.16)) / slotSize.width)
            slotBase:setScaleY((H * (geometry.front and 0.115 or 0.09)) / slotSize.height)
            if focusedSlot == slotIndex then slotBase:setColor(ui.HIFI_YELLOW) end
            layer:addChild(slotBase, 0)
            if id ~= 0 then
                local c = CharacterRegistry.identity(id)
                if c then
                    local shadow = ui.safeSprite("shadow_soft.png")
                    shadow:setPosition(x, feetY - 5)
                    shadow:setScale(geometry.front and 0.78 or 0.62)
                    shadow:addTo(layer, 1)

                    local art = c.fullbody or c.portrait or "roster_silhouette.png"
                    local figure, figureScale, figureW, figureH = ui.plantFigure(layer, art, x, feetY,
                        geometry.targetHeight, {
                            maxWidth = geometry.maxWidth,
                            maxWidthMode = "clip",
                            clipAspectMin = 0.9,
                        })
                    figure:setLocalZOrder(2)
                    ui.breathe(figure, figureScale, slotIndex * 0.11)
                    local bobTime = 1.65 + slotIndex * 0.1
                    figure:runAction(cc.RepeatForever:create(cc.Sequence:create(
                        cc.EaseSineInOut:create(cc.MoveBy:create(bobTime, cc.p(0, 3))),
                        cc.EaseSineInOut:create(cc.MoveBy:create(bobTime, cc.p(0, -3)))
                    )))

                    local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                    hit:setOpacity(0)
                    hit:setScaleX(math.max(figureW, 70) / 130)
                    hit:setScaleY(math.max(figureH, 100) / 110)
                    hit:onClicked(function()
                        if pickerNode then return end
                        ui.playClick()
                        openSlotActions(slotIndex, id)
                    end)
                    cc.Menu:create(hit):move(x, feetY + figureH / 2):addTo(layer, 5)

                    local nameY = geometry.front and (feetY - 20) or (feetY + figureH + 9)
                    plaque(layer, ui.compactCharacterName(c), x, nameY, 112, 21,
                        focusedSlot == slotIndex, 6)
                end
            else
                local markerY = feetY + 5
                local plus = ui.label(layer, "+", x, markerY, geometry.front and 28 or 23, ui.HIFI_BLACK)
                plus:setLocalZOrder(3)
                plaque(layer, "Vazio", x, feetY - 20, 76, 20,
                    focusedSlot == slotIndex, 4)

                local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                hit:setOpacity(0)
                hit:setScaleX((W * (geometry.front and 0.20 or 0.16)) / 130)
                hit:setScaleY((H * (geometry.front and 0.115 or 0.09)) / 110)
                hit:onClicked(function()
                    if pickerNode then return end
                    ui.playClick()
                    focusedSlot = slotIndex
                    refreshGrid()
                    openPicker(slotIndex)
                end)
                cc.Menu:create(hit):move(x, markerY):addTo(layer, 5)
            end
        end
    end

    openSlotActions = function(slotIndex, id)
        if slotActionNode then slotActionNode:removeFromParent() end
        focusedSlot = slotIndex
        refreshGrid()
        instructionLabel:setVisible(false)

        slotActionNode = cc.Node:create()
        self:addChild(slotActionNode, 120)
        local character = CharacterRegistry.identity(id)
        local buttonW, buttonH, gap = 92, 32, 6
        local toolbarW = buttonW * 4 + gap * 3
        local toolbarRight = display.right - 18
        local toolbarLeft = toolbarRight - toolbarW
        local firstX = toolbarLeft + buttonW / 2
        local actionY = display.bottom + 27
        plaque(slotActionNode,
            "Slot " .. slotIndex .. " - " .. ui.compactCharacterName(character),
            toolbarLeft + toolbarW / 2, display.bottom + 56, toolbarW, 21, true, 1)
        local moveLabel = slotIndex <= 3 and "Mover p/ tras" or "Mover p/ frente"
        mangaButton(slotActionNode, moveLabel, firstX, actionY, buttonW, buttonH, function()
            ui.playClick()
            Formation.moveToOppositeRow(shared, slotIndex)
            slotActionNode:removeFromParent()
            slotActionNode = nil
            focusedSlot = nil
            instructionLabel:setVisible(true)
            refreshGrid()
        end, 10)
        mangaButton(slotActionNode, "Trocar", firstX + buttonW + gap,
            actionY, buttonW, buttonH, function()
            ui.playClick()
            openPicker(slotIndex)
        end, 10)
        mangaButton(slotActionNode, "Remover", firstX + (buttonW + gap) * 2,
            actionY, buttonW, buttonH, function()
            ui.playClick()
            Formation.clear(shared, slotIndex)
            slotActionNode:removeFromParent()
            slotActionNode = nil
            focusedSlot = nil
            instructionLabel:setVisible(true)
            refreshGrid()
        end, 10)
        mangaButton(slotActionNode, "Cancelar", firstX + (buttonW + gap) * 3,
            actionY, buttonW, buttonH, function()
            ui.playClick()
            slotActionNode:removeFromParent()
            slotActionNode = nil
            focusedSlot = nil
            instructionLabel:setVisible(true)
            refreshGrid()
        end, 10)
    end

    openPicker = function(pos)
        if slotActionNode then
            slotActionNode:removeFromParent()
            slotActionNode = nil
        end
        if pickerNode then pickerNode:removeFromParent() end
        focusedSlot = pos
        instructionLabel:setVisible(false)
        refreshGrid()
        pickerNode = cc.Node:create()
        self:addChild(pickerNode, ui.LAYER.PAINEL)
        local d = cc.LayerColor:create(cc.c4b(0, 0, 0, 195), display.width, display.height)
        d:setPosition(display.left, display.bottom)
        pickerNode:addChild(d)
        ui.label(pickerNode, "Escolher pro slot " .. pos .. " (" .. Formation.rowLabel(pos) .. ")",
            cx, display.top - 70, 16, ui.HIFI_YELLOW)

        -- possuídos que ainda não estão na formação
        local excludedIds = {}
        for _, id in ipairs(Formation.slots(shared)) do
            if id ~= 0 then excludedIds[id] = true end
        end

        local pool = CharacterCollectionService.searchOwned(shared, "", excludedIds)
        local perPage, cols = 6, 3
        local totalPages = math.max(1, math.ceil(#pool / perPage))
        local page = 1
        local activeQuery = ""
        local listNode = cc.Node:create()
        pickerNode:addChild(listNode)
        local controlsY = cy - 205
        local pageLbl = ui.label(pickerNode, "", cx, controlsY, 13, cc.c3b(220, 220, 225))

        local resultLbl = ui.label(pickerNode, "", cx, display.top - 139, 11,
            cc.c3b(225, 225, 225))
        local searchY = display.top - 111
        ui.mangaPanel(pickerNode, cx - 290, searchY - 18, 350, 36,
            { z = 2, shadowAlpha = 65 })
        local searchInput = ccui.TextField:create()
        searchInput:setTouchEnabled(true)
        searchInput:setTouchAreaEnabled(true)
        searchInput:setTouchSize(cc.size(318, 34))
        searchInput:setSwallowTouches(true)
        searchInput:setFontName(require("app.fonts").BODY_TTF)
        searchInput:setFontSize(15)
        searchInput:setPlaceHolder("Clique aqui e digite o nome...")
        searchInput:setPlaceHolderColor(cc.c4b(105, 105, 105, 255))
        searchInput:setTextColor(cc.c4b(0, 0, 0, 255))
        searchInput:setMaxLengthEnabled(true)
        searchInput:setMaxLength(40)
        searchInput:setAnchorPoint(0, 0.5)
        searchInput:setPosition(cc.p(cx - 274, searchY))
        searchInput:setContentSize(cc.size(318, 34))
        pickerNode:addChild(searchInput, 5)

        local renderPool
        local function applySearch(query)
            activeQuery = tostring(query or ""):gsub("^%s+", ""):gsub("%s+$", "")
            pool = CharacterCollectionService.searchOwned(shared, activeQuery, excludedIds)
            totalPages = math.max(1, math.ceil(#pool / perPage))
            renderPool(1)
        end

        mangaButton(pickerNode, "Buscar", cx + 115, searchY, 100, 34, function()
            ui.playClick()
            applySearch(searchInput:getString())
        end, 6)
        mangaButton(pickerNode, "Limpar", cx + 225, searchY, 100, 34, function()
            ui.playClick()
            searchInput:setString("")
            applySearch("")
        end, 6)

        renderPool = function(p)
            page = math.max(1, math.min(p, totalPages))
            listNode:removeAllChildren()
            resultLbl:setString(#pool .. (#pool == 1 and " personagem livre" or " personagens livres")
                .. (activeQuery ~= "" and (" para '" .. activeQuery .. "'") or ""))
            pageLbl:setString("Página " .. page .. "/" .. totalPages)
            if #pool == 0 then
                local lock = ui.safeSprite("ui_lock.png")
                lock:setPosition(cx, cy + 44)
                ui.fitNode(lock, 38, 54)
                listNode:addChild(lock)
                ui.label(listNode, "Nenhum personagem livre -- recrute mais ou remova alguém do time",
                    cx, cy - 8, 13, cc.c3b(230, 200, 150))
                return
            end
            local first = (page - 1) * perPage + 1
            local last = math.min(page * perPage, #pool)
            for idx = first, last do
                local c = pool[idx]
                local k = idx - first
                local x = cx + ((k % cols) - 1) * 190
                local y = cy + 75 - math.floor(k / cols) * 175
                local btn = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                    :onClicked(function()
                        ui.playClick()
                        Formation.place(shared, pos, c.id)
                        pickerNode:removeFromParent(); pickerNode = nil
                        focusedSlot = nil
                        instructionLabel:setVisible(true)
                        refreshGrid()
                    end)
                ui.fitNode(btn, 158, 140)
                cc.Menu:create(btn):move(x, y):addTo(listNode)
                local pic = ui.safeSprite(c.portrait or "roster_silhouette.png")
                pic:setPosition(x, y + 10); Layout.fitSprite(pic, 136, 108); pic:addTo(listNode)
                ui.label(listNode, ui.compactCharacterName(c), x, y - 61, 13, ui.rarityColor(c.rarityName))
            end
        end

        local prev = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
            :onClicked(function() ui.playClick(); renderPool(page > 1 and page - 1 or totalPages) end)
        prev:setScale(0.4); prev:setRotation(0)
        cc.Menu:create(prev):move(cx - 270, controlsY):addTo(pickerNode)
        local nxt = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
            :onClicked(function() ui.playClick(); renderPool(page < totalPages and page + 1 or 1) end)
        nxt:setScale(0.4); nxt:setRotation(180)
        cc.Menu:create(nxt):move(cx + 270, controlsY):addTo(pickerNode)

        local closeb = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
            :onClicked(function()
                ui.playClick()
                pickerNode:removeFromParent()
                pickerNode = nil
                focusedSlot = nil
                instructionLabel:setVisible(true)
                refreshGrid()
            end)
        cc.Menu:create(closeb):move(display.left + 46, display.top - 28):addTo(pickerNode)

        renderPool(1)
    end

    refreshGrid()

    mangaButton(self, "Abrir Crew", cx, display.bottom + 40, 170, 40, function()
        ui.playClick()
        self:getApp():enterScene("RosterScene")
    end, 40)

    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return FormationScene
