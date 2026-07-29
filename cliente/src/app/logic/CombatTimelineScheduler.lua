local M = {}

local function copyEntry(value, order)
    local copy = {}
    for key, child in pairs(value or {}) do copy[key] = child end
    copy._order = order
    return copy
end

function M.sorted(values)
    local copy = {}
    for index, value in ipairs(values or {}) do copy[index] = copyEntry(value, index) end
    table.sort(copy, function(left, right)
        local leftTime, rightTime = tonumber(left.time or 0), tonumber(right.time or 0)
        if leftTime == rightTime then return left._order < right._order end
        return leftTime < rightTime
    end)
    return copy
end

function M.pauses(definition)
    local values = {}
    for _, event in ipairs(definition and definition.events or {}) do
        local duration = event.type == "hold" and tonumber(event.duration or 0)
            or tonumber(event.hitstop or 0)
        if (event.type == "hold" or event.type == "contact") and duration > 0 then
            values[#values + 1] = {
                time = tonumber(event.time or 0),
                duration = duration,
                kind = event.type,
            }
        end
    end
    table.sort(values, function(left, right) return left.time < right.time end)
    return values
end

function M.playbackTime(definition, value, scale, includeSame, timeDomain)
    local logical = math.max(0, tonumber(value or 0))
    scale = tonumber(scale or 1)
    if timeDomain == "real" then return logical * scale end

    local paused = 0
    for _, pause in ipairs(M.pauses(definition)) do
        if pause.time < logical or (includeSame and pause.time <= logical) then
            paused = paused + pause.duration
        end
    end
    return (logical + paused) * scale
end

function M.duration(definition, scale)
    if not definition then return 0 end
    return M.playbackTime(definition, definition.duration, scale, true, "animation")
end

function M.schedule(definition, scale)
    local schedule = {}
    for _, event in ipairs(M.sorted(definition and definition.events or {})) do
        event._playbackTime = M.playbackTime(definition, event.time, scale, false,
            event.timeDomain or "animation")
        schedule[#schedule + 1] = event
    end
    table.sort(schedule, function(left, right)
        if left._playbackTime == right._playbackTime then return left._order < right._order end
        return left._playbackTime < right._playbackTime
    end)
    return schedule
end

function M.trace(definition, scale)
    local result = {}
    for _, event in ipairs(M.schedule(definition, scale)) do
        result[#result + 1] = {
            order = event._order,
            type = event.type,
            logicalTime = tonumber(event.time or 0),
            playbackTime = event._playbackTime,
            timeDomain = event.timeDomain or "animation",
        }
    end
    return result
end

function M.logicalAtPlayback(definition, playback, scale)
    local wanted = math.max(0, tonumber(playback or 0)) / math.max(.0001, tonumber(scale or 1))
    local logical, consumed = wanted, 0
    for _, pause in ipairs(M.pauses(definition)) do
        local start = pause.time + consumed
        if wanted < start then break end
        if wanted <= start + pause.duration then return pause.time end
        consumed = consumed + pause.duration
        logical = wanted - consumed
    end
    return math.min(tonumber(definition and definition.duration or logical), logical)
end

return M
