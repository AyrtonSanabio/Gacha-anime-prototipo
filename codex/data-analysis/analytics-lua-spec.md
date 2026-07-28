# Especificacao Pratica: Analytics.lua Local

## Objetivo

Criar um modulo simples para instrumentar o prototipo sem depender de backend.

O modulo deve:

- Receber eventos estruturados.
- Adicionar metadados comuns.
- Guardar eventos em memoria durante a sessao.
- Permitir dump no console para auditoria.
- No futuro, exportar para arquivo ou enviar para backend.

## Arquivo Sugerido

```text
cliente/src/app/analytics.lua
```

## API Proposta

```lua
local Analytics = {}

function Analytics.init(context)
end

function Analytics.emit(eventName, properties)
end

function Analytics.getEvents()
end

function Analytics.count(eventName)
end

function Analytics.dump()
end

return Analytics
```

## Implementacao Inicial Sugerida

```lua
local Analytics = {
    events = {},
    context = {
        playerId = "local_player",
        appVersion = "prototype",
    }
}

local function now()
    return os.time()
end

function Analytics.init(context)
    Analytics.context = context or Analytics.context
end

function Analytics.emit(eventName, properties)
    properties = properties or {}

    local event = {
        eventName = eventName,
        time = now(),
        playerId = properties.playerId or Analytics.context.playerId,
        sessionId = properties.sessionId or Analytics.context.sessionId,
        appVersion = Analytics.context.appVersion,
        properties = properties,
    }

    table.insert(Analytics.events, event)
    print("[analytics] " .. eventName)
    return event
end

function Analytics.getEvents()
    return Analytics.events
end

function Analytics.count(eventName)
    local n = 0
    for _, e in ipairs(Analytics.events) do
        if e.eventName == eventName then
            n = n + 1
        end
    end
    return n
end

function Analytics.dump()
    print("=== Analytics events ===")
    for i, e in ipairs(Analytics.events) do
        print(i .. ". " .. e.eventName .. " @ " .. tostring(e.time))
    end
end

return Analytics
```

## Pontos De Integracao

### `main.lua` ou `MyApp.lua`

```lua
local Analytics = require("app.analytics")
Analytics.init({
    playerId = "local_player",
    sessionId = tostring(os.time()),
    appVersion = "prototype",
})
Analytics.emit("session_start")
```

### `RecruitScene.lua`

Antes do pull:

```lua
Analytics.emit("gacha_pull_started", {
    banner_id = BANNERS[activeBannerIdx].key,
    pull_count = 1,
    currency = pull1Cost.currency,
    cost = pull1Cost.finalPrice,
})
```

Depois do pull:

```lua
Analytics.emit("gacha_pull_completed", {
    banner_id = BANNERS[activeBannerIdx].key,
    pull_count = 1,
    cost = pull1Cost.finalPrice,
    rare_count = isRare and 1 or 0,
    highest_rarity = character.rarityName,
    pity_after = shared.gachaPity.rollsSinceRare,
})
```

### `ShopScene.lua`

```lua
Analytics.emit("currency_spent", {
    currency = it.currency,
    amount = it.price,
    sink = "shop_item",
    item_id = it.key,
    balance_after = shared.playerCurrency[it.currency],
})
```

### `BattleScene.lua`

```lua
Analytics.emit("battle_completed", {
    content_id = "prototype_battle",
    result = playerWon and "win" or "loss",
    team_power = teamPower,
})
```

## Cuidados

- Nao registrar dados pessoais.
- Nao registrar senha, email, token real ou informacao sensivel.
- No prototipo, usar `playerId = local_player`.
- Quando houver backend, enviar em lote e com retry.

## Valor Para O Projeto

Com esse modulo, voce consegue medir:

- Quantas pulls uma sessao teve.
- Quantos raros sairam.
- Se o pity esta disparando como esperado.
- Quanto diamond foi gasto.
- Quais telas geram mais acao.
- Se energia e moeda estao sobrando.

