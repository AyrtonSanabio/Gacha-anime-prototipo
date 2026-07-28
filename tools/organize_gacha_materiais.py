#!/usr/bin/env python3
"""Consolida acervos nao referenciados de gacha-materiais por categoria."""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import re
import shutil
from collections import Counter
from datetime import datetime
from pathlib import Path


ROOT = Path(r"A:\Projetos\gacha-materiais")

# Estas pastas ainda aparecem no cliente, em ferramentas ou em handoffs ativos.
PRESERVE_ROOTS = {
    "APK_Assets_Extraidos",
    "auditoria_assets_gacha_2026-07-12",
    "auditoria_personagens_gacha_2026-07-12",
    "personagens_organizados",
    "referencias_ui_gacha_2026-07-12",
}

TARGETS = {
    "personagens",
    "ui",
    "backgrounds",
    "banners",
    "itens",
    "sons",
    "documentacao",
}

SOURCE_ROOTS = {
    "assests_naruto",
    "assets_aprovados_ui_gacha_2026-07-11",
    "assets_organizados",
    "auditoria_assets_eventos_2026-07-11",
    "auditoria_downloads_banners_personagens_2026-07-11",
    "auditoria_downloads_personagens_2026-07-10",
    "auditoria_layout_ui_2026-07-11",
    "auditoria_limpeza_downloads_2026-07-11",
    "auditoria_recruit_icones_2026-07-11",
    "auditoria_recruit_imagens_2026-07-11",
    "auditoria_ui_codex_2026-07-11",
    "auditoria_ui_downloads_2026-07-11",
    "guia_visual_gacha_2026-07-11",
    "novos_assests_onepiece",
    "revisao_backgrounds_ia_downloads_2026-07-12",
    "revisao_personagens_jogo_2026-07-12",
    "selecoes_background_gacha_2026-07-10",
    "selecoes_icones_botoes_quadrados_2026-07-10",
    "selecoes_ui_gacha_2026-07-10_v2",
}

DOC_EXTENSIONS = {
    ".md", ".txt", ".csv", ".json", ".html", ".htm", ".py", ".ps1",
    ".bat", ".log", ".xlsx", ".docx", ".pdf",
}
AUDIO_EXTENSIONS = {".wav", ".ogg", ".mp3", ".m4a", ".aac", ".flac", ".wma"}

ARCHIVE_WRAPPER = re.compile(r".*-\d{8}T\d{6}Z-\d+-\d+$", re.I)
DATE_SUFFIX = re.compile(r"[_-]2026[-_]?\d{2}[-_]?\d{2}.*$", re.I)


def normalized_text(path: Path, source: str) -> str:
    return (source + " " + " ".join(path.parts)).lower().replace("-", "_")


def category_for(source: str, relative: Path) -> str:
    text = " ".join(relative.parts).lower().replace("-", "_")
    ext = relative.suffix.lower()

    if ext in DOC_EXTENSIONS or any(k in text for k in (
        "manifesto", "relatorio", "contact_sheet", "contato_", "folha_de_contato",
    )):
        return "documentacao"

    # Colecoes cuja finalidade ja foi confirmada pelo proprio levantamento.
    # Esta regra vem antes dos nomes internos, que por vezes sao enganosos.
    if source == "assests_naruto" or source.startswith("revisao_personagens"):
        return "personagens"
    if source in {
        "auditoria_downloads_personagens_2026-07-10",
        "auditoria_recruit_imagens_2026-07-11",
    }:
        return "personagens"
    if source == "auditoria_downloads_banners_personagens_2026-07-11":
        return "banners" if "banner" in text else "personagens"
    if source.startswith("selecoes_background") or source.startswith("revisao_background"):
        return "backgrounds"
    if source.startswith("selecoes_ui") or source.startswith("selecoes_icones"):
        return "ui"
    if source in {
        "auditoria_assets_eventos_2026-07-11",
        "auditoria_layout_ui_2026-07-11",
        "auditoria_recruit_icones_2026-07-11",
        "auditoria_ui_codex_2026-07-11",
        "auditoria_ui_downloads_2026-07-11",
    }:
        return "ui"
    if source in {"guia_visual_gacha_2026-07-11", "auditoria_limpeza_downloads_2026-07-11"}:
        return "documentacao"

    if ext in AUDIO_EXTENSIONS or any(k in text for k in ("audio", "sound", "sons", "vozes", "voices", "music")):
        return "sons"
    if any(k in text for k in ("banner", "sugofest")):
        return "banners"
    if any(k in text for k in (
        "background", "cutscene", "cenas", "scene", "scenario", "area", "island",
        "mapas", "maps", "bg_", "_bg", "revisao_background",
    )):
        return "backgrounds"
    if any(k in text for k in (
        "artefato", "artifact", "comida", "food", "items", "item_", "_item",
        "props", "skillbook", "ships", "navios",
    )):
        return "itens"
    if any(k in text for k in (
        "ui", "icone", "icon", "hud", "button", "botao", "botoes", "frame",
        "moldura", "menu", "chat stamp", "font", "fonte", "fx", "effect",
        "battle", "kizuna", "event", "pull", "title", "profile", "recharge",
    )):
        return "ui"
    if any(k in text for k in (
        "personagen", "character", "portrait", "artwork", "sprite", "collaboration",
        "artfb", "revisao_personagens", "char_",
    )):
        return "personagens"

    if source == "novos_assests_onepiece":
        return "personagens"
    return "documentacao"


