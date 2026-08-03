local BattleReport = {}
BattleReport.__index = BattleReport

local function unitKey(team, slot)
    return tostring(team or "unknown") .. ":" .. tostring(slot or 0)
end

local function makeEntry(unit)
    return {
        id = unit.id,
        team = unit.team,
        slot = unit.slot,
        name = unit.name or "Personagem",
        portrait = unit.portrait or unit.fullbody or "roster_silhouette.png",
        maxHp = math.max(1, math.floor(unit.maxHp or unit.hp or 1)),
        remainingHp = math.max(0, math.floor(unit.hp or 0)),
        damageDealt = 0,
        damageReceived = 0,
    }
end

function BattleReport.new(playerUnits, enemyUnits)
    local self = setmetatable({
        entries = { player = {}, enemy = {} },
        byUnit = {},
        byKey = {},
        maxHit = { damage = 0, characterId = 0, team = nil },
    }, BattleReport)

    for _, team in ipairs({ "player", "enemy" }) do
        local units = team == "player" and playerUnits or enemyUnits
        for _, unit in ipairs(units or {}) do
            local entry = makeEntry(unit)
            self.entries[team][#self.entries[team] + 1] = entry
            self.byUnit[unit] = entry
            self.byKey[unitKey(team, unit.slot)] = entry
        end
    end
    return self
end

function BattleReport:record(actor, hpChanges)
    local actorEntry = actor and (self.byUnit[actor]
        or self.byKey[unitKey(actor.team, actor.slot)]) or nil

    for _, change in ipairs(hpChanges or {}) do
        local target = change.card and change.card.unit or change.unit
        local before = math.max(0, tonumber(change.before) or 0)
        local after = math.max(0, tonumber(change.after) or before)
        local damage = math.max(0, math.floor(before - after))
        local targetEntry = target and (self.byUnit[target]
            or self.byKey[unitKey(target.team, target.slot)]) or nil

        if targetEntry then
            targetEntry.remainingHp = math.max(0, math.floor(after))
            targetEntry.damageReceived = targetEntry.damageReceived + damage
        end
        if damage > 0 and actorEntry and target and actor.team ~= target.team then
            actorEntry.damageDealt = actorEntry.damageDealt + damage
            if damage > self.maxHit.damage then
                self.maxHit = {
                    damage = damage,
                    characterId = actorEntry.id,
                    team = actorEntry.team,
                }
            end
        end
    end
end

function BattleReport:snapshot()
    local out = {
        player = {},
        enemy = {},
        maxValue = 1,
        maxHit = {
            damage = self.maxHit.damage,
            characterId = self.maxHit.characterId,
            team = self.maxHit.team,
        },
    }
    for _, team in ipairs({ "player", "enemy" }) do
        for _, entry in ipairs(self.entries[team]) do
            local copy = {}
            for key, value in pairs(entry) do copy[key] = value end
            out[team][#out[team] + 1] = copy
            out.maxValue = math.max(out.maxValue, copy.damageDealt, copy.damageReceived)
        end
    end
    return out
end

return BattleReport
