#!/usr/bin/env python3
"""Export active AI-created character art as animation references."""

from __future__ import annotations

import csv
import re
import shutil
import textwrap
import unicodedata
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


PROJECT = Path(__file__).parents[1]
ROSTER = PROJECT / "cliente" / "src" / "app" / "logic" / "roster_curated_skins.lua"
HUD = PROJECT / "cliente" / "res" / "hud"
OUTPUT = Path(r"A:\Projetos\gacha-materiais\personagens_ia_para_animacao_2026-07-17")
ROWS_PER_SHEET = 5
COLUMNS_PER_SHEET = 5
CARD_WIDTH = 260
CARD_HEIGHT = 360
SHEET_MARGIN = 24


def lua_field(line: str, field: str) -> str:
    match = re.search(rf"\b{re.escape(field)} = \"([^\"]*)\"", line)
    if not match:
        raise ValueError(f"Campo ausente ({field}) na linha: {line[:160]}")
    return match.group(1)


def lua_integer(line: str, field: str) -> int:
    match = re.search(rf"\b{re.escape(field)} = (\d+)", line)
    if not match:
        raise ValueError(f"Campo ausente ({field}) na linha: {line[:160]}")
    return int(match.group(1))


def slug(value: str) -> str:
    normalized = unicodedata.normalize("NFKD", value)
    ascii_value = normalized.encode("ascii", "ignore").decode("ascii").lower()
    return re.sub(r"[^a-z0-9]+", "_", ascii_value).strip("_") or "sem_nome"


def load_rows() -> list[dict[str, str | int]]:
    rows: list[dict[str, str | int]] = []
    text = ROSTER.read_text(encoding="utf-8")
    for line in text.splitlines():
        if 'assetOrigin = "user_ready_folder"' not in line:
            continue
        row: dict[str, str | int] = {
            "id": lua_integer(line, "id"),
            "anime": lua_field(line, "anime"),
            "nome": lua_field(line, "name"),
            "personagem_base": lua_field(line, "baseCharacter"),
            "tema_skin": lua_field(line, "skinTheme"),
            "categoria_skin": lua_field(line, "skinCategory"),
            "tipo": lua_field(line, "charType"),
            "arquivo_origem": lua_field(line, "sourceFile"),
            "fullbody_runtime": lua_field(line, "fullbody"),
        }
        rows.append(row)

    rows.sort(key=lambda row: (str(row["anime"]), str(row["personagem_base"]), str(row["tema_skin"]), int(row["id"])))
    ids = [int(row["id"]) for row in rows]
    if len(ids) != len(set(ids)):
        raise ValueError("O roster de artes de IA possui IDs duplicados.")
    return rows


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    font_name = "arialbd.ttf" if bold else "arial.ttf"
    font_path = Path(r"C:\Windows\Fonts") / font_name
    if font_path.is_file():
        return ImageFont.truetype(str(font_path), size=size)
    return ImageFont.load_default()


def contain_rgba(source: Image.Image, size: tuple[int, int]) -> Image.Image:
    image = source.convert("RGBA")
    image.thumbnail(size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (250, 247, 239, 255))
    x = (size[0] - image.width) // 2
    y = (size[1] - image.height) // 2
    canvas.alpha_composite(image, (x, y))
    return canvas


