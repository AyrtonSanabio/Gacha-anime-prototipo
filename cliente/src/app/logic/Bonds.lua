--[[
Bonds.lua

Vínculos (羁绊 / fate_relationship): grupos de personagens que, quando você
POSSUI todos, ficam "ativos" e dão um bônus fixo de atributo aos membros. O
jogo-fonte tem 325 vínculos (podendo até liberar a skill combinada); aqui é um
conjunto inicial jogável de 12 vínculos.

Bonds.bonusFor(shared, charId) devolve o bônus somado dos vínculos ativos que
incluem aquele personagem -- aplicado em Progression.effectiveStats.
]]

local M = {}

-- membros por id de personagem (roster tem ids 1..86); bônus fixo por vínculo
M.BONDS = {
    { id = "b01", name = "Irmãos de Armas",   members = { 1, 2, 3 },    bonus = { atk = 220, hp = 1200 } },
    { id = "b02", name = "Guardiões",         members = { 4, 5, 6 },    bonus = { def = 160, hp = 2200 } },
    { id = "b03", name = "Lâminas Gêmeas",    members = { 7, 8 },       bonus = { atk = 180 } },
    { id = "b04", name = "Ordem Antiga",      members = { 9, 10, 11 },  bonus = { atk = 160, def = 120 } },
    { id = "b05", name = "Vanguarda",         members = { 12, 13, 14 }, bonus = { hp = 3000 } },
    { id = "b06", name = "Elementalistas",    members = { 15, 16, 17 }, bonus = { atk = 280 } },
    { id = "b07", name = "Sentinelas",        members = { 18, 19 },     bonus = { def = 200 } },
    { id = "b08", name = "Caçadores",         members = { 20, 21, 22 }, bonus = { atk = 200, hp = 1500 } },
    { id = "b09", name = "Conselho",          members = { 23, 24, 25 }, bonus = { def = 150, atk = 150 } },
    { id = "b10", name = "Renegados",         members = { 26, 27 },     bonus = { atk = 240 } },
    { id = "b11", name = "Protetores",        members = { 28, 29, 30 }, bonus = { hp = 3500, def = 100 } },
    { id = "b12", name = "Mestres",           members = { 31, 32, 33 }, bonus = { atk = 320, def = 180 } },
}

local function ownsAll(shared, members)
    for _, id in ipairs(members) do
        local has = false
        for _, oid in ipairs(shared.ownedCharacters) do
            if oid == id then has = true; break end
        end
        if not has then return false end
    end
    return true
end

function M.isActive(shared, bond)
    return ownsAll(shared, bond.members)
end

function M.hasMember(bond, charId)
    for _, id in ipairs(bond.members) do
        if id == charId then return true end
    end
    return false
end

-- bônus somado dos vínculos ATIVOS que incluem charId
function M.bonusFor(shared, charId)
    local hp, atk, def = 0, 0, 0
    for _, b in ipairs(M.BONDS) do
        if M.hasMember(b, charId) and M.isActive(shared, b) then
            hp = hp + (b.bonus.hp or 0)
            atk = atk + (b.bonus.atk or 0)
            def = def + (b.bonus.def or 0)
        end
    end
    return hp, atk, def
end

function M.activeCount(shared)
    local n = 0
    for _, b in ipairs(M.BONDS) do
        if M.isActive(shared, b) then n = n + 1 end
    end
    return n
end

return M
