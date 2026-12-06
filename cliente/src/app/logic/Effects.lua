local Health = require("app.logic.BattleHealth")
--[[
Effects.lua

FONTE ÚNICA das keywords/efeitos de status do combate. Usado por Skills.lua
(o que uma skill APLICA) e por Combat.lua (como o efeito PROGRIDE turno a turno).
Módulo PURO -- nenhuma dependência de engine (cc/display/audio) -- pra poder ser
testado isolado (lupa) e reusado por qualquer cena.

As 13 keywords do escopo (decisão do usuário 2026-07-11):
  stun     -> controle: perde o turno
  silence  -> controle: não pode usar skill/ultimate
  control  -> controle genérico (raiz/congelar/etc): perde o turno, tag própria
  burn     -> dano por turno (mágico), % da vida máx
  poison   -> dano por turno (veneno), % da vida máx
  bleed    -> dano por turno (físico), % da vida ATUAL (sangramento acelera com HP alto)
  heal     -> cura instantânea e/ou regeneração por turno
  shield   -> escudo que absorve dano antes da vida
  rage     -> ganha SP/energia extra (recurso de ultimate)
  buff     -> +stat (atk/def) por N turnos
  debuff   -> -stat (atk/def) por N turnos
  crit     -> +chance de crítico por N turnos
  combo    -> mecânica de acertos consecutivos (multiplicador crescente)

Modelo de status: cada combatente ganha `combatant._fx` (lista de efeitos ativos)
na 1ª vez que recebe um efeito. Nada é escrito se o combatente nunca for afetado,
então adotar isto numa cena existente não muda combatentes que não usam efeitos.

Números abaixo são de DESIGN (não são economia global nem coeficientes extraídos):
magnitudes/durações padrão calibradas pra um combate de ~10 rounds ser legível.
]]

local M = {}
local CharacterKits = require("app.logic.CharacterKits")

-- ============================================================
-- Metadados das keywords (cor/kind/rótulo pra UI e categorização)
-- kind: "control" | "dot" | "shield" | "resource" | "stat" | "heal" | "mechanic"
-- ============================================================
M.KEYWORDS = {
    stun    = { label = "Atordoar", kind = "control", color = { 180, 180, 255 } },
    silence = { label = "Silenciar", kind = "control", color = { 200, 160, 255 } },
    control = { label = "Controle",  kind = "control", color = { 150, 170, 255 } },
    burn    = { label = "Queimar",   kind = "dot",     color = { 255, 140, 60 }, magic = true },
    poison  = { label = "Veneno",    kind = "dot",     color = { 150, 220, 90 } },
    bleed   = { label = "Sangrar",   kind = "dot",     color = { 220, 60, 60 } },
    heal    = { label = "Cura",      kind = "heal",    color = { 140, 255, 150 } },
    shield  = { label = "Escudo",    kind = "shield",  color = { 120, 200, 255 } },
    rage    = { label = "Fúria",     kind = "resource", color = { 255, 200, 80 } },
    buff    = { label = "Reforço",   kind = "stat",    color = { 130, 230, 160 } },
    debuff  = { label = "Fraqueza",  kind = "stat",    color = { 230, 130, 130 } },
    crit    = { label = "Precisão",  kind = "stat",    color = { 255, 230, 120 } },
    combo   = { label = "Combo",     kind = "mechanic", color = { 255, 220, 90 } },
}

