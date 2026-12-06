-- Escrita de HP e diario de efeitos. Sem engine e sem referencias vivas nos eventos.
local M = {}
local function reference(unit)
    if type(unit) ~= "table" then return unit end
    return {id=unit.id,team=unit.team,slot=unit.slot,name=unit.name}
end
function M.begin(battle, actor)
    battle._healthJournal = {source=reference(actor), events={}}
end
function M.set(unit, value, source, cause)
    local before = unit.hp or 0
    unit.hp = value
    local journal = unit._battle and unit._battle._healthJournal
    if journal and before ~= value then
        local events = journal.events
        events[#events+1] = {kind=value<before and "damage" or "healing",
            effect=true, target=reference(unit), source=reference(source) or journal.source,
            amount=math.abs(value-before), before=before, after=value, cause=cause}
    end
    return value
end
-- Passivas usam o dono do comportamento como autor, mesmo na acao do rival.
function M.invoke(unit, handler, context)
    local journal=unit._battle and unit._battle._healthJournal
    if not journal then return handler(context) end
    local previous=journal.source
    journal.source=reference(unit)
    local ok,result,extra=pcall(handler,context)
    journal.source=previous
    if not ok then error(result,0) end
    return result,extra
end
function M.finish(battle)
    local journal=battle._healthJournal
    battle._healthJournal=nil
    return journal and journal.events or {}
end
return M
