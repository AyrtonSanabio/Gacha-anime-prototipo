--[[
CombatAudio.lua

Orquestra o som do combate em duas etapas:
  1. inicio: voz + movimento/preparacao coerente;
  2. impacto: tecnica da franquia + contato da familia do golpe.

CombatAudioProfiles e a fonte unica das escolhas. Cortes nao recebem impacto
fisico e sons de franquia nao atravessam para personagens de outro anime.
]]

local CharacterAudio = require("app.logic.CharacterAudio")
local Profiles = require("app.logic.CombatAudioProfiles")
local FrameAudio = require("app.logic.CombatFrameAudio")

local M = {}

local function play(sound)
    if audio and sound then audio.playSound(sound) end
end

local function actionOf(event)
    return event and event.action or "basic"
end

function M.startPlan(event, unit, fxKey)
    return Profiles.startPlan(event, unit, fxKey)
end

function M.impactPlan(fxKey, event, unit)
    return Profiles.impactPlan(fxKey, event, unit)
end

function M.start(unit, event)
    if not audio then return end
    CharacterAudio.playFor(unit, { action = actionOf(event), silentFallback = true })
    if FrameAudio.has(unit, event) then return end
    for _, sound in ipairs(M.startPlan(event, unit)) do play(sound) end
end

function M.impact(fxKey, event, unit)
    if not audio then return end
    if FrameAudio.has(unit, event) then return end
    for _, sound in ipairs(M.impactPlan(fxKey, event, unit)) do play(sound) end
end

-- Esquiva/anulacao: toca o assobio do golpe que passou reto. Nao consulta
-- FrameAudio porque nao houve contato -- nenhum quadro de impacto aconteceu.
function M.dodge(reason)
    if not audio then return end
    for _, sound in ipairs(Profiles.dodgePlan(reason)) do play(sound) end
end

function M.feedback(kind)
    if not audio then return end
    for _, sound in ipairs(Profiles.feedbackPlan(kind)) do play(sound) end
end

function M.hasFramePlan(unit, event)
    return FrameAudio.has(unit, event)
end

function M.framePlan(unit, event)
    return FrameAudio.timelineFor(unit, event)
end

function M.frame(unit, event, sequencePosition, frameIndex)
    if not audio then return end
    for _, sound in ipairs(FrameAudio.soundsAt(
        unit, event, sequencePosition, frameIndex)) do
        play(sound)
    end
end

-- Um grupo representa sons que devem nascer no mesmo instante da timeline.
-- Cada membro aponta para um quadro ja catalogado em CombatFrameAudio, evitando
-- duplicar caminhos de arquivos dentro do JSON de movimentos.
function M.group(unit, event, group)
    if not audio then return end
    local played = {}
    for _, member in ipairs(group and group.members or {}) do
        for _, sound in ipairs(FrameAudio.soundsAt(unit, event,
            member.sequence, member.frame)) do
            if not played[sound] then
                played[sound] = true
                play(sound)
            end
        end
    end
end

function M.hitCount(event)
    if not event or event.support then return 1 end
    local count = #(event.hits or {})
    return math.max(1, math.min(4, count))
end

function M.preload(battleTeams)
    if not audio then return end
    local seen = {}
    local function preload(sound)
        if sound and not seen[sound] then
            seen[sound] = true
            audio.preloadSound(sound)
        end
    end
    local units = {}
    for _, team in ipairs(battleTeams or {}) do
        for _, unit in ipairs(team or {}) do
            units[#units + 1] = unit
            for _, action in ipairs({ "basic", "charged", "ultimate" }) do
                local event = { action = action, actorId = unit.id }
                for _, sound in ipairs(M.startPlan(event, unit)) do preload(sound) end
                for _, sound in ipairs(M.impactPlan(nil, event, unit)) do preload(sound) end
                for _, sound in ipairs(Profiles.feedbackPlan("critical")) do preload(sound) end
                for _, sound in ipairs(Profiles.feedbackPlan("miss")) do preload(sound) end
                for _, entry in ipairs(FrameAudio.timelineFor(unit, event) or {}) do
                    for _, sound in ipairs(entry.sounds or {}) do preload(sound) end
                end
            end
        end
    end
    if #units == 0 then
        for _, sound in ipairs(Profiles.allSounds()) do preload(sound) end
        for _, sound in ipairs(FrameAudio.allSounds()) do preload(sound) end
    end
    CharacterAudio.preloadBattle(#units > 0 and units or nil)
end

return M