-- valores-padrão de DESIGN por keyword (usados quando a skill não especifica)
-- A cena consome estes metadados em vez de inferir polaridade ou abreviacao.
-- Manter a apresentacao junto da keyword evita tabelas paralelas na UI.
local PRESENTATION = {
    stun = { short="ST", icon="!", polarity="negative" },
    silence = { short="SL", icon="X", polarity="negative" },
    control = { short="CT", icon="CT", polarity="negative" },
    burn = { short="BR", icon="BR", polarity="negative" },
    poison = { short="VN", icon="VN", polarity="negative" },
    bleed = { short="SG", icon="SG", polarity="negative" },
    heal = { short="CR", icon="+", polarity="positive" },
    shield = { short="ES", icon="ES", polarity="positive" },
    rage = { short="FU", icon="SP", polarity="positive" },
    buff = { short="BF", icon="+", polarity="positive" },
    debuff = { short="DB", icon="-", polarity="negative" },
    crit = { short="CR", icon="*", polarity="positive" },
    combo = { short="CB", icon="CB", polarity="positive" },
}
for key, visual in pairs(PRESENTATION) do
    local meta = M.KEYWORDS[key]
    for field, value in pairs(visual) do meta[field] = value end
end

M.DEFAULTS = {
    stun    = { dur = 1 },
    silence = { dur = 2 },
    control = { dur = 1 },
    burn    = { dur = 3, mag = 0.05 },  -- 5% da vida máx / turno
    poison  = { dur = 3, mag = 0.04 },
    bleed   = { dur = 3, mag = 0.06 },  -- 6% da vida ATUAL / turno
    heal    = { mag = 0.15 },           -- 15% da vida máx
    shield  = { dur = 2, mag = 0.20 },  -- absorve 20% da vida máx
    rage    = { mag = 40 },             -- +40 SP
    buff    = { dur = 2, mag = 0.20, stat = "atk" }, -- +20% atk
    debuff  = { dur = 2, mag = 0.20, stat = "atk" }, -- -20% atk
    crit    = { dur = 2, mag = 0.15 },  -- +15% crit
    combo   = {},
}

-- ============================================================
-- Container de status (lazy)
-- ============================================================
local function fx(c)
    if not c._fx then c._fx = {} end
    return c._fx
end

function M.clear(c)
    c._fx = {}
    c._shield = 0
    c._shieldTurns = 0
end

-- true se o combatente tem QUALQUER efeito da lista de keywords ativo
function M.has(c, key)
    if not c._fx then return false end
    for _, e in ipairs(c._fx) do
        if e.key == key and (e.dur == nil or e.dur > 0) then return true end
    end
    return false
end

-- ============================================================
-- Aplicar um efeito. opts = { dur, mag, stat, source }. Faltando, usa DEFAULTS.
-- Efeitos de mesmo tipo REFRESCAM a duração e pegam a maior magnitude (não
-- empilham infinito). Escudo/cura/fúria são resolvidos na hora (ver abaixo).
-- Devolve uma descrição { key, applied=true/false, amount } pra a UI/feedback.
-- ============================================================
function M.apply(c, key, opts)
    opts = opts or {}
    key, opts = CharacterKits.transformEffect(c, key, opts)
    if not M.KEYWORDS[key] then
        return { key = key, applied = false, reason = "unknown_keyword" }
    end
    local def = M.DEFAULTS[key] or {}
    local dur = opts.dur or def.dur
    local mag = opts.mag or def.mag
    local stat = opts.stat or def.stat

    -- CURA e ESCUDO e FÚRIA são "instantâneos" no alvo (não viram DoT reverso):
    if key == "heal" then
        local maxHp = c.maxHp or c.hp or 0
        local amount = CharacterKits.adjustHealing(c, math.floor(maxHp * (mag or 0.15)))
        Health.set(c, math.min(maxHp, (c.hp or 0) + amount), opts.source, "heal")
        return { key = key, applied = true, amount = amount }
    elseif key == "shield" then
        local maxHp = c.maxHp or c.hp or 0
        local amount = CharacterKits.adjustShield(c, math.floor(maxHp * (mag or 0.2)))
        c._shield = math.max(c._shield or 0, amount) -- pega o maior escudo, não soma
        c._shieldTurns = math.max(c._shieldTurns or 0, dur or 1)
        return { key = key, applied = true, amount = amount, dur = c._shieldTurns }
    elseif key == "rage" then
        local amount = mag or 40
        c.sp = math.min(c.maxSp or 100, (c.sp or 0) + amount)
        return { key = key, applied = true, amount = amount }
    end

    -- demais viram efeito com duração na lista
    -- opts.stack = true SOMA a magnitude em vez de pegar a maior. Usado pelas
    -- fases de chefe (Combat.updateBossPhase), que são reforços cumulativos: com
    -- o max, o +20% da fase 3 substituía o +12% da fase 2 e o chefe ficava mais
    -- fraco do que o desenho das fases prevê. Skills normais continuam no max,
    -- pra reaplicar um buff não empilhar sem limite.
    local list = fx(c)
    for _, e in ipairs(list) do
        if e.key == key and e.stat == stat then
            e.dur = math.max(e.dur or 0, dur or 0)
            if opts.stack then
                e.mag = (e.mag or 0) + (mag or 0)
            else
                e.mag = math.max(e.mag or 0, mag or 0)
            end
            if opts.source ~= nil then e.source = opts.source end
            e.sourceAtk = opts.sourceAtk or e.sourceAtk
            return { key = key, applied = true, refreshed = true }
        end
    end
    list[#list + 1] = {
        key = key,
        dur = dur,
        mag = mag,
        stat = stat,
        source = opts.source,
        sourceAtk = opts.sourceAtk,
    }
    return { key = key, applied = true }
