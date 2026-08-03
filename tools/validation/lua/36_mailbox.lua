test("mailbox_legacy_migration", function()
    local Mailbox = require("app.logic.Mailbox")
    assert(Mailbox.selfTest())

    local now = 3000000
    local state = { mail = { claimed = { false, true, false, false } } }
    assert(Mailbox.migrate(state, { seedDefaults = true, now = now }))
    local messages = state.mail.messages
    assert(#messages == 4)
    assert(messages[1].id == "legacy_welcome")
    assert(messages[2].attachments[1].claimed == true)
    assert(messages[1].state == Mailbox.STATE.UNREAD)
    assert(messages[1].expiresAt > now)
    assert(state.mail.claimed == nil)
end)

test("mailbox_lifecycle_and_rewards", function()
    assert(require("app.services.MailService").selfTest())
end)

test("mailbox_data_driven_triggers", function()
    assert(require("app.logic.MailTriggers").selfTest())
    local templates = require("app.mail_templates_data")
    assert(#templates >= 5)
    for _, template in ipairs(templates) do
        assert(type(template.sender) == "string" and template.sender ~= "")
        assert(type(template.subject) == "string" and template.subject ~= "")
        assert(type(template.body) == "string" and template.body ~= "")
        assert(type(template.trigger) == "table" and template.trigger.type)
        assert(template.trigger.dedupeKey, "gatilho sem deduplicacao")
    end
end)
