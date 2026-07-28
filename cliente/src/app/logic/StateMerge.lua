-- Mescla saves com defaults sem ressuscitar elementos removidos de listas.
local M = {}

local function isDenseArray(value)
    if type(value) ~= "table" then return false end
    local length = #value
    if length == 0 then return false end
    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key > length or key % 1 ~= 0 then
            return false
        end
        count = count + 1
    end
    return count == length
end

M.isDenseArray = isDenseArray

function M.deepMerge(defaults, saved)
    if type(defaults) ~= "table" or type(saved) ~= "table" then
        if saved == nil then return defaults end
        return saved
    end

    -- Arrays representam estado completo (formação, personagens possuídos,
    -- flags diárias). Mesclar por índice faria o final do default reaparecer.
    if isDenseArray(defaults) or isDenseArray(saved) then
        return saved
    end

    for key, defaultValue in pairs(defaults) do
        if saved[key] ~= nil then
            defaults[key] = M.deepMerge(defaultValue, saved[key])
        end
    end
    for key, savedValue in pairs(saved) do
        if defaults[key] == nil then defaults[key] = savedValue end
    end
    return defaults
end

return M
