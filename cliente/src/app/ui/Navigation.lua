-- Elementos compartilhados de navegacao e moldura de cena.
local M = {}
local Layout = require("app.layout")
local GeneratedArt = require("app.ui.GeneratedArt")

function M.background(scene, file)
    local width, height = display.width, display.height
    local background = display.newSprite("hud/" .. file):addTo(scene)
    background:setPosition(display.cx, display.cy)
    local size = background:getContentSize()
    background:setScaleX(width / size.width)
    background:setScaleY(height / size.height)
    return background
end

function M.dim(scene, alpha)
    local layer = cc.LayerColor:create(cc.c4b(5, 8, 15, alpha or 150),
        display.width, display.height)
    layer:setPosition(display.left, display.bottom)
    scene:addChild(layer)
    return layer
end

function M.pageTurnTransition(duration, backwards)
    return "PAGETURN", duration or 0.46, backwards or false
end

function M.enterPageScene(scene, sceneName, backwards)
    local transition, time, more = M.pageTurnTransition(nil, backwards)
    return scene:getApp():enterScene(sceneName, transition, time, more)
end

function M.topBar(ui, scene, heightPx, titleText)
    local width = display.width
    local barHeight = heightPx or 90
    local topBar = GeneratedArt.panel(scene,"UI_PANEL_TOPBAR",display.left,
        display.top-barHeight,width,barHeight,0)
    if not topBar then
        topBar = display.newSprite("hud/bar_top_gradient.png")
        topBar:setAnchorPoint(0.5, 1)
        topBar:setPosition(display.cx, display.top)
        local size = topBar:getContentSize()
        topBar:setScaleX(width / size.width)
        topBar:setScaleY(barHeight / size.height)
        topBar:setFlippedY(true)
        scene:addChild(topBar)
    end
    local accentY
    if titleText then
        local titleY = display.top - math.min(30, barHeight * 0.34)
        local shadow = ui.titleLabel(scene, titleText, display.cx + 2, titleY - 2,
            28, ui.HIFI_BLACK)
        shadow:setOpacity(210)
        shadow:setLocalZOrder(2)
        local title = ui.titleLabel(scene, titleText, display.cx, titleY, 28,
            ui.HIFI_YELLOW)
        title:setLocalZOrder(3)

        local accentWidth = math.min(width * 0.18, 180)
        accentY = titleY - 25
        local line = cc.DrawNode:create()
        line:drawSegment(cc.p(display.cx - accentWidth, accentY),
            cc.p(display.cx + accentWidth, accentY), 1.2,
            cc.c4f(1, 0.82, 0, 0.82))
        line:drawSegment(cc.p(display.cx - accentWidth - 18, accentY),
            cc.p(display.cx - accentWidth - 5, accentY), 2.2,
            cc.c4f(1, 1, 1, 0.72))
        line:drawSegment(cc.p(display.cx + accentWidth + 5, accentY),
            cc.p(display.cx + accentWidth + 18, accentY), 2.2,
            cc.c4f(1, 1, 1, 0.72))
        scene:addChild(line, 2)
    end
    local metrics = {
        height = barHeight,
        accentY = accentY or (display.top - barHeight),
    }
    metrics.contentY = Layout.topBarContentY(metrics.accentY)
    scene.uiTopBarLayout = metrics
    return topBar, metrics
end

function M.backButton(ui, scene, onClick)
    local x, y = display.left + 42, display.top - 34
    local glyph = GeneratedArt.sprite("NAV_BACK")
    if glyph then
        local size=glyph:getContentSize()
        glyph:setScale(44/math.max(size.width,size.height))
    else
        glyph = cc.DrawNode:create()
        glyph:drawDot(cc.p(0, 0), 27, cc.c4f(0.02, 0.025, 0.035, 0.78))
        glyph:drawCircle(cc.p(0, 0), 26, 0, 48, false, cc.c4f(0.96, 0.96, 0.96, 0.96))
        glyph:drawSegment(cc.p(8, 0), cc.p(-8, 0), 2.2, cc.c4f(1, 1, 1, 1))
        glyph:drawSegment(cc.p(-8, 0), cc.p(1, 9), 2.2, cc.c4f(1, 1, 1, 1))
        glyph:drawSegment(cc.p(-8, 0), cc.p(1, -9), 2.2, cc.c4f(1, 1, 1, 1))
        glyph:drawSegment(cc.p(-17, -19), cc.p(17, -19), 1.4,
            cc.c4f(1, 0.82, 0, 0.88))
    end
    glyph:setPosition(x, y)
    scene:addChild(glyph, 90)

    local button = cc.MenuItemImage:create("hud/roster_card_frame.png",
        "hud/roster_card_frame.png")
    button:setOpacity(0)
    button:setScaleX(56 / 130)
    button:setScaleY(56 / 110)
    button:onClicked(function()
        ui.playClick()
        if onClick then onClick() else scene:getApp():enterScene("MainScene") end
    end)
    cc.Menu:create(button):move(x, y):addTo(scene, 91)
    return button
end

return M
