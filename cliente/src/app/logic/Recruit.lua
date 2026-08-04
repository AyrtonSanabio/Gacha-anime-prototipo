--[[
Recruit.lua -- lógica dos banners de recrutamento multi-anime (2026-07-10).

Regras decididas pelo usuário:
- Cada ANIME tem um banner (animes.lua); dentro do banner há 2 POOLS lado a
  lado (ref. foto "Pirate"/"Great Pirate"): normal e premium.
- Cada pool tem 1 recruta GRÁTIS a cada 2 HORAS (relógio real, persistido).
- Pool normal: paga em MOEDA e não dá Roxo (padrão B1/B2 do questionário).
- Pool premium: paga em DIAMANTE, usa o PITY real (Economy.rollGacha, sorte
  1200/+150, hard 5) e é o único que entrega Roxo.
- Dá pra filtrar a roleta por CLASSE (mesmo custo, padrão B5).
]]

local M = {}

local Economy = require("app.logic.Economy")
local CharacterRegistry = require("app.characters.CharacterRegistry")
local CharacterCollection = require("app.services.CharacterCollectionService")
local ThemeData = require("app.data.RecruitThemeData")

M.FREE_COOLDOWN = 2 * 60 * 60 -- 2 horas (decisão do usuário)

-- preços por puxada (x10 aplica o desconto padrão de 10% do Economy)
M.POOLS = {
    normal  = { key = "normal",  label = "Recruta",         currency = "coin",    price1 = 20000, epic = false },
    premium = { key = "premium", label = "Recruta Suprema", currency = "diamond", price1 = 150,   epic = true },
}
M.POOL_ORDER = { "normal", "premium" }

-- chance de "raro" (Azul) no pool normal -- o premium usa o pity do Economy
M.NORMAL_RARE_CHANCE = 0.10

-- letra de tier por raridade (pro reveal de personagem raro) -- alias da
-- fonte única em CharacterData, pra nunca divergir do resto do jogo
M.TIER_LETTER = CharacterRegistry.rarityLetters()

-- ------------------------------------------------------------------
-- BANNER EM DESTAQUE COM PRAZO (rate-up rotativo)
-- ------------------------------------------------------------------
-- Um anime por vez fica "em destaque" por BANNER_ROTATION_DAYS, com contagem
-- regressiva visivel e chance de raro melhor no pool premium. Quando o prazo
-- acaba, passa pro proximo anime da lista de animes.lua.
--
-- A rotacao e DETERMINISTICA a partir de uma ancora fixa: sem servidor, a janela
-- tem que ser calculavel so com o relogio local, senao cada boot sortearia um
-- destaque diferente. Nenhum anime fica bloqueado -- todos continuam
-- recrutaveis o tempo todo; o destaque muda a TAXA, nao o acesso. Bloquear
-- conteudo por prazo num prototipo local so criaria frustracao sem retorno.
M.BANNER_ROTATION_DAYS = 7
-- ancora: 05/01/2026, uma segunda-feira (janelas caem sempre no mesmo dia)
M.BANNER_EPOCH = os.time({ year = 2026, month = 1, day = 5, hour = 0, min = 0, sec = 0 })

-- pity do banner em destaque: mesma estrutura do Economy, so com a chance base
-- dobrada. Fica aqui (config), nao espalhado na cena.
M.FEATURED_RARE_MULTIPLIER = 2.0

local function animeList()
    return CharacterRegistry.animes() or {}
end

local function themeIndex()
    local out = {}
    for index, banner in ipairs(ThemeData.banners) do
        out[banner.key] = { definition = banner, index = index }
    end
    return out
end

local THEMES = themeIndex()

function M.themeSelection(key)
    return "theme:" .. tostring(key)
end

function M.isThemeSelection(value)
    return type(value) == "string" and value:sub(1, 6) == "theme:"
end

function M.themeFor(value)
    local key = M.isThemeSelection(value) and value:sub(7) or value
    return THEMES[key] and THEMES[key].definition or nil
end

