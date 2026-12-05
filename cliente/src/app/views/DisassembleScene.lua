local ActionErrors = require("app.ui.ActionErrors")
local StateService = require("app.services.StateService")

local DisassembleScene = class("DisassembleScene", cc.load("mvc").ViewBase)

-- DESMONTAR personagens (ref. foto "DISASSEMBLE", espec §4): painel esquerdo
-- com até 8 slots de seleção + Seleção Rápida + Desmontar; grade direita com
-- os personagens POSSUÍDOS (check verde nos selecionados, contador X/Y),
-- filtros por estrelas (1-5) e por classe. Devolve 70% do que foi gasto pra
-- upar (Disassemble.lua); quem está na formação não pode ser destruído.

local ui = require("app.ui")
local Layout = require("app.layout")

function DisassembleScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local Dis = require("app.logic.Disassemble")
    local Progression = require("app.logic.Progression")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    ui.background(self, "bg_npc_room.png")
    ui.dim(self, 180)
    ui.topBar(self, 70, "Desmontar")

    local selected = {} -- array de personagens (até 8)
    local starFilter, classFilter = nil, nil
    local currentPage = 1

    local function isSelected(id)
        for i, c in ipairs(selected) do
            if c.id == id then return i end
        end
        return nil
    end

    local function ownedList()
        local out = {}
        for _, id in ipairs(shared.ownedCharacters) do
            local c = CharacterRegistry.identity(id)
            if c
                and (starFilter == nil
                    or Progression.totalStars(shared, c.id, c.stars) == starFilter)
                and (classFilter == nil or c.charType == classFilter) then
                out[#out + 1] = c
            end
        end
        table.sort(out, function(a, b)
            if a.rarityCode ~= b.rarityCode then return a.rarityCode < b.rarityCode end
            return a.id < b.id
        end)
        return out
    end

    ----------------------------------------------------------------
    -- painel ESQUERDO: slots de seleção + botões + resumo do reembolso
    ----------------------------------------------------------------
    local panelX = display.left + W * 0.045
    local panelW = W * 0.36
    local panelH = H * 0.80
    ui.creamPanel(self, panelX, display.bottom + H * 0.06, panelW, panelH)
    ui.label(self, "DESMONTAR", panelX + panelW / 2, display.top - H * 0.17, 17, cc.c3b(70, 45, 10))

    local slotNodes = {}
    local previewLabel = ui.label(self, "", panelX + panelW / 2, display.bottom + H * 0.285, 11, cc.c3b(40, 70, 35))
    local counterLabel -- (declarado aqui; a grade usa também)
    local renderGrid

    local function refreshLeft()
        for _, n in ipairs(slotNodes) do n:removeFromParent() end
        slotNodes = {}
        local SLOT = 64
        for i = 1, Dis.MAX_SLOTS do
            local col = (i - 1) % 4
            local row = math.floor((i - 1) / 4)
            local x = panelX + panelW * 0.16 + col * (panelW * 0.23)
            local y = display.top - H * 0.27 - row * (SLOT + 26)
            local holder = cc.Node:create()
            self:addChild(holder, 3)
            slotNodes[#slotNodes + 1] = holder

            ui.creamPanel(holder, x - SLOT / 2, y - SLOT / 2, SLOT, SLOT)
            local c = selected[i]
            if c then
                local p = ui.safeSprite(c.portrait or "roster_silhouette.png")
                p:setPosition(x, y)
                Layout.fitSprite(p, SLOT - 8, SLOT - 8)
                holder:addChild(p)
                local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
                hit:setOpacity(0)
                hit:setScaleX(SLOT / 130)
                hit:setScaleY(SLOT / 110)
                hit:onClicked(function()
                    ui.playClick()
                    table.remove(selected, i)
                    refreshLeft()
                    renderGrid()
                end)
                cc.Menu:create(hit):move(x, y):addTo(holder)
            else
                ui.label(holder, "+", x, y, 24, cc.c3b(120, 100, 70))
            end
        end

        -- resumo do reembolso total
        local t = { coins = 0, xpPots = 0, shards = 0, stones = 0 }
        for _, c in ipairs(selected) do
            local r = Dis.preview(shared, c)
            t.coins = t.coins + r.coins
            t.xpPots = t.xpPots + r.xpPots
            t.shards = t.shards + r.shards
            t.stones = t.stones + r.stones
        end
        if #selected > 0 then
            previewLabel:setString("devolve: " .. ui.formatAmount(t.coins) .. " moedas · "
                .. t.xpPots .. " potes XP · " .. t.stones .. " pedras · " .. t.shards .. " frag.")
        else
            previewLabel:setString("selecione personagens na grade →")
        end
    end

    -- Seleção Rápida (menor raridade fora da formação)
    local quickBg = cc.LayerColor:create(cc.c4b(212, 170, 40, 245), panelW * 0.44, 40)
    quickBg:setPosition(panelX + panelW * 0.04, display.bottom + H * 0.10)
    self:addChild(quickBg)
    ui.label(self, "Seleção rápida", panelX + panelW * 0.26, display.bottom + H * 0.10 + 20, 13, cc.c3b(60, 42, 8))
    local quickHit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    quickHit:setOpacity(0)
    quickHit:setScaleX(panelW * 0.44 / 130)
    quickHit:setScaleY(0.37)
    quickHit:onClicked(function()
        ui.playClick()
        selected = Dis.quickSelect(shared)
        refreshLeft()
        renderGrid()
    end)
    cc.Menu:create(quickHit):move(panelX + panelW * 0.26, display.bottom + H * 0.10 + 20):addTo(self, 4)

    -- Desmontar (executa)
    local disBg = cc.LayerColor:create(cc.c4b(215, 110, 40, 245), panelW * 0.44, 40)
    disBg:setPosition(panelX + panelW * 0.52, display.bottom + H * 0.10)
    self:addChild(disBg)
    ui.label(self, "Desmontar", panelX + panelW * 0.74, display.bottom + H * 0.10 + 20, 13, cc.c3b(60, 25, 5))
    local disHit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
    disHit:setOpacity(0)
    disHit:setScaleX(panelW * 0.44 / 130)
    disHit:setScaleY(0.37)
    local function executeSelection()
        local ok, res = Dis.execute(shared, selected)
        if not ok then
            ui.toast(self, (res == "save" or res == "operation") and ActionErrors.message(res) or res)
            return
        end
        audio.playSound("sounds/sfx_gear_tier_up.mp3")
        ui.toast(self, res.count .. " desmontado(s): +" .. ui.formatAmount(res.coins) .. " moedas, +"
            .. res.xpPots .. " potes XP, +" .. res.stones .. " pedras, +" .. res.shards .. " frag.",
            { w = 560, duration = 2.6 })
        selected = {}
        refreshLeft()
        renderGrid()
    end
    disHit:onClicked(function()
        ui.playClick()
        if #selected == 0 then
            ui.toast(self, "Selecione ao menos um personagem")
            return
        end
        ui.confirm(self,
            "Desmontar " .. #selected .. " personagem(ns)? A acao e permanente.",
            executeSelection,
            { title = "CONFIRMAR DESMONTAGEM", w = 620 })
    end)
    cc.Menu:create(disHit):move(panelX + panelW * 0.74, display.bottom + H * 0.10 + 20):addTo(self, 4)

    ----------------------------------------------------------------
    -- grade DIREITA: possuídos, check verde nos selecionados, paginação
    ----------------------------------------------------------------
    local gridX0 = display.left + W * 0.46
    ui.creamPanel(self, gridX0 - 14, display.bottom + H * 0.06, W * 0.50, panelH)
    counterLabel = ui.label(self, "", gridX0 + W * 0.23, display.top - H * 0.17, 14, cc.c3b(55, 45, 30))
    local gridNode = cc.Node:create()
    self:addChild(gridNode, 3)
    local COLS, ROWS = 4, 2
    local PAGE = COLS * ROWS

    renderGrid = function()
        gridNode:removeAllChildren()
        local list = ownedList()
        local totalPages = math.max(1, math.ceil(#list / PAGE))
        if currentPage > totalPages then currentPage = totalPages end
        counterLabel:setString(#selected .. " selecionado(s) · " .. #list .. " possuído(s) · pág "
            .. currentPage .. "/" .. totalPages)

        local first = (currentPage - 1) * PAGE + 1
        for i = first, math.min(first + PAGE - 1, #list) do
            local c = list[i]
            local k = i - first
            local col = k % COLS
            local row = math.floor(k / COLS)
            local x = gridX0 + W * 0.055 + col * W * 0.115
            local y = display.top - H * 0.29 - row * H * 0.27
            local inForm = Dis.inFormation(shared, c.id)
            local locked = Dis.isLocked(shared, c.id)

            local cardBg = cc.LayerColor:create(ui.CREAM, 92, 118)
            cardBg:setPosition(x - 46, y - 59)
            gridNode:addChild(cardBg)
            local p = ui.safeSprite(c.portrait or "roster_silhouette.png")
            p:setPosition(x, y + 14)
            Layout.fitSprite(p, 82, 76)
            p:addTo(gridNode)
            if inForm then p:setColor(cc.c3b(110, 110, 120)) end
            local stars = Progression.totalStars(shared, c.id, c.stars)
            for s = 1, math.min(stars, 6) do
                local st = display.newSprite("hud/roster_star_small.png", x - 27 + (s - 1) * 11, y - 34):addTo(gridNode)
                st:setScale(0.45)
            end
            ui.label(gridNode, ui.compactCharacterName(c), x, y - 48, 11, cc.c3b(45, 35, 20))
            if inForm then
                ui.label(gridNode, "EM USO", x, y + 46, 11, cc.c3b(255, 170, 120))
            elseif locked then
                ui.label(gridNode, "PROTEGIDO", x, y + 46, 10, cc.c3b(190, 80, 45))
            elseif isSelected(c.id) then
                local chk = cc.LayerColor:create(cc.c4b(40, 160, 60, 230), 92, 118)
                chk:setPosition(x - 46, y - 59)
                gridNode:addChild(chk)
                ui.label(gridNode, "✓", x, y, 40, cc.c3b(230, 255, 230))
            end

            local bd = cc.DrawNode:create()
            local rc = ui.toC4F(ui.rarityColor(c.rarityName))
            bd:drawRect(cc.p(x - 46, y - 59), cc.p(x + 46, y + 59), ui.INK)
            bd:drawRect(cc.p(x - 45, y - 58), cc.p(x + 45, y + 58), ui.INK)
            bd:drawRect(cc.p(x - 43, y - 56), cc.p(x + 43, y + 56), rc)
            gridNode:addChild(bd)

            local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
            hit:setOpacity(0)
            hit:setScaleX(92 / 130)
            hit:setScaleY(118 / 110)
            hit:onClicked(function()
                ui.playClick()
                if inForm then
                    ui.toast(self, c.name .. " está na formação -- tire da equipe primeiro")
                    return
                end
                if locked then
                    ui.toast(self, c.name .. " esta protegido -- toque no cadeado para liberar")
                    return
                end
                local si = isSelected(c.id)
                if si then
                    table.remove(selected, si)
                elseif #selected < Dis.MAX_SLOTS then
                    selected[#selected + 1] = c
                else
                    ui.toast(self, "Máximo de " .. Dis.MAX_SLOTS .. " por vez")
                    return
                end
                refreshLeft()
                renderGrid()
            end)
            cc.Menu:create(hit):move(x, y):addTo(gridNode)

            local lockBtn = cc.MenuItemImage:create("hud/ui_lock.png", "hud/ui_lock.png")
            ui.fitNode(lockBtn, 18, 25)
            lockBtn:setOpacity(locked and 255 or 70)
            lockBtn:onClicked(function()
                ui.playClick()
                shared.characterLocks = shared.characterLocks or {}
                shared.characterLocks[c.id] = not locked or nil
                local selectedIndex = isSelected(c.id)
                if selectedIndex then table.remove(selected, selectedIndex) end
                StateService.commit(shared)
                refreshLeft()
                renderGrid()
            end)
            cc.Menu:create(lockBtn):move(x + 32, y + 43):addTo(gridNode, 8)
        end
    end

    -- setas de página
    for _, def in ipairs({ { dx = -1, x = gridX0 + W * 0.01 }, { dx = 1, x = gridX0 + W * 0.475 } }) do
        ui.circleBackdrop(self, def.x, cy - H * 0.02, 22,
            cc.c4f(0.03, 0.03, 0.04, 0.9), cc.c4f(1, 0.82, 0, 0.92), 3)
        local arrow = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        arrow:setScale(0.4)
        arrow:setRotation(def.dx == 1 and 180 or 0)
        arrow:onClicked(function()
            ui.playClick()
            currentPage = currentPage + def.dx
            if currentPage < 1 then currentPage = 1 end
            renderGrid()
        end)
        cc.Menu:create(arrow):move(def.x, cy - H * 0.02):addTo(self, 4)
    end

    ----------------------------------------------------------------
    -- filtros: estrelas (1-6) + classes (5) + limpar
    ----------------------------------------------------------------
    local filterY = display.bottom + H * 0.105
    ui.label(self, "filtro:", gridX0 + W * 0.015, filterY, 11, ui.INK_TEXT, "left")
    for s = 1, Progression.MAX_STARS do
        local x = gridX0 + W * 0.07 + (s - 1) * 34
        local sb = cc.MenuItemImage:create("hud/roster_star_small.png", "hud/roster_star_small.png")
        sb:onClicked(function()
            ui.playClick()
            starFilter = (starFilter == s) and nil or s
            currentPage = 1
            renderGrid()
        end)
        cc.Menu:create(sb):move(x, filterY):addTo(self, 4)
        ui.label(self, tostring(s), x, filterY - 16, 11, ui.INK_TEXT)
    end
    for i, cl in ipairs(CharacterRegistry.classes()) do
        local x = gridX0 + W * 0.25 + (i - 1) * 42
        ui.circleBackdrop(self, x, filterY, 15,
            cc.c4f(0.07, 0.07, 0.08, 0.94), cc.c4f(0.15, 0.15, 0.17, 1), 3)
        local cb = cc.MenuItemImage:create("hud/" .. cl.icon, "hud/" .. cl.icon)
        cb:setScale(0.85)
        cb:onClicked(function()
            ui.playClick()
            classFilter = (classFilter == cl.key) and nil or cl.key
            currentPage = 1
            renderGrid()
            ui.toast(self, classFilter and ("Filtro: " .. cl.label) or "Filtro de classe removido")
        end)
        cc.Menu:create(cb):move(x, filterY):addTo(self, 4)
    end

    refreshLeft()
    renderGrid()

    ui.backButton(self, function() self:getApp():enterScene("RosterScene") end)
end

return DisassembleScene
