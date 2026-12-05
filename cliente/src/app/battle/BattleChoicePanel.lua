local ui = require("app.ui")
local Theme = require("app.ui.Theme")
local Layout = require("app.logic.BattleChoiceLayout")
local M = {}

-- Um unico modal por escolha; o bloqueador impede toques vazarem para o palco.
function M.show(parent, opts)
    local options = opts.options or {}
    local layout = Layout.calculate({ width = display.width, height = display.height,
        cx = display.cx, cy = display.cy }, #options)
    local root = cc.Node:create()
    parent:addChild(root, ui.LAYER.MODAL)
    local blocker = cc.LayerColor:create(cc.c4b(5, 7, 12, 205), display.width, display.height)
    blocker:setPosition(display.left, display.bottom)
    blocker:onTouch(function() return true end)
    root:addChild(blocker)
    local panel, body = layout.panel, layout.body
    ui.creamPanel(root, panel.x, panel.y, panel.w, panel.h, 1)
    local title = ui.titleLabel(root, opts.title, layout.title.x, layout.title.top,
        Theme.font.title, ui.HIFI_BLACK)
    title:setAnchorPoint(0.5, 1)
    title:setDimensions(layout.title.w, 0)
    title:setHorizontalAlignment(cc.TEXT_ALIGNMENT_CENTER)
    title:setScale(math.min(1, layout.title.h / math.max(1, title:getContentSize().height)))
    title:setLocalZOrder(3)
    local textHeight = body.h
    local scroll = ccui.ScrollView:create()
    scroll:setDirection(ccui.ScrollViewDir.vertical)
    scroll:setContentSize(cc.size(body.w, textHeight))
    scroll:setPosition(body.x, body.y)
    scroll:setBounceEnabled(false)
    root:addChild(scroll, 3)
    local text = ui.label(scroll, opts.message or "", 0, 0, Theme.font.body, ui.INK_TEXT, "left")
    text:setAnchorPoint(0, 1)
    text:setDimensions(body.w - Theme.spacing.small, 0)
    local innerHeight = math.max(textHeight, text:getContentSize().height + 16)
    scroll:setInnerContainerSize(cc.size(body.w, innerHeight))
    text:setPosition(0, innerHeight - 4)
    scroll:jumpToTop()
    if innerHeight > textHeight then
        ui.label(root, "ARRASTE O TEXTO PARA LER MAIS", layout.hint.x,
            layout.hint.y, Theme.font.caption, ui.INK_TEXT):setLocalZOrder(3)
    end
    local closed = false
    local function close()
        if closed then return false end
        closed = true
        root:removeFromParent()
        return true
    end
    for index, option in ipairs(options) do
        local bounds = layout.options[index]
        ui.actionButton(root, option.text, bounds.x, bounds.y, bounds.w, bounds.h, function()
                if close() and option.run then option.run() end
            end, { z = 4, secondary = option.secondary, size = 15 })
    end
    local cancel = layout.cancel
    ui.actionButton(root, opts.cancelText or "VOLTAR", cancel.x, cancel.y, cancel.w, cancel.h,
        function() if close() and opts.onCancel then opts.onCancel() end end,
        { z = 4, secondary = true, size = 14 })
    return { close = close }
end

return M
