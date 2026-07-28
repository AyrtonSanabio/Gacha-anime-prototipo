"""Inventaria imagens e audios do prototipo e aponta riscos visuais."""

from __future__ import annotations

import argparse
import csv
import hashlib
from collections import defaultdict
from pathlib import Path

from PIL import Image

from validate_game import ROOT, SRC, RES, HUD, lua_require, new_runtime


IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
AUDIO_EXTENSIONS = {".mp3", ".wav", ".ogg"}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def source_references() -> list[tuple[str, str]]:
    refs = []
    for path in sorted(SRC.rglob("*.lua")):
        refs.append((path.relative_to(SRC).as_posix(), path.read_text(encoding="utf-8-sig")))
    return refs


def references_for(name: str, sources: list[tuple[str, str]]) -> list[str]:
    return [relative for relative, content in sources if name in content]


def category_for(name: str, character_fields: set[str]) -> str:
    low = name.lower()
    if name in character_fields:
        return "personagem"
    if low.startswith(("bg_", "fundo_", "battle_arena")) or "background" in low:
        return "background"
    if "banner" in low:
        return "banner"
    if low.startswith(("fx_", "effect_", "glow_", "status_")):
        return "fx"
    if low.startswith(("icon_", "op_", "btn_", "ui_", "type_", "cat_")):
        return "ui"
    if low.startswith(("food_", "stone_", "artifact_", "chest_", "shop_item_", "stamina_", "xp_")):
        return "item"
    return "outro"


def character_asset_map() -> dict[str, list[str]]:
    roster = lua_require(new_runtime(), "app.logic.roster_data")
    result: dict[str, list[str]] = defaultdict(list)
    for _, character in roster.items():
        for field in ("portrait", "fullbody"):
            name = character[field]
            result[name].append(f"{int(character['id'])}:{character['name']}:{field}")
    return result


def image_metrics(path: Path) -> dict[str, object]:
    try:
        with Image.open(path) as image:
            width, height = image.size
            mode = image.mode
            rgba = image.convert("RGBA")
            histogram = rgba.getchannel("A").histogram()
    except Exception as error:
        return {
            "width": 0,
            "height": 0,
            "mode": "ERRO",
            "transparent_ratio": 0.0,
            "coverage_ratio": 0.0,
            "semitransparent_ratio": 0.0,
            "error": str(error),
        }
    total = max(1, width * height)
    transparent_ratio = sum(histogram[:250]) / total
    coverage_ratio = sum(histogram[16:]) / total
    visible = max(1, sum(histogram[16:]))
    semitransparent_ratio = sum(histogram[16:240]) / visible
    return {
        "width": width,
        "height": height,
        "mode": mode,
        "transparent_ratio": transparent_ratio,
        "coverage_ratio": coverage_ratio,
        "semitransparent_ratio": semitransparent_ratio,
        "error": "",
    }


