-- RNG da partida; nunca troca math.random global para executar uma batalha.
local M={}
function M.get(subject)
    local battle=subject and (subject._battle or subject)
    return battle and battle.random or math.random
end
function M.draw(subject,...) return M.get(subject)(...) end
return M
