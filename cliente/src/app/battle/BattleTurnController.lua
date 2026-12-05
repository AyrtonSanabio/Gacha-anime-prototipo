-- Ordem, rodadas e ciclo da partida sem Cocos. Pausa e uma dimensao ortogonal.
local DefaultCombat = require("app.logic.Combat")
local M = {}
M.__index = M
local EDGES = {
    ready={choosing_actor=true,resolving=true,finished=true},
    choosing_actor={choosing_target=true,resolving=true,finished=true},
    choosing_target={choosing_actor=true,resolving=true,finished=true},
    resolving={ready=true,result_pending=true,finished=true},
    result_pending={finished=true}, finished={},
}
function M.new(battle, opts)
    opts=opts or {}
    return setmetatable({battle=battle,combat=opts.combat or DefaultCombat,maxRounds=opts.maxRounds or DefaultCombat.CONFIG.maxRounds,
        phase="ready",paused=false,round=1,order={},index=1,acted={}},M)
end
function M:is(phase) return self.phase==phase end
function M:transition(phase)
    if phase==self.phase then return end
    assert(EDGES[self.phase][phase], "transicao de batalha invalida: "..self.phase.." -> "..phase)
    self.phase=phase
end
function M:canAdvance() return not self.paused and self:is("ready") end
function M:beginAction() self:transition("resolving") end
function M:completeAction(pending)
    assert(self:is("resolving"), "nenhuma acao em resolucao")
    if pending then self:transition("result_pending");return end
    if self.index>#self.order then self.round=self.round+1 end
    self:transition("ready")
end
function M:requestResult()
    if self:is("finished") or self:is("result_pending") then return end
    if not self:is("resolving") then self:beginAction() end
    self:transition("result_pending")
end
function M:finish() self:transition("finished") end
function M:next()
    if not self:canAdvance() then return nil end
    local C=self.combat
    if #self.order==0 or self.index>#self.order then
        if self.round>self.maxRounds then
            return {kind="timeout",won=C.teamHpPct(self.battle.player)>=C.teamHpPct(self.battle.enemy)}
        end
        self.battle.round=self.round
        self.order,self.index,self.acted=C.buildTurnOrder(self.battle),1,{}
    end
    local unit=self.order[self.index]
    self.index=self.index+1
    if unit and C.isAlive(unit) then
        if unit.team=="player" then
            local choices=C.availableActors(self.battle,"player",self.acted)
            if #choices>0 then self:transition("choosing_actor");return {kind="player",choices=choices} end
        else
            self:beginAction()
            return {kind="enemy",unit=unit}
        end
    end
    if self.index>#self.order then self.round=self.round+1 end
    return {kind="skip"}
end
return M
