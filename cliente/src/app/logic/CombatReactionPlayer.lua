local Presets = require("app.logic.CombatPresentationPresets")

local M = {}

local function presetFor(marker)
    return Presets.resolveReaction(marker)
end

local function movementFor(preset, direction, hold, baseX, baseY)
    local distance = direction * tonumber(preset.distance or 0)
    local lift = tonumber(preset.lift or 0)
    local rotation = direction * tonumber(preset.rotation or 0)
    local squash = tonumber(preset.squash or 1)
    local kind = preset.kind or "stagger"

    if kind == "armor" then
        return cc.Sequence:create(
            cc.ScaleTo:create(.035, .985, 1.015),
            cc.DelayTime:create(hold),
            cc.EaseSineOut:create(cc.ScaleTo:create(.11, 1)))
    elseif kind == "guard" then
        return cc.Sequence:create(
            cc.Spawn:create(
                cc.MoveBy:create(.03, cc.p(distance, 0)),
                cc.ScaleTo:create(.03, squash, 1.02)),
            cc.DelayTime:create(hold),
            cc.EaseBackOut:create(cc.Spawn:create(
                cc.MoveTo:create(.14, cc.p(baseX, baseY)),
                cc.ScaleTo:create(.14, 1))))
    elseif kind == "launch" then
        return cc.Sequence:create(
            cc.Spawn:create(
                cc.EaseSineOut:create(cc.MoveBy:create(.07, cc.p(distance, lift))),
                cc.RotateTo:create(.07, rotation),
                cc.ScaleTo:create(.07, squash, 1.04)),
            cc.DelayTime:create(hold),
            cc.Spawn:create(
                cc.EaseSineIn:create(cc.MoveTo:create(.19, cc.p(baseX, baseY))),
                cc.RotateTo:create(.19, 0), cc.ScaleTo:create(.19, 1)))
    elseif kind == "knockdown" then
        return cc.Sequence:create(
            cc.Spawn:create(
                cc.MoveBy:create(.055, cc.p(distance, lift)),
                cc.RotateTo:create(.055, rotation),
                cc.ScaleTo:create(.055, 1.08, squash)),
            cc.DelayTime:create(hold + .035),
            cc.Spawn:create(
                cc.EaseBackOut:create(cc.MoveTo:create(.20, cc.p(baseX, baseY))),
                cc.EaseBackOut:create(cc.RotateTo:create(.20, 0)),
                cc.EaseBackOut:create(cc.ScaleTo:create(.20, 1))))
    end

    local recoil = kind == "execution" and 12 or 7
    return cc.Sequence:create(
        cc.Spawn:create(
            cc.MoveBy:create(.028, cc.p(distance, lift)),
            cc.ScaleTo:create(.028, squash, 1.025),
            cc.RotateTo:create(.028, rotation)),
        cc.DelayTime:create(hold),
        cc.Spawn:create(
            cc.MoveBy:create(.05, cc.p(-direction * (preset.distance + recoil), -lift - 2)),
            cc.ScaleTo:create(.05, 1.025, .98),
            cc.RotateTo:create(.05, -rotation * .55)),
        cc.Spawn:create(
            cc.EaseSineOut:create(cc.MoveTo:create(.13, cc.p(baseX, baseY))),
            cc.EaseSineOut:create(cc.ScaleTo:create(.13, 1)),
            cc.EaseSineOut:create(cc.RotateTo:create(.13, 0))))
end

function M.play(target, marker, options)
    if not target or not target.body or not target.figure then return end
    options = options or {}
    local preset = presetFor(marker)
    local direction = tonumber(options.direction or 1)
    local hold = math.max(0, tonumber(marker and marker.hitstop or 0))
    local baseX = tonumber(options.baseX or 0)
    local baseY = tonumber(options.baseY or 0)

    target.body:stopAllActions()
    target.body:setPosition(baseX, baseY)
    target.body:setScale(1)
    target.body:setRotation(0)
    target.body:runAction(movementFor(preset, direction, hold, baseX, baseY))

    local color = preset.color
    target.figure:stopAllActions()
    target.figure:setColor(cc.c3b(255, 255, 255))
    target.figure:runAction(cc.Sequence:create(
        cc.TintTo:create(.025, color[1], color[2], color[3]),
        cc.DelayTime:create(hold),
        cc.TintTo:create(.12, 255, 255, 255)))
end

function M.cancel(target)
    if not target then return end
    if target.body then
        target.body:stopAllActions()
        target.body:setPosition(0, 0)
        target.body:setScale(1)
        target.body:setRotation(0)
        target.body:setOpacity(255)
    end
    if target.figure then
        target.figure:stopAllActions()
        target.figure:setColor(cc.c3b(255, 255, 255))
        target.figure:setOpacity(255)
    end
end

function M.playDeath(target, side, onComplete)
    if not target or not target.root then return end
    local direction = tonumber(side or 1)
    target.body:stopAllActions()
    target.hover:stopAllActions()
    target.root:stopAllActions()
    target.figure:stopAllActions()
    target.figure:runAction(cc.Spawn:create(
        cc.TintTo:create(.20, 110, 110, 118),
        cc.FadeOut:create(.34)))
    if target.shadow then target.shadow:runAction(cc.FadeOut:create(.24)) end
    target.root:runAction(cc.Sequence:create(
        cc.EaseSineIn:create(cc.MoveBy:create(.40,
            cc.p(direction * display.width * .34, -10))),
        cc.CallFunc:create(function()
            target.root:setVisible(false)
            if onComplete then onComplete() end
        end)))
end

return M
