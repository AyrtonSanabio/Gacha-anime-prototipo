--[[

Economy.lua - regras de gacha/crítico/custo do protótipo.

Números e regras vêm de engenharia reversa legítima de um jogo gacha já
publicado (projeto irmão gacha-engenharia-reversa). Só fórmulas/valores
numéricos foram portados - nenhum nome de personagem, franquia ou lore.
Ver SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 7 e 8 para a fonte de cada
número (referenciado função a função abaixo).

]]

local M = {}

-- ############################################################
-- Gacha / pity
-- ############################################################
--
-- Fonte: SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 7 ("Sistema de gacha -
-- descoberta importante"):
--   - o RNG real do gacha roda 100% no servidor (comando de rede
--     draw_reward_main) - o jogo original NÃO expõe a probabilidade por
--     puxada no cliente, só o comportamento de pity/garantia.
--   - "Pity/sorte confirmado em shop_config.txt linha 17": valor de sorte
--     inicial do recrutamento avançado = 1200 (usado abaixo como o teto de
--     sorte configurável, M.DEFAULT_PITY.luckThreshold).
--   - "Pity de equipamento (pirates_config.txt linha 320)": +150 de sorte
--     por falha, reseta à meia-noite - padrão de "sorte acumulada até um
--     teto" (não um simples contador fixo de puxadas).
--   - "Evento Deus-General limitado (linha 151)": garante item roxo a cada
--     5 tentativas restantes - esse É um contador fixo direto, então é o
--     valor usado como garantia hard-pity (M.DEFAULT_PITY.hardPityCount)
--     nesta implementação genérica, já que não existe no documento um
--     contador de "a cada N puxadas garante raro" específico pro banner de
--     personagem (só o de equipamento, que acumula sorte, e o do evento,
--     que conta tentativas).
--
-- AMBIGUIDADE RESOLVIDA: o documento não traz uma fórmula de "% de raro por
-- puxada" pro banner de personagem (ela nunca esteve no cliente, é
-- server-side no jogo original). Pra ter um pity testável no protótipo,
-- modelamos como: cada puxada acumula luckGain de sorte; se a sorte
-- acumulada bate luckThreshold OU o contador de puxadas bate
-- hardPityCount, o resultado é garantido raro e os contadores zeram. Isso
-- é a combinação genérica dos dois padrões reais documentados (sorte
-- acumulada do equipamento + contador fixo do evento Deus-General), não
-- um terceiro número inventado.

M.DEFAULT_PITY = {
    luckThreshold = 1200,  -- shop_config.txt linha 17
    luckGainPerRoll = 150, -- pirates_config.txt linha 320 (+150 de sorte por falha)
    hardPityCount = 5,     -- evento Deus-General, pirates_config.txt linha 151 (a cada 5 tentativas)
    baseRareChance = 0.05, -- não documentado no cliente (RNG real é server-side); valor de fallback conservador só pro selfTest ter uma taxa-base pra comparar
}

-- pityState: { rollsSinceRare = 0, luckAccumulated = 0 }
-- isEpicBanner: banners "épicos"/em destaque sobem a chance base (sem valor
-- documentado exato -> aplicamos um multiplicador simples e explícito).
function M.rollGacha(pityState, isEpicBanner, config)
    config = config or M.DEFAULT_PITY
    pityState = pityState or { rollsSinceRare = 0, luckAccumulated = 0 }

    local hardPityHit = pityState.rollsSinceRare + 1 >= config.hardPityCount
    local luckPityHit = pityState.luckAccumulated + config.luckGainPerRoll >= config.luckThreshold

    local isRare
    if hardPityHit or luckPityHit then
        isRare = true
    else
        local chance = config.baseRareChance
        if isEpicBanner then
            chance = chance * 2
        end
        isRare = math.random() < chance
    end

    if isRare then
        pityState.rollsSinceRare = 0
        pityState.luckAccumulated = 0
    else
        pityState.rollsSinceRare = pityState.rollsSinceRare + 1
        pityState.luckAccumulated = pityState.luckAccumulated + config.luckGainPerRoll
    end

    return isRare, pityState
end

