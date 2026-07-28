# Referência de prompts de arte — gacha (skins/eventos)

> Padrão validado com o usuário (5 imagens aprovadas em jul/2026). **Todo prompt de
> imagem de personagem deve seguir esta estrutura.** Objetivo: as artes de todas as
> skins/eventos parecerem uma coleção única, e servirem de asset na HUD main (fundo
> removível, silhueta estreita, corpo inteiro).

## Estrutura de um prompt (ordem dos blocos)

1. **FRAMING LOCK** (no TOPO — é onde a IA mais obedece): corpo inteiro pés-à-cabeça + silhueta estreita.
2. **Cabeçalho criativo ÚNICO**: 1–2 linhas com o clima daquela skin. *Nunca* copiar/colar de outro prompt — sempre reescrever.
3. **STYLE LOCK**: bloco técnico fixo (o único trecho que se repete idêntico entre prompts).
4. **(Opcional) VIBE**: sabor específico do evento (ex.: Confeitaria = cores vivas alegres estilo painel de One Piece).
5. **Rosto/appeal** → **Personagem/roupa** → **Pose**.
6. **Required** e **Avoid**.

---

## 🔒 STYLE LOCK (colar idêntico em todo prompt)

> ⚠️ **REGRA PERMANENTE (2026-07-16, ordem do usuário): o fundo é SEMPRE o verde
> chroma abaixo. NUNCA voltar ao cinza-carvão #2b2b2b em prompt novo.**

```
STYLE LOCK — render in this exact, consistent house style: polished
anime/manga illustration matching official One Piece / Naruto / high-end
mobile-gacha art; extra-BOLD clean black ink outlines, noticeably thick and
of even weight, forming one continuous closed contour around the entire
silhouette; cel-shading with soft secondary gradient shading to model the
form (semi-cel — not flat, not painterly, not 3D, not photoreal); rich but
natural colors; realistic skin with soft gradient shadows and gentle specular
highlights; crisp fine linework on costume details with metallic silver/gold
accents; heroic anime proportions (about 7–8 heads tall), mature expressive
faces, never chibi. Lighting: soft and even with a subtle rim light
separating the character from the background — the rim light must never be
green. Background: one flat solid uniform pure chroma-key GREEN field
(#00B140) covering the whole canvas edge to edge — perfectly even, NO
vignette, NO gradient, NO contact shadow, NO scenery, nothing behind the
figure; the character is completely sealed inside the strong black outline so
no background green touches or bleeds into the figure, and no green used ON
the character (hair, clothes, effects) may approach the background green; any
effects (steam, bats, glow, embers) stay tight to the silhouette.
```

## 📐 FRAMING LOCK (colar no TOPO de todo prompt)

```
FRAMING LOCK (read first, mandatory): FULL BODY from the very top of the head
to the soles of BOTH feet, feet flat and fully inside the frame — never crop
head, legs or feet. Keep a SLIM VERTICAL silhouette: arms and elbows close to
the body, nothing spread wide, no cape/train/prop extending far to the sides;
the figure sits in a narrow central column with empty left/right margins so it
drops cleanly into a character-select HUD slot without wasted horizontal (X)
space.
```

## ❌ Lista "Avoid" padrão

```
Avoid: cropping the feet, legs or head; a wide horizontal pose or arms spread
out; a hostile or scary expression; childish/baby-face proportions;
flirtatious or seductive posing; plastic-smooth airbrushed skin;
mirror-symmetrical doll face; extra or malformed limbs; extra fingers; blur;
low quality; watermark; signature; text; duplicate characters; scenic
backdrop; photorealism; generic AI look; sickly pale skin; background
gradient; vignette; shadow on background; thin weak outline; broken outline;
green rim light; green glow on character; character colors matching
background green.
```

---

## Análise das imagens de referência aprovadas