def write_csv(path: Path, rows: list[dict[str, object]], fields: list[str]) -> None:
    with path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def audit(output: Path) -> None:
    output.mkdir(parents=True, exist_ok=True)
    sources = source_references()
    character_map = character_asset_map()
    image_rows: list[dict[str, object]] = []
    audio_rows: list[dict[str, object]] = []
    hashes: dict[str, list[Path]] = defaultdict(list)

    for path in sorted(RES.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in IMAGE_EXTENSIONS | AUDIO_EXTENSIONS:
            continue
        digest = sha256(path)
        hashes[digest].append(path)
        relative = path.relative_to(RES).as_posix()
        refs = references_for(path.name, sources)
        if path.suffix.lower() in IMAGE_EXTENSIONS:
            metrics = image_metrics(path)
            owners = character_map.get(path.name, [])
            fullbody = any(owner.endswith(":fullbody") for owner in owners)
            flags = []
            if metrics["error"]:
                flags.append("imagem_corrompida:" + str(metrics["error"]).replace("|", "/"))
            if fullbody and metrics["transparent_ratio"] < 0.01:
                flags.append("corpo_sem_transparencia")
            if fullbody and metrics["coverage_ratio"] > 0.90:
                flags.append("corpo_quase_retangular")
            if fullbody and metrics["semitransparent_ratio"] > 0.25:
                flags.append("arte_muito_semitransparente")
            if not refs:
                flags.append("nao_referenciado")
            image_rows.append({
                "arquivo": relative,
                "categoria": category_for(path.name, set(character_map)),
                "largura": metrics["width"],
                "altura": metrics["height"],
                "modo": metrics["mode"],
                "transparencia_pct": f"{metrics['transparent_ratio'] * 100:.2f}",
                "cobertura_visivel_pct": f"{metrics['coverage_ratio'] * 100:.2f}",
                "semitransparencia_conteudo_pct": f"{metrics['semitransparent_ratio'] * 100:.2f}",
                "personagens": " | ".join(owners),
                "referencias": " | ".join(refs),
                "flags": " | ".join(flags),
                "sha256": digest,
                "bytes": path.stat().st_size,
            })
        else:
            flags = [] if refs else ["nao_referenciado"]
            audio_rows.append({
                "arquivo": relative,
                "referencias": " | ".join(refs),
                "flags": " | ".join(flags),
                "sha256": digest,
                "bytes": path.stat().st_size,
            })

    image_fields = [
        "arquivo", "categoria", "largura", "altura", "modo", "transparencia_pct",
        "cobertura_visivel_pct", "semitransparencia_conteudo_pct", "personagens",
        "referencias", "flags", "sha256", "bytes",
    ]
    audio_fields = ["arquivo", "referencias", "flags", "sha256", "bytes"]
    write_csv(output / "inventario_imagens.csv", image_rows, image_fields)
    write_csv(output / "inventario_audios.csv", audio_rows, audio_fields)

    duplicate_groups = [paths for paths in hashes.values() if len(paths) > 1]
    duplicate_groups.sort(key=lambda group: (-len(group), str(group[0])))
    with (output / "duplicatas_exatas.txt").open("w", encoding="utf-8") as handle:
        for index, group in enumerate(duplicate_groups, 1):
            handle.write(f"GRUPO {index} ({len(group)} arquivos, {group[0].stat().st_size} bytes cada)\n")
            for path in group:
                handle.write(f"  {path.relative_to(RES).as_posix()}\n")
            handle.write("\n")

    flagged_characters = [row for row in image_rows if row["personagens"] and row["flags"]]
    unused_images = [row for row in image_rows if "nao_referenciado" in str(row["flags"])]
    unused_audio = [row for row in audio_rows if row["flags"]]
    categories: dict[str, int] = defaultdict(int)
    for row in image_rows:
        categories[str(row["categoria"])] += 1

    with (output / "RELATORIO_ASSETS.md").open("w", encoding="utf-8") as handle:
        handle.write("# Auditoria de imagens e audios\n\n")
        handle.write(f"- Imagens: {len(image_rows)}\n")
        handle.write(f"- Audios: {len(audio_rows)}\n")
        handle.write(f"- Grupos de duplicatas exatas: {len(duplicate_groups)}\n")
        handle.write(f"- Imagens nao referenciadas: {len(unused_images)}\n")
        handle.write(f"- Audios nao referenciados: {len(unused_audio)}\n")
        handle.write(f"- Assets de personagem com alerta: {len(flagged_characters)}\n\n")
        handle.write("## Categorias\n\n")
        for category, count in sorted(categories.items()):
            handle.write(f"- {category}: {count}\n")
        handle.write("\n## Alertas de personagem\n\n")
        if not flagged_characters:
            handle.write("Nenhum alerta automatico.\n")
        else:
            for row in flagged_characters:
                handle.write(f"- `{row['arquivo']}`: {row['flags']} ({row['personagens']})\n")
        handle.write("\nOs alertas sao triagem automatica, nao identificacao visual conclusiva.\n")

    print(output)
    print(f"imagens={len(image_rows)} audios={len(audio_rows)} duplicatas={len(duplicate_groups)}")
    print(f"personagens_com_alerta={len(flagged_characters)}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--output",
        type=Path,
        default=Path(r"A:\Projetos\gacha-materiais\documentacao\auditorias\assets"),
    )
    args = parser.parse_args()
    audit(args.output)


if __name__ == "__main__":
    main()
