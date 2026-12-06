"""Exporta prompts e referencias locais; nao gera imagens, chama APIs ou abre o jogo."""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
import shutil
import sys
import zipfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HUD = ROOT / "cliente/res/hud"
VERSION = "2026-12-05_v1"
STYLE = (
    "Create production-oriented 2D artwork for one coherent colorful anime game UI. "
    "Use the approved style reference whenever supplied: crisp controlled ink contours, "
    "two or three cel-shaded value bands, confident silhouettes and restrained editorial "
    "cut-corner geometry. Use graphite #333234, slate blue #496282, white #FFFFFF and "
    "small functional yellow #FFD000 accents; reserve red #D43937 for danger or event emphasis. "
    "Preserve the source identity colors of characters and objects. Keep text zones quiet. "
    "Use subtle halftone only in decorative areas. Match the approved family rather than "
    "inventing a new rendering style for this asset. This is one individual deliverable, "
    "not a collage of production assets. Produce only the requested visual asset; "
    "names, prices, statistics, stars, counters and all UI labels are separate engine layers."
)
AVOID = (
    "Avoid: baked text or numbers, pseudo-writing, logos, watermarks, copied game UI logos, "
    "unrequested objects, duplicate symbols, photographic rendering, plastic 3D rendering, "
    "busy texture behind readable content, giant bloom, incompatible perspective, "
    "invented rarity tiers, painted transparency checkerboards and clipped outer contours."
)
SPECS = {
    "board": (1920, 1080, False, "Style exploration sheet only; use color swatches and unlabeled examples."),
    "panel": (1024, 512, True, "RGBA panel master; preserve 64px corner regions, a uniform stretchable center and separate dynamic content."),
    "button": (768, 256, True, "RGBA button master; keep a clean wide text zone, identical corner geometry and generous transparent outer margins."),
    "card": (768, 1024, True, "RGBA front-facing card frame; transparent portrait window and blank separate name/rarity marker areas."),
    "icon": (512, 512, True, "RGBA icon; one centered symbol occupying about 70% of the canvas; clean silhouette readable at 32-48px."),
    "item": (512, 512, True, "RGBA inventory object; three-quarter view, upper-left key light, short soft shadow, about 75% canvas occupancy; no frame or quantity."),
    "prop": (768, 768, True, "RGBA isolated event prop; use the view and registration specified for this subject, upper-left lighting, clean silhouette and generous transparent margins."),
    "background": (1920, 1080, False, "Opaque 16:9 landscape background; no people, UI, text or menus; protect the specified quiet layout regions."),
    "banner": (1600, 640, False, "Opaque wide banner; concentrate illustration on one side and keep the opposite side quiet for engine-rendered copy."),
    "effect": (1024, 1024, True, "RGBA isolated static compositing layer; no scene or character; this is not an animated sprite sheet."),
    "screen": (1920, 1080, False, "Opaque 16:9 screen composition concept; blank labels and content zones, no baked text or statistics; not a shippable UI atlas."),
    "character": (1024, 1536, True, "RGBA full-body illustration; entire silhouette and props visible, grounded feet, generous margins; no UI, text or character sheet."),
    "portrait": (768, 1024, True, "RGBA head-and-upper-torso portrait; preserve face, outfit, light and palette from the approved full-body reference."),
}
PILOT_FOR = {
    "panel": "PILOTO_PAINEL", "button": "PILOTO_PAINEL", "card": "PILOTO_PAINEL",
    "icon": "PILOTO_NAVEGACAO", "item": "PILOTO_ICONE", "background": "PILOTO_CENARIO",
    "prop": "PILOTO_ICONE",
    "banner": "PILOTO_CENARIO", "effect": "PILOTO_ESTILO", "screen": "PILOTO_COLECAO",
    "character": "PILOTO_ESTILO", "portrait": "PILOTO_ESTILO",
}
ROLE_FOR = {
    "PILOTO_ESTILO": "REF_STYLE_APPROVED", "PILOTO_PAINEL": "REF_PANEL_APPROVED",
    "PILOTO_ICONE": "REF_ICON_APPROVED", "PILOTO_CENARIO": "REF_BG_APPROVED",
    "PILOTO_NAVEGACAO": "REF_NAV_APPROVED",
    "PILOTO_COLECAO": "REF_ROSTER_APPROVED",
}

def rows(block):
    return [line.strip().split("|", 1) for line in block.strip().splitlines() if line.strip()]

