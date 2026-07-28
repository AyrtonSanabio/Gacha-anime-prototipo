#!/usr/bin/env python3
"""Validate completeness and special requirements of the prompt package."""

from __future__ import annotations

import csv
from collections import Counter
from pathlib import Path

from PIL import Image


PROJECT = Path(__file__).parents[1]
PACKAGE = Path(r"A:\Projetos\gacha-materiais\animacoes_personagens_pacote_2026-07-17")
PROMPT_GROUPS = (
    PACKAGE / "01_PROMPTS_PERSONAGENS_SELECIONADOS",
    PACKAGE / "02_PROMPTS_PERSONAGENS_JA_ANIMADOS",
)
SPECIAL_TOKENS = {
    20004: ("front knee", "rear leg", "thrusts"),
    20006: ("bone-shaped projectiles", "skull cannon", "brook"),
    20007: ("flame-bat", "grimm", "pufferfish"),
    20008: ("wondrous whirlwind", "fabulous fireworks"),
    20009: ("aerial trobbio swoop", "trapdoor fire pillar"),
    20011: ("sand tsunami", "massive curling tsunami"),
    20014: ("trobbio", "fireworks"),
    20015: ("trobbio", "firework"),
    20040: ("arm stretches", "red hawk"),
    20132: ("before gear five", "jumps high", "kanabo"),
    20037: ("disappears completely", "reappears", "laser"),
    20039: ("do not invent divine magic", "physical luffy rubber"),
    20002: ("hiken fire fist", "great flame emperor"),
    20127: ("inspired by guts", "dragon slayer"),
    20133: ("asura energy beam", "dragon damnation"),
    20134: ("flying cuts", "crossing cuts"),
    20136: ("big mom", "flying dragon blaze"),
    20105: ("jab cross dodge cross", "slips outside"),
    20123: ("galick ho",),
    20029: ("kaioken rush", "super kaioken kamehameha"),
    20030: ("hyper kamehameha", "exceptionally thick"),
    20117: ("malevolent shrine", "storm of repeated red-black slashes"),
    20131: ("one-handed hollow purple", "toji-finisher"),
    20023: ("unlimited void",),
    20115: ("teleport cut barrage", "dimensional chidori finale"),
    20113: ("water-style fireball form", "great water dragon"),
    20102: ("hidden snake hands", "eight-headed serpent ritual"),
    20100: ("truth-seeking orb volley", "jumping odama rasengan"),
    20035: ("shuriken", "wire", "katon"),
    20031: ("chinese gacha", "xianxia perfume femur"),
}
REMAKE_IDS = {20126, 20081, 20085, 20090}


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def main() -> int:
    errors: list[str] = []
    prompt_manifest = read_csv(PACKAGE / "MANIFESTO_PROMPTS.csv")
    ai_remaining = read_csv(PACKAGE / "INDICE_IA_AINDA_NAO_SELECIONADOS.csv")
    reversed_rows = read_csv(PACKAGE / "INDICE_ENGENHARIA_REVERSA.csv")

    prompt_files = []
    for group in PROMPT_GROUPS:
        prompt_files.extend(
            path for path in group.rglob("*.txt")
            if path.name.startswith(("01_ATK_", "02_ATK_", "03_HUD_", "04_ULTIMATE_"))
        )
    if len(prompt_manifest) != 77:
        errors.append(f"Manifesto de prompts: esperado 77, encontrado {len(prompt_manifest)}.")
    if len(prompt_files) != 308:
        errors.append(f"Prompts: esperado 308, encontrado {len(prompt_files)}.")
    if len(ai_remaining) != 50:
        errors.append(f"IA restante: esperado 50, encontrado {len(ai_remaining)}.")
    if len(reversed_rows) != 183:
        errors.append(f"Engenharia reversa: esperado 183, encontrado {len(reversed_rows)}.")

    prompt_count_by_folder = Counter(path.parent for path in prompt_files)
    for folder, count in prompt_count_by_folder.items():
        if count != 4:
            errors.append(f"{folder}: esperado 4 prompts, encontrado {count}.")

    prompt_text_by_id: dict[int, str] = {}
    for row in prompt_manifest:
        character_id = int(row["id"])
        files = [PACKAGE / value for value in row["prompts"].split(" | ")]
        texts = []
        for path in files:
            if not path.is_file():
                errors.append(f"Prompt ausente: {path}")
                continue
            text = path.read_text(encoding="utf-8")
            texts.append(text)
            checks = {
                "chroma repetido": text.count("#00B140") >= 4,
                "fidelidade repetida": text.count("REFERENCE FIDELITY") >= 4,
                "adulto/chibi bloqueado": "child, teenager, younger version" in text,
                "seis quadros": "exactly six equal cells" in text,
                "sem oponente": "Do not draw an opponent" in text,
                "referencia nomeada": "00_REFERENCIA__" in text,
            }
            for label, valid in checks.items():
                if not valid:
                    errors.append(f"{path}: requisito ausente ({label}).")
        prompt_text_by_id[character_id] = "\n".join(texts).lower()

    for character_id, tokens in SPECIAL_TOKENS.items():
        text = prompt_text_by_id.get(character_id, "")
        for token in tokens:
            if token.lower() not in text:
                errors.append(f"ID {character_id}: requisito especial ausente ({token}).")

    for character_id in REMAKE_IDS:
        count = prompt_text_by_id.get(character_id, "").count("remake from zero")
        if count != 4:
            errors.append(f"ID {character_id}: esperado REMAKE FROM ZERO em 4 prompts, encontrado {count}.")

    all_rows = prompt_manifest + ai_remaining + reversed_rows
    all_ids = [int(row["id"]) for row in all_rows]
    if len(all_ids) != 310 or len(set(all_ids)) != 310:
        errors.append(f"Cobertura do roster invalida: {len(all_ids)} registros, {len(set(all_ids))} IDs unicos.")

    for row in all_rows:
        reference = PACKAGE / row["referencia"]
        if not reference.is_file():
            errors.append(f"Referencia ausente: {reference}")
            continue
        try:
            with Image.open(reference) as image:
                image.verify()
        except Exception as exc:
            errors.append(f"Imagem invalida ({reference}): {exc}")

    design_doc = (PROJECT / "docs" / "DESIGN_HABILIDADES_PERSONAGENS.md").read_text(encoding="utf-8")
    if "ID 20029" not in design_doc or "Kaioken" not in design_doc:
        errors.append("A decisao futura de Kaioken do Goku SSJ nao esta documentada.")

    animation_code = (PROJECT / "cliente" / "src" / "app" / "combat_animation.lua").read_text(encoding="utf-8")
    parkour_checks = (
        '[20067] = characterAnimation("luffy_parkour_spinning_kick"',
        "if animation then",
        "rotacao dupla",
    )
    for token in parkour_checks:
        if token not in animation_code:
            errors.append(f"Correcao Parkour ausente ({token}).")
    parkour_frames = list(
        (PROJECT / "cliente" / "res" / "hud" / "animations" / "luffy_parkour" / "spinning_kick").glob("frame_*.png")
    )
    if len(parkour_frames) != 6:
        errors.append(f"Parkour: esperado 6 quadros, encontrado {len(parkour_frames)}.")

    if errors:
        print(f"FALHOU: {len(errors)} erro(s)")
        for error in errors:
            print(f"- {error}")
        return 1

    print("VALIDACAO DO PACOTE: OK")
    print(f"Personagens com prompts: {len(prompt_manifest)}")
    print(f"Prompts: {len(prompt_files)}")
    print(f"IA ainda nao selecionada: {len(ai_remaining)}")
    print(f"Engenharia reversa: {len(reversed_rows)}")
    print(f"Referencias unicas: {len(all_ids)}")
    print(f"Requisitos especiais verificados: {len(SPECIAL_TOKENS)}")
    print(f"Refazimentos rigidos verificados: {len(REMAKE_IDS)}")
    print("Luffy Parkour: 6 quadros e correcao de rotacao dupla verificados")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
