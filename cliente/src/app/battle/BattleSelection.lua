-- Estado da escolha do jogador. Nenhuma consulta executa combate ou gasta SP.
local Combat = require("app.logic.Combat")
local Skills = require("app.logic.Skills")
local M = {}
M.__index = M

function M.new(battle, acted)
    return setmetatable({ battle = battle, acted = acted }, M)
end

function M:cancel()
    self.actor, self.action, self.target = nil, nil, nil
end

function M:selectActor(unit)
    if not unit or unit.team ~= "player" or not Combat.isAlive(unit)
        or self.acted[unit.slot] then return false end
    local belongs = false
    for _, member in ipairs(self.battle.player) do if member == unit then belongs = true end end
    if not belongs then return false end
    self:cancel()
    self.actor = unit
    return true
end

function M:selectAction(action)
    if not self.actor then return false end
    for _, allowed in ipairs(Combat.playerActions(self.battle, self.actor)) do
        if allowed == action then
            self.action, self.target = action, nil
            return true
        end
    end
    return false
end

function M:needsTarget()
    if not self.actor or not self.action then return false end
    local skill = self.actor.kit[self.action]
    return self.action ~= "ultimate" or not Combat.isSupportKeyword(Skills.keywordOf(skill))
end

function M:selectTarget(target)
    if not self:needsTarget() then return false end
    for _, candidate in ipairs(Combat.validTargets(self.battle, self.actor)) do
        if candidate == target then self.target = target; return true end
    end
    return false
end

function M:confirm()
    local actor, action, target = self.actor, self.action, self.target
    if not actor or self.acted[actor.slot] or not Combat.isAlive(actor) then return nil end
    local allowed = false
    for _, value in ipairs(Combat.playerActions(self.battle, actor)) do
        if value == action then allowed = true end
    end
    if not allowed or (self:needsTarget() and not self:selectTarget(target)) then return nil end
    self.acted[actor.slot] = true
    self:cancel()
    return { actor = actor, action = action, target = target }
end

return M
