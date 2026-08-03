-- Operacoes de colecao do jogador.
--
-- O CharacterRegistry permanece somente leitura; este servico concentra as
-- mutacoes de posse e fragmentos enquanto CharacterData ainda produz os dados.
local CharacterData = require("app.logic.CharacterData")
local CharacterRegistry = require("app.characters.CharacterRegistry")

local M = {}

M.DUP_SHARDS = CharacterData.DUP_SHARDS

function M.isOwned(shared, id)
    return CharacterData.isOwned(shared, tonumber(id))
end

function M.grant(shared, id)
    return CharacterData.grant(shared, tonumber(id))
end

function M.owned(shared)
    local out = {}
    for _, id in ipairs(shared.ownedCharacters or {}) do
        local character = CharacterRegistry.identity(id)
        if character then out[#out + 1] = character end
    end
    return out
end

function M.selfTest()
    local first
    for _, character in ipairs(CharacterRegistry.roster()) do
        if character.recruitable then
            first = character
            break
        end
    end
    assert(first, "roster sem personagem recrutavel")
    local state = { ownedCharacters = {}, characterShards = {} }
    assert(M.grant(state, first.id) == "new", "primeira concessao nao foi nova")
    assert(M.isOwned(state, first.id), "personagem concedido nao consta na colecao")
    assert(M.grant(state, first.id) == "dup", "duplicata nao foi reconhecida")
    assert(state.characterShards[first.id] == M.DUP_SHARDS,
        "fragmentos de duplicata divergentes")
    assert(M.owned(state)[1] == first, "colecao nao resolveu identidade canonica")
    return true
end

return M