**5 artes aprovadas** (Luffy onsen, Brook Natal, Law vampiro, Brook cavaleiro, Sanji noivo) — o traço em comum:
- Anime polido estilo arte oficial One Piece; contorno de tinta limpo e uniforme.
- Semi-cel: base chapada + sombra macia em gradiente; pele natural com brilho especular (molhado/suado; metálico em armaduras).
- Detalhe fino de figurino com acentos prata/ouro.
- Fundo: nas 5 aprovadas originais era cinza-carvão (~#2b2b2b) — **SUPERSEDIDO em 2026-07-16: agora é SEMPRE verde chroma #00B140 chapado, sem vinheta/sombra** (ver STYLE LOCK atual); rim light nunca verde; efeitos colados à silhueta.
- 1 personagem centralizado, corpo inteiro, proporção heroica (~7–8 cabeças), nunca chibi.

**Painéis coloridos de One Piece** (spreads oficiais a cores) — usados como referência de VIBE p/ eventos alegres (Confeitaria, Carnaval, etc.): sorrisos grandes e expressivos, energia dinâmica e festiva, **cores vivas saturadas**. Nesses eventos a cor/alegria vem do personagem e do figurino — o fundo continua cinza neutro pra uso na HUD.

### Bloco VIBE (eventos alegres/coloridos)
```
VIBE — channel the exuberant, joyful energy of official One Piece full-color
manga spreads: big bright expressive smiles, lively dynamic body language, and
rich vivid saturated colors bursting across the outfit and props. Keep it
cheerful, warm and celebratory — but the color and joy come from the character
and costume, NOT from any background scenery (the background stays the flat
chroma-green field).
```

---

## Fundo — REGRA ÚNICA (2026-07-16, definitiva)
**TODO prompt de arte usa fundo verde chroma puro `#00B140`**, uniforme de borda a
borda — **SEM vinheta, SEM sombra de contato, SEM gradiente** (qualquer variação
estraga a remoção). Exige **contorno preto EXTRA-forte e fechado** na silhueta
inteira (é o que impede o flood-fill de vazar pra dentro de cabelo/roupa verde) e a
regra de que nenhum verde DO personagem pode se aproximar do verde do fundo
(manter mais escuro/mossy). Rim light nunca verde. O STYLE LOCK acima já traz a
frase de Background correta.

Histórico: o padrão antigo era cinza-carvão `#2b2b2b` com vinheta/sombra (as 5
artes aprovadas de jul/2026 usaram ele). Foi **substituído em definitivo** pelo
verde chroma em 2026-07-16 por ordem do usuário — não usar mais o carvão em prompt
novo, nem pra "reveal lendário": o efeito/aura sai do personagem, mas o fundo
continua verde chapado.

---

## 🕹️ PIXEL LOCK — categoria separada (pixel art retrô, 2026-07-11)

> Categoria de arte DIFERENTE do STYLE LOCK principal — não usa o traço anime semi-cel,
> é um visual retrô 16-bit de propósito. Usar só quando o usuário pedir explicitamente
> um "evento retrô/pixel art", não misturar com skins normais da HUD.
> Decisão do usuário: pixel art DE VERDADE (8-bit/16-bit), não "classes de RPG no
> traço anime de sempre".

```
PIXEL LOCK — render as authentic retro 16-bit pixel art in the style of
classic SNES/Genesis-era JRPGs (Chrono Trigger, Final Fantasy VI, Secret of
Mana). Hard-edged pixels with NO anti-aliasing, NO smooth gradients, NO blur
anywhere. A strictly limited color palette (roughly 16–32 colors total) with
visible dithering used for shading transitions instead of gradients. Bold,
hand-placed 1px dark outline around the silhouette. Flat pixel shading with
only 2–3 discrete light/shadow bands per surface — no soft/airbrushed
lighting. Sprite proportions: compact game-sprite proportions (roughly 2–3
heads tall) — this chibi-like compactness is CORRECT and authentic for this
style, the opposite of the usual "never chibi" rule used in the main house
style. Scale target: equivalent to a hand-drawn 64x96 to 96x128 pixel game
sprite, chunky and readable even at small size.

Framing: full sprite visible head to feet inside the frame, centered, single
character, no cropping.

Background: one flat solid pure chroma-key green (#00B140), no gradient, no
scenery, no dithered texture bleeding into it, and none of the sprite's own
greens matching it (regra de fundo verde de 2026-07-16 vale aqui também).

Avoid: anti-aliased or soft edges; smooth painterly gradients; photorealism;
3D render look; modern digital-painting shading; blur; watermark; text; UI
elements; scenic background.
```

**Nota prática (baseada na experiência com o ComfyUI local):** geradores de IA
geralmente têm dificuldade de produzir pixel art nítida de verdade — tendem a
gerar algo "pixel-art-ish" mas ainda borrado/anti-aliased por baixo, mesmo
pedindo explicitamente. Se sair borrado: (1) reforçar no prompt algo como
"sharp hard pixels, no anti-aliasing, nearest-neighbor scaling, 16-color
palette"; (2) se ainda assim sair suave, o truque que funciona é gerar em
resolução mais alta e depois reduzir com **downscale nearest-neighbor** (sem
suavização) pra um tamanho tipo 64x96 e then upscale de volta sem suavizar —
isso força a pixelização de verdade. Posso montar esse pós-processamento em
Python (PIL, `Image.NEAREST`) se a IA gerar algo "quase lá" mas ainda macio.

---

## Eventos (status resumido — fonte de verdade: aba "Temas de Skin" da planilha)
- **Em construção** (1º elenco feito): Onsen/Termas, Realeza dos Naipes, Xadrez, Agente Secreto, Confeitaria/Doceria.
- **Aprovados, a começar**: Circo/Mágico, Carnaval, Café/Maid & Butler, Idol/Palco.
- **Lotes entregues**: Natal, Angelical. Banquete/Festa (só exemplos).

> Convenção de nome de skin na planilha `Planilha1`: coluna Variacao = nome do evento
> (ex.: "Confeitaria/Doceria", "Realeza dos Naipes (Rei de Paus)").
