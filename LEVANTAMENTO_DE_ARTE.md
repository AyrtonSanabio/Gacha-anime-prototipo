# LEVANTAMENTO COMPLETO DE ARTE E ÁUDIO — Gacha RPG
*(2026-07-10 · baseado em varredura real do código: 616 PNGs em uso, 50 áudios, 33 telas)*

## Como ler este documento

- **Estado** de cada item:
  - ✅ **TEM** — asset real existe e serve.
  - ⚠️ **PROVISÓRIO** — existe algo, mas é placeholder, retângulo desenhado
    por código (LayerColor), ícone gerado por script ou estilo destoante.
  - ❌ **FALTA** — não existe nada.
- **Prioridade**: **P0** = aparece o tempo todo / segura a cara do jogo inteiro;
  **P1** = melhora muito uma tela específica; **P2** = polish/futuro.
- **Formato geral**: PNG com transparência (alpha). Sem espaço em branco em
  volta (recortado). Nomes de arquivo sem espaço/acento.
- **Onde entregar**: qualquer pasta; personagens novos entram por
  `tools/import_cast.py --anime "Nome" --src <pasta>` (normaliza sozinho);
  o resto é só salvar em `cliente/res/hud/` com o nome certo (o jogo carrega
  por nome — tem tabela de nomes em cada seção).

---

# 1. PERSONAGENS

A maior e mais importante categoria. Cada personagem usa **2 artes
obrigatórias** (o importador corta o retrato sozinho se só tiver o corpo,
mas retrato dedicado fica melhor).

| # | O que | Spec | Estado | Prioridade |
|---|-------|------|--------|-----------|
| 1.1 | **Corpo inteiro** — One Piece | 480×560, personagem em pé preenchendo a altura, pés na base, fundo transparente | ✅ 86 importados (qualidade varia; alguns recortes com resto de fundo) | P1 revisar os 10-15 piores |
| 1.2 | **Corpo inteiro — Naruto** | idem | ❌ 0 | **P0** (banner já existe com cadeado) |
| 1.3 | **Corpo inteiro — Dragon Ball** | idem | ❌ 0 | **P0** |
| 1.4 | **Corpo inteiro — Jujutsu Kaisen** | idem | ❌ 0 | **P0** |
| 1.5 | **Retrato/foto de perfil** (1 por personagem) | 220×220, rosto/busto centralizado | ✅ 86 do OP (cortados do corpo — os novos animes ganham igual) | P1 |
| 1.6 | **Arte de reveal/splash** (pose épica pro "tirou tier S") | livre, alta, ~800×900+ | ⚠️ hoje reusa o corpo inteiro ampliado — funciona, mas splash dedicada dos **Roxos** ficaria nível AAA | P2 (só pros Roxos) |
| 1.7 | **Inimigos/bosses**: World Boss, Guardião da Facção, rival de batalha | 480×560 | ⚠️ reusam char_055/char_030 tingidos de vermelho | P1 (2-3 artes de monstro/boss dedicadas) |
| 1.8 | **Avatar padrão** (conta sem personagem) | 220×220 | ⚠️ `placeholder_avatar.png` (gato genérico) | P2 |

**Quantidade sugerida pros animes novos**: 20–30 por anime já sustenta gacha +
galeria (distribuição automática: ~35% Branco, 32% Verde, 22% Azul, resto Roxo).

---

# 2. CENÁRIOS / FUNDOS DE TELA

Spec: **1624×640** (todos os fundos atuais têm esse tamanho; o jogo estica).
Existem 46 fundos genéricos ✅ — dá pra sobreviver, mas as telas novas pedem
fundo TEMÁTICO próprio (hoje reusam genérico + escurecimento):

| Tela | Fundo ideal | Estado hoje | Prior. |
|------|-------------|-------------|--------|
| Hub principal | praia/vila pirata | ✅ `bg_op_beach.png` (o que você mandou) | — |
| **Recruit (taverna)** | interior de taverna escura c/ barris (igual à sua ref) | ⚠️ usa `shop_bg` genérico | **P0** |
| **Banner do recruit** | fundo dividido AZUL/VERMELHO épico (pintado, não retângulo) | ⚠️ retângulos de código sobre shop_bg | **P0** |
| **Mochila** | interior de navio/madeira (como a ref "Backpack") | ⚠️ bg_home + painel de código | P1 |
| **Galeria (Heróis)** | salão/teatro com cortinas (como a ref) | ⚠️ bg_hall_of_fame | P1 |
| **Profile** | quarto/cabine com fundo de madeira | ⚠️ fundo do hub escurecido | P1 |
| **Login semanal** | palco festivo com raios de luz | ⚠️ bg_daily | P1 |
| **Belly Market** | mercado/porto | ⚠️ fundo do hub escurecido | P2 |
| **Batalha** (3-4 variações: praia, floresta, vila, arena) | cenário de luta com "chão" definido | ⚠️ tem `battle_arena_bg` + mapas genéricos | P1 |
| Desmontar | oficina/porão | ⚠️ bg_npc_room | P2 |
| Guild / Facção / Modos / Torre / Mineração | um por modo | ⚠️ genéricos ok | P2 |
| **Tela de login/título** | arte-chave do jogo (key visual) | ⚠️ genérico | P1 |

