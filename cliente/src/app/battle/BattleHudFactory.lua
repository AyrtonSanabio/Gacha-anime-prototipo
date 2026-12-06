local ui = require("app.ui")
local GeneratedArt = require("app.ui.GeneratedArt")
local M = {}

function M.textButton(parent, text, x, y, width, z, onClick, opts)
    opts = opts or {}
    opts.z = z
    local label
    local button
    button, label = ui.actionButton(parent, text, x, y, width, 44,
        function() onClick(label) end, opts)
    return label
end

function M.formatNumber(value)
    local text = tostring(math.max(0, math.floor(value or 0)))
    while true do
        local formatted, count = text:gsub("^(%-?%d+)(%d%d%d)", "%1.%2")
        text = formatted
        if count == 0 then break end
    end
    return text
end

function M.footGlow(parent, radius, color, z)
    local wrap = cc.Node:create()
    wrap:setScaleY(0.30)
    wrap:setVisible(false)
    parent:addChild(wrap, z or 1)
    local ring = cc.DrawNode:create()
    ring:drawDot(cc.p(0, 0), radius, cc.c4f(color[1], color[2], color[3], 0.18))
    ring:drawCircle(cc.p(0, 0), radius, 0, 44, false,
        cc.c4f(color[1], color[2], color[3], 0.95))
    ring:drawCircle(cc.p(0, 0), radius * 0.70, 0, 44, false,
        cc.c4f(color[1], color[2], color[3], 0.42))
    wrap:addChild(ring)
    wrap.ring = ring
    return wrap
end

function M.setGlow(glow, enabled, period, amount)
    if glow:isVisible() == enabled then return end
    glow:setVisible(enabled)
    glow.ring:stopAllActions()
    glow.ring:setScale(1)
    if not enabled then return end
    glow.ring:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.EaseSineInOut:create(cc.ScaleTo:create(period, amount)),
        cc.EaseSineInOut:create(cc.ScaleTo:create(period, 1.0)))))
end

function M.targetArrow(parent, y, size)
    size = size or 12
    local arrow = GeneratedArt.fittedSprite("UI_MARKER_TARGET_ARROW",2*size,2*size)
    if not arrow then
        arrow = cc.DrawNode:create()
        arrow:drawPolygon({
            cc.p(-size, size * 0.9), cc.p(size, size * 0.9), cc.p(0, -size * 0.55),
        }, 3, cc.c4f(1, 0.55, 0.10, 0.92), 1.5, cc.c4f(1, 0.86, 0.45, 1))
    end
    arrow:setPosition(0, y)
    arrow:setVisible(false)
    parent:addChild(arrow, 12)
    return arrow
end

return M