NAVIGATION = rows("""
crew|three distinct head-and-shoulder silhouettes grouped as a team
backpack|a compact travel backpack with one recognizable flap and clasp
recruit|a luminous summoning ring enclosing a single four-point spark
shop|a small storefront awning above a simple shopping bag
heroes|one heroic upper-torso silhouette with a small angular crest
quests|a rolled mission sheet with one large check-shaped cutout, no writing
fight|two crossed short swords with clean separated blades
arena|a championship shield backed by two restrained laurel branches
adventure|a compass rose over a simple winding trail
events|a festival pennant and a single celebratory spark
market|one market stall with a hanging coin-shaped disk
login|a calendar tile with a single sun-shaped reward symbol, no date
friends|two equal head silhouettes linked by a short arc
ranking|a three-step podium with an angular trophy, no numerals
mail|one sealed envelope with a triangular flap
settings|a clear six-tooth gear with a circular center
profile|a head silhouette inside a simple identity medallion
formation|six rectangular positions arranged as two columns of three
equipment|a short sword and a separate protective shoulder plate
guild|a hanging heraldic pennant with a simple linked-ring emblem
chat|two overlapping speech bubbles with empty centers
gallery|a simple framed landscape thumbnail and a small highlight
mining|a pickaxe striking one angular ore vein
tower|a narrow ascending stone tower with three readable stages
campaign|a folded adventure map with three connected circular route nodes
world_boss|one large horned monster silhouette behind a small shield
faction_war|two facing pennants divided by a clean lightning-shaped gap
bonds|two linked medallions joined by a short ribbon
disassemble|an uncluttered dismantling hammer above two small separated components
close|a thick symmetrical diagonal cross with clear negative space
back|one bold left-pointing arrow with a short rectangular stem
next|one bold right-pointing arrow with a short rectangular stem
filter|three horizontal slider tracks with offset square handles
sort|two vertical arrows of opposite direction beside three descending bars
lock|a closed padlock with a broad readable shackle
info|one outlined circular information pictogram containing a small dot above a short vertical stem, no other marks
check|one bold angled check shape
claim|one open hand receiving a single four-point spark
""")
CLASSES = rows("""
tank|a broad upright shield with one central ridge
atk|a clean diagonal sword slash with a short sword hilt
skill|a focused energy orb between three simple angular rays
assassino|two compact crossed daggers with sharp separated tips
suporte|two cupped hands beneath a small healing spark
hp|one robust heart with a small protective notch
def_physical|a square metal shield with one impact nick
def_magical|a rounded arcane barrier around a small diamond
critical|one precise starburst pierced by a narrow arrow tip
speed|three forward motion strokes behind a small wing
accuracy|one clear target reticle with a central diamond
evasion|one curved motion trail around an empty center
""")
RESOURCES = rows("""
coin|one thick silver coin with an original non-letter geometric sun emblem
diamond|one clean faceted pale cyan diamond, recognizable at thumbnail size
energy|one compact vivid lightning bolt with a restrained warm glow
sp|a concentrated blue energy droplet with two ascending interior rays
charge|one short angular charge crystal inside an open energy arc
food|a small plated meal with rice and one grilled ingredient
xp|one small corked flask containing bright azure essence
shard|one character-memory fragment with a clean fractured silhouette and no face
ore|one irregular dark ore chunk with two exposed metallic facets
stone|one cut strengthening gem mounted on a small neutral base
chest|one compact bronze reward chest with a single broad lock
gift|one closed gift parcel with a strong ribbon silhouette
""")
BACKGROUNDS = rows("""
hub|a welcoming anime tavern guild hall; warm directional light from the left, coherent wooden floor and restrained slate-blue shadows; central 65% and bottom floor clear for six separate character sprites; top and bottom edges quiet for navigation
collection|a refined adventure guild archive with broad slate architectural planes and a distant mural; center 70% very low-detail for a dense portrait grid, decorative detail only near outer edges; no floating cards painted into the environment
character_detail|a calm indoor training alcove with a clean standing platform on the left and low-detail slate wall on the right for statistics; avoid strong horizontal lines across the hero silhouette
formation|an empty tactical training courtyard in shallow perspective; six potential character positions remain unobstructed, subtle depth steps and a readable floor; no markers or units painted in
recruit|an original summoning conservatory with a luminous circular mechanism in the background; left and right display zones quiet for featured heroes, wide central gap and lower band reserved for actions
battle_arena|a spacious neutral tournament arena with a single continuous level stage floor; free foreground on both sides for two teams of six; distant architecture, small audience shapes only in the background; no fighters or HUD
campaign_coast|an adventure route along sunlit cliffs, a harbor and layered blue sea; broad calm central land shapes for route nodes placed later in the engine
campaign_forest|a green mountain forest route with a bridge and distant temple, controlled color values and a calm navigable center; no route markers baked in
tower|a tall interior trial tower with receding stone arches, cool slate depth and small warm torch accents; broad quiet central panel area
world_boss|a monumental empty ruined battlefield with distant broken pillars and dramatic scale; quiet foreground stage and a low-detail upper backdrop for the boss overlay
shop|a curated guild supply shop with wood shelving and sparse separated objects near edges; center low-detail for product cards and bottom reserved for action buttons
belly_market|a lively but uncluttered night market stall with warm lanterns and a slate awning; clear central display space for offer panels and prices rendered later
inventory|a tidy equipment workshop with soft upper-left light; calm central 70% for inventory grid and detail panel; small tool silhouettes only near extreme borders
guild|an original guild command hall with a long unoccupied table and large blank banner, warm highlights and slate walls; quiet center for member interface
mining|a stylized mine cavern with isolated metal veins on the edges, controlled amber lighting and clear center for interactive ore objects
events|a welcoming festival pavilion with layered pennants near the top edge, restrained colorful decorations and a large uncluttered central stage
social|a quiet guild lounge with a distant noticeboard and soft daylight; broad low-detail wall areas for chat, mail and friends lists
login|a dramatic but readable anime adventure landscape with an empty foreground platform, distant islands and a restrained yellow light accent; center reserved for an original title overlay
""")
EVENT_OBJECTS = rows("""
roulette_wheel|a front-facing eight-segment prize wheel with equal clean radial sectors, no labels, numbers, rewards, pointer or surrounding UI; empty sectors allow engine overlays
roulette_pointer|one separate angular yellow pointer for a prize wheel, front-facing, crisp tip and no wheel
egg_closed|one intact festival reward egg on a small stand, strong readable silhouette and simple geometric decorative bands
egg_open|the same approved closed reward egg split into two stable halves, same scale and palette, no contents or floating prize
hammer|one playful wooden reward hammer in three-quarter view with a short sturdy handle and a simple yellow accent
prize_box_closed|one compact opaque reward box with a clear hinged lid and broad neutral clasp
prize_box_open|the same approved reward box with its hinged lid open at a coherent angle, empty interior and matching perspective
dice_blank|one clean rounded white die in isometric three-quarter view with all visible faces blank for runtime pips
lucky_cat|one stylized ceramic fortune cat statue with a raised paw, restrained cel shading, no text or currency numbers
treasure_bomb|one compact cartoon powder bomb with a short readable fuse, no explosion or surrounding background
card_back|one reusable playing-card back with an original symmetrical geometric crest and a plain strong border, no rank or suit
card_face|one blank playing-card face with a thin compatible border, no rank, numbers, suits or text
rps_rock|one closed fist viewed from a stable three-quarter angle with correct finger anatomy
rps_paper|one open flat hand viewed from the same angle and light as the approved rock hand, five correct fingers
rps_scissors|one hand with index and middle fingers extended in a clean V, matching the approved rock hand perspective and light
""")
EFFECTS = rows("""
debuff|a restrained downward dissolving violet energy wisp with a clear central silhouette
energy_projectile|one compact forward-moving blue energy projectile with a short controlled tail
fire|one isolated orange-red cel-shaded flame burst with a compact readable center
healing|one soft green rising healing spark cluster with a quiet transparent center
ice|one angular pale-blue ice impact cluster with separated crystal tips
impact_physical|one short crisp radial ink impact with white and restrained yellow accents
lightning|one forked electric arc with clean branches and restrained blue-white glow
shield_break|one ring of separated translucent barrier fragments expanding from a clear center
shield_form|one isolated protective energy ring with a stable readable contour
shockwave|one flattened elliptical pressure ring suitable for a ground-level impact
speed_trail|three clean directional cel-shaded motion streaks with no character silhouette
sword_cross|two intersecting clean diagonal sword-light strokes
sword_diagonal|one diagonal cutting arc with a crisp bright edge and a restrained trailing gradient
water|one curved blue water splash with broad coherent shapes and few droplets
wind|one curved pale wind ribbon with a controlled taper and open transparent center
selection_glow|one thin elliptical yellow floor glow with transparent center, no rectangular frame
reward_sparkle|one isolated four-point reward sparkle with a clean small central core
""")

