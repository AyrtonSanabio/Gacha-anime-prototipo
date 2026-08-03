-- Presentation data for offer icons whose source art is monochromatic.
-- Keep this table engine-independent so Shop and Belly Market share one source.
local M = {}

M.ICON_TINTS = {
    ["artifact_001.png"] = { 150, 226, 174 },
    ["artifact_010.png"] = { 154, 198, 246 },
    ["icon_gift_box.png"] = { 246, 194, 72 },
}

function M.iconTint(file)
    return M.ICON_TINTS[file]
end

return M
