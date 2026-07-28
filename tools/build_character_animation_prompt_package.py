#!/usr/bin/env python3
"""Build the complete character animation prompt and reference package."""

from __future__ import annotations

import csv
import re
import shutil
import sys
import unicodedata
from collections import Counter
from pathlib import Path

from PIL import Image


PROJECT = Path(__file__).parents[1]
TOOLS = PROJECT / "tools"
RES = PROJECT / "cliente" / "res"
HUD = RES / "hud"
OUTPUT = Path(r"A:\Projetos\gacha-materiais\animacoes_personagens_pacote_2026-07-17")
FILES_PER_PAGE = 24

sys.path.insert(0, str(TOOLS))
from animation_prompt_plans import EXISTING_ANIMATION_PLANS, REQUESTED_PLANS  # noqa: E402
from validate_game import lua_require, new_runtime  # noqa: E402


GROUP_REQUESTED = "01_PROMPTS_PERSONAGENS_SELECIONADOS"
GROUP_EXISTING = "02_PROMPTS_PERSONAGENS_JA_ANIMADOS"
GROUP_AI_REMAINING = "03_IA_AINDA_NAO_SELECIONADOS"
GROUP_REVERSED = "04_PERSONAGENS_ENGENHARIA_REVERSA"
GROUP_SUGGESTIONS = "05_SUGESTOES_OUTRAS_ANIMACOES"

ACTION_META = {
    "basic": {
        "label": "ATAQUE BASICO",
        "prefix": "01_ATK_BASICO",
        "purpose": "A readable, fast normal attack for repeated use in turn-based combat.",
        "frames": [
            "Frame 1: exact reference combat stance, full body and all accessories visible.",
            "Frame 2: short anticipation that clearly shows where force will come from.",
            "Frame 3: attack begins; silhouette and direction are unmistakable.",
            "Frame 4: attack reaches roughly seventy percent extension or travel.",
            "Frame 5: peak contact or projectile release, with the clearest impact silhouette.",
            "Frame 6: controlled follow-through that can return to frame 1 without a visual jump.",
        ],
    },
    "charged": {
        "label": "ATAQUE CARREGADO",
        "prefix": "02_ATK_CARREGADO",
        "purpose": "A stronger automatic charged attack, visibly more powerful than the basic attack.",
        "frames": [
            "Frame 1: exact reference stance and a clear charged-attack tell.",
            "Frame 2: energy, weapon or body force gathers without changing the character design.",
            "Frame 3: strongest anticipation pose, with readable weight and anatomy.",
            "Frame 4: rapid launch, advance or release toward the offscreen target.",
            "Frame 5: maximum charged impact and effect, fully contained inside the cell.",
            "Frame 6: strong recovery pose that preserves identity and returns cleanly to idle.",
        ],
    },
    "hud": {
        "label": "POSE ANIMADA HUD MAIN",
        "prefix": "03_HUD_MAIN",
        "purpose": "A seamless personality idle for the main HUD, replacing the cheap scale-and-bob breathing loop.",
        "frames": [
            "Frame 1: exact reference pose, neutral and fully readable.",
            "Frame 2: subtle eye, head or hand movement; absolutely no body scaling.",
            "Frame 3: a small skin-specific gesture using only existing clothing, weapon or prop.",
            "Frame 4: the most charismatic hero pose, still close enough to loop.",
            "Frame 5: gesture settles and cloth or hair follows naturally.",
            "Frame 6: nearly identical to frame 1 for a seamless loop, with no vertical bob.",
        ],
    },
    "ultimate": {
        "label": "ULTIMATE",
        "prefix": "04_ULTIMATE",
        "purpose": "A premium gacha ultimate with a signature silhouette and an unmistakable climax.",
        "frames": [
            "Frame 1: iconic setup pose, exact reference design and complete full body.",
            "Frame 2: power, weapon force or thematic effect builds around the unchanged character.",
            "Frame 3: decisive acceleration, leap, teleport or casting motion begins.",
            "Frame 4: signature attack is released toward the offscreen target.",
            "Frame 5: absolute visual climax, largest effect and clearest finishing silhouette.",
            "Frame 6: controlled aftermath or victory recovery, still the same exact character.",
        ],
    },
}