SCENES = {
    "MainScene": "guild tavern hub; six colorful heroes as separately composited reference images, readable account/currency strip at top, restrained navigation at edges, one featured event banner and one dominant fight destination",
    "RosterScene": "character collection; central eight-card portrait grid, compact franchise filters at left, class filters at right, one clear selected card and spacious detail area; acquired heroes stay colorful",
    "CharacterDetailScene": "one large full-body selected hero on the left; ordered progression, stats, equipment and skill information zones on the right; level-up and enhancement actions grouped; readable typography zones",
    "FormationScene": "six tactical hero positions in two rows of three on an unobstructed perspective floor, clear front/back distinction, one selected slot and an orderly replacement drawer",
    "BattleScene": "two teams of six on a continuous stage, crisp HP/SP zones and unobtrusive initiative queue; direct tap actor then highlighted target interaction; no skill-choice popup or attack confirmation dialog",
    "RecruitScene": "four franchise selection banners sharing identical frame, scale and navigation; clear active franchise and a single route into its recruitment pool",
    "RecruitBannerScene": "two clearly separated recruitment pools with large featured hero references, compact pity indicator and aligned free/single/multiple summon action zones",
    "RecruitThemeScene": "a curated list of themed recruitment events with coherent wide banners, clear availability badges and one primary entry action per card",
    "InventoryScene": "tidy item grid, compact category tabs, one focused item and a separate detail/use/sell zone; item count and rarity are engine overlays",
    "EquipmentScene": "selected hero and equipment slots on one side, organized equipment inventory on the other, clearly separated equip and upgrade actions",
    "ShopScene": "a clear product-card grid with isolated item artwork, distinct price zones, refresh and mystery-box actions grouped away from normal purchase actions",
    "BellyMarketScene": "a compact market offer display with benefit, price and claim state visually separated; one available offer emphasized without making every offer flash",
    "ArenaScene": "player competitive summary, a small ordered set of rival cards, remaining attempts area and one clear challenge action for the selected rival",
    "CampaignScene": "layered illustrated adventure map with engine-overlaid route nodes, unmistakable selected stage and compact chapter progression strip",
    "CampaignCutsceneScene": "two opposing hero portrait references, quiet central dramatic background and a large clean dialogue region with unobstructed next affordance",
    "TrialTowerScene": "vertical trial progression with current floor, separate blessing choices and a clear continue/challenge action; current state dominates decorative tower depth",
    "WorldBossScene": "large boss stage above a distinct progress and damage summary area, team formation access and separate attack versus milestone-claim actions",
    "FactionWarScene": "two faction banners, a readable territory/status overview and grouped command actions; no table-like clutter over the illustration",
    "ExploreScene": "illustrated exploration hub with a clear expedition entry, remaining attempts summary and outcome region; one dominant start action",
    "MiningScene": "central interactive ore area with peripheral resource summary and a separate reward/result region; clickable rocks remain distinct from background veins",
    "EventsScene": "organized event agenda with one highlighted current event, consistent remaining-event cards and clear daily availability indicators",
    "EventDiceScene": "player and opponent dice areas, a clean result strip and one large roll action; engine draws all pips and outcome text",
    "EventEggsScene": "three clearly separated reward eggs on a calm stage, small attempts summary and one clean instruction region; no visual promise of reward before result",
    "EventFindPrizeScene": "three equal prize boxes with clear individual selection targets, unobstructed shuffle region and separate final reward display",
    "EventHammerScene": "six separated interactive reward containers, clearly readable hammer/attempt context and a quiet result region",
    "EventHiLoScene": "one large playing card, two equally prominent higher/lower choices and a separate bank action; accumulated reward and streak are readable runtime zones",
    "EventLuckyCatScene": "one central fortune-cat object, a clear single tap interaction and a separate reward reveal area, restrained festival decoration",
    "EventRouletteScene": "one large eight-sector prize wheel, separate pointer, unobstructed reward sector overlay zones and one dominant spin action",
    "EventRpsScene": "three equally readable rock/paper/scissors choices, matching player and opponent reveal positions and a clean result band",
    "EventTreasureScene": "one central treasure chest, readable accumulated-pot area and clearly separated open versus bank choices with calm risk indicators",
    "MonthlyLoginScene": "an orderly monthly reward calendar with one current-day highlight and a single dominant claim action; reward art and counts remain separate",
    "WeeklyLoginScene": "a compact seven-day reward sequence, clear obtained/current/upcoming states and one claim destination; no numerals painted into artwork",
    "QuestsScene": "a readable mission list with restrained category tabs, compact progress areas, reward icons and aligned claim actions",
    "BondsScene": "linked character portrait references with clear active/inactive bond states and a calm explanatory panel; connections do not cross text zones",
    "DisassembleScene": "character selection grid, isolated selected-sacrifice area, clear refund preview and a visually distinct destructive confirmation action",
    "GalleryScene": "art gallery with a consistent thumbnail grid, one large selected artwork and unobtrusive franchise filters",
    "ProfileScene": "large profile/avatar reference, compact account achievements and statistics zones, one clear customization affordance",
    "SettingsScene": "quiet grouped audio/display controls with ample spacing, consistent toggles/sliders and no decorative artwork competing with labels",
    "LoginScene": "an inviting original adventure illustration, an empty title zone and a compact unobstructed server/account entry panel",
    "ChatScene": "readable conversation history on a quiet surface, clear author/message separation and a generous input/send area; no baked sample personal messages",
    "FriendsScene": "clean friend list with recognizable avatars, clearly separated online states and grouped local social actions",
    "GuildScene": "guild identity banner, member summary, distinct donation/activity blocks and a clear route to guild management",
    "MailScene": "two-level mailbox layout with readable message list and separate reward attachment/claim region",
    "RankingScene": "ordered ranking rows with consistent avatar, identity and score zones; top positions emphasized with restraint rather than oversized ornaments",
    "ModesScene": "a few large illustrated mode choices with consistent cut-corner framing, distinct silhouettes and obvious primary navigation",
    "PlayScene": "legacy gameplay surface treated as an optional archival concept only; keep a simple stage, minimal HUD and back destination; do not introduce a new production game mode",
    "BattleReportOverlay": "victory/defeat report overlay with two teams of six, readable damage contribution bars, compact rewards and one explicit continue action; no timed automatic dismissal",
}

def load_catalogs():
    sys.path.insert(0, str(ROOT / "tools"))
    from validate_game import lua_require, new_runtime
    lua = new_runtime()
    roster = lua_require(lua, "app.characters.CharacterRegistry").roster()
    characters = [{key: c[key] for key in (
        "id", "name", "anime", "baseCharacter", "skinTheme", "rarityName", "charType", "fullbody", "portrait"
    )} for _, c in roster.items()]
    items = [{key: item[key] for key in ("key", "name", "img", "category", "rarity")}
             for _, item in lua_require(lua, "app.items").items()]
    themes = [{key: item[key] for key in ("key", "label", "subtitle", "background")}
              for _, item in lua_require(lua, "app.data.RecruitThemeData").banners.items()]
    effects = lua_require(lua, "app.logic.Effects").KEYWORDS
    statuses = {key: {"label": value["label"], "polarity": "semantic"} for key, value in effects.items()}
    source = (ROOT / "cliente/src/app/characters/CharacterStatusCatalog.lua").read_text(encoding="utf-8-sig")
    for key, label, polarity in re.findall(r'(\w+)\s*=\s*\{\s*label="([^"]+)"[^\n]*?polarity="([^"]+)"', source):
        statuses[key] = {"label": label, "polarity": polarity}
    return sorted(characters, key=lambda c: c["id"]), items, themes, statuses

