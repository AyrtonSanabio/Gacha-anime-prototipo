--[[
Missions.lua

Missões diárias: objetivos que avançam com os contadores reais de
events.taskProgress (batalhas/recrutas/stamina/baús), resgatáveis 1x, e que
RESETAM quando a data real muda. O mesmo reset zera também o progresso das
questlines diárias (Quests.lua), que compartilham os mesmos contadores.

Fonte dos contadores (já incrementados no jogo):
  battlesFought  <- BattleScene (fim de batalha)
  recruitsDone   <- RecruitScene (pull x1/x10)
  energySpent    <- MainScene (botão Fight)
  itemsOpened    <- InventoryScene (abrir baú)
]]

local M = {}

-- reseta contadores/resgates diários (missões + questlines) na virada do dia
function M.ensureDay(shared)
    local today = os.date("%Y-%m-%d")
    if shared.missions.date ~= today then
        shared.missions.date = today
        shared.events.taskProgress = { battlesFought = 0, recruitsDone = 0, energySpent = 0, itemsOpened = 0 }
        shared.events.taskClaimed = { false, false, false, false }
        shared.quests.lineClaimed = {}
        shared.save()
    end
end

-- 4 missões diárias (a ordem casa com events.taskClaimed[1..4])
M.DAILY = {
    { text = "Complete 3 batalhas", key = "battlesFought", goal = 3,   reward = { kind = "coin",    amount = 5000, label = "5.000 moedas" } },
    { text = "Recrute 1 vez",       key = "recruitsDone",  goal = 1,   reward = { kind = "diamond", amount = 10,   label = "10 diamantes" } },
    { text = "Gaste 100 stamina",   key = "energySpent",   goal = 100, reward = { kind = "coin",    amount = 4000, label = "4.000 moedas" } },
    { text = "Abra 1 baú",          key = "itemsOpened",   goal = 1,   reward = { kind = "coin",    amount = 3000, label = "3.000 moedas" } },
}

function M.progress(shared, key)
    return shared.events.taskProgress[key] or 0
end

function M.isDone(shared, mission)
    return M.progress(shared, mission.key) >= mission.goal
end

function M.isClaimed(shared, i)
    return shared.events.taskClaimed[i] == true
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "ensureDay")
return M
