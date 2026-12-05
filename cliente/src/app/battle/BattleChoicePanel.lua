local ui = require("app.ui")
local Theme = require("app.ui.Theme")
local M = {}

-- Um unico modal por escolha; o bloqueador impede toques vazarem para o palco.
function M.show(parent, opts)
    local root = cc.Node:create()
    parent:addChild(root, ui.LAYER.MODAL)
    local blocker = cc.LayerColor:create(cc.c4b(5, 7, 12, 205), display.width, display.height)
    blocker:setPosition(display.left, display.bottom)
    blocker:onTouch(function() return true end)
    root:addChild(blocker)
    local w = math.min(620, display.width - 40)
    local h = math.min(360, display.height - 40)
    local x, y = display.cx - w / 2, display.cy - h / 2
    ui.creamPanel(root, x, y, w, h, 1)
    ui.titleLabel(root, opts.title, display.cx, y + h - 32, 22, ui.HIFI_BLACK):setLocalZOrder(3)
    local textHeight = h - 198 - 52 * math.max(0, #(opts.options or {}) - 1)
    local scroll = ccui.ScrollView:create()
    scroll:setDirection(ccui.ScrollViewDir.vertical)
    scroll:setContentSize(cc.size(w - 48, textHeight))
    scroll:setPosition(x + 24, y + h - 68 - textHeight)
    scroll:setBounceEnabled(false)
    root:addChild(scroll, 3)
    local text = ui.label(scroll, opts.message or "", 0, 0, 17, ui.INK_TEXT, "left")
    text:setAnchorPoint(0, 1)
    text:setDimensions(w - 56, 0)
    local innerHeight = math.max(textHeight, text:getContentSize().height + 16)
    scroll:setInnerContainerSize(cc.size(w - 48, innerHeight))
    text:setPosition(0, innerHeight - 4)
    scroll:jumpToTop()
    if innerHeight > textHeight then
        ui.label(root, "ARRASTE O TEXTO PARA LER MAIS", display.cx,
            y + h - 52, Theme.font.caption, ui.INK_TEXT):setLocalZOrder(3)
    end
    local closed = false
    local function close()
        if closed then return false end
        closed = true
        root:removeFromParent()
        return true
    end
    for index, option in ipairs(opts.options or {}) do
        ui.actionButton(root, option.text, display.cx, y + 52 + (#opts.options - index + 1) * 52,
            w - Theme.spacing.large * 2, Theme.control.height, function()
                if close() and option.run then option.run() end
            end, { z = 4, secondary = option.secondary, size = 15 })
    end
    ui.actionButton(root, opts.cancelText or "VOLTAR", display.cx, y + 30, 180, Theme.control.height,
        function() if close() and opts.onCancel then opts.onCancel() end end,
        { z = 4, secondary = true, size = 14 })
    return { close = close }
end

return M
