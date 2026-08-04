local Config = require("app.data.FriendsData")
local Events = require("app.logic.Events")

local M = {}
M.config = Config

local function dayKey(now)
    return os.date("%Y-%m-%d", tonumber(now) or os.time())
end

local function copyReward(reward)
    return { kind = reward.kind, amount = reward.amount, label = reward.label }
end

function M.ensure(shared, now)
    shared.friends = type(shared.friends) == "table" and shared.friends or {}
    local state = shared.friends
    local changed = false
    if state.version ~= 2 then
        state.version = 2
        state.sentToday = tonumber(state.sentToday) or 0
        state.sentByFriend = type(state.sentByFriend) == "table" and state.sentByFriend or {}
        state.inbox = type(state.inbox) == "table" and state.inbox or {}
        state.date = state.date or state.giftDate or ""
        state.giftDate, state.giftClaimed = nil, nil
        changed = true
    end
    local today = dayKey(now)
    if state.date ~= today then
        state.date = today
        state.sentToday = 0
        state.sentByFriend = {}
        changed = true
    end
    return state, changed
end

local function validFormation(ids, registry)
    local out, seen = {}, {}
    for _, id in ipairs(ids or {}) do
        id = tonumber(id)
        if id and not seen[id] and (not registry or registry.identity(id)) then
            out[#out + 1], seen[id] = id, true
            if #out == 6 then break end
        end
    end
    return out
end

function M.localFriends(shared, persistence, registry, now)
    M.ensure(shared, now)
    local out, currentSlot = {}, persistence and persistence.currentSlot() or nil
    if persistence then
        for slot = 1, persistence.SLOT_COUNT do
            if slot ~= currentSlot then
                local snapshot = persistence.loadSlot(slot)
                if snapshot and snapshot.profile then
                    local ids = validFormation(snapshot.formation and
                        (snapshot.formation.slots or snapshot.formation.selectedIds), registry)
                    if #ids > 0 then
                        out[#out + 1] = {
                            id = "slot:" .. slot,
                            slot = slot,
                            accountId = snapshot.profile.accountId,
                            name = snapshot.profile.name or ("Conta " .. slot),
                            level = 1,
                            online = false,
                            formation = ids,
                            snapshot = snapshot,
                        }
                    end
                end
            end
        end
    end
    local used = {}
    for _, friend in ipairs(out) do used[friend.id] = true end
    for _, configured in ipairs(Config.fallbackProfiles) do
        if #out >= 4 then break end
        if not used[configured.id] then
            local copy = {}
            for key, value in pairs(configured) do copy[key] = value end
            copy.formation = validFormation(configured.formation, registry)
            out[#out + 1] = copy
        end
    end
    return out
end

function M.canSend(shared, friendId, now)
    local state = M.ensure(shared, now)
    local sentFriend = tonumber(state.sentByFriend[tostring(friendId)]) or 0
    if state.sentToday >= Config.dailySendLimit then return false, "daily_limit" end
    if sentFriend >= Config.perFriendDailyLimit then return false, "friend_limit" end
    return true
end

function M.receive(targetState, sender, now)
    local state = M.ensure(targetState, now)
    local senderId = tostring(sender.accountId or sender.id or "local")
    local id = table.concat({ senderId, dayKey(now), tostring(#state.inbox + 1) }, ":")
    state.inbox[#state.inbox + 1] = {
        id = id,
        fromId = senderId,
        fromName = sender.name or "Amigo",
        sentAt = tonumber(now) or os.time(),
        state = "pending",
        reward = copyReward(Config.giftReward),
    }
    return id
end

function M.send(shared, friend, now, deliver)
    if type(friend) ~= "table" or not friend.id then return false, "invalid_friend" end
    local allowed, reason = M.canSend(shared, friend.id, now)
    if not allowed then return false, reason end

    local sender = {
        id = shared.profile and shared.profile.accountId,
        accountId = shared.profile and shared.profile.accountId,
        name = shared.profile and shared.profile.name or "Amigo",
    }
    if deliver and not deliver(friend, sender, now) then return false, "delivery_failed" end
    if not deliver then M.receive(shared, { id = friend.id, name = friend.name }, now) end

    local state = M.ensure(shared, now)
    local key = tostring(friend.id)
    state.sentToday = state.sentToday + 1
    state.sentByFriend[key] = (tonumber(state.sentByFriend[key]) or 0) + 1
    return true
end

function M.claim(shared, giftId, now)
    local state = M.ensure(shared, now)
    for _, gift in ipairs(state.inbox) do
        if gift.id == giftId then
            if gift.state == "claimed" then return false, "already_claimed" end
            if gift.state ~= "pending" or not Events.applyReward(shared, gift.reward, true) then
                return false, "invalid_gift"
            end
            gift.state = "claimed"
            gift.claimedAt = tonumber(now) or os.time()
            return true, gift.reward
        end
    end
    return false, "not_found"
end

function M.pending(shared, now)
    local state = M.ensure(shared, now)
    local out = {}
    for _, gift in ipairs(state.inbox) do
        if gift.state == "pending" then out[#out + 1] = gift end
    end
    return out
end

function M.battleSetup(friend)
    if type(friend) ~= "table" or #(friend.formation or {}) == 0 then return nil end
    local levels = {}
    for _, id in ipairs(friend.formation) do
        local progress = friend.snapshot and friend.snapshot.charProgress
            and friend.snapshot.charProgress[id]
        levels[#levels + 1] = math.max(1,
            math.floor(tonumber(progress and progress.level) or friend.level or 1))
    end
    return {
        mode = "friend",
        returnScene = "FriendsScene",
        friendName = friend.name,
        enemyTeam = friend.formation,
        enemyLevels = levels,
        enemy = { targetPower = nil },
    }
end

function M.selfTest()
    local now = os.time({ year = 2026, month = 8, day = 3, hour = 12 })
    local a = { profile = { accountId = "A", name = "A" }, playerCurrency = { energy = 0 } }
    local b = { profile = { accountId = "B", name = "B" }, playerCurrency = { energy = 0 } }
    local friend = { id = "slot:2", name = "B", formation = { 5, 6, 7, 9, 10, 13 } }
    assert(M.send(a, friend, now, function(_, sender, sentAt)
        M.receive(b, sender, sentAt)
        return true
    end))
    assert(#M.pending(b, now) == 1)
    local gift = M.pending(b, now)[1]
    assert(M.claim(b, gift.id, now) and b.playerCurrency.energy == Config.giftReward.amount)
    assert(not M.claim(b, gift.id, now))
    assert(not M.send(a, friend, now))
    local tomorrow = now + 86400
    assert(M.canSend(a, friend.id, tomorrow))
    local migrated = { friends = { giftDate = "old", giftClaimed = { true } } }
    local state, changed = M.ensure(migrated, now)
    assert(changed and state.version == 2 and state.giftClaimed == nil)
    return true
end

return M
