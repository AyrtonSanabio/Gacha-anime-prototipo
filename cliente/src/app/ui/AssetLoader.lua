-- Carregamento defensivo de imagens da HUD.
local M = {}

local function pngComplete(fullpath)
    local file = io.open(fullpath, "rb")
    if not file then return false end
    local size = file:seek("end")
    if not size or size < 33 then file:close(); return false end
    local count = math.min(size, 64)
    file:seek("set", size - count)
    local tail = file:read(count)
    file:close()
    return tail ~= nil and tail:find("IEND", 1, true) ~= nil
end

function M.assetUsable(file)
    local fileUtils = cc.FileUtils:getInstance()
    local relative = "hud/" .. tostring(file or "")
    if not fileUtils:isFileExist(relative) then return false, "ausente" end
    if relative:lower():match("%.png$")
        and not pngComplete(fileUtils:fullPathForFilename(relative)) then
        return false, "corrompido"
    end
    return true
end

function M.fileExists(file)
    return M.assetUsable(file)
end

function M.safeSprite(file, fallback)
    fallback = fallback or "roster_silhouette.png"
    local ok, reason = M.assetUsable(file)
    if not ok then
        print("[ui] asset '" .. tostring(file) .. "' " .. tostring(reason)
            .. " -> usando " .. fallback)
    end
    return display.newSprite("hud/" .. (ok and file or fallback)), ok
end

function M.safeSetTexture(sprite, file, fallback)
    fallback = fallback or "roster_silhouette.png"
    local ok = M.assetUsable(file)
    sprite:setTexture("hud/" .. (ok and file or fallback))
    return ok
end

return M
