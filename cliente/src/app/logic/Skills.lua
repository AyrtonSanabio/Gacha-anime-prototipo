--[[
Skills.lua

Catálogo de skills com EFEITOS reais, ligado ao módulo Effects.lua (as 13
keywords: stun/silence/control/burn/poison/bleed/heal/shield/rage/buff/debuff/
crit/combo). Cada personagem tem um KIT automatico de combate:
    basic     -> ataque normal (auto-attack, sempre dano direto)
    charged   -> ataque basico carregado (dispara automaticamente ao encher carga)
    ultimate  -> ultimate (vem de character.ultimateSkillId)
    passive   -> bônus permanente (Skills.passiveFor, determinístico por id)

ANTES este módulo IGNORAVA os campos normalSkillId/ultimateSkillId que já
existem no roster e derivava tudo por id. Agora ele USA esses campos (com
fallback determinístico pra dados antigos sem os campos), então a skill de cada
personagem passa a vir do dado dele.

Compatibilidade: `forCharacter(char)` continua devolvendo (normal, ultimate) e
`passiveFor(char)` continua devolvendo { name, desc, stat, pct } -- as telas e a
progressão que já usavam essas duas funções não mudam.

(O jogo-fonte tem 1103 templates de skill + 1409 efeitos; aqui é um núcleo
jogável. Números são de DESIGN, não economia global.)
]]

local M = {}
-- Exibicao e composicao de skills dependem apenas do catalogo de dados. O
-- runtime pesado dos kits fica restrito ao combate.
local CharacterKits = require("app.characters.KitCatalog")

-- Cada skill: { id, name, cat, desc, power?, dur?, magic? }
--   cat  = categoria de efeito (alinhada às keywords de Effects.lua quando aplicável)
--   power= magnitude (multiplicador de dano p/ attack; fração de vida p/ heal/burn/...)
--   dur  = duração em turnos (efeitos com duração)
--   magic= dano mágico (usa defMagical do alvo)
-- Os ids 1..12 mantêm o sentido histórico; 13..20 cobrem as keywords novas.
M.CATALOG = {
    { id = 1,  name = "Golpe Pesado",  cat = "attack",  power = 1.00, desc = "Dano físico direto." },
    { id = 2,  name = "Bola de Fogo",  cat = "attack",  power = 1.15, magic = true, desc = "Dano mágico direto." },
    { id = 3,  name = "Cura Menor",    cat = "heal",    power = 0.15, desc = "Cura 15% da vida máxima." },
    { id = 4,  name = "Atordoar",      cat = "stun",    dur = 1,      desc = "Inimigo perde o próximo turno." },
    { id = 5,  name = "Queimadura",    cat = "burn",    power = 0.05, dur = 3, magic = true, desc = "Queima 5% da vida máx por turno (3 turnos)." },
    { id = 6,  name = "Veneno",        cat = "poison",  power = 0.04, dur = 3, desc = "Envenena 4% da vida máx por turno (3 turnos)." },
    { id = 7,  name = "Fúria",         cat = "rage",    power = 40,   desc = "Ganha +40 de SP na hora." },
    { id = 8,  name = "Guarda de Aço", cat = "buff",    power = 0.20, dur = 2, stat = "def", desc = "+20% de defesa por 2 turnos." },
    { id = 9,  name = "Rajada",        cat = "attack",  power = 1.30, desc = "Dano físico forte." },
    { id = 10, name = "Explosão",      cat = "attack",  power = 1.50, magic = true, desc = "Dano mágico alto." },
    { id = 11, name = "Cura Maior",    cat = "heal",    power = 0.25, desc = "Cura 25% da vida máxima." },
    { id = 12, name = "Selar",         cat = "silence", dur = 2,      desc = "Inimigo não usa skill/ultimate por 2 turnos." },
    -- keywords novas (13..20)
    { id = 13, name = "Corte Sangrento", cat = "bleed",  power = 0.06, dur = 3, desc = "Sangramento: 6% da vida atual por turno." },
    { id = 14, name = "Escudo Arcano",  cat = "shield",  power = 0.25, dur = 2, desc = "Escudo que absorve 25% da vida máx." },
    { id = 15, name = "Grito de Guerra", cat = "buff",   power = 0.25, dur = 2, stat = "atk", desc = "+25% de ataque por 2 turnos." },
    { id = 16, name = "Maldição",       cat = "debuff",  power = 0.25, dur = 2, stat = "atk", desc = "-25% do ataque inimigo por 2 turnos." },
    { id = 17, name = "Olho de Águia",  cat = "crit",    power = 0.20, dur = 3, desc = "+20% de crítico por 3 turnos." },
    { id = 18, name = "Encadear",       cat = "combo",   power = 1.20, desc = "Golpe que alimenta o combo (dano cresce em sequência)." },
    { id = 19, name = "Prisão",         cat = "control", dur = 1,      desc = "Prende o inimigo: perde o próximo turno." },
    { id = 20, name = "Investida",      cat = "attack",  power = 1.70, desc = "Dano físico devastador." },
}

-- cat -> keyword de Effects.lua (nil = dano direto puro, sem status)
M.CAT_TO_KEYWORD = {
    heal = "heal", stun = "stun", burn = "burn", poison = "poison", bleed = "bleed",
    silence = "silence", control = "control", shield = "shield", rage = "rage",
    buff = "buff", debuff = "debuff", crit = "crit", combo = "combo",
    attack = nil,
}

