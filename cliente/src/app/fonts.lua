local M = {}

M.PRIMARY_TTF = "fonts/FZYiHei-M20S.ttf"
M.PRIMARY_NAME = "FZMeiHei-M07 / FangZheng MeiHei GBK"
M.BODY_TTF = "fonts/BarlowCondensed-Regular.ttf"
M.BODY_SEMIBOLD_TTF = "fonts/BarlowCondensed-SemiBold.ttf"

local installed = false
local originalCreateWithSystemFont = nil

local function usePrimaryFont(fontName)
    if fontName == nil or fontName == "" then return false end
    local lowered = string.lower(tostring(fontName))
    return lowered == "arial" or lowered == "arial-boldmt"
end

function M.createLabel(text, size)
    local ok, label = pcall(function()
        return cc.Label:createWithTTF(tostring(text or ""), M.PRIMARY_TTF, size or 18)
    end)
    if ok and label then return label end
    return originalCreateWithSystemFont(cc.Label, tostring(text or ""), "Arial", size or 18)
end

function M.createBodyLabel(text, size, semibold)
    local font = semibold and M.BODY_SEMIBOLD_TTF or M.BODY_TTF
    local requestedSize = size or 18
    local scaledSize = requestedSize <= 18 and math.max(12, requestedSize * 1.16) or requestedSize
    local renderedSize = math.floor(scaledSize + 0.5)
    local ok, label = pcall(function()
        return cc.Label:createWithTTF(tostring(text or ""), font, renderedSize)
    end)
    if ok and label then return label end
    return originalCreateWithSystemFont(cc.Label, tostring(text or ""), "Arial", renderedSize)
end

function M.install()
    if installed then return end
    installed = true

    originalCreateWithSystemFont = cc.Label.createWithSystemFont
    cc.Label._codexOriginalCreateWithSystemFont = originalCreateWithSystemFont

    cc.Label.createWithSystemFont = function(self, text, fontName, fontSize, ...)
        if usePrimaryFont(fontName) then
            local ok, label = pcall(function()
                return cc.Label:createWithTTF(tostring(text or ""), M.PRIMARY_TTF, fontSize or 18)
            end)
            if ok and label then return label end
        end
        return originalCreateWithSystemFont(self, text, fontName, fontSize, ...)
    end

    if display then
        display.DEFAULT_TTF_FONT = M.PRIMARY_TTF
    end
end

return M
