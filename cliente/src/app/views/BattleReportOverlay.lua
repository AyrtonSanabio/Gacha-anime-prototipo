local BattleReportOverlay = {}

local COLORS = {
    panel = cc.c4b(15, 19, 28, 250),
    panelBorder = cc.c4b(245, 194, 20, 255),
    row = cc.c4b(29, 35, 48, 244),
    rowAlt = cc.c4b(23, 28, 39, 244),
    barBack = cc.c4b(7, 10, 16, 235),
    dealt = cc.c4b(238, 83, 61, 255),
    received = cc.c4b(65, 168, 214, 255),
    life = cc.c3b(94, 220, 132),
    cream = cc.c3b(244, 239, 224),
    muted = cc.c3b(184, 193, 208),
}

local function formatNumber(value)
    local text = tostring(math.max(0, math.floor(value or 0)))
    while true do
        local replaced, count = text:gsub("^(%-?%d+)(%d%d%d)", "%1.%2")
        text = replaced
        if count == 0 then break end
    end
    return text
end

local function addRect(parent, x, y, w, h, color, z)
    local rect = cc.LayerColor:create(color, math.max(1, w), math.max(1, h))
    rect:setPosition(x, y)
    parent:addChild(rect, z or 0)
    return rect
end

local function addMetric(parent, ui, label, value, maximum, x, y, width, color)
    ui.label(parent, label, x, y + 7, 9, COLORS.muted, "left"):setLocalZOrder(4)
    local barX = x + 66
    local barWidth = math.max(60, width - 132)
    addRect(parent, barX, y + 3, barWidth, 7, COLORS.barBack, 2)
    local fill = addRect(parent, barX, y + 3,
        math.max(1, barWidth * math.min(1, value / math.max(1, maximum))), 7, color, 3)
    fill:setVisible(value > 0)
    ui.label(parent, formatNumber(value), x + width, y + 7, 10, COLORS.cream, "right")
        :setLocalZOrder(4)
end

local function addPortrait(parent, ui, entry, x, y, size)
    addRect(parent, x, y, size, size, cc.c4b(6, 8, 12, 255), 2)
    local clip = ui.rectClip(parent, x + 2, y + 2, size - 4, size - 4, 3)
    local portrait = ui.safeSprite(entry.portrait or "roster_silhouette.png")
    local content = portrait:getContentSize()
    local scale = math.max((size - 4) / math.max(1, content.width),
        (size - 4) / math.max(1, content.height))
    portrait:setAnchorPoint(0.5, 1)
    portrait:setScale(scale)
    portrait:setPosition((size - 4) / 2, size - 2)
    clip:addChild(portrait)
end

local function addEntry(parent, ui, entry, index, x, y, width, height, maximum)
    addRect(parent, x, y, width, height,
        index % 2 == 0 and COLORS.rowAlt or COLORS.row, 1)
    local portraitSize = math.min(42, height - 8)
    addPortrait(parent, ui, entry, x + 5, y + (height - portraitSize) / 2,
        portraitSize)

    local textX = x + portraitSize + 13
    local metricX = textX + 90
    local metricWidth = width - (metricX - x) - 8
    local displayName = ui.compactCharacterName(entry) or entry.name
    ui.titleLabel(parent, displayName, textX, y + height - 16, 11, COLORS.cream, "left")
        :setLocalZOrder(4)
    ui.label(parent, "VIDA " .. formatNumber(entry.remainingHp) .. "/"
        .. formatNumber(entry.maxHp), textX, y + 14, 9, COLORS.life, "left")
        :setLocalZOrder(4)
    addMetric(parent, ui, "CAUSADO", entry.damageDealt, maximum,
        metricX, y + height - 24, metricWidth, COLORS.dealt)
    addMetric(parent, ui, "RECEBIDO", entry.damageReceived, maximum,
        metricX, y + 7, metricWidth, COLORS.received)
end

local function addTeamColumn(parent, ui, title, entries, x, topY, width, rowHeight, maximum,
    titleColor)
    ui.titleLabel(parent, title, x, topY + 18, 15, titleColor, "left"):setLocalZOrder(4)
    for index, entry in ipairs(entries or {}) do
        addEntry(parent, ui, entry, index, x, topY - index * rowHeight,
            width, rowHeight - 4, maximum)
    end
end

function BattleReportOverlay.show(scene, ui, options)
    options = options or {}
    local W, H, cx, cy = display.width, display.height, display.cx, display.cy
    local root = cc.Node:create()
    scene:addChild(root, 300)

    addRect(root, display.left, display.bottom, W, H, cc.c4b(3, 5, 10, 232), 0)
    local panelW = math.min(W - 30, 1040)
    local panelH = math.min(H - 24, 620)
    local panelX, panelY = cx - panelW / 2, cy - panelH / 2
    addRect(root, panelX - 3, panelY - 3, panelW + 6, panelH + 6,
        COLORS.panelBorder, 1)
    addRect(root, panelX, panelY, panelW, panelH, COLORS.panel, 2)

    local victory = options.playerWon == true
    ui.titleLabel(root, victory and "VITORIA" or "DERROTA", cx,
        panelY + panelH - 29, 29,
        victory and cc.c3b(255, 211, 74) or cc.c3b(240, 91, 81)):setLocalZOrder(4)
    ui.label(root, "RELATORIO DE COMBATE", cx, panelY + panelH - 54, 12,
        COLORS.muted):setLocalZOrder(4)

    local reward = tostring(options.resultText or "")
    ui.label(root, reward, cx, panelY + 35, 12, COLORS.cream):setLocalZOrder(4)

    local report = options.report or { player = {}, enemy = {}, maxValue = 1 }
    local gap = 18
    local colWidth = (panelW - 46 - gap) / 2
    local leftX = panelX + 14
    local rightX = leftX + colWidth + gap
    local listTop = panelY + panelH - 92
    local listBottom = panelY + 75
    local rowHeight = math.max(50, math.min(61, (listTop - listBottom) / 6))
    addTeamColumn(root, ui, "SUA EQUIPE", report.player, leftX, listTop,
        colWidth, rowHeight, report.maxValue or 1, cc.c3b(112, 190, 255))
    addTeamColumn(root, ui, "EQUIPE INIMIGA", report.enemy, rightX, listTop,
        colWidth, rowHeight, report.maxValue or 1, cc.c3b(255, 132, 118))

    local buttonW, buttonH = 164, 34
    addRect(root, cx - buttonW / 2, panelY + 12, buttonW, buttonH,
        cc.c4b(245, 194, 20, 255), 4)
    local buttonLabel = cc.Label:createWithSystemFont("CONTINUAR", "Arial", 14)
    buttonLabel:setColor(cc.c3b(22, 22, 24))
    local button = cc.MenuItemLabel:create(buttonLabel):onClicked(function()
        ui.playClick()
        if options.onContinue then options.onContinue() end
    end)
    cc.Menu:create(button):move(cx, panelY + 29):addTo(root, 5)
    return root
end

return BattleReportOverlay
