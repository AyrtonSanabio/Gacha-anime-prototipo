local StateService = require("app.services.StateService")
local ExploreScene = class("ExploreScene", cc.load("mvc").ViewBase)

-- Adventure: hub visual com opcoes verticais e caixa de dialogo.
-- A exploracao diaria foi mantida como uma das opcoes.

local ui = require("app.ui")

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

function ExploreScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").sectionTrack("adventure"), true)

    local CharacterData = require("app.logic.CharacterData")
    local shared = require("app.shared_state")
    local Progression = require("app.logic.Progression")
    local Formation = require("app.logic.Formation")
    local AdventureExplore = require("app.logic.AdventureExplore")
    local W, H = display.width, display.height
    local cx = display.cx

    ui.background(self, "bg_adventure_hub_ilhas.png")
    ui.dim(self, 155)
    ui.topBar(self, 76, "Adventure")

    AdventureExplore.ensureDay(shared)
    local FREE = AdventureExplore.FREE_PER_DAY
    local PAID_COST = AdventureExplore.EXTRA_COST
    local function freeText()
        return math.max(0, FREE - shared.explore.searchesUsed) .. "/" .. FREE .. " grátis"
    end
    local exploreSubLabel

    local guide = ui.plantFigure(self, "skin_ready_092.png", display.left + 116, display.bottom + 8, H * 0.36, { maxWidth = W * 0.20 })
    guide:setLocalZOrder(10)

    local dialogX, dialogY, dialogW, dialogH = display.left + 230, display.bottom + 44, W * 0.58, 78
    rect(self, dialogX, dialogY, dialogW, dialogH, ui.CREAM, 8)
    outline(self, dialogX, dialogY, dialogW, dialogH, cc.c4f(0.04, 0.04, 0.05, 1), 9)
    rect(self, dialogX + 18, dialogY + dialogH - 14, 122, 20, cc.c4b(16, 18, 26, 245), 10)
    ui.label(self, "Naruto", dialogX + 30, dialogY + dialogH - 4, 11, cc.c3b(255, 226, 130), "left"):setLocalZOrder(11)
    ui.label(self, "O mapa abriu. Para onde seguimos agora?", dialogX + 32, dialogY + 37, 15, cc.c3b(45, 42, 42), "left"):setLocalZOrder(11)

    local function doSearch(confirmedPaid)
        local ready, reason = Formation.validateForBattle(shared, CharacterData)
        if not ready then ui.toast(self, reason, { w = 520 }); return end
        local ok, why = AdventureExplore.begin(shared, confirmedPaid)
        if not ok then
            if why == "confirm" then
                ui.confirm(self, "Gastar " .. PAID_COST .. " diamantes nesta expedicao?",
                    function() doSearch(true) end)
            elseif why == "currency" then
                ui.toast(self, "Diamantes insuficientes")
            else
                ui.toast(self, "Ja existe uma expedicao em andamento")
            end
            return
        end
        local power = Progression.teamPower(shared, shared.formation.selectedIds)
        shared.pendingBattle = {
            mode = "explore",
            returnScene = "ExploreScene",
            enemy = { targetPower = AdventureExplore.targetPower(shared, power) },
        }
        StateService.commit(shared)
        self:getApp():enterScene("BattleScene")
    end

    local cards = {
        { title = "Campanha", icon = "icon_adventure.png", scene = "CampaignScene", active = true },
        { title = "Explorar", icon = "icon_adventure.png", action = doSearch, active = true, sub = freeText() },
    }

    -- O grupo inteiro fica centrado na viewport; antes, 62% da largura
    -- deslocava visualmente todos os cards para a direita.
    local x = cx
    local startY = display.top - H * 0.24
    local cardW, cardH = math.min(430, W * 0.46), 64
    local stepY = 72
    for i, c in ipairs(cards) do
        local y = startY - (i - 1) * stepY
        local node = cc.Node:create()
        node:setPosition(x, y)
        node:setRotation(0)
        node:setScale(1.0)
        self:addChild(node, 12 + i)
        local cardFrame = ui.safeSprite("ui_button_premium_wide.png")
        local csz = cardFrame:getContentSize()
        cardFrame:setScaleX(cardW / csz.width)
        cardFrame:setScaleY(cardH / csz.height)
        cardFrame:setPosition(0, 0)
        if not c.active then cardFrame:setColor(cc.c3b(92, 96, 112)) end
        node:addChild(cardFrame, 1)
        local ic = ui.safeSprite(c.icon)
        ic:setPosition(-cardW / 2 + 42, 2)
        ic:setScale(math.min(42 / ic:getContentSize().width, 42 / ic:getContentSize().height))
        if not c.active then ic:setColor(cc.c3b(75, 78, 88)) end
        node:addChild(ic, 3)
        ui.label(node, c.title, -cardW / 2 + 88, 12, 17,
            c.active and cc.c3b(30, 28, 25) or cc.c3b(48, 50, 56), "left"):setLocalZOrder(5)
        local subLabel = ui.label(node, c.sub or (c.active and "Abrir" or "Em breve"),
            -cardW / 2 + 88, -12, 11, cc.c3b(62, 64, 70), "left")
        subLabel:setLocalZOrder(5)
        if c.title == "Explorar" then exploreSubLabel = subLabel end

        local hit = cc.MenuItemImage:create("hud/roster_card_frame.png", "hud/roster_card_frame.png")
        hit:setOpacity(0)
        hit:setScaleX(cardW / 130)
        hit:setScaleY(cardH / 110)
        hit:onClicked(function()
            ui.playClick()
            if c.action then c.action()
            elseif c.scene then self:getApp():enterScene(c.scene)
            else ui.toast(self, "Em breve") end
        end)
        cc.Menu:create(hit):move(x, y):addTo(self, 40)
    end

    ui.label(self, "Busca paga: " .. PAID_COST .. " diamantes depois das gratis", cx, display.bottom + 18, 11, cc.c3b(232, 232, 226))
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return ExploreScene
