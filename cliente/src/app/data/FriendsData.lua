-- Configuração única de limites, recompensa e rivais demonstrativos.
return {
    dailySendLimit = 5,
    perFriendDailyLimit = 1,
    giftReward = { kind = "energy", amount = 10, label = "10 stamina" },
    fallbackProfiles = {
        { id = "demo:ryan", name = "Ryan", level = 62, online = true,
            formation = { 5, 6, 7, 9, 10, 13 } },
        { id = "demo:ana", name = "Ana", level = 47, online = true,
            formation = { 9, 13, 10, 5, 6, 7 } },
        { id = "demo:bruno", name = "Bruno", level = 88, online = false,
            formation = { 13, 10, 9, 7, 6, 5 } },
        { id = "demo:carla", name = "Carla", level = 33, online = false,
            formation = { 6, 5, 9, 10, 13, 7 } },
    },
}
