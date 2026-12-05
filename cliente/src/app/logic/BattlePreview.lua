-- Leitura apenas: nao usa RNG nem resolve golpes para estimar o resultado.
local Combat = require("app.logic.Combat")
local Effects = require("app.logic.Effects")
local M = {}
local LABELS = { basic = "BASICO", charged = "CARREGADO", ultimate = "ULTIMATE" }
local CONSEQUENCES = {
    stun = "Perde a acao enquanto o controle durar.",
    control = "Perde a acao enquanto o controle durar.",
    silence = "Nao pode usar ultimate; ainda pode atacar.",
    burn = "Sofre dano no inicio da propria acao; ignora escudo.",
    poison = "Sofre dano no inicio da propria acao; ignora escudo.",
    bleed = "Sangramento causa dano com base na vida atual.",
    shield = "Absorve dano de golpes antes da vida.",
    basicOnly = "So pode executar ataque basico.",
    confused = "Ataques normais podem ser redirecionados a um aliado.",
    exhausted = "A proxima acao e gasta recuperando-se.",
    possessing = "Nao age enquanto esta fora do proprio corpo.",
    healBlock = "Nao recebe cura enquanto este estado estiver ativo.",
    buff = "Aumenta o atributo indicado enquanto durar.",
    debuff = "Reduz o atributo indicado enquanto durar.",
    crit = "Aumenta a chance de acerto critico.",
    rage = "Concede energia de ultimate (SP).",
    combo = "Alimenta a sequencia de golpes do personagem.",
}

function M.statusLines(unit)
    local out = {}
    for _, effect in ipairs(Effects.activeList(unit)) do
        local duration = effect.dur and (" | " .. effect.dur .. " acao(oes) do portador")
            or " | sem prazo fixo; depende do kit"
        local value = effect.value ~= nil and (" | valor: " .. tostring(effect.value)) or ""
        if effect.mag ~= nil then
            value = value .. (effect.key == "shield" and (" | absorcao: " .. math.floor(effect.mag))
                or (" | intensidade: " .. math.floor(effect.mag * 100 + .5) .. "%"))
        end
        if effect.stat then value = value .. " | atributo: " .. string.upper(effect.stat) end
        out[#out + 1] = (effect.label or effect.key) .. duration .. value
            .. (CONSEQUENCES[effect.key] and (" - " .. CONSEQUENCES[effect.key]) or "")
    end
    return out
end

function M.actionText(battle, unit, action, target)
    local skill = unit.kit[action] or {}
    local lines = { (LABELS[action] or action) .. ": " .. (skill.name or "Habilidade"),
        skill.desc or "Consulte o kit do personagem.",
        "SP atual: " .. unit.sp .. "/" .. unit.maxSp }
    if action == "ultimate" then
        lines[#lines + 1] = "Ao executar a ultimate, consome a barra de SP."
    else
        lines[#lines + 1] = "Nao gasta o SP da ultimate."
        if action == "charged" then lines[#lines + 1] = "Consome a carga do ataque carregado." end
    end
    if target then
        lines[#lines + 1] = "Alvo escolhido: " .. target.name .. " | HP "
            .. math.floor(target.hp) .. "/" .. math.floor(target.maxHp)
            .. " | escudo " .. Effects.shieldAmount(target)
    end
    lines[#lines + 1] = "Alvos: " .. (skill.allEnemies and "todos os inimigos vivos"
        or skill.rowAll and "fileira do alvo"
        or skill.pierceRow and "alvo e inimigo da outra fileira"
        or "conforme a habilidade e as restricoes de fileira") .. "."
    lines[#lines + 1] = Combat.playerTargetPolicy(battle, unit, action).summary
    if Effects.isStunned(unit) then
        lines[#lines + 1] = "ATENCAO: controlado, perde esta acao; a habilidade nao sai."
    end
    for _, line in ipairs(M.statusLines(unit)) do lines[#lines + 1] = line end
    lines[#lines + 1] = "Previa do efeito, sem dano garantido: defesa, critico, esquiva,"
        .. " provocacao, redirecionamentos e passivas podem alterar o resultado."
    return table.concat(lines, "\n")
end

function M.details(unit)
    local lines = { unit.name,
        string.format("HP %d/%d | SP %d/%d | ATK %d", unit.hp, unit.maxHp, unit.sp, unit.maxSp, unit.atk),
        string.format("Defesa fisica %d | Defesa magica %d", unit.defPhysical, unit.defMagical) }
    for _, action in ipairs({ "basic", "charged", "ultimate" }) do
        local skill = unit.kit[action] or {}
        lines[#lines + 1] = (LABELS[action] or action) .. ": " .. (skill.name or "")
            .. " - " .. (skill.desc or "")
    end
    lines[#lines + 1] = "PASSIVA: " .. (unit.passive.name or "") .. " - " .. (unit.passive.desc or "")
    lines[#lines + 1] = "ESTADOS (duracao contada nas acoes do portador):"
    local statuses = M.statusLines(unit)
    for _, line in ipairs(statuses) do lines[#lines + 1] = line end
    if #statuses == 0 then lines[#lines + 1] = "Nenhum estado ativo." end
    return table.concat(lines, "\n")
end

return M
