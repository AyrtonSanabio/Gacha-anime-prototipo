"""Generate grayscale Crew portraits while preserving each PNG's alpha channel."""

from __future__ import annotations

import re
from pathlib import Path

from PIL import Image, ImageOps


ROOT = Path(__file__).resolve().parents[1]
LOGIC_DIR = ROOT / "cliente" / "src" / "app" / "logic"
HUD_DIR = ROOT / "cliente" / "res" / "hud"
OUTPUT_DIR = HUD_DIR / "crew_gray"
ROSTER_FILES = (
    "roster_one_piece_extracted.lua",
    "roster_naruto_artfb.lua",
    "roster_curated_skins.lua",
)


def roster_art_files() -> list[str]:
    files: set[str] = set()
    for roster_name in ROSTER_FILES:
        source = (LOGIC_DIR / roster_name).read_text(encoding="utf-8")
        for line in source.splitlines():
            fullbody = re.search(r'\bfullbody\s*=\s*"([^"]+)"', line)
            portrait = re.search(r'\bportrait\s*=\s*"([^"]+)"', line)
            selected = fullbody or portrait
            if selected:
                files.add(selected.group(1))
    return sorted(files)


def make_grayscale(source: Path, destination: Path) -> None:
    with Image.open(source) as image:
        rgba = image.convert("RGBA")
        gray = ImageOps.grayscale(rgba)
        alpha = rgba.getchannel("A")
        output = Image.merge("RGBA", (gray, gray, gray, alpha))
        destination.parent.mkdir(parents=True, exist_ok=True)
        output.save(destination, optimize=True)


def main() -> None:
    generated = 0
    missing: list[str] = []
    for filename in roster_art_files():
        source = HUD_DIR / filename
        destination = OUTPUT_DIR / filename
        if not source.is_file():
            missing.append(filename)
            continue
        make_grayscale(source, destination)
        generated += 1

    if missing:
        raise SystemExit("Assets ausentes: " + ", ".join(missing))
    print(f"Crew grayscale: {generated} imagens geradas em {OUTPUT_DIR}")


if __name__ == "__main__":
    main()
