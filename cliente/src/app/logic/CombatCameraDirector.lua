local Presets = require("app.logic.CombatPresentationPresets")

local M = {}

function M.new(root)
    local director = { root = root }

    function director:reset(duration)
        if not self.root then return end
        self.root:stopAllActions()
        duration = tonumber(duration or 0)
        if duration <= 0 then
            self.root:setPosition(0, 0)
            self.root:setScale(1)
            return
        end
        self.root:runAction(cc.Spawn:create(
            cc.EaseSineOut:create(cc.MoveTo:create(duration, cc.p(0, 0))),
            cc.EaseSineOut:create(cc.ScaleTo:create(duration, 1))))
    end

    function director:play(rawMarker, context)
        if not self.root then return end
        local marker = Presets.resolveCamera(rawMarker)
        context = context or {}
        local direction = tonumber(context.direction or 1)
        local strength = math.max(0, math.min(1, tonumber(marker.strength or 0)))
        local zoom = math.max(1, tonumber(marker.zoom or 1))
        local duration = math.max(.08, tonumber(marker.duration or .14))
        local mode, focus = marker.mode or "impact", marker.focus or "midpoint"
        local pointX, pointY = display.cx, display.cy
        local actor, target = context.actorCard, context.targetCard
        local actorX, actorY, targetX, targetY
        if actor and actor.root then actorX, actorY = actor.root:getPosition() end
        if target and target.root then targetX, targetY = target.root:getPosition() end
        if mode == "shot" then
            if focus == "actor" and actorX then
                pointX, pointY = actorX, actorY + tonumber(actor.figH or 0) * .46
            elseif focus == "target" and targetX then
                pointX, pointY = targetX, targetY + tonumber(target.figH or 0) * .46
            elseif actorX and targetX then
                pointX = (actorX + targetX) * .5
                pointY = (actorY + tonumber(actor.figH or 0) * .46
                    + targetY + tonumber(target.figH or 0) * .46) * .5
            end
        end
        local focusX = display.cx - pointX * zoom - direction * strength * 8
        local focusY = display.cy - pointY * zoom - strength * 2
        local inDuration = mode == "shot" and tonumber(marker.inDuration or .08) or .035
        local outDuration = mode == "shot" and tonumber(marker.outDuration or .12) or duration
        local holdDuration = mode == "shot" and duration or duration * .35
        self.root:stopAllActions()
        self.root:setPosition(0, 0)
        self.root:setScale(1)
        if mode == "impact" then
            local amplitudeX = direction * (3 + strength * 10)
            local amplitudeY = 1 + strength * 4
            local pulse = math.max(.018, duration * .14)
            self.root:runAction(cc.Sequence:create(
                cc.Spawn:create(
                    cc.MoveTo:create(pulse, cc.p(-amplitudeX, amplitudeY)),
                    cc.ScaleTo:create(pulse, zoom)),
                cc.MoveTo:create(pulse, cc.p(amplitudeX * .72, -amplitudeY * .65)),
                cc.MoveTo:create(pulse, cc.p(-amplitudeX * .42, amplitudeY * .35)),
                cc.MoveTo:create(pulse, cc.p(amplitudeX * .18, 0)),
                cc.Spawn:create(
                    cc.EaseSineOut:create(cc.MoveTo:create(pulse * 1.5, cc.p(0, 0))),
                    cc.EaseSineOut:create(cc.ScaleTo:create(pulse * 1.5, 1)))))
            return
        end
        self.root:runAction(cc.Sequence:create(
            cc.Spawn:create(
                cc.EaseSineOut:create(cc.MoveTo:create(inDuration, cc.p(focusX, focusY))),
                cc.EaseSineOut:create(cc.ScaleTo:create(inDuration, zoom))),
            cc.DelayTime:create(holdDuration),
            cc.Spawn:create(
                cc.EaseSineOut:create(cc.MoveTo:create(outDuration, cc.p(0, 0))),
                cc.EaseSineOut:create(cc.ScaleTo:create(outDuration, 1)))))
    end

    return director
end

return M
