-- Porta de persistencia: storage e relogio podem ser substituidos nos testes.
local Merge=require("app.logic.StateMerge")
local Session=require("app.services.SessionState")
local M={};M.__index=M
function M.new(opts)
    assert(opts and opts.storage and opts.keys,"repository sem storage/schema")
    return setmetatable({storage=opts.storage,keys=opts.keys,now=opts.now or os.time,
        beforeSave=opts.beforeSave or function()end},M)
end
function M:loadInto(state)
    local saved=self.storage.load()
    if saved then
        local compatible={}
        for key,value in pairs(saved) do
            -- Campos legados desconhecidos ficam disponiveis para migracoes.
            if key~="session" and not Session.isTransient(key) then compatible[key]=value end
        end
        Merge.deepMerge(state,compatible)
    end
    return saved
end
function M:collect(state)
    local out={}
    for _,key in ipairs(self.keys) do out[key]=state[key] end
    return out
end
function M:save(state)
    self.beforeSave(state,self.now())
    return self.storage.save(self:collect(state))
end
return M
