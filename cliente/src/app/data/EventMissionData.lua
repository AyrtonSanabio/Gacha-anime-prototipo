-- Missoes de persistencia dos minijogos. Este arquivo e a unica fonte para
-- intervalos, probabilidades e garantias; as cenas nao conhecem esses numeros.
local M = {}

local COMMON_POOL = {
    { characterId = 20003, weight = 34 }, -- Android 18 (Chines)
    { characterId = 20008, weight = 28 }, -- Buggy (Trobio)
    { characterId = 20010, weight = 24 }, -- Chopper (Natal)
    { characterId = 20039, weight = 12 }, -- Luffy (Angelical)
}

local function mission(drawEvery, featuredId, guaranteedAt, guaranteedId)
    local pool = {}
    for _, entry in ipairs(COMMON_POOL) do
        pool[#pool + 1] = { characterId = entry.characterId, weight = entry.weight }
    end
    pool[#pool + 1] = { characterId = featuredId, weight = 2 }
    return {
        draw = { everyAttempts = drawEvery, pool = pool },
        guarantee = { attempts = guaranteedAt, characterId = guaranteedId },
    }
end

M.events = {
    roulette = mission(10, 20049, 100, 20049),
    eggs = mission(10, 20031, 100, 20031),
    find = mission(10, 20131, 100, 20131),
    rps = mission(10, 20030, 100, 20030),
    dice = mission(10, 20064, 100, 20064),
    hammer = mission(10, 20130, 100, 20130),
    luckycat = mission(10, 20025, 100, 20025),
    treasure = mission(10, 20132, 100, 20132),
    hilo = mission(10, 20066, 100, 20066),
}

return M
