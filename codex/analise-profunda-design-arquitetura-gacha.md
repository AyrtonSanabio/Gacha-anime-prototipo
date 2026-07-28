# Analise Profunda De Design, Matematica E Arquitetura Gacha

## Projeto

**Projeto:** gacha-cliente-prototipo  
**Caminho analisado:** `A:\Projetos\gacha-cliente-prototipo`  
**Objetivo:** aprofundar a leitura tecnica do prototipo, apontando pilares ausentes, riscos matematicos, arquitetura recomendada e direcoes de design para transformar o cliente em um jogo gacha mais completo.

## 1. Diagnostico Geral

O prototipo ja tem a casca correta de um gacha:

- Hub.
- Recrutamento.
- Personagens.
- Raridade.
- Estrelas.
- Moedas.
- Energia.
- Loja.
- Inventario.
- Eventos.
- Guilda.
- Equipamento.
- Batalha.
- Musica e assets.

Mas ainda falta o "motor de longo prazo" que faz um gacha funcionar como jogo:

- Colecao persistente.
- Duplicatas.
- Fragmentos.
- Star-up funcional.
- Fusao.
- Conteudo progressivo.
- Metas diarias/semanais fortes.
- Balanceamento de fontes e sinks.
- Pity por banner.
- Rate-up real.
- Conta/jogador.
- Progressao horizontal e vertical.
- Dados externos configuraveis.
- Persistencia.
- Telemetria.

Hoje o jogo parece um prototipo visual jogavel. Para virar um gacha de verdade, precisa fechar os loops de motivacao, recompensa, progressao e retorno diario.

## 2. Matematica Atual Do Gacha

Configuracao atual em `Economy.lua`:

```lua
DEFAULT_PITY = {
    luckThreshold = 1200,
    luckGainPerRoll = 150,
    hardPityCount = 5,
    baseRareChance = 0.05,
}
```

Custos:

| Banner | Pull x1 | Pull x10 |
|---|---:|---:|
| Normal | 100 diamonds | 900 diamonds |
| Epic | 150 diamonds | 1350 diamonds |

O banner epic dobra a chance base, de 5% para 10%.

### Resultado matematico efetivo

| Banner | Chance base | Hard pity | Pulls medios por raro | Taxa efetiva | Custo medio por raro | Custo maximo por pity |
|---|---:|---:|---:|---:|---:|---:|
| Normal atual | 5% | 5 | 4,524 | 22,10% | 452 diamonds | 500 diamonds |
| Epic atual | 10% | 5 | 4,095 | 24,42% | 614 diamonds | 750 diamonds |

### Leitura

O hard pity de 5 pulls domina completamente a economia. A sorte acumulada (`luckThreshold = 1200`, `luckGainPerRoll = 150`) so bateria depois de 8 falhas, mas o hard pity garante raro na 5a tentativa. Portanto, na pratica, a sorte acumulada esta inoperante.

Esse comportamento e bom para demonstracao rapida, mas ruim para uma economia final. O jogador recebe raro com frequencia muito alta, o que reduz:

- Desejo de longo prazo.
- Valor percebido da raridade.
- Importancia de banners.
- Necessidade de planejamento.
- Retencao por meta.

## 3. Comparacao Com Curvas Mais Sustentaveis

Cenarios simulados:

| Cenario | Chance base | Hard pity | Custo x1 | Pulls medios | Taxa efetiva | Custo medio | Custo maximo |
|---|---:|---:|---:|---:|---:|---:|---:|
| Atual normal | 5% | 5 | 100 | 4,524 | 22,10% | 452 | 500 |
| Atual epic | 10% | 5 | 150 | 4,095 | 24,42% | 614 | 750 |
| Raro curto | 5% | 10 | 100 | 8,025 | 12,46% | 803 | 1.000 |
| Epico medio | 2% | 50 | 150 | 31,792 | 3,15% | 4.769 | 7.500 |
| Lendario longo | 0,6% | 90 | 300 | 69,700 | 1,43% | 20.910 | 27.000 |

### Recomendacao

Separar raridades por camada:

| Camada | Funcao | Chance sugerida | Pity sugerido |
|---|---|---:|---:|
| Raro | Recompensa frequente | 5% a 10% | 10 a 20 |
| Epico | Meta semanal/mensal | 1,5% a 3% | 40 a 60 |
| Lendario | Meta de longo prazo | 0,3% a 1% | 80 a 100 |
| Featured | Personagem do banner | 50/50 ou selector | 1 a 2 ciclos |

## 4. O Problema Do Rate-Up