---

# 3. UI — PAINÉIS, MOLDURAS E BOTÕES

**É a maior dívida visual do jogo hoje**: quase todo painel novo é retângulo
colorido desenhado por código. Idealmente em **9-slice** (bordas que esticam)
pra reusar em qualquer tamanho:

### 3.1 Painéis (P0 — aparecem em todas as telas novas)
| Item | Usado em | Estado |
|------|----------|--------|
| **Painel pergaminho** (moldura madeira + miolo papel) | Profile, Mochila (detalhe), Belly Market | ⚠️ retângulos marrom/bege |
| **Painel escuro de jogo** (borda ornamentada) | Desmontar, Galeria, painéis de batalha | ⚠️ retângulos |
| **Placa de madeira pendurada em corrente** | filtros da Mochila e da Galeria | ⚠️ retângulo + linha |
| **Placa de título** (topo de painel, estilo faixa/fita) | "Info", "Mochila", "Belly Market", nomes dos pools | ⚠️ retângulo dourado |
| **Caixa de toast/aviso** | todas as telas | ⚠️ retângulo preto |
| **Moldura de modal + X vermelho de fechar** | Belly Market, Mochila, overlays | ⚠️ retângulo + letra "X" |

### 3.2 Botões (P0)
| Item | Spec | Usado em | Estado |
|------|------|----------|--------|
| **Botão dourado grande (CTA)** ~220×70 | Coletar, Recruit x10, Desmontar, Free, Buy | ⚠️ mistura `recruit_btn_x1/x10` reais ✅ com `placeholder_play_btn` e retângulos |
| **Botão secundário** (azul/prata) | Configurações, Vender, Cancelar | ⚠️ retângulos |
| **Botão pequeno redondo** (+ / − / ? / i / lupa) | recursos do topo, ajuda, pity info | ⚠️ `btn_jia/btn_jian` ✅ mas ? e i são texto puro |
| **Setas** (paginação, ordenação, voltar) | Mochila, Galeria, Desmontar | ⚠️ `login_arrow` reaproveitada em tudo + `btn_back` ✅ |
| **Teclas do teclado na tela** (normal + pressionada) | edição de nome/código do Profile | ⚠️ retângulos |

### 3.3 Cards e slots (P0)
| Item | Usado em | Estado |
|------|----------|--------|
| **Moldura de card de personagem por raridade** (4 cores: cinza/azul/roxo/laranja-dourado, estilo ornamentado da sua ref da galeria) | Galeria, resultado de pull, Desmontar, Roster | ⚠️ borda de 2px desenhada por código |
| **Moldura de card de item** (idem, menor) | Mochila, loja | ⚠️ borda de código |
| **Slot de equipamento** (quadrado ornamentado + versão bloqueada c/ cadeado) | tela de upar (6 por personagem) | ⚠️ quadrado de código + `roster_lock` ✅ |
| **Slot vazio "+"** | Desmontar (8), trocar foto | ⚠️ texto "+" |
| **Card de dia** (login semanal: normal/azul, atual/dourado, resgatado/verde-check) | Login semanal (7) | ⚠️ retângulos coloridos |
| **Card de oferta** (pergaminho c/ quantia no topo) | Belly Market (3) | ⚠️ retângulos |

### 3.4 Barras (P1)
| Item | Usado em | Estado |
|------|----------|--------|
| **Barra de pity** (fundo + preenchimento + caveira na ponta, como a ref 580/1000) | banner do recruit | ⚠️ retângulos roxos |
| **Barra de HP** (moldura + fill, 2 lados) | batalha | ⚠️ `battle_hpbar_*` ✅ simples |
| Barra de XP/nível | tela de upar | ❌ (hoje só número) |
| Barra de volume | settings | ✅ `bar_volume_bg` |
| **Gradiente do topo** | todas as telas | ✅ `bar_top_gradient` (funciona) |

---

# 4. ÍCONES