def anime_for(source: str, relative: Path) -> str:
    text = normalized_text(relative, source)
    if "onepiece" in text or "one_piece" in text or source == "novos_assests_onepiece":
        return "onepiece"
    if "naruto" in text or "artfb" in text or source == "assests_naruto":
        return "naruto"
    if "dragonball" in text or "dragon_ball" in text:
        return "dragonball"
    if "jujutsu" in text:
        return "jujutsu_kaisen"
    return "geral"


def subtype_for(category: str, source: str, relative: Path) -> str:
    text = normalized_text(relative, source)
    if category == "sons":
        if "voice" in text or "vozes" in text:
            return "vozes"
        if "music" in text or "musica" in text:
            return "musicas"
        return "efeitos"
    if category == "backgrounds":
        if "cutscene" in text or "cenas" in text or "scene" in text:
            return "cenas"
        if "map" in text or "area" in text or "island" in text:
            return "mapas_e_areas"
        if "revis" in text or "selec" in text:
            return "revisao"
        return "fundos"
    if category == "banners":
        return "revisao" if "revis" in text or "selec" in text else "geral"
    if category == "itens":
        if "comida" in text or "food" in text:
            return "comida"
        if "ship" in text or "navio" in text:
            return "navios"
        if "skillbook" in text:
            return "livros_de_habilidade"
        return "artefatos_e_itens"
    if category == "ui":
        if "font" in text or "fonte" in text:
            return "fontes"
        if "fx" in text or "effect" in text:
            return "fx"
        if "frame" in text or "moldura" in text:
            return "molduras"
        if "icon" in text or "icone" in text or "botao" in text or "button" in text:
            return "icones_e_botoes"
        if "revis" in text or "selec" in text or "auditoria" in text:
            return "revisao"
        return "hud"
    if category == "personagens":
        if "portrait" in text:
            return "retratos"
        if "sprite" in text:
            return "sprites"
        if "revis" in text or "removidos" in text:
            return "revisao"
        return "artes"
    return "revisar_sem_categoria"


def clean_parts(relative: Path, category: str, anime: str, subtype: str) -> list[str]:
    noise = {
        "animes", "gerais", "geral", "assets", "originais_downloads",
        "originais_downloads_sem_manifesto", "artfb", "area", "audio", "ui",
        "backgrounds", "banners", "items", "artworks", "portrait", "sprites",
        "characters", "effects", "music", "voices", "cutscenes", "ships",
        anime, category, subtype,
    }
    parts: list[str] = []
    for part in relative.parts[:-1]:
        lower = part.lower().replace(" ", "_")
        lower = DATE_SUFFIX.sub("", lower).strip("_- ")
        if not lower or ARCHIVE_WRAPPER.match(part) or lower in noise:
            continue
        lower = re.sub(r"[^a-z0-9_&()+.-]+", "_", lower, flags=re.I).strip("_")
        if lower and (not parts or parts[-1] != lower):
            parts.append(lower)
    # Evita recriar arvores excessivamente profundas dos pacotes brutos.
    return parts[-4:]


def destination_for(source: str, relative: Path) -> tuple[str, Path]:
    category = category_for(source, relative)
    anime = anime_for(source, relative)
    subtype = subtype_for(category, source, relative)
    extra = clean_parts(relative, category, anime, subtype)
    if category == "documentacao":
        base = ROOT / category / subtype / source
    else:
        base = ROOT / category / anime / subtype
    return category, base.joinpath(*extra, relative.name)


def collision_safe(destination: Path, source: Path) -> Path:
    if not destination.exists():
        return destination
    token = hashlib.sha1(str(source).encode("utf-8", errors="replace")).hexdigest()[:10]
    return destination.with_name(f"{destination.stem}__{token}{destination.suffix}")


