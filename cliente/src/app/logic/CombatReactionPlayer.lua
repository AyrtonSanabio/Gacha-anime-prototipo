local M = {}

local PRESETS = {
    light = { distance = 7, lift = 1, rotation = 2, squash = .985, color = { 255, 170, 145 } },
    medium = { distance = 12, lift = 2, rotation = 4, squash = .97, color = { 255, 125, 105 } },
    heavy = { distance = 18, lift = 4, rotation = 7, squash = .945, color = { 255, 92, 78 } },
    slash = { distance = 14, lift = 3, rotation = 6, squash = .96, color = { 205, 235, 255 } },
    energy = { distance = 16, lift = 5, rotation = 5, squash = .95, color = { 145, 205, 255 } },
}

local function presetFor(marker)
    local name = marker and marker.reaction or marker and marker.strength or "medium"
    return PRESETS[name] or PRESETS.medium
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
    target.body:runAction(cc.Sequence:create(
        cc.Spawn:create(
            cc.MoveBy:create(.028, cc.p(direction * preset.distance, preset.lift)),
            cc.ScaleTo:create(.028, preset.squash, 1.025),
            cc.RotateTo:create(.028, direction * preset.rotation)),
        cc.DelayTime:create(hold),
        cc.Spawn:create(
            cc.MoveBy:create(.05, cc.p(-direction * (preset.distance + 7), -preset.lift - 2)),
            cc.ScaleTo:create(.05, 1.025, .98),
            cc.RotateTo:create(.05, -direction * preset.rotation * .55)),
        cc.Spawn:create(
            cc.EaseSineOut:create(cc.MoveTo:create(.13, cc.p(baseX, baseY))),
            cc.EaseSineOut:create(cc.ScaleTo:create(.13, 1)),
            cc.EaseSineOut:create(cc.RotateTo:create(.13, 0)))))

    local color = preset.color
    target.figure:stopAllActions()
    target.figure:setColor(cc.c3b(255, 255, 255))
    target.figure:runAction(cc.Sequence:create(
        cc.TintTo:create(.025, color[1], color[2], color[3]),
        cc.DelayTime:create(hold),
        cc.TintTo:create(.12, 255, 255, 255)))
end

function M.playDeath(target, side, onComplete)
    if not target or not target.root then return end
    local direction = tonumber(side or 1)
    target.body:stopAllActions()
    target.hover:stopAllActions()
    target.root:stopAllActions()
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
