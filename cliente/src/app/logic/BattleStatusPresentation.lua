-- Resumo visual puro. Considera TODOS os estados antes de limitar os chips.
local M = {}

local function priority(effect)
    if effect.key == "stun" or effect.key == "control" then return 1 end
    if effect.key == "silence" then return 2 end
    if effect.polarity == "negative" then return 3 end
    return 4
end

function M.summarize(effects, limit)
    local out = { visible = {}, hiddenCount = 0, negativeCount = 0, positiveCount = 0,
        stunned = false, silenced = false }
    local ranked = {}
    for index, effect in ipairs(effects or {}) do
        if effect.polarity == "negative" then out.negativeCount = out.negativeCount + 1
        else out.positiveCount = out.positiveCount + 1 end
        out.stunned = out.stunned or effect.key == "stun" or effect.key == "control"
        out.silenced = out.silenced or effect.key == "silence"
        ranked[#ranked + 1] = { effect = effect, priority = priority(effect), order = index }
    end
    table.sort(ranked, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return a.order < b.order
    end)
    local count = math.min(#ranked, math.max(0, math.floor(limit or 4)))
    for index = 1, count do out.visible[index] = ranked[index].effect end
    out.hiddenCount = #ranked - count
    return out
end

-- Estados defensivos ganham arte propria em vez do quadradinho colorido.
-- A chave e o key do efeito; buff so cai em def_up quando o atributo e DEF.
local ICONE_STATUS = {
    shield = "status_shield.png",
    frankyRebuild = "status_shield.png",
    susanoo = "status_shield.png",
    shieldDown = "status_shield_broken.png",
    undying = "status_immune.png",
    deathWard = "status_immune.png",
}
function M.iconFor(effect)
    if effect.key == "buff" and (effect.stat == "def" or effect.stat == "defPhysical"
            or effect.stat == "defMagical") then
        return "status_def_up.png"
    end
    return ICONE_STATUS[effect.key]
end

-- ID de apresentacao. Efeitos sem imagem revisada conservam o caminho legado.
-- O buff de defesa continua usando seu escudo especifico, em vez da seta generica.
function M.artIdFor(effect)
    if type(effect.key)~="string" then return nil end
    if M.iconFor(effect)=="status_def_up.png" then return "STATUS_DEF_UP" end
    return "STATUS_"..effect.key:upper()
end

-- Numero que vai no chip. Acumulo guarda { value = N } e estado booleano
-- guarda value = true -- pegar `value` cru imprimia "SSJtrue" no chip e, no
-- caminho do icone, comparava booleano com numero e derrubava o refreshCard
-- inteiro: sem brilho de alvo e sem toque, a batalha travava.
-- Duracoes de 90+ sao "ate o fim da batalha" e nao viram numero.
function M.chipValue(effect)
    if type(effect.value) == "number" and effect.value > 1 then return effect.value end
    if type(effect.dur) == "number" and effect.dur > 0 and effect.dur < 90 then
        return effect.dur
    end
    return nil
end

return M
