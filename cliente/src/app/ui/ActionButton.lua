local Fonts = require("app.fonts")
local Theme = require("app.ui.Theme")
local GeneratedArt = require("app.ui.GeneratedArt")
local M = {}

local function face(width, height, fill, border)
    local sprite = cc.Sprite:create()
    sprite:setContentSize(cc.size(width, height))
    local draw = cc.DrawNode:create()
    draw:drawSolidRect(cc.p(0, 0), cc.p(width, height), cc.c4f(fill[1]/255, fill[2]/255, fill[3]/255, 1))
    draw:drawRect(cc.p(1, 1), cc.p(width-1, height-1), cc.c4f(border[1]/255, border[2]/255, border[3]/255, 1))
    draw:drawRect(cc.p(2, 2), cc.p(width-2, height-2), cc.c4f(border[1]/255, border[2]/255, border[3]/255, 1))
    sprite:addChild(draw)
    return sprite
end

function M.create(ui, parent, text, x, y, w, h, onClick, opts)
    opts = opts or {}
    local style = Theme.button({ secondary = opts.secondary, danger = opts.danger, size = opts.size })
    w, h = w or 180, h or style.height
    local button
    local generated = false
    if opts.asset then
        -- Compatibilidade para controles que pedem arte especifica.
        button = cc.MenuItemImage:create("hud/" .. opts.asset, "hud/" .. opts.asset)
        ui.fitNode(button, w, h)
    else
        local family=opts.danger and "DANGER" or opts.secondary and "SECONDARY" or "PRIMARY"
        local normal,pressed,disabledFace=GeneratedArt.button(family,w,h,opts.selected)
        if normal then
            button=cc.MenuItemSprite:create(normal,pressed,disabledFace)
            generated=true
        else
            local disabled = Theme.button({ enabled = false })
            button = cc.MenuItemSprite:create(face(w, h, style.fill, style.border),
                face(w, h, style.pressed, style.pressedBorder), face(w, h, disabled.fill, disabled.border))
        end
    end
    if opts.tint then button:setColor(opts.tint) end
    local label = Fonts.createBodyLabel(string.upper(text or ""), style.size, true)
    label:setPosition(x, y)
    local color = opts.textColor or (generated and cc.c3b(24,24,28))
        or cc.c3b(style.text[1], style.text[2], style.text[3])
    label:setColor(color)
    local size = label:getContentSize()
    label:setScale(math.min(1, (w - style.padding * 2) / math.max(1, size.width),
        (h - 8) / math.max(1, size.height)))
    local enabled = opts.enabled ~= false
    if not enabled then
        local disabled = Theme.button({ enabled = false })
        label:setColor(cc.c3b(disabled.text[1], disabled.text[2], disabled.text[3]))
    end
    button:setEnabled(enabled)
    button:onClicked(function()
        if not enabled then return end
        ui.playClick()
        if onClick then onClick() end
    end)
    cc.Menu:create(button):move(x, y):addTo(parent, opts.z or 5)
    parent:addChild(label, (opts.z or 5) + 1)
    local handle = {}
    function handle.setEnabled(value)
        enabled = value == true
        button:setEnabled(enabled)
        local current = Theme.button({ enabled = enabled, secondary = opts.secondary, danger = opts.danger })
        label:setColor(enabled and color or cc.c3b(current.text[1], current.text[2], current.text[3]))
    end
    return button, label, handle
end

return M
