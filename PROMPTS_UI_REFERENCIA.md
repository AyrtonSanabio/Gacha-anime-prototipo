# Referência de prompts de UI/FX — gacha (interface, molduras, botões, efeitos)

> Categoria SEPARADA dos prompts de personagem (`PROMPTS_ARTE_REFERENCIA.md`). Aqui
> não é ilustração de personagem — é ASSET DE INTERFACE: ícone, moldura, botão,
> barra, efeito. Fundo **transparente** (é elemento de UI, não arte de tela cheia)
> — exceção: os "Fundos por tela" (backgrounds completos), que têm seu próprio
> bloco de fundo cheio.

## 🗺️ Sistema de zonas de estilo (decisão de design, 2026-07-11)

> **Por que existe isso**: a Hub main estava incomodando o usuário sem ele
> conseguir apontar o motivo — o diagnóstico foi que os ícones vinham de
> origens/estilos diferentes misturados na mesma tela (nativos do jogo
> original + gerados em lotes distintos + um `placeholder_fight.png` nunca
> substituído). A partir de agora, **cada zona da UI tem UM estilo fixo, e
> eles não se misturam dentro da mesma tela**. Se for mexer em ícone/UI de
> novo, primeiro checar em qual zona ele está antes de escolher o lock.

| Zona | Estilo | Por quê |
|---|---|---|
| **Hub main** (nav inferior, topo, coluna lateral, atalhos) | **GENSHIN CHROME LOCK** (monocromático, placa translúcida) | é a tela mais vista do jogo; "some" pra não competir com a arte dos personagens no meio da tela |
| **Recursos/moeda na Hub** (coin/energy/diamond) | **RESOURCE ICON LOCK** (cor própria, sem placa, sem bisel pesado) | exceção deliberada: precisa reconhecer por cor rápido, igual Primogem/Mora no Genshin de verdade |
| **Telas de evento/coleção** (Galeria de Heróis, gacha/Recruit) | **ICON STYLE LOCK** (selo de aventureiro pirata: bronze, corda, lacre) | tela temática, aqui a ornamentação chamativa é bem-vinda — já usamos na moldura de card e no botão-leme da Galeria |
| **Botões genéricos de ação** (Confirmar/Cancelar fora da Hub) | **UI STYLE LOCK** (gema colorida suculenta, tipo Clash Royale) | ainda válido pra telas que não são a Hub nem um evento temático — não usar na Hub |
| **Arte de personagem/skin** | STYLE LOCK de `PROMPTS_ARTE_REFERENCIA.md` (anime semi-cel) | nunca muda, é a arte "de verdade" do jogo |

Feitos até agora na Hub main (padrão Genshin Chrome): os 8 ícones da nav
inferior (`Icones_NavInferior_Genshin.txt`, já recortados e no jogo) +
12 ícones de topo/lateral/atalhos (`Icones_HUD_Navegacao_Genshin.txt`) +
3 ícones de recurso (`Icones_HUD_Recursos.txt`, estilo colorido à parte).

## 🔒 UI STYLE LOCK (colar em todo prompt de ícone/moldura/botão/barra/FX)

> **Revisado 2026-07-11**: a v1 saiu "ícone de app" demais — monocromática,
> minimalista, sem energia de gacha. A v2 abaixo empurra bem mais forte por
> cor própria por ícone, brilho/glow forte e acabamento "suculento" tipo
> Clash Royale/Genshin/Arknights. Se um asset gerado com a v2 ainda sair
> soso, aumentar ainda mais "vivid/juicy/eye-catching" no prompt específico.

