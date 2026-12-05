--[[
Campaign.lua

Lógica do modo Campanha (protótipo). Achata os capítulos de campaign_data.lua
numa sequência global de fases (1..N) pra progressão linear de desbloqueio,
guarda quais fases foram limpas e credita recompensa ÚNICA por fase (limpar de
novo não farma nada -- seguro pra economia).

Estado (shared.campaign): { cleared = { [stageId]=true }, unlockedIndex = n }.
Batalha: a cena seta shared.pendingBattle e entra na BattleScene, que lê o
inimigo/dificuldade dali e, na vitória, chama Campaign.completeStage.
]]

local M = {}

M.CHAPTERS = require("app.logic.campaign_data")
local BackgroundData = require("app.logic.CampaignBackgroundData")

function M.backgroundForIndex(index)
    assert(#BackgroundData.POOL > 0, "CampaignBackgroundData.POOL nao pode ficar vazio")
    index = math.max(1, math.floor(tonumber(index) or 1))
    return BackgroundData.POOL[((index - 1) % #BackgroundData.POOL) + 1]
end

function M.backgroundFor(entry)
    return M.backgroundForIndex(entry and entry.globalIndex or 1)
end

-- ============================================================
-- Achatamento em sequência global de fases
-- ============================================================
local _flat
function M.flatStages()
    if _flat then return _flat end
    _flat = {}
    for ci, ch in ipairs(M.CHAPTERS) do
        for si, st in ipairs(ch.stages) do
            _flat[#_flat + 1] = { chapter = ch, chapterIndex = ci, stageIndex = si,
                stage = st, globalIndex = #_flat + 1 }
        end
    end
    return _flat
end

function M.stageByIndex(idx)
    return M.flatStages()[idx]
end

function M.indexOfStage(stageId)
    for _, e in ipairs(M.flatStages()) do
        if e.stage.id == stageId then return e.globalIndex end
    end
end

function M.count()
    return #M.flatStages()
end

-- ============================================================
-- Estado
-- ============================================================
function M.ensure(shared)
    shared.campaign = shared.campaign or { cleared = {}, unlockedIndex = 1 }
    shared.campaign.cleared = shared.campaign.cleared or {}
    shared.campaign.unlockedIndex = shared.campaign.unlockedIndex or 1
    return shared.campaign
end

function M.isCleared(shared, stageId)
    return M.ensure(shared).cleared[stageId] == true
end

function M.isUnlocked(shared, globalIndex)
    return globalIndex <= M.ensure(shared).unlockedIndex
end

function M.currentIndex(shared)
    return math.min(M.ensure(shared).unlockedIndex, M.count())
end

function M.progressPct(shared)
    local cleared = 0
    for _ in pairs(M.ensure(shared).cleared) do cleared = cleared + 1 end
    return M.count() > 0 and cleared / M.count() or 0
end

-- ============================================================
-- Vilão / inimigo da fase
-- ============================================================
function M.villainOf(stage)
    if not stage.villainId then return nil end
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    return CharacterRegistry.identity(stage.villainId)
end

-- Dificuldade relativa mantida para telemetria e apresentacao. A batalha usa
-- stage.power como poder absoluto da equipe inimiga, sem copiar os atributos
-- atuais do jogador.
function M.difficultyFor(entry)
    local d = 0.6 + 0.10 * (entry.stageIndex - 1) + 0.20 * (entry.chapterIndex - 1)
    if entry.stage.boss then d = d + 0.25 end
    return d
end

-- dados pra montar a batalha (a BattleScene lê de shared.pendingBattle):
-- dificuldade + arte/tipo do vilão (chefe) ou inimigo genérico. NÃO fixa stats
-- absolutos -- a BattleScene escala HP/ATK/DEF do inimigo separadamente.
function M.battleSetupFor(entry)
    local stage = entry.stage
    local villain = M.villainOf(stage)
    return {
        difficulty = M.difficultyFor(entry),
        targetPower = stage.power,
        id = villain and villain.id or nil,
        name = stage.boss and (stage.name) or ("Inimigo " .. (stage.id or "?")),
        type = villain and villain.charType or "atk",
        portrait = villain and villain.portrait,
        fullbody = villain and villain.fullbody,
        rarityName = villain and villain.rarityName,
        critRate = stage.boss and 0.12 or 0.05,
        boss = stage.boss or false,
    }
end

-- ============================================================
-- Recompensa (ÚNICA por fase, creditada só na 1ª limpa)
-- ============================================================
function M.rewardFor(entry)
    local st = entry.stage
    local gi = entry.globalIndex
    local reward = {
        coin = 1500 + gi * 600,
        xp = 400 + gi * 120,
    }
    if st.boss then
        reward.diamond = 30
        reward.villainId = st.villainId
        reward.shards = 15
    end
    return reward
end

-- credita a recompensa no estado (moeda/diamante/xp da equipe/fragmentos do vilão)
local function credit(shared, reward)
    shared.playerCurrency.coin = shared.playerCurrency.coin + (reward.coin or 0)
    if reward.diamond then
        shared.playerCurrency.diamond = shared.playerCurrency.diamond + reward.diamond
    end
    if reward.xp and reward.xp > 0 then
        local Progression = require("app.logic.Progression")
        for _, id in ipairs(shared.formation.selectedIds or {}) do
            Progression.addXp(shared, id, reward.xp)
        end
    end
    if reward.villainId and reward.shards then
        shared.characterShards[reward.villainId] =
            (shared.characterShards[reward.villainId] or 0) + reward.shards
    end
end

-- marca a fase como limpa, avança o desbloqueio e credita a recompensa UMA vez.
-- Devolve (reward, firstClear). Em replay (já limpa), reward=nil, firstClear=false.
function M.completeStage(shared, stageId, deferSave)
    local gi = M.indexOfStage(stageId)
    if not gi then return nil, false end
    local st = M.ensure(shared)
    local first = not st.cleared[stageId]
    st.cleared[stageId] = true
    if gi + 1 > st.unlockedIndex then
        st.unlockedIndex = math.min(gi + 1, M.count())
    end
    local reward = nil
    if first then
        reward = M.rewardFor(M.stageByIndex(gi))
        credit(shared, reward)
    end
    if not deferSave and shared.save then shared.save() end
    return reward, first
end

-- ============================================================
-- Self-test (via lupa; usa um shared falso, sem engine)
-- ============================================================
function M.selfTest()
    print("=== Campaign.selfTest ===")
    print("total de fases:", M.count())
    local bosses = 0
    for _, e in ipairs(M.flatStages()) do
        if e.stage.boss then bosses = bosses + 1 end
    end
    print("chefes:", bosses)

    local shared = {
        campaign = { cleared = {}, unlockedIndex = 1 },
        playerCurrency = { coin = 0, diamond = 0 },
        formation = { selectedIds = {} },
        characterShards = {},
    }
    print("fase 1 desbloqueada?", M.isUnlocked(shared, 1), " fase 2?", M.isUnlocked(shared, 2))
    local first = M.flatStages()[1].stage.id
    local r, wasFirst = M.completeStage(shared, first)
    print(string.format("limpou %s: firstClear=%s coin=%d unlockedIndex=%d",
        first, tostring(wasFirst), r and r.coin or -1, shared.campaign.unlockedIndex))
    print("fase 2 desbloqueada agora?", M.isUnlocked(shared, 2))
    local r2 = M.completeStage(shared, first) -- replay não farma
    print("replay credita de novo?", r2 ~= nil)

    -- dificuldade escala por fase/capítulo; chefe é mais difícil
    for _, gi in ipairs({ 1, 4, 5, 6, 10, 15 }) do
        local e = M.stageByIndex(gi)
        local setup = M.battleSetupFor(e)
        print(string.format("fase %s (cap%d, boss=%s): dificuldade=%.2f alvo=%s",
            e.stage.id, e.chapterIndex, tostring(e.stage.boss), setup.difficulty, setup.name))
    end
    print("=== fim ===")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "completeStage", {deferArgument=2})
return M
