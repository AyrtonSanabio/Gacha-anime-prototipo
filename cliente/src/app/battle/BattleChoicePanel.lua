local ui = require("app.ui")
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
    local text = ui.label(root, opts.message or "", x + 24, y + h - 68, 17, ui.INK_TEXT, "left")
    text:setAnchorPoint(0, 1)
    text:setDimensions(w - 48, h - 198 - 52 * math.max(0, #(opts.options or {}) - 1))
    text:setLocalZOrder(3)
    local closed = false
    local function close()
        if closed then return false end
        closed = true
        root:removeFromParent()
        return true
    end
    for index, option in ipairs(opts.options or {}) do
        ui.actionButton(root, option.text, display.cx, y + 52 + (#opts.options - index + 1) * 52,
            w - 48, 44, function()
                if close() and option.run then option.run() end
            end, { z = 4, secondary = option.secondary, size = 15 })
    end
    ui.actionButton(root, opts.cancelText or "VOLTAR", display.cx, y + 30, 180, 40,
        function() if close() and opts.onCancel then opts.onCancel() end end,
        { z = 4, secondary = true, size = 14 })
    return { close = close }
end

return M
