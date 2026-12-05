-- Registro explicito de estrategias; nenhuma dependencia de tela.
local entries={
    quick=require("app.battle.modes.Quick"), arena=require("app.battle.modes.Arena"),
    tower=require("app.battle.modes.Tower"), campaign=require("app.battle.modes.Campaign"),
    friend=require("app.battle.modes.Friend"), explore=require("app.battle.modes.Explore"),
}
local M={}
function M.get(key) return entries[key] or entries.quick end
return M
