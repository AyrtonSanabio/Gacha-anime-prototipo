#!/usr/bin/env python3
"""Copia somente imagens referenciadas pelo cliente para um catalogo organizado."""

from __future__ import annotations

import csv
import hashlib
import re
import shutil
import sys
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image


PROJECT = Path(__file__).parents[1]
SRC = PROJECT / "cliente" / "src"
APP = SRC / "app"
RES = PROJECT / "cliente" / "res"
HUD = RES / "hud"
OUTPUT = Path(
    r"A:\Projetos\gacha-materiais\documentacao\catalogos\imagens_usadas_no_jogo_2026-07-13"
)
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
CATEGORY_PRIORITY = {
    "personagens/corpo": 100,
    "personagens/retratos": 100,
    "itens": 90,
    "banners": 80,
    "backgrounds": 70,
    "fx": 60,
    "ui": 50,
    "outros": 10,
}

sys.path.insert(0, str(PROJECT / "tools"))
from validate_game import lua_require, new_runtime  # noqa: E402


def strip_lua_comments(text: str) -> str:
    text = re.sub(r"--\[\[.*?\]\]", "", text, flags=re.DOTALL)
    return re.sub(r"--[^\r\n]*", "", text)


def resolve_image(reference: str) -> Path | None:
    normalized = reference.replace("\\", "/").lstrip("./")
    if normalized.startswith("cliente/res/"):
        normalized = normalized[len("cliente/res/") :]
    elif normalized.startswith("res/"):
        normalized = normalized[len("res/") :]

    candidates: list[Path]
    if normalized.startswith(("hud/", "fonts/")):
        candidates = [RES / normalized]
    elif "/" not in normalized:
        candidates = [HUD / normalized, RES / normalized]
    else:
        candidates = [RES / normalized, HUD / normalized]
    return next((path.resolve() for path in candidates if path.is_file()), None)


def heuristic_category(path: Path) -> str:
    name = path.name.lower()
    if "banner" in name or "sugofest" in name:
        return "banners"
    if any(token in name for token in ("background", "_bg", "bg_", "fundo", "backdrop")):
        return "backgrounds"
    if name.startswith(("food_", "stone_", "artifact_", "stamina_", "xp_", "chest_", "shop_item_")):
        return "itens"
    if name.startswith(("fx_", "effect_", "glow_", "status_", "aura_", "spark_")) or any(
        token in name for token in ("flame", "particle", "shine", "shimmer")
    ):
        return "fx"
    if name.startswith(("icon_", "btn_", "ui_", "type_", "cat_", "op_")):
        return "ui"
    return "ui"


def choose_category(categories: set[str]) -> str:
    return max(categories, key=lambda value: CATEGORY_PRIORITY[value])


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def collision_safe(destination: Path, source: Path) -> Path:
    if not destination.exists():
        return destination
    token = hashlib.sha1(str(source).encode("utf-8", errors="replace")).hexdigest()[:10]
    return destination.with_name(f"{destination.stem}__{token}{destination.suffix}")