```
UI STYLE LOCK — VIVID, eye-catching premium mobile-gacha game UI asset,
matching the punchy, colorful "juicy" button art of top mobile games (Clash
Royale, Clash of Clans, Genshin Impact, AFK Arena, Arknights) — this must
NOT read as a muted, minimalist, flat corporate icon. Each individual
icon/button gets its OWN bold, fully saturated color identity (vary the hue
across a set — do not repeat the same single metal tone on every asset in a
set). Chunky 3D-beveled shape with a thick glossy highlight arc sweeping
across the top third, a strong bright rim-light ring outlining the whole
shape, and a soft colored glow aura radiating just outside the outer edge
(the asset should feel like it's faintly glowing/humming with energy, not
sitting flat). Rich layered construction: an outer polished metal ring, an
inner richly-colored gem-like face, and a bold dimensional icon glyph
rendered with its own mini gradient shading and a small highlight (the glyph
should look carved/sculpted and catch light, never a flat one-tone
silhouette). Strong dramatic light source from the upper-left with a punchy
bright specular hotspot. Crisp clean vector edges, no photographic texture,
no photorealism, no muddy or desaturated colors anywhere. The overall goal:
this should look exciting and irresistibly "tappable," like a treat — not a
utility icon.

Background: fully transparent (PNG with alpha), no background color, no
shadow plate, no scenery — just the isolated asset itself, ready to drop
into a UI layer.

Avoid: text or watermark baked into the image (labels are added separately
in-engine); photorealism; blurry or soft/painterly rendering; muddy,
desaturated or monochrome-across-the-whole-set colors; a flat minimalist
"app icon" look; a flat one-tone icon glyph with no shading; clutter that
reads as noise at small size; inconsistent lighting direction; a background
of any kind (must be transparent).
```

## 🧭 ICON STYLE LOCK (v3, 2026-07-11 — substitui o UI STYLE LOCK só para ÍCONES)

> A v2 (acima) ainda saiu "genérica, cara de IA" nos ícones — botão-gema
> perfeito demais, sem identidade própria. Pivô: identidade de **selo de
> aventureiro/pirata envelhecido** (bronze com pátina, corda, lacre de cera),
> forma levemente irregular em vez de círculo perfeito de fábrica. Válido
> por enquanto só pra ÍCONES; se funcionar bem, aplicar a mesma lógica em
> botões/molduras/barras depois.

```
ICON STYLE LOCK — hand-crafted pirate-fantasy adventurer's badge, inspired
by weathered nautical relics and wax-sealed pirate contracts (think Sea of
Thieves' UI, Monkey Island, and hand-painted fantasy RPG inventory icons
like Diablo or Elden Ring — NOT a generic mobile-game gem-button template).
Each badge is stamped from aged, slightly pitted brass/bronze with a warm
verdigris (green-blue) patina settling into the recesses and engraved
grooves, giving it real age and history. The badge outline itself is
subtly IRREGULAR and hand-forged — a slightly uneven hexagonal-medallion
shape, not a perfectly machine-cut circle — wrapped with a twisted rope
border stitched with small leather lacing at intervals, four tiny hammered
rivets breaking up the rope at the cardinal points. A small dab of dripped
red sealing-wax sits at the bottom edge of every badge like a stamped
contract seal, tying a set together as one matched collection. Rich
painterly metal texture (fine hammered dents, scratches, a scuffed edge
here and there) rather than a perfectly smooth vector gradient. Each
badge's inset face still carries its own bold, saturated color identity and
a dimensional, sculpted icon glyph with its own shading and highlight (not
a flat silhouette), lit by a consistent warm light source from the
upper-left. Crisp, confident linework on the engraving, but never sterile
or plastic-smooth.

Background: fully transparent (PNG with alpha) around each badge.

Avoid: a perfectly smooth, sterile, plastic "gacha gem button" look; a
perfect machine-cut circle with no irregularity; generic flat vector
gradients with no texture or history; every badge sharing the same single
color; flat one-tone silhouette glyphs with no internal shading; any
baked-in text; any background color.
```

## ⚪ GENSHIN CHROME LOCK (v4, 2026-07-11 — linha alternativa, só pro CHROME funcional)

> Terceira linha de estilo, filosofia OPOSTA ao ICON STYLE LOCK (selo pirata) e
> ao UI STYLE LOCK (botão suculento colorido). Inspirada na HUD do Genshin
> Impact: ícone monocromático, placa translúcida, muito espaço vazio — a arte
> de personagem (rica, colorida, anime) continua protagonista; o CHROME
> funcional (nav, botões, barras) fica quieto e sai da frente. Usar só pra
> peças de navegação/funcionais da Hub — não pra arte de personagem/evento,
> que continua no STYLE LOCK de sempre (`PROMPTS_ARTE_REFERENCIA.md`).

