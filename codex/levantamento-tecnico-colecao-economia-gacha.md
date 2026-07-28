# Levantamento Tecnico: Colecao, Tokens, Fragmentos, Fusao E Matematica Do Gacha

## Projeto

**Projeto:** gacha-cliente-prototipo  
**Caminho analisado:** `A:\Projetos\gacha-cliente-prototipo`  
**Escopo:** sistemas de colecao, gacha, moedas, fragmentos, fusao, progressao e dados matematicos ja existentes no cliente.

## 1. Resumo Executivo

O projeto ja possui uma base funcional de gacha e colecao, mas ainda em nivel de prototipo. Existem:

- Banners de recrutamento.
- Pull x1 e pull x10.
- Moeda premium (`diamond`).
- Moeda comum (`coin`).
- Energia (`energy`).
- Raridades.
- Estrelas.
- Pity.
- Roster recrutavel.
- Tela de detalhe de personagem.
- Upgrade de equipamento.
- Curvas numericas de combate, stats e economia.

Ainda nao existem como sistema completo:

- Fragmentos/shards de personagem.
- Fusao de personagem.
- Duplicatas convertidas em recurso.
- Token solido de progressao de personagem.
- Colecao persistente por conta.
- Propriedade real de personagem obtido.
- Inventario de fragmentos.
- Sistema de star-up funcional.

Ha uma base visual e matematica para esses sistemas, mas a camada de colecao ainda precisa ser formalizada.

## 2. Motivador De Colecao

### O que ja existe

O motivador atual de colecao e baseado em:

1. **Raridade**
   - `Branco`
   - `Verde`
   - `Azul`
   - `Roxo`

2. **Estrelas**
   - Cada personagem possui `stars`.
   - As estrelas aparecem visualmente em `MainScene`, `RecruitScene`, `RosterScene` e `CharacterDetailScene`.

3. **Personagem em destaque**
   - `RecruitScene` possui banners `Normal Recruit` e `Epic Recruit`.
   - Cada banner tem um personagem destacado.

4. **Formacao**
   - `RosterScene` permite selecionar personagens para a equipe.
   - `FormationScene` le `shared.formation.selectedIds`.

5. **Progressao visual**
   - `CharacterDetailScene` exibe stats, nivel, raridade, estrelas e botoes de progressao.

### Diagnostico

O motivador de colecao esta parcialmente implementado. O jogador ve personagens, raridades e estrelas, mas o sistema ainda nao registra "tenho ou nao tenho esse personagem" de forma robusta. Atualmente o gacha mostra resultados, mas nao adiciona o personagem obtido a uma colecao persistente.

### Lacuna principal

Falta uma estrutura como:

```lua
collection = {
    ownedCharacters = {
        [5] = { owned = true, copies = 1, shards = 0, stars = 5, level = 1 },
        [6] = { owned = true, copies = 1, shards = 0, stars = 4, level = 1 },
    }
}
```

Sem isso, o gacha gera resultado visual, mas nao fecha o loop de colecao.

## 3. Token / Moeda

### Tokens existentes

O projeto possui tres recursos principais em `shared_state.lua`:

| Token | Uso atual | Solidez |
|---|---|---|
| `coin` | Loja, upgrade de equipamento, recompensas | Medio |
| `diamond` | Pulls de gacha | Medio |
| `energy` | Entrada em atividade/batalha pelo hub | Baixo/medio |

### `diamond`

E a moeda premium do gacha.

Uso:

- Pull normal x1: 100 diamonds.
- Pull normal x10: 900 diamonds.
- Pull epic x1: 150 diamonds.
- Pull epic x10: 1350 diamonds.

O desconto de x10 e configurado como:

```lua
discountRateForTenPull = 0.9
```

Diagnostico: o `diamond` e o token mais solido do prototipo, porque ja esta conectado ao gacha e a custos reais de pull.

### `coin`

Usado em:

- Loja.
- Compra de itens.
- Upgrade de equipamento.
- Recompensas de mail, friends, events e guild.

Diagnostico: o `coin` ja tem varias fontes e sinks, mas ainda precisa de balanceamento porque os valores iniciais sao muito altos para um prototipo.

### `energy`

Usado como custo para entrar em atividade no hub.

Diagnostico: existe como recurso de controle de sessao, mas ainda nao tem economia completa de regeneracao, monetizacao ou limite diario.

## 4. Fragmentos / Shards

### Estado atual

Nao existe sistema implementado de fragmentos de personagem.

Busca tecnica encontrou referencias a:

- `fragment`
- `shard`
- `frag`
- `fusão`
- `fusion`
- `merge`

Resultado: nao ha modulo ou estrutura funcional para fragmentos de personagem.

### O que existe parecido

Em `Equipment.lua` existe:

```lua
QUALITY_RESTORE_PIECES_REQUIRED = 4
QUALITY_RESTORE_MIN_LEVEL = 100
```

Isso indica uma regra de "pecas" para restauracao de qualidade de equipamento:

- Requer 4 pecas.
- Requer nivel 100.

Mas isso nao esta implementado como inventario de fragmentos. E uma regra tecnica documentada no modulo de equipamento.

### Diagnostico

Fragmentos de personagem ainda sao lacuna. O projeto tem espaco natural para adicionar:

- Fragmentos por personagem.
- Conversao de duplicata em fragmentos.
- Star-up consumindo fragmentos.
- Fusao de fragmentos para desbloquear personagem.

## 5. Fusao

### Estado atual

Nao existe fusao implementada.

O botao `Star-Up` em `CharacterDetailScene` apenas mostra:

```text
Star-Up - em construcao
```

### Recomendacao tecnica

Fusao deveria ser tratada como camada de dominio separada, por exemplo:

```text
app/logic/Collection.lua
```

Funcoes recomendadas:

```lua
addPullResult(characterId)
getOwned(characterId)
getShardCount(characterId)
canFuse(characterId)
fuseCharacter(characterId)
canStarUp(characterId)
starUp(characterId)
```

## 6. Gacha E Pity

Arquivo principal:

```text
cliente/src/app/logic/Economy.lua
```

Configuracao atual:

```lua
DEFAULT_PITY = {
    luckThreshold = 1200,
    luckGainPerRoll = 150,
    hardPityCount = 5,
    baseRareChance = 0.05,
}
```

### Leitura tecnica

O sistema combina:

- Chance base de raro.
- Hard pity a cada 5 pulls sem raro.
- Sorte acumulada de 150 por falha.
- Teto de sorte em 1200.

Porem, como o hard pity dispara em 5 pulls e a sorte acumulada so chegaria a 1200 depois de 8 falhas, o `luckThreshold` nao atua no fluxo atual. Na pratica, o hard pity domina o sistema.

### Chance normal

Banner normal:

```text
baseRareChance = 5%
hardPity = 5 pulls
```

Taxa efetiva calculada:

```text
Pulls esperados por raro: 4.524
Taxa efetiva de raro: 22.10%
```

Distribuicao do pull onde o raro aparece no ciclo:

| Pull | Probabilidade |
|---|---:|
| 1 | 5.00% |
| 2 | 4.75% |
| 3 | 4.51% |
| 4 | 4.29% |
| 5, por pity ou sorte | 81.45% |

### Chance epic

O banner epic dobra a chance base:

```text
baseRareChance = 10%
hardPity = 5 pulls
```

Taxa efetiva calculada:

```text
Pulls esperados por raro: 4.095
Taxa efetiva de raro: 24.42%
```

Distribuicao:

| Pull | Probabilidade |
|---|---:|
| 1 | 10.00% |
| 2 | 9.00% |
| 3 | 8.10% |
| 4 | 7.29% |
| 5, por pity ou sorte | 65.61% |

### Diagnostico do pity

O pity atual e muito generoso para um gacha tradicional. Ele garante raro a cada 5 pulls, entao a experiencia fica mais proxima de um prototipo acelerado do que de uma economia final.

Se a intencao for produto com retencao longa, o hard pity deve ser revisto ou separado por raridade:

- Raro: pity curto.
- Epico: pity medio.
- Lendario: pity longo.

## 7. Banners

Em `RecruitScene.lua` existem dois banners:

| Banner | Custo x1 | Custo x10 | Destaque | Chance base |
|---|---:|---:|---|---:|
| Normal Recruit | 100 diamonds | 900 diamonds | Unit_07 | 5% |
| Epic Recruit | 150 diamonds | 1350 diamonds | Unit_05 | 10% |

O x10 tem desconto de 10%.

### Observacao importante

O personagem em destaque e exibido, mas nao ha garantia de rate-up real para esse personagem especifico. O banner afeta custo e chance de raro, mas nao pondera a probabilidade individual do personagem em destaque.

## 8. Raridade E Pool

Em `CharacterData.lua`, os codigos de raridade sao:

| Codigo | Raridade |
|---:|---|
| 0 | Branco |
| 1 | Verde |
| 2 | Azul |
| 3 | Roxo |

No gacha:

- Resultado raro escolhe personagens `rarityCode >= 2`.
- Resultado comum escolhe personagens `rarityCode < 2`.
- Apenas personagens com `recruitable = true` entram no pool.

No roster atual, personagens recrutaveis:

| ID | Nome | Raridade | Estrelas |
|---:|---|---|---:|
| 5 | Unit_05 | Roxo | 5 |
| 6 | Unit_06 | Azul | 4 |
| 7 | Unit_07 | Verde | 1 |

Diagnostico: o pool e muito pequeno. Isso e bom para prototipo, mas insuficiente para motivador de colecao.

