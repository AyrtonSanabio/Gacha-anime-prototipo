#!/usr/bin/env python3
"""Migra gacha-materiais de categorias globais para raizes por anime."""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import shutil
from collections import Counter
from datetime import datetime
from pathlib import Path


ROOT = Path(r"A:\Projetos\gacha-materiais")
CATEGORIES = ("personagens", "ui", "backgrounds", "banners", "itens", "sons")
ANIMES = {"onepiece", "naruto", "dragonball", "jujutsu_kaisen", "geral"}
DOC_EXTENSIONS = {".md", ".txt", ".csv", ".json", ".jsonl", ".html", ".htm", ".pdf", ".log"}


def safe_destination(destination: Path, source: Path) -> Path:
    if not destination.exists():
        return destination
    token = hashlib.sha1(str(source).encode("utf-8", errors="replace")).hexdigest()[:10]
    return destination.with_name(f"{destination.stem}__{token}{destination.suffix}")


def category_moves():
    for category in CATEGORIES:
        category_root = ROOT / category
        if not category_root.is_dir():
            continue
        for anime_dir in category_root.iterdir():
            if not anime_dir.is_dir():
                continue
            anime = anime_dir.name if anime_dir.name in ANIMES else "geral"
            for source in anime_dir.rglob("*"):
                if source.is_file():
                    relative = source.relative_to(anime_dir)
                    yield source, ROOT / anime / category / relative, f"categoria:{category}:{anime}"


def organized_character_moves():
    source_root = ROOT / "personagens_organizados"
    if not source_root.is_dir():
        return
    for source in source_root.rglob("*"):
        if not source.is_file():
            continue
        relative = source.relative_to(source_root)
        first = relative.parts[0] if len(relative.parts) > 1 else ""
        if first in {"onepiece", "naruto", "dragonball"}:
            destination = ROOT / first / "personagens" / "organizados" / Path(*relative.parts[1:])
            label = f"personagens_organizados:{first}"
        else:
            destination = ROOT / "documentacao" / "revisar_personagens" / relative
            label = "personagens_organizados:documentacao"
        yield source, destination, label


def apk_moves():
    source_root = ROOT / "APK_Assets_Extraidos"
    if not source_root.is_dir():
        return
    anime_by_folder = {
        "Characters": "onepiece",
        "PiratesOfNewWorld_1.1.1": "onepiece",
        "Naruto - Legendary Heroes Revolution": "naruto",
        "DragonBall - Fury Fighter Z": "dragonball",
        "FuryFighterZ": "dragonball",
    }
    for source in source_root.rglob("*"):
        if not source.is_file():
            continue
        relative = source.relative_to(source_root)
        first = relative.parts[0]
        anime = anime_by_folder.get(first, "geral")
        destination = ROOT / anime / "fontes_brutas" / "apk" / relative
        yield source, destination, f"apk:{anime}"


def audit_moves():
    mappings = {
        "auditoria_assets_gacha_2026-07-12": "assets",
        "auditoria_personagens_gacha_2026-07-12": "personagens",
    }
    for folder_name, label in mappings.items():
        source_root = ROOT / folder_name
        if not source_root.is_dir():
            continue
        for source in source_root.rglob("*"):
            if source.is_file():
                relative = source.relative_to(source_root)
                destination = ROOT / "documentacao" / "auditorias" / label / relative
                yield source, destination, f"auditoria:{label}"


def ui_reference_moves():
    source_root = ROOT / "referencias_ui_gacha_2026-07-12"
    if not source_root.is_dir():
        return
    for source in source_root.rglob("*"):
        if not source.is_file():
            continue
        relative = source.relative_to(source_root)
        text = " ".join(relative.parts).lower()
        if relative.suffix.lower() in DOC_EXTENSIONS or "prints" in text:
            destination = ROOT / "documentacao" / "referencias_ui" / relative
            label = "referencias_ui:documentacao"
        elif "background" in text:
            destination = ROOT / "geral" / "backgrounds" / "referencias_2026-07-12" / relative
            label = "referencias_ui:backgrounds"
        else:
            destination = ROOT / "geral" / "ui" / "referencias_2026-07-12" / relative
            label = "referencias_ui:ui"
        yield source, destination, label


def all_moves():
    yield from category_moves()
    yield from organized_character_moves()
    yield from apk_moves()
    yield from audit_moves()
    yield from ui_reference_moves()


def remove_empty_roots() -> int:
    candidates = [
        *(ROOT / category for category in CATEGORIES),
        ROOT / "personagens_organizados",
        ROOT / "APK_Assets_Extraidos",
        ROOT / "auditoria_assets_gacha_2026-07-12",
        ROOT / "auditoria_personagens_gacha_2026-07-12",
        ROOT / "referencias_ui_gacha_2026-07-12",
    ]
    root_resolved = ROOT.resolve()
    removed = 0
    for candidate in candidates:
        if not candidate.exists():
            continue
        if root_resolved not in candidate.resolve().parents:
            raise RuntimeError(f"Pasta fora da raiz permitida: {candidate}")
        for current, _, _ in os.walk(candidate, topdown=False):
            path = Path(current)
            if path.exists() and not any(path.iterdir()):
                path.rmdir()
                removed += 1
    return removed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--execute", action="store_true")
    args = parser.parse_args()
    if not ROOT.is_dir():
        raise SystemExit(f"Raiz inexistente: {ROOT}")

    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    manifest_dir = ROOT / "documentacao" / "manifestos_organizacao"
    manifest_dir.mkdir(parents=True, exist_ok=True)
    manifest = manifest_dir / f"consolidacao_por_anime_{stamp}.csv"
    counts: Counter[str] = Counter()
    sizes: Counter[str] = Counter()
    moved = 0
    output = manifest.open("w", newline="", encoding="utf-8-sig") if args.execute else None
    writer = csv.writer(output) if output else None
    if writer:
        writer.writerow(["origem", "destino", "grupo", "bytes"])
    try:
        for source, destination, group in all_moves():
            size = source.stat().st_size
            anime = destination.relative_to(ROOT).parts[0]
            counts[anime] += 1
            sizes[anime] += size
            if not args.execute:
                continue
            destination = safe_destination(destination, source)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(source), str(destination))
            writer.writerow([str(source), str(destination), group, size])
            moved += 1
            if moved % 5000 == 0:
                output.flush()
                print(f"MOVIDOS={moved}", flush=True)
    finally:
        if output:
            output.close()

    print("MODO=" + ("EXECUCAO" if args.execute else "SIMULACAO"))
    for anime in sorted(counts):
        print(f"{anime}: arquivos={counts[anime]} gb={sizes[anime] / 1024**3:.3f}")
    print(f"TOTAL={sum(counts.values())}")
    if args.execute:
        print(f"PASTAS_VAZIAS_REMOVIDAS={remove_empty_roots()}")
        print(f"MANIFESTO={manifest}")
    elif manifest_dir.exists() and not any(manifest_dir.iterdir()):
        manifest_dir.rmdir()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