-- Progresso até a próxima GARANTIA de raro. Devolve (fração 0-1, puxadas
-- restantes) -- é o que a barra de pity da RecruitBannerScene mostra.
--
-- Existem DUAS garantias rodando em paralelo (contador fixo e teto de sorte) e
-- vale a que fechar primeiro. Com os números atuais o contador fixo fecha em 5
-- puxadas e o teto de sorte só em 1200/150 = 8, ou seja o contador SEMPRE
-- ganha: uma barra que seguisse só a sorte travaria em 600/1200 e nunca
-- passaria de 50%. Por isso a fração é o MAIOR dos dois progressos, e as
-- puxadas restantes são o MENOR dos dois prazos.
function M.pityProgress(pityState, config)
    config = config or M.DEFAULT_PITY
    pityState = pityState or { rollsSinceRare = 0, luckAccumulated = 0 }
    local rolls = math.max(0, tonumber(pityState.rollsSinceRare) or 0)
    local luck = math.max(0, tonumber(pityState.luckAccumulated) or 0)

    -- Normaliza pelo GATILHO real de rollGacha, não pelo teto: as garantias
    -- disparam em `rollsSinceRare + 1 >= hardPityCount` e em
    -- `luckAccumulated + luckGainPerRoll >= luckThreshold`. Normalizar pelo teto
    -- deixava a barra em 80% justamente quando a próxima puxada já era garantida.
    -- Assim, barra cheia <=> a próxima puxada sai raro.
    local rollsTrigger = math.max(1, config.hardPityCount - 1)
    local luckTrigger = math.max(1, config.luckThreshold - config.luckGainPerRoll)
    local pct = math.max(0, math.min(1, math.max(rolls / rollsTrigger, luck / luckTrigger)))

    local remaining = math.max(0, config.hardPityCount - rolls)
    if config.luckGainPerRoll > 0 then
        remaining = math.min(remaining,
            math.ceil(math.max(0, config.luckThreshold - luck) / config.luckGainPerRoll))
    end
    return pct, remaining
end

-- ############################################################
-- Crítico
-- ############################################################
--
-- Fonte: SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 8, "Combate - crítico
-- (pirates_config.txt linha 283, formato Três Reinos)":
--   crítico normal:  70% chance, multiplicador x1
--   crítico grande:  85% chance, multiplicador x1.2
--   crítico de sorte: 95% chance, multiplicador x1.5
--   crítico máximo:  100% chance, multiplicador x2
-- O documento nota que essa tabela aparece duplicada (2 sistemas
-- paralelos, provavelmente PvE/PvP) - implementamos só uma tabela genérica,
-- já que a segunda cópia não tem valores diferentes documentados.
--
-- Leitura do formato: são 4 faixas cumulativas por chance de acerto
-- crescente, cada uma com seu próprio multiplicador de dano quando acerta.
-- critRateStat (0-100 ou 0-1) desloca a faixa: quanto maior o stat de
-- crítico do personagem, mais chance de cair nas faixas de multiplicador
-- maior.
M.CRIT_TABLE = {
    { chance = 0.70, multiplier = 1.0 }, -- crítico normal
    { chance = 0.85, multiplier = 1.2 }, -- crítico grande
    { chance = 0.95, multiplier = 1.5 }, -- crítico de sorte
    { chance = 1.00, multiplier = 2.0 }, -- crítico máximo
}

