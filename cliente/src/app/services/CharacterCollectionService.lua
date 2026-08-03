-- Operacoes de colecao do jogador.
--
-- O CharacterRegistry permanece somente leitura; este servico concentra as
-- mutacoes de posse e fragmentos enquanto CharacterData ainda produz os dados.
local CharacterData = require("app.logic.CharacterData")
local CharacterRegistry = require("app.characters.CharacterRegistry")

local M = {}

M.DUP_SHARDS = CharacterData.DUP_SHARDS

local SEARCH_REPLACEMENTS = {
    ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a",
    ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e",
    ["í"] = "i", ["ì"] = "i", ["î"] = "i", ["ï"] = "i",
    ["ó"] = "o", ["ò"] = "o", ["ô"] = "o", ["õ"] = "o", ["ö"] = "o",
    ["ú"] = "u", ["ù"] = "u", ["û"] = "u", ["ü"] = "u",
    ["ç"] = "c",
}

local function normalizeSearchText(value)
    local normalized = string.lower(tostring(value or ""))
    for accented, plain in pairs(SEARCH_REPLACEMENTS) do
        normalized = normalized:gsub(accented, plain)
    end
    return normalized:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
end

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

-- Retorna personagens possuidos em ordem alfabetica. excludedIds e um mapa
-- opcional id -> true, usado por seletores que nao podem repetir a formacao.
function M.searchOwned(shared, query, excludedIds)
    local token = normalizeSearchText(query)
    local out = {}
    for _, character in ipairs(M.owned(shared)) do
        local excluded = excludedIds and excludedIds[character.id]
        local searchable = normalizeSearchText(table.concat({
            character.name or "",
            character.skinTheme or "",
            character.anime or "",
        }, " "))
        if not excluded and (token == "" or searchable:find(token, 1, true)) then
            out[#out + 1] = character
        end
    end
    table.sort(out, function(a, b)
        local nameA = normalizeSearchText(a.name)
        local nameB = normalizeSearchText(b.name)
        if nameA == nameB then return a.id < b.id end
        return nameA < nameB
    end)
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
    local token = tostring(first.name or ""):sub(1, 3)
    assert(M.searchOwned(state, token)[1] == first, "busca nao encontrou personagem possuido")
    assert(#M.searchOwned(state, token, { [first.id] = true }) == 0,
        "busca ignorou lista de personagens excluidos")
    return true
end

return M
