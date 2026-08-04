-- Fonte canonica de leitura de personagens.
--
-- Os arquivos legados continuam sendo os produtores dos dados enquanto a
-- migracao e incremental. Consumidores novos devem depender apenas deste
-- modulo para identidade, kit, arte, audio e rig de um personagem.
local CharacterData = require("app.logic.CharacterData")
local KitCatalog = require("app.characters.KitCatalog")
local Skills = require("app.logic.Skills")
local CharacterAudio = require("app.logic.CharacterAudio")
local CombatAudioProfiles = require("app.logic.CombatAudioProfiles")
local RigData = require("app.rig_data")
local ArtBounds = require("app.logic.art_bounds")

local M = {}
local cache = {}
local identityById = {}
local rosterByAnime = {}

for _, character in ipairs(CharacterData.sampleRoster) do
    identityById[character.id] = character
    local anime = character.anime
    rosterByAnime[anime] = rosterByAnime[anime] or {}
    rosterByAnime[anime][#rosterByAnime[anime] + 1] = character
end

local function presentationFor(character)
    local fullbody = character.fullbody or character.figure or character.art
    local portrait = character.portrait or character.icon
    return {
        fullbody = fullbody,
        portrait = portrait,
        rig = RigData[character.id],
        fullbodyBounds = fullbody and ArtBounds[fullbody] or nil,
        portraitBounds = portrait and ArtBounds[portrait] or nil,
    }
end

local function build(character)
    local normal, ultimate = Skills.forCharacter(character)
    local customKit = KitCatalog.get(character.id)
    local kit = Skills.kitFor(character)
    return {
        id = character.id,
        identity = character,
        progression = {
            rarityCode = character.rarityCode,
            rarityName = character.rarityName,
            stars = character.stars,
            recruitable = character.recruitable,
            startingLevel = character.startingLevel,
        },
        combat = {
            class = kit.class or character.charType or character.class,
            damageType = character.damageType,
            kit = kit,
            hasCustomKit = customKit ~= nil,
            normalSkill = normal,
            ultimateSkill = ultimate,
        },
        presentation = presentationFor(character),
        audio = {
            voice = CharacterAudio.voiceFile(character),
            franchise = CombatAudioProfiles.franchiseFor(character),
        },
    }
end

function M.get(id)
    id = tonumber(id)
    if not id then return nil end
    if cache[id] then return cache[id] end
    local character = M.identity(id)
    if not character then return nil end
    cache[id] = build(character)
    return cache[id]
end

-- Leituras leves para telas de lista. Elas evitam montar kit, audio e rig de
-- todos os personagens quando o consumidor precisa apenas da identidade.
function M.identity(id)
    return identityById[tonumber(id)]
end

function M.roster()
    return CharacterData.sampleRoster
end

function M.byAnime(animeName)
    return rosterByAnime[animeName] or {}
end

function M.animes()
    return CharacterData.ANIMES
end

function M.classes()
    return CharacterData.CLASSES
end

function M.classLabel(classKey)
    return CharacterData.CLASS_LABEL[classKey]
end

function M.classDefinition(classKey)
    for _, definition in ipairs(CharacterData.CLASSES) do
        if definition.key == classKey then return definition end
    end
    return nil
end

function M.rarityLetters()
    return CharacterData.RARITY_LETTER
end

function M.all()
    local out = {}
    for _, character in ipairs(M.roster()) do
        out[#out + 1] = M.get(character.id)
    end
    return out
end

function M.invalidate(id)
    if id then
        cache[tonumber(id)] = nil
    else
        cache = {}
    end
end

function M.selfTest()
    local seen = {}
    assert(#M.roster() == #CharacterData.sampleRoster, "roster canonico divergente")
    for _, definition in ipairs(M.all()) do
        assert(definition and definition.identity, "definicao de personagem incompleta")
        assert(not seen[definition.id], "id duplicado no registro: " .. tostring(definition.id))
        seen[definition.id] = true
        assert(M.identity(definition.id) == definition.identity,
            "indice de identidade divergente: " .. tostring(definition.id))
        assert(definition.combat.kit.basic and definition.combat.kit.ultimate,
            "kit incompleto: " .. tostring(definition.id))
    end
    return true
end

return M