```
GENSHIN CHROME LOCK — clean, quiet, premium mobile-game HUD chrome in the
exact design language of Genshin Impact's interface (NOT Clash Royale, NOT
AFK Arena, NOT a colorful "gacha gem button" — the opposite philosophy).
The UI must recede and never compete with character art; restraint is the
entire point.

Icon glyph: a single flat MONOCHROME silhouette or thin-line pictogram,
rendered in one solid off-white/cream color (#F2EFE6 or similar) with NO
gradient, NO bevel, NO 3D shading, NO drop shadow on the glyph itself, NO
metallic texture, NO gemstone, NO color variation between icons in a set
(every icon in the set uses the exact same single color, never its own hue).
The pictogram itself should be simple, geometric, and instantly legible at
small size — abstracted to its cleanest possible form, 2-4 shapes maximum,
never an illustrated "scene."

Backing plate: a simple flat circle (or softly rounded square, pick ONE
shape and use it for the entire set), filled with translucent dark charcoal
(roughly 55-70% opacity black, #14151A base), NO border, NO rim-light, NO
glow, NO texture — just a soft flat translucent disc that lets the icon read
against any background art behind it. Optionally a hairline 1px stroke at
10-15% white opacity around the plate's edge, nothing thicker.

Overall construction: icon glyph centered on the plate with generous
padding on all sides (the glyph should occupy roughly 55-60% of the plate's
diameter, never edge-to-edge) — restraint and negative space are the design
language, not detail density.

Background: fully transparent (PNG with alpha) outside the translucent
plate — isolated asset only, ready to drop into a UI layer.

Avoid: any color other than the single off-white glyph color and the dark
translucent plate; gradients; bevels; 3D depth; drop shadows; glow or rim
light; metallic or gem texture; ornamentation of any kind (no rope, no
gems, no filigree, no rivets); an illustrated/detailed scene instead of a
simple pictogram; inconsistent plate shape or glyph color across a set; any
baked-in text; a fully opaque (non-translucent) plate; a busy or cluttered
glyph.
```

## 🖼️ FULLSCREEN BG LOCK (só para "Fundos por tela" — telas cheias, não ícones)

```
FULLSCREEN BG LOCK — premium mobile-gacha game background illustration,
matching the polish of top-tier gacha games (Genshin Impact / Fate Grand
Order / Arknights). Rich painted-illustration style with depth (foreground /
midground / background layers), warm dramatic lighting, vivid saturated
colors, a clear focal point kept toward the vertical center so UI panels can
sit at the top/bottom/sides without covering it. Landscape orientation,
16:9. No characters standing in the scene (this is an empty backdrop —
characters are added separately as UI elements on top). No text, watermark,
or UI elements baked in.
```

## Convenção de nomenclatura dos arquivos
`prompts_ui/<categoria>_<item>.txt` — ex.: `Gacha_PortalInvocacao.txt`,
`Botao_Principal.txt`, `Icone_Mochila.txt`.

## Categorias e status
1. **Tela de Gacha** (prioridade máxima) — portal, fundo do banner, botão pull,
   barra de pity, efeito de raro, tela de resultado.
2. Fundos por tela (7): Hub, Recruit, Battle, Shop, Mochila, Profile, Quest.
3. Molduras de cards (5): personagem por raridade, retrato, item, banner, recompensa.
4. Botões (principal/secundário/pequenos + estados normal/pressionado/bloqueado).
5. Frames de raridade (C/B/A/S = Bronze/Prata/Ouro/Roxo) + glow/borda animada.
6. Ícones de menu (9): Mochila, Recruit, Shop, Heroes, Quest, Fight, Profile, Market, Recharge.
7. Barras e painéis (6): top bar, placa de nome, popup, descrição de item, HP, pity.
8. FX visuais (7): brilho de recompensa, explosão de gacha, confete, aura, partículas, selo novo, selo raro.