function M.themedBanners(now)
    now = now or os.time()
    local duration = ThemeData.rotationDays * 86400
    local epoch = os.time(ThemeData.epoch)
    local cycle = math.floor((now - epoch) / duration)
    local activeIndex = (cycle % #ThemeData.banners + #ThemeData.banners) % #ThemeData.banners + 1
    local activeStart = epoch + cycle * duration
    local out = {}
    for index, definition in ipairs(ThemeData.banners) do
        local offset = (index - activeIndex + #ThemeData.banners) % #ThemeData.banners
        out[#out + 1] = {
            definition = definition,
            active = index == activeIndex,
            startsAt = activeStart + offset * duration,
            endsAt = activeStart + (offset + 1) * duration,
            remaining = index == activeIndex and math.max(0, activeStart + duration - now) or nil,
        }
    end
    return out
end

function M.themePeriod(value, now)
    local theme = M.themeFor(value)
    if not theme then return nil end
    for _, entry in ipairs(M.themedBanners(now)) do
        if entry.definition.key == theme.key then return entry end
    end
end

-- indice (1-based) do anime em destaque agora, e quantos segundos faltam
function M.featuredIndexAt(now)
    now = now or os.time()
    local lista = animeList()
    if #lista == 0 then return nil, 0 end
    local janela = M.BANNER_ROTATION_DAYS * 24 * 60 * 60
    local decorrido = now - M.BANNER_EPOCH
    local ciclo = math.floor(decorrido / janela)
    -- math.fmod preserva o sinal; usamos modulo real pra datas antes da ancora
    local idx = (ciclo % #lista + #lista) % #lista + 1
    local fim = M.BANNER_EPOCH + (ciclo + 1) * janela
    return idx, math.max(0, fim - now)
end

-- { name, slug, restante, termina } do banner em destaque, ou nil se nao ha animes
function M.featuredBanner(now)
    local idx, restante = M.featuredIndexAt(now)
    if not idx then return nil end
    local a = animeList()[idx]
    if not a then return nil end
    return { name = a.name, slug = a.slug, restante = restante,
             termina = (now or os.time()) + restante }
end

function M.isFeatured(animeName, now)
    if M.isThemeSelection(animeName) then
        local period = M.themePeriod(animeName, now)
        return period and period.active or false
    end
    if M.isAllAnime(animeName) then return false end
    local b = M.featuredBanner(now)
    return b ~= nil and b.name == animeName
end

-- contagem regressiva legivel: "2d 14h" / "14h 03m" / "03m" / "<1m"
function M.formatCountdown(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then return string.format("%dd %02dh", d, h) end
    if h > 0 then return string.format("%dh %02dm", h, m) end
    if m > 0 then return string.format("%dm", m) end
    return "<1m"
end

-- config de pity a usar: em destaque, chance base dobrada
function M.pityConfigFor(animeName, now)
    if not M.isFeatured(animeName, now) then return nil end -- nil = padrao do Economy
    local base = Economy.DEFAULT_PITY
    return {
        luckThreshold = base.luckThreshold,
        luckGainPerRoll = base.luckGainPerRoll,
        hardPityCount = base.hardPityCount,
        baseRareChance = base.baseRareChance * M.FEATURED_RARE_MULTIPLIER,
    }
end

M.ALL_ANIME_NAME = "Todos os Animes"
M.ALL_ANIME_SLUG = "todos"

function M.isAllAnime(animeName)
    return animeName == M.ALL_ANIME_NAME or animeName == M.ALL_ANIME_SLUG or animeName == "Todos"
end

local function rosterFor(animeName)
    local theme = M.themeFor(animeName)
    if theme then
        local roster = {}
        for _, id in ipairs(theme.featuredIds or {}) do
            local character = CharacterRegistry.identity(id)
            if character and character.recruitable then roster[#roster + 1] = character end
        end
        return roster
    end
    if M.isAllAnime(animeName) then
        return CharacterRegistry.roster()
    end
    return CharacterRegistry.byAnime(animeName)
end

function M.rosterForSelection(selection)
    return rosterFor(selection)
end

function M.priceFor(poolKey, count)
    local pool = M.POOLS[poolKey]
    local full = pool.price1 * count
    if count >= 10 then
        return math.floor(full * Economy.DEFAULT_BANNER_COSTS.discountRateForTenPull), full
    end
    return full, full
end

-- ------------------------------------------------------------------
-- Free timer (por anime+pool, persistido em shared.recruit.freeAt)
-- ------------------------------------------------------------------
local function freeKey(animeSlug, poolKey)
    return animeSlug .. "__" .. poolKey
end

function M.freeRemaining(shared, animeSlug, poolKey, now)
    now = now or os.time()
    local at = (shared.recruit.freeAt or {})[freeKey(animeSlug, poolKey)]
    if not at then return 0 end -- nunca usado = grátis já disponível
    return math.max(0, (at + M.FREE_COOLDOWN) - now)
end

function M.markFreeUsed(shared, animeSlug, poolKey, now)
    shared.recruit.freeAt = shared.recruit.freeAt or {}
    shared.recruit.freeAt[freeKey(animeSlug, poolKey)] = now or os.time()
end

function M.formatRemaining(sec)
    local h = math.floor(sec / 3600)
    local m = math.ceil((sec % 3600) / 60)
    if m == 60 then h = h + 1; m = 0 end
    if h > 0 then return h .. "h" .. string.format("%02d", m) .. "m" end
    if m > 1 then return m .. "m" end
    return "<1m"
end

-- ------------------------------------------------------------------
-- Sorteio
-- ------------------------------------------------------------------
-- candidatos recrutáveis do anime, respeitando faixa de raridade e classe.
-- maxRarity nil = sem teto (se um tier acima de Roxo entrar no roster um dia,
-- ele já participa em vez de sumir silenciosamente do gacha)
function M.candidates(animeName, classFilter, minRarity, maxRarity)
    local out = {}
    for _, c in ipairs(rosterFor(animeName)) do
        if c.recruitable
            and c.rarityCode >= (minRarity or 0)
            and (maxRarity == nil or c.rarityCode <= maxRarity)
            and (classFilter == nil or c.charType == classFilter) then
            out[#out + 1] = c
        end
    end
    return out
end

function M.hasCandidates(animeName, classFilter)
    return #M.candidates(animeName, classFilter, 0, nil) > 0
end

function M.collectionProgress(shared, animeName)
    local total, owned = 0, 0
    for _, character in ipairs(rosterFor(animeName)) do
        if character.recruitable then
            total = total + 1
            if CharacterCollection.isOwned(shared, character.id) then
                owned = owned + 1
            end
        end
    end
    return { owned = owned, total = total, remaining = math.max(0, total - owned) }
end

-- uma puxada num pool. Devolve { character, isRare, status } ou nil+motivo
-- (anime sem elenco). NÃO cobra -- quem chama decide (free ou pago).
function M.rollOne(shared, animeName, poolKey, classFilter)
    local pool = M.POOLS[poolKey]
    local isRare
    local pityBefore
    if pool.epic then
        -- foto do pity ANTES do sorteio: se o elenco filtrado não tiver nenhum
        -- tier raro, a garantia não pode ser cobrada (ver abaixo)
        pityBefore = {
            rollsSinceRare = shared.gachaPity.rollsSinceRare or 0,
            luckAccumulated = shared.gachaPity.luckAccumulated or 0,
        }
        -- pityConfigFor devolve nil fora do destaque (= config padrao do Economy)
        local rare, newPity = Economy.rollGacha(shared.gachaPity, true,
            M.pityConfigFor(animeName))
        shared.gachaPity = newPity
        isRare = rare
    else
        isRare = math.random() < M.NORMAL_RARE_CHANCE
    end

    -- faixa de raridade do resultado: raro = Azul+ (premium chega ao topo,
    -- normal para no Azul); comum = Branco/Verde
    local minR, maxR
    if isRare then
        minR = 2
        if not pool.epic then maxR = 2 end -- premium fica sem teto de raridade
    else
        minR, maxR = 0, 1
    end

    local cands = M.candidates(animeName, classFilter, minR, maxR)
    -- Se o tier sorteado nao existe na classe ativa, mantem a classe e relaxa
    -- apenas a raridade. Um filtro nunca deve entregar outra classe.
    if #cands == 0 and classFilter ~= nil then
        cands = M.candidates(animeName, classFilter, 0, nil)
    end
    if #cands == 0 and classFilter == nil then
        cands = M.candidates(animeName, nil, 0, nil)
    end
    if #cands == 0 and classFilter ~= nil then return nil, "classe sem elenco" end
    if #cands == 0 then return nil, "anime sem elenco" end

    local c = cands[math.random(#cands)]
    local actualRare = c.rarityCode >= 2
    if pool.epic then
        if actualRare and not isRare then
            -- Um elenco sem tiers comuns (Jujutsu hoje) força fallback raro. Esse
            -- resultado precisa quitar o pity, em vez de acumulá-lo escondido.
            shared.gachaPity.rollsSinceRare = 0
            shared.gachaPity.luckAccumulated = 0
        elseif isRare and not actualRare then
            -- Caso espelhado: a garantia disparou, mas o recorte ativo (anime +
            -- filtro de classe) não tem NENHUM tier raro, então o fallback
            -- entregou um comum. Devolver o pity ao estado anterior mantém a
            -- garantia armada em vez de engoli-la -- sem isso, um recorte só de
            -- comuns (ex.: Dragon Ball + Skill/Magia) zerava o pity a cada 5
            -- puxadas e nunca pagava.
            shared.gachaPity.rollsSinceRare = pityBefore.rollsSinceRare
            shared.gachaPity.luckAccumulated = pityBefore.luckAccumulated
        end
    end
    isRare = actualRare
    local status = CharacterCollection.grant(shared, c.id)
    return { character = c, isRare = isRare, status = status }
end

-- destaque de cada pool no banner (determinístico): premium mostra o melhor
-- Roxo do anime, normal o primeiro Azul -- cai pro que existir
function M.featuredFor(animeName, poolKey)
    local want = M.POOLS[poolKey].epic and 3 or 2
    local best
    for _, c in ipairs(rosterFor(animeName)) do
        if c.recruitable then
            if c.rarityCode == want then return c end
            if not best or c.rarityCode > best.rarityCode then best = c end
        end
    end
    return best
end

return M
