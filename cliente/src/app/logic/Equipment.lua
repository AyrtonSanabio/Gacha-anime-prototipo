--[[

Equipment.lua

Modulo de logica pura de equipamento: curva de coeficiente de atributo por
tier (0-18, branco->lendario), bonus de despertar, e custo de upgrade.
Nenhuma dependencia de engine/view -- so numeros e tabelas Lua, mesmo padrao
de DamageFormula.lua/Economy.lua/CharacterData.lua.

Origem dos numeros (engenharia reversa legitima, projeto irmao
gacha-engenharia-reversa): SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 8,
"Equipamento (equipment_config.txt)": coeficiente de atributo por tier 0-18
vai de 0 ate 751.5 (curva nao-linear completa no arquivo original). Limite
de despertar: 5 niveis. Restauracao de qualidade: exige 4 pecas no nivel 100.

HONESTIDADE SOBRE OS DADOS: so os dois extremos da curva (tier 0 = 0, tier
18 = 751.5) foram confirmados no material de origem -- a forma exata da
curva entre eles (POWER_CURVE_EXPONENT abaixo) e um placeholder, no mesmo
espirito do scaling de NPC em CharacterData.lua, e precisa de recalibragem
por playtest quando o jogo novo tiver economia propria definida. O mesmo
vale pro bonus de despertar (%/nivel) e pro custo de upgrade em moeda:
nenhum dos dois valores especificos apareceu no material de origem.

]]

local M = {}

M.TIER_MAX = 18
M.TIER_MAX_COEFFICIENT = 751.5 -- valor real documentado (topo da curva, tier 18)
M.AWAKEN_MAX = 5 -- valor real documentado (limite de despertar)
M.AWAKEN_BONUS_PER_LEVEL = 0.15 -- placeholder -- nao documentado no material de origem
M.QUALITY_RESTORE_PIECES_REQUIRED = 4 -- valor real documentado
M.QUALITY_RESTORE_MIN_LEVEL = 100 -- valor real documentado

-- curva nao-linear tier->coeficiente: coef(0)=0, coef(18)=751.5, expoente
-- 1.6 (superlinear -- placeholder, ver nota de honestidade acima)
local POWER_CURVE_EXPONENT = 1.6

function M.tierCoefficient(tier)
    if type(tier) ~= "number" or tier ~= tier then tier = 0 end
    tier = math.max(0, math.min(M.TIER_MAX, tier or 0))
    return M.TIER_MAX_COEFFICIENT * (tier / M.TIER_MAX) ^ POWER_CURVE_EXPONENT
end

function M.awakenMultiplier(awakenLevel)
    if type(awakenLevel) ~= "number" or awakenLevel ~= awakenLevel then awakenLevel = 0 end
    awakenLevel = math.max(0, math.min(M.AWAKEN_MAX, awakenLevel or 0))
    return 1 + awakenLevel * M.AWAKEN_BONUS_PER_LEVEL
end

-- bonus total de um slot (coeficiente de tier * multiplicador de despertar)
function M.getSlotBonus(slot)
    slot = type(slot) == "table" and slot or {}
    return M.tierCoefficient(slot.tier) * M.awakenMultiplier(slot.awaken)
end

-- custo em moeda pra subir 1 tier -- placeholder (nao documentado no
-- material de origem), curva crescente simples
function M.upgradeCost(currentTier)
    if type(currentTier) ~= "number" or currentTier ~= currentTier then currentTier = 0 end
    currentTier = math.max(0, math.floor(currentTier))
    return math.floor(100 * (currentTier + 1) ^ 1.8)
end

-- qual stat cada tipo de slot bonifica -- decisao de design generica pro
-- jogo novo (arma->ataque, armadura/capacete/botas->defesa, acessorio/anel->vida)
M.SLOT_STAT = {
    Weapon = "atk",
    Armor = "def",
    Helmet = "def",
    Boots = "def",
    Accessory = "hp",
    Ring = "hp",
}

-- soma o bonus de todos os slots equipados, agrupado por stat (atk/def/hp),
-- pronto pra somar em cima dos stats base de CharacterData.getStatAtLevel
function M.getTotalBonus(equipmentTable)
    local bonus = { atk = 0, def = 0, hp = 0 }
    for slotName, slot in pairs(equipmentTable or {}) do
        local stat = M.SLOT_STAT[slotName]
        if stat then
            local raw = M.getSlotBonus(slot)
            -- bonus de HP e amplificado x10: o coeficiente bruto (dezenas/
            -- centenas) faz sentido direto pra ATK/DEF, mas precisa de
            -- escala maior pra ter efeito perceptivel nos milhares de HP
            -- dos personagens (CharacterData.sampleRoster)
            bonus[stat] = bonus[stat] + (stat == "hp" and raw * 10 or raw)
        end
    end
    return bonus
end

function M.selfTest()
    print("== Equipment.selfTest ==")
    for _, tier in ipairs({ 0, 5, 9, 14, 18 }) do
        print(string.format("tier %d -> coeficiente %.2f, custo de upgrade %d",
            tier, M.tierCoefficient(tier), M.upgradeCost(tier)))
    end
    local equipped = {
        Weapon = { tier = 10, awaken = 2 },
        Armor = { tier = 8, awaken = 1 },
    }
    local bonus = M.getTotalBonus(equipped)
    print(string.format("bonus total (2 slots equipados): atk=%.1f def=%.1f hp=%.1f",
        bonus.atk, bonus.def, bonus.hp))
    print("== selfTest concluido ==")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