## 9. Estatisticas De Personagem

O schema tecnico de personagem inclui:

- HP base.
- Ataque base.
- Defesa fisica.
- Defesa magica.
- Critico.
- Resistencia a critico.
- Esquiva.
- Precisao.
- Bloqueio.
- Crescimento de HP por nivel.
- Crescimento de ataque por nivel.
- Crescimento de defesa fisica por nivel.
- Crescimento de defesa magica por nivel.
- Skill normal.
- Ultimate.
- Tipo de dano.

Formula de stat por nivel:

```text
stat_final = stat_base + crescimento * (nivel - 1)
```

Exemplos calculados no nivel 42:

| Personagem | HP | ATK | DEF Fisica | DEF Magica |
|---|---:|---:|---:|---:|
| Unit_05 | 13.695 | 3.352 | 927.5 | 685 |
| Unit_06 | 12.208 | 2.920 | 847 | 604.5 |

## 10. Equipamento E Progressao

Arquivo:

```text
cliente/src/app/logic/Equipment.lua
```

Dados existentes:

```lua
TIER_MAX = 18
TIER_MAX_COEFFICIENT = 751.5
AWAKEN_MAX = 5
AWAKEN_BONUS_PER_LEVEL = 0.15
QUALITY_RESTORE_PIECES_REQUIRED = 4
QUALITY_RESTORE_MIN_LEVEL = 100
```

### Curva de tier

Formula:

```text
coeficiente = 751.5 * (tier / 18) ^ 1.6
```

Exemplos:

| Tier | Coeficiente | Custo de upgrade |
|---:|---:|---:|
| 0 | 0.00 | 100 |
| 1 | 7.37 | 348 |
| 5 | 96.79 | 2.515 |
| 9 | 247.90 | 6.309 |
| 14 | 502.69 | 13.090 |
| 18 | 751.50 | 20.033 |

### Despertar

Formula:

```text
multiplicador = 1 + awakenLevel * 0.15
```

Com limite:

```text
awakenLevel = 0..5
```

No nivel maximo de despertar:

```text
1 + 5 * 0.15 = 1.75x
```

Diagnostico: equipamento ja tem uma estrutura de progressao mais solida do que personagem. Personagem ainda tem `Star-Up` visual, mas equipamento tem tier, awaken, custo e bonus aplicados.

## 11. Combate E Formulas Matematicas

Arquivo:

```text
cliente/src/app/logic/DamageFormula.lua
```

O projeto possui 9 variantes/efeitos de combate:

1. Dano comum.
2. Dano especial/ultimate.
3. Dreno de pontos de habilidade.
4. Escudo/invulnerabilidade temporaria.
5. Buff/debuff percentual de dano.
6. Dano em respingo.
7. Mini-skill.
8. Reflexao de dano.
9. Queimadura por percentual de vida maxima com teto.

### Coeficientes default

```lua
coefA = 0.5
coefB = 1.5
coefC = 0.01
coefD = 0.5
coefE = 0.01
randomMin = 95
randomMax = 105
floorMin = 0.1
```

### Critico

Tabela em `Economy.lua`:

| Tier | Chance acumulada | Multiplicador |
|---:|---:|---:|
| 1 | 70% | x1.0 |
| 2 | 85% | x1.2 |
| 3 | 95% | x1.5 |
| 4 | 100% | x2.0 |

Observacao: com `critRateStat = 0`, a distribuicao efetiva por faixa e:

- 70% em x1.0.
- 15% em x1.2.
- 10% em x1.5.
- 5% em x2.0.

## 12. Conclusao Tecnica

### O que esta pronto

- Economia basica com moeda comum, premium e energia.
- Gacha com custo, banners, x1/x10, desconto e pity.
- Raridade e estrelas.
- Pool recrutavel.
- Stats de personagens com crescimento por nivel.
- Formulas de combate.
- Equipamento com tier, awaken, custo e bonus.
- Estrutura visual para detalhe de personagem e star-up.

### O que ainda nao esta pronto

- Token solido de colecao de personagem.
- Fragmentos/shards.
- Fusao.
- Star-up funcional.
- Duplicatas.
- Registro persistente de personagem obtido.
- Rate-up individual do personagem em destaque.
- Balanceamento final de moeda e pity.

### Recomendacao central

O proximo passo tecnico deveria ser criar um modulo de colecao:

```text
cliente/src/app/logic/Collection.lua
```

Esse modulo deve fechar o ciclo:

```text
Pull no gacha
  -> resultado de personagem
  -> se nao possui: desbloqueia
  -> se ja possui: converte em fragmentos
  -> fragmentos permitem star-up/fusao
  -> colecao melhora formacao, poder e progresso
```

Sem esse modulo, o gacha existe como experiencia visual, mas nao como sistema de colecao completo.

