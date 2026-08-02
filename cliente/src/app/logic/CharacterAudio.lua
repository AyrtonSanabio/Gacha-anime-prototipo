--[[
CharacterAudio.lua

Voz/som por personagem (espec §9). Toca a voz REAL de um personagem quando há
uma mapeada e o arquivo existe; senão dá um feedback genérico (ou silêncio, se
pedido). Módulo pequeno e sem estado.

SITUAÇÃO DOS DADOS: cinco vozes nomeadas já estavam presentes no protótipo.
Todos os demais personagens usam falas genéricas originais geradas localmente,
separadas por básico, carregado e ultimate. Nenhuma biblioteca externa é copiada
automaticamente porque sua licença/origem precisa ser verificada primeiro.

COMO POPULAR VOZES REAIS (quando o usuário decidir):
  1. Escolher o personagem (id do roster) e um clipe da biblioteca.
  2. Converter o clipe pra MP3 (formato que o engine já usa em todo o projeto)
     e colocar em cliente/res/sounds/voices/ -- ex.: voices/hero_013.mp3.
     (o engine desta build toca .mp3; ogg/wav não são garantidos no win32.)
  3. Registrar aqui: M.VOICES[13] = "voices/hero_013.mp3".
  Documentar a origem do asset no relatório/README (regra do projeto).
]]

local M = {}

-- pasta padrão das vozes dentro de res/sounds
M.VOICE_DIR = "voices/"

-- mapeamento id do personagem -> arquivo de voz (relativo a res/sounds/).
-- Vozes ORIGINAIS extraidas (One Piece), convertidas p/ mp3 em res/sounds/voices/.
-- Expandir conforme mais personagens do roster casarem com o acervo de vozes.
M.VOICES = {
    [34]    = "voices/bartolomeo.mp3",   -- Bartolomeo
    [46]    = "voices/smoker.mp3",       -- Smoker
    [57]    = "voices/cavendish.mp3",    -- Cavendish
    [20036] = "voices/katakuri.mp3",     -- Charlotte Katakuri
    [20037] = "voices/kizaru.mp3",       -- Borsalino / Kizaru
}

-- O nome-base cobre futuras skins do mesmo personagem sem exigir um id novo no
-- mapa. As chaves são normalizadas por canonicalName().
M.VOICES_BY_BASE = {
    bartolomeo         = "voices/bartolomeo.mp3",
    smoker             = "voices/smoker.mp3",
    cavendish          = "voices/cavendish.mp3",
    charlottekatakuri  = "voices/katakuri.mp3",
    borsalinokizaru    = "voices/kizaru.mp3",
}

-- Falas curtas selecionadas na Oficina. Sao acionadas apenas nas acoes em que
-- fazem sentido; nao substituem toda interacao de menu do personagem.
M.ACTION_VOICES_BY_BASE = {
    monkeydluffy = {
        charged = "voices/franchise/one_piece/luffy_gomu_gomu_no.mp3",
        ultimate = "voices/franchise/one_piece/luffy_gomu_gomu_no.mp3",
    },
    narutouzumaki = {
        ultimate = "voices/franchise/naruto/naruto_attack.mp3",
    },
    ryomensukuna = {
        ultimate = "voices/franchise/jujutsu/sukuna_attack.mp3",
    },
}

-- Feedback de interface e falas de batalha são separados: clicar num card não
-- deve gritar como se o personagem estivesse atacando.
M.GENERIC_INTERACTION = {
    "sfx_select.mp3", "sfx_team_confirm.mp3", "sfx_add_to_team.mp3",
}
-- Voz generica de batalha foi removida: uma skin sem fala propria fica muda.
M.ACTION_VOICES = {}

local function canonicalName(value)
    return string.lower(tostring(value or "")):gsub("[^%w]", "")
end

-- arquivo de voz real mapeado pra um personagem (ou nil)
function M.voiceFile(char)
    if not char or not char.id then return nil end
    local byId = M.VOICES[tonumber(char.id)]
    if byId then return byId end
    return M.VOICES_BY_BASE[canonicalName(char.baseCharacter or char.name)]
