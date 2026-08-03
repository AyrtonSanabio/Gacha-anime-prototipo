local ui = require("app.ui")

local M = {}

M.DEFINITIONS = {
    coin = { icon = "op_coin.png", label = "Moedas" },
    diamond = { icon = "op_diamond.png", label = "Diamantes" },
    energy = { icon = "op_energy.png", label = "Stamina" },
    food = { icon = "food_01.png", label = "Comida" },
}

function M.create(parent, shared, options)
    options = options or {}
    local keys = options.keys or { "coin", "diamond" }
    local itemWidth = options.itemWidth or 108
    local right = options.right or (display.right - 22)
    local y = options.y or (display.top - 29)
    local color = options.color or cc.c3b(238, 238, 242)
    local labels = {}

    for index, key in ipairs(keys) do
        local definition = assert(M.DEFINITIONS[key], "recurso visual desconhecido: " .. tostring(key))
        local x = right - (#keys - index) * itemWidth
        ui.icon(parent, definition.icon, x - 68, y, options.iconScale or 0.42)
        labels[key] = ui.label(parent, "", x - 50, y, options.fontSize or 14,
            color, "left", "semibold")
    end

    local strip = {}
    function strip.refresh()
        for _, key in ipairs(keys) do
            labels[key]:setString(ui.formatAmount(shared.playerCurrency[key] or 0))
        end
    end
    strip.refresh()
    return strip
end

return M