def slug(value: str) -> str:
    normalized = unicodedata.normalize("NFKD", value)
    ascii_value = normalized.encode("ascii", "ignore").decode("ascii").lower()
    return re.sub(r"[^a-z0-9]+", "_", ascii_value).strip("_") or "sem_nome"


def load_roster() -> dict[int, dict[str, object]]:
    lua = new_runtime()
    roster = lua_require(lua, "app.logic.roster_data")
    result: dict[int, dict[str, object]] = {}
    for _, entry in roster.items():
        character_id = int(entry["id"])
        result[character_id] = {
            "id": character_id,
            "anime": str(entry["anime"]),
            "name": str(entry["name"]),
            "base": str(entry["baseCharacter"]),
            "theme": str(entry["skinTheme"]),
            "type": str(entry["charType"]),
            "fullbody": str(entry["fullbody"]),
            "origin": str(entry["assetOrigin"]) if entry["assetOrigin"] is not None else "engenharia_reversa",
        }
    return result


def resolve_reference(reference: str) -> Path:
    normalized = reference.replace("\\", "/").lstrip("./")
    candidates = []
    if normalized.startswith("cliente/res/"):
        candidates.append(PROJECT / normalized)
    elif normalized.startswith("res/"):
        candidates.append(PROJECT / "cliente" / normalized)
    elif normalized.startswith("hud/"):
        candidates.append(RES / normalized)
    else:
        candidates.extend((HUD / normalized, RES / normalized))
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(f"Referencia nao encontrada: {reference}")


def folder_name(row: dict[str, object]) -> str:
    return f'{int(row["id"]):05d}__{slug(str(row["base"]))}__{slug(str(row["theme"]))}'


