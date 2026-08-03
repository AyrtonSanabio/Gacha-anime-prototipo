local Mailbox = require("app.logic.Mailbox")
local StateService = require("app.services.StateService")

local M = {}

local function commitIfChanged(state, changed)
    if changed then StateService.commit(state) end
    return changed
end

function M.purgeExpired(state, now)
    local removed = Mailbox.purgeExpired(state, now)
    if removed > 0 then StateService.commit(state) end
    return removed
end

function M.messages(state, bucket, now)
    M.purgeExpired(state, now)
    return Mailbox.list(state, bucket)
end

function M.open(state, messageId)
    local message = Mailbox.find(state, messageId)
    if not message then return nil end
    commitIfChanged(state, Mailbox.markRead(state, messageId))
    return message
end

function M.archive(state, messageId)
    return commitIfChanged(state, Mailbox.archive(state, messageId))
end

function M.trash(state, messageId)
    return commitIfChanged(state, Mailbox.moveToTrash(state, messageId))
end

function M.restore(state, messageId)
    return commitIfChanged(state, Mailbox.restore(state, messageId))
end

function M.moveToInbox(state, messageId)
    return commitIfChanged(state, Mailbox.moveToInbox(state, messageId))
end

function M.emptyTrash(state)
    local removed = Mailbox.emptyTrash(state)
    if removed > 0 then StateService.commit(state) end
    return removed
end

function M.claim(state, messageId)
    local message = Mailbox.find(state, messageId)
    if not message then return false, "not_found" end
    local pending = {}
    for _, attachment in ipairs(message.attachments or {}) do
        if not attachment.claimed and attachment.amount > 0 then
            local validCurrency = attachment.type == "currency"
                and (attachment.key == "coin" or attachment.key == "diamond"
                    or attachment.key == "energy" or attachment.key == "food")
            local validItem = attachment.type == "item" and attachment.key ~= ""
            if not validCurrency and not validItem then return false, "invalid_attachment" end
            pending[#pending + 1] = attachment
        end
    end
    if #pending == 0 then return false, "already_claimed" end

    for _, attachment in ipairs(pending) do
        if attachment.type == "currency" then
            StateService.addCurrency(state, attachment.key, attachment.amount)
        else
            state.inventory = state.inventory or {}
            state.inventory[attachment.key] = (state.inventory[attachment.key] or 0) + attachment.amount
        end
    end
    local claimed = Mailbox.claimAttachments(state, messageId)
    StateService.commit(state)
    return true, claimed
end

function M.selfTest()
    local saves = 0
    local state = {
        playerCurrency = { coin = 0, diamond = 0, energy = 0, food = 0 },
        inventory = {},
        mail = Mailbox.defaultState(),
        save = function() saves = saves + 1 end,
    }
    local message = assert(Mailbox.add(state, {
        attachments = {
            { type = "currency", key = "coin", amount = 50 },
            { type = "item", key = "xp_low", amount = 2 },
        },
    }, 1000))
    assert(M.open(state, message.id) == message and saves == 1)
    local ok = M.claim(state, message.id)
    assert(ok and state.playerCurrency.coin == 50 and state.inventory.xp_low == 2)
    assert(saves == 2)
    assert(not M.claim(state, message.id))
    assert(M.trash(state, message.id) and M.emptyTrash(state) == 1)
    return true
end

return M
