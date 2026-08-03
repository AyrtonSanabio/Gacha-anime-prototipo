local Mailbox = require("app.logic.Mailbox")
local DEFAULT_TEMPLATES = require("app.mail_templates_data")

local M = {}

local function timestamp(value, endOfDay)
    if type(value) == "number" then return value end
    if type(value) ~= "string" then return nil end
    local year, month, day = value:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    if not year then return nil end
    return os.time({
        year = tonumber(year), month = tonumber(month), day = tonumber(day),
        hour = endOfDay and 23 or 0,
        min = endOfDay and 59 or 0,
        sec = endOfDay and 59 or 0,
    })
end

local function valueAtPath(state, path)
    local value = state
    for _, key in ipairs(path or {}) do
        if type(value) ~= "table" then return nil end
        value = value[key]
    end
    return value
end

local function interpolate(value, context)
    return (tostring(value or ""):gsub("{{([%w_]+)}}", function(key)
        return tostring(context[key] or "")
    end))
end

local function addFromTemplate(state, template, context, now, dedupeSuffix)
    context = context or {}
    local trigger = template.trigger or {}
    local dedupeKey = trigger.dedupeKey
    if dedupeKey and dedupeSuffix and dedupeSuffix ~= "" then
        dedupeKey = dedupeKey .. ":" .. tostring(dedupeSuffix)
    end
    return Mailbox.add(state, {
        sender = interpolate(template.sender, context),
        subject = interpolate(template.subject, context),
        body = interpolate(template.body, context),
        attachments = template.attachments,
        expiresIn = template.expiresIn,
        dedupeKey = dedupeKey,
    }, now)
end

function M.sync(state, now, templates)
    now = math.floor(tonumber(now) or os.time())
    templates = templates or DEFAULT_TEMPLATES
    local changed = false
    for _, template in ipairs(templates) do
        local trigger = template.trigger or {}
        local shouldSend = trigger.type == "once"
        if trigger.type == "schedule" then
            local from = timestamp(trigger.notBefore, false)
            local untilTime = timestamp(trigger.notAfter, true)
            shouldSend = (not from or now >= from) and (not untilTime or now <= untilTime)
        elseif trigger.type == "milestone" then
            shouldSend = (tonumber(valueAtPath(state, trigger.path)) or 0)
                >= (tonumber(trigger.atLeast) or 1)
        end
        if shouldSend then
            local _, added = addFromTemplate(state, template, {}, now)
            changed = added or changed
        end
    end
    return changed
end

function M.emit(state, eventName, context, now, templates)
    now = math.floor(tonumber(now) or os.time())
    templates = templates or DEFAULT_TEMPLATES
    context = context or {}
    local changed = false
    for _, template in ipairs(templates) do
        local trigger = template.trigger or {}
        if trigger.type == "event" and trigger.event == eventName then
            local suffix = context.dedupeKey or context.date
            local _, added = addFromTemplate(state, template, context, now, suffix)
            changed = added or changed
        end
    end
    return changed
end

function M.selfTest()
    local now = os.time({ year = 2026, month = 8, day = 10, hour = 12 })
    local state = {
        mail = Mailbox.defaultState(),
        statistics = { battles = { total = 2 } },
    }
    local templates = {
        { sender = "Dev", subject = "Unica", body = "Oi", expiresIn = 10,
            trigger = { type = "once", dedupeKey = "once" } },
        { sender = "Evento", subject = "Janela", body = "Ativo", expiresIn = 10,
            trigger = { type = "schedule", notBefore = "2026-08-01",
                notAfter = "2026-08-31", dedupeKey = "schedule" } },
        { sender = "Marco", subject = "Batalhas", body = "Fez", expiresIn = 10,
            trigger = { type = "milestone", path = { "statistics", "battles", "total" },
                atLeast = 2, dedupeKey = "milestone" } },
        { sender = "Login", subject = "Dia {{day}}", body = "{{reward}}", expiresIn = 10,
            trigger = { type = "event", event = "daily", dedupeKey = "daily" } },
    }
    assert(M.sync(state, now, templates) and #state.mail.messages == 3)
    assert(not M.sync(state, now, templates) and #state.mail.messages == 3)
    assert(M.emit(state, "daily", { day = 2, reward = "20 moedas", dedupeKey = "2026-08-10" },
        now, templates))
    assert(state.mail.messages[4].subject == "Dia 2")
    assert(not M.emit(state, "daily", { day = 2, dedupeKey = "2026-08-10" }, now, templates))
    return true
end

return M