def build_jobs(characters, items, themes, statuses):
    jobs = []

    def add(id, title, kind, subject, batch, *, optional=False, refs=None, depends=None, note=""):
        width, height, alpha, spec = SPECS[kind]
        dependencies = list(depends) if depends is not None else ["PILOTO_ESTILO", PILOT_FOR.get(kind, "PILOTO_ESTILO")]
        dependencies = list(dict.fromkeys(dependencies))
        references = [{"role": ROLE_FOR[d], "file": f"referencias_aprovadas/{ROLE_FOR[d]}.png", "state": "pendente_aprovacao"}
                      for d in dependencies if d in ROLE_FOR]
        references.extend(refs or [])
        ref_text = "; ".join(f'{r["role"]}: attach {r["file"]}' for r in references)
        style = STYLE
        if kind == "board":
            style = style.replace("This is one individual deliverable, not a collage of production assets.",
                                  "For this exploratory style board only, arrange the requested unlabeled examples together; this exception does not apply to production assets.")
        prompt = f"{style}\n\nSPECIFIC ASSET: {subject}.\n\nTECHNICAL: {width}x{height}. {spec}"
        if alpha:
            prompt += " Preserve real alpha transparency if this service supports it; never paint a checkerboard."
        if ref_text:
            prompt += f"\n\nREFERENCES TO ATTACH: {ref_text}. Paths identify attachments; do not try to access a local drive from a cloud service."
        prompt += f"\n\n{AVOID}"
        if note:
            prompt += "\n\nADDITIONAL CONSTRAINT: " + note
        jobs.append({"id": id, "title": title, "kind": kind, "batch": batch, "optional": optional,
                     "width": width, "height": height, "alpha_requested": alpha,
                     "output": f"outputs/{batch}/{id}_v1.png", "depends_on": dependencies,
                     "references": references, "prompt": prompt, "avoid": AVOID,
                     "review_status": "PENDENTE_GERACAO", "note": note})

    add("PILOTO_ESTILO", "Prancha de linguagem visual", "board",
        "an unlabeled art-direction exploration board with one small environment, one portrait-card frame, one isolated silver coin, one primary button and a narrow color-swatch strip; show a single coherent rendering language and ample whitespace; the multiple examples are intentional only for this style board",
        "00_pilotos", depends=[])
    add("PILOTO_PAINEL", "Painel mestre", "panel",
        "one clean graphite and white editorial panel with a restrained yellow corner accent, short cut corners and one controlled offset shadow; no repeated nested borders",
        "00_pilotos", depends=["PILOTO_ESTILO"])
    add("PILOTO_ICONE", "Ícone mestre de objeto", "item",
        "one thick silver reward coin with an original angular sun emblem, crisp separated facets, upper-left lighting and restrained warm rim light",
        "00_pilotos", depends=["PILOTO_ESTILO"])
    add("PILOTO_NAVEGACAO", "Ícone mestre de navegação", "icon",
        "one compact adventure-backpack navigation pictogram, front-facing, flat graphite and white geometry with one small yellow accent; consistent bold stroke and clearly separated negative space; no illustrated three-quarter inventory object",
        "00_pilotos", depends=["PILOTO_ESTILO"])
    add("PILOTO_CENARIO", "Cenário mestre", "background", BACKGROUNDS[0][1],
        "00_pilotos", depends=["PILOTO_ESTILO"])
    add("PILOTO_COLECAO", "Conceito mestre da coleção", "screen", SCENES["RosterScene"],
        "00_pilotos", depends=["PILOTO_ESTILO", "PILOTO_PAINEL", "PILOTO_ICONE", "PILOTO_NAVEGACAO", "PILOTO_CENARIO"],
        note="Use only abstract portrait placeholders in this layout test; character identity is not being redesigned here.")

    panels = rows("""
primary|one neutral primary content panel with a white readable face, graphite rim and a restrained yellow cut-corner accent
secondary|one quiet graphite secondary content panel with a slate-blue inner surface and thin clean separator
modal|one centered confirmation or reward popup container with a broad clean content area, restrained shadow and separate empty footer area
tooltip|one compact readable tooltip bubble with a short unambiguous pointer and no text
topbar|one long shallow graphite header strip with a quiet account/title zone and a small angular yellow accent
footer|one long shallow navigation dock with separated empty icon positions and a restrained active-destination underline region
toast|one compact horizontal feedback container with a clean left symbol zone and a wide empty message zone
banner_frame|one wide front-facing editorial banner frame with a transparent illustration window and uncluttered bottom caption zone
pity_track|one empty horizontal progress-bar track with crisp ends, no fill, numbers, ornament or text
hp_track|one compact empty health-bar track with a dark readable interior, no fill, numbers or character portrait
resource_track|one compact empty SP/charge track visually distinct from health by shape and end-cap, no fill or text
result|one reward report container with a broad clean central area and separate empty reward and continue zones
""")
    for key, subject in panels:
        add("UI_PANEL_" + key.upper(), "Painel " + key, "panel", subject, "01_componentes")
    for key, subject in rows("""
star_full|one clean solid five-point progression star with a controlled warm yellow face
star_empty|one clean hollow five-point progression-star outline matching the approved full star geometry
notification|one small solid round notification badge with no numeral or writing
target_arrow|one compact downward angular target-selection arrow with a clean yellow face and strong dark edge
stage_node|one clean circular campaign-stage medallion with an empty center and no number
rarity_white|one thin silver-white corner bracket set for a neutral common card; no card, portrait, stars or text
rarity_green|one thin green corner bracket set matching the approved common-card bracket geometry; no card, portrait, stars or text
rarity_blue|one thin blue corner bracket set matching the approved common-card bracket geometry; no card, portrait, stars or text
rarity_purple|one thin purple corner bracket set matching the approved common-card bracket geometry; restrained light rim; no card, portrait, stars or text
toggle_knob|one clean circular slider/toggle knob with a white face, graphite edge and restrained short shadow
"""):
        depends = None
        references = []
        base = "UI_MARKER_RARITY_WHITE" if key.startswith("rarity_") and key != "rarity_white" else (
            "UI_MARKER_STAR_FULL" if key == "star_empty" else None)
        if base:
            depends = ["PILOTO_ESTILO", "PILOTO_NAVEGACAO", base]
            references = [{"role": "APPROVED_MARKER_GEOMETRY", "file": f"aprovados/{base}.png", "state": "pendente_aprovacao"}]
        add("UI_MARKER_" + key.upper(), "Marcador " + key, "icon", subject, "01_componentes", refs=references, depends=depends)
    for key, subject in rows("""
portrait|one clean portrait-card frame, transparent large portrait window, separate empty name strip and small reserved rarity/star positions
item|one square inventory-slot frame represented within a portrait canvas, large transparent object window and empty lower-right count zone; no object
equipment|one restrained equipment-card frame with transparent center and distinct empty upgrade-marker corner
reward|one reward-reveal card frame with transparent center and a restrained angular light rim; no reward or text
"""):
        add("UI_CARD_" + key.upper(), "Card " + key, "card", subject, "01_componentes")
    for family, description in rows("""
primary|yellow primary action surface, graphite edge and one short cut corner
secondary|quiet white secondary action surface, graphite edge and restrained slate accent
danger|red destructive action surface, crisp graphite edge and a broad clean label zone
tab|compact slate category tab with a readable empty content zone
"""):
        normal = "UI_BUTTON_" + family.upper() + "_NORMAL"
        add(normal, "Botão " + family + " normal", "button", description, "01_componentes")
        for state, change in rows("""
pressed|reduce shadow depth and apply a small coherent downward inset; preserve outer silhouette and canvas registration
selected|add one restrained yellow active-edge indicator and increase face separation; preserve outer silhouette and canvas registration
disabled|reduce saturation and contrast while retaining a legible silhouette; no lock or text; preserve outer silhouette and canvas registration
"""):
            add("UI_BUTTON_" + family.upper() + "_" + state.upper(), "Botão " + family + " " + state,
                "button", description + "; derive this variant from the attached approved normal button: " + change,
                "01_componentes", depends=["PILOTO_ESTILO", "PILOTO_PAINEL", normal],
                refs=[{"role": "APPROVED_NORMAL_BUTTON", "file": f"aprovados/{normal}.png", "state": "pendente_aprovacao"}])

    for prefix, title, group in (("NAV", "Navegação", NAVIGATION), ("CLASS", "Classe/atributo", CLASSES)):
        for key, symbol in group:
            add(prefix + "_" + key.upper(), title + " " + key, "icon",
                symbol + "; flat editorial symbol with consistent stroke width, front-facing and no circular background plate", "02_icones")
    for key, symbol in RESOURCES:
        add("RESOURCE_" + key.upper(), "Recurso " + key, "item", symbol, "02_icones")
    for key, symbol in rows("""
basic|one clean short impact slash with a compact central contact spark
charged|two converging charge arcs around a small concentrated energy core
ultimate|one large contained energy starburst with a strong readable center
passive|one stable protective aura ring around a small calm crest
"""):
        add("SKILL_FAMILY_" + key.upper(), "Ícone genérico de habilidade " + key, "icon",
            symbol + "; one generic skill-information pictogram for the character detail sheet, not a hero-specific ability illustration",
            "02_icones", note="Generic fallback family only. Preserve current per-character skill artwork unless separately commissioned; do not add an attack-choice popup or change action rules.")
    for key, data in sorted(statuses.items()):
        label, polarity = data["label"], data["polarity"]
        symbol = status_symbol(key, label)
        add("STATUS_" + key.upper(), "Estado " + label, "icon",
            f"one clear status emblem: {symbol}; expresses {label} ({key}); semantic polarity {polarity}; use silhouette and a small semantic-color accent without letters or numerical counters",
            "02_icones", note="This icon identifies an existing status only; do not introduce a new rule, effect strength or rarity.")
    for key, subject in BACKGROUNDS:
        add("BG_" + key.upper(), "Fundo " + key, "background", subject, "03_fundos_banners")
    for key, subject in rows("""
one_piece|an original adventurous sea-and-harbor illustration, wind-shaped clouds and warm sunlight; focus on the right third, quiet slate-blue left half; no franchise logo, named hero or ship copied from an existing game
naruto|an original stylized mountain training village and autumn leaves, controlled warm accents; focus on the right third, quiet left half; no franchise logo or unreferenced named hero
dragon_ball|an original high-energy rocky training landscape with floating dust and a compact distant energy glow; focus right, quiet left; no franchise logo or unreferenced named hero
jujutsu_kaisen|an original atmospheric urban shrine at dusk with restrained violet energy accents; focus right, quiet left; no franchise logo or unreferenced named hero
"""):
        add("BANNER_" + key.upper(), "Banner franquia " + key, "banner", subject, "03_fundos_banners")
    for theme in themes:
        add("BANNER_THEME_" + theme["key"].upper(), "Banner temático " + theme["label"], "banner",
            f"one original environmental illustration for the event theme '{theme['label']}': {theme['subtitle']}; keep the central-left half quiet and concentrate themed environmental props on the right; no named heroes or title text",
            "03_fundos_banners")
    for key, subject in EVENT_OBJECTS:
        refs, depends = [], None
        base = {"egg_open": "EVENT_EGG_CLOSED", "prize_box_open": "EVENT_PRIZE_BOX_CLOSED",
                "rps_paper": "EVENT_RPS_ROCK", "rps_scissors": "EVENT_RPS_ROCK"}.get(key)
        if base:
            depends = ["PILOTO_ESTILO", "PILOTO_ICONE", base]
            refs = [{"role": "APPROVED_BASE_OBJECT", "file": f"aprovados/{base}.png", "state": "pendente_aprovacao"}]
        add("EVENT_" + key.upper(), "Objeto de evento " + key, "prop", subject, "04_eventos_efeitos", refs=refs, depends=depends)
    for key, subject in EFFECTS:
        add("FX_" + key.upper(), "Camada estática " + key, "effect", subject, "04_eventos_efeitos")
    for scene, subject in SCENES.items():
        add("SCREEN_" + scene.upper(), "Conceito " + scene, "screen", subject, "05_conceitos_telas",
            optional=scene == "PlayScene", refs=[], note="Reuse approved component geometry and icon family. If no character reference is attached, use abstract portrait placeholders instead of inventing franchise heroes. This is a layout concept; text, bars, portraits and hitboxes remain separate implementation layers.")
    for item in items:
        add("ITEM_" + item["key"].upper(), item["name"], "item",
            f"reillustrate the exact object in the attached IDENTITY_ITEM reference; catalog key {item['key']}, name '{item['name']}', category '{item['category']}'; preserve its object identity and characteristic silhouette while matching the approved icon finish; existing rarity '{item['rarity']}' is metadata, not a painted frame",
            "06_itens_opcionais", optional=True,
            refs=[{"role": "IDENTITY_ITEM", "file": "referencias_identidade/" + item["img"], "state": "existente"}])
    for c in characters:
        character_id = "CHAR_" + str(c["id"])
        add(character_id, c["name"], "character",
            f"reillustrate the exact attached IDENTITY_CHARACTER as {c['name']} from {c['anime']}; preserve facial identity, hairstyle, body proportions, costume, recognizable props and skin theme '{c['skinTheme'] or 'original'}'; calm ready pose, full body visible, no changes to age or outfit; harmonize contour and cel shading with the approved style",
            "07_personagens_opcionais", optional=True,
            refs=[{"role": "IDENTITY_CHARACTER", "file": "referencias_identidade/" + c["fullbody"], "state": "existente"}],
            note="Optional new illustration only. Do not treat it as a drop-in replacement for current rigged/animated assets; retain the original game ID.")
        add("PORTRAIT_" + str(c["id"]), "Retrato " + c["name"], "portrait",
            f"create one close portrait of {c['name']} from the attached APPROVED_FULLBODY; maintain exactly the same face, hairstyle, skin theme and outfit; face occupies a readable upper-center area, shoulders visible, restrained three-quarter orientation",
            "07_personagens_opcionais", optional=True, depends=["PILOTO_ESTILO", character_id],
            refs=[{"role": "APPROVED_FULLBODY", "file": f"aprovados/{character_id}.png", "state": "pendente_aprovacao"}])
    return jobs

