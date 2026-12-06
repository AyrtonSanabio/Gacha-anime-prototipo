local Health = require("app.logic.BattleHealth")
-- Operacoes comuns usadas pelos ganchos de kits especiais.
local M = {}

local NEGATIVE_EFFECTS = {
    stun = true, silence = true, control = true, burn = true,
    poison = true, bleed = true, debuff = true,
}

function M.alive(combat, list)
    return combat.aliveMembers(list or {})
end

function M.lowest(list, score)
    local best, value
    for _, unit in ipairs(list) do
        local current = score(unit)
        if best == nil or current < value then best, value = unit, current end
    end
    return best
end

function M.addSp(unit, amount)
    unit.sp = math.max(0, math.min(unit.maxSp or 100, (unit.sp or 0) + amount))
end

function M.heal(unit, pct, adjust)
    local amount = math.floor((unit.maxHp or 0) * pct)
    if adjust then amount = adjust(unit, amount) end
    Health.set(unit, math.min(unit.maxHp, unit.hp + amount))
    return amount
end

function M.applyShield(Effects, unit, pct)
    return Effects.apply(unit, "shield", { mag = pct, dur = 2 })
end

function M.sourceRef(source)
    if type(source) ~= "table" then return source end
    return {
        id = source.id,
        team = source.team,
        slot = source.slot,
        name = source.name,
    }
end

function M.effect(unit, key, value, turns, source)
    unit.special = unit.special or {}
    unit.special[key] = {
        value = value,
        turns = turns or 1,
        source = M.sourceRef(source),
    }
end

function M.active(unit, key)
    local value = unit.special and unit.special[key]
    return value and (value.turns == nil or value.turns > 0) and value or nil
end

function M.isNegative(key)
    return NEGATIVE_EFFECTS[key] == true
end

function M.removeNegatives(unit, limit)
    local removed = 0
    for index = #(unit._fx or {}), 1, -1 do
        if M.isNegative(unit._fx[index].key) then
            table.remove(unit._fx, index)
            removed = removed + 1
            if limit and removed >= limit then break end
        end
    end
    return removed
end

function M.stackValue(unit, key)
    local state = unit.special and unit.special[key]
    return state and state.value or 0
end

function M.addStack(unit, key, amount, cap, source)
    if not amount or amount == 0 then return end
    unit.special = unit.special or {}
    local state = unit.special[key]
    if not state then state = { value = 0 }; unit.special[key] = state end
    state.value = state.value + amount
    if source ~= nil then state.source = M.sourceRef(source) end
    if cap then state.value = math.min(cap, state.value) end
    if state.value < 0 then state.value = 0 end
end

function M.clearStack(unit, key)
    if unit.special then unit.special[key] = nil end
end

function M.fallenEnemies(unit)
    local battle = unit._battle
    if not battle then return 0 end
    local foes = unit.team == "player" and battle.enemy or battle.player
    local count = 0
    for _, foe in ipairs(foes) do
        if foe.hp <= 0 then count = count + 1 end
    end
    return count
end

function M.selfTest()
    local unit = { hp = 50, maxHp = 100, sp = 95, maxSp = 100, special = {} }
    M.addSp(unit, 20)
    assert(unit.sp == 100)
    assert(M.heal(unit, .10) == 10 and unit.hp == 60)
    M.addStack(unit, "test", 2, 3)
    M.addStack(unit, "test", 2, 3)
    assert(M.stackValue(unit, "test") == 3)
    M.clearStack(unit, "test")
    assert(M.stackValue(unit, "test") == 0)
    return true
end

return M
