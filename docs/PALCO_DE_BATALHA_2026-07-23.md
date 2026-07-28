# Palco de batalha — personagens grandes, dois times se enfrentando (2026-07-23)

## Atualizacao: HUD central e palco aberto

Esta revisao substitui as placas presas aos pes e a regra antiga de manter
personagens mortos transparentes no campo:

- O palco usa tres colunas igualmente espacadas em duas fileiras por time, com
  corredor central livre. As fracoes atuais vivem em `BattleStage.REFERENCE`.
- A fileira frontal usa personagens com `0,420 H`; a traseira usa 90% dessa
  escala. O passo horizontal e constante em `0,120 W` nas duas fileiras.
- O jogador sempre olha para a direita e o inimigo para a esquerda. Artes-fonte
  voltadas para a esquerda sao normalizadas por `BattleFacing.lua` antes do
  espelhamento do time.
- HP e carga de ultimate ficam em doze retratos centralizados no rodape, seis por
  fileira. Nomes e numeros nao aparecem sob os lutadores.
- O retrato e uma segunda area de toque confiavel. Ultimate pronta usa borda
  vermelha; selecao usa dourado e alvo valido usa laranja.
- Ao morrer, a figura sai para o lado do proprio time, desaparece e deixa de
  receber cliques. Apenas o retrato escurecido com `X` permanece no HUD.
- Ataques comuns no palco usam velocidade `0,38`: aproximadamente 1 segundo
  para 11 quadros, com impacto ressincronizado em cerca de 0,37 segundo.

Capturas de prova:

- `tools/_test_output/battle_layout_after_v2/BattleScene.png`
- `tools/_test_output/battle_grid_3x2_large/BattleScene.png` (grade e escala
  atuais, capturadas durante um ataque)
- `tools/_test_output/battle_layout_death/BattleScene.png` (round 2, placar 6x4,
  dois inimigos removidos do campo)

As secoes historicas abaixo descrevem a primeira versao do palco e permanecem
como registro da evolucao; quando houver divergencia, esta atualizacao prevalece.

> Origem: foto de referência enviada pelo usuário (captura de gacha mobile mostrando
> UM time de 4 personagens de corpo inteiro, grandes, em formação diagonal com
> profundidade). O pedido foi reproduzir esse enquadramento **para os dois times**.

## 1. Análise proporcional da referência (obrigatório antes de codar)

Frações medidas sobre o conteúdo da imagem (736 px largura × 720 px altura).
`W` = largura do quadro, `H` = altura do quadro. `pé` = base do personagem.

| Elemento                | x centro | pé (y do topo) | altura  | fração x | fração pé | fração altura |
|-------------------------|---------:|---------------:|--------:|---------:|----------:|--------------:|
| Fundo (linha do chão)   |        — |            660 |       — |        — |     0,917 |             — |
| Personagem trás-esq.    |      240 |            400 |     235 |    0,326 |     0,556 |         0,326 |
| Personagem trás-dir.    |      510 |            400 |     235 |    0,693 |     0,556 |         0,326 |
| Personagem frente-esq.  |      322 |            620 |     270 |    0,438 |     0,861 |         0,375 |
| Personagem frente-dir.  |      585 |            640 |     285 |    0,795 |     0,889 |         0,396 |

Relações que importam (independentes do recorte):

- **Altura do personagem ≈ 0,33–0,40 H.** É a diferença central em relação ao
  layout antigo do jogo, onde o retrato tinha 54 px em 640 (0,084 H) — ou seja,
  a referência mostra o personagem **~4,5× maior**.
- **Passo de profundidade em y (pé):** 0,861 − 0,556 = **0,305 H** por nível.
- **Passo de profundidade em x:** a fila da frente é deslocada **+0,105 W** em
  relação à de trás (diagonal, não coluna reta).
- **Escala trás/frente:** 0,326 / 0,385 = **0,847** por nível de profundidade.
- **Espaçamento lateral dentro da mesma fila:** ≈ 0,36 W entre vizinhos.
- Personagens **se sobrepõem** (o da frente cobre parte do de trás). A sobreposição
  é o que cria a leitura de profundidade — não deve ser evitada.
- Cada personagem carrega um **marcador circular/espiral** sobre o corpo (alvo /
  seleção). Não há moldura retangular em nenhum personagem.

## 2. Adaptação para 1136 × 640, 6 × 6

A referência mostra 4 personagens de um time num quadro quase quadrado. O jogo é
landscape 1136×640 com **6 por time**, os dois times na mesma tela. A adaptação
mantém as *relações* da referência e reduz o passo de profundidade (3 níveis em
vez de 2 cabendo na mesma altura):