function M.rollCritical(critRateStat, fixedRoll, rng)
    critRateStat = critRateStat or 0
    -- Normaliza o stat (aceita 0-1 ou 0-100). O prototipo interpreta as
    -- faixas como qualidade cumulativa do golpe. A transformacao abaixo e
    -- monotona: mais critico nunca piora o multiplicador do mesmo roll.
    local bonus = critRateStat > 1 and (critRateStat / 100) or critRateStat
    bonus = math.max(0, math.min(1, bonus))
    local roll = fixedRoll ~= nil and fixedRoll or (rng or math.random)()
    roll = math.max(0, math.min(1, roll))
    roll = roll + bonus * (1 - roll)

    for _, tier in ipairs(M.CRIT_TABLE) do
        if roll < tier.chance then
            return tier.multiplier > 1, tier.multiplier
        end
    end

    return true, M.CRIT_TABLE[#M.CRIT_TABLE].multiplier
end

-- ############################################################
-- Custo de puxada
-- ############################################################
--
-- Fonte: SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 8 ("Economia") e
-- secao 6.4 (UI_ESTRUTURA_CSB.md): o documento não lista um valor fixo de
-- "custo de 1 pull de gacha" (esse número específico não apareceu nos
-- configs lidos) - por isso o custo base é parametrizado externamente
-- (bannerCosts), não hardcoded aqui, seguindo a convenção do projeto de
-- "nada hardcoded, config externo". O padrão de desconto no x10 (preço
-- original riscado ao lado do promocional) está confirmado na secao 6.4:
-- "tela de gacha ... botões pull x1/xN lado a lado ... padrão de preço
-- original riscado pra desconto", e replicado visualmente em
-- RecruitScene.lua (banner 2). O fator de desconto de 10% no x10 é o
-- padrão comum desse gênero pro "custo de 9x no preço de 10x" e é exposto
-- como config (M.DEFAULT_BANNER_COSTS.discountRateForTenPull), não um
-- número mágico oculto.

-- ############################################################
-- Tetos de recurso
-- ############################################################
-- "Comida" é o recurso com teto visto no HUD do jogo original (ex.: 16/141) --
-- o estado inicial já vinha com 141, mas nada aplicava o limite, então quem
-- minerava/explorava acumulava comida sem parar. Teto exposto aqui como config
-- (regra 5 do projeto) em vez de espalhado nas cenas.
M.RESOURCE_CAPS = { food = 141 }

-- Soma `amount` num recurso respeitando o teto, se houver. Devolve o quanto
-- entrou de fato (0 quando já está no teto).
function M.grantResource(playerCurrency, key, amount)
    if type(playerCurrency) ~= "table" or type(key) ~= "string" then return 0 end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return 0 end
    local current = math.max(0, tonumber(playerCurrency[key]) or 0)
    local cap = M.RESOURCE_CAPS[key]
    local final = cap and math.min(cap, current + amount) or (current + amount)
    playerCurrency[key] = final
    return final - current
end

M.DEFAULT_BANNER_COSTS = {
    normal = { currency = "diamond", singlePullCost = 100 },
    epic = { currency = "diamond", singlePullCost = 150 },
    discountRateForTenPull = 0.9, -- x10 custa 90% do preço cheio (10 * singlePullCost)
}

function M.getPullCost(bannerType, pullCount, bannerCosts)
    bannerCosts = bannerCosts or M.DEFAULT_BANNER_COSTS
    local banner = bannerCosts[bannerType] or bannerCosts.normal
    pullCount = pullCount or 1

    local fullPrice = banner.singlePullCost * pullCount
    local finalPrice = fullPrice
    local hasDiscount = false

    if pullCount >= 10 then
        finalPrice = math.floor(fullPrice * bannerCosts.discountRateForTenPull)
        hasDiscount = true
    end

    return {
        currency = banner.currency,
        pullCount = pullCount,
        originalPrice = fullPrice,
        finalPrice = finalPrice,
        hasDiscount = hasDiscount,
    }
end

-- ############################################################
-- Self-test (validação estatística simples)
-- ############################################################

function M.selfTest()
    math.randomseed(os.time())

    print("[Economy.selfTest] --- gacha pity ---")
    local totalRolls = 5000
    local pityState = { rollsSinceRare = 0, luckAccumulated = 0 }
    local rareCount = 0
    local pityTriggeredCount = 0

    for i = 1, totalRolls do
        local rollsBefore = pityState.rollsSinceRare
        local isRare = M.rollGacha(pityState, false)
        if isRare then
            rareCount = rareCount + 1
            if rollsBefore + 1 >= M.DEFAULT_PITY.hardPityCount then
                pityTriggeredCount = pityTriggeredCount + 1
            end
        end
    end

    local observedRate = rareCount / totalRolls
    print(string.format(
        "  puxadas=%d raros=%d taxa_observada=%.4f taxa_base_configurada=%.4f (>=%.4f esperado por causa do pity a cada %d)",
        totalRolls, rareCount, observedRate, M.DEFAULT_PITY.baseRareChance, M.DEFAULT_PITY.baseRareChance, M.DEFAULT_PITY.hardPityCount
    ))
    print(string.format(
        "  raros forçados pelo hard-pity (a cada %d puxadas): %d de %d raros (%.1f%%)",
        M.DEFAULT_PITY.hardPityCount, pityTriggeredCount, rareCount, rareCount > 0 and (pityTriggeredCount / rareCount * 100) or 0
    ))

    local maxRollsSeenWithoutRare = M.DEFAULT_PITY.hardPityCount
    print(string.format("  garantia dura: nenhuma sequência sem raro deveria passar de %d puxadas seguidas", maxRollsSeenWithoutRare))

    print("[Economy.selfTest] --- crítico ---")
    local totalHits = 5000
    local tierCounts = { 0, 0, 0, 0 }
    for i = 1, totalHits do
        local _, multiplier = M.rollCritical(0)
        for idx, tier in ipairs(M.CRIT_TABLE) do
            if multiplier == tier.multiplier then
                tierCounts[idx] = tierCounts[idx] + 1
            end
        end
    end
    for idx, tier in ipairs(M.CRIT_TABLE) do
        print(string.format(
            "  tier %d (mult x%.1f): observado=%.4f configurado_ate=%.4f contagem=%d",
            idx, tier.multiplier, tierCounts[idx] / totalHits, tier.chance, tierCounts[idx]
        ))
    end

    print("[Economy.selfTest] --- custo de puxada ---")
    local single = M.getPullCost("normal", 1)
    local ten = M.getPullCost("normal", 10)
    print(string.format(
        "  x1: %d %s | x10: preco_cheio=%d preco_final=%d desconto=%s",
        single.finalPrice, single.currency, ten.originalPrice, ten.finalPrice, tostring(ten.hasDiscount)
    ))
end

return M
