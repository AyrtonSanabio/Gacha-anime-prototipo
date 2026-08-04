return {
    version = 1,
    maxLevel = 100,
    rarityPct = { Branco = 0.01, Verde = 0.02, Azul = 0.035, Roxo = 0.05 },
    levelGrowth = 0.06,
    upgrade = { baseCoin = 500, exponent = 1.42 },
    slots = {
        { key = "anel", label = "Anel" },
        { key = "capacete", label = "Capacete" },
        { key = "bota", label = "Bota" },
        { key = "peitoral", label = "Peitoral" },
        { key = "luva", label = "Luva" },
        { key = "colar", label = "Colar" },
    },
    legacySlotToGear = {
        Weapon = "luva",
        Armor = "peitoral",
        Helmet = "capacete",
        Boots = "bota",
        Accessory = "colar",
        Ring = "anel",
    },
}
