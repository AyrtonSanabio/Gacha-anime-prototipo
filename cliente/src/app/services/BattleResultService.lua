-- Coordena uma conclusao atomica; regras de modo e textos vivem fora daqui.
local M={}
M.__index=M
local Defaults={
    state=require("app.services.StateService"),statistics=require("app.logic.PlayerStatistics"),
    progression=require("app.logic.Progression"),config=require("app.logic.BattleConfig"),
    arena=require("app.logic.Arena"),tower=require("app.logic.TrialTower"),
    campaign=require("app.logic.Campaign"),explore=require("app.logic.AdventureExplore"),
    modes=require("app.battle.BattleModeRegistry"),random=math.random,now=os.time,
}
function M.new(deps)
    local resolved={}
    for k,v in pairs(Defaults) do resolved[k]=v end
    for k,v in pairs(deps or {}) do resolved[k]=v end
    return setmetatable({deps=resolved},M)
end
function M:tryFinish(shared,pending,characters,won,round,report)
    if self.result then return true,self.result end
    pending=pending or {}
    local d=self.deps
    local ok,result=d.state.tryTransaction(shared,function(state)
        local outcome=d.modes.get(pending.mode).resolve(state,
            {pending=pending,characters=characters,won=won,round=round},d)
        d.statistics.recordBattle(state,report,won,round)
        state.events=state.events or {};state.events.taskProgress=state.events.taskProgress or {}
        state.events.taskProgress.battlesFought=(state.events.taskProgress.battlesFought or 0)+1
        return {outcome=outcome,report=report,playerWon=won,nextScene=pending.returnScene or "MainScene"}
    end)
    if not ok then return false,result end
    self.result=result
    return true,result
end
-- Compatibilidade com consumidores que tratam a falha como excecao.
function M:finish(...)
    local ok,result=self:tryFinish(...)
    if not ok then error(result or "falha ao gravar resultado",2) end
    return result
end
return M
