--[[
BattleFacing.lua

Normaliza a direcao da arte antes de montar os dois times. O contrato visual da
batalha e simples: jogador olha para a direita; inimigo olha para a esquerda.
Como algumas artes-fonte ja vieram olhando para a esquerda, espelhar todo
inimigo sem considerar a fonte produzia personagens de costas para a luta.
]]

local M = {}

-- IDs com perfil claramente voltado para a esquerda na auditoria visual do
-- roster. Artes frontais ficam no padrao "right", pois o espelhamento nelas nao
-- muda a leitura. Novas excecoes entram apenas aqui, sem contaminar a view.
M.SOURCE_FACES_LEFT = {
    [21] = true,       -- Sanji (arte classica de perfil)
    [65] = true,       -- Sanji (retrato recortado)
    [74] = true,       -- Sanji (retrato de terno)
    [11001] = true,    -- Sasuke (chamas)
    [11026] = true,    -- Ninja das Nuvens 2
    [11027] = true,    -- Jiraiya Senin
    [11070] = true,    -- Chunin Comum 10
    [11071] = true,    -- Chunin Comum 11
    [20112] = true,    -- Sasuke (Muay Thai)
    [20027] = true,    -- Goku (Kamehameha)
    [20057] = true,    -- Luffy (Monge)
    [20066] = true,    -- Luffy (Oriental)
}

-- Algumas folhas de animacao foram geradas numa direcao diferente da arte
-- estatica do roster. A excecao precisa ficar separada: usar SOURCE_FACES_LEFT
-- nos quadros fazia o Sasuke Muay Thai virar de costas durante o golpe.
M.ANIMATION_SOURCE_FACES_LEFT = {
    [20112] = false,   -- Sasuke (Muay Thai): quadros de ataque ja olham a direita
}

function M.sourceFacesLeft(unit)
    local explicit = unit and (unit.sourceFacing or unit.facing)
    if explicit == "left" then return true end
    if explicit == "right" then return false end
    return M.SOURCE_FACES_LEFT[tonumber(unit and unit.id)] == true
end

function M.shouldMirror(unit, enemy)
    -- sourceLeft XOR enemy: corrige a fonte para o jogador e inverte o resultado
    -- para o inimigo. Resultado final: jogador -> direita; inimigo -> esquerda.
    return M.sourceFacesLeft(unit) ~= (enemy == true)
end

function M.animationSourceFacesLeft(unit)
    local explicit = unit and (unit.animationSourceFacing or unit.animationFacing)
    if explicit == "left" then return true end
    if explicit == "right" then return false end
    local override = M.ANIMATION_SOURCE_FACES_LEFT[tonumber(unit and unit.id)]
    if override ~= nil then return override end
    return M.sourceFacesLeft(unit)
end

function M.shouldMirrorAnimation(unit, enemy)
    return M.animationSourceFacesLeft(unit) ~= (enemy == true)
end

return M
