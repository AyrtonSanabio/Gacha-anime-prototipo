-- redeem_codes.lua -- CÓDIGOS DE RESGATE do Profile (é DADO, não código:
-- edite/adicione códigos aqui sem mexer em nenhuma tela; cada código só pode
-- ser resgatado 1x por conta -- controle em shared.profile.redeemed).
-- Recompensas no formato do Events.applyReward (coin/diamond/energy/item).
return {
    BEMVINDO = {
        label = "50.000 moedas + 50 diamantes",
        rewards = {
            { kind = "coin", amount = 50000 },
            { kind = "diamond", amount = 50 },
        },
    },
    PIRATA100 = {
        label = "100 diamantes",
        rewards = {
            { kind = "diamond", amount = 100 },
        },
    },
    ENERGIA = {
        label = "3x Poção de Stamina + 100 de energia",
        rewards = {
            { kind = "item", item = "stamina_1", amount = 3 },
            { kind = "energy", amount = 100 },
        },
    },
}
