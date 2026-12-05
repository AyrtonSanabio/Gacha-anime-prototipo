-- Geometria dos modais em coordenadas logicas, verificavel sem renderer.
local Theme = require("app.ui.Theme")
local M = {}

function M.calculate(screen, optionCount)
    assert(optionCount >= 0 and optionCount <= 2, "modal suporta de zero a duas acoes")
    local margin = math.min(Theme.spacing.large, screen.width * .05, screen.height * .05)
    local w, h = math.min(680, screen.width - margin * 2), math.min(440, screen.height - margin * 2)
    local cx = screen.cx or (screen.left or 0) + screen.width / 2
    local cy = screen.cy or (screen.bottom or 0) + screen.height / 2
    local x, y = cx - w / 2, cy - h / 2
    local compact = h < 360
    local padding = compact and Theme.spacing.medium or Theme.spacing.large
    local buttonH = compact and Theme.control.compactHeight or Theme.control.height
    local gap = Theme.spacing.small
    local cancelY = y + Theme.spacing.small + buttonH / 2
    local titleHeight = compact and 28 or 52
    local titleTop = y + h - padding
    local hintY = titleTop - titleHeight - 10
    local bodyTop = hintY - 16
    local bodyBottom = cancelY + optionCount * (buttonH + gap) + buttonH / 2 + padding
    assert(bodyTop > bodyBottom and w > padding * 2, "area logica insuficiente para o modal")
    local out = {
        panel = { x = x, y = y, w = w, h = h },
        title = { x = cx, top = titleTop, w = w - padding * 2, h = titleHeight },
        hint = { x = cx, y = hintY },
        body = { x = x + padding, y = bodyBottom, w = w - padding * 2, h = bodyTop - bodyBottom },
        cancel = { x = cx, y = cancelY, w = math.min(180, w - padding * 2), h = buttonH },
        options = {},
    }
    for index = 1, optionCount do
        out.options[index] = { x = cx, y = cancelY + (optionCount - index + 1) * (buttonH + gap),
            w = w - padding * 2, h = buttonH }
    end
    return out
end

return M
