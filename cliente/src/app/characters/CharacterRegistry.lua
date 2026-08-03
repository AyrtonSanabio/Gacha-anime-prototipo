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
    local character = CharacterData.getById(id)
    if not character then return nil end
    cache[id] = build(character)
    return cache[id]
end

function M.all()
    local out = {}
    for _, character in ipairs(CharacterData.sampleRoster) do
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
    for _, definition in ipairs(M.all()) do
        assert(definition and definition.identity, "definicao de personagem incompleta")
        assert(not seen[definition.id], "id duplicado no registro: " .. tostring(definition.id))
        seen[definition.id] = true
        assert(definition.combat.kit.basic and definition.combat.kit.ultimate,
            "kit incompleto: " .. tostring(definition.id))
    end
    return true
end

return M
