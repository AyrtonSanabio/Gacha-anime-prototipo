local M = {}

M.VERSION = 1
M.STATE = {
    UNREAD = "unread",
    READ = "read",
    ARCHIVED = "archived",
    TRASH = "trash",
}

local VALID_STATE = {}
for _, value in pairs(M.STATE) do VALID_STATE[value] = true end

local DEFAULT_EXPIRY_SECONDS = 30 * 24 * 60 * 60

local LEGACY_MESSAGES = {
    {
        id = "legacy_welcome",
        sender = "Sistema",
        subject = "Presente de boas-vindas",
        body = "Boas-vindas, capitao! Preparamos moedas para ajudar no inicio da sua jornada.",
        reward = 10000,
        ageSeconds = 3 * 24 * 60 * 60,
    },
    {
        id = "legacy_maintenance",
        sender = "Sistema",
        subject = "Compensacao de manutencao",
        body = "Obrigado pela paciencia durante a manutencao. Receba esta compensacao.",
        reward = 5000,
        ageSeconds = 2 * 24 * 60 * 60,
    },
    {
        id = "legacy_anniversary",
        sender = "Equipe de Eventos",
        subject = "Aniversario do servidor",
        body = "A tripulacao cresceu com voce. Celebre o aniversario do servidor com este presente.",
        reward = 20000,
        ageSeconds = 24 * 60 * 60,
    },
    {
        id = "legacy_friend_request",
        sender = "Jogador",
        subject = "Solicitacao de amizade",
        body = "Um jogador enviou uma solicitacao de amizade. Visite a tela de Amigos para responder.",
        ageSeconds = 60 * 60,
    },
}

local function copyAttachments(attachments)
    local result = {}
    for index, attachment in ipairs(attachments or {}) do
        result[index] = {
            type = tostring(attachment.type or "currency"),
            key = tostring(attachment.key or "coin"),
            amount = math.max(0, math.floor(tonumber(attachment.amount) or 0)),
            claimed = attachment.claimed == true,
        }
    end
    return result
end

local function normalizeMessage(message, fallbackId, now)
    message.id = tostring(message.id or fallbackId)
    message.sender = tostring(message.sender or "Sistema")
    message.subject = tostring(message.subject or "Sem assunto")
    message.body = tostring(message.body or "")
    message.date = math.floor(tonumber(message.date) or now)
    message.attachments = copyAttachments(message.attachments)
    message.state = VALID_STATE[message.state] and message.state or M.STATE.UNREAD
    message.expiresAt = math.floor(tonumber(message.expiresAt)
        or (message.date + DEFAULT_EXPIRY_SECONDS))
    return message
end

local function legacyMessage(definition, index, claimed, now)
    local attachments = {}
    if definition.reward then
        attachments[1] = {
            type = "currency",
            key = "coin",
            amount = definition.reward,
            claimed = claimed and claimed[index] == true or false,
        }
    end
    return normalizeMessage({
        id = definition.id,
        sender = definition.sender,
        subject = definition.subject,
        body = definition.body,
        date = now - definition.ageSeconds,
        attachments = attachments,
        state = M.STATE.UNREAD,
        expiresAt = now + DEFAULT_EXPIRY_SECONDS,
    }, definition.id, now)
end

function M.defaultState()
    return {
        version = M.VERSION,
        nextId = 1,
        messages = {},
    }
end

function M.migrate(state, options)
    assert(type(state) == "table", "estado ausente")
    options = options or {}
    local now = math.floor(tonumber(options.now) or os.time())
    local changed = false

    if type(state.mail) ~= "table" then
        state.mail = M.defaultState()
        changed = true
    end
    local mail = state.mail
    local legacyClaimed = type(mail.claimed) == "table" and mail.claimed or nil

    if type(mail.messages) ~= "table" then
        mail.messages = {}
        changed = true
    end
    if type(mail.delivered) ~= "table" then
        mail.delivered = {}
        changed = true
    end
    if options.seedDefaults and #mail.messages == 0 then
        for index, definition in ipairs(LEGACY_MESSAGES) do
            mail.messages[index] = legacyMessage(definition, index, legacyClaimed, now)
        end
        changed = true
    end

    local usedIds = {}
    for index, message in ipairs(mail.messages) do
        local beforeId = message.id
        normalizeMessage(message, "mail_" .. index, now)
        if usedIds[message.id] then
            message.id = message.id .. "_" .. index
        end
        usedIds[message.id] = true
        if beforeId ~= message.id then changed = true end
    end

    local nextId = math.max(1, math.floor(tonumber(mail.nextId) or 1))
    if mail.nextId ~= nextId then
        mail.nextId = nextId
        changed = true
    end
    if mail.version ~= M.VERSION then
        mail.version = M.VERSION
        changed = true
    end
    if mail.claimed ~= nil then
        mail.claimed = nil
        changed = true
    end
    return changed
end

local function mailbox(state)
    assert(type(state) == "table", "estado ausente")
    assert(type(state.mail) == "table", "correio ausente")
    state.mail.messages = state.mail.messages or {}
    state.mail.delivered = state.mail.delivered or {}
    return state.mail
end

function M.find(state, messageId)
    for _, message in ipairs(mailbox(state).messages) do
        if message.id == messageId then return message end
    end
    return nil
end