function M.byId(id)
    id = id or 1
    return M.CATALOG[((id - 1) % #M.CATALOG) + 1]
end

-- keyword de Effects que a skill aplica (ou nil se é só dano)
function M.keywordOf(skill)
    if not skill then return nil end
    return M.CAT_TO_KEYWORD[skill.cat]
end

-- true se a skill é ofensiva de dano direto (attack/combo alvejam o inimigo)
function M.isOffensive(skill)
    if not skill then return false end
    return skill.cat == "attack" or skill.cat == "combo"
        or skill.cat == "burn" or skill.cat == "poison" or skill.cat == "bleed"
        or skill.cat == "stun" or skill.cat == "silence" or skill.cat == "control"
        or skill.cat == "debuff"
end

-- derivação determinística (fallback quando o personagem não tem os ids no dado)
local function derive(char)
    local n = ((char.id * 3) % #M.CATALOG) + 1
    local u = ((char.id * 7 + 2) % #M.CATALOG) + 1
    if u == n then u = (u % #M.CATALOG) + 1 end
    return M.CATALOG[n], M.CATALOG[u]
end

-- (skill normal, skill ultimate). Prefere os ids do DADO (normalSkillId/
-- ultimateSkillId); cai na derivação por id se faltarem. Garante normal≠ultimate.
function M.forCharacter(char)
    local dn, du = derive(char)
    local normal = char.normalSkillId and M.byId(char.normalSkillId) or dn
    local ult = char.ultimateSkillId and M.byId(char.ultimateSkillId) or du
    if ult == normal then
        -- desempata sem quebrar determinismo: anda 1 no catálogo
        ult = M.CATALOG[(normal.id % #M.CATALOG) + 1]
    end
    return normal, ult
end

-- KIT de batalha: basico, basico carregado, ultimate e passiva. A antiga
-- normalSkillId continua no roster apenas para compatibilidade de dados, mas
-- nao cria uma terceira acao ativa no combate.
function M.kitFor(char)
    local special = CharacterKits.get(char.id)
    if special then
        -- CLONA o kit em vez de escrever na definicao estatica compartilhada
        -- (CharacterKits.get devolve a MESMA tabela pra todas as unidades do
        -- id; setar .magic direto nela e estado global mutavel)
        local function withMagic(sk)
            local copy = {}
            for k, v in pairs(sk) do copy[k] = v end
            copy.magic = char.damageType == 2
            return copy
        end
        local kitCopy = {}
        for k, v in pairs(special) do kitCopy[k] = v end
        kitCopy.basic = withMagic(special.basic)
        kitCopy.charged = withMagic(special.charged)
        kitCopy.ultimate = withMagic(special.ultimate)
        return kitCopy
    end
    local _, ultimate = M.forCharacter(char)
    local magic = char.damageType == 2
    local basic = { id = 0, name = "Ataque", cat = "attack", power = 1.0,
        magic = magic, desc = "Ataque basico automatico." }
    local charged = { id = -1, name = "Ataque Carregado", cat = "attack", power = 1.65,
        magic = magic, desc = "Dispara automaticamente quando a carga chega a 100%." }
    return { basic = basic, charged = charged, ultimate = ultimate,
        passive = M.passiveFor(char) }
end

-- PASSIVAS (3ª linha do detail): bônus permanente aplicado nos stats efetivos
-- (Progression.effectiveStats). Mantido idêntico à versão anterior.
M.PASSIVES = {
    { name = "Vigor",            desc = "+6% HP máximo",     stat = "hp",     pct = 0.06 },
    { name = "Fúria Latente",    desc = "+5% ATK",           stat = "atk",    pct = 0.05 },
    { name = "Pele de Aço",      desc = "+7% DEF",           stat = "def",    pct = 0.07 },
    { name = "Olho Clínico",     desc = "+3% de crítico",    stat = "crit",   pct = 0.03 },
    { name = "Espírito de Luta", desc = "+4% ATK e +4% HP",  stat = "hybrid", pct = 0.04 },
}

function M.passiveFor(char)
    return M.PASSIVES[((char.id * 5 + 1) % #M.PASSIVES) + 1]
end

-- ============================================================
-- Self-test (roda via lupa; sem engine)
-- ============================================================
function M.selfTest()
    print("=== Skills.selfTest ===")
    local sample = {
        { id = 1,  normalSkillId = 12, ultimateSkillId = 6,  damageType = 2 },
        { id = 13, normalSkillId = 12, ultimateSkillId = 6,  damageType = 2 },
        { id = 5,  normalSkillId = 2,  ultimateSkillId = 3,  damageType = 2 },
        { id = 99, damageType = 1 }, -- sem ids no dado -> derivação
    }
    for _, c in ipairs(sample) do
        local _, u = M.forCharacter(c)
        local kit = M.kitFor(c)
        print(string.format("id=%d | basico=%s | carregado=%s | ult=%s (%s) | passiva=%s",
            c.id, kit.basic.name, kit.charged.name, u.name, u.cat, kit.passive.name))
        assert(kit.skill == nil and kit.basic and kit.charged and kit.ultimate and kit.passive)
    end
    print("=== fim ===")
end

-- roda o self-test só fora do runtime Cocos (idioma do projeto)
if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
