-- Orquestracao da escolha, independente do Cocos. A cena fornece apresentacao
-- e transicoes; o modelo valida e entrega o plano somente na confirmacao.
local Combat = require("app.logic.Combat")
local Preview = require("app.logic.BattlePreview")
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
    if self.ctx.isBlocked() then return end
    if target and not self.selection:selectTarget(target) then return end
    if self.ctx.autoPlay then self:execute(); return end
    local actor, action = self.selection.actor, self.selection.action
    if not actor or not action then return end
    local skill = actor.kit[action]
    self.ctx.showPanel({
        title = self.ctx.nameFor(actor) .. " - " .. skill.name,
        message = Preview.actionText(self.ctx.battle, actor, action, target),
        options = { { text = "CONFIRMAR ACAO", run = function() self:execute() end } },
        cancelText = "TROCAR ACAO", onCancel = function() self.ctx.restart(actor) end,
    })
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
    local actions = Combat.playerActions(self.ctx.battle, actor)
    if self.ctx.autoPlay then self:chooseAction(actions[1]); return end
    local options = {}
    for _, action in ipairs(actions) do
        local selectedAction = action
        options[#options + 1] = {
            text = action == "ultimate" and "USAR ULTIMATE"
                or ((actions[1] == "ultimate" and "GUARDAR ULTIMATE - " or "")
                    .. (action == "charged" and "CARREGADO" or "BASICO")),
            secondary = action ~= "ultimate",
            run = function() self:chooseAction(selectedAction) end,
        }
    end
    self.ctx.showPanel({ title = self.ctx.nameFor(actor),
        message = Preview.actionText(self.ctx.battle, actor, actions[1])
            .. "\nVoce pode voltar antes de confirmar sem gastar o turno.",
        options = options, onCancel = function() self.selection:cancel() end,
    })
end

return M