Hoje o banner tem personagem em destaque visual, mas o sistema nao aumenta a chance desse personagem especificamente.

Fluxo atual:

```text
Pull
  -> decide raro ou comum
  -> escolhe aleatorio dentro do pool raro/comum
```

Falta:

```text
Pull
  -> decide raridade
  -> se raridade alta:
       -> decide se veio featured
       -> se nao veio featured, escolhe off-banner
       -> atualiza garantia 50/50
```

### Modelo recomendado

```lua
bannerState = {
    bannerId = "epic_001",
    pity = 0,
    featuredGuarantee = false,
}
```

Regra:

- Ao tirar personagem de raridade maxima:
  - 50% chance de ser featured.
  - Se perder o 50/50, proximo personagem maximo e garantido featured.
  - Ao ganhar featured, `featuredGuarantee = false`.

Isso cria uma meta clara e uma narrativa de expectativa.

## 5. Pilares Que Faltam Em Um Gacha Completo

### 5.1 Colecao real

O prototipo mostra personagens, mas ainda nao tem propriedade real.

Falta:

```lua
ownedCharacters = {
    [characterId] = {
        unlocked = true,
        level = 1,
        stars = 3,
        shards = 0,
        copies = 1,
        exp = 0,
    }
}
```

Sem isso, o gacha nao fecha o ciclo psicologico de "eu consegui algo que agora e meu".

### 5.2 Duplicatas

Todo gacha precisa decidir o que acontece quando o jogador tira um personagem repetido.

Modelos comuns:

1. Duplicata vira fragmentos do proprio personagem.
2. Duplicata vira moeda universal de loja.
3. Duplicata aumenta constelacao/estrela diretamente.
4. Duplicata vira pontos para comprar personagem no shop.

Modelo recomendado para este prototipo:

```text
Primeira copia -> desbloqueia personagem
Duplicata -> vira fragmentos especificos
Fragmentos -> star-up
Excesso de fragmentos -> moeda universal
```

### 5.3 Fragmentos

Fragmentos sao essenciais porque suavizam azar. Mesmo quando o jogador nao ganha o personagem desejado, ele sente progresso.

Modelo inicial recomendado:

| Raridade | Fragmentos por duplicata | Fragmentos para desbloquear | Uso |
|---|---:|---:|---|
| Verde | 5 | 20 | early game |
| Azul | 10 | 40 | progressao comum |
| Roxo | 20 | 80 | personagem premium |
| Lendario futuro | 40 | 120 | longo prazo |

### 5.4 Star-up

O botao `Star-Up` existe visualmente, mas nao faz upgrade real.

Curva simples proposta:

| Upgrade | Fragmentos necessarios | Total acumulado |
|---|---:|---:|
| 3 -> 4 estrelas | 20 | 20 |
| 4 -> 5 estrelas | 33 | 53 |
| 5 -> 6 estrelas | 54 | 107 |

Formula usada no exemplo:

```text
custo = round(20 * 1.65 ^ passos_desde_base)
```

Essa curva e suave no inicio e mais exigente no fim.

### 5.5 Fusao

Fusao deve ser diferente de star-up:

- **Fusao:** juntar fragmentos para desbloquear personagem.
- **Star-up:** melhorar personagem ja desbloqueado.

Fluxo recomendado:

```text
Tenho 80 fragmentos de Unit_05 e nao tenho Unit_05
  -> posso fundir/desbloquear Unit_05

Tenho Unit_05 e mais 80 fragmentos
  -> posso subir estrela ou talento
```

### 5.6 Progressao de conta

Falta uma entidade `playerProfile`.

Deveria conter:

```lua
playerProfile = {
    accountLevel = 1,
    accountExp = 0,
    vipLevel = 0,
    totalPower = 0,
    createdAt = os.time(),
    lastLoginAt = os.time(),
}
```

Isso permite desbloquear features por nivel:

| Nivel | Desbloqueio |
|---:|---|
| 1 | Batalha, roster |
| 3 | Recruit |
| 5 | Equipamento |
| 8 | Eventos |
| 10 | Guilda |
| 15 | Arena |
| 20 | Trial/roguelike |

### 5.7 Conteudo progressivo

O jogo precisa de uma razao para melhorar personagens.

Faltam:

- Campanha com fases.
- Dificuldade por capitulo.
- Recompensas por primeira conclusao.
- Farming de materiais.
- Boss diario.
- Tower/trial.
- Arena.
- Eventos limitados.

Sem conteudo progressivo, o gacha vira apenas uma tela de sorte.

### 5.8 Energia com regeneracao

Existe `energy`, mas falta sistema de regeneracao.

