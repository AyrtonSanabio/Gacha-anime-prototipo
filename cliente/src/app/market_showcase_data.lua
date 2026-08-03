-- Conteudo da vitrine do Belly Market. A cena apenas apresenta estas entradas;
-- personagens, fundos e tipo de movimento ficam configurados aqui.
local M = {}

M.ENTRIES = {
    { characterId = 20088, background = "bg_belly_market_tesouro.png", sequence = "hud_main" },
    { characterId = 20109, background = "bg_op_beach.png", sequence = "hud_main" },
    { characterId = 20031, background = "bg_gen_castle_hall_cards.png", sequence = "hud_main" },
    { characterId = 20032, background = "bg_gen_ice_arena.png", sequence = "hud_main" },
    { characterId = 20090, background = "bg_gen_ship_deck_sunset.png", sequence = "hud_main" },
    { characterId = 20103, background = "bg_gen_cozy_cabin.png", sequence = "fullbody" },
    { characterId = 20079, background = "bg_gen_mystic_forest.png", sequence = "hud_main" },
    { characterId = 20119, background = "bg_gen_mountain_pass.png", sequence = "fullbody" },
    { characterId = 20080, background = "bg_event_banquet.png", sequence = "hud_main" },
    { characterId = 20104, background = "bg_gen_festival_street.png", sequence = "fullbody" },
    { characterId = 20078, background = "bg_gen_portal_hall.png", sequence = "hud_main" },
    { characterId = 20089, background = "bg_command_room.png", sequence = "hud_main" },
}

local cursor = 0

function M.nextEntry()
    assert(#M.ENTRIES > 0, "MarketShowcaseData precisa de pelo menos uma entrada")
    cursor = cursor % #M.ENTRIES + 1
    return M.ENTRIES[cursor], cursor
end

return M