def prompt_text(
    row: dict[str, object],
    action_key: str,
    title: str,
    choreography: str,
    reference_name: str,
    extra_fidelity: str,
) -> str:
    meta = ACTION_META[action_key]
    frame_lines = "\n".join(f"- {line}" for line in meta["frames"])
    direction = (
        "The attack and all projectiles travel toward screen-right. "
        if action_key != "hud"
        else "The character remains in a compact presentation area and does not attack."
    )
    special_lock = (
        f"\nSPECIAL REFERENCE LOCK FOR THIS SKIN:\n{extra_fidelity}\n"
        if extra_fidelity
        else ""
    )
    return f"""ATTACH THIS FILE AS THE ONLY CHARACTER REFERENCE: {reference_name}

CREATE: {meta["label"]} - {title}
GAME CONTEXT: high-definition 2D anime gacha game character animation.

REFERENCE FIDELITY IS THE HIGHEST PRIORITY.
REFERENCE FIDELITY IS MORE IMPORTANT THAN ACTION, effects or spectacle.
Use the attached reference as the sole source of truth for identity and design.

IDENTITY LOCK - NON-NEGOTIABLE:
- Reproduce the exact same {row["name"]} from the attached image.
- Preserve the exact face, apparent adult age, expression language, hairstyle, hair color, eye design, skin tone, body build, height ratio and limb length.
- Preserve the exact skin named "{row["theme"]}": same clothes, colors, patterns, footwear, weapons, props, jewelry and every visible accessory.
- Trace the reference silhouette and outfit construction before changing the pose.
- Do not substitute the canonical/default franchise outfit when it differs from this skin.
- Do not redesign, simplify, beautify, modernize or reinterpret any part of the character.
- Keep the same character scale and the same head-to-body ratio in every frame.
{special_lock}
ANIMATION BRIEF:
Title: {title}
Purpose: {meta["purpose"]}
Choreography: {choreography}
{direction}

SIX-FRAME STRUCTURE:
{frame_lines}

SPRITE-SHEET LAYOUT:
- One single canvas containing exactly six equal cells arranged as 3 columns by 2 rows.
- Reading order is left-to-right on the top row, then left-to-right on the bottom row.
- No panel borders, no gutters, no captions and no frame numbers.
- Every cell shows the same exact character at the same visual scale.
- Full body visible from the top of the hair to the soles of the feet in every frame.
- Leave at least eight percent safe margin around the body, weapon and effects.
- Do not crop hair, hands, weapons, effects, legs or feet.
- Keep one consistent ground baseline except during a real jump; a jump changes position, never body scale.
- Do not draw an opponent, victim, ally, audience or second complete character.
- Effects may imply an offscreen target but must remain separable from the character.

PREMIUM GACHA RENDERING:
- Polished high-definition 2D anime game sprite, crisp HD line art and clean cel shading.
- Strong, continuous, closed black outer contour around the entire character and all green-colored character areas.
- Stable line weight, stable face and stable costume details across all six frames.
- Dynamic anatomy with believable weight transfer, hip rotation, shoulders, knees and foot placement.
- Effects are vivid and premium but never hide the face, torso, hands, weapon or signature clothing.
- No floor shadow and no environmental background.

CHROMA BACKGROUND LOCK:
- The entire background of every cell must be one perfectly flat solid chroma green: #00B140.
- Use exactly #00B140 behind the character, between limbs and inside every empty gap.
- The background must remain uniform #00B140 from edge to edge in all six cells.
- No transparency, no checkerboard, no white, no gray, no gradient, no vignette, no texture, no smoke background and no scenery.
- Do not use #00B140 in attack effects. Preserve green that belongs to the reference character, enclosed by an unbroken black contour so it never merges into the background.

REFERENCE FIDELITY CHECK - REPEAT BEFORE RENDERING:
- Compare every frame against {reference_name}.
- The face, adult proportions, hairstyle, costume and accessories must match the reference exactly.
- If action and fidelity conflict, reduce the action. Never alter the character.
- Keep the character equally tall in all six frames. No zoom and no scale breathing.

STRICTLY EXCLUDE:
- child, teenager, younger version, baby face, chibi, super-deformed, oversized head, short legs, tiny torso or cute redesign;
- different hair, hidden hair, different face, different costume, missing accessory, new armor, new weapon or color change;
- inconsistent body size, inconsistent face, costume drift or character identity drift between frames;
- cropped body, cropped effects, missing fingers, extra limbs, fused hands, broken joints or floating feet;
- photorealism, 3D render, pixel art, sketch, rough draft or low-resolution output;
- text, letters, logos, watermarks, signatures, UI, health bars, labels or panel numbering;
- background objects, buildings, floor, horizon, scenery, opponent, victim or gore.

FINAL COMMAND:
REFERENCE FIDELITY IS NON-NEGOTIABLE. KEEP THE EXACT ATTACHED CHARACTER.
RENDER THE EXACT ADULT CHARACTER, NOT A YOUNGER OR SIMPLIFIED VERSION.
USE ONLY THE FLAT #00B140 BACKGROUND. OUTPUT EXACTLY SIX HD FULL-BODY FRAMES IN A 3x2 SHEET.
"""


def write_prompt_character(
    row: dict[str, object],
    group: str,
    character_plan: dict[str, object],
) -> dict[str, object]:
    character_folder = OUTPUT / group / slug(str(row["anime"])) / folder_name(row)
    character_folder.mkdir(parents=True, exist_ok=True)
    reference_source = resolve_reference(str(row["fullbody"]))
    reference_name = f"00_REFERENCIA__{folder_name(row)}{reference_source.suffix.lower()}"
    reference_destination = character_folder / reference_name
    with Image.open(reference_source) as image:
        image.verify()
    shutil.copy2(reference_source, reference_destination)

    prompt_files = []
    summary_lines = [
        f'ID: {row["id"]}',
        f'Personagem: {row["name"]}',
        f'Anime: {row["anime"]}',
        f'Skin: {row["theme"]}',
        f'Referencia para anexar: {reference_name}',
        "",
    ]
    for action_key in ("basic", "charged", "hud", "ultimate"):
        title, choreography = character_plan[action_key]
        meta = ACTION_META[action_key]
        prompt_name = f'{meta["prefix"]}__{slug(title)}.txt'
        destination = character_folder / prompt_name
        destination.write_text(
            prompt_text(
                row,
                action_key,
                str(title),
                str(choreography),
                reference_name,
                str(character_plan.get("fidelity", "")),
            ),
            encoding="utf-8",
        )
        prompt_files.append(destination.relative_to(OUTPUT).as_posix())
        summary_lines.extend((
            f'{meta["label"]}: {title}',
            f'Direcao: {choreography}',
            "",
        ))

    (character_folder / "DIRECAO_DO_PERSONAGEM.txt").write_text(
        "\n".join(summary_lines),
        encoding="utf-8",
    )
    return {
        "id": row["id"],
        "grupo": group,
        "anime": row["anime"],
        "personagem": row["name"],
        "skin": row["theme"],
        "tipo": row["type"],
        "referencia": reference_destination.relative_to(OUTPUT).as_posix(),
        "prompts": " | ".join(prompt_files),
        "quantidade_prompts": len(prompt_files),
    }