Modelos possiveis:

| Regen | Energia por dia com cap 120 |
|---|---:|
| 1 energia / 5 min | 408/dia |
| 1 energia / 6 min | 360/dia |
| 1 energia / 10 min | 264/dia |

Formula:

```text
energia_diaria = cap + floor(24h * 60 / minutos_por_energia)
```

Recomendacao:

- Cap inicial: 120.
- Regen: 1 a cada 6 minutos.
- Energia por fase comum: 6 a 10.
- Energia por boss/material: 12 a 20.

Isso gera sessoes curtas e retorno natural.

### 5.9 Daily/weekly loops

O prototipo ja tem eventos e tarefas, mas precisa de loops mais fortes.

Daily:

- Login.
- Gastar energia.
- Fazer 3 batalhas.
- Fazer 1 summon gratuito ou ticket.
- Coletar guilda.
- Enviar presente a amigos.

Weekly:

- Arena semanal.
- Boss semanal.
- Loja semanal.
- Banner rotativo.
- Missoes de evento.

Monthly:

- Battle pass.
- Ranking.
- Evento de personagem.
- Reset de tower.

## 6. Economia: Fontes E Sinks

### Fontes atuais

| Recurso | Fontes existentes |
|---|---|
| Coin | mail, friends, guild, events |
| Diamond | estado inicial, login/eventos |
| Energy | estado inicial |
| Itens | loja |

### Sinks atuais

| Recurso | Sinks existentes |
|---|---|
| Coin | loja, equipamento |
| Diamond | gacha, loja |
| Energy | atividades do hub |

### Problema

O prototipo tem moeda inicial muito alta:

```text
coin = 82.799.000
diamond = 1.819
energy = 6.555
```

Isso e util para teste, mas quebra percepcao de economia.

Com 1.819 diamonds:

- Normal x10 custa 900: jogador faz 2 x10 quase completos.
- Epic x10 custa 1350: jogador faz 1 x10 epic e sobra 469.

Como o pity e muito curto, esse saldo ja entrega varios raros.

### Recomendacao

Separar modo dev de modo economia real:

```lua
DEV_STARTING_CURRENCY = {
    coin = 82799000,
    diamond = 1819,
    energy = 6555,
}

LIVE_STARTING_CURRENCY = {
    coin = 10000,
    diamond = 300,
    energy = 120,
}
```

## 7. Arquitetura Recomendada

Hoje muitas cenas alteram `shared_state` diretamente. Isso funciona no prototipo, mas atrapalha evolucao.

### Camada atual

```text
Scene
  -> shared_state
  -> logic
  -> UI
```

### Camada recomendada

```text
Scene
  -> Service
  -> Domain Logic
  -> Repository/State
  -> Config Data
```

Exemplo:

```text
RecruitScene
  -> GachaService.pull(bannerId, count)
  -> Economy.rollGacha(...)
  -> CollectionService.applyPullResult(...)
  -> PlayerWallet.spend(...)
  -> EventService.trackRecruit(...)
```

## 8. Modulos Que Deveriam Existir

### `app/logic/Collection.lua`

Responsavel por propriedade, fragmentos, duplicatas e star-up.

Funcoes:

```lua
isOwned(characterId)
addCharacter(characterId)
addDuplicate(characterId)
addShards(characterId, amount)
canFuse(characterId)
fuse(characterId)
canStarUp(characterId)
starUp(characterId)
```

### `app/logic/GachaBanner.lua`

Responsavel por banner, pool, rate-up, pity e featured guarantee.

Funcoes:

```lua
getBanner(bannerId)
rollBanner(bannerState, bannerConfig)
selectCharacterFromPool(pool, rarity)
applyFeaturedGuarantee(result, bannerState)
```

### `app/logic/Wallet.lua`

Responsavel por moedas.

Funcoes:

```lua
canSpend(currency, amount)
spend(currency, amount)
grant(currency, amount, reason)
```

### `app/logic/Energy.lua`

Responsavel por stamina.

Funcoes:

```lua
getCurrentEnergy(now)
spendEnergy(amount)
refillEnergy(amount)
getTimeToNextEnergy(now)
```

### `app/logic/Progression.lua`

Responsavel por nivel de conta, desbloqueios e poder.

Funcoes:

```lua
grantAccountExp(amount)
getUnlockedFeatures(level)
calculateTotalPower()
```

### `app/services`

Servicos de caso de uso, conectando cenas ao dominio:

```text
GachaService.lua
BattleService.lua
InventoryService.lua
CharacterService.lua
QuestService.lua
EventService.lua
```

