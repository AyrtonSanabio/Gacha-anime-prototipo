local M = {}

M.PLAYBACK_SPEED = .65
M.MAX_POOL_PER_CUE = 6
M.CONFIG = {
    impact_physical = { frames = { 2, 3, 4, 5, 6, 7 }, size = 238 },
    sword_diagonal = { frames = { 3, 6, 7 }, size = 300 },
    sword_cross = { frames = { 2, 3, 4, 5, 6, 7 }, size = 330 },
    speed_trail = { frames = { 3, 4, 5, 6, 7 }, size = 285 },
    shockwave = { frames = { 2, 3, 4, 5, 6, 7 }, size = 285 },
    energy_projectile = { frames = { 2, 3, 4, 5, 6 }, size = 285 },
    fire = { frames = { 2, 3, 4, 5, 6, 7, 8 }, size = 310 },
    lightning = { frames = { 3, 4, 5, 6, 7 }, size = 325 },
    water = { frames = { 2, 3, 4, 5, 6, 7 }, size = 310 },
    ice = { frames = { 2, 3, 4, 5, 6, 7 }, size = 310 },
    wind = { frames = { 2, 3, 4, 5, 6, 7 }, size = 310 },
    healing = { frames = { 2, 3, 4, 5, 6, 7 }, size = 280 },
    shield_form = { frames = { 1, 2, 3, 4, 5, 6, 7 }, size = 310 },
    shield_break = { frames = { 1, 2, 3, 4, 5, 6, 7 }, size = 270 },
    debuff = { frames = { 1, 2, 3, 4, 5, 6, 7 }, size = 250 },
}

local pool, active = {}, {}

local function framePath(cue, frame)
    return "hud/fx/combat/" .. cue .. string.format("/frame_%02d.png", frame)
end

local function filesFor(cue)
    local config = M.CONFIG[cue]
    if not config then return nil end
    local files, fileUtils = {}, cc.FileUtils:getInstance()
    for _, frame in ipairs(config.frames) do
        local path = framePath(cue, frame)
        if not fileUtils:isFileExist(path) then return nil end
        files[#files + 1] = path
    end
    return files
end

local function acquire(cue, texture)
    pool[cue] = pool[cue] or {}
    local sprite = table.remove(pool[cue])
    if not sprite then
        sprite = cc.Sprite:create(texture)
        if sprite and sprite.retain then sprite:retain() end
    else
        sprite:setTexture(texture)
    end
    if sprite then
        sprite:setVisible(true)
        sprite:setOpacity(255)
        sprite:setRotation(0)
    end
    return sprite
end

local function release(cue, sprite)
    if not sprite or not active[sprite] then return end
    active[sprite] = nil
    sprite:stopAllActions()
    sprite:removeFromParent()
    sprite:setVisible(false)
    pool[cue] = pool[cue] or {}
    if #pool[cue] < M.MAX_POOL_PER_CUE then
        pool[cue][#pool[cue] + 1] = sprite
    elseif sprite.release then
        sprite:release()
    end
end

function M.play(parent, cue, options)
    options = options or {}
    local config, files = M.CONFIG[cue], filesFor(cue)
    if not parent or not config or not files then return nil end
    local sprite = acquire(cue, files[1])
    if not sprite then return nil end
    active[sprite] = cue
    sprite:setAnchorPoint(.5, .5)
    sprite:setPosition(tonumber(options.x or 0), tonumber(options.y or 0))
    local content = sprite:getContentSize()
    local scale = tonumber(options.size or config.size) / math.max(1, content.width)
    sprite:setScaleX(options.mirrored and -scale or scale)
    sprite:setScaleY(scale)
    parent:addChild(sprite, tonumber(options.z or 9))

    local requestedDuration = tonumber(options.duration or 0)
    local cycleDuration = #files * .042 / M.PLAYBACK_SPEED
    local loops = requestedDuration > 0 and math.max(1, math.ceil(requestedDuration / cycleDuration)) or 1
    local frameDelay = requestedDuration > 0
        and requestedDuration * M.PLAYBACK_SPEED / (#files * loops) or .042
    local actions = {}
    for _ = 1, loops do
        for index, path in ipairs(files) do
            if index > 1 then
                local texture = path
                actions[#actions + 1] = cc.CallFunc:create(function()
                    if active[sprite] then sprite:setTexture(texture) end
                end)
            end
            actions[#actions + 1] = cc.DelayTime:create(frameDelay)
        end
    end
    actions[#actions + 1] = cc.CallFunc:create(function() release(cue, sprite) end)
    local action = cc.Speed:create(cc.Sequence:create(unpack(actions)), M.PLAYBACK_SPEED)
    sprite:runAction(action)

    local handle = { sprite = sprite, cue = cue }
    function handle:cancel() release(self.cue, self.sprite) end
    return handle
end

function M.cancelAll()
    local pending = {}
    for sprite, cue in pairs(active) do pending[#pending + 1] = { sprite, cue } end
    for _, value in ipairs(pending) do release(value[2], value[1]) end
end

function M.poolStats()
    local available, playing = 0, 0
    for _, values in pairs(pool) do available = available + #values end
    for _ in pairs(active) do playing = playing + 1 end
    return { available = available, active = playing }
end

return M
