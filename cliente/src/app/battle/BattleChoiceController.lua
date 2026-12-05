-- Fluxo direto: tocar no personagem e no alvo executa a acao automaticamente.
-- Nao abre descricao, escolha de habilidade ou confirmacao durante o ataque.
local Combat = require("app.logic.Combat")
local M = {}
M.__index = M

function M.new(context)
    return setmetatable({ ctx = context, selection = context.selection }, M)
end

function M:execute()
    if self.ctx.isBlocked() then return end
    local actor = self.selection.actor
    local plan = self.selection:confirm()
    if not plan then self.ctx.restart(actor); return end
    self.ctx.commit(plan)
end

function M:target(target)
    if self.ctx.isBlocked() or not self.selection.actor then return end
    if self.selection:needsTarget() and not self.selection:selectTarget(target) then return end
    self:execute()
end

function M:chooseAction(action)
    if self.ctx.isBlocked() or not self.selection:selectAction(action) then return end
    if not self.selection:needsTarget() then self:target(); return end
    local actor = self.selection.actor
    self.ctx.chooseTarget(actor, function(target) self:target(target) end)
    if self.ctx.autoPlay then self:target(Combat.validTargets(self.ctx.battle, actor)[1]) end
end

function M:selectActor(actor)
    if self.ctx.isBlocked() or not self.selection:selectActor(actor) then return end
    self:chooseAction(Combat.decideAction(self.ctx.battle, actor))
end

return M