def status_symbol(key, label):
    specific = {
        "stun": "a small head silhouette with two separated orbiting sparks", "silence": "a speech bubble crossed by one broad diagonal stroke",
        "control": "a wrist enclosed by a clear binding loop", "burn": "one compact flame", "poison": "one toxic droplet above a small skull-shaped cutout",
        "bleed": "one crimson droplet intersected by a short slash", "heal": "two cupped hands beneath a healing spark", "shield": "one broad protective shield",
        "rage": "one clenched fist inside a short upward energy arc", "buff": "one rising chevron above a clean medallion", "debuff": "one falling chevron beneath a cracked medallion",
        "crit": "a sharp starburst inside a precise reticle", "combo": "two linked clean impact sparks", "confused": "two opposing curved arrows around a small head silhouette",
        "debt": "one sealed contract medallion linked to a coin", "contract": "one folded contract bound by a clean ribbon", "devilContract": "one sealed contract with a small horn-shaped clasp",
        "temperature": "one thermometer-shaped vessel with a small heat spark and no scale markings", "amaterasu": "one black-violet flame with a clear rim",
        "healBlock": "a healing hand emblem interrupted by a broad diagonal bar", "healDown": "a healing hand emblem with one small downward chevron",
        "shieldDown": "a shield with a single downward chevron", "damageBuff": "a sword edge and one upward chevron", "damageDown": "a sword edge and one downward chevron",
        "guardianWall": "two adjacent shield plates forming a short wall", "guardianFortress": "one broad fortress gate inside a shield contour",
        "guardianBasic": "one small shield protecting a second smaller circle", "plates": "three overlapping armor plates", "warMachine": "a heavy armored shoulder plate with a small energy vent",
        "bluePressure": "a blue energy core enclosed by two inward pressure arcs", "blueTaunt": "a proud upright crest with two outward attention rays",
        "dodgeNext": "a clean evasive motion arc around a small figure", "counterGuard": "a shield and one returning curved arrow", "teamCounter": "two shields and one returning curved arrow",
        "meditate": "a seated calm silhouette above a small energy pool", "stealHealing": "a healing droplet pulled across a short curved siphon arc",
        "parasol": "one small open beach parasol", "shrine": "one compact shrine gate with a short dark energy edge", "homework": "a blank open exercise book and a small angular reminder badge",
        "giftTrap": "a closed gift with a short concealed fuse", "parasite": "one curled tendril attached to a small host medallion", "clones": "two overlapping identical head silhouettes",
        "gear2": "one compact steam curl above a rising energy core", "loot": "one small open pouch holding two simple gem silhouettes", "undying": "a resilient heart above a small rekindling flame",
        "ssjForm": "a rising golden energy silhouette with no face", "sageMode": "a calm energy core between two leaf-shaped strokes", "fury": "a sharp clenched-fist crest",
        "amplifyBuff": "one broad upward chevron reflected by a second smaller upward chevron",
        "basicOnly": "one plain short sword inside a clear circular boundary, without energy rays",
        "berserk": "one jagged cracked armor crest behind a clenched fist",
        "borrowedBody": "two offset upper-torso silhouettes joined by a curved transfer arrow",
        "cityBoost": "one compact city skyline beneath a broad upward arc",
        "cityBoss": "one compact city skyline beneath a small crown-shaped crest",
        "concentrate": "three narrow inward-pointing rays converging on one bright energy core",
        "congelado": "one angular ice crystal enclosing a tiny motionless silhouette",
        "deathWard": "one heart enclosed by an uninterrupted protective outer ring",
        "debtForced": "one coin-shaped seal caught by a short hooked collection chain",
        "disguised": "one simple half-face disguise mask with a clear eye opening",
        "dodges": "one open eye above two flowing evasive motion curves",
        "ember": "one compact glowing coal with a single small upward spark",
        "estatica": "two short branching electrical arcs suspended on opposite sides of one small core",
        "exhausted": "one slumped shoulder silhouette beneath a short downward fading energy trail",
        "frankyRebuild": "one spare shield plate tucked behind a second shield with a small returning arrow",
        "graceMark": "one precise four-point marking sigil inside a thin open reticle",
        "hate": "one inward jagged dark-red flame bound inside a narrow angular crest",
        "hateMark": "one sharp target reticle with a small dark-red flame at its center",
        "hype": "one upward celebratory spark above two outward energetic arcs",
        "invertBuff": "one upward chevron turning into a downward chevron along a curved reversing arrow",
        "knockdown": "one small fallen silhouette beside a short ground-impact stroke",
        "mahoraga": "one original clean eight-spoke adaptation wheel with a small shifting outer segment",
        "moons": "three clean crescent moon silhouettes in a short ascending arc",
        "noResource": "one hollow energy core interrupted by a broad diagonal bar",
        "pacified": "one lowered sword wrapped by a small calm leaf-shaped arc",
        "phased": "one simple silhouette partly passing through a narrow oval dimensional gate",
        "sage": "one small natural energy core held between two broad leaves",
        "shadows": "two layered dark-violet silhouette wisps rising from a shallow shadow pool",
        "soaked": "one broad water droplet enclosing a tiny silhouette and two small side droplets",
        "spGainDown": "one rising energy droplet interrupted by a short downward chevron",
        "susanoo": "one angular spectral armored shoulder and helmet crest, no face or full character",
        "ultTax": "one large ultimate-energy spark tethered to a small closed coin-shaped seal",
        "visions": "one open eye above two separated future-path arcs",
        "weakenIncoming": "one bent incoming sword stroke losing energy before a clean shield edge",
        "wetMark": "one small water droplet centered in a thin open target reticle",
    }
    if key not in specific:
        raise ValueError(f"Estado sem simbolo concreto definido: {key} ({label})")
    return specific[key]