### 4.1 Recursos/moedas (P0 — aparecem em TODA tela)
| Ícone | Estado |
|-------|--------|
| Moeda de ouro | ✅ `op_coin` |
| Diamante | ✅ `op_diamond` |
| Energia/stamina (raio) | ✅ `op_energy` |
| Comida | ✅ `food_01` |
| **Barril de recruta** (moeda do pool normal, como a sua ref) | ❌ FALTA (hoje mostra a moeda comum) |
| **Poção de recruta** (moeda do pool premium, como a ref) | ❌ FALTA (hoje mostra diamante) |
| Fragmento de personagem (shard) | ⚠️ reusa a estrelinha |

### 4.2 Navegação e hub (P1 — existem, mas o estilo é misturado)
- Nav inferior (8): Crew/Backpack/Recruit/Shop/**Heróis**/Quest/Fight/School —
  ✅ existem, mas "Heróis" reusa `cat_all` e "Fight" é `placeholder_fight` ⚠️.
  Ideal: **conjunto único de 8 no mesmo estilo**.
- Grade de eventos (5): Recharge/Benefit/Pack/Event/Arena — ✅ existem.
- Laterais: Sign-in (⚠️ reusa `op_gift`), Friends ✅, Ranking ✅, Guild ✅,
  Market (⚠️ reusa `icon_gift_box`), correio ✅, perfil ✅.
- Banners inferiores: Trial Room ✅ / Adventure ✅ / **Campaign** ❌ (a ref tem 3).

### 4.3 Classes — 5 medalhas (P0, cada personagem exibe a sua)
Spec: 48×28, medalha oval. `type_atk` ✅ / `type_skill` ✅ / `type_def` ✅ (vira
tank?) — **tank, assassino e suporte são gerados por script** ⚠️ (escudo, adaga
e cruz desenhados por mim). Refazer os 5 no MESMO estilo seria o ideal.

### 4.4 Tier/raridade (P1)
- **Letras de tier C/B/A/S ornamentadas** (a ref mostra o "S" dourado enorme no
  reveal) — ⚠️ hoje é texto de fonte. Uma arte por letra (4) faria o reveal brilhar.
- Losangos/estrelas de topo de card (como a ref da galeria) — ❌.
- Estrela pequena ✅ `roster_star_small`.

### 4.5 Itens (✅ resolvido)
174 ícones importados (comida 54, pedras 15, stamina 3, XP 6, artefatos ~96).
Só faltaria: **ícone de baú em 3 níveis** (bronze ✅ / prata ❌ / ouro ❌) pro
Belly Market.

### 4.6 Diversos (P1)
| Ícone | Estado |
|-------|--------|
| **Check verde de selecionado** (Desmontar, ofertas pegas) | ❌ texto "✓" |
| **Badge/bolinha vermelha de notificação** (com número) | ⚠️ quadrado vermelho de código |
| Cadeado | ✅ `roster_lock` |
| Lupa (busca) | ❌ |
| Engrenagem/correio/chat | ✅ |
| Caveira pirata (barra de pity, título da mochila) | ⚠️ só `cat_pirateflag` |

---

# 5. EFEITOS VISUAIS (FX)

Hoje existe **UM** efeito genérico (`glow_sparkle`) + `fx_destruction` +
`chest_open_burst`. Tudo abaixo usa o mesmo sparkle reciclado:

| FX | Onde | Estado | Prior. |
|----|------|--------|--------|
| **Explosão de luz do reveal** (raios radiais dourados) | tirar Azul/Roxo | ⚠️ sparkle ampliado | **P0** |
| **Faíscas/estrelas vermelhas** (como a ref do Killer) | reveal | ⚠️ sparkle tingido | P1 |
| Impacto de golpe (2-3 variações) | batalha | ⚠️ só `fx_destruction` | P1 |
| Aura de ultimate (pronta pra usar) | batalha | ❌ (só texto "ULT pronto!") | P1 |
| Fumaça/poeira de desmontar | Desmontar | ❌ | P2 |
| Confete/fogos do dia 7 | login semanal | ❌ | P2 |
| Chuva de moedas (compra/baú) | Belly Market, mochila | ⚠️ burst genérico | P2 |
| Vórtice/portal do gacha (antes do resultado) | recruit | ❌ | P2 |
| Trilha de brilho de raridade nos cards | pull x10 | ❌ | P2 |

---

# 6. ÁUDIO — EFEITOS SONOROS (SFX)

50 arquivos ✅. O que **falta** (a tela existe e hoje toca um som genérico ou
nenhum):