def iter_source_files():
    for source in sorted(SOURCE_ROOTS):
        folder = ROOT / source
        if not folder.is_dir():
            continue
        for path in folder.rglob("*"):
            if path.is_file():
                yield source, path, path.relative_to(folder)


def remove_empty_source_dirs() -> int:
    removed = 0
    root_resolved = ROOT.resolve()
    for source in sorted(SOURCE_ROOTS):
        folder = ROOT / source
        if not folder.exists():
            continue
        if root_resolved not in folder.resolve().parents:
            raise RuntimeError(f"Pasta fora da raiz permitida: {folder}")
        for current, dirs, files in os.walk(folder, topdown=False):
            current_path = Path(current)
            if current_path.exists() and not any(current_path.iterdir()):
                current_path.rmdir()
                removed += 1
    return removed


def repair_from_manifest(manifest_path: Path) -> int:
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    output = ROOT / "documentacao" / "manifestos_organizacao" / f"reparos_{stamp}.csv"
    repaired = 0
    missing = 0
    with manifest_path.open(newline="", encoding="utf-8-sig") as source_file, output.open(
        "w", newline="", encoding="utf-8-sig"
    ) as output_file:
        reader = csv.DictReader(source_file)
        writer = csv.writer(output_file)
        writer.writerow(["origem_atual", "destino_corrigido", "categoria_anterior", "categoria_correta"])
        for row in reader:
            original = Path(row["origem"])
            current = Path(row["destino"])
            source_name = original.relative_to(ROOT).parts[0]
            relative = original.relative_to(ROOT / source_name)
            desired_category = category_for(source_name, relative)
            if desired_category == row["categoria"]:
                continue
            if not current.is_file():
                missing += 1
                continue
            _, desired = destination_for(source_name, relative)
            desired = collision_safe(desired, current)
            desired.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(current), str(desired))
            writer.writerow([str(current), str(desired), row["categoria"], desired_category])
            repaired += 1

    for category in TARGETS:
        folder = ROOT / category
        if not folder.is_dir():
            continue
        for current, dirs, files in os.walk(folder, topdown=False):
            path = Path(current)
            if path != folder and path.exists() and not any(path.iterdir()):
                path.rmdir()
    print(f"REPARADOS={repaired}")
    print(f"AUSENTES={missing}")
    print(f"MANIFESTO_REPAROS={output}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--execute", action="store_true")
    parser.add_argument("--repair-manifest", type=Path)
    args = parser.parse_args()

    if not ROOT.is_dir():
        raise SystemExit(f"Raiz inexistente: {ROOT}")
    unexpected = SOURCE_ROOTS & PRESERVE_ROOTS
    if unexpected:
        raise SystemExit(f"Configuracao insegura; fontes preservadas: {sorted(unexpected)}")
    if args.repair_manifest:
        return repair_from_manifest(args.repair_manifest)

    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    manifest_dir = ROOT / "documentacao" / "manifestos_organizacao"
    manifest_dir.mkdir(parents=True, exist_ok=True)
    manifest = manifest_dir / f"movimentos_{stamp}.csv"
    counts: Counter[str] = Counter()
    bytes_by_category: Counter[str] = Counter()
    moved = 0

    handle = manifest.open("w", newline="", encoding="utf-8-sig") if args.execute else None
    writer = csv.writer(handle) if handle else None
    if writer:
        writer.writerow(["origem", "destino", "categoria", "bytes"])

    try:
        for source_name, source_path, relative in iter_source_files():
            category, destination = destination_for(source_name, relative)
            size = source_path.stat().st_size
            counts[category] += 1
            bytes_by_category[category] += size
            if not args.execute:
                continue
            destination = collision_safe(destination, source_path)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(source_path), str(destination))
            writer.writerow([str(source_path), str(destination), category, size])
            moved += 1
            if moved % 1000 == 0:
                handle.flush()
                print(f"MOVIDOS={moved}", flush=True)
    finally:
        if handle:
            handle.close()

    print("MODO=" + ("EXECUCAO" if args.execute else "SIMULACAO"))
    for category in sorted(counts):
        print(f"{category}: arquivos={counts[category]} gb={bytes_by_category[category] / 1024**3:.3f}")
    print(f"TOTAL={sum(counts.values())}")
    if args.execute:
        print(f"PASTAS_VAZIAS_REMOVIDAS={remove_empty_source_dirs()}")
        print(f"MANIFESTO={manifest}")
    else:
        manifest.rmdir() if manifest.exists() and not any(manifest.iterdir()) else None
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
