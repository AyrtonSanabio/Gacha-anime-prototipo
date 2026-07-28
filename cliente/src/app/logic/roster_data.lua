-- roster_data.lua -- AGREGADOR dos elencos por anime.
--
-- Cada anime tem seu próprio arquivo gerado por tools/import_cast.py:
--   roster_one_piece.lua      (86 personagens, ids 1..86 -- já importado)
--   roster_naruto.lua         (ids 1001+ -- aguardando arte do usuário)
--   roster_dragon_ball.lua    (ids 2001+ -- aguardando arte do usuário)
--   roster_jujutsu_kaisen.lua (ids 3001+ -- aguardando arte do usuário)
--
-- A lista de animes vem de app/logic/animes.lua (dado, não código). Módulo de
-- roster ausente = anime ainda sem elenco (o pcall ignora), então quando o
-- usuário fornecer a arte basta rodar o import -- nada aqui muda.
local out = {}

local function appendModule(moduleName, predicate)
    local ok, roster = pcall(require, moduleName)
    if not ok or type(roster) ~= "table" then return end
    for _, character in ipairs(roster) do
        if not predicate or predicate(character) then
            out[#out + 1] = character
        end
    end
end

-- Os 99 registros com IDs ate 105 sao o lote One Piece preservado da
-- engenharia reversa (a numeracao original possui lacunas). Os lotes
-- posteriores gerados por IA foram retirados do roster ativo.
appendModule("app.logic.roster_one_piece_extracted")

-- Lotes extras do mesmo anime. Mantidos separados para nao sobrescrever o
-- roster_naruto.lua curado manualmente.
local extraRosterModules = {
    "app.logic.roster_naruto_artfb",
    "app.logic.roster_curated_skins",
}
for _, moduleName in ipairs(extraRosterModules) do
    appendModule(moduleName)
end

-- Identidades vivem fora dos arquivos gerados para sobreviver a reimportacoes.
local identityOverrides = require("app.logic.character_identity_overrides")
local baseAliases = {
    ["Luffy"] = "Monkey D. Luffy",
    ["Zoro"] = "Roronoa Zoro",
    ["Ace"] = "Portgas D. Ace",
    ["Robin"] = "Nico Robin",
    ["Law"] = "Trafalgar Law",
    ["Naruto"] = "Naruto Uzumaki",
    ["Naruto Casual"] = "Naruto Uzumaki",
    ["Sasuke"] = "Sasuke Uchiha",
    ["Sasuke Shippuden"] = "Sasuke Uchiha",
    ["Sakura"] = "Sakura Haruno",
    ["Kakashi"] = "Kakashi Hatake",
    ["Itachi"] = "Itachi Uchiha",
    ["Hinata"] = "Hinata Hyuga",
    ["Madara"] = "Madara Uchiha",
    ["Kisame"] = "Kisame Hoshigaki",
}
for _, character in ipairs(out) do
    local override = identityOverrides[character.id]
    if override then
        for key, value in pairs(override) do
            character[key] = value
        end
    elseif not character.baseCharacter then
        local parsedBase, parsedTheme = character.name:match("^(.-)%s*%((.+)%)$")
        parsedBase = parsedBase or character.name
        character.baseCharacter = baseAliases[parsedBase] or parsedBase
        if not character.skinTheme and parsedTheme then
            character.skinTheme = parsedTheme
        end
    end
end
return out
