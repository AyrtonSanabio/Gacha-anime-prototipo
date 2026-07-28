-- Faixas de musica do hub selecionaveis na SettingsScene.
local TRACKS = {
    { file = "sounds/bgm_hub.mp3",   name = "Tema Hub A" },
    { file = "sounds/bgm_alt1.mp3",  name = "Tema Hub B" },
    { file = "sounds/bgm_alt2.mp3",  name = "Tema Hub C" },
    { file = "sounds/bgm_alt3.mp3",  name = "Tema Hub D" },
    { file = "sounds/bgm_alt4.mp3",  name = "Tema Hub E" },
    { file = "sounds/bgm_alt5.mp3",  name = "Tema Hub F" },
    { file = "sounds/bgm_alt6.mp3",  name = "Tema Hub G" },
    { file = "sounds/bgm_alt7.mp3",  name = "Tema Hub H" },
    { file = "sounds/bgm_alt8.mp3",  name = "Tema Hub I" },
    { file = "sounds/bgm_alt9.mp3",  name = "Tema Hub J" },
    { file = "sounds/bgm_alt10.mp3", name = "Tema Hub K" },

    { file = "sounds/bgm_op1.mp3",  name = "op1" },
    { file = "sounds/bgm_op2.mp3",  name = "op2" },
    { file = "sounds/bgm_op3.mp3",  name = "op3" },
    { file = "sounds/bgm_op4.mp3",  name = "op4" },
    { file = "sounds/bgm_op5.mp3",  name = "op5" },
    { file = "sounds/bgm_op6.mp3",  name = "op6" },
    { file = "sounds/bgm_op7.mp3",  name = "op7" },
    { file = "sounds/bgm_op8.mp3",  name = "op8" },
    { file = "sounds/bgm_op9.mp3",  name = "op9" },
    { file = "sounds/bgm_op10.mp3", name = "op10" },
}

local BACKGROUNDS = {
    -- Lista enxuta pedida em 2026-07-12: o fundo de Adventure fica primeiro
    -- para virar o padrao da HUD main quando nao houver escolha salva.
    { file = "bg_adventure_hub_ilhas.png", name = "Adventure / HUD Main" },
    { file = "bg_command_room.png",        name = "Sala de Comando" },
    { file = "bg_hall_of_fame.png",        name = "Hall da Fama" },
    { file = "bg_village.png",             name = "Vila" },
    { file = "bg_formation.png",           name = "Sala de Formacao" },
    { file = "bg_home_city_backup.png",    name = "Cidade Futurista" },
    { file = "bg_op_beach.png",            name = "Praia da Vila" },

    -- Backgrounds gerados via IA/Downloads.
    { file = "bg_gen_mystic_forest.png",     name = "Gerado - Floresta Mistica" },
    { file = "bg_gen_castle_hall_cards.png", name = "Gerado - Sala Real das Cartas" },
    { file = "bg_gen_sunny_valley.png",      name = "Gerado - Vale Iluminado" },
    { file = "bg_gen_desert_canyon.png",     name = "Gerado - Canion Dourado" },
    { file = "bg_gen_waterfall_cliffs.png",  name = "Gerado - Cachoeira" },
    { file = "bg_gen_sunset_village.png",    name = "Gerado - Vila ao Entardecer" },
    { file = "bg_gen_ice_arena.png",         name = "Gerado - Arena de Gelo" },
    { file = "bg_gen_festival_street.png",   name = "Gerado - Rua do Festival" },
    { file = "bg_gen_ship_deck_sunset.png",  name = "Gerado - Conves ao Por do Sol" },
    { file = "bg_manga_taverna_porto.png",   name = "Manga - Taverna do Porto" },
    { file = "bg_gen_portal_hall.png",       name = "Gerado - Sala do Portal" },
    { file = "bg_gen_cozy_cabin.png",        name = "Gerado - Cabine Aconchegante" },
    { file = "bg_gen_mountain_pass.png",     name = "Gerado - Passagem Rochosa" },
    { file = "bg_gen_download_013.png",      name = "Gerado - Download 13" },
    { file = "bg_gen_download_014.png",      name = "Gerado - Download 14" },
    { file = "bg_gen_download_015.png",      name = "Gerado - Download 15" },
}

local M = { TRACKS = TRACKS, BACKGROUNDS = BACKGROUNDS }
local BACKGROUND_VERSION = "ia_backgrounds_20260712"

-- Identidade musical por seção. As escolhas usam apenas as faixas genéricas
-- já incorporadas ao protótipo e foram separadas por andamento, dinâmica e
-- brilho espectral; as faixas "op" ficam fora deste mapa.
M.SECTION_TRACKS = {
    adventure = "sounds/bgm_alt1.mp3", -- mais quente e dinâmica
    recruit   = "sounds/bgm_alt9.mp3", -- lenta, tensa e contrastada
    market    = "sounds/bgm_alt8.mp3", -- rápida e brilhante
    events    = "sounds/bgm_alt4.mp3", -- clara e estável
    arena     = "sounds/bgm_alt7.mp3", -- andamento mais ativo
    social    = "sounds/bgm_alt3.mp3", -- moderada, menos agressiva
    login     = "sounds/bgm_alt10.mp3",
    battle    = "sounds/bgm_battle.mp3",
}

local function normalizeBackgroundChoice(shared)
    if not shared.settings then return 1 end
    if shared.settings.backgroundListVersion ~= BACKGROUND_VERSION then
        shared.settings.backgroundIndex = 1
        shared.settings.backgroundListVersion = BACKGROUND_VERSION
        if shared.save then shared.save() end
    end
    if shared.settings.backgroundIndex < 1 or shared.settings.backgroundIndex > #BACKGROUNDS then
        shared.settings.backgroundIndex = 1
        if shared.save then shared.save() end
    end
    return shared.settings.backgroundIndex
end

function M.currentBackground()
    local shared = require("app.shared_state")
    local idx = normalizeBackgroundChoice(shared)
    return (BACKGROUNDS[idx] or BACKGROUNDS[1]).file
end

function M.currentHubTrack()
    local shared = require("app.shared_state")
    local idx = (shared.settings and shared.settings.trackIndex) or 1
    return (TRACKS[idx] or TRACKS[1]).file
end

function M.sectionTrack(section)
    return M.SECTION_TRACKS[section] or M.currentHubTrack()
end

return M
