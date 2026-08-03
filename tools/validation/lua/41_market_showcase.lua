test("market_showcase_rotation", function()
    local CharacterData = require("app.logic.CharacterData")
    local Showcase = require("app.market_showcase_data")
    local required = {
        ["Nami"] = false,
        ["Sakura Haruno"] = false,
        ["Nico Robin"] = false,
        ["Hinata Hyuga"] = false,
        ["Temari"] = false,
        ["Boa Hancock"] = false,
    }
    local first
    local previousBackground
    local seenCharacters = {}

    assert(#Showcase.ENTRIES >= 6, "vitrine precisa cobrir o elenco feminino")
    for index = 1, #Showcase.ENTRIES do
        local entry, cursor = Showcase.nextEntry()
        local character = CharacterData.getById(entry.characterId)
        assert(cursor == index, "ordem do rodizio deve ser deterministica")
        assert(character, "personagem inativo na vitrine: " .. tostring(entry.characterId))
        assert(entry.sequence == "hud_main" or entry.sequence == "fullbody")
        assert(entry.background ~= previousBackground, "fundo repetido em entradas consecutivas")
        assert(not seenCharacters[entry.characterId], "personagem duplicada na vitrine")
        seenCharacters[entry.characterId] = true
        previousBackground = entry.background
        first = first or entry
        if required[character.baseCharacter] ~= nil then
            required[character.baseCharacter] = true
        end
    end

    local wrapped, cursor = Showcase.nextEntry()
    assert(cursor == 1 and wrapped == first, "rodizio deve recomecar no primeiro item")
    for name, found in pairs(required) do
        assert(found, "familia ausente da vitrine: " .. name)
    end
end)