def copy_catalog_group(
    rows: list[dict[str, object]],
    group: str,
) -> list[dict[str, object]]:
    page_counts: Counter[str] = Counter()
    manifest_rows = []
    for row in sorted(rows, key=lambda value: (str(value["anime"]), str(value["base"]), str(value["theme"]), int(value["id"]))):
        anime_slug = slug(str(row["anime"]))
        page = page_counts[anime_slug] // FILES_PER_PAGE + 1
        page_counts[anime_slug] += 1
        source = resolve_reference(str(row["fullbody"]))
        destination = OUTPUT / group / anime_slug / f"pagina_{page:02d}" / f"{folder_name(row)}{source.suffix.lower()}"
        destination.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(source) as image:
            image.verify()
        shutil.copy2(source, destination)
        manifest_rows.append({
            "id": row["id"],
            "grupo": group,
            "anime": row["anime"],
            "personagem": row["name"],
            "skin": row["theme"],
            "tipo": row["type"],
            "origem": row["origin"],
            "referencia": destination.relative_to(OUTPUT).as_posix(),
        })
    return manifest_rows


def write_csv(path: Path, rows: list[dict[str, object]]) -> None:
    if not rows:
        return
    with path.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def write_suggestions() -> None:
    folder = OUTPUT / GROUP_SUGGESTIONS
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "ONDE_USAR_ANIMACOES_DE_PERSONAGEM.md").write_text(
        """# Onde outras animacoes exclusivas cairiam bem

## P0 - maior retorno visual

1. Recruit em destaque: o personagem do banner entra com uma pose curta de 2 a 3 segundos, enquanto os cards menores continuam estaticos.
2. Revelacao do summon: silhueta, raridade, entrada do personagem e pose final. Use a animacao HUD ja criada como pose final para evitar arte duplicada.
3. Detalhe e upgrade: ao subir estrela, nivel maximo ou desbloquear ultimate, execute uma celebracao curta exclusiva.
4. MVP da batalha: reutilize o ultimo quadro da ultimate, acrescente camera e particulas no codigo.

## P1 - melhora muito a leitura

5. Crew: somente o card selecionado executa a pose HUD; os demais ficam estaticos ou em preto e branco.
6. Formacao: entrada curta ao colocar personagem no slot e reacao curta ao remover. Nao use loops em seis personagens ao mesmo tempo.
7. Arena: apresentacao de um segundo do lider inimigo antes do combate.
8. World Boss: introducao exclusiva do chefe, com camera baixa e nome aplicado pela UI, nao desenhado no asset.

## P2 - conteudo e eventos

9. Banner de evento: o anfitriao faz um gesto tematico curto, como acenar, apontar premio ou apresentar o minijogo.
10. Login especial: uma pose por personagem em datas grandes, reutilizando a animacao HUD.
11. Menu Arena: Luffy no sofa pode ter olhar, risada e troca de postura em vez de escala respiratoria.
12. Tela de derrota e vitoria: duas reacoes curtas por classe podem ser compartilhadas ate existir arte exclusiva.

## Regra de desempenho

Anime somente o foco da tela. Cards secundarios devem continuar estaticos. Em telas com muitos personagens, pre-carregue apenas a animacao selecionada e descarregue ao trocar a selecao.
""",
        encoding="utf-8",
    )
    (folder / "ANIMACOES_DE_SISTEMA_PRIORIDADE.md").write_text(
        """# Animacoes de sistema recomendadas

## P0 - Roleta, prioridade maxima

A roleta nao deve ser uma spritesheet inteira gerada por IA. O metodo profissional e separar:

- disco circular sem texto e perfeitamente frontal;
- aro externo;
- ponteiro;
- brilho de premio;
- explosao de raridade.

O codigo gira somente o disco, usa easing com aceleracao e desaceleracao, toca um tick no ponteiro a cada divisao e para no angulo calculado pelo resultado. Isso garante que a animacao sempre corresponda ao premio real. Duracao recomendada: 3,2 a 4,2 segundos, com uma falsa quase-parada antes do premio.

Arquivo pronto para gerar as camadas: `PROMPT_ASSET_ROULETA_EM_CAMADAS.txt`.

## P0 - Dados

Nao gere os numeros do dado em cada quadro com IA, porque os pontos podem mudar ou ficar errados. Use os seis assets corretos existentes e anime no codigo:

- subida com rotacao;
- achatamento na queda;
- dois pequenos quiques;
- troca rapida das faces durante o giro;
- poeira e brilho separados;
- pausa clara de 0,7 segundo no resultado.

Arquivo de FX pronto: `PROMPT_FX_DADOS.txt`.

## P1

- Recruit: portal, moeda sendo consumida, feixe de raridade e revelacao da silhueta.
- Bau: tremor, fechadura saltando, tampa abrindo, luz interna e premio.
- Pedra/Papel/Tesoura: entrada das duas escolhas, antecipacao, choque central e reacao do vencedor.
- Ranking: emblema sobe, brilho percorre a borda e numero e atualizado pela UI.
- Mochila: brilho de raridade e estrela percorrem o canto sem cobrir o item.

## P2

- Troca de pagina em Crew como virada de pagina de manga.
- Transicao entre menus com paineis de manga e speed lines.
- World Boss com alerta, tremor e barra surgindo em camadas.
- Pity cheio com selo dourado e pulso na moeda de recruit.
- Recompensa diaria com carimbo, rasgo de papel e brilho curto.
""",
        encoding="utf-8",
    )
    (folder / "PROMPT_ASSET_ROULETA_EM_CAMADAS.txt").write_text(
        """Create a high-definition layered asset kit for a premium 2D anime gacha roulette.

Produce one 2x2 asset sheet with four isolated components:
1. a perfectly front-facing circular roulette disc, symmetrical, no perspective, twelve equal prize sectors, no words and no numbers;
2. a separate ornate outer rim;
3. a separate top pointer with a strong readable silhouette;
4. a separate gold-white prize sparkle burst.

Visual language: black-and-white manga ink, aged ivory paper, strong black contour, restrained gold accents matching a pirate manga gacha UI. Exact radial symmetry is mandatory. The wheel center must be exactly centered. Do not merge the pointer with the disc. No character, no prize icon, no text, no logo, no UI screenshot.

Every component must be fully visible with generous separation. Background must be perfectly flat solid chroma green #00B140 from edge to edge. No transparency, checkerboard, gradient, shadow, scenery or texture behind the assets. Crisp HD edges, closed black outlines and clean extraction-safe silhouettes.
""",
        encoding="utf-8",
    )
    (folder / "PROMPT_FX_DADOS.txt").write_text(
        """Create a high-definition 4x2 spritesheet containing eight sequential frames of ONLY a dice-roll impact FX for a 2D anime gacha minigame.

Do not draw a die and do not draw numbers or pips. The existing game die will be animated by code. Generate only separable effects: speed arcs, a small landing dust ring, two diminishing bounce rings, one manga impact star and a short gold-white result sparkle. Frames progress from empty anticipation to impact, bounce and clean fade-out.

Exactly eight equal cells in four columns by two rows, no borders, no labels, no text. Background in every cell must be perfectly flat solid chroma green #00B140. No transparency, checkerboard, floor, scenery, shadow or UI. Effects must not use green. Crisp HD black manga accents and clean closed shapes.
""",
        encoding="utf-8",
    )


