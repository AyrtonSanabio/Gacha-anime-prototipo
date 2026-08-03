
local BondsScene = class("BondsScene", cc.load("mvc").ViewBase)

-- Vínculos (羁绊): possua todos os membros de um vínculo pra ativar o bônus
-- de atributo (Bonds.lua). Lista com membros (marcados se possuídos) + bônus.

local ui = require("app.ui")

function BondsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local shared = require("app.shared_state")
    local Bonds = require("app.logic.Bonds")
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local CharacterCollection = require("app.services.CharacterCollectionService")

    local cx, cy = display.cx, display.cy
    ui.background(self, "bg_home.png")
    ui.dim(self, 155)
    ui.topBar(self, 90, "Vínculos")
    ui.sectionBand(self, cx - 280, display.top - 68, 560,
        "Coleções completas: " .. Bonds.activeCount(shared))

    local function memberName(id)
        local c = CharacterRegistry.identity(id)
        local nm = c and c.name or ("#" .. id)
        return (CharacterCollection.isOwned(shared, id) and "[x] " or "[ ] ") .. nm
    end
    local function bonusText(b)
        local parts = {}
        if b.bonus.atk then parts[#parts + 1] = "ATK+" .. b.bonus.atk end
        if b.bonus.def then parts[#parts + 1] = "DEF+" .. b.bonus.def end
        if b.bonus.hp then parts[#parts + 1] = "HP+" .. b.bonus.hp end
        return table.concat(parts, "   ")
    end

    local perPage = 5
    local totalPages = math.max(1, math.ceil(#Bonds.BONDS / perPage))
    local page = 1
    local listNode = cc.Node:create()
    self:addChild(listNode)
    local pageLbl = ui.label(self, "", cx, display.bottom + 40, 12, cc.c3b(200, 200, 210))

    local function render(p)
        page = math.max(1, math.min(p, totalPages))
        listNode:removeAllChildren()
        pageLbl:setString("Página " .. page .. "/" .. totalPages)
        local first = (page - 1) * perPage + 1
        local last = math.min(page * perPage, #Bonds.BONDS)
        local y0 = display.top - 95
        for i = first, last do
            local b = Bonds.BONDS[i]
            local active = Bonds.isActive(shared, b)
            local rowY = y0 - (i - first) * 76
            ui.mangaPanel(listNode, cx - 280, rowY - 58, 560, 72,
                { z = 1, shadowAlpha = 65 })
            local stateStrip = cc.LayerColor:create(active and cc.c4b(42, 168, 86, 255)
                or cc.c4b(110, 110, 110, 255), 6, 64)
            stateStrip:setPosition(cx - 276, rowY - 54)
            listNode:addChild(stateStrip, 3)
            ui.label(listNode, b.name, cx - 265, rowY - 12, 15,
                cc.c3b(60, 42, 8), "left")
            ui.label(listNode, active and "ATIVO" or "inativo", cx + 245, rowY - 12, 12,
                active and cc.c3b(38, 110, 58) or cc.c3b(80, 76, 68), "right")
            local names = {}
            for _, id in ipairs(b.members) do names[#names + 1] = memberName(id) end
            ui.label(listNode, table.concat(names, "    "), cx - 265, rowY - 32, 11, cc.c3b(70, 62, 45), "left")
            ui.label(listNode, "Bônus: " .. bonusText(b), cx - 265, rowY - 48, 11, cc.c3b(96, 66, 12), "left")
        end
    end

    local prev = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function() ui.playClick(); render(page > 1 and page - 1 or totalPages) end)
    ui.mangaPanel(self, cx - 198, display.bottom + 18, 396, 44,
        { z = 0, shadowAlpha = 72 })
    prev:setScale(0.4); prev:setRotation(0)
    cc.Menu:create(prev):move(cx - 150, display.bottom + 40):addTo(self)
    local nxt = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function() ui.playClick(); render(page < totalPages and page + 1 or 1) end)
    nxt:setScale(0.4); nxt:setRotation(180)
    cc.Menu:create(nxt):move(cx + 150, display.bottom + 40):addTo(self)

    render(1)
    ui.backButton(self, function() self:getApp():enterScene("RosterScene") end)
end

return BondsScene
