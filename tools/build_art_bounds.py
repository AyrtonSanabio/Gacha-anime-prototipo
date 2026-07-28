"""Gera contornos alfa usados para dimensionar personagens pelo conteúdo visível."""

import re
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
HUD = ROOT / "cliente" / "res" / "hud"
OUTPUT = ROOT / "cliente" / "src" / "app" / "logic" / "art_bounds.lua"
ITEMS_CATALOG = ROOT / "cliente" / "src" / "app" / "items.lua"
ALPHA_THRESHOLD = 24


def bounds_for(path: Path):
    with Image.open(path) as image:
        image = image.convert("RGBA")
        width, height = image.size
        alpha = image.getchannel("A").point(
            lambda value: 255 if value >= ALPHA_THRESHOLD else 0
        )
        box = alpha.getbbox() or (0, 0, width, height)
    left, top, right, bottom = box
    return {
        "anchor_x": (left + right) / (2 * width),
        "anchor_y": (height - bottom) / height,
        "visible_w": right - left,
        "visible_h": bottom - top,
    }


def main() -> None:
    files = sorted(HUD.glob("char_*.png"))
    files.extend(sorted(HUD.glob("skin_ready_*.png")))
    if ITEMS_CATALOG.is_file():
        item_names = set(re.findall(
            r'\bimg\s*=\s*"([^"]+\.png)"',
            ITEMS_CATALOG.read_text(encoding="utf-8"),
        ))
        files.extend(HUD / name for name in sorted(item_names) if (HUD / name).is_file())
    silhouette = HUD / "roster_silhouette.png"
    if silhouette.is_file():
        files.append(silhouette)
    lines = [
        "-- GERADO por tools/build_art_bounds.py; não editar manualmente.",
        f"-- Alpha mínimo considerado visível: {ALPHA_THRESHOLD}/255.",
        "return {",
    ]
    for path in sorted(set(files)):
        data = bounds_for(path)
        lines.append(
            f'    ["{path.name}"] = {{ ax = {data["anchor_x"]:.6f}, '
            f'ay = {data["anchor_y"]:.6f}, w = {data["visible_w"]}, '
            f'h = {data["visible_h"]} }},'
        )
    lines.append("}")
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(files)} contornos gravados em {OUTPUT}")


if __name__ == "__main__":
    main()
