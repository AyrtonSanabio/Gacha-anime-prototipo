-- Resumo visual puro. Considera TODOS os estados antes de limitar os chips.
local M = {}

local function priority(effect)
    if effect.key == "stun" or effect.key == "control" then return 1 end
    if effect.key == "silence" then return 2 end
    if effect.polarity == "negative" then return 3 end
    return 4
end

function M.summarize(effects, limit)
    local out = { visible = {}, hiddenCount = 0, negativeCount = 0, positiveCount = 0,
        stunned = false, silenced = false }
    local ranked = {}
    for index, effect in ipairs(effects or {}) do
        if effect.polarity == "negative" then out.negativeCount = out.negativeCount + 1
        else out.positiveCount = out.positiveCount + 1 end
        out.stunned = out.stunned or effect.key == "stun" or effect.key == "control"
        out.silenced = out.silenced or effect.key == "silence"
        ranked[#ranked + 1] = { effect = effect, priority = priority(effect), order = index }
    end
    table.sort(ranked, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return a.order < b.order
    end)
    local count = math.min(#ranked, math.max(0, math.floor(limit or 4)))
    for index = 1, count do out.visible[index] = ranked[index].effect end
    out.hiddenCount = #ranked - count
    return out
end

return M
