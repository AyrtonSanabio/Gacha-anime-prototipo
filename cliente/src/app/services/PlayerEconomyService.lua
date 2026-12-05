-- Operacoes completas: custo + premio/progresso + save antes de retornar sucesso.
local S=require("app.services.StateService")
local M={};M.__index=M
local Defaults={equipment=require("app.logic.EquipmentInstances"),progression=require("app.logic.Progression"),
    recruit=require("app.logic.Recruit"),shop=require("app.logic.ShopStock"),config=require("app.logic.ShopConfig"),random=math.random}
function M.new(deps)
    local d={};for k,v in pairs(Defaults)do d[k]=v end;for k,v in pairs(deps or {})do d[k]=v end
    return setmetatable({deps=d},M)
end
local function grant(d,state,item)
    if not d.equipment.grant(state,item.key,1)then
        state.inventory=state.inventory or {};state.inventory[item.key]=(state.inventory[item.key] or 0)+1
    end
end
function M:buy(state,item)
    return S.tryTransaction(state,function(s)
        if not item or not item.key or not tonumber(item.price) or item.price<0 then return false,"invalid" end
        if not S.spendCurrency(s,item.currency,item.price)then return false,"currency" end
        grant(self.deps,s,item);return item
    end)
end
function M:mystery(state,items)
    return S.tryTransaction(state,function(s)
        if not items or #items==0 then return false,"empty" end
        if not S.spendCurrency(s,"diamond",self.deps.config.mysteryCost)then return false,"currency" end
        local item=items[self.deps.random(#items)];grant(self.deps,s,item);return item
    end)
end
function M:refresh(state,items)
    return S.tryTransaction(state,function(s)
        local ok,cost,reason=self.deps.shop.doRefresh(s,items)
        if not ok then return false,reason end;return cost
    end)
end
function M:recruit(state,anime,slug,poolKey,count,free,classFilter)
    local d=self.deps
    return S.tryTransaction(state,function(s)
        local pool=d.recruit.POOLS[poolKey]
        if not pool or (count~=1 and count~=10) or not d.recruit.hasCandidates(anime,classFilter)then return false,"invalid" end
        if free then
            if count~=1 or d.recruit.freeRemaining(s,slug,poolKey)>0 then return false,"cooldown" end
        elseif not S.spendCurrency(s,pool.currency,d.recruit.priceFor(poolKey,count))then return false,"currency" end
        local results={}
        for i=1,count do
            local r=d.recruit.rollOne(s,anime,poolKey,classFilter)
            if not r then return false,"invalid" end
            results[#results+1]=r
        end
        if free then d.recruit.markFreeUsed(s,slug,poolKey)end
        s.events=s.events or {};s.events.taskProgress=s.events.taskProgress or {}
        s.events.taskProgress.recruitsDone=(s.events.taskProgress.recruitsDone or 0)+count
        return results
    end)
end
function M:equipment(state,operation,...)
    local args={...};local d=self.deps
    return S.tryTransaction(state,function(s)
        if operation~="equip" and operation~="unequip" and operation~="upgrade"then return false,"invalid" end
        local ok,reason=d.equipment[operation](s,unpack(args))
        if not ok then return false,reason or "invalid" end
        return true
    end)
end
function M:levelUp(state,id,order,values)
    local p=self.deps.progression
    return S.tryTransaction(state,function(s)
        if p.get(s,id).level>=p.MAX_LEVEL then return false,"max" end
        for _,key in ipairs(order)do if (s.inventory[key] or 0)>0 then
            s.inventory[key]=s.inventory[key]-1
            return p.addXp(s,id,values[key])
        end end
        return false,"empty"
    end)
end
function M:useStone(state,id,color)
    local p=self.deps.progression
    return S.tryTransaction(state,function(s)
        if not p.STONE_RANK[color]then return false,"invalid" end
        for level=3,1,-1 do
            local key="stone_"..color..level
            if (s.inventory[key] or 0)>0 then
                s.inventory[key]=s.inventory[key]-1
                if not p.useStone(s,id,color,level)then return false,"invalid" end
                return true
            end
        end
        return false,"empty"
    end)
end
function M:starUp(state,character)
    return S.tryTransaction(state,function(s)
        local ok,cost,reason=self.deps.progression.starUp(s,character)
        if not ok then return false,reason end;return cost
    end)
end
return M
