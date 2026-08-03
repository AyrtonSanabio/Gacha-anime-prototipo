--[[
MonthlyLogin.lua

VISÃO DO 1º MÊS (espec §10): o combinado é que o primeiro mês da conta tem 4
semanas de 7 dias; cada semana dá recompensa diária e um prêmio no dia 7, e a
4ª semana tem a MELHOR recompensa (personagem de tier máximo).

Este módulo só MONTA o plano das 4 semanas pra exibição -- ele NÃO altera a
lógica de resgate (DailyLogin.lua continua sendo a fonte da verdade do que é
creditado por dia/semana). O prêmio real do dia 7 da semana ATUAL vem de
DailyLogin.weekPrize; aqui as demais semanas mostram um representante do tier
previsto, só pra o jogador ver o caminho do mês.
]]

local M = {}

local RARITY_NAME = { [0] = "Branco", [1] = "Verde", [2] = "Azul", [3] = "Roxo" }
-- tier previsto por semana no 1º mês (mesma sequência de DailyLogin.weekPrize:
-- semanas 1-3 = Verde/Azul/Azul, semana 4 = Roxo)
M.WEEK_RARITY = { 1, 2, 2, 3 }
M.WEEKS = 4

-- semana da conta (0-based) e se ainda está no 1º mês
function M.accountWeek(state)
    return require("app.logic.DailyLogin").accountWeek(state)
end

function M.firstMonthActive(state)
    return M.accountWeek(state) <= 3
end

-- representante de um tier (personagem recrutável daquela raridade), escolhido
-- de forma distinta por semana pra não repetir a mesma arte nas 4 células
local function representative(rarityCode, weekIndex)
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local pool = {}
    for _, c in ipairs(CharacterRegistry.roster()) do
        if c.recruitable and c.rarityCode == rarityCode then pool[#pool + 1] = c end
    end
    if #pool == 0 then return CharacterRegistry.roster()[1] end
    return pool[((weekIndex - 1) % #pool) + 1]
end

-- plano das 4 semanas: cada entrada
--   { week, rarityCode, rarityName, character, full, isBest, current }
function M.plan(state)
    local aw = M.accountWeek(state)
    local firstMonth = aw <= 3
    local out = {}
    for w = 1, M.WEEKS do
        local rc = M.WEEK_RARITY[w]
        out[w] = {
            week = w,
            rarityCode = rc,
            rarityName = RARITY_NAME[rc],
            character = representative(rc, w),
            full = firstMonth,           -- 1º mês: personagem COMPLETO no dia 7
            isBest = (w == 4),           -- 4ª semana = melhor recompensa
            current = firstMonth and (aw + 1 == w),
            cleared = firstMonth and (aw + 1 > w),
        }
    end
    return out
end

-- recompensas diárias (dias 1-6) do ciclo, pra prévia (fonte: DailyLogin.REWARDS)
function M.dailyRewards()
    return require("app.logic.DailyLogin").REWARDS
end

function M.selfTest()
    print("=== MonthlyLogin.selfTest ===")
    local now = os.time()
    -- conta recém-criada -> semana 1 atual
    local state = { accountCreatedAt = now, dailyLogin = { dayIndex = 0, weekKey = "" } }
    local plan = M.plan(state)
    for _, e in ipairs(plan) do
        print(string.format("Semana %d: tier=%s full=%s best=%s current=%s char=%s",
            e.week, e.rarityName, tostring(e.full), tostring(e.isBest), tostring(e.current),
            e.character and e.character.name or "?"))
    end
    print("1º mês ativo?", M.firstMonthActive(state))
    -- conta antiga (5 semanas) -> fora do 1º mês
    local old = { accountCreatedAt = now - 5 * 7 * 24 * 3600, dailyLogin = { dayIndex = 0 } }
    print("conta de 5 semanas: 1º mês ativo?", M.firstMonthActive(old), " accountWeek=", M.accountWeek(old))
    print("=== fim ===")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
