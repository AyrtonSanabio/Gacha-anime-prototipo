--[[
BellyMarket.lua -- loja temporária "Belly Market" (espec §6, decisão do
usuário 2026-07-10): renova de MEIA EM MEIA HORA (relógio real). A cada
janela de 30 min, 3 ofertas de moedas: a 1ª GRÁTIS e as outras duas por
diamantes (20/50). Cada oferta pode ser pega 1x por janela.
]]

local M = {}
local StateService = require("app.services.StateService")

M.WINDOW_SECONDS = 30 * 60 -- meia em meia hora (decisão do usuário)

-- ofertas fixas (padrão G2: valores da referência, dobrando por tier) --
-- ícones = pilha de moedas / caixa de presente / baú (assets existentes)
M.OFFERS = {
    { coins = 54720,  price = 0,  icon = "op_coin.png" },
    { coins = 109440, price = 20, icon = "icon_gift_box.png" },
    { coins = 218880, price = 50, icon = "chest_bronze.png" },
}

-- janela atual (número inteiro que muda a cada 30 min)
function M.currentWindow(now)
    return math.floor((now or os.time()) / M.WINDOW_SECONDS)
end

-- segundos até a próxima renovação
function M.secondsToRenew(now)
    now = now or os.time()
    return M.WINDOW_SECONDS - (now % M.WINDOW_SECONDS)
end

local function ensure(shared)
    shared.bellyMarket = shared.bellyMarket or {}
    shared.bellyMarket.claimed = shared.bellyMarket.claimed or {}
end

-- a oferta i já foi pega NESTA janela?
function M.isClaimed(shared, i, now)
    ensure(shared)
    return shared.bellyMarket.claimed[i] == M.currentWindow(now)
end

-- o grátis está disponível? (pro badge do hub)
function M.freeAvailable(shared, now)
    return not M.isClaimed(shared, 1, now)
end

-- pega a oferta i. Devolve (ok, motivo|moedas).
function M.claim(shared, i, now)
    return StateService.tryTransaction(shared, function(shared)
        ensure(shared)
        local offer = M.OFFERS[i]
        if not offer then return false, "oferta inválida" end
        if M.isClaimed(shared, i, now) then return false, "já pegou nesta janela" end
        if offer.price > 0 then
            if shared.playerCurrency.diamond < offer.price then
                return false, "precisa de " .. offer.price .. " diamantes"
            end
            StateService.spendCurrency(shared, "diamond", offer.price)
        end
        shared.playerCurrency.coin = shared.playerCurrency.coin + offer.coins
        shared.bellyMarket.claimed[i] = M.currentWindow(now)
        return offer.coins
    end)
end

return M