def validate_jobs(jobs):
    by_id = {j["id"]: j for j in jobs}
    assert len(by_id) == len(jobs), "IDs duplicados"
    resolved, visiting = set(), set()
    def visit(id):
        assert id not in visiting, f"Dependencia ciclica: {id}"
        if id in resolved:
            return
        visiting.add(id)
        for parent in by_id[id]["depends_on"]:
            assert parent in by_id, f"Dependencia ausente: {parent}"
            visit(parent)
        visiting.remove(id)
        resolved.add(id)
    for job in jobs:
        assert re.fullmatch(r"[A-Z0-9_]+", job["id"]), job["id"]
        assert len(job["prompt"]) > 700
        visit(job["id"])
        for ref in job["references"]:
            if ref["state"] == "existente":
                relative = Path(ref["file"]).relative_to("referencias_identidade")
                source = (HUD / relative).resolve()
                assert source.is_relative_to(HUD.resolve()) and source.is_file(), str(source)
    expected = {p.stem for p in (ROOT / "cliente/src/app/views").glob("*Scene.lua")}
    assert set(SCENES) == expected | {"BattleReportOverlay"}, sorted(expected - set(SCENES))

def text_job(job):
    refs = "\n".join(f"- {r['role']}: {r['file']} [{r['state']}]" for r in job["references"]) or "Nenhuma; piloto inicial."
    return (f"{'=' * 76}\nID: {job['id']}\nNOME: {job['title']}\nLOTE: {job['batch']}\n"
            f"OPCIONAL: {'SIM' if job['optional'] else 'NAO'}\nSAIDA FUTURA: {job['output']}\n"
            f"DEPENDENCIAS: {', '.join(job['depends_on']) or 'nenhuma'}\nREFERENCIAS A ANEXAR:\n{refs}\n\n"
            f"COPIAR O PROMPT ABAIXO:\n\n{job['prompt']}\n\nFIM DO PROMPT {job['id']}\n\n")

