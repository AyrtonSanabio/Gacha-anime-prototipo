-- Tokens compartilhados. Lua puro para validar tamanhos e contraste sem janela.
local M = {}
M.spacing = { xs = 4, small = 8, medium = 16, large = 24 }
M.font = { body = 17, button = 14, caption = 13, title = 22 }
M.control = { height = 44, compactHeight = 32, padding = 12, border = 2 }
M.colors = {
    paper = { 250, 248, 240 }, ink = { 24, 24, 28 }, gold = { 255, 208, 0 },
    danger = { 167, 38, 42 }, white = { 255, 255, 255 },
    disabled = { 193, 191, 184 }, muted = { 63, 62, 58 },
}

function M.button(opts)
    opts = opts or {}
    local c = M.colors
    local disabled = opts.enabled == false
    local fill = disabled and c.disabled or opts.danger and c.danger
        or opts.secondary and c.ink or c.paper
    return {
        fill = fill, pressed = (opts.secondary or opts.danger) and fill or c.gold,
        pressedBorder = c.gold, border = c.ink,
        text = disabled and c.muted or (opts.secondary or opts.danger) and c.white or c.ink,
        pressedText = c.ink, size = opts.size or M.font.button,
        height = M.control.height, padding = M.control.padding,
    }
end

return M
