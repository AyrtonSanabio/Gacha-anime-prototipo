local M = {}

-- Faixa compartilhada de regra e premios. As informacoes chegam do dominio de
-- eventos para esta camada nao conhecer valores de economia.
function M.mount(parent, ui, Events, key)
    local data = assert(Events.presentationFor(key), "evento sem apresentacao: " .. tostring(key))
    local width = math.min(display.width - 220, 780)
    local left = display.cx - width / 2
    local bottom = display.top - 151
    ui.mangaPanel(parent, left, bottom, width, 52, { z = 1, shadowAlpha = 70 })
    local rule = ui.label(parent, data.rule, display.cx, bottom + 35, 11, ui.HIFI_BLACK)
    rule:setLocalZOrder(3)
    local prizes = ui.label(parent, "PREMIOS: " .. table.concat(data.prizes, "  |  "),
        display.cx, bottom + 15, 9, cc.c3b(55, 49, 42))
    prizes:setLocalZOrder(3)
    prizes:setDimensions(width - 20, 20)
    prizes:setHorizontalAlignment(cc.TEXT_ALIGNMENT_CENTER)
    return { rule = rule, prizes = prizes }
end

return M
