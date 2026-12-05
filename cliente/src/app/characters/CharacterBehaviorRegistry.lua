-- Registro explicito de comportamento por personagem. Sem require do executor.
local entries={
    [29]=require("app.characters.behaviors.Character_29"),
    [20002]=require("app.characters.behaviors.Character_20002"),
    [20006]=require("app.characters.behaviors.Character_20006"),
    [20010]=require("app.characters.behaviors.Character_20010"),
    [20012]=require("app.characters.behaviors.Character_20012"),
    [20017]=require("app.characters.behaviors.Character_20017"),
    [20018]=require("app.characters.behaviors.Character_20018"),
    [20019]=require("app.characters.behaviors.Character_20019"),
    [20020]=require("app.characters.behaviors.Character_20020"),
    [20029]=require("app.characters.behaviors.Character_20029"),
    [20030]=require("app.characters.behaviors.Character_20030"),
    [20032]=require("app.characters.behaviors.Character_20032"),
    [20034]=require("app.characters.behaviors.Character_20034"),
    [20035]=require("app.characters.behaviors.Character_20035"),
    [20036]=require("app.characters.behaviors.Character_20036"),
    [20037]=require("app.characters.behaviors.Character_20037"),
    [20043]=require("app.characters.behaviors.Character_20043"),
    [20046]=require("app.characters.behaviors.Character_20046"),
    [20049]=require("app.characters.behaviors.Character_20049"),
    [20055]=require("app.characters.behaviors.Character_20055"),
    [20064]=require("app.characters.behaviors.Character_20064"),
    [20065]=require("app.characters.behaviors.Character_20065"),
    [20093]=require("app.characters.behaviors.Character_20093"),
    [20094]=require("app.characters.behaviors.Character_20094"),
    [20095]=require("app.characters.behaviors.Character_20095"),
    [20097]=require("app.characters.behaviors.Character_20097"),
    [20100]=require("app.characters.behaviors.Character_20100"),
    [20101]=require("app.characters.behaviors.Character_20101"),
    [20102]=require("app.characters.behaviors.Character_20102"),
    [20107]=require("app.characters.behaviors.Character_20107"),
    [20108]=require("app.characters.behaviors.Character_20108"),
    [20109]=require("app.characters.behaviors.Character_20109"),
    [20111]=require("app.characters.behaviors.Character_20111"),
    [20115]=require("app.characters.behaviors.Character_20115"),
    [20116]=require("app.characters.behaviors.Character_20116"),
    [20118]=require("app.characters.behaviors.Character_20118"),
    [20123]=require("app.characters.behaviors.Character_20123"),
    [20126]=require("app.characters.behaviors.Character_20126"),
    [20127]=require("app.characters.behaviors.Character_20127"),
    [20131]=require("app.characters.behaviors.Character_20131"),
    [20132]=require("app.characters.behaviors.Character_20132"),
    [20134]=require("app.characters.behaviors.Character_20134"),
    [20136]=require("app.characters.behaviors.Character_20136"),
}
local M={}
function M.get(id) return entries[tonumber(id)] end
function M.dispatch(hook,unit,context)
    local behavior=unit and M.get(unit.id)
    local handler=behavior and behavior[hook]
    if handler then return handler(context) end
end
function M.ids()
    local out={};for id in pairs(entries)do out[#out+1]=id end;table.sort(out);return out
end
return M
