
local RankingScene = class("RankingScene", cc.load("mvc").ViewBase)
local ui = require("app.ui")

-- Tela de ranking, acessível pelo ícone Ranking da coluna lateral do HUD.
-- Leaderboard genérico (posição + nome + poder), sem dados reais de backend
-- (mockado).

local function label(parent, text, x, y, size, color)
    return ui.label(parent, text, x, y, size or 18,
        color or cc.c3b(255, 255, 255))
end

local function icon(parent, file, x, y, scale)
    local s = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then s:setScale(scale) end
    return s
end

local function playClick()
    audio.playSound("sounds/btn_click.mp3")
end

function RankingScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)
    local CharacterData = require("app.logic.CharacterData")
    local Progression = require("app.logic.Progression")
    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    local bg = display.newSprite("hud/bg_ranking_crossover.png"):addTo(self)
    bg:setPosition(cx, cy)
    local bgSize = bg:getContentSize()
    bg:setScaleX(W / bgSize.width)
    bg:setScaleY(H / bgSize.height)
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 150), W, H)
    dim:setPosition(display.left, display.bottom)
    self:addChild(dim)

    ui.topBar(self, 90, "RANKING")
    icon(self, "op_ranking.png", display.right - 90, display.top - 28, 0.5)

    -- Poder dinamico da tripulacao ativa, sem nivel fixo ou valor ficticio.
    local function computePlayerPower()
        return Progression.teamPower(shared, shared.formation.selectedIds)
    end

    local playerPower = computePlayerPower()
    -- nomes 100% genéricos (versão anterior usava "Kizaru_TOP"/"Zoro_Fan",
    -- nomes de personagens licenciados disfarçados de username de fã --
    -- viola a regra do projeto mesmo em estilo "conta fã")
    local rivalFactors = {
        { name = "StormBlade_TOP", factor = 5.2 },
        { name = "NovaHunterYTB",  factor = 4.8 },
        { name = "IronFang_Fan",   factor = 4.3 },
        { name = "Growth_Guy",     factor = 0.9 },
    }
    local players = { { name = "SAM_S331 (você)", power = playerPower, isPlayer = true } }
    for _, r in ipairs(rivalFactors) do
        table.insert(players, { name = r.name, power = playerPower * r.factor, isPlayer = false })
    end
    table.sort(players, function(a, b) return a.power > b.power end)

    local rowH = 62
    local outerH = (#players - 1) * rowH + 74
    local panelY = cy - outerH / 2
    local topY = panelY + outerH - 37
    ui.creamPanel(self, cx - 372, panelY, 744, outerH)
    local tableHeader = cc.LayerColor:create(cc.c4b(18, 19, 22, 255), 720, 34)
    tableHeader:setPosition(cx - 360, panelY + outerH - 34)
    self:addChild(tableHeader, 2)
    label(self, "POS.", cx - 330, panelY + outerH - 17, 10, cc.c3b(190, 190, 188)):setLocalZOrder(3)
    label(self, "CAPITAO", cx - 240, panelY + outerH - 17, 10, cc.c3b(190, 190, 188)):setLocalZOrder(3)
    label(self, "PODER", cx + 260, panelY + outerH - 17, 10, cc.c3b(190, 190, 188)):setLocalZOrder(3)
    local rankColor = { [1] = cc.c3b(255, 215, 60), [2] = cc.c3b(210, 210, 220), [3] = cc.c3b(210, 150, 90) }
    -- selos reais de 1/2/3 lugar (dump PiratesOfNewWorld) no lugar do "#1"/
    -- "#2"/"#3" em texto puro -- do 4º em diante continua só texto
    local RANK_BADGE = { [1] = "rank_badge_1.png", [2] = "rank_badge_2.png", [3] = "rank_badge_3.png" }
    for i, p in ipairs(players) do
        local y = topY - 18 - (i - 1) * rowH
        local row = cc.LayerColor:create(p.isPlayer and cc.c4b(117, 89, 20, 230)
            or cc.c4b(30, 31, 34, 238), 720, 50)
        row:setPosition(cx - 360, y - 25)
        self:addChild(row)
        if RANK_BADGE[i] then
            icon(self, RANK_BADGE[i], cx - 330, y, 0.35)
        else
            label(self, "#" .. i, cx - 330, y, 18, rankColor[i] or cc.c3b(200, 200, 200))
        end
        label(self, p.name, cx - 240, y, 15, p.isPlayer and cc.c3b(255, 230, 160) or cc.c3b(255, 255, 255))
        label(self, CharacterData.formatPower(p.power), cx + 260, y, 14, cc.c3b(180, 200, 255))
    end

    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return RankingScene