def make_contact_sheets(rows: list[dict[str, str | int]]) -> list[Path]:
    generated: list[Path] = []
    per_sheet = ROWS_PER_SHEET * COLUMNS_PER_SHEET
    title_font = load_font(28, bold=True)
    label_font = load_font(18, bold=True)
    detail_font = load_font(15)
    by_anime: dict[str, list[dict[str, str | int]]] = {}
    for row in rows:
        by_anime.setdefault(str(row["anime"]), []).append(row)

    for anime, anime_rows in sorted(by_anime.items()):
        for start in range(0, len(anime_rows), per_sheet):
            page_rows = anime_rows[start : start + per_sheet]
            page = start // per_sheet + 1
            total_pages = (len(anime_rows) + per_sheet - 1) // per_sheet
            width = SHEET_MARGIN * 2 + COLUMNS_PER_SHEET * CARD_WIDTH
            height = 82 + SHEET_MARGIN + ROWS_PER_SHEET * CARD_HEIGHT
            sheet = Image.new("RGB", (width, height), (226, 222, 211))
            draw = ImageDraw.Draw(sheet)
            draw.text(
                (SHEET_MARGIN, 22),
                f"{anime} - referencias de animacao IA - pagina {page}/{total_pages}",
                fill=(20, 20, 20),
                font=title_font,
            )

            for index, row in enumerate(page_rows):
                column = index % COLUMNS_PER_SHEET
                line = index // COLUMNS_PER_SHEET
                x = SHEET_MARGIN + column * CARD_WIDTH
                y = 82 + line * CARD_HEIGHT
                draw.rectangle(
                    (x + 5, y + 5, x + CARD_WIDTH - 7, y + CARD_HEIGHT - 7),
                    fill=(250, 247, 239),
                    outline=(25, 25, 25),
                    width=3,
                )
                copied = OUTPUT / str(row["arquivo_copiado"])
                with Image.open(copied) as character:
                    preview = contain_rgba(character, (CARD_WIDTH - 24, 260))
                sheet.paste(preview.convert("RGB"), (x + 12, y + 12))

                identity = f'{row["id"]} | {row["personagem_base"]}'
                theme = str(row["tema_skin"])
                draw.text((x + 13, y + 280), identity[:31], fill=(15, 15, 15), font=label_font)
                wrapped = textwrap.wrap(theme, width=27)[:2] or ["sem tema"]
                draw.multiline_text(
                    (x + 13, y + 307),
                    "\n".join(wrapped),
                    fill=(55, 55, 55),
                    font=detail_font,
                    spacing=2,
                )

            destination = OUTPUT / "folhas_de_contato" / f"{slug(anime)}__pagina_{page:02d}.jpg"
            destination.parent.mkdir(parents=True, exist_ok=True)
            sheet.save(destination, quality=92, optimize=True)
            generated.append(destination)
    return generated


def main() -> int:
    if OUTPUT.exists():
        raise SystemExit(f"A pasta de destino ja existe e nao foi sobrescrita: {OUTPUT}")

    rows = load_rows()
    OUTPUT.mkdir(parents=True)
    counters: Counter[str] = Counter()

    for row in rows:
        source = HUD / str(row["fullbody_runtime"])
        if not source.is_file():
            raise FileNotFoundError(f"Fullbody ausente: {source}")
        with Image.open(source) as image:
            image.verify()

        anime_folder = slug(str(row["anime"]))
        filename = (
            f'{int(row["id"]):05d}__{slug(str(row["personagem_base"]))}'
            f'__{slug(str(row["tema_skin"]))}.png'
        )
        destination = OUTPUT / "personagens" / anime_folder / filename
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        row["arquivo_copiado"] = destination.relative_to(OUTPUT).as_posix()
        row["status_animacao"] = "pendente"
        counters[str(row["anime"])] += 1

    fields = [
        "id",
        "anime",
        "nome",
        "personagem_base",
        "tema_skin",
        "categoria_skin",
        "tipo",
        "arquivo_origem",
        "fullbody_runtime",
        "arquivo_copiado",
        "status_animacao",
    ]
    with (OUTPUT / "MANIFESTO_PERSONAGENS_IA.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

    sheets = make_contact_sheets(rows)
    with (OUTPUT / "LEIA-ME.txt").open("w", encoding="utf-8") as handle:
        handle.write("PERSONAGENS DE IA PARA ANIMACAO\n\n")
        handle.write("Este pacote contem apenas skins ativas marcadas no roster como user_ready_folder.\n")
        handle.write("Os arquivos originais usados pelo jogo nao foram movidos nem alterados.\n\n")
        handle.write(f"Total: {len(rows)} personagens/skins.\n")
        for anime, count in sorted(counters.items()):
            handle.write(f"- {anime}: {count}\n")
        handle.write("\nComo pedir uma animacao:\n")
        handle.write("- informe o ID e o tema exibidos no nome do arquivo ou na folha de contato;\n")
        handle.write("- exemplo: 20042, Luffy, Muay Thai.\n\n")
        handle.write("O CSV registra nome, anime, tipo, arquivo original e status da animacao.\n")

    print(f"OUTPUT={OUTPUT}")
    print(f"TOTAL={len(rows)}")
    for anime, count in sorted(counters.items()):
        print(f"{anime}={count}")
    print(f"FOLHAS_DE_CONTATO={len(sheets)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
