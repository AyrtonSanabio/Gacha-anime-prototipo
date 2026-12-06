-- Deltas atomicos produzidos pelo motor. Somente dados, sem unidades/nos vivos.
local Effects=require("app.logic.Effects")
local Health=require("app.logic.BattleHealth")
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
function M.capture(battle,actor)
    Health.begin(battle,actor)
    local out={battle=battle}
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
    local accounted={}
    local function key(unit) return tostring(unit.team)..":"..tostring(unit.slot) end
    local function appendEffect(change)
        change.sequence=#out+1; out[#out+1]=change
        local k=key(change.target)
        accounted[k]=(accounted[k] or 0)+(change.after-change.before)
        if change.before>0 and change.after<=0 then emit("died",change.target)
        elseif change.before<=0 and change.after>0 then emit("revived",change.target) end
    end
    for _,change in ipairs(Health.finish(before.battle)) do appendEffect(change) end
    for _,b in ipairs(before)do
        local u=b.unit
        -- Compatibilidade com extensoes externas que ainda escrevem HP diretamente.
        local missing=(u.hp-b.hp)-(accounted[key(u)] or 0)
        if missing~=0 then
            appendEffect({kind=missing<0 and "damage" or "healing",effect=true,
                target=M.reference(u),source=M.reference(actor),amount=math.abs(missing),
                before=u.hp-missing,after=u.hp,cause="untracked"})
        end
        if b.hp~=u.hp then emit("health_changed",u,{before=b.hp,after=u.hp}) end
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
