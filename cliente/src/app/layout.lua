local M = {}

M.MARGIN = 32
M.GAP = 24
M.TOP_H = 64
M.BOTTOM_H = 92
M.TOP_BAR_CONTENT_GAP = 16

function M.topBarContentY(accentY)
    return accentY - M.TOP_BAR_CONTENT_GAP
end

function M.screen()
    return {
        W = display.width,
        H = display.height,
        left = display.left,
        right = display.right,
        top = display.top,
        bottom = display.bottom,
        cx = display.cx,
        cy = display.cy,
    }
end

function M.safeArea()
    local s = M.screen()
    return {
        left = s.left + M.MARGIN,
        right = s.right - M.MARGIN,
        top = s.top - M.MARGIN,
        bottom = s.bottom + M.MARGIN,
        width = s.W - M.MARGIN * 2,
        height = s.H - M.MARGIN * 2,
    }
end

function M.contentArea()
    local s = M.screen()
    return {
        left = s.left + M.MARGIN,
        right = s.right - M.MARGIN,
        top = s.top - M.TOP_H,
        bottom = s.bottom + M.BOTTOM_H,
        width = s.W - M.MARGIN * 2,
        height = s.H - M.TOP_H - M.BOTTOM_H,
    }
end

function M.scaleFor(sprite, target, mode)
    local sz = sprite:getContentSize()
    local basis
    if mode == "height" then
        basis = sz.height
    elseif mode == "width" then
        basis = sz.width
    else
        basis = math.max(sz.width, sz.height)
    end
    if basis <= 0 then return 1 end
    return target / basis
end

function M.fitSprite(sprite, targetW, targetH, mode)
    local sz = sprite:getContentSize()
    if sz.width <= 0 or sz.height <= 0 then return 1 end
    local scale
    if mode == "cover" then
        scale = math.max(targetW / sz.width, targetH / sz.height)
    else
        scale = math.min(targetW / sz.width, targetH / sz.height)
    end
    sprite:setScale(scale)
    return scale
end

function M.grid(left, right, top, cardW, cardH, cols, rows, gapX, gapY)
    gapX = gapX or 16
    gapY = gapY or 20
    local width = right - left
    if not cols then
        cols = math.max(1, math.floor((width + gapX) / (cardW + gapX)))
    end
    local usedW = cols * cardW + (cols - 1) * gapX
    local startX = left + (width - usedW) / 2 + cardW / 2
    return {
        left = left,
        right = right,
        top = top,
        cardW = cardW,
        cardH = cardH,
        cols = cols,
        rows = rows,
        gapX = gapX,
        gapY = gapY,
        startX = startX,
        startY = top - cardH / 2,
        width = width,
        usedW = usedW,
    }
end

function M.gridPos(grid, index)
    local col = (index - 1) % grid.cols
    local row = math.floor((index - 1) / grid.cols)
    return grid.startX + col * (grid.cardW + grid.gapX),
        grid.startY - row * (grid.cardH + grid.gapY),
        col,
        row
end

function M.centeredRow(centerX, count, spacing)
    return centerX - spacing * (count - 1) / 2
end

return M
