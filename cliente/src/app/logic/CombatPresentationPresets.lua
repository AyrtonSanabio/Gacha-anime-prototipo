local M = {}

M.HITSTOP = {
    light = 0.035,
    medium = 0.060,
    heavy = 0.095,
    ultimate = 0.130,
}

M.CAMERA = {
    lightHit = { mode = "impact", strength = 0.25, zoom = 1.012, duration = 0.15 },
    heavyHit = { mode = "impact", strength = 0.72, zoom = 1.042, duration = 0.22 },
    projectile = { mode = "shot", focus = "midpoint", zoom = 1.035, duration = 0.28,
        inDuration = 0.07, outDuration = 0.12 },
    ultimateCharge = { mode = "shot", focus = "actor", zoom = 1.055, duration = 0.38,
        inDuration = 0.09, outDuration = 0.14 },
    execution = { mode = "shot", focus = "target", zoom = 1.085, duration = 0.42,
        inDuration = 0.06, outDuration = 0.18 },
}

M.REACTION = {
    light = { kind = "stagger", distance = 7, lift = 1, rotation = 2, squash = .985,
        color = { 255, 170, 145 } },
    medium = { kind = "stagger", distance = 12, lift = 2, rotation = 4, squash = .97,
        color = { 255, 125, 105 } },
    heavy = { kind = "knockback", distance = 18, lift = 4, rotation = 7, squash = .945,
        color = { 255, 92, 78 } },
    slash = { kind = "knockback", distance = 14, lift = 3, rotation = 6, squash = .96,
        color = { 205, 235, 255 } },
    energy = { kind = "knockback", distance = 16, lift = 5, rotation = 5, squash = .95,
        color = { 145, 205, 255 } },
    stagger = { kind = "stagger", distance = 10, lift = 1, rotation = 3, squash = .975,
        color = { 255, 145, 120 } },
    knockback = { kind = "knockback", distance = 24, lift = 5, rotation = 8, squash = .94,
        color = { 255, 100, 82 } },
    launch = { kind = "launch", distance = 10, lift = 44, rotation = 11, squash = .94,
        color = { 255, 135, 105 } },
    knockdown = { kind = "knockdown", distance = 13, lift = -18, rotation = 18, squash = .82,
        color = { 255, 105, 92 } },
    guard = { kind = "guard", distance = 5, lift = 0, rotation = 1, squash = .97,
        color = { 155, 205, 255 } },
    armor = { kind = "armor", distance = 2, lift = 0, rotation = 0, squash = .99,
        color = { 255, 205, 95 } },
    execution = { kind = "execution", distance = 34, lift = 10, rotation = 15, squash = .88,
        color = { 255, 70, 70 } },
}

-- Um contato nao e apenas uma particula. Este preset composto garante que
-- camera, flash e hitstop partam da mesma intensidade declarada no contato.
M.IMPACT = {
    light = {
        camera = "lightHit",
        screenFx = { mode = "white_flash", opacity = 52,
            inDuration = .012, duration = .018, outDuration = .065 },
    },
    medium = {
        camera = "lightHit",
        screenFx = { mode = "white_flash", opacity = 76,
            inDuration = .012, duration = .024, outDuration = .080 },
    },
    heavy = {
        camera = "heavyHit",
        screenFx = { mode = "white_flash", opacity = 112,
            inDuration = .014, duration = .030, outDuration = .095 },
    },
    ultimate = {
        camera = "execution",
        screenFx = { mode = "white_flash", opacity = 172,
            inDuration = .016, duration = .042, outDuration = .125 },
    },
}

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = copy(child) end
    return result
end

local function merge(base, overrides)
    local result = copy(base or {})
    for key, value in pairs(overrides or {}) do
        if key ~= "preset" then result[key] = copy(value) end
    end
    return result
end

function M.resolveCamera(marker)
    marker = marker or {}
    return merge(M.CAMERA[marker.preset], marker)
end

function M.resolveReaction(marker)
    marker = marker or {}
    local name = marker.reaction or marker.strength or marker.preset or "medium"
    return merge(M.REACTION[name] or M.REACTION.medium, marker)
end

function M.resolveHitstop(marker)
    if marker and marker.hitstop ~= nil then return tonumber(marker.hitstop) or 0 end
    local name = marker and (marker.hitstopPreset or marker.strength) or "medium"
    return M.HITSTOP[name] or M.HITSTOP.medium
end

function M.resolveImpact(marker)
    marker = marker or {}
    local strength = marker.strength or marker.hitstopPreset or "medium"
    local base = M.IMPACT[strength] or M.IMPACT.medium
    return {
        strength = strength,
        hitstop = M.resolveHitstop(marker),
        camera = M.resolveCamera({ preset = base.camera }),
        screenFx = merge(base.screenFx, marker.screenFx),
    }
end

return M
