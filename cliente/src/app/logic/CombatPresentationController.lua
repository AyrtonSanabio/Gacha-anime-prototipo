local ReactionPlayer = require("app.logic.CombatReactionPlayer")
local VfxDirector = require("app.logic.CombatVfxDirector")
local Presets = require("app.logic.CombatPresentationPresets")

local M = {}

function M.new(options)
    options = options or {}
    local controller = {
        camera = options.camera,
        screen = options.screen,
        timelineHandle = nil,
        activeTarget = nil,
    }

    function controller:track(handle)
        self.timelineHandle = handle
        return handle
    end

    function controller:cancel(reason)
        local activeTarget = self.activeTarget
        if self.timelineHandle then self.timelineHandle:cancel(reason or "presentation_cancelled") end
        self.timelineHandle = nil
        if activeTarget and not activeTarget.dead then
            ReactionPlayer.cancel(activeTarget)
        end
        self.activeTarget = nil
        if self.camera then self.camera:reset(.08) end
        if self.screen then self.screen:reset() end
        VfxDirector.cancelAll()
    end

    function controller:callbacks(context)
        context = context or {}
        local actor, target = context.actorCard, context.targetCard
        local direction = tonumber(context.direction or 1)
        local result = {}
        local primaryCommitted = false
        self.activeTarget = target

        result.onContact = function(marker)
            if target and not target.dead then
                ReactionPlayer.play(target, marker, { direction = direction })
                local cue = marker.fx or (context.effectFor and context.effectFor(marker))
                if cue then
                    VfxDirector.play(target.root, cue, {
                        x = 0, y = target.figH * .52,
                        size = target.figH * (marker.primary and 1.28 or .9),
                        z = 30, mirrored = direction > 0,
                    })
                end
            end
            if marker.primary and not primaryCommitted then
                primaryCommitted = true
                local impact = Presets.resolveImpact(marker)
                if self.screen then self.screen:play(impact.screenFx) end
                if context.onPrimaryContact then context.onPrimaryContact(marker, impact) end
            end
            if context.onContact then context.onContact(marker) end
        end
        result.onHitstop = function(marker, duration)
            if context.onHitstop then context.onHitstop(marker, duration) end
        end

        local function playTimelineFx(marker, windowDuration)
            local actorAnchor = marker.anchor == "actor" or not target
            local owner = actorAnchor and actor or target
            if not owner or owner.dead then return end
            VfxDirector.play(owner.root, marker.cue, {
                x = 0, y = owner.figH * .52,
                size = owner.figH * tonumber(marker.scale or .8),
                z = marker.layer == "anticipation" and 2 or 31,
                mirrored = direction > 0,
                duration = windowDuration,
            })
        end
        result.onFx = function(marker)
            playTimelineFx(marker)
            if context.onFx then context.onFx(marker) end
        end
        result.onFxWindow = function(marker, duration)
            playTimelineFx(marker, duration)
            if context.onFxWindow then context.onFxWindow(marker, duration) end
        end
        result.onCamera = function(marker)
            if self.camera then self.camera:play(marker, {
                direction = direction, actorCard = actor, targetCard = target,
            }) end
            if context.onCamera then context.onCamera(marker) end
        end
        result.onScreenFx = function(marker)
            -- Ultimates antigas ja possuem um screen_fx no mesmo instante do
            -- contato. O flash composto acima substitui esse duplicado.
            if self.screen and not (primaryCommitted and marker.mode == "white_flash") then
                self.screen:play(marker)
            end
            if context.onScreenFx then context.onScreenFx(marker) end
        end
        result.onCancel = function(reason)
            self.timelineHandle = nil
            self.activeTarget = nil
            if self.camera then self.camera:reset(.08) end
            if self.screen then self.screen:reset() end
            if context.onCancel then context.onCancel(reason) end
        end
        result.onComplete = function()
            self.timelineHandle = nil
            self.activeTarget = nil
            if self.camera then self.camera:reset(.08) end
            if self.screen then self.screen:reset() end
            if context.onComplete then context.onComplete() end
        end
        result.onStateChange = context.onStateChange
        return result
    end

    return controller
end

return M
