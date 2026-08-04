local M = {}

M.SLOTS = { "basic", "charged", "ultimate", "passive" }
M.FALLBACKS = {
    basic = "type_atk.png",
    charged = "status_combo.png",
    ultimate = "type_skill.png",
    passive = "roster_star_small.png",
}

function M.path(characterId, slot)
    assert(M.FALLBACKS[slot], "slot de habilidade desconhecido: " .. tostring(slot))
    return string.format("skills/%d_%s.png", assert(tonumber(characterId)), slot)
end

function M.fallback(slot)
    return assert(M.FALLBACKS[slot], "slot de habilidade desconhecido: " .. tostring(slot))
end

return M
