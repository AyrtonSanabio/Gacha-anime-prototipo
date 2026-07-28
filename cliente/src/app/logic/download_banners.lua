-- download_banners.lua (atualizado por Codex em 2026-07-11)
local M = {
    ["One Piece"] = "download_banner_one_piece_001.png",
    ["Naruto"] = "download_banner_naruto_001.png",
    ["Dragon Ball"] = "download_banner_dragon_ball_001.png",
    ["Jujutsu Kaisen"] = "download_banner_jujutsu_kaisen_001.png",
    ["Todos os Animes"] = "download_banner_geral_001.png",
}

M.BY_ANIME = {
    ["One Piece"] = {
        "download_banner_one_piece_001.png",
        "download_banner_one_piece_002.png",
        "download_banner_one_piece_003.png",
        "download_banner_one_piece_004.png",
        "download_banner_one_piece_005.png",
        "download_banner_one_piece_006.png",
        "download_banner_one_piece_007.png",
    },
    ["Naruto"] = {
        "download_banner_naruto_001.png",
    },
    ["Dragon Ball"] = {
        "download_banner_dragon_ball_001.png",
    },
    ["Jujutsu Kaisen"] = {
        "download_banner_jujutsu_kaisen_001.png",
    },
    ["Todos os Animes"] = {
        "download_banner_geral_001.png",
        "download_banner_geral_002.png",
    },
    -- Fora da rotação automática: contêm UI, checkerboard ou recortes que não
    -- funcionam como banner premium. Mantidos aqui só para revisão futura.
    revisar = {
        "download_banner_extra_001.png",
        "download_banner_extra_002.png",
        "download_banner_extra_003.png",
        "download_banner_extra_004.png",
        "download_banner_extra_005.png",
        "download_banner_extra_006.png",
        "download_banner_extra_007.png",
        "download_banner_extra_008.png",
        "download_banner_extra_009.png",
        "download_banner_extra_010.png",
        "download_banner_extra_011.png",
    },
}

M.ALL = {
    "download_banner_jujutsu_kaisen_001.png",
    "download_banner_dragon_ball_001.png",
    "download_banner_naruto_001.png",
    "download_banner_one_piece_001.png",
    "download_banner_one_piece_002.png",
    "download_banner_one_piece_003.png",
    "download_banner_one_piece_004.png",
    "download_banner_one_piece_005.png",
    "download_banner_one_piece_006.png",
    "download_banner_one_piece_007.png",
    "download_banner_geral_001.png",
    "download_banner_geral_002.png",
}

return M