end

function M.actionVoiceFile(char, action)
    if not char or not char.id or not action then return nil end
    local byCharacter = M.ACTION_VOICES[tonumber(char.id)]
    if byCharacter and byCharacter[action] then return byCharacter[action] end
    local byBase = M.ACTION_VOICES_BY_BASE[canonicalName(char.baseCharacter or char.name)]
    return byBase and byBase[action] or nil
end

-- Som genérico determinístico por id (não fica aleatório entre execuções).
-- Com action, devolve uma fala de batalha; sem action, feedback de interface.
function M.genericFor(char, action)
    if action then return nil end
    local id = (char and char.id) or 1
    local pool = M.GENERIC_INTERACTION
    return pool[(id % #pool) + 1]
end

-- existência de um som (guardado: fora do Cocos, assume que existe)
local function soundExists(rel)
    if not cc or not cc.FileUtils then return true end
    return cc.FileUtils:getInstance():isFileExist(rel)
end

-- true se o personagem tem voz real jogável (mapeada E arquivo presente)
function M.hasRealVoice(char)
    local vf = M.voiceFile(char)
    return vf ~= nil and soundExists("sounds/" .. vf)
end

-- toca o som do personagem. opts.silentFallback = true não toca nada quando
-- não há voz real (usado na batalha, pra não spammar som genérico). Devolve
-- true se tocou uma VOZ REAL, false caso contrário.
function M.playFor(char, opts)
    opts = opts or {}
    if not char then return false end
    if not audio then return false end -- fora do runtime (teste)
    local vf = M.actionVoiceFile(char, opts.action) or M.voiceFile(char)
    if vf and soundExists("sounds/" .. vf) then
        audio.playSound("sounds/" .. vf)
        return true
    end
    local fallback = M.genericFor(char, opts.action)
    if not opts.silentFallback and fallback then
        audio.playSound("sounds/" .. fallback)
    end
    return false
end

-- Preload das falas usadas no combate para não engasgar no primeiro turno.
function M.preloadBattle(units)
    if not audio then return end
    local seen = {}
    local function preload(rel)
        if rel and not seen[rel] and soundExists("sounds/" .. rel) then
            seen[rel] = true
            audio.preloadSound("sounds/" .. rel)
        end
    end
    if type(units) == "table" then
        for _, unit in ipairs(units) do
            preload(M.voiceFile(unit))
            for _, action in ipairs({ "basic", "charged", "ultimate" }) do
                preload(M.actionVoiceFile(unit, action))
            end
        end
        return
    end
    for _, rel in pairs(M.VOICES) do preload(rel) end
    for _, rel in pairs(M.VOICES_BY_BASE) do preload(rel) end
    for _, actions in pairs(M.ACTION_VOICES) do
        for _, rel in pairs(actions) do preload(rel) end
    end
    for _, actions in pairs(M.ACTION_VOICES_BY_BASE) do
        for _, rel in pairs(actions) do preload(rel) end
    end
end

-- relatório de cobertura (quantos do roster têm voz real) -- útil pra documentar
function M.coverage()
    local CharacterData = require("app.logic.CharacterData")
    local total, withVoice = 0, 0
    for _, c in ipairs(CharacterData.sampleRoster) do
        total = total + 1
        if M.hasRealVoice(c) then withVoice = withVoice + 1 end
    end
    return withVoice, total
end

function M.selfTest()
    print("=== CharacterAudio.selfTest ===")
    local c1 = { id = 1 }
    local c13 = { id = 13 }
    print("voz real de id 1 (deve ser nil):", tostring(M.voiceFile(c1)))
    print("fallback generico id 1:", M.genericFor(c1))
    print("fallback generico id 13:", M.genericFor(c13))
    -- simula um mapeamento pra provar a API
    M.VOICES[13] = "voices/hero_013.mp3"
    print("voz mapeada de id 13:", M.voiceFile(c13))
    M.VOICES[13] = nil
    local wv, total = M.coverage()
    print(string.format("cobertura de voz: %d/%d personagens", wv, total))
    print("=== fim ===")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
