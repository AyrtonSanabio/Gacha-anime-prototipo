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
        healingDone = 0,
        healingReceived = 0,
    }
end

local function oppositeTeam(team)
    return team == "player" and "enemy" or "player"
end

function BattleReport.new(playerUnits, enemyUnits)
    local self = setmetatable({
        entries = { player = {}, enemy = {} },
        byUnit = {},
        byKey = {},
        byName = { player = {}, enemy = {} },
        maxHit = { damage = 0, characterId = 0, team = nil },
    }, BattleReport)

    for _, team in ipairs({ "player", "enemy" }) do
        local units = team == "player" and playerUnits or enemyUnits
        for _, unit in ipairs(units or {}) do
            local entry = makeEntry(unit)
            self.entries[team][#self.entries[team] + 1] = entry
            self.byUnit[unit] = entry
            self.byKey[unitKey(team, unit.slot)] = entry
            local nameEntries = self.byName[team][entry.name] or {}
            nameEntries[#nameEntries + 1] = entry
            self.byName[team][entry.name] = nameEntries
        end
    end
    return self
end

function BattleReport:entryForSource(source, target)
    if type(source) == "table" then
        local direct = self.byUnit[source]
        if direct then return direct end
        if source.team and source.slot then
            local keyed = self.byKey[unitKey(source.team, source.slot)]
            if keyed then return keyed end
        end
    end

    local name = type(source) == "table" and source.name or source
    if type(name) ~= "string" or name == "" then return nil end
    local team = type(source) == "table" and source.team
        or (target and oppositeTeam(target.team))
    local candidates = team and self.byName[team] and self.byName[team][name] or nil
    return candidates and candidates[1] or nil
end

function BattleReport:creditDamage(entry, amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if not entry or amount <= 0 then return end
    entry.damageDealt = entry.damageDealt + amount
    if amount > self.maxHit.damage then
        self.maxHit = {
            damage = amount,
            characterId = entry.id,
            team = entry.team,
        }
    end
end

function BattleReport:record(actor, hpChanges, indirectDamage)
    local actorEntry = actor and (self.byUnit[actor]
        or self.byKey[unitKey(actor.team, actor.slot)]) or nil

    local indirectByTarget = {}
    for _, event in ipairs(indirectDamage or {}) do
        local target = event.target
        if target then
            local key = unitKey(target.team, target.slot)
            indirectByTarget[key] = (indirectByTarget[key] or 0)
                + math.max(0, math.floor(tonumber(event.amount) or 0))
        end
    end

    local actualDamageByTarget = {}

    for _, change in ipairs(hpChanges or {}) do
        local target = change.card and change.card.unit or change.unit
        local before = math.max(0, tonumber(change.before) or 0)
        local after = math.max(0, tonumber(change.after) or before)
        local damage = math.max(0, math.floor(before - after))
        local targetEntry = target and (self.byUnit[target]
            or self.byKey[unitKey(target.team, target.slot)]) or nil
        local targetKey = target and unitKey(target.team, target.slot) or nil

        if targetEntry then
            targetEntry.remainingHp = math.max(0, math.floor(after))
            targetEntry.damageReceived = targetEntry.damageReceived + damage
        end
        if targetKey then actualDamageByTarget[targetKey] = damage end
        if damage > 0 and actorEntry and target and actor.team ~= target.team then
            local indirect = math.min(damage, indirectByTarget[targetKey] or 0)
            self:creditDamage(actorEntry, damage - indirect)
        end
    end

    local creditedByTarget = {}
    for _, event in ipairs(indirectDamage or {}) do
        local target = event.target
        if target then
            local key = unitKey(target.team, target.slot)
            local available = math.max(0, (actualDamageByTarget[key] or 0)
                - (creditedByTarget[key] or 0))
            local amount = math.min(available,
                math.max(0, math.floor(tonumber(event.amount) or 0)))
            local sourceEntry = self:entryForSource(event.source, target)
            if sourceEntry and sourceEntry.team ~= target.team then
                self:creditDamage(sourceEntry, amount)
            end
            creditedByTarget[key] = (creditedByTarget[key] or 0) + amount
        end
    end
end

-- Consumidor dos eventos autoritativos, sem ler cards ou recalcular a batalha.
function BattleReport:recordEvents(actor, events)
    local individual=false
    for _,event in ipairs(events or {}) do if event.effect then individual=true; break end end
    if not individual then
        local changes,indirect={},{}
        for _,event in ipairs(events or {}) do
            if event.kind=="health_changed" then
                changes[#changes+1]={unit=event.target,before=event.before,after=event.after}
            elseif event.kind=="damage_source" then
                indirect[#indirect+1]={target=event.target,source=event.source,amount=event.amount,kind=event.cause}
            end
        end
        self:record(actor,changes,indirect)
        return
    end
    for _,event in ipairs(events or {}) do
        local target=event.target
        local entry=target and self.byKey[unitKey(target.team,target.slot)]
        if entry and event.kind=="health_changed" then entry.remainingHp=math.max(0,event.after) end
        if entry and event.effect then
            local amount=math.max(0,math.floor(event.amount or 0))
            local source=self:entryForSource(event.source or actor,target)
            if event.kind=="damage" then
                entry.damageReceived=entry.damageReceived+amount
                if source and source.team~=target.team then self:creditDamage(source,amount) end
            elseif event.kind=="healing" then
                entry.healingReceived=entry.healingReceived+amount
                if source then source.healingDone=source.healingDone+amount end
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
