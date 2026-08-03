--[[
DailyLogin.lua

Login diário por DATA REAL + CICLO SEMANAL (decisão do usuário 2026-07-10):
- Um resgate por dia de calendário, avançando pelos 7 dias em ordem.
- Toda SEMANA o ciclo reinicia e o PRÊMIO DO DIA 7 rotaciona: um personagem
  diferente por semana.
- No PRIMEIRO MÊS da conta (accountCreatedAt): personagem COMPLETO --
  semanas 1-3 = Verde/Azul/Azul, semana 4 = o tier mais alto (Roxo).
- Depois do 1º mês: só FRAGMENTOS (10 shards do personagem da semana --
  metade do necessário; DUP_SHARDS = 20).

Dias 1-6 não creditam aqui (a cena aplica via Events.applyReward); o dia 7
devolve um reward kind="character" que a cena resolve (grant/shards + reveal).
]]

local M = {}

-- chave de data local do dia atual ("YYYY-MM-DD")
function M.todayKey()
    return os.date("%Y-%m-%d")
end

local function localDateNoon(timestamp)
    local value = os.date("*t", timestamp)
    return os.time({ year = value.year, month = value.month, day = value.day,
        hour = 12, min = 0, sec = 0 })
end

-- dias de calendario completos desde a criacao da conta. Usar meio-dia evita
-- que o horario exato da criacao atrase a virada do ciclo no setimo dia.
function M.accountDay(state, now)
    now = now or os.time()
    local created = state.accountCreatedAt or now
    local elapsed = localDateNoon(now) - localDateNoon(created)
    return math.max(0, math.floor(elapsed / (24 * 60 * 60) + 0.5))
end

-- número absoluto da semana (pra rotação determinística do prêmio)
function M.weekNumber()
    return tonumber(os.date("%Y")) * 54 + tonumber(os.date("%W"))
end

-- semanas completas desde a criação da conta (0-based)
function M.accountWeek(state, now)
    return math.floor(M.accountDay(state, now) / 7)
end

-- A chave usada pelo save acompanha semanas da conta, nao a segunda-feira do
-- calendario. Sem state, mantem o formato antigo para validadores legados.
function M.weekKey(state, now)
    if not state then return os.date("%Y-W%W") end
    return "account-W" .. M.accountWeek(state, now)
end

-- virada de semana: reinicia o ciclo dos 7 dias (o prêmio rotaciona junto)
function M.ensureWeek(state, now)
    local wk = M.weekKey(state, now)
    local previous = state.dailyLogin.weekKey
    if previous ~= wk then
        state.dailyLogin.weekKey = wk
        -- Saves antigos usavam "YYYY-WNN". Na primeira migracao, preservamos
        -- o progresso atual para nao apagar recompensas ja resgatadas.
        local legacyCalendarKey = type(previous) == "string"
            and previous:match("^%d%d%d%d%-W%d+$") ~= nil
        if not legacyCalendarKey then state.dailyLogin.dayIndex = 0 end
        if state.save then state.save() end
        return true
    end
    return false
end

-- prêmio do dia 7 desta semana: { character, full, shards }
-- Determinístico pela semana do ano (todo jogador vê o mesmo personagem).
function M.weekPrize(state, now)
    local CharacterRegistry = require("app.characters.CharacterRegistry")
    local aw = M.accountWeek(state, now)
    local full = aw <= 3 -- primeiro mês da conta (4 semanas)
    local targetRarity
    if full then
        -- semanas 1-3 da conta: Verde, Azul, Azul; semana 4: Roxo (tier máximo)
        local seq = { 1, 2, 2, 3 }
        targetRarity = seq[math.min(aw + 1, 4)]
    else
        -- pós-1º mês: alterna Azul/Roxo, só fragmentos
        targetRarity = (M.weekNumber() % 2 == 0) and 2 or 3
    end
    local pool = {}
    for _, c in ipairs(CharacterRegistry.roster()) do
        if c.recruitable and c.rarityCode == targetRarity then pool[#pool + 1] = c end
    end
    if #pool == 0 then
        for _, c in ipairs(CharacterRegistry.roster()) do
            if c.recruitable then pool[#pool + 1] = c end
        end
    end
    local pick = pool[(M.weekNumber() % #pool) + 1]
    return { character = pick, full = full, shards = full and 0 or 10 }
end

-- recompensa do dia d (1..7): dias 1-6 = M.REWARDS; dia 7 = o personagem
function M.rewardFor(state, d)
    if d <= 6 then return M.REWARDS[d] end
    local prize = M.weekPrize(state)
    return {
        kind = "character",
        character = prize.character,
        full = prize.full,
        shards = prize.shards,
        label = prize.full and (prize.character.name .. " (COMPLETO!)")
            or (prize.shards .. " fragmentos de " .. prize.character.name),
    }
end

-- 7 recompensas do ciclo de login (progressão: cosméticos/moeda -> baús ->
-- diamante). Cada uma no formato que Events.applyReward entende.
M.REWARDS = {
    { kind = "item",    item = "food_01",     amount = 3, label = "3x Comida" },
    { kind = "coin",    amount = 10000,       label = "10.000 moedas" },
    { kind = "item",    item = "stamina_1",   amount = 2, label = "2x Poção de Stamina" },
    { kind = "diamond", amount = 20,          label = "20 diamantes" },
    { kind = "item",    item = "stone_blue1", amount = 3, label = "3x Pedra Azul" },
    { kind = "diamond", amount = 40,          label = "40 diamantes" },
    { kind = "item",    item = "xp_giant",    amount = 1, label = "Essência de XP (Gigante)" },
}

-- já resgatou hoje?
function M.claimedToday(state)
    return state.dailyLogin.lastClaimDate == M.todayKey()
end

-- índice da próxima recompensa a resgatar (1..7), ou nil se o ciclo semanal
-- já acabou (reinicia na próxima semana)
M.CYCLE_DAYS = 7
function M.nextDayIndex(state)
    local current = math.max(0, math.floor(tonumber(state.dailyLogin.dayIndex) or 0))
    state.dailyLogin.dayIndex = math.min(current, M.CYCLE_DAYS)
    local n = state.dailyLogin.dayIndex + 1
    if n > M.CYCLE_DAYS then return nil end
    return n
end

-- true se dá pra resgatar agora (não resgatou hoje E ainda há dia no ciclo)
function M.canClaim(state)
    return (not M.claimedToday(state)) and M.nextDayIndex(state) ~= nil
end

-- resgata o dia de hoje. Devolve (ok, dayIndex, reward). Não credita -- só
-- avança dayIndex e marca a data (o dia 7 devolve kind="character", que a
-- cena resolve com grant/shards + reveal).
function M.claim(state)
    if not M.canClaim(state) then return false end
    local n = M.nextDayIndex(state)
    local reward = M.rewardFor(state, n)
    state.dailyLogin.dayIndex = n
    state.dailyLogin.lastClaimDate = M.todayKey()
    if type(state.mail) == "table" then
        require("app.logic.MailTriggers").emit(state, "daily_login_claimed", {
            day = n,
            reward = reward.label,
            dedupeKey = M.todayKey(),
        })
    end
    return true, n, reward
end

return M
