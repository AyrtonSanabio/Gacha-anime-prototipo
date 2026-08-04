-- Luffy (Muay Thai), id 95, retirado do elenco a pedido do usuario.
-- Motivo: duplicata tematica do 20064 (Monkey D. Luffy (Muay Thaii)), sem kit
-- proprio -- caia no fallback generico de Skills.lua. Os dois apareciam com o
-- mesmo nome na interface ("Luffy"), o que fez o usuario abrir o vazio duas
-- vezes achando que era o kit real.
-- Para reativar, cole a linha de volta em logic/roster_one_piece_extracted.lua
-- e devolva a arte desta pasta para cliente/res/hud.

-- logic/roster_one_piece_extracted.lua
    { id = 95, anime = "One Piece", name = "Luffy (Muay Thai)", faction = "Chapéu de Palha", unitType = 1, rarityCode = 2, rarityName = "Azul", stars = 4, recruitable = true, hpBase = 10443, atkBase = 2518, defPhysicalBase = 625, defMagicalBase = 500, critRateBase = 0.14, critResistBase = 0.04, dodgeBase = 0.04, accuracyBase = 0.09, blockBase = 0.02, growthHp = 93.99, growthAtk = 22.66, growthDefPhysical = 5.62, growthDefMagical = 4.5, normalSkillId = 1, ultimateSkillId = 5, recruitCost = 0, startingLevel = 1, damageType = 1, charType = "atk", typeIcon = "type_atk.png", portrait = "char_095_p.png", fullbody = "char_095.png" },

-- logic/art_bounds.lua
    ["char_095.png"] = { ax = 0.498958, ay = 0.000000, w = 293, h = 559 },
    ["char_095_p.png"] = { ax = 0.443182, ay = 0.000000, w = 195, h = 220 },
