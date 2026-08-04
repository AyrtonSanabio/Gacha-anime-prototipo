-- Fonte unica do calendario de login. Alterar os ids aqui atualiza tanto a
-- recompensa concedida quanto as visoes semanal e mensal.
local M = {}

M.firstMonthWeeklyCharacterIds = {
    20095, -- Naruto (Forma Padrao)
    20109, -- Sakura (Praia)
    20043, -- Luffy (Base)
    20123, -- Vegeta (SSJ Blue)
}

M.recurringCharacterIds = { 20039, 20050, 20031, 20128, 20025, 20131 }
M.recurringShards = 10

M.dailyRewards = {
    { kind = "item", item = "food_01", amount = 3, label = "3x Comida" },
    { kind = "coin", amount = 10000, label = "10.000 moedas" },
    { kind = "item", item = "stamina_1", amount = 2, label = "2x Pocao de Stamina" },
    { kind = "diamond", amount = 20, label = "20 diamantes" },
    { kind = "item", item = "stone_blue1", amount = 3, label = "3x Pedra Azul" },
    { kind = "diamond", amount = 40, label = "40 diamantes" },
}

return M
