# Modelo Analitico E Instrumentacao De Dados

## Objetivo

Este documento define a base de dados recomendada para transformar o prototipo em um jogo observavel. A ideia e conseguir responder perguntas de produto, economia, balanceamento e retencao sem depender de achismo.

## Camadas De Dados

```mermaid
flowchart TD
    A["Cliente Cocos/Lua"] --> B["Analytics.emit(event)"]
    B --> C["Fila local de eventos"]
    C --> D["Arquivo JSON/CSV no prototipo"]
    D --> E["Tabelas analiticas"]
    E --> F["Dashboard"]

    B --> G["Debug overlay futuro"]
    C --> H["Upload backend futuro"]
```

## Entidades Principais

```mermaid
erDiagram
    PLAYER ||--o{ SESSION : starts
    PLAYER ||--o{ WALLET_TRANSACTION : owns
    PLAYER ||--o{ GACHA_PULL : performs
    PLAYER ||--o{ OWNED_CHARACTER : collects
    PLAYER ||--o{ BATTLE_RESULT : plays
    PLAYER ||--o{ ENERGY_TRANSACTION : spends
    GACHA_PULL ||--o{ GACHA_RESULT : contains
    GACHA_RESULT }o--|| CHARACTER : resolves_to
    OWNED_CHARACTER }o--|| CHARACTER : references
    CHARACTER ||--o{ CHARACTER_FRAGMENT : has
```

## Tabelas Recomendadas

### `fact_events`

Tabela bruta append-only. Tudo que acontece entra aqui primeiro.

| Campo | Tipo | Descricao |
|---|---|---|
| event_id | string | UUID do evento |
| event_name | string | Nome do evento |
| player_id | string | Identificador do jogador |
| session_id | string | Identificador da sessao |
| client_time | timestamp | Horario no cliente |
| app_version | string | Versao do app |
| properties_json | string | Payload original |

### `fact_wallet_transactions`

Derivada de `currency_granted` e `currency_spent`.

| Campo | Tipo | Descricao |
|---|---|---|
| player_id | string | Jogador |
| currency | string | coin, diamond, energy |
| amount | number | Positivo para ganho, negativo para gasto |
| source_or_sink | string | Origem ou destino |
| balance_after | number | Saldo apos transacao |

### `fact_gacha_pulls`

Uma linha por acao de pull.

| Campo | Tipo | Descricao |
|---|---|---|
| player_id | string | Jogador |
| banner_id | string | Banner |
| pull_count | number | 1 ou 10 |
| cost | number | Custo total |
| highest_rarity | string | Maior raridade obtida |
| rare_count | number | Quantidade de raros |
| pity_before | number | Pity antes |
| pity_after | number | Pity depois |

### `fact_gacha_results`

Uma linha por item/personagem obtido em pull.

| Campo | Tipo | Descricao |
|---|---|---|
| pull_id | string | Pull pai |
| result_index | number | Posicao dentro do x10 |
| character_id | number | Personagem |
| rarity | string | Raridade |
| is_featured | boolean | Se veio personagem destacado |
| is_duplicate | boolean | Se ja era possuido |
| fragments_granted | number | Fragmentos gerados |

### `dim_player_daily`

Snapshot diario por jogador.

| Campo | Tipo | Descricao |
|---|---|---|
| date | date | Dia |
| player_id | string | Jogador |
| sessions | number | Numero de sessoes |
| playtime_minutes | number | Tempo de jogo |
| diamonds_earned | number | Diamonds ganhos |
| diamonds_spent | number | Diamonds gastos |
| pulls | number | Pulls realizados |
| battles | number | Batalhas |
| energy_spent | number | Energia gasta |
| characters_owned | number | Tamanho da colecao |
| max_power | number | Maior poder atingido |

## Perguntas Que O Modelo Responde

| Pergunta | Fonte |
|---|---|
| Qual e a taxa real de raro por banner? | `fact_gacha_results` |
| O pity esta funcionando? | `fact_gacha_pulls` |
| Jogador F2P consegue juntar para banner? | `fact_wallet_transactions` |
| Quais fontes inflacionam diamonds? | `fact_wallet_transactions` |
| Quais sinks de coin funcionam? | `fact_wallet_transactions` |
| Onde o jogador abandona o loop? | funil em `fact_events` |
| Quanto tempo ate primeiro star-up? | `character_obtained` + `character_star_up` |
| Energia esta sobrando ou faltando? | `energy_regenerated` + `energy_spent` |
| Qual conteudo esta dificil demais? | `battle_completed` |

## Payload Lua Recomendado

```lua
Analytics.emit("gacha_pull_completed", {
    player_id = shared.playerId,
    session_id = shared.sessionId,
    banner_id = banner.id,
    pull_count = pullCount,
    cost = cost.finalPrice,
    rare_count = rareCount,
    highest_rarity = highestRarity,
    pity_before = pityBefore,
    pity_after = shared.gachaPity.rollsSinceRare,
})
```

## Primeiras Metas De Dashboard

1. Pulls por dia.
2. Diamonds ganhos vs gastos.
3. Taxa real por banner.
4. Pity medio por raro.
5. Duplicatas por 100 pulls.
6. Fragmentos gerados por dia.
7. Tempo ate primeiro personagem roxo.
8. Tempo ate primeiro star-up.
9. Energia gasta vs energia disponivel.
10. Retencao D1, D7 e D30.

## Recomendacao

Antes de criar backend, ja vale implementar um `Analytics.lua` local que grava eventos em memoria e opcionalmente exporta JSON no ambiente de desenvolvimento. Isso permite auditar economia e RNG enquanto o jogo ainda e prototipo.