| SFX | Onde toca | Estado |
|-----|-----------|--------|
| **Fanfarra de reveal tier S** (épica, ~3s) | tirar Roxo | ⚠️ toca `sfx_recruit_rare` + `sfx_victory` juntos |
| Reveal tier A (menor) | tirar Azul | ⚠️ `sfx_recruit_rare` |
| **Desmontar/quebrar** (madeira/vidro quebrando) | Desmontar | ⚠️ reusa `sfx_gear_tier_up` |
| Tecla do teclado na tela (curtinho) | Profile | ⚠️ reusa `sfx_select` |
| **Erro/negado** ("não pode") | toda ação inválida | ❌ (só o toast) |
| Abrir/fechar painel (whoosh) | todos os modais | ⚠️ só `sfx_transition` entre telas |
| Moedas caindo (chuva) | Belly Market | ⚠️ `sfx_purchase` |
| Countdown/tick (últimos segundos do free) | recruit | ❌ |
| Estrela subindo, equipar, XP, level-up, vitória, derrota, cliques | — | ✅ todos existem |

# 7. ÁUDIO — MÚSICA (BGM)

22 faixas ✅ (`bgm_hub`, `bgm_battle`, 10 alternativas, 10 "op"). Faltam
contextos DEDICADOS (hoje tudo fora de batalha toca a música do hub):

| Contexto | Estado | Prior. |
|----------|--------|--------|
| Hub | ✅ | — |
| Batalha | ✅ (1 faixa — 2ª e 3ª variação seriam P2) | — |
| **Recruit/gacha** (tensão/mistério) | ❌ | **P0** |
| **Jingle de reveal** (stinger ~5s, não loop) | ❌ | P1 |
| Loja/market (leve, comercial) | ❌ | P1 |
| Login semanal / eventos (festiva) | ❌ | P2 |
| Guild/guerra (marcial) | ❌ | P2 |
| Tela de título/login | ❌ | P1 |
| Vitória/derrota (stingers curtos) | ⚠️ só SFX | P2 |

# 8. ÁUDIO — VOZES (categoria nova, 100% ❌)

Opcional mas transforma o jogo. Por personagem (começar SÓ pelos Roxos — ~9):
- **Grito de reveal** ("sou eu!") — toca no reveal. 1 fala.
- Seleção no hub/detail (toque no personagem). 1-2 falas.
- Ataque / ultimate na batalha. 2 falas.
- Narrador de batalha ("VITÓRIA!", "DERROTA...") — 2 falas globais.

Total mínimo viável: **9 Roxos × 4 falas + 2 globais ≈ 38 áudios curtos**.

# 9. TIPOGRAFIA (categoria nova, 100% ⚠️)

**Hoje o jogo INTEIRO usa Arial do sistema** — é o que mais entrega "protótipo".
- 1 **fonte display** (títulos, números de dano, "RECRUIT", letras de tier) —
  estilo aventura/pirata, com acentos pt-BR (ã á ç é ê í õ ó ú).
- 1 **fonte de texto** (descrições, botões) — legível em 10-14px.
- Formato: TTF (o Cocos carrega direto; troca é 1 linha no `ui.label`).

---

# 10. RESUMO EXECUTIVO — POR ONDE COMEÇAR

| Prioridade | Pacote | Itens |
|-----------|--------|-------|
| **P0.1** | Personagens dos 3 animes novos | 60-90 corpos inteiros (20-30 por anime) |
| **P0.2** | Kit de UI base (9-slice) | pergaminho, painel escuro, placa madeira+corrente, botão dourado/secundário, molduras de card por raridade (4), slot de equipamento, X de fechar, check verde, badge vermelho |
| **P0.3** | Identidade do recruit | fundo taverna, fundo split azul/vermelho, barril + poção (moedas), explosão de reveal, música de gacha |
| **P0.4** | 5 medalhas de classe no mesmo estilo + fonte display/texto | 5 ícones + 2 TTF |
| **P1** | Fundos temáticos (mochila/galeria/profile/login/batalha/título), letras de tier, barra de pity com caveira, nav 8 unificada, FX de batalha, jingles (reveal/loja/título), bosses dedicados | ~25 artes + 3 áudios |
| **P2** | Splash dos Roxos, vozes, confete/fumaça/portal, baús prata/ouro, variações de bgm, avatar padrão | conforme fôlego |

**Números totais**: ~60-90 artes de personagem (P0) · ~20 peças de UI 9-slice ·
~15 fundos · ~15 ícones novos · ~10 FX · ~8 SFX · ~5 músicas · 2 fontes ·
(opcional) ~38 vozes.
