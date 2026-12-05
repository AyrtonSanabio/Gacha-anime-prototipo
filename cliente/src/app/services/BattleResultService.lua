-- Recompensas e persistencia do fim de UMA batalha, sem dependencia de cenas.
local StateService = require("app.services.StateService")
local PlayerStatistics = require("app.logic.PlayerStatistics")
local Progression = require("app.logic.Progression")
local Config = require("app.logic.BattleConfig")
local M = {}
M.__index = M

function M.new() return setmetatable({}, M) end

function M:finish(shared, pending, playerChars, playerWon, round, reportSnapshot)
    if self.result then return self.result end
    pending = pending or {}
    local resultText
    if pending.mode == "tower" then
        local towerResult = require("app.logic.TrialTower").resolveBattle(shared, playerWon)
        if towerResult.won then
            resultText = "Andar " .. towerResult.floor .. " concluido | +"
                .. towerResult.coin .. " moedas"
            if towerResult.diamondBonus > 0 then
                resultText = resultText .. " | +" .. towerResult.diamondBonus .. " diamantes"
            end
            if towerResult.blessing then resultText = resultText .. " | novo poder liberado" end
        else
            resultText = "A escalada parou no andar " .. towerResult.floor
        end
    elseif pending.mode == "explore" then
        resultText = require("app.logic.AdventureExplore")
            .resolveBattle(shared, playerWon).message
    elseif pending.mode == "arena" then
        local Arena = require("app.logic.Arena")
        local ok, arenaResult = Arena.resolveBattle(shared, pending.arena, playerWon, nil, true)
        if ok and arenaResult.won then
            resultText = "+" .. arenaResult.coin .. " moedas | rank melhorou " .. arenaResult.rankChange
        elseif ok then
            resultText = "Rank caiu " .. arenaResult.rankChange .. " posicoes"
        else
            resultText = "Limite diario da Arena atingido"
        end
    elseif pending.mode == "friend" then
        resultText = playerWon and ("Vitoria amistosa contra " .. (pending.friendName or "amigo"))
            or ("Derrota amistosa contra " .. (pending.friendName or "amigo"))
    elseif playerWon and pending.mode == "campaign" and pending.stageId then
        local reward, firstClear = require("app.logic.Campaign").completeStage(shared, pending.stageId, true)
        if firstClear and reward then
            resultText = "+" .. reward.coin .. " moedas | +" .. reward.xp .. " XP por personagem"
            if reward.diamond then resultText = resultText .. " | +" .. reward.diamond .. " diamantes" end
        else
            resultText = "Replay concluido: sem novas recompensas"
        end
    elseif playerWon then
        local coinReward = Config.quickRewards.coinBase + round * Config.quickRewards.coinPerRound
        local xpReward = Config.quickRewards.xpBase + round * Config.quickRewards.xpPerRound
        StateService.addCurrency(shared, "coin", coinReward)
        for _, character in ipairs(playerChars) do
            Progression.addXp(shared, character.id, xpReward)
        end
        resultText = "+" .. coinReward .. " moedas | +" .. xpReward .. " XP por personagem"
    else
        resultText = "Ajuste a formacao ou fortaleca a equipe."
    end
    PlayerStatistics.recordBattle(shared, reportSnapshot, playerWon, round)
    shared.events = shared.events or {}
    shared.events.taskProgress = shared.events.taskProgress or {}
    shared.events.taskProgress.battlesFought = (shared.events.taskProgress.battlesFought or 0) + 1
    StateService.commit(shared)
    self.result = { resultText = resultText, report = reportSnapshot,
        playerWon = playerWon, nextScene = pending.returnScene or "MainScene" }
    return self.result
end

return M
