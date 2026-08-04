-- Montagem deterministica das duas equipes da batalha.
local KitCatalog = require("app.characters.KitCatalog")

local M = {}

function M.seed(value)
    local seed = 0
    local text = tostring(value or "battle")
    for i = 1, #text do
        seed = (seed + string.byte(text, i) * i) % 10007
    end
    return seed
end

local function addUnique(out, used, character, slot)
    if not character or used[character.id] then return false end
    used[character.id] = true
    out[slot or (#out + 1)] = character
    return true
end

function M.player(shared, Formation, CharacterData)
    local team, used = {}, {}
    for slot, id in ipairs(Formation.slots(shared)) do
        if id and id ~= 0 then
            addUnique(team, used, CharacterData.getById(id), slot)
        end
    end
    return team
end

function M.enemy(CharacterData, pending, seed, teamSize)
    local team, used = {}, {}
    if pending and type(pending.enemyTeam) == "table" then
        for slot, id in ipairs(pending.enemyTeam) do
            addUnique(team, used, CharacterData.getById(id), slot)
        end
        if pending.mode == "friend" then return team end
    end
    if pending and pending.enemy then
        local enemy = pending.enemy
        local character = enemy.id and CharacterData.getById(enemy.id) or nil
        if character and (pending.mode == "arena" or enemy.boss == true
            or KitCatalog.has(character.id)) then
            addUnique(team, used, character, 1)
        end
    end

    -- A Arena é um duelo da equipe contra o personagem escolhido. Não preenche
    -- as outras vagas com rivais aleatórios como nas batalhas 6x6.
    if pending and pending.mode == "arena" and team[1] then return team end

    local roster = {}
    for _, character in ipairs(CharacterData.sampleRoster) do
        if KitCatalog.has(character.id) then roster[#roster + 1] = character end
    end
    assert(#roster > 0, "nenhum personagem com kit disponivel")
    for slot = 1, teamSize do
        if not team[slot] then
            for offset = 0, #roster - 1 do
                local index = ((seed + slot * 37 + offset) % #roster) + 1
                if addUnique(team, used, roster[index], slot) then break end
            end
        end
    end
    return team
end

return M
