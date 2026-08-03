local results = {}
local function test(name, fn)
    local ok, err = pcall(fn)
    if not ok then error(name .. ": " .. tostring(err)) end
    results[#results + 1] = name
end

local CharacterData = require("app.logic.CharacterData")
local CharacterRegistry = require("app.characters.CharacterRegistry")
local ITEMS = require("app.items")
local ArtBounds = require("app.logic.art_bounds")
local Skills = require("app.logic.Skills")

