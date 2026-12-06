local Effects=require("app.logic.Effects")
local M={}
local blockedLabels = {
    interrompido = "ultimate interrompida",
    contract = "contrato consumiu a vida",
    possessing = "corpo sob possessao",
}

function M.eventText(event)
    if event.diedToDot then return event.actor .. " caiu por dano continuo" end
    if event.stunned then return event.actor .. " perdeu o turno (controle)" end
    if event.blocked then
        return string.format("%s teve a acao bloqueada: %s", event.actor,
            blockedLabels[event.blocked] or tostring(event.blocked))
    end
    if event.support then
        local meta = Effects.KEYWORDS[event.support.keyword] or {}
        return string.format("ULT %s > %s: %s%s", event.actor, event.target,
            meta.label or event.support.keyword,
            event.support.amount and (" +" .. event.support.amount) or "")
    end
    local action = event.action == "ultimate" and "ULT"
        or (event.action == "charged" and "CARGA" or "ATQ")
    local hit = event.hits and event.hits[1]
    local defense = hit and hit.defenseType == "defMagical" and "MAG" or "FIS"
    local suffix = event.statusApplied and
        (" +" .. ((Effects.KEYWORDS[event.statusApplied.keyword] or {}).label or
            event.statusApplied.keyword)) or ""
    return string.format("%s %s > %s: -%d %s%s", action, event.actor,
        event.target or "?", event.damage or 0, defense, suffix)
end

-- Golpe integralmente anulado (Instinto Superior, Infinito, Sans, Guarda-Sol,
-- contra-ataque). Combat propaga `reason` em cada hit; se TODOS vieram
-- anulados, nada encostou no alvo e a apresentacao precisa dizer isso em vez
-- de tocar impacto num acerto que nao existiu.
local DODGE_LABEL = {
    instinto = "ESQUIVOU", infinity = "INFINITO", sans = "NAO VALE A PENA",
    parasol = "GUARDA-SOL", dodge = "ESQUIVOU", counter = "CONTRA-ATAQUE",
}

function M.dodgedReason(event)
    local hits = event and event.hits
    if not hits or #hits == 0 then return nil end
    for _, hit in ipairs(hits) do
        if not hit.prevented then return nil end
    end
    return hits[1].reason or "dodge"
end


function M.details(event,formatCombatNumber)
    local hitCount, absorbed = 0, 0
    for _, hit in ipairs(event.hits or {}) do
        hitCount = hitCount + 1
        absorbed = absorbed + (hit.absorbed or 0)
    end
    local details = {}
    if event.target then details[#details + 1] = "Alvo: " .. event.target end
    local esquiva = M.dodgedReason(event)
    if esquiva then
        details[#details + 1] = "ERROU (" .. (DODGE_LABEL[esquiva] or "ESQUIVOU") .. ")"
    elseif hitCount > 1 then details[#details + 1] = tostring(hitCount) .. " acertos" end
    local hasCritical = false
    for _, hit in ipairs(event.hits or {}) do hasCritical = hasCritical or hit.crit == true end
    if hasCritical then details[#details + 1] = "CRITICO" end
    if absorbed > 0 then details[#details + 1] = "Escudo absorveu " .. formatCombatNumber(absorbed) end
    if event.executed then details[#details + 1] = "EXECUCAO" end
    if event.revived then details[#details + 1] = event.revived .. " reviveu" end
    if event.blocked then
        details[#details + 1] = string.upper(blockedLabels[event.blocked]
            or tostring(event.blocked))
    end
    if event.reanimated then details[#details + 1] = event.reanimated .. " reanimado" end
    if event.possessed then details[#details + 1] = event.possessed .. " possuido" end
    if event.knockdown then details[#details + 1] = "DERRUBADO" end
    if event.royalOrder then details[#details + 1] = "Ordem para " .. event.royalOrder end
    if event.shrine then details[#details + 1] = "SANTUARIO ATIVO" end
    if event.statusApplied then
        local meta = Effects.KEYWORDS[event.statusApplied.keyword] or {}
        details[#details + 1] = meta.label or event.statusApplied.keyword
    end
    return #details > 0 and table.concat(details, "  |  ") or "Acao concluida"

end
return M