function M.purgeExpired(state, now)
    now = math.floor(tonumber(now) or os.time())
    local mail = mailbox(state)
    local kept = {}
    local removed = 0
    for _, message in ipairs(mail.messages) do
        if tonumber(message.expiresAt) and message.expiresAt <= now then
            removed = removed + 1
        else
            kept[#kept + 1] = message
        end
    end
    if removed > 0 then mail.messages = kept end
    return removed
end

function M.list(state, bucket)
    bucket = bucket or "inbox"
    local result = {}
    for _, message in ipairs(mailbox(state).messages) do
        local include = bucket == "inbox"
            and (message.state == M.STATE.UNREAD or message.state == M.STATE.READ)
            or bucket == message.state
        if include then result[#result + 1] = message end
    end
    table.sort(result, function(a, b)
        if a.date == b.date then return tostring(a.id) > tostring(b.id) end
        return (tonumber(a.date) or 0) > (tonumber(b.date) or 0)
    end)
    return result
end

function M.unreadCount(state)
    local count = 0
    for _, message in ipairs(mailbox(state).messages) do
        if message.state == M.STATE.UNREAD then count = count + 1 end
    end
    return count
end

function M.add(state, definition, now)
    assert(type(definition) == "table", "mensagem ausente")
    now = math.floor(tonumber(now) or os.time())
    local mail = mailbox(state)
    local dedupeKey = definition.dedupeKey and tostring(definition.dedupeKey) or nil
    if dedupeKey and mail.delivered[dedupeKey] then return nil, false end

    local nextId = math.max(1, math.floor(tonumber(mail.nextId) or 1))
    local message = normalizeMessage({
        id = definition.id or ("mail_" .. now .. "_" .. nextId),
        sender = definition.sender,
        subject = definition.subject,
        body = definition.body,
        date = definition.date or now,
        attachments = definition.attachments,
        state = definition.state or M.STATE.UNREAD,
        expiresAt = definition.expiresAt
            or (now + math.max(1, math.floor(tonumber(definition.expiresIn) or DEFAULT_EXPIRY_SECONDS))),
    }, "mail_" .. now .. "_" .. nextId, now)
    mail.messages[#mail.messages + 1] = message
    mail.nextId = nextId + 1
    if dedupeKey then mail.delivered[dedupeKey] = true end
    return message, true
end

function M.markRead(state, messageId)
    local message = M.find(state, messageId)
    if not message or message.state ~= M.STATE.UNREAD then return false end
    message.state = M.STATE.READ
    return true
end

function M.archive(state, messageId)
    local message = M.find(state, messageId)
    if not message or message.state == M.STATE.TRASH then return false end
    if message.state == M.STATE.ARCHIVED then return false end
    message.state = M.STATE.ARCHIVED
    return true
end

function M.moveToTrash(state, messageId)
    local message = M.find(state, messageId)
    if not message or message.state == M.STATE.TRASH then return false end
    message.state = M.STATE.TRASH
    return true
end

function M.restore(state, messageId)
    local message = M.find(state, messageId)
    if not message or message.state ~= M.STATE.TRASH then return false end
    message.state = M.STATE.READ
    return true
end

function M.moveToInbox(state, messageId)
    local message = M.find(state, messageId)
    if not message or message.state ~= M.STATE.ARCHIVED then return false end
    message.state = M.STATE.READ
    return true
end

function M.emptyTrash(state)
    local mail = mailbox(state)
    local kept = {}
    local removed = 0
    for _, message in ipairs(mail.messages) do
        if message.state == M.STATE.TRASH then
            removed = removed + 1
        else
            kept[#kept + 1] = message
        end
    end
    if removed > 0 then mail.messages = kept end
    return removed
end

function M.claimAttachments(state, messageId)
    local message = M.find(state, messageId)
    if not message then return nil, false end
    local claimed = {}
    for _, attachment in ipairs(message.attachments or {}) do
        if not attachment.claimed and attachment.amount > 0 then
            claimed[#claimed + 1] = attachment
        end
    end
    if #claimed == 0 then return {}, false end
    for _, attachment in ipairs(claimed) do attachment.claimed = true end
    return claimed, true
end

function M.selfTest()
    local now = 2000000
    local old = { mail = { claimed = { true, false, true, false } } }
    assert(M.migrate(old, { seedDefaults = true, now = now }))
    assert(old.mail.version == M.VERSION and #old.mail.messages == 4)
    assert(old.mail.messages[1].attachments[1].claimed == true)
    assert(old.mail.messages[2].attachments[1].claimed == false)
    assert(old.mail.messages[3].attachments[1].claimed == true)
    assert(old.mail.messages[4].attachments[1] == nil)
    assert(type(old.mail.messages[1].body) == "string")
    assert(type(old.mail.messages[1].expiresAt) == "number")
    assert(not M.migrate(old, { seedDefaults = false, now = now }))

    old.mail.messages = {}
    assert(not M.migrate(old, { seedDefaults = false, now = now }),
        "caixa migrada vazia nao pode ser repopulada")

    local added = assert(M.add(old, {
        sender = "Teste",
        subject = "Nova",
        body = "Corpo",
        attachments = { { type = "currency", key = "diamond", amount = 10 } },
        dedupeKey = "teste:1",
        expiresIn = 100,
    }, now))
    assert(not M.add(old, { dedupeKey = "teste:1" }, now))
    assert(M.unreadCount(old) == 1 and M.markRead(old, added.id))
    assert(M.archive(old, added.id) and #M.list(old, "archived") == 1)
    assert(M.moveToTrash(old, added.id) and M.restore(old, added.id))
    local attachments, didClaim = M.claimAttachments(old, added.id)
    assert(didClaim and #attachments == 1 and attachments[1].amount == 10)
    added.expiresAt = now
    assert(M.purgeExpired(old, now) == 1)
    return true
end

return M
