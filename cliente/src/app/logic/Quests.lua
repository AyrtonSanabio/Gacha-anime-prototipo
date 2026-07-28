--[[
Quests.lua

Questlines diárias: cada linha é uma SEQUÊNCIA de passos. O passo atual é o
primeiro ainda não concluído (derivado dos contadores de events.taskProgress,
os mesmos das missões). Ao concluir todos os passos, libera a recompensa final,
resgatável 1x. Progresso reseta por data junto com as missões (Missions.ensureDay).

Referência: o jogo-fonte organiza objetivos encadeados na categoria `activity`;
aqui é uma versão enxuta de questline diária pra dar o primeiro esqueleto do
sistema, calibrada pra economia do protótipo.
]]

local M = {}

M.LINES = {
    {
        id = "rotina",
        name = "Rotina do Pirata",
        finalReward = { kind = "diamond", amount = 30, label = "30 diamantes" },
        steps = {
            { text = "Recrute 1 personagem", key = "recruitsDone",  goal = 1 },
            { text = "Vença 2 batalhas",     key = "battlesFought", goal = 2 },
            { text = "Gaste 60 stamina",     key = "energySpent",   goal = 60 },
        },
    },
    {
        id = "explorador",
        name = "Explorador",
        finalReward = { kind = "coin", amount = 15000, label = "15.000 moedas" },
        steps = {
            { text = "Abra 2 baús",      key = "itemsOpened",   goal = 2 },
            { text = "Vença 3 batalhas", key = "battlesFought", goal = 3 },
        },
    },
}

function M.getLine(id)
    for _, l in ipairs(M.LINES) do
        if l.id == id then return l end
    end
end

-- índice do passo atual (1-based) = primeiro passo não concluído; se todos
-- concluídos, devolve #steps + 1
function M.currentStep(shared, line)
    local prog = shared.events.taskProgress
    for i, st in ipairs(line.steps) do
        if (prog[st.key] or 0) < st.goal then return i end
    end
    return #line.steps + 1
end

function M.isComplete(shared, line)
    return M.currentStep(shared, line) > #line.steps
end

function M.isClaimed(shared, line)
    return shared.quests.lineClaimed[line.id] == true
end

-- resgata a recompensa final (só se completa e não resgatada). Não credita
-- aqui -- devolve (ok, reward) pra a cena aplicar via Events.applyReward.
function M.claim(shared, line)
    if not M.isComplete(shared, line) or M.isClaimed(shared, line) then
        return false
    end
    shared.quests.lineClaimed[line.id] = true
    return true, line.finalReward
end

return M
