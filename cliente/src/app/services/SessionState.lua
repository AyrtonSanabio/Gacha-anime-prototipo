-- Estado efemero de navegacao separado dos dados do jogador, com ponte legada.
local M={}
local KEYS={selectedCharacter=true,selectedEquipmentCharacterId=true,pendingBattle=true,
    recruitAnime=true,campaignCutsceneStage=true,_formationContext=true,_pendingEventAttempt=true}
function M.isTransient(key) return KEYS[key]==true end
function M.attach(state)
    local session={}
    for key in pairs(KEYS) do session[key]=rawget(state,key);rawset(state,key,nil) end
    rawset(state,"session",session)
    setmetatable(state,{
        __index=function(_,key) if KEYS[key] then return session[key] end end,
        __newindex=function(t,key,value)
            if KEYS[key] then session[key]=value else rawset(t,key,value) end
        end,
    })
    return session
end
return M
