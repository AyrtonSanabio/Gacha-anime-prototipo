#!/usr/bin/env python3
"""Create lightweight JPG previews for the AI animation reference pack."""

from __future__ import annotations

import csv
import shutil
from collections import Counter
from pathlib import Path

from PIL import Image


SOURCE = Path(r"A:\Projetos\gacha-materiais\personagens_ia_para_animacao_2026-07-17")
MANIFEST = SOURCE / "MANIFESTO_PERSONAGENS_IA.csv"
OUTPUT = Path(r"A:\Projetos\gacha-materiais\personagens_ia_para_animacao_PREVIAS_LEVES")
FILES_PER_PAGE = 24
PREVIEW_SIZE = (360, 420)


def flatten_preview(source: Path, destination: Path) -> None:
    with Image.open(source) as image:
        rgba = image.convert("RGBA")
        rgba.thumbnail(PREVIEW_SIZE, Image.Resampling.LANCZOS)
        canvas = Image.new("RGB", PREVIEW_SIZE, (248, 246, 239))
        x = (PREVIEW_SIZE[0] - rgba.width) // 2
        y = (PREVIEW_SIZE[1] - rgba.height) // 2
        canvas.paste(rgba.convert("RGB"), (x, y), rgba.getchannel("A"))
        canvas.save(destination, "JPEG", quality=78, optimize=True, progressive=True)


def main() -> int:
    if OUTPUT.exists():
        raise SystemExit(f"A pasta de destino ja existe e nao foi sobrescrita: {OUTPUT}")

    with MANIFEST.open(encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.DictReader(handle))
    if not rows:
        raise SystemExit(f"Manifesto vazio: {MANIFEST}")

    OUTPUT.mkdir(parents=True)
    counters: Counter[str] = Counter()
    page_counters: Counter[str] = Counter()
    exported_rows = []

    for row in rows:
        anime_slug = Path(row["arquivo_copiado"]).parts[1]
        page = page_counters[anime_slug] // FILES_PER_PAGE + 1
        page_counters[anime_slug] += 1
        source = SOURCE / row["arquivo_copiado"]
        destination = (
            OUTPUT
            / anime_slug
            / f"pagina_{page:02d}"
            / f"{source.stem}.jpg"
        )
        destination.parent.mkdir(parents=True, exist_ok=True)
        flatten_preview(source, destination)
        exported = dict(row)
        exported["previa_leve"] = destination.relative_to(OUTPUT).as_posix()
        exported_rows.append(exported)
        counters[row["anime"]] += 1

    fields = list(exported_rows[0]) if exported_rows else []
    with (OUTPUT / "INDICE_PREVIAS.csv").open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(exported_rows)

    shutil.copy2(SOURCE / "LEIA-ME.txt", OUTPUT / "LEIA-ME_ORIGINAL.txt")
    with (OUTPUT / "ABRA_ESTA_PASTA.txt").open("w", encoding="utf-8") as handle:
        handle.write("PREVIAS LEVES PARA ESCOLHER ANIMACOES\n\n")
        handle.write("Abra uma pasta de anime e depois uma pagina numerada.\n")
        handle.write(f"Cada pagina possui no maximo {FILES_PER_PAGE} imagens JPG leves.\n")
        handle.write("Informe o ID e o tema presentes no nome da imagem escolhida.\n")
        handle.write("As imagens PNG originais continuam preservadas no pacote completo.\n")

    total_bytes = sum(path.stat().st_size for path in OUTPUT.rglob("*.jpg"))
    print(f"OUTPUT={OUTPUT}")
    print(f"TOTAL={len(exported_rows)}")
    print(f"TOTAL_MB={total_bytes / 1024 / 1024:.2f}")
    for anime, count in sorted(counters.items()):
        print(f"{anime}={count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
