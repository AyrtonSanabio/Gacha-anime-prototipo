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
    return true
end

return M
