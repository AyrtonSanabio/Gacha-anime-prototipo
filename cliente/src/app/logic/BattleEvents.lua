-- Deltas atomicos produzidos pelo motor. Somente dados, sem unidades/nos vivos.
local Effects=require("app.logic.Effects")
local M={}
function M.reference(unit)
    if type(unit)~="table" then return unit end
    return {id=unit.id,team=unit.team,slot=unit.slot,name=unit.name}
end
local function statuses(unit)
    local out={}
    for _,s in ipairs(Effects.activeList(unit))do
        out[s.key..":"..tostring(s.stat or "")]=s.key
    end
    return out
end
function M.capture(battle)
    local out={}
    for _,team in ipairs({battle.player,battle.enemy})do
        for _,u in ipairs(team)do
            out[#out+1]={unit=u,hp=u.hp,shield=u._shield or 0,sp=u.sp,statuses=statuses(u)}
            -- Eventos anteriores ja foram entregues ao consumidor da acao anterior.
            u._indirectDamageEvents=nil
        end
    end
    return out
end
function M.finish(before,actor,event)
    local out={}
    local function emit(kind,target,data)
        data=data or {};data.kind=kind;data.sequence=#out+1
        data.target=M.reference(target);out[#out+1]=data
    end
    for _,b in ipairs(before)do
        local u=b.unit
        if b.hp~=u.hp then
            emit("health_changed",u,{before=b.hp,after=u.hp})
            emit(u.hp<b.hp and "damage" or "healing",u,{amount=math.abs(u.hp-b.hp)})
            if b.hp>0 and u.hp<=0 then emit("died",u)
            elseif b.hp<=0 and u.hp>0 then emit("revived",u)end
        end
        if b.shield~=(u._shield or 0)then emit("shield_changed",u,{before=b.shield,after=u._shield or 0})end
        if b.sp~=u.sp then emit("resource_changed",u,{resource="sp",before=b.sp,after=u.sp})end
        local after=statuses(u)
        local keys={};for key in pairs(b.statuses)do keys[#keys+1]=key end;table.sort(keys)
        for _,key in ipairs(keys)do if not after[key]then emit("status_removed",u,{status=b.statuses[key]})end end
        keys={};for key in pairs(after)do keys[#keys+1]=key end;table.sort(keys)
        for _,key in ipairs(keys)do if not b.statuses[key]then emit("status_added",u,{status=after[key]})end end
    end
    for _,dot in ipairs(event.tick and event.tick.events or {})do
        emit("damage_source",actor,{source=M.reference(dot.source),amount=dot.amount,cause=dot.key})
    end
    for _,b in ipairs(before)do
        for _,damage in ipairs(b.unit._indirectDamageEvents or {})do
            emit("damage_source",b.unit,{source=M.reference(damage.source),amount=damage.amount,cause=damage.kind})
        end
    end
    return out
end
return M
