--[[
OfflineRewards.lua -- "o que rendeu enquanto você esteve fora".

O jogo tinha login diário e missões, mas o ÚNICO sistema que acumulava com o
jogo fechado era a casa de energia da guilda -- e ela fica escondida dentro da
tela de guilda. Faltava o gancho de retorno clássico do gênero: abrir o app e
já receber algo que rendeu sozinho.

Regras de desenho:
  - Rende por TEMPO REAL decorrido, escalado pelo poder da equipe (evoluir a
    conta melhora a renda passiva, então o sistema acompanha a progressão).
  - TETO de acúmulo (MAX_ACCUM_HOURS). Sem teto, sumir por um mês daria uma
    fortuna e adiantar o relógio do sistema viraria moeda infinita -- foi
    exatamente o problema que a renda da guilda tinha.
  - Piso de tempo (MIN_CLAIM_SECONDS): entrar e sair do jogo não deve abrir um
    popup de "+3 moedas" a cada troca de tela.
  - Relógio pra trás (usuário mexeu na data) não gera nada: só reancora.

Estado em shared.offline = { lastSeen = os.time() }. Persistido.
Módulo PURO: nada de cc/display/audio, pra rodar na lupa.
]]

local M = {}

-- ---------------------------------------------------------------
-- Config (nada hardcoded nas telas -- regra 5 do projeto)
-- ---------------------------------------------------------------
M.COIN_PER_MINUTE_BASE = 140      -- renda base por minuto ausente
M.POWER_REFERENCE = 50000         -- a cada REFERENCE de poder, +100% na base
M.POWER_BONUS_MAX = 4.0           -- teto do multiplicador por poder
M.MAX_ACCUM_HOURS = 12            -- teto de acúmulo offline
M.MIN_CLAIM_SECONDS = 300         -- abaixo disso não vale mostrar nada
M.XP_PER_MINUTE = 6               -- XP por minuto, distribuído na formação

function M.ensure(shared)
    shared.offline = shared.offline or {}
    if type(shared.offline.lastSeen) ~= "number" then
        shared.offline.lastSeen = os.time()
    end
    return shared.offline
end

-- multiplicador de renda pelo poder da equipe (1.0 = sem bônus)
function M.powerMultiplier(teamPower)
    local p = math.max(0, tonumber(teamPower) or 0)
    return math.min(M.POWER_BONUS_MAX, 1 + p / M.POWER_REFERENCE)
end

-- Quanto está acumulado AGORA, sem creditar nada.
-- Devolve { seconds, cappedSeconds, coins, xp, capped, ready }
function M.pending(shared, teamPower, now)
    now = now or os.time()
    local estado = M.ensure(shared)
    local decorrido = now - estado.lastSeen

    -- relógio andou pra trás: reancora e não paga nada
    if decorrido < 0 then
        return { seconds = 0, cappedSeconds = 0, coins = 0, xp = 0,
                 capped = false, ready = false, clockBack = true }
    end

    local teto = M.MAX_ACCUM_HOURS * 3600
    local pago = math.min(decorrido, teto)
    local minutos = pago / 60
    local mult = M.powerMultiplier(teamPower)

    return {
        seconds = decorrido,
        cappedSeconds = pago,
        coins = math.floor(minutos * M.COIN_PER_MINUTE_BASE * mult),
        xp = math.floor(minutos * M.XP_PER_MINUTE),
        capped = decorrido > teto,
        ready = decorrido >= M.MIN_CLAIM_SECONDS,
        multiplier = mult,
    }
end

-- Credita o acumulado e reancora o relógio. Devolve (ok, resumo).
-- Reancora SEMPRE que roda, inclusive quando não há o que pagar -- assim o
-- tempo de uma sessão aberta não vira renda offline na próxima entrada.
function M.claim(shared, teamPower, now, deferSave)
    now = now or os.time()
    local resumo = M.pending(shared, teamPower, now)
    local estado = M.ensure(shared)

    if not resumo.ready then
        estado.lastSeen = now
        return false, resumo
    end

    shared.playerCurrency = shared.playerCurrency or {}
    shared.playerCurrency.coin = (shared.playerCurrency.coin or 0) + resumo.coins

    if resumo.xp > 0 and shared.formation and shared.formation.selectedIds then
        local Progression = require("app.logic.Progression")
        for _, id in ipairs(shared.formation.selectedIds) do
            Progression.addXp(shared, id, resumo.xp)
        end
    end

    estado.lastSeen = now
    if not deferSave and shared.save then shared.save() end
    return true, resumo
end

-- "3h 20m" / "20m" -- pro texto do popup
function M.formatElapsed(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    if h > 0 then return string.format("%dh %02dm", h, m) end
    if m > 0 then return string.format("%dm", m) end
    return "<1m"
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "claim", {deferArgument=3,acceptFalse=true})
return M
