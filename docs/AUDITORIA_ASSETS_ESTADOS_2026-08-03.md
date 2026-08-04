# Auditoria: estados de combate sem arte dedicada

Levantamento feito varrendo `logic/CharacterKits.lua`, `characters/CharacterDamageRules.lua`,
`characters/CharacterStatusCatalog.lua` e `views/BattleScene.lua`.

Situação hoje: **21 acumuladores e 48 estados** aparecem no campo, e apenas **6 têm
arte** (`shield`, `shieldDown`, `susanoo`, `frankyRebuild`, `deathWard`, `undying`,
mais a chama do `hateMark`). Todo o resto é um retângulo colorido com três letras.

---

## 1. Contadores que precisam de ícone

São acumuladores simples: o jogador precisa ver **quantos** tem. Um ícone com o
número ao lado resolve. Ordenados por força isolada do dono, que é a ordem em
que o jogador vai encontrá-los.

| contador | chave | dono principal | força |
|---|---|---|---|
| Alvo do Ódio | `hate` | Sasuke Uchiha (Valentine) | 80,0% — **arte pronta** (amaterasu) |
| Empolgação | `hype` | Naruto Uzumaki (Carnaval) | 69,2% |
| Pressão Azul | `bluePressure` | Vegeta (SSJ Blue) | 68,9% |
| Visão | `visions` | Charlotte Katakuri (Doce) | 68,8% |
| Esquiva | `dodges` | Katakuri, Goku (Instinto Superior), Luffy (Parkour) | 68,8 / 66,2 / 46% |
| Clone | `clones` | Naruto Uzumaki (Forma Padrão) | 53,1% |
| Fúria Berserker | `berserk` | Roronoa Zoro (Gutts) | 53,0% |
| Temperatura | `temperature` | Satoru Gojo (Onsen) | 56,7% |
| Fúria | `fury` | Gohan (SSJ 2) | 57,4% |
| Chama Negra | `amaterasu` | Itachi Uchiha (Anbu) | 55,3% |
| Liberdade | `freedom` | Monkey D. Luffy (Egghead) | 54,4% |
| Vidas | `lives` | Monkey D. Luffy (Miau) | 40,1% |
| Sombra | `shadows` | Megumi Fushiguro (Caçador Vampiros) | 42,5% |
| Lua | `moons` | Temari (Elfa) | 44,3% |
| Presente | `gifts` | Monkey D. Luffy (Natal) | 37,6% |
| Brasa | `ember` | Sabo (Boxe) | 37,2% |
| Dívida | `debt` | Crocodile (Mafioso 2) | 35,3% |
| Saque | `loot` | Roronoa Zoro (Natal) | 35,4% |
| Modo Sábio | `sage` | Naruto Uzumaki (Praia) | 36,7% |

Quatro têm chave no código mas **nem rótulo de texto** e aparecem como `FX`:
`catalog`, `disarmed`, `hypeBonus`, `lives`.

E sete estados também caem em `FX`: `contractOpen`, `crit`, `debuff`,
`edoTensei`, `emberBurn`, `pairLink`, `parasiteShare`.

---

## 2. Multiplicadores que escalam — precisam de OUTRO tratamento

Estes não são contagem, são **valor**. Um ícone com "x3" não serve: o número
cresce sem teto e o que importa é a magnitude, não quantas vezes acumulou.
Precisam de um mostrador de intensidade (cor/tamanho que crescem) em vez de um
contador.

| personagem | o que escala | como cresce |
|---|---|---|
| Monkey D. Luffy (Muay Thaii) | `muayMult` | **dobra a cada golpe**, sem teto — chegou a 25 milhões de dano numa batalha medida |
| Hinata Hyuga (Patins Gelo) | `gentleFist` | **2 → 4 → 8 → 16 → 32 → 64** palmas, e reinicia |
| Roronoa Zoro (Gutts) | ATK por vida perdida | +15% do ATK base a cada 10% de vida, sem teto |
| Vegeta (SSJ Blue) | DEF/ATK permanentes | +12% DEF e +5% ATK a cada 12% de vida, sem limite |
| Sabo (Realeza) | ATK por rodada intacta | +20% acumulado, sem teto |
| Sasuke Uchiha (Cavaleiro) | `susanooShield` | o escudo **dobra** a cada carregado/ultimate |
| Roronoa Zoro (Cav. Sombrio) | `preyThreshold` | limiar de execução de 20% até 40% |
| Monkey D. Luffy (Angry) | dano por vida perdida | +15% a cada 10% de vida |
| Gohan (Original) | ATK por golpe sofrido | +24% permanente, sem teto |

---

## 3. Transformações — candidatas a arte de corpo inteiro

Mesmo tratamento do Goku SSJ: uma segunda arte trocada em cena enquanto o estado
estiver ativo. A fiação já existe (`arteDoEstado` / `trocarArte` no BattleScene),
basta acrescentar a entrada no mapa.

| personagem | força | estado | descrição visual |
|---|---|---|---|
| Goku (SSJ) | 76,7% | `ssjForm` / `exhausted` | **ARTE PRONTA** |
| Monkey D. Luffy (Muay Thaii) | 75,0% | escada alta | vapor/aura de round conforme a escada sobe |
| Vegeta (SSJ Blue) | 68,9% | 5 Pressões Azuis | aura azul no máximo |
| Charlotte Katakuri (Doce) | 68,8% | previsão ativa | olhos de Haki, postura de leitura |
| Satoru Gojo (Batalha) | 56,8% | Infinito | distorção ao redor do corpo |
| Roronoa Zoro (Gutts) | 53,0% | Fúria 5 "O Cão de Guerra" | armadura rachada, olhos vermelhos |
| Sasuke Uchiha (Cavaleiro) | 51,2% | `susanoo` de pé | costelas de chakra ao redor |
| Orochimaru (Mágico) | 46,9% | `edoTensei` | o reanimado no campo |
| Megumi Fushiguro | 42,5% | `mahoraga` | roda de adaptação girando |
| Trafalgar Law (Drácula) | 42,8% | `swapStats` | status trocados |
| Monkey D. Luffy (Base) | 39,1% | `gear2` | vapor rosa, pele avermelhada |
| Naruto Uzumaki (Praia) | 36,7% | Modo Sábio | marcas alaranjadas nos olhos |

---

## Ordem sugerida

1. **Contadores do topo** (Alvo do Ódio já pronto, Empolgação, Pressão Azul, Visão,
   Esquiva) — são os que o jogador mais vê, porque os donos são os mais fortes.
2. **Os quatro sem rótulo** (`catalog`, `disarmed`, `hypeBonus`, `lives`) — hoje
   aparecem como `FX`, que não comunica nada. É correção de bug de apresentação,
   não enfeite.
3. **Transformações** dos três mais fortes: Muay Thaii, Vegeta e Katakuri.
4. **Mostrador de intensidade** para os multiplicadores — precisa de decisão de
   design antes de arte, porque nenhum contador resolve.