def write_text(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8-sig")

def export(output, jobs, characters, items):
    output = output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    manifest_path = output / "manifest_pacote.json"
    if manifest_path.exists():
        assert json.loads(manifest_path.read_text(encoding="utf-8"))["version"] == VERSION
    counts = Counter(j["batch"] for j in jobs)
    metadata = {"version": VERSION, "state": "ESPECIFICACOES_SEM_IMAGENS_NOVAS", "jobs": len(jobs),
                "main_jobs": sum(not j["optional"] for j in jobs), "optional_jobs": sum(j["optional"] for j in jobs),
                "batches": dict(counts), "characters": len(characters), "items": len(items)}
    manifest_path.write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    bible = (ROOT / "docs/arte_ia/BIBLIA_VISUAL_V1.md").read_text(encoding="utf-8-sig")
    write_text(output / "01_BIBLIA_VISUAL.txt", bible)
    write_text(output / "02_PROMPT_MESTRE.txt", STYLE + "\n\n" + AVOID + "\n\nCada prompt individual ja contem este bloco; nao e necessario colar duas vezes.\n")
    for batch in counts:
        batch_jobs = [j for j in jobs if j["batch"] == batch]
        write_text(output / "lotes" / (batch + ".txt"), "".join(text_job(j) for j in batch_jobs))
    write_text(output / "03_TODOS_PROMPTS_INTERFACE.txt", "".join(text_job(j) for j in jobs if not j["optional"]))
    write_text(output / "04_TODOS_PROMPTS_OPCIONAIS.txt", "".join(text_job(j) for j in jobs if j["optional"]))
    with (output / "05_FILA_PORTATIL.jsonl").open("w", encoding="utf-8") as file:
        for job in jobs:
            file.write(json.dumps(job, ensure_ascii=False) + "\n")
    fields = ["id", "title", "batch", "kind", "optional", "width", "height", "alpha_requested", "output", "depends_on", "reference_files", "review_status", "provider", "model_version", "workflow", "seed", "reference_settings", "job_id", "review_notes"]
    with (output / "06_CONTROLE_GERACAO.csv").open("w", encoding="utf-8-sig", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=fields)
        writer.writeheader()
        for job in jobs:
            row = {key: job.get(key, "") for key in fields}
            row["depends_on"] = ";".join(job["depends_on"])
            row["reference_files"] = ";".join(r["file"] for r in job["references"])
            writer.writerow(row)
    (output / "inventario_origem.json").write_text(json.dumps({"characters": characters, "items": items}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    copied = {}
    for job in jobs:
        for ref in job["references"]:
            if ref["state"] != "existente" or ref["file"] in copied:
                continue
            relative = Path(ref["file"]).relative_to("referencias_identidade")
            source = (HUD / relative).resolve()
            target = (output / ref["file"]).resolve()
            assert target.is_relative_to(output)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
            copied[ref["file"]] = hashlib.sha256(target.read_bytes()).hexdigest()
    (output / "hashes_referencias.json").write_text(json.dumps(copied, indent=2) + "\n", encoding="utf-8")
    write_text(output / "referencias_aprovadas/LEIA_ME.txt", "Estas referencias ainda nao existem. Gere os pilotos, escolha os resultados e salve aqui os PNGs aprovados com os nomes REF_STYLE_APPROVED, REF_PANEL_APPROVED, REF_ICON_APPROVED, REF_NAV_APPROVED, REF_BG_APPROVED e REF_ROSTER_APPROVED. Nao confunda os arquivos existentes de identidade com uma aprovacao nova de estilo.\n")
    write_text(output / "aprovados/LEIA_ME.txt", "Salve aqui os resultados aprovados que serao referencia de variantes e retratos, usando o ID do job como nome do PNG. Os prompts de variante dependem do arquivo-base aprovado.\n")
    guide = guide_text(metadata)
    write_text(output / "00_COMECE_AQUI.txt", guide)
    write_text(output / "07_EXEMPLO_LOTE_E_MODELOS.txt", adapter_text())
    # Verify the exported specifications and copied inputs before packaging.
    reread = [json.loads(line) for line in (output / "05_FILA_PORTATIL.jsonl").read_text(encoding="utf-8").splitlines()]
    validate_jobs(reread)
    assert len(reread) == len(jobs)
    assert all((output / name).is_file() for name in copied)
    archive = output.with_suffix(".zip")
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for path in sorted(output.rglob("*")):
            if path.is_file():
                z.write(path, Path(output.name) / path.relative_to(output))
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None, "ZIP corrompido"
    return metadata | {"copied_reference_files": len(copied), "archive": str(archive), "archive_mb": round(archive.stat().st_size / 1024**2, 1)}

def guide_text(meta):
    return f"""PACOTE DE PROMPTS — ANIME EDITORIAL COLORIDO — {VERSION}

Este pacote tem {meta['jobs']} especificacoes individuais, sendo {meta['main_jobs']}
principais e {meta['optional_jobs']} opcionais. Nenhuma imagem nova foi gerada.
A biblia e uma proposta para piloto, nao uma direcao artisticamente aprovada.

COMECE ASSIM
1. Leia 01_BIBLIA_VISUAL.txt. Os prompts individuais ja repetem o estilo mestre.
2. Abra lotes/00_pilotos.txt. Gere PILOTO_ESTILO e escolha a linguagem visual.
3. Anexe a imagem escolhida nos pilotos de painel, objeto, navegacao e cenario. Escolha as
   referencias e use-as no piloto da colecao. Nao gere o restante antes disso.
4. Salve as seis referencias escolhidas em referencias_aprovadas/ usando os
   nomes indicados. Os nomes sao papeis futuros; esses PNGs nao vieram prontos.
5. Gere os outros lotes por familia, sempre anexando as referencias solicitadas.
   Uma linha do JSONL ou um bloco TXT equivale a uma imagem/um job separado.
6. Antes de gerar uma variante, anexe a peca-base aprovada em aprovados/.
7. Revise silhueta, margens, cores, alfa e leitura pequena. Preencha o CSV.

ARQUIVOS
00_COMECE_AQUI.txt: este guia.
01_BIBLIA_VISUAL.txt: direcao, especificacoes, ordem e criterios de aceite.
02_PROMPT_MESTRE.txt: referencia do bloco comum ja incluido em cada prompt.
03_TODOS_PROMPTS_INTERFACE.txt: prompts principais completos para copiar.
04_TODOS_PROMPTS_OPCIONAIS.txt: itens, personagens, retratos e tela legada.
05_FILA_PORTATIL.jsonl: especificacoes estruturadas, uma por linha.
06_CONTROLE_GERACAO.csv: planilha de dependencias, configuracoes e revisao.
07_EXEMPLO_LOTE_E_MODELOS.txt: como adaptar ao gerador escolhido.
lotes/: os mesmos prompts separados em familias e ordem de producao.
referencias_identidade/: copias exatas de entradas do acervo para itens e
personagens opcionais. Servem para preservar identidade, nao para aprovar estilo.
inventario_origem.json: IDs e nomes dos catalogos lidos integralmente.
hashes_referencias.json: SHA256 das copias, para conferir integridade.

COMO COPIAR
Copie apenas o texto entre COPIAR O PROMPT ABAIXO e FIM DO PROMPT de um job.
Anexe os arquivos listados em REFERENCIAS A ANEXAR. As instrucoes estao em
portugues e os prompts de imagem em ingles. Os caminhos sao nomes de anexos;
nenhuma IA online consegue ler seu disco A: apenas porque o caminho foi colado.

PRINCIPAL X OPCIONAL
O escopo principal e a interface. Nao e necessario refazer as {meta['characters']}
artes de personagens nem os {meta['items']} itens para iniciar o redesign.
Essas expansoes foram preparadas separadamente para nao substituir o acervo.
Retratos novos dependem da escolha do corpo correspondente. Nao iniciar as
animacoes com base em uma ilustracao isolada; rig e alinhamento sao outra etapa.

GERAR TUDO DE UMA VEZ
Preparar todos os prompts de uma vez ajuda a planejar. Gerar todos os arquivos
sem piloto nao garante estilo. A fila deve respeitar depends_on e referencias.
Se o servico oferece batch, cada registro vira um job independente; a forma
exata de submissao depende da API ou ferramenta escolhida. JSONL nao e uma
chamada universal. Gerar tudo numa unica prancha reduz controle e resolucao.

ORIGEM
Uso pessoal/estudo. Referencias e nomes de franquias continuam identificados.
O pacote nao concede direitos sobre franquias e nao e uma entrega comercial
aprovada. Nenhum arquivo foi enviado a outra IA, e o jogo nao foi aberto.

FONTES INTERNAS
REGRAS_DO_PROJETO.md; DIRECAO_VISUAL_HIFI_RUSH_2026-07-12.md;
DIRECAO_VISUAL_COLORIDA_2026-08-01.md; CharacterRegistry; items;
RecruitThemeData; CharacterStatusCatalog; Effects; lista real das cenas.
Catalogos lidos integralmente. Imagens inspecionadas por amostragem, nao uma
auditoria visual de cada personagem/item. O aceite pertence a revisao humana.
"""

def adapter_text():
    return """EXEMPLO CONCRETO: UMA FAMILIA DE BOTOES

1. Gere PILOTO_ESTILO e PILOTO_PAINEL; escolha e anexe as referencias aprovadas.
2. Gere UI_BUTTON_PRIMARY_NORMAL. Salve a escolha como
   aprovados/UI_BUTTON_PRIMARY_NORMAL.png.
3. Gere UI_BUTTON_PRIMARY_PRESSED com a imagem normal anexada. Altere apenas
   sombra/inset; o canvas, silhueta e margens precisam continuar alinhados.
4. Gere SELECTED e DISABLED a partir da mesma peca normal, nao de descricoes
   soltas. Confira as quatro lado a lado, incluindo o tamanho final de uso.
5. O texto do botao sera desenhado no Cocos. O PNG contem somente sua base.

COM UMA IA DE IMAGENS POR CONVERSA
Cole um prompt por solicitacao, anexe referencias de estilo e de identidade
quando pedidas e selecione a proporcao/formato que a interface oferecer.
Se a conversa perder contexto, reanexe as referencias. Dizer 'mesmo estilo'
sem anexar a imagem certa pode produzir resultados diferentes.

COM UM FLUXO LOCAL OU SERVICO QUE ACEITE FILA
Mantenha o mesmo modelo/versao, fluxo, resolucao por familia e referencias.
Registre seed e forca de referencia apenas se esses controles existirem.
A mesma seed nao e uma garantia de estilo; ela nao substitui referencias.
Importe/adapte os campos prompt, width, height e references ao formato real
do seu fluxo. Nao envie review_status, output ou depends_on como parametros
de uma API que nao os aceite; eles sao metadados deste pacote.

PSEUDOFLUXO, NAO CODIGO DE UMA API ESPECIFICA
Para cada job com todas as dependencias aprovadas:
  anexar as referencias exigidas;
  usar o mesmo preset aprovado da familia;
  gerar uma imagem com o prompt completo;
  salvar o resultado com o ID e uma versao;
  revisar e registrar o resultado;
  so liberar dependentes depois de escolher a peca-base.

TRANSPARENCIA E TAMANHO
Pedir RGBA nao cria suporte de alfa no servico. Se o resultado vier com fundo
achatado ou tamanho diferente, registrar acabamento pendente. Nunca tratar
um tabuleiro xadrez desenhado como transparencia verdadeira.

MODELO E CUSTOS
Nenhum fornecedor, conta, versao de modelo, API ou custo foi escolhido.
Nao houve geracao de imagens. Escolher o servico depois permite preparar uma
fila no formato correto sem reescrever a biblia nem os assuntos dos prompts.
"""

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    characters, items, themes, statuses = load_catalogs()
    jobs = build_jobs(characters, items, themes, statuses)
    validate_jobs(jobs)
    result = export(args.output, jobs, characters, items)
    print(json.dumps(result, ensure_ascii=False, indent=2))

if __name__ == "__main__":
    main()