end

-- ============================================================
-- Controle
-- ============================================================
function M.isStunned(c)
    return M.has(c, "stun") or M.has(c, "control")
end

function M.isSilenced(c)
    return M.has(c, "silence")
end

-- ============================================================
-- Modificadores de stat agregados (buff/debuff/crit)
-- ============================================================
-- multiplicador do stat pedido (1.0 = neutro). buff soma, debuff subtrai.
function M.statMult(c, stat)
    if not c._fx then return 1.0 end
    local m = 1.0
    for _, e in ipairs(c._fx) do
        if (e.dur == nil or e.dur > 0) and (e.stat == stat) then
            if e.key == "buff" then m = m + (e.mag or 0)
            elseif e.key == "debuff" then m = m - (e.mag or 0) end
        end
    end
    return math.max(0.1, m)
end

-- bônus ADITIVO de crítico (fração) de efeitos "crit" ativos
function M.critBonus(c)
    if not c._fx then return 0 end
    local b = 0
    for _, e in ipairs(c._fx) do
        if e.key == "crit" and (e.dur == nil or e.dur > 0) then b = b + (e.mag or 0) end
    end
    return b
end

-- ============================================================
-- Escudo: absorve dano antes da vida. Devolve (danoQuePassou, absorvido).
-- ============================================================
function M.absorb(c, dmg)
    local sh = c._shield or 0
    if sh <= 0 then return dmg, 0 end
    if sh >= dmg then
        c._shield = sh - dmg
        return 0, dmg
    end
    c._shield = 0
    c._shieldTurns = 0
    return dmg - sh, sh
end

function M.shieldAmount(c)
    return c._shield or 0
end

