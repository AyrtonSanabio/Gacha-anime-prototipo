--[[
CombatFrameAudio.lua

Linha do tempo sonora das folhas de ataque. Cada entrada foi auditada sobre os
seis quadros visuais: preparacao, liberacao e contatos sao eventos distintos.
O retorno 6 -> 1 da animacao e deliberadamente silencioso.
]]

local Profiles = require("app.logic.CombatAudioProfiles")
local S = Profiles.SOUNDS

local M = {}

local function A(family, hits, prep, release, frameSounds)
    return {
        family = family,
        hits = hits or { 5 },
        prep = prep == nil and 2 or prep,
        release = release,
        frameSounds = frameSounds or {},
    }
end

local function T(basic, charged, ultimate)
    return { basic = basic, charged = charged, ultimate = ultimate }
end

local P, SW, E, F = "physical", "sword", "energy", "fire"
local L, W, MGC = "lightning", "water", "magic"
local SUP, TNK, WIND = "support", "tank", "wind"

-- 77 personagens x 3 acoes. hits representa contato visual, nao quantidade de dano.
M.AUDIT = {
    [20002]=T(A(F,{5},2,3),A(F,{5},2,3),A(F,{5},2,3)),
    [20004]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20006]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20007]=T(A(F,{5},2,3),A(F,{5},2,3),A(F,{5},2,3)),
    [20008]=T(A(L,{5},2,3),A(L,{5},2,3),A(L,{5},2,3)),
    [20009]=T(A(L,{5},2,3),A(L,{5},2,3),A(L,{5},2,3)),
    [20011]=T(A(WIND,{5},2,3),A(WIND,{5},2,3),A(WIND,{5},2,3)),
    [20012]=T(A(TNK,{4,5}),A(TNK,{4,5}),A(TNK,{4,5})),
    [20013]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20014]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20015]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20016]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20017]=T(A(TNK,{4,5}),A(TNK,{4,5}),A(TNK,{4,5})),
    [20018]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20020]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20023]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20024]=T(A(P,{3,4,5}),A(P,{4,5}),A(P,{3,4,5})),
    [20025]=T(A(W,{5},2,3),A(W,{5},2,3),A(MGC,{5},2,3)),
    [20029]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20030]=T(A(P,{3,4,5}),A(E,{5},2,3),A(E,{5},2,3)),
    [20031]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20032]=T(A(P,{3,4,5}),A(W,{4,5},2,3),A(W,{4,5},2,3)),
    [20033]=T(A(P,{3,4,5}),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20034]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20035]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(F,{3,4,5},2,3)),
    [20037]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20039]=T(A(P,{3,4,5}),A(SUP,{5},2,3),A(SUP,{5},2,3)),
    [20040]=T(A(P,{3,4,5}),A(P,{3,4,5}),A(F,{3,4,5},2,3)),
    [20041]=T(A(P,{3,4,5}),A(MGC,{5},2,3),A(F,{3,4,5},2,3)),
    [20044]=T(A(P,{3,4,5}),A(P,{4,5}),A(P,{3,4,5})),
    [20049]=T(A(P,{3,4,5}),A(P,{4,5}),A(P,{3,4,5})),
    [20050]=T(A(P,{3,4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20052]=T(A(P,{4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20055]=T(A(P,{3,4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20056]=T(A(W,{3,4,5},2,3),A(W,{3,4,5},2,3),A(W,{3,4,5},2,3)),
    [20057]=T(A(P,{3,4,5}),A(MGC,{5},2,3),A(P,{3,4,5})),
    [20066]=T(A(P,{3,4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20067]=T(A(P,{3,4,5}),A(P,{4,5}),A(P,{3,4,5})),
    [20068]=T(A(P,{3,4,5}),A(W,{4,5},2,3),A(W,{3,4,5},2,3)),
    [20075]=T(A(P,{4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20077]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20078]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20079]=T(A(SUP,{5},2,3),A(SUP,{5},2,3),A(SUP,{5},2,3)),
    [20080]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20081]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20083]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20085]=T(A(SUP,{5},2,3),A(SUP,{5},2,3),A(SUP,{5},2,3)),
    [20088]=T(A(W,{5},2,3),A(W,{4,5},2,3),A(W,{4,5},2,3)),
    [20089]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20090]=T(A(W,{5},2,3),A(W,{5},2,3),A(W,{5},2,3)),
    [20094]=T(A(MGC,{5},2,3),A(SUP,{5},2,3),A(MGC,{5},2,3)),
    [20095]=T(A(P,{3,4,5}),A(E,{5},2,3),A(E,{5},2,3)),
    [20099]=T(A(P,{3,4,5}),A(W,{5},2,3),A(E,{5},2,3)),
    [20100]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20102]=T(A(MGC,{5},2,3),A(MGC,{5},2,3),A(MGC,{5},2,3)),
    [20105]=T(
        A(P,{3,5},2,nil,{[5]={S.hitHeavy}}),
        A(F,{5,6},2,3,{[5]={S.hitMedium},[6]={S.fireWhoosh,S.impact}}),
        A(F,{4,5,6},2,3,{[4]={S.hitLight},[5]={S.fireWhoosh,S.hitMedium},[6]={S.fire,S.impact}})
    ),
    [20106]=T(A(P,{4,5}),A(P,{3,4,5}),A(P,{3,4,5})),
    [20107]=T(A(F,{5},2,3),A(F,{4,5},2,3),A(F,{4,5},2,3)),
    [20108]=T(A(F,{5},2,3),A(F,{4,5},2,3),A(F,{4,5},2,3)),
    [20109]=T(A(P,{3,4,5}),A(W,{3,4,5},2,3),A(W,{3,4,5},2,3)),
    [20112]=T(
        A(P,{3,4,5},2,nil,{[5]={S.sasukeChidori,S.thunder}}),
        A(L,{4,5},2,3,{[4]={S.hitMedium},[5]={S.sasukeChidori,S.thunder}}),
        A(L,{4,5},2,3,{[4]={S.hitHeavy},[5]={S.sasukeChidori,S.thunder}})
    ),
    [20113]=T(A(SW,{3,4,5}),A(W,{3,4,5},2,3),A(W,{3,4,5},2,3)),
    [20115]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(L,{3,4,5},2,3)),
    [20116]=T(A(SW,{3,4,5}),A(F,{5},2,3),A(F,{5},2,3)),
    [20117]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20123]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20124]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20125]=T(A(SW,{3,4,5}),A(SW,{3,4,5,6}),A(SW,{3,4,5})),
    [20126]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20127]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20128]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20130]=T(A(TNK,{3,4,5}),A(SUP,{5},2,3),A(TNK,{3,4,5})),
    [20131]=T(A(E,{5},2,3),A(E,{5},2,3),A(E,{5},2,3)),
    [20132]=T(A(TNK,{3,4,5}),A(TNK,{3,4,5}),A(TNK,{3,4,5})),
    [20133]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
    [20134]=T(A(SW,{3,4,5}),A(SW,{3,4,5,6}),A(SW,{3,4,5})),
    [20136]=T(A(SW,{3,4,5}),A(SW,{3,4,5}),A(SW,{3,4,5})),
}