def main() -> int:
    if OUTPUT.exists():
        raise SystemExit(f"A pasta de destino ja existe e nao foi sobrescrita: {OUTPUT}")

    roster = load_roster()
    requested_ids = set(REQUESTED_PLANS)
    existing_ids = set(EXISTING_ANIMATION_PLANS)
    selected_ids = requested_ids | existing_ids
    missing_ids = selected_ids - set(roster)
    if missing_ids:
        raise ValueError(f"IDs ausentes no roster: {sorted(missing_ids)}")
    if requested_ids & existing_ids:
        raise ValueError("Um ID aparece simultaneamente nos dois grupos de prompts.")

    OUTPUT.mkdir(parents=True)
    prompt_manifest = []
    for character_id, character_plan in REQUESTED_PLANS.items():
        prompt_manifest.append(write_prompt_character(roster[character_id], GROUP_REQUESTED, character_plan))
    for character_id, character_plan in EXISTING_ANIMATION_PLANS.items():
        prompt_manifest.append(write_prompt_character(roster[character_id], GROUP_EXISTING, character_plan))

    ai_remaining = [
        row for character_id, row in roster.items()
        if row["origin"] == "user_ready_folder" and character_id not in selected_ids
    ]
    reversed_rows = [
        row for row in roster.values()
        if row["origin"] != "user_ready_folder"
    ]
    remaining_manifest = copy_catalog_group(ai_remaining, GROUP_AI_REMAINING)
    reversed_manifest = copy_catalog_group(reversed_rows, GROUP_REVERSED)

    write_csv(OUTPUT / "MANIFESTO_PROMPTS.csv", prompt_manifest)
    write_csv(OUTPUT / "INDICE_IA_AINDA_NAO_SELECIONADOS.csv", remaining_manifest)
    write_csv(OUTPUT / "INDICE_ENGENHARIA_REVERSA.csv", reversed_manifest)
    write_suggestions()

    total_prompts = sum(int(row["quantidade_prompts"]) for row in prompt_manifest)
    total_references = len(prompt_manifest) + len(remaining_manifest) + len(reversed_manifest)
    (OUTPUT / "LEIA-ME_PRIMEIRO.md").write_text(
        f"""# Pacote de producao de animacoes

## Conteudo

- Personagens novos selecionados: {len(REQUESTED_PLANS)}
- Personagens ja animados que receberam o conjunto completo: {len(EXISTING_ANIMATION_PLANS)}
- Total com quatro prompts: {len(prompt_manifest)}
- Prompts de personagem: {total_prompts}
- Artes de IA ainda nao selecionadas: {len(remaining_manifest)}
- Personagens vindos da engenharia reversa: {len(reversed_manifest)}
- Referencias representadas no pacote: {total_references}

## Como gerar

1. Abra a pasta do personagem.
2. Anexe o arquivo que comeca por `00_REFERENCIA`.
3. Cole somente um dos quatro prompts por geracao.
4. Confira face, idade aparente, altura, pernas, cabelo, roupa e acessorios antes de aceitar.
5. Rejeite qualquer resultado infantil, chibi, recortado ou que altere a skin.
6. Mantenha o nome do ID ao salvar o resultado para permitir importacao automatica.

Os prompts foram escritos para folhas 3x2 com seis quadros, fundo #00B140 e contorno preto fechado. A fidelidade da referencia aparece repetida em tres blocos de cada prompt de proposito.
""",
        encoding="utf-8",
    )

    print(f"OUTPUT={OUTPUT}")
    print(f"REQUESTED={len(REQUESTED_PLANS)}")
    print(f"EXISTING={len(EXISTING_ANIMATION_PLANS)}")
    print(f"PROMPT_CHARACTERS={len(prompt_manifest)}")
    print(f"CHARACTER_PROMPTS={total_prompts}")
    print(f"AI_REMAINING={len(remaining_manifest)}")
    print(f"REVERSE_ENGINEERED={len(reversed_manifest)}")
    print(f"TOTAL_REFERENCES={total_references}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
