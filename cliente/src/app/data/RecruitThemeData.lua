-- Catalogo de banners tematicos. A ordem define o rodizio semanal.
local M = {}

M.rotationDays = 7
M.epoch = { year = 2026, month = 1, day = 5, hour = 0, min = 0, sec = 0 }

M.banners = {
    {
        key = "valentine", label = "Dia dos Namorados",
        subtitle = "Aliancas, promessas e rivais inseparaveis",
        background = "download_banner_extra_001.png", accent = { 238, 80, 126 },
        featuredIds = { 20101, 20116, 20108, 20081 },
    },
    {
        key = "natal", label = "Festival de Natal",
        subtitle = "Presentes raros de todos os mares",
        background = "download_banner_extra_002.png", accent = { 62, 174, 98 },
        featuredIds = { 20128, 20065, 20010, 20017, 20104, 20098, 20005 },
    },
    {
        key = "verao", label = "Verao e Praia",
        subtitle = "Ferias, sol e confrontos a beira-mar",
        background = "download_banner_extra_003.png", accent = { 46, 176, 224 },
        featuredIds = { 20090, 20068, 20113, 20109, 20002, 20099 },
    },
    {
        key = "esportes", label = "Grande Torneio",
        subtitle = "Lutadores, atletas e especialistas",
        background = "download_banner_extra_004.png", accent = { 246, 152, 38 },
        featuredIds = { 20044, 20052, 20075, 20112, 20097, 20105, 20032 },
    },
    {
        key = "fantasia", label = "Realeza e Fantasia",
        subtitle = "Cavaleiros, magos e herdeiros do trono",
        background = "download_banner_extra_005.png", accent = { 164, 92, 218 },
        featuredIds = { 20107, 20119, 20031, 20077, 20126 },
    },
    {
        key = "mafia", label = "Submundo da Mafia",
        subtitle = "Negocios perigosos e contratos fatais",
        background = "download_banner_extra_006.png", accent = { 180, 56, 52 },
        featuredIds = { 20011, 20012, 20013, 20023 },
    },
    {
        key = "terror", label = "Noite de Terror",
        subtitle = "Bruxas, vampiros e cacadores",
        background = "download_banner_extra_007.png", accent = { 118, 72, 180 },
        featuredIds = { 20083, 20079, 20038, 20076, 20118 },
    },
    {
        key = "transformacoes", label = "Poder Desperto",
        subtitle = "Transformacoes que rompem todos os limites",
        background = "download_banner_extra_008.png", accent = { 255, 204, 40 },
        featuredIds = { 20029, 20030, 20020, 20123, 20100 },
    },
}

return M
