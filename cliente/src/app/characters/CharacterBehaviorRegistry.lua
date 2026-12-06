local Health = require("app.logic.BattleHealth")
-- Registro explicito de comportamento por personagem. Sem require do executor.
local entries={
    [14]=require("app.characters.behaviors.Character_14"),
    [29]=require("app.characters.behaviors.Character_29"),
    [56]=require("app.characters.behaviors.Character_56"),
    [20002]=require("app.characters.behaviors.Character_20002"),
    [20004]=require("app.characters.behaviors.Character_20004"),
    [20006]=require("app.characters.behaviors.Character_20006"),
    [20007]=require("app.characters.behaviors.Character_20007"),
    [20009]=require("app.characters.behaviors.Character_20009"),
    [20010]=require("app.characters.behaviors.Character_20010"),
    [20012]=require("app.characters.behaviors.Character_20012"),
    [20014]=require("app.characters.behaviors.Character_20014"),
    [20017]=require("app.characters.behaviors.Character_20017"),
    [20018]=require("app.characters.behaviors.Character_20018"),
    [20019]=require("app.characters.behaviors.Character_20019"),
    [20020]=require("app.characters.behaviors.Character_20020"),
    [20023]=require("app.characters.behaviors.Character_20023"),
    [20025]=require("app.characters.behaviors.Character_20025"),
    [20027]=require("app.characters.behaviors.Character_20027"),
    [20029]=require("app.characters.behaviors.Character_20029"),
    [20030]=require("app.characters.behaviors.Character_20030"),
    [20032]=require("app.characters.behaviors.Character_20032"),
    [20033]=require("app.characters.behaviors.Character_20033"),
    [20034]=require("app.characters.behaviors.Character_20034"),
    [20035]=require("app.characters.behaviors.Character_20035"),
    [20036]=require("app.characters.behaviors.Character_20036"),
    [20037]=require("app.characters.behaviors.Character_20037"),
    [20038]=require("app.characters.behaviors.Character_20038"),
    [20039]=require("app.characters.behaviors.Character_20039"),
    [20040]=require("app.characters.behaviors.Character_20040"),
    [20043]=require("app.characters.behaviors.Character_20043"),
    [20046]=require("app.characters.behaviors.Character_20046"),
    [20047]=require("app.characters.behaviors.Character_20047"),
    [20049]=require("app.characters.behaviors.Character_20049"),
    [20054]=require("app.characters.behaviors.Character_20054"),
    [20055]=require("app.characters.behaviors.Character_20055"),
    [20056]=require("app.characters.behaviors.Character_20056"),
    [20057]=require("app.characters.behaviors.Character_20057"),
    [20064]=require("app.characters.behaviors.Character_20064"),
    [20065]=require("app.characters.behaviors.Character_20065"),
    [20067]=require("app.characters.behaviors.Character_20067"),
    [20070]=require("app.characters.behaviors.Character_20070"),
    [20076]=require("app.characters.behaviors.Character_20076"),
    [20077]=require("app.characters.behaviors.Character_20077"),
    [20080]=require("app.characters.behaviors.Character_20080"),
    [20085]=require("app.characters.behaviors.Character_20085"),
    [20088]=require("app.characters.behaviors.Character_20088"),
    [20090]=require("app.characters.behaviors.Character_20090"),
    [20093]=require("app.characters.behaviors.Character_20093"),
    [20094]=require("app.characters.behaviors.Character_20094"),
    [20095]=require("app.characters.behaviors.Character_20095"),
    [20097]=require("app.characters.behaviors.Character_20097"),
    [20099]=require("app.characters.behaviors.Character_20099"),
    [20100]=require("app.characters.behaviors.Character_20100"),
    [20101]=require("app.characters.behaviors.Character_20101"),
    [20102]=require("app.characters.behaviors.Character_20102"),
    [20105]=require("app.characters.behaviors.Character_20105"),
    [20107]=require("app.characters.behaviors.Character_20107"),
    [20108]=require("app.characters.behaviors.Character_20108"),
    [20109]=require("app.characters.behaviors.Character_20109"),
    [20111]=require("app.characters.behaviors.Character_20111"),
    [20112]=require("app.characters.behaviors.Character_20112"),
    [20113]=require("app.characters.behaviors.Character_20113"),
    [20115]=require("app.characters.behaviors.Character_20115"),
    [20116]=require("app.characters.behaviors.Character_20116"),
    [20118]=require("app.characters.behaviors.Character_20118"),
    [20121]=require("app.characters.behaviors.Character_20121"),
    [20123]=require("app.characters.behaviors.Character_20123"),
    [20125]=require("app.characters.behaviors.Character_20125"),
    [20126]=require("app.characters.behaviors.Character_20126"),
    [20127]=require("app.characters.behaviors.Character_20127"),
    [20128]=require("app.characters.behaviors.Character_20128"),
    [20130]=require("app.characters.behaviors.Character_20130"),
    [20131]=require("app.characters.behaviors.Character_20131"),
    [20132]=require("app.characters.behaviors.Character_20132"),
    [20133]=require("app.characters.behaviors.Character_20133"),
    [20134]=require("app.characters.behaviors.Character_20134"),
    [20136]=require("app.characters.behaviors.Character_20136"),
}
local M={}
function M.get(id) return entries[tonumber(id)] end
function M.dispatch(hook,unit,context)
    local behavior=unit and M.get(unit.id)
    local handler=behavior and behavior[hook]
    if handler then return Health.invoke(unit,handler,context) end
end
function M.hasTrait(unit,trait)
    local behavior=unit and M.get(unit.id)
    return behavior and behavior.traits and behavior.traits[trait] == true or false
end
function M.ids()
    local out={};for id in pairs(entries)do out[#out+1]=id end;table.sort(out);return out
end
return M
