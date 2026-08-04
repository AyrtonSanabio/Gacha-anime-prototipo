-- Contrato do chip de status.
--
-- Existe por causa de um travamento real: o chip passou a mostrar a contagem de
-- acumulo lendo `effect.value` cru, mas `value` guarda NUMERO para acumulo
-- ({ value = 5 } da Brasa) e BOOLEANO para estado ligado/desligado (ssjForm,
-- susanoo, counterGuard). Comparar booleano com numero estoura em Lua, o que
-- matava addStatusBadges no meio; como refreshCard o chama, o brilho de alvo e o
-- registro de toque nunca rodavam e a batalha travava pedindo um clique
-- impossivel.
--
-- validate_game nao instancia nos do Cocos, entao nada disso era coberto. Este
-- teste roda batalhas de verdade e passa CADA efeito que o jogo gera pela mesma
-- decisao que a cena toma, sem precisar do engine.

test("status_chip_value_types", function()
    local CharacterData = require("app.logic.CharacterData")
    local CharacterKits = require("app.logic.CharacterKits")
    local Effects = require("app.logic.Effects")
    local Combat = require("app.logic.Combat")

    -- copia fiel do contagemDe() de views/BattleScene.lua
    local function contagemDe(effect)
        if type(effect.value) == "number" and effect.value > 1 then return effect.value end
        if type(effect.dur) == "number" and effect.dur > 0 and effect.dur < 90 then
            return effect.dur
        end
        return nil
    end

    local pool = {}
    for _, c in ipairs(CharacterData.sampleRoster) do
        if CharacterKits.has(c.id) then pool[#pool + 1] = c end
    end
    assert(#pool >= 12, "elenco com kit insuficiente para o contrato")

    math.randomseed(20260803)
    local vistos, tiposValor = 0, {}

    for _ = 1, 40 do
        local escolhidos = {}
        for i = 1, 12 do escolhidos[i] = pool[math.random(#pool)] end
        local P, E = {}, {}
        for i = 1, 6 do
            P[i] = Combat.makeUnit(escolhidos[i],
                CharacterData.getStatAtLevel(escolhidos[i], 50), "player", i)
            E[i] = Combat.makeUnit(escolhidos[i + 6],
                CharacterData.getStatAtLevel(escolhidos[i + 6], 50), "enemy", i)
        end
        local battle = Combat.newBattle(P, E)
        CharacterKits.prepareBattle(battle)

        for round = 1, 12 do
            battle.round = round
            for _, unit in ipairs(Combat.buildTurnOrder(battle)) do
                if Combat.isAlive(unit) then
                    Combat.unitTurn(battle, unit)
                    -- e aqui que a cena leria os efeitos para montar os chips
                    for _, lado in ipairs({ P, E }) do
                        for _, u in ipairs(lado) do
                            for _, effect in ipairs(Effects.activeList(u)) do
                                vistos = vistos + 1
                                tiposValor[type(effect.value)] =
                                    (tiposValor[type(effect.value)] or 0) + 1
                                local numero = contagemDe(effect)
                                -- as duas operacoes que a cena faz com o numero
                                assert(numero == nil or type(numero) == "number",
                                    "contagem do chip nao e numero para o efeito " ..
                                    tostring(effect.key))
                                if numero then
                                    assert(numero > 0, "contagem nao positiva em " ..
                                        tostring(effect.key))
                                    local _ = tostring(numero)
                                end
                                assert(type(effect.key) == "string",
                                    "efeito sem chave utilizavel pela cena")
                            end
                        end
                    end
                    if Combat.checkOver(battle) then break end
                end
            end
            if battle.over then break end
        end
    end

    assert(vistos > 500, "amostra pequena demais para o contrato: " .. vistos)
    -- o ponto do teste: os dois tipos precisam mesmo coexistir em producao. se um
    -- dia so aparecer numero, o contrato deixou de cobrir o caso que quebrou.
    assert((tiposValor["boolean"] or 0) > 0,
        "nenhum efeito booleano apareceu -- o contrato perdeu o caso que travava")
    assert((tiposValor["number"] or 0) > 0,
        "nenhum acumulo numerico apareceu -- o contrato perdeu metade do caso")
end)