local PREP = {
    physical={S.swing},sword={S.swing},tank={S.swing},energy={S.magic},
    fire={S.magic},lightning={S.magic},water={S.magic},wind={S.magic},
    magic={S.magic},support={S.magic},
}
local RELEASE = {
    energy={S.energy},fire={S.fireWhoosh},lightning={S.thunder},
    water={S.water},wind={S.wind},magic={S.magic},support={S.magic},
}
local CONTACT = {
    physical={S.hitLight,S.hitMedium,S.hitHeavy},sword={S.slash,S.slash,S.slash},
    tank={S.hitMedium,S.hitHeavy,S.impact},energy={S.energy},
    fire={S.hitMedium,S.fire,S.impact},lightning={S.hitMedium,S.thunder,S.impact},
    water={S.water},wind={S.wind},magic={S.magic},support={S.heal},
}

local function idOf(unit,event) return tonumber(unit and unit.id or event and event.actorId) end
local function actionOf(event)
    local action=event and event.action or "basic"
    if action=="counter" or action=="followup" then return "basic" end
    return action
end
local function copy(list)
    local out={}; for _,value in ipairs(list or {}) do out[#out+1]=value end; return out
end
local function unique(list)
    local out,seen={},{}
    for _,value in ipairs(list or {}) do
        if value and not seen[value] then seen[value]=true; out[#out+1]=value end
    end
    return out
end
local function isHaki(sound)
    return type(sound)=="string" and string.find(string.lower(sound),"haki",1,true)~=nil
end
local function profilePlans(unit,event,spec)
    local _,specific=Profiles.actionProfile(unit,event)
    local prep=specific and specific.start or PREP[spec.family] or PREP.physical
    local final=specific and specific.impact or {(CONTACT[spec.family] or CONTACT.physical)[1]}
    return prep,final
end

function M.specFor(unit,event)
    local actions=M.AUDIT[idOf(unit,event)]
    return actions and actions[actionOf(event)] or nil
end
function M.has(unit,event) return M.specFor(unit,event)~=nil end

function M.timelineFor(unit,event)
    local spec=M.specFor(unit,event); if not spec then return nil end
    local prep,final=profilePlans(unit,event,spec)
    local byFrame={}
    local function add(frame,sounds,role)
        if not frame or not sounds or #sounds==0 then return end
        local entry=byFrame[frame]
        if not entry then entry={frame=frame,sounds={},role=role}; byFrame[frame]=entry end
        for _,sound in ipairs(sounds) do entry.sounds[#entry.sounds+1]=sound end
    end
    add(spec.prep,prep,"prepare")
    add(spec.release,RELEASE[spec.family],"release")
    local pool=CONTACT[spec.family] or CONTACT.physical
    for ordinal,frame in ipairs(spec.hits) do
        local sounds=spec.frameSounds[frame]
        if not sounds then
            sounds=ordinal==#spec.hits and final or {pool[math.min(ordinal,#pool)]}
        end
        add(frame,sounds,"impact")
    end
    local timeline={}
    local hakiUsed=false
    for frame=1,6 do
        local entry=byFrame[frame]
        if entry then
            local filtered={}
            for _,sound in ipairs(unique(entry.sounds)) do
                if not isHaki(sound) or not hakiUsed then
                    filtered[#filtered+1]=sound
                    if isHaki(sound) then hakiUsed=true end
                end
            end
            entry.sounds=filtered
            if #filtered>0 then timeline[#timeline+1]=entry end
        end
    end
    return timeline
end

function M.soundsAt(unit,event,sequencePosition,frameIndex)
    if tonumber(sequencePosition or 0)>6 then return {} end
    local wanted=tonumber(frameIndex or sequencePosition)
    for _,entry in ipairs(M.timelineFor(unit,event) or {}) do
        if entry.frame==wanted then return copy(entry.sounds) end
    end
    return {}
end

function M.allSounds()
    local out,seen={},{}
    for id,actions in pairs(M.AUDIT) do
        for action in pairs(actions) do
            for _,entry in ipairs(M.timelineFor({id=id},{action=action}) or {}) do
                for _,sound in ipairs(entry.sounds) do
                    if not seen[sound] then seen[sound]=true; out[#out+1]=sound end
                end
            end
        end
    end
    return out
end

return M
