"""Generate visual identity sheets and a skin inventory from the live roster."""

from __future__ import annotations

import csv
import re
import sys
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).parents[1]
SRC = ROOT / "cliente" / "src"
HUD = ROOT / "cliente" / "res" / "hud"
OUTPUT = Path(r"A:\Projetos\gacha-materiais\documentacao\auditorias\personagens")
PYLUA = Path(r"A:\Tools\pylua")
RARITY_COLOR = {
    "Branco": (180, 184, 192),
    "Verde": (80, 178, 104),
    "Azul": (74, 134, 210),
    "Roxo": (160, 92, 204),
}


def font(size: int, bold: bool = False):
    filename = "BarlowCondensed-SemiBold.ttf" if bold else "BarlowCondensed-Regular.ttf"
    return ImageFont.truetype(str(ROOT / "cliente" / "res" / "fonts" / filename), size)


def lua_roster() -> list[dict]:
    if PYLUA.is_dir():
        sys.path.insert(0, str(PYLUA))
    from lupa import lua51

    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute("cc = {}")
    lua.execute(
        f'package.path = "{SRC.as_posix()}/?.lua;{SRC.as_posix()}/?/init.lua;" .. package.path'
    )
    roster = lua.eval('require("app.logic.roster_data")')
    if isinstance(roster, tuple):
        roster = roster[0]
    fields = (
        "id", "anime", "name", "baseCharacter", "faction", "rarityName",
        "skinTheme", "confidence", "portrait", "fullbody", "reviewNote",
        "sourceFile",
    )
    rows = []
    for _, entry in roster.items():
        rows.append({field: entry[field] for field in fields})
    return sorted(rows, key=lambda row: (row["anime"], int(row["id"])))


def identity_parts(row: dict) -> tuple[str, str, str]:
    name = str(row["name"] or "").strip()
    match = re.match(r"^(.*?)\s*\((.+)\)$", name)
    curated_base = str(row.get("baseCharacter") or "").strip()
    if match:
        base = curated_base or match.group(1).strip()
        skin = match.group(2).strip()
    else:
        base = curated_base or name
        skin = str(row["skinTheme"] or "Original")
    generic = bool(re.search(r"\b(Herói|Ninja|Chunin)\b|Comum|Elite$", base, re.IGNORECASE))
    status = "revisar" if generic or row["reviewNote"] or row.get("confidence") == "review" else "catalogado"
    return base, skin, status


def render_art(path: Path, width: int, height: int) -> Image.Image:
    image = Image.open(path).convert("RGBA")
    bbox = image.getbbox()
    if bbox:
        image = image.crop(bbox)
    image.thumbnail((width, height), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((width - image.width) // 2, height - image.height))
    return canvas


def build_sheets(rows: list[dict]) -> list[Path]:
    tile_w, tile_h = 190, 246
    art_h = 194
    columns, per_page = 5, 20
    outputs = []
    for anime in sorted({row["anime"] for row in rows}):
        anime_rows = [row for row in rows if row["anime"] == anime]
        slug = re.sub(r"[^a-z0-9]+", "_", anime.lower()).strip("_")
        for page_start in range(0, len(anime_rows), per_page):
            batch = anime_rows[page_start : page_start + per_page]
            page = page_start // per_page + 1
            page_count = (len(anime_rows) + per_page - 1) // per_page
            sheet = Image.new("RGB", (tile_w * columns, tile_h * 4), (24, 26, 32))
            draw = ImageDraw.Draw(sheet)
            for index, row in enumerate(batch):
                x = (index % columns) * tile_w
                y = (index // columns) * tile_h
                fill = (246, 243, 234) if index % 2 == 0 else (232, 234, 238)
                draw.rectangle((x + 2, y + 2, x + tile_w - 3, y + tile_h - 3), fill=fill)
                color = RARITY_COLOR.get(row["rarityName"], (130, 130, 130))
                draw.rectangle((x + 2, y + 2, x + 7, y + tile_h - 3), fill=color)
                art_path = HUD / str(row["fullbody"])
                if art_path.is_file():
                    art = render_art(art_path, tile_w - 20, art_h - 8)
                    sheet.paste(art, (x + 10, y + 6), art)
                base, skin, status = identity_parts(row)
                draw.rectangle((x + 8, y + art_h, x + tile_w - 8, y + tile_h - 8), fill=(12, 14, 19))
                draw.text((x + 14, y + art_h + 3), f"#{row['id']}  {row['name']}", font=font(15, True), fill=(250, 245, 230))
                draw.text((x + 14, y + art_h + 24), f"{skin} · {status}", font=font(13), fill=(185, 196, 215))
            OUTPUT.mkdir(parents=True, exist_ok=True)
            path = OUTPUT / f"contato_{slug}_{page:02d}_de_{page_count:02d}.png"
            sheet.save(path, optimize=True)
            outputs.append(path)
    return outputs


def write_catalog(rows: list[dict]) -> tuple[Path, Path]:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    csv_path = OUTPUT / "catalogo_personagens_e_skins.csv"
    records = []
    for row in rows:
        base, skin, status = identity_parts(row)
        records.append({
            "id": row["id"], "anime": row["anime"], "nome_atual": row["name"],
            "personagem_base": base, "skin": skin, "raridade": row["rarityName"],
            "faccao": row["faction"], "status_identidade": status,
            "fullbody": row["fullbody"], "portrait": row["portrait"],
            "confianca": row["confidence"] or "nao_classificada",
            "arquivo_origem": row["sourceFile"] or "", "nota": row["reviewNote"] or "",
        })
    with csv_path.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(records[0]))
        writer.writeheader()
        writer.writerows(records)

    counts = Counter((record["anime"], record["personagem_base"]) for record in records)
    md_path = OUTPUT / "tabela_quantidade_skins_por_personagem.md"
    with md_path.open("w", encoding="utf-8") as handle:
        handle.write("# Quantidade de skins por personagem\n\n")
        handle.write(f"Roster atual: **{len(records)} artes recrutáveis**.\n\n")
        handle.write("| Anime | Personagem catalogado | Skins |\n|---|---|---:|\n")
        for (anime, base), count in sorted(counts.items()):
            handle.write(f"| {anime} | {base} | {count} |\n")
        generic = sum(record["status_identidade"] == "revisar" for record in records)
        handle.write(f"\nIdentidades ainda marcadas para revisão visual: **{generic}**.\n")
    return csv_path, md_path


def main() -> None:
    rows = lua_roster()
    sheets = build_sheets(rows)
    csv_path, md_path = write_catalog(rows)
    print(f"rows={len(rows)} sheets={len(sheets)}")
    print(csv_path)
    print(md_path)


if __name__ == "__main__":
    main()