def gather() -> tuple[dict[Path, set[str]], dict[Path, set[str]], set[str]]:
    usages: dict[Path, set[str]] = defaultdict(set)
    categories: dict[Path, set[str]] = defaultdict(set)
    unresolved: set[str] = set()
    lua = new_runtime()

    roster = lua_require(lua, "app.logic.roster_data")
    for _, character in roster.items():
        character_id = int(character["id"])
        character_name = str(character["name"])
        for field, category in (("fullbody", "personagens/corpo"), ("portrait", "personagens/retratos")):
            reference = str(character[field])
            path = resolve_image(reference)
            if path:
                usages[path].add(f"personagem:{character_id}:{character_name}:{field}")
                categories[path].add(category)
            else:
                unresolved.add(reference)

    items = lua_require(lua, "app.items")
    for _, item in items.items():
        reference = str(item["img"])
        path = resolve_image(reference)
        if path:
            usages[path].add(f"item:{item['key']}")
            categories[path].add("itens")
        else:
            unresolved.add(reference)

    music = lua_require(lua, "app.music")
    for key, entry in music.BACKGROUNDS.items():
        reference = str(entry["file"])
        path = resolve_image(reference)
        if path:
            usages[path].add(f"background:{key}")
            categories[path].add("backgrounds")
        else:
            unresolved.add(reference)

    literal_pattern = re.compile(r'''["']([^"']+\.(?:png|jpe?g|webp))["']''', re.IGNORECASE)
    font_pattern = re.compile(r'''["']([^"']+\.fnt)["']''', re.IGNORECASE)
    sources = list(APP.rglob("*.lua")) + [SRC / "main.lua"]
    for source in sources:
        if not source.is_file():
            continue
        relative_source = source.relative_to(SRC).as_posix()
        content = strip_lua_comments(source.read_text(encoding="utf-8-sig"))
        for reference in literal_pattern.findall(content):
            path = resolve_image(reference)
            if path:
                usages[path].add(f"lua:{relative_source}")
                categories[path].add(heuristic_category(path))
            else:
                unresolved.add(reference)
        for font_reference in font_pattern.findall(content):
            font_path = resolve_image(font_reference)
            if not font_path:
                # .fnt nao e imagem; resolve diretamente para descobrir sua pagina PNG.
                normalized = font_reference.replace("\\", "/").lstrip("./")
                font_path = RES / normalized
            if not font_path.is_file():
                continue
            font_text = font_path.read_text(encoding="latin-1")
            for page in re.findall(r'''page\s+id=\d+\s+file="([^"]+)"''', font_text):
                page_path = (font_path.parent / page).resolve()
                if page_path.is_file():
                    usages[page_path].add(f"bmfont:{font_reference}")
                    categories[page_path].add("ui")

    return usages, categories, unresolved


def main() -> int:
    if OUTPUT.exists():
        raise SystemExit(f"A pasta de destino ja existe; nao foi sobrescrita: {OUTPUT}")
    OUTPUT.mkdir(parents=True)
    usages, categories, unresolved = gather()
    counters: Counter[str] = Counter()
    manifest_rows = []

    for source in sorted(usages):
        category = choose_category(categories[source])
        destination = collision_safe(OUTPUT / category / source.name, source)
        destination.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(source) as image:
            width, height = image.size
            image.verify()
        shutil.copy2(source, destination)
        counters[category] += 1
        manifest_rows.append({
            "categoria": category,
            "arquivo_copiado": destination.relative_to(OUTPUT).as_posix(),
            "origem_runtime": source.relative_to(PROJECT / "cliente").as_posix(),
            "usos": " | ".join(sorted(usages[source])),
            "largura": width,
            "altura": height,
            "bytes": source.stat().st_size,
            "sha256": sha256(source),
        })

    fields = ["categoria", "arquivo_copiado", "origem_runtime", "usos", "largura", "altura", "bytes", "sha256"]
    with (OUTPUT / "MANIFESTO_IMAGENS.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(manifest_rows)

    with (OUTPUT / "REFERENCIAS_LITERAIS_SEM_ARQUIVO.txt").open("w", encoding="utf-8") as handle:
        for reference in sorted(unresolved):
            handle.write(reference + "\n")

    with (OUTPUT / "README.md").open("w", encoding="utf-8") as handle:
        handle.write("# Imagens usadas no jogo\n\n")
        handle.write("Copias das imagens com referencia ativa no cliente. Os arquivos originais do runtime nao foram movidos.\n\n")
        handle.write(f"Total: {len(manifest_rows)} imagens.\n\n")
        for category, count in sorted(counters.items()):
            handle.write(f"- {category}: {count}\n")
        handle.write("\nO CSV registra a origem e cada uso encontrado. Referencias literais sem arquivo ficam no TXT para auditoria; elas nao foram incluidas.\n")

    print(f"OUTPUT={OUTPUT}")
    print(f"TOTAL={len(manifest_rows)}")
    for category, count in sorted(counters.items()):
        print(f"{category}={count}")
    print(f"NAO_RESOLVIDAS={len(unresolved)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