- Personagem da frente: **0,400 H** de altura (≈ 256 px) — topo da faixa medida.
- 3 níveis de profundidade, escada de escala **0,76 / 0,87 / 1,00**
  (razão 0,87 por nível, contra 0,847 medido).
- Pés em **0,180 H / 0,290 H / 0,400 H** a partir da base (passo de 0,11 H;
  menor que os 0,305 H da referência porque são 3 níveis, não 2, e porque é a
  **sobreposição** que cria a profundidade, não o espaçamento).
- Duas filas por time: `frente` (slots 1–3, contrato `Combat.row == "front"`) e
  `trás` (slots 4–6). Deslocamento diagonal de **0,033 W** por nível.
- Fila da frente a **0,340 W** da borda do próprio time; fila de trás a **0,162 W**.
- Time do jogador olha para a direita; time inimigo é **espelhado** (olha para a
  esquerda). O espelhamento é feito em torno do centro visível da arte
  (`art_bounds`), não do canvas.
- Largura máxima por personagem = **0,68 × altura**; poses abertas encolhem em vez
  de invadir o vizinho.
- Ordem de desenho: quanto **menor o pé, mais na frente** (z cresce com a
  proximidade da câmera).

Fonte única desses números: `cliente/src/app/logic/BattleStage.lua`
(módulo puro, sem dependência de engine — nada de constante solta na view).

## 3. Consequências no HUD

O centro da tela virou palco, então o HUD saiu de cima dos personagens:

- **Faixa superior (y > 0,72 H):** round, contagem viva, fila de turnos e o
  banner de nome da habilidade. Fica acima do topo do personagem mais alto.
- **Log de combate:** 3 linhas translúcidas no canto superior esquerdo, abaixo do
  botão voltar. O painel creme de 348×330 que ficava no MEIO da tela foi removido.
- **Faixa inferior (y < 0,095 H):** instrução da vez + botões pausar/velocidade.
- **Dano:** número flutuante **sobre a cabeça do alvo** (sobe e some), em vez de
  caixa central. Crítico em dourado e maior, cura em verde.
- **Placa de vida:** logo abaixo dos pés de cada personagem, largura proporcional
  à profundidade (nome + barra de HP + barra fina de SP/carga).

## 4. Realce sem retângulo (regra do usuário)

O layout antigo desenhava três `DrawNode:drawRect` por card (seleção, ultimate
pronta, alvo válido). Isso foi substituído — em nenhuma hipótese volta:

| Estado                  | Realce |
|-------------------------|--------|
| Pode agir (sua vez)     | elipse dourada pulsando no chão |
| Ultimate carregada      | elipse vermelha + anel externo + selo ULT sobre a cabeça |
| Alvo válido             | elipse laranja rápida + seta descendo sobre a cabeça |
| Morto                   | opacidade 72, tinta cinza, barras escondidas, nome apagado |

## 4.1. Personagens PARADOS (pedido do usuário, 2026-07-23)

Nada de movimento contínuo no palco: as figuras ficam estáticas até alguém agir.
As três fontes de movimento ocioso vivem em `BattleStage.MOTION`, todas
desligadas:

| Chave            | O que era | Estado |
|------------------|-----------|--------|
| `idleFrames`     | ciclo das 6 poses de `03_HUD_MAIN` | desligado |
| `breathe`        | respiro de escala + balanço vertical | desligado |
| `selectionHover` | levitação de quem pode ser escolhido | desligado |

Com `idleFrames` desligado, todo mundo entra pela arte de corpo inteiro estática
(`ui.plantFigure`) — o que de quebra evita carregar 6 texturas por personagem,
72 num combate 6×6.

**Reação de combate não passa por essas chaves.** Investida do atacante, recuo de
quem leva o golpe, tinta de impacto, número flutuante e queda de quem morre
continuam acontecendo: aquilo é a batalha, não idle.

Toda leitura (placa de vida, chips de status, seta de alvo, aviso de ULT) vive
numa **camada única acima de todos os lutadores**. Presa ao próprio personagem,
a informação sumia atrás do vizinho da frente — com figuras grandes e
sobrepostas isso acontece o tempo todo.

## 5. Cinemática: só na ultimate

`combat_animation.lua` tira a câmera do palco e apresenta o ataque em tela cheia.
Com o layout de cards antigo isso era ganho puro. Com os personagens grandes no
palco, mandar **todo** ataque para a cinemática escondia justamente a luta que o
usuário pediu para ver — e cada golpe custava 4,65 s.