-- ============================================================
-- Tick de início de turno do combatente `c`:
--  - aplica dano dos DoT (burn/poison/bleed) sobre a vida (respeitando escudo? não:
--    DoT ignora escudo, é dano contínuo interno -- decisão de design pra escudo
--    proteger só de golpes diretos)
--  - decrementa a duração de TODOS os efeitos com duração e remove os expirados
-- Devolve { dot = danoTotal, events = { {key,amount}... }, expired = {keys...} }
-- ============================================================
function M.tick(c)
    local res = { dot = 0, events = {}, expired = {} }
    local maxHp = c.maxHp or c.hp or 0
    local kept = {}
    for _, e in ipairs(c._fx or {}) do
        local kw = M.KEYWORDS[e.key]
        if kw and kw.kind == "dot" and (e.dur == nil or e.dur > 0) then
            local dmg
            if e.key == "burn" then
                local uncapped = maxHp * (e.mag or 0.05)
                local cap = e.sourceAtk and (e.sourceAtk * 0.4) or uncapped
                dmg = math.floor(math.min(uncapped, cap))
            elseif e.key == "bleed" then
                dmg = math.floor((c.hp or 0) * (e.mag or 0.06))
            else
                dmg = math.floor(maxHp * (e.mag or 0.05))
            end
            dmg = math.max(1, dmg)
            Health.set(c, math.max(0, (c.hp or 0) - dmg), e.source, e.key)
            res.dot = res.dot + dmg
            res.events[#res.events + 1] = {
                key = e.key,
                amount = dmg,
                source = e.source,
            }
        end
        if e.dur ~= nil then
            e.dur = e.dur - 1
            if e.dur > 0 then
                kept[#kept + 1] = e
            else
                res.expired[#res.expired + 1] = e.key
            end
        else
            kept[#kept + 1] = e
        end
    end
    c._fx = kept
    if (c._shield or 0) > 0 and (c._shieldTurns or 0) > 0 then
        c._shieldTurns = c._shieldTurns - 1
        if c._shieldTurns <= 0 then
            c._shield = 0
            res.expired[#res.expired + 1] = "shield"
        end
    end
    return res
end

-- lista legível dos efeitos ativos (pra UI de status)
function M.activeList(c)
    local out = {}
    for _, e in ipairs(c._fx or {}) do
        if e.dur == nil or e.dur > 0 then
            local meta = M.KEYWORDS[e.key] or {}
            -- stat vai junto: sem ele a cena nao consegue separar um reforco de
            -- DEF de um de ATK, e os dois cairiam no mesmo icone.
            out[#out + 1] = { key = e.key, dur = e.dur, mag = e.mag, stat = e.stat,
                label = meta.label or e.key, short = meta.short, icon = meta.icon,
                polarity = meta.polarity, color = meta.color }
        end
    end
    if (c._shield or 0) > 0 then
        local meta = M.KEYWORDS.shield
        out[#out + 1] = { key = "shield", mag = c._shield, dur = c._shieldTurns,
            label = meta.label, short = meta.short, icon = meta.icon,
            polarity = meta.polarity, color = meta.color }
    end
    for _, status in ipairs(CharacterKits.statusList(c)) do out[#out + 1] = status end
    return out
end

-- ============================================================
-- Self-test (roda via lupa; sem engine)
-- ============================================================
function M.selfTest()
    print("=== Effects.selfTest ===")
    local c = { hp = 1000, maxHp = 1000, sp = 0, maxSp = 100 }

    M.apply(c, "burn")   -- 5%/turno por 3
    M.apply(c, "poison") -- 4%/turno por 3
    M.apply(c, "shield") -- absorve 20% = 200
    print("escudo inicial:", M.shieldAmount(c))
    local passou, abs = M.absorb(c, 120)
    print("golpe 120 -> passou", passou, "absorvido", abs, "escudo restante", M.shieldAmount(c))

    for t = 1, 3 do
        local r = M.tick(c)
        print(string.format("turno %d: dot=%d hp=%d", t, r.dot, c.hp))
    end
    print("burn ainda ativo (deveria ser false apos 3 ticks):", M.has(c, "burn"))

    M.apply(c, "stun")
    print("atordoado:", M.isStunned(c))
    M.tick(c)
    print("atordoado apos 1 tick (dur=1):", M.isStunned(c))

    M.apply(c, "buff", { stat = "atk", mag = 0.3, dur = 2 })
    M.apply(c, "debuff", { stat = "def", mag = 0.25, dur = 2 })
    print(string.format("atkMult=%.2f defMult=%.2f", M.statMult(c, "atk"), M.statMult(c, "def")))

    local before = c.hp
    M.apply(c, "heal", { mag = 0.2 })
    print("cura 20%:", before, "->", c.hp)
    print("=== fim ===")
end

-- roda o self-test só fora do runtime Cocos (idioma do projeto: `cc` sempre
-- existe dentro do jogo, então este bloco fica inerte in-game)
if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
