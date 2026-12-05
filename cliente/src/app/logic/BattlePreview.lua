-- Leitura apenas: nao usa RNG nem resolve golpes para estimar o resultado.
local Combat = require("app.logic.Combat")
local Effects = require("app.logic.Effects")
local KitUtils = require("app.characters.CharacterKitUtils")
local Config = require("app.logic.BattleConfig")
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
        local duration = type(effect.dur) == "number" and (effect.dur >= 90
            and " | persistente; sujeito as regras do kit"
            or (" | " .. effect.dur .. " acao(oes) do portador"))
            or " | sem prazo fixo; depende do kit"
        local value = ""
        if type(effect.value) == "number" then value = " | valor: " .. effect.value
        elseif type(effect.value) == "string" then
            local keyword = Effects.KEYWORDS[effect.value]
            value = " | tipo: " .. (keyword and keyword.label or effect.value)
        end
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

function M.actionWarnings(unit, action)
    local out = {}
    if Effects.isStunned(unit) then
        out[#out + 1] = "ATENCAO: controlado, perde esta acao; a habilidade nao sai."
        return out -- unitTurn nao chega aos custos quando esta atordoado.
    end
    if Effects.isSilenced(unit) then
        out[#out + 1] = "Silenciado: ultimate indisponivel; ataques continuam disponiveis."
    end
    if KitUtils.active(unit, "basicOnly") then
        out[#out + 1] = "Restricao ativa: so pode usar o ataque basico."
    end
    local cost = 0
    local contractCost = Config.statusCosts.devilContract[action]
    if contractCost and KitUtils.active(unit, "devilContract") then
        local amount = math.floor(unit.maxHp * contractCost)
        cost = cost + amount
        out[#out + 1] = "Contrato: cobra " .. amount .. " de vida antes do golpe."
    end
    if cost > 0 and cost >= unit.hp then
        out[#out + 1] = "PERIGO: essa cobranca pode derrubar o personagem antes de atacar."
        return out
    end
    if KitUtils.active(unit, "possessing") then
        out[#out + 1] = "Mente fora do corpo: perde esta acao."
        return out -- beforeAction encerra antes do Embrulho e da exaustao.
    end
    if KitUtils.active(unit, "giftTrap") then
        local amount = math.floor(unit.maxHp * Config.statusCosts.giftTrap)
        cost = cost + amount
        out[#out + 1] = "Embrulho: explode por " .. amount .. " de vida antes do golpe."
    end
    if cost > 0 and cost >= unit.hp then
        out[#out + 1] = "PERIGO: essa cobranca pode derrubar o personagem antes de atacar."
    end
    if KitUtils.active(unit, "exhausted") then
        out[#out + 1] = "Exausto: gasta esta acao recuperando-se."
    end
    return out
end

function M.actionText(battle, unit, action, target)
    local skill = unit.kit[action] or {}
    local lines = { (LABELS[action] or action) .. ": " .. (skill.name or "Habilidade") }
    for _, warning in ipairs(M.actionWarnings(unit, action)) do lines[#lines + 1] = warning end
    lines[#lines + 1] = skill.desc or "Consulte o kit do personagem."
    lines[#lines + 1] = "SP atual: " .. unit.sp .. "/" .. unit.maxSp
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