## 9. Dados Externos Necessarios

Hoje parte dos numeros esta em Lua. Para evoluir, os dados deveriam sair para tabelas:

```text
data/characters.json
data/banners.json
data/gacha_rates.json
data/items.json
data/equipment.json
data/stages.json
data/quests.json
data/rewards.json
data/shop.json
```

Isso permite balancear o jogo sem mexer no codigo.

### Exemplo de banner

```json
{
  "id": "epic_001",
  "name": "Epic Recruit",
  "currency": "diamond",
  "singleCost": 150,
  "tenPullDiscount": 0.9,
  "featuredCharacterId": 5,
  "rates": {
    "rare": 0.05,
    "epic": 0.02,
    "legendary": 0.006
  },
  "pity": {
    "epic": 50,
    "legendary": 90
  },
  "featuredGuarantee": true
}
```

## 10. Design De Loop Recomendado

### Loop de 30 segundos

```text
Entrar em fase
  -> lutar
  -> ganhar recurso
  -> ver progresso
```

### Loop de 5 minutos

```text
Gastar energia
  -> completar diaria
  -> coletar reward
  -> melhorar personagem/equipamento
```

### Loop diario

```text
Login
  -> missoes diarias
  -> gastar energia
  -> coletar guild/friends/mail
  -> fazer summon/ticket
```

### Loop semanal

```text
Evento
  -> farmar moeda do evento
  -> comprar fragmentos
  -> tentar banner
  -> subir personagem
```

### Loop mensal

```text
Novo banner
  -> novo evento
  -> nova meta de colecao
  -> reset de rankings/tower
```

## 11. Pilar Psicologico De Colecao

Um gacha forte normalmente sustenta quatro desejos:

1. **Quero esse personagem**
   - Arte, raridade, gameplay, historia, banner.

2. **Estou chegando perto**
   - Pity, fragmentos, missao de evento, loja de shards.

3. **Meu personagem ficou mais forte**
   - Nivel, estrelas, equipamento, skills, talentos.

4. **Agora tenho onde usar**
   - Batalha, boss, arena, tower, guild, evento.

O prototipo tem partes do 1 e do 3, mas ainda precisa muito do 2 e do 4.

## 12. Roadmap Tecnico Sugerido

### Fase 1: Fechar colecao

- Criar `Collection.lua`.
- Adicionar `shared.collection`.
- Ao puxar gacha, salvar resultado.
- Duplicata vira fragmento.
- Roster mostra owned/not-owned real.

### Fase 2: Star-up e fusao

- Implementar fragmentos.
- Implementar fusao.
- Implementar star-up.
- CharacterDetail mostra custo e progresso.

### Fase 3: Banner real

- Criar `GachaBanner.lua`.
- Separar pools por raridade.
- Adicionar featured rate-up.
- Adicionar garantia 50/50.
- Pity por banner.

### Fase 4: Economia viva

- Criar `Wallet.lua`.
- Criar `Energy.lua`.
- Regeneracao de energia por tempo.
- Separar moeda dev/live.
- Adicionar fontes e sinks revisados.

### Fase 5: Conteudo que justifica colecao

- Campanha.
- Farming de material.
- Boss diario.
- Tower/trial.
- Recompensas por primeira conclusao.

### Fase 6: Persistencia

- Save local JSON.
- Carregar estado ao abrir.
- Reset diario baseado em data.

## 13. Decisoes De Design Que Precisam Ser Tomadas

1. O jogo tera quantas raridades finais?
2. O personagem maximo sera `Roxo` ou havera `Lendario`?
3. Duplicata vira fragmento especifico ou moeda universal?
4. Star-up aumenta apenas stats ou desbloqueia passivas?
5. O pity carrega entre banners?
6. O featured tera 50/50?
7. O jogador ganha pulls gratis diarios?
8. Energia limita campanha, farming ou ambos?
9. Equipamento e por personagem ou compartilhado pela conta?
10. O jogo tera PvP/ranking ou apenas PvE?

## 14. Recomendacao Central

O prototipo deve parar de pensar o gacha como "tela de sorte" e passar a pensar como quatro sistemas acoplados:

```text
Gacha
  -> Collection
  -> Progression
  -> Content
```

Se o jogador puxa e nada fica salvo, o gacha e apenas uma animacao.  
Se o jogador puxa, desbloqueia, recebe fragmentos, evolui, monta time e vence conteudo novo, o jogo passa a ter loop.

O modulo mais importante a criar agora e:

```text
cliente/src/app/logic/Collection.lua
```

Ele e a ponte entre sorte, posse, progresso e motivacao.