Agora: **ataque comum e carregado resolvem no palco** e a **ultimate mantém a
cinemática dedicada**. Isso é configuração, não regra fixa:
`BattleConfig.cinematicActions`. Colocar `charged = true` ou `basic = true`
devolve a ação para a tela cheia.

### 5.1. O golpe no palco tem que ser o MESMO golpe

Tirar o ataque básico da cinemática sem mais nada deixava as unidades **sem
animação de golpe** — só um deslocamento genérico. A cinemática compunha duas
coisas, e o palco precisa das duas:

| Camada | Onde mora | Cobertura |
|--------|-----------|-----------|
| Folha de 6 quadros do golpe (`CHARACTER_ANIMATIONS`) | `CombatAnimation.playStageAttack` | só quem tem folha dedicada |
| Coreografia da classe (`animatePuppet`: box, sword, assassin, caster, tank…) | `CombatAnimation.playStageChoreography` | **todo mundo** (perfil genérico por classe) |

A folha entra como sprite **irmão** da figura ociosa (a ociosa some enquanto o
golpe roda): as duas têm enquadramentos diferentes, então trocar a textura da
mesma sprite faria o personagem pular de tamanho.

Ambas rodam em `STAGE_PLAYBACK_SPEED = 0.38` em vez do `PLAYBACK_SPEED = 0.20`
da câmera lenta. Uma folha de 11 quadros, por exemplo, dura aproximadamente
1 segundo, e o impacto/FX entra em `0,37 s`, sem a sensação de golpe instantâneo.

Verificado em execução: `20057/20052/20050` entram com `quadros=true`;
`Jozu/Gecko Moria/Mihawk` (roster genérico, sem folha) entram só com a
coreografia da classe — que antes era o que a cinemática dava a eles.

## 5.2. Escolher o personagem

Com as figuras grandes e se sobrepondo, acertar quem se quer escolher ficou
difícil. Três correções:

1. **Área de toque colada no tronco** (0,62 × largura, 0,76 × altura), não no
   retângulo inteiro da arte — o bounding box de uma pose aberta invadia o
   vizinho e roubava o toque dele.
2. **A placa de vida também é clicável.** As placas não se sobrepõem, têm todas
   o mesmo tamanho e ficam na camada de cima (z 50 > z de qualquer lutador):
   é um alvo que nunca é roubado. Quem não acerta o personagem acerta a placa.
3. **Cancelar a escolha.** Tocar num aliado durante a escolha de alvo volta para
   a escolha do atacante. O atacante só entra em `playerActed` quando o alvo é
   confirmado, então cancelar não consome a ação. Antes, um toque errado
   prendia o jogador até acertar um inimigo válido.

A placa **acende em âmbar com texto dourado** quando o personagem pode ser
tocado (laranja quando é alvo válido), e o atacante já escolhido mantém o brilho
enquanto o alvo não sai.

## 6. O que NÃO mudou

- `Combat.lua`, `Skills.lua`, `Effects.lua`: nenhuma alteração. A batalha
  resolve exatamente igual; só a apresentação mudou.
- `combat_animation.lua`: só ganhou `M.playFx` (expõe o tocador de folhas de
  efeito que já existia como local, para o combate no palco reusar). Nenhuma
  coreografia foi tocada.
- Fluxo de escolha (tocar no atacante → tocar no alvo) idêntico, só que agora o
  toque é no personagem grande em vez do card.

## 7. Correção de arrasto: `ui.plantHudIdle`

A idle dedicada media o bbox contra um canvas fixo de 768×640, mas os PNGs de
`03_HUD_MAIN` foram recortados depois (largura variável por personagem, altura
596). O resultado era a figura ~50 px deslocada na horizontal e ~18 px na
vertical em relação aos pés pedidos. Agora mede contra o `contentSize` real do
quadro. **Isso também corrige a HUD principal (`MainScene`)**, que usa o mesmo
helper.

## 8. Captura automatizada

`GACHA_TEST_AUTOPLAY=1` faz a escolha do jogador sozinha (mesma família de
`GACHA_TEST_SCENE` / `GACHA_TEST_SAVE_DIR` que `tools/capture_scenes.py` já usa).
Sem isso a batalha congela no primeiro turno esperando um toque e nenhuma captura
mostra o combate acontecendo. Não tem efeito no jogo normal.

```
GACHA_TEST_AUTOPLAY=1 python tools/capture_scenes.py BattleScene --settle 30
```
