-- Rollback do grafo de tabelas, preservando referencias e aliases dos consumidores.
-- Efeitos externos devem passar pelo commit; callbacks nao fazem I/O proprio.
local M = {}
local function snapshot(root)
    local saved = {}
    local function visit(node)
        if type(node) ~= "table" or saved[node] then return end
        local entry = { values = {}, meta = getmetatable(node) }
        saved[node] = entry
        for key, value in pairs(node) do
            entry.values[key] = value
            visit(key); visit(value)
        end
    end
    visit(root)
    return function()
        for node, entry in pairs(saved) do
            for key in pairs(node) do rawset(node, key, nil) end
            for key, value in pairs(entry.values) do rawset(node, key, value) end
            if getmetatable(node) ~= entry.meta then setmetatable(node, entry.meta) end
        end
    end
end

function M.run(state, mutate, commit, options)
    assert(type(state) == "table" and type(mutate) == "function", "transacao invalida")
    local rollback = snapshot(state)
    local save = state.save
    local requested = false
    -- Saves intermediarios e transacoes aninhadas so chegam ao disco no final.
    state.save = function() requested = true; return true end
    local ok, result, extra = pcall(mutate, state)
    state.save = save
    if not ok then rollback(); error(result, 2) end
    if result == false then rollback(); return false, extra end
    if options and options.onlyRequested and not requested then return true, result, extra end
    local committed, accepted, reason = pcall(commit, state)
    if not committed then rollback(); error(accepted, 2) end
    if accepted == false then rollback(); return false, reason end
    return true, result, extra
end

return M
