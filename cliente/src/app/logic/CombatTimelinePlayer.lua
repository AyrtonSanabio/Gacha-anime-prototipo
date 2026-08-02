local Scheduler = require("app.logic.CombatTimelineScheduler")

local M = {}

local function track(handle, node, action)
    if not node or not action then return end
    handle.actions[#handle.actions + 1] = { node = node, action = node:runAction(action) }
end

local function runTimed(handle, node, entries, timeAt, callback)
    if not node or not entries or #entries == 0 then return end
    local actions, cursor, scheduled = {}, 0, {}
    for order, entry in ipairs(entries) do
        scheduled[#scheduled + 1] = {
            entry = entry,
            wanted = timeAt(entry.time, false, entry.timeDomain),
            order = order,
        }
    end
    table.sort(scheduled, function(left, right)
        if left.wanted == right.wanted then return left.order < right.order end
        return left.wanted < right.wanted
    end)
    for _, item in ipairs(scheduled) do
        local timedEntry = item.entry
        local wanted = item.wanted
        if wanted > cursor then actions[#actions + 1] = cc.DelayTime:create(wanted - cursor) end
        actions[#actions + 1] = cc.CallFunc:create(function()
            if not handle.cancelled then callback(timedEntry) end
        end)
        cursor = wanted
    end
    track(handle, node, cc.Sequence:create(unpack(actions)))
end

local function playPoses(handle, definition, context, timeAt)
    if not context.sprite or not context.framePath then return end
    runTimed(handle, context.sprite, definition.poses, timeAt, function(pose)
        local path = context.framePath(tonumber(pose.frame))
        if path then
            context.sprite:setTexture(path)
            if context.onPose then context.onPose(pose, path, context.sprite) end
        end
    end)
end

local function lerp(left, right, amount)
    return left + (right - left) * amount
end

local function sampleMotion(keys, time)
    if #keys == 0 then return nil end
    if time <= tonumber(keys[1].time or 0) then return keys[1] end
    for index = 2, #keys do
        local right = keys[index]
        local rightTime = tonumber(right.time or 0)
        if time <= rightTime then
            local left = keys[index - 1]
            local leftTime = tonumber(left.time or 0)
            local amount = rightTime == leftTime and 1 or (time - leftTime) / (rightTime - leftTime)
            return {
                time = time,
                x = lerp(tonumber(left.x or 0), tonumber(right.x or 0), amount),
                y = lerp(tonumber(left.y or 0), tonumber(right.y or 0), amount),
                scale = lerp(tonumber(left.scale or 1), tonumber(right.scale or 1), amount),
                rotation = lerp(tonumber(left.rotation or 0), tonumber(right.rotation or 0), amount),
                easing = "linear",
            }
        end
    end
    return keys[#keys]
end

local function expandedMotion(definition, timeAt, scale)
    local keys = Scheduler.sorted(definition.motion)
    local points = {}
    for _, key in ipairs(keys) do
        local copy = {}
        for name, value in pairs(key) do copy[name] = value end
        copy.playbackTime = timeAt(key.time, false)
        points[#points + 1] = copy
    end
    for _, pause in ipairs(Scheduler.pauses(definition)) do
        local sampled = sampleMotion(keys, pause.time)
        if sampled then
            local holdStart, holdEnd = {}, {}
            for name, value in pairs(sampled) do holdStart[name], holdEnd[name] = value, value end
            holdStart.playbackTime = timeAt(pause.time, false)
            holdEnd.playbackTime = holdStart.playbackTime + pause.duration * scale
            holdStart.easing, holdEnd.easing = "linear", "linear"
            points[#points + 1], points[#points + 1] = holdStart, holdEnd
        end
    end
    table.sort(points, function(left, right)
        return tonumber(left.playbackTime or 0) < tonumber(right.playbackTime or 0)
    end)
    return points
end

local function eased(action, name)
    if not name or name == "linear" then return action end
    local aliases = {
        inQuad = { "EaseIn", 2 }, outQuad = { "EaseOut", 2 },
        inOutQuad = { "EaseInOut", 2 },
        inCubic = { "EaseIn", 3 }, outCubic = { "EaseOut", 3 },
        inOutCubic = { "EaseInOut", 3 },
        sineIn = { "EaseSineIn" }, sineOut = { "EaseSineOut" },
        sineInOut = { "EaseSineInOut" },
        backIn = { "EaseBackIn" }, backOut = { "EaseBackOut" },
        backInOut = { "EaseBackInOut" },
    }
    local spec = aliases[name]
    local class = spec and cc[spec[1]]
    if not class then return action end
    if spec[2] then return class:create(action, spec[2]) end
    return class:create(action)
end

local function playMotion(handle, definition, context, timeAt, timeScale)
    local node = context.motionNode
    local points = expandedMotion(definition, timeAt, timeScale)
    if not node or #points == 0 then return end

    local baseX, baseY = node:getPosition()
    local baseScaleX, baseScaleY = node:getScaleX(), node:getScaleY()
    local side, travel = context.side or 1, context.travel or 84
    local actions, cursor = {}, 0

    for index, point in ipairs(points) do
        local wanted = tonumber(point.playbackTime or 0)
        local x = baseX + side * tonumber(point.x or 0) * travel
        local y = baseY + tonumber(point.y or 0)
        local scale = tonumber(point.scale or 1)
        local rotation = side * tonumber(point.rotation or 0)
        if index == 1 and wanted == 0 then
            actions[#actions + 1] = cc.CallFunc:create(function()
                node:setPosition(x, y)
                node:setScaleX(baseScaleX * scale)
                node:setScaleY(baseScaleY * scale)
                node:setRotation(rotation)
            end)
        else
            local duration = math.max(0.001, wanted - cursor)
            local movement = cc.Spawn:create(
                cc.MoveTo:create(duration, cc.p(x, y)),
                cc.ScaleTo:create(duration, baseScaleX * scale, baseScaleY * scale),
                cc.RotateTo:create(duration, rotation))
            actions[#actions + 1] = eased(movement, point.easing)
        end
        cursor = wanted
    end
    track(handle, node, cc.Sequence:create(unpack(actions)))
end

local function phaseEntries(definition)
    local entries = {}
    for _, name in ipairs({ "startup", "active", "recovery" }) do
        local interval = definition.phases and definition.phases[name]
        if interval then entries[#entries + 1] = { time = interval[1], phase = name } end
    end
    return entries
end

local function playStates(handle, definition, context, timeAt)
    local node = context.stateNode or context.eventNode or context.sprite
    runTimed(handle, node, phaseEntries(definition), timeAt, function(entry)
        local previous = handle.state
        handle.state = entry.phase
        if context.onStateChange then context.onStateChange(entry.phase, previous) end
    end)
end

local function playEvents(handle, definition, context, timeAt, timeScale)
    local eventNode = context.eventNode or context.sprite or context.motionNode
    runTimed(handle, eventNode, definition.events, timeAt, function(event)
        if event.type == "audio_frame" and context.onAudioFrame then
            context.onAudioFrame(event)
        elseif event.type == "audio_group" and context.onAudioGroup then
            context.onAudioGroup(event)
        elseif event.type == "contact" then
            if context.onContact then context.onContact(event) end
            if tonumber(event.hitstop or 0) > 0 and context.onHitstop then
                context.onHitstop(event, tonumber(event.hitstop) * timeScale)
            end
        elseif event.type == "fx" and context.onFx then
            context.onFx(event)
        elseif event.type == "fx_window" and context.onFxWindow then
            context.onFxWindow(event, tonumber(event.duration or 0) * timeScale)
        elseif event.type == "camera" and context.onCamera then
            context.onCamera(event)
        elseif event.type == "screen_fx" and context.onScreenFx then
            context.onScreenFx(event)
        elseif event.type == "hold" and context.onHold then
            context.onHold(event, tonumber(event.duration or 0) * timeScale)
        elseif context.onEvent then
            context.onEvent(event)
        end
    end)
end

function M.fromLegacy(animation, playbackSpeed)
    local definition = {
        source = "legacy",
        duration = 0,
        phases = {},
        poses = {},
        motion = {},
        events = {},
    }
    local step = tonumber(animation and animation.frameDelay or 0.035)
        / math.max(0.001, tonumber(playbackSpeed or 1))
    for position, frame in ipairs(animation and animation.sequence or {}) do
        local time = (position - 1) * step
        definition.poses[#definition.poses + 1] = { time = time, frame = frame }
        definition.events[#definition.events + 1] = {
            time = time, type = "audio_frame", sequence = position, frame = frame,
        }
        definition.duration = position * step
    end
    definition.phases.startup = { 0, definition.duration * .25 }
    definition.phases.active = { definition.duration * .25, definition.duration * .7 }
    definition.phases.recovery = { definition.duration * .7, definition.duration }
    return definition
end

function M.play(definition, context)
    if not definition then return nil end
    context = context or {}
    local timeScale = tonumber(context.timeScale or 1)
    local function timeAt(value, includeSame, timeDomain)
        return Scheduler.playbackTime(definition, value, timeScale, includeSame, timeDomain)
    end
    local duration = timeAt(definition.duration, true)
    local handle = {
        actions = {}, cleanups = {}, state = "idle", cancelled = false,
        completed = false, duration = duration,
    }

    local motionNode = context.motionNode
    local motionBase
    if motionNode then
        local x, y = motionNode:getPosition()
        motionBase = {
            x = x, y = y,
            scaleX = motionNode:getScaleX(), scaleY = motionNode:getScaleY(),
            rotation = motionNode:getRotation(), opacity = motionNode:getOpacity(),
        }
    end

    function handle:addCleanup(callback)
        if callback then self.cleanups[#self.cleanups + 1] = callback end
    end

    function handle:cleanup(reason)
        local callbacks = self.cleanups
        self.cleanups = {}
        for _, callback in ipairs(callbacks) do pcall(callback, reason) end
    end

    function handle:cancel(reason)
        if self.cancelled then return end
        self.cancelled = true
        for _, tracked in ipairs(self.actions) do
            if tracked.node and tracked.action then tracked.node:stopAction(tracked.action) end
        end
        if motionNode and motionBase then
            motionNode:setPosition(motionBase.x, motionBase.y)
            motionNode:setScaleX(motionBase.scaleX)
            motionNode:setScaleY(motionBase.scaleY)
            motionNode:setRotation(motionBase.rotation)
            motionNode:setOpacity(motionBase.opacity)
        end
        local previous = self.state
        self.state = "cancelled"
        self:cleanup(reason or "interrupted")
        if context.onStateChange then context.onStateChange("cancelled", previous) end
        if context.onCancel then context.onCancel(reason or "interrupted") end
    end

    playPoses(handle, definition, context, timeAt)
    playMotion(handle, definition, context, timeAt, timeScale)
    playStates(handle, definition, context, timeAt)
    playEvents(handle, definition, context, timeAt, timeScale)

    local completionNode = context.completionNode or context.sprite or context.motionNode
    if completionNode then
        track(handle, completionNode, cc.Sequence:create(
            cc.DelayTime:create(duration),
            cc.CallFunc:create(function()
                if handle.cancelled then return end
                handle.completed = true
                local previous = handle.state
                handle.state = "idle"
                handle:cleanup("complete")
                if context.onStateChange then context.onStateChange("idle", previous) end
                if context.onComplete then context.onComplete() end
            end)))
    end
    return duration, handle
end

function M.duration(definition, timeScale)
    return Scheduler.duration(definition, tonumber(timeScale or 1))
end

return M
