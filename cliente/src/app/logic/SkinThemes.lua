local M = {}

M.CATEGORY_DEFS = {
    { key = nil, label = "Todos" },
    { key = "Original", label = "Original" },
    { key = "Esporte", label = "Esporte" },
    { key = "Praia", label = "Praia" },
    { key = "Festivo", label = "Festivo" },
    { key = "Fantasia", label = "Fantasia" },
    { key = "Casual", label = "Casual" },
    { key = "Escolar", label = "Escolar" },
    { key = "Gastronomia", label = "Comida" },
    { key = "Mafia", label = "Mafia" },
    { key = "Onsen", label = "Onsen" },
}

local RULES = {
    { "Esporte", { "esporte", "muay", "boxe", "futebol", "volei", "capoeira", "jiu", "taekwondo", "parkour", "patins" } },
    { "Praia", { "praia", "verao", "surf", "biquini", "sunga", "molhado" } },
    { "Festivo", { "natal", "carnaval", "pascoa", "valentine", "ano novo", "chines" } },
    { "Fantasia", { "cavaleiro", "grimm", "dracula", "anjo", "maga", "bruxa", "devil", "halloween", "elfa", "yasuo", "gutts", "astronauta", "xadrez" } },
    { "Escolar", { "escola", "escolar", "estudante", "professora" } },
    { "Gastronomia", { "doceria", "doce", "cha" } },
    { "Mafia", { "mafia", "mafioso" } },
    { "Onsen", { "onsen" } },
    { "Casual", { "casual", "noivo", "vestido", "uniforme", "urbano" } },
}

function M.categoryFor(character)
    if character.skinCategory then return character.skinCategory end
    local text = string.lower((character.skinTheme or "") .. " " .. (character.name or ""))
    for _, rule in ipairs(RULES) do
        for _, keyword in ipairs(rule[2]) do
            if string.find(text, keyword, 1, true) then return rule[1] end
        end
    end
    return "Original"
end

return M
