local Presets = require("app.logic.CombatPresentationPresets")

local M = {}

local VALID_DOMAINS = { animation = true, real = true }
local VALID_FOCUS = { actor = true, target = true, midpoint = true }

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = copy(child) end
    return result
end

local function addError(errors, message)
    errors[#errors + 1] = message
end

local function validateTrack(errors, values, duration, label)
    local previous = -1
    for index, value in ipairs(values or {}) do
        local time = tonumber(value.time)
        if not time then
            addError(errors, label .. "[" .. index .. "] sem time")
        elseif time < 0 or time > duration then
            addError(errors, label .. "[" .. index .. "] fora da duracao")
        elseif time < previous then
            addError(errors, label .. " fora de ordem")
        end
        previous = time or previous
    end
end

local function validatePhases(errors, phases, duration)
    local startup, active, recovery = phases.startup, phases.active, phases.recovery
    if not startup or not active or not recovery then
        addError(errors, "fases startup/active/recovery obrigatorias")
        return
    end
    local values = { startup[1], startup[2], active[1], active[2], recovery[1], recovery[2] }
    for _, value in ipairs(values) do
        if type(value) ~= "number" then addError(errors, "limite de fase invalido") return end
    end
    if startup[1] ~= 0 or startup[2] ~= active[1] or active[2] ~= recovery[1]
        or recovery[2] ~= duration then
        addError(errors, "fases devem ser contiguas e cobrir toda a duracao")
    end
end

local function compileEvent(event)
    local compiled = copy(event)
    compiled.timeDomain = compiled.timeDomain or "animation"
    if compiled.type == "camera" and compiled.preset then
        compiled = Presets.resolveCamera(compiled)
        compiled.type = "camera"
        compiled.time = event.time
        compiled.timeDomain = event.timeDomain or "animation"
    elseif compiled.type == "contact" then
        compiled.hitstop = Presets.resolveHitstop(compiled)
    end
    return compiled
end

function M.compile(definition, label)
    if type(definition) ~= "table" then return nil, { (label or "move") .. ": definicao ausente" } end
    local compiled = copy(definition)
    local errors = {}
    local duration = tonumber(compiled.duration or 0)
    if duration <= 0 then addError(errors, "duracao deve ser positiva") end
    compiled.duration = duration
    compiled.phases = compiled.phases or {}
    compiled.poses = compiled.poses or {}
    compiled.motion = compiled.motion or {}
    compiled.events = compiled.events or {}

    validatePhases(errors, compiled.phases, duration)
    validateTrack(errors, compiled.poses, duration, "poses")
    validateTrack(errors, compiled.motion, duration, "motion")
    validateTrack(errors, compiled.events, duration, "events")

    local primaryContacts = 0
    for index, event in ipairs(compiled.events) do
        event = compileEvent(event)
        compiled.events[index] = event
        if not VALID_DOMAINS[event.timeDomain] then
            addError(errors, "events[" .. index .. "] usa timeDomain invalido")
        end
        if event.type == "contact" then
            if event.primary then primaryContacts = primaryContacts + 1 end
        elseif event.type == "hold" and tonumber(event.duration or 0) <= 0 then
            addError(errors, "hold sem duracao positiva")
        elseif event.type == "fx_window" then
            local windowDuration = tonumber(event.duration or 0)
            if windowDuration <= 0 or tonumber(event.time or 0) + windowDuration > duration then
                addError(errors, "fx_window fora da duracao do movimento")
            end
        elseif event.type == "camera" and event.focus and not VALID_FOCUS[event.focus] then
            addError(errors, "camera usa foco invalido")
        end
    end
    if primaryContacts ~= 1 then addError(errors, "movimento deve ter exatamente um contato primario") end

    if #errors > 0 then
        local prefix = label and (label .. ": ") or ""
        for index, message in ipairs(errors) do errors[index] = prefix .. message end
        return nil, errors
    end
    compiled.compiledVersion = 4
    return compiled, nil
end

return M
