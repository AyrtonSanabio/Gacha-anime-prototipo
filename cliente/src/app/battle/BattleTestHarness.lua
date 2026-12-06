-- Ensaios opt-in. Nao abre janelas, nao conhece cenas e nao altera saves.
local M={};M.__index=M
function M.new(options)
    options=options or {}
    local getenv=options.getenv or os.getenv or function()end
    local actions={}
    for action in tostring(getenv("GACHA_TEST_COMBAT_SEQUENCE") or ""):gmatch("[^,%s]+") do
        if action=="basic" or action=="charged" or action=="ultimate" then actions[#actions+1]=action end
    end
    local characterId=tonumber(getenv("GACHA_TEST_COMBAT_CHARACTER") or "")
    local clock=options.clock or os.clock
    if not options.clock then
        pcall(function()local socket=require("socket");if socket.gettime then clock=socket.gettime end end)
    end
    return setmetatable({autoPlay=getenv("GACHA_TEST_AUTOPLAY")=="1",actions=actions,
        characterId=characterId,sequenceActive=characterId~=nil and #actions>0,clock=clock,
        logger=options.logger or function(...)require("app.log").write(...)end,index=0},M)
end
function M:trace(...)
    if not self.sequenceActive and not self.autoPlay then return end
    local now=self.clock();self.startedAt=self.startedAt or now
    self.logger("COMBAT_TEST",string.format("%.3f",now-self.startedAt),...)
end
function M:prepareSequence(players,enemies)
    if not self.sequenceActive then return false end
    for _,unit in ipairs(players)do if unit.id==self.characterId then self.unit=unit;break end end
    for _,unit in ipairs(enemies)do if unit.hp>0 then self.target=unit;break end end
    if not self.unit or not self.target then
        self:trace("SETUP_FAIL",self.unit and "missing_target" or "missing_character");return false
    end
    -- Exclusivo do ensaio explicito: evita terminar antes de testar as tres acoes.
    self.target.maxHp=math.max(self.target.maxHp,self.unit.atk*100)
    self.target.hp=self.target.maxHp
    self.index=0
    self:trace("SEQUENCE_START",self.unit.name,table.concat(self.actions,","))
    return true
end
function M:advance(resolve)
    if not self.unit or not self.target then return false end
    self.index=self.index+1
    local action=self.actions[self.index]
    if not action then self:trace("SEQUENCE_COMPLETE",self.unit.name);return false end
    self:trace(action,"RUN_REQUEST",self.index)
    resolve(self.unit,self.target,action)
    return true
end
return M
