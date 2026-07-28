"""Importa as skins curadas da pasta `personagens/prontos`.

Os arquivos-fonte nunca sao alterados. O script gera corpo 480x560, retrato
220x220, um roster Lua com IDs estaveis pela ordenacao do nome e um relatorio.
"""

from __future__ import annotations

import argparse
from collections import Counter
from pathlib import Path
import random
import re

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
HUD = ROOT / "cliente" / "res" / "hud"
ROSTER = ROOT / "cliente" / "src" / "app" / "logic" / "roster_curated_skins.lua"
REPORT = ROOT / "docs" / "SKINS_PRONTAS_2026-07-14.md"
BANNER = HUD / "download_banner_jujutsu_kaisen_001.png"
DEFAULT_SOURCE = Path(r"C:\Users\admin\Desktop\personagens\prontos")
ID_BASE = 20000

# Assets reservados para uma possível seleção visual da mesma unidade. Eles
# permanecem na pasta-fonte, mas não geram personagens separados no roster.
EXCLUDED_SOURCE_FILES = {
    "luffy_box2.png",
    "luffy_muai.png",
    "luffy_muay_thai.png",
    "luffy_muay_thai_manga.png",
    "luffy_muay_thai2.png",
    "luffy_muay_thai3.png",
    "luffy_muay_thai4.png",
    "luffy_praiero.png",
    "luffy_taekwondo2.png",
}

CHARACTERS = {
    "ace": ("Portgas D. Ace", "One Piece"),
    "andr18": ("Android 18", "Dragon Ball"),
    "brook": ("Brook", "One Piece"),
    "barba_branca": ("Barba Branca", "One Piece"),
    "buggy": ("Buggy", "One Piece"),
    "choper": ("Tony Tony Chopper", "One Piece"),
    "crocodile": ("Crocodile", "One Piece"),
    "doff": ("Donquixote Doflamingo", "One Piece"),
    "doffy": ("Donquixote Doflamingo", "One Piece"),
    "doflamingo": ("Donquixote Doflamingo", "One Piece"),
    "franky": ("Franky", "One Piece"),
    "gohan": ("Gohan", "Dragon Ball"),
    "gojo": ("Satoru Gojo", "Jujutsu Kaisen"),
    "goku": ("Goku", "Dragon Ball"),
    "hancock": ("Boa Hancock", "One Piece"),
    "hinata": ("Hinata Hyuga", "Naruto"),
    "ino": ("Ino Yamanaka", "Naruto"),
    "itachi": ("Itachi Uchiha", "Naruto"),
    "katakuri": ("Charlotte Katakuri", "One Piece"),
    "kaido": ("Kaido", "One Piece"),
    "kizaru": ("Borsalino Kizaru", "One Piece"),
    "law": ("Trafalgar Law", "One Piece"),
    "luffy": ("Monkey D. Luffy", "One Piece"),
    "megumi": ("Megumi Fushiguro", "Jujutsu Kaisen"),
    "mihalk": ("Dracule Mihawk", "One Piece"),
    "nami": ("Nami", "One Piece"),
    "naruto": ("Naruto Uzumaki", "Naruto"),
    "orochimaru": ("Orochimaru", "Naruto"),
    "robin": ("Nico Robin", "One Piece"),
    "sabo": ("Sabo", "One Piece"),
    "sakura": ("Sakura Haruno", "Naruto"),
    "sasuke": ("Sasuke Uchiha", "Naruto"),
    "sukuna": ("Ryomen Sukuna", "Jujutsu Kaisen"),
    "tashigi": ("Tashigi", "One Piece"),
    "temari": ("Temari", "Naruto"),
    "trunks": ("Trunks", "Dragon Ball"),
    "usopp": ("Usopp", "One Piece"),
    "vejeta": ("Vegeta", "Dragon Ball"),
    "zoro": ("Roronoa Zoro", "One Piece"),
}

ORIGINAL_WORDS = {
    "", "base", "angry", "ssj", "ssj2", "ui", "kamehamehaha", "fp",
    "kid", "six_path", "anbu", "thelast", "egghead", "elbaf",
}
SPORT_WORDS = {
    "muay", "muai", "box", "boxe", "futebol", "volei", "capoeira",
    "jiu", "taekwondo", "parkour", "patins",
}
BEACH_WORDS = {"praia", "praiaa", "praiero", "verao", "molhado"}
FANTASY_WORDS = {
    "grimm", "cavaleiro", "trobio", "dracula", "angelical", "astronauta",
    "monge", "oriental", "miau", "cacador", "alice", "bruxa", "devil",
    "hallowen", "maga", "magaa", "realeza", "magico", "yasuo", "elfa",
    "gutts", "rainha", "batalha",
}

DISPLAY_WORDS = {
    "ano": "Ano", "novo": "Novo", "chines": "Chines", "muay": "Muay",
    "thai": "Thai", "jiu": "Jiu", "jitsu": "Jitsu", "ssj": "SSJ",
    "ssj2": "SSJ2", "ui": "Instinto Superior", "fp": "Forma Padrao",
    "six": "Seis", "path": "Caminhos", "thelast": "The Last",
    "hallowen": "Halloween", "verao": "Verao", "cha": "Cha",
}

RARITIES = {
    "Verde": (1, 4, (7800, 9800), (1850, 2250), (480, 610), (0.10, 0.14)),
    "Azul": (2, 4, (9300, 11500), (2150, 2650), (570, 700), (0.14, 0.18)),
    "Roxo": (3, 5, (10800, 13500), (2550, 3200), (650, 820), (0.17, 0.22)),
}
CLASSES = ("tank", "atk", "skill", "assassino", "suporte")

SOURCE_OVERRIDES = {
    "barba_branca_guardiao.png": {
        "rarity": "Roxo", "code": 3, "stars": 5, "hp": 14800,
        "atk": 2600, "physical": 940, "magical": 900, "crit": .12,
        "class": "tank", "damage": 1, "ultimate": 5,
    },
    "kaido_armadura_camadas.png": {
        "rarity": "Roxo", "code": 3, "stars": 5, "hp": 15500,
        "atk": 2500, "physical": 980, "magical": 920, "crit": .12,
        "class": "tank", "damage": 1, "ultimate": 5,
    },
    "gojo_batalha.png": {"class": "skill"},
    "zoro_asura_manga.png": {"class": "assassino"},
    "zoro_capa_negra.png": {"class": "atk"},
    "zoro_inverno.png": {"class": "atk"},
    "zoro_ronin_negro.png": {"class": "atk"},
}


def lua_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def split_identity(path: Path) -> tuple[str, str, str]:
    stem = path.stem.lower()
    if stem.endswith(".png"):
        stem = stem[:-4]
    key, suffix = "", ""
    for candidate in sorted(CHARACTERS, key=len, reverse=True):
        if stem == candidate:
            key = candidate
            break
        if stem.startswith(candidate + "_"):
            key, suffix = candidate, stem[len(candidate) + 1:]
            break
        numbered = re.fullmatch(re.escape(candidate) + r"(\d+)", stem)
        if numbered:
            key, suffix = candidate, "original_" + numbered.group(1)
            break
    if not key:
        raise ValueError(f"prefixo de personagem desconhecido: {path.name}")
    suffix = re.sub(r"(?<=[a-z])(?=\d+$)", "_", suffix)
    return key, suffix, stem


def display_theme(suffix: str, stem: str) -> str:
    if not suffix:
        number = re.search(r"(\d+)$", stem)
        return "Original " + number.group(1) if number else "Original"
    words = [DISPLAY_WORDS.get(word, word.capitalize()) for word in suffix.split("_")]
    return " ".join(words)


def category_for(suffix: str) -> str:
    words = set(suffix.split("_")) if suffix else {""}
    if words & SPORT_WORDS:
        return "Esporte"
    if words & BEACH_WORDS:
        return "Praia"
    if "natal" in words or "carnaval" in words or "pascoa" in words \
            or "valentine" in words or {"ano", "novo"} <= words or "chines" in words:
        return "Festivo"
    if words & FANTASY_WORDS:
        return "Fantasia"
    if "escola" in words or "escolar" in words or "estudante" in words \
            or "professora" in words:
        return "Escolar"
    if "doceria" in words or "doce" in words or "cha" in words:
        return "Gastronomia"
    if "mafia" in words or "mafioso" in words:
        return "Mafia"
    if "onsen" in words:
        return "Onsen"
    if suffix in ORIGINAL_WORDS:
        return "Original"
    return "Casual"


def normalize_fullbody(image: Image.Image) -> Image.Image:
    image = image.convert("RGBA")
    bbox = image.getchannel("A").getbbox()
    if bbox:
        image = image.crop(bbox)
    scale = min(460 / image.width, 540 / image.height)
    size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
    image = image.resize(size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (480, 560), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((480 - size[0]) // 2, 550 - size[1]))
    return canvas


def make_portrait(image: Image.Image) -> Image.Image:
    image = image.convert("RGBA")
    bbox = image.getchannel("A").getbbox()
    if bbox:
        image = image.crop(bbox)
    side = max(1, min(image.width, image.height))
    left = max(0, (image.width - side) // 2)
    crop = image.crop((left, 0, left + side, side))
    return crop.resize((220, 220), Image.Resampling.LANCZOS)


def stats_for(char_id: int, source_name: str = "") -> dict[str, object]:
    rng = random.Random(char_id * 7919 + 20260714)
    rarity = rng.choices(("Verde", "Azul", "Roxo"), (35, 45, 20), k=1)[0]
    code, stars, hp_range, atk_range, defense_range, crit_range = RARITIES[rarity]
    hp, atk, defense = rng.randint(*hp_range), rng.randint(*atk_range), rng.randint(*defense_range)
    magical = round(defense * rng.uniform(0.78, 1.05))
    crit = round(rng.uniform(*crit_range), 2)
    char_class = rng.choice(CLASSES)
    stats = {
        "rarity": rarity, "code": code, "stars": stars, "hp": hp, "atk": atk,
        "physical": defense, "magical": magical, "crit": crit, "class": char_class,
        "damage": rng.choice((1, 2)), "ultimate": rng.choice((3, 5, 6, 11, 14)),
    }
    stats.update(SOURCE_OVERRIDES.get(source_name.lower(), {}))
    return stats


def existing_indices() -> dict[str, int]:
    """Preserva IDs ao adicionar arquivos novos na pasta-fonte."""
    if not ROSTER.exists():
        return {}
    text = ROSTER.read_text(encoding="utf-8")
    pattern = re.compile(
        r'id\s*=\s*(\d+).*?sourceFile\s*=\s*"([^"]+)".*?'
        r'fullbody\s*=\s*"skin_ready_(\d+)\.png"'
    )
    indices = {}
    for char_id, source, asset_index in pattern.findall(text):
        index = int(asset_index)
        if int(char_id) == ID_BASE + index:
            indices[source.lower()] = index
    return indices


def emit_roster(entries: list[dict[str, object]]) -> None:
    lines = [
        "-- GERADO por tools/import_ready_skins.py. Nao editar manualmente.",
        "-- Origem: C:/Users/admin/Desktop/personagens/prontos (arquivos do usuario).",
        "return {",
    ]
    for entry in entries:
        s = entry["stats"]
        lines.append(
            "    { id = %(id)d, anime = \"%(anime)s\", name = \"%(name)s\", "
            "baseCharacter = \"%(base)s\", skinTheme = \"%(theme)s\", "
            "skinCategory = \"%(category)s\", assetOrigin = \"user_ready_folder\", "
            "sourceFile = \"%(source)s\", faction = \"Colecao Curada\", unitType = 1, "
            "rarityCode = %(code)d, rarityName = \"%(rarity)s\", stars = %(stars)d, "
            "recruitable = true, hpBase = %(hp)d, atkBase = %(atk)d, "
            "defPhysicalBase = %(physical)d, defMagicalBase = %(magical)d, "
            "critRateBase = %(crit).2f, critResistBase = %(crit_resist).2f, "
            "dodgeBase = 0.05, accuracyBase = 0.06, blockBase = 0.03, "
            "growthHp = %(growth_hp).2f, growthAtk = %(growth_atk).2f, "
            "growthDefPhysical = %(growth_physical).2f, growthDefMagical = %(growth_magical).2f, "
            "normalSkillId = 1, ultimateSkillId = %(ultimate)d, recruitCost = 0, "
            "startingLevel = 1, damageType = %(damage)d, charType = \"%(class)s\", "
            "typeIcon = \"type_%(class)s.png\", portrait = \"%(portrait)s\", "
            "fullbody = \"%(fullbody)s\" }," % {
                **entry,
                **s,
                "anime": lua_string(str(entry["anime"])),
                "name": lua_string(str(entry["name"])),
                "base": lua_string(str(entry["base"])),
                "theme": lua_string(str(entry["theme"])),
                "category": lua_string(str(entry["category"])),
                "source": lua_string(str(entry["source"])),
                "crit_resist": float(s["crit"]) * 0.3,
                "growth_hp": int(s["hp"]) * 0.009,
                "growth_atk": int(s["atk"]) * 0.009,
                "growth_physical": int(s["physical"]) * 0.009,
                "growth_magical": int(s["magical"]) * 0.009,
            }
        )
    lines.extend(("}", ""))
    ROSTER.write_text("\n".join(lines), encoding="utf-8")


def emit_report(entries: list[dict[str, object]]) -> None:
    by_character = Counter(str(entry["base"]) for entry in entries)
    by_anime = Counter(str(entry["anime"]) for entry in entries)
    by_category = Counter(str(entry["category"]) for entry in entries)
    lines = [
        "# Skins prontas importadas em 2026-07-14", "",
        f"Total: **{len(entries)} skins**.", "", "## Por personagem", "",
    ]
    for name, count in sorted(by_character.items(), key=lambda item: (-item[1], item[0])):
        label = "skin" if count == 1 else "skins"
        lines.append(f"- {name}: {count} {label}")
    lines.extend(("", "## Por anime", ""))
    for name, count in sorted(by_anime.items(), key=lambda item: (-item[1], item[0])):
        lines.append(f"- {name}: {count}")
    lines.extend(("", "## Por categoria", ""))
    for name, count in sorted(by_category.items(), key=lambda item: (-item[1], item[0])):
        lines.append(f"- {name}: {count}")
    lines.extend(("", "Os fontes da pasta `personagens/prontos` nao foram modificados.", ""))
    REPORT.write_text("\n".join(lines), encoding="utf-8")


def create_jujutsu_banner(entries: list[dict[str, object]]) -> None:
    by_source = {str(entry["source"]).lower(): entry for entry in entries}
    gojo = by_source["gojo.png"]
    sukuna = by_source["sukuna.png"]
    width, height = 960, 360
    banner = Image.new("RGBA", (width, height), (12, 14, 24, 255))
    pixels = banner.load()
    for y in range(height):
        for x in range(width):
            t = x / (width - 1)
            edge = abs(t - 0.5) * 2
            red = round(16 + 65 * max(0, (t - 0.45) / 0.55))
            blue = round(42 + 64 * max(0, (0.55 - t) / 0.55))
            shade = round(15 * (1 - edge))
            pixels[x, y] = (red + shade, 14 + shade // 3, blue + shade, 255)

    draw = ImageDraw.Draw(banner, "RGBA")
    draw.polygon(((350, 0), (620, 0), (500, height), (230, height)),
                 fill=(238, 232, 212, 24))
    draw.polygon(((430, 0), (520, 0), (420, height), (330, height)),
                 fill=(255, 255, 255, 20))
    for y in range(12, height, 18):
        for x in range(12, width, 18):
            distance = abs(x - width / 2) / (width / 2)
            alpha = round(26 * distance)
            draw.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(245, 238, 218, alpha))
    for radius, alpha in ((88, 20), (66, 30), (45, 48), (25, 80)):
        draw.ellipse((480 - radius, 178 - radius, 480 + radius, 178 + radius),
                     outline=(210, 230, 255, alpha), width=4)
    draw.line(((410, 335), (540, 25)), fill=(240, 245, 255, 90), width=5)

    def paste_figure(entry: dict[str, object], x: int, target_height: int, mirror: bool) -> None:
        with Image.open(HUD / str(entry["fullbody"])) as source:
            source = source.convert("RGBA")
            bbox = source.getchannel("A").getbbox()
            if bbox:
                source = source.crop(bbox)
            scale = target_height / source.height
            source = source.resize((round(source.width * scale), target_height), Image.Resampling.LANCZOS)
            if mirror:
                source = source.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            banner.alpha_composite(source, (x, height - target_height + 8))

    paste_figure(gojo, 110, 350, False)
    paste_figure(sukuna, 620, 342, True)
    draw = ImageDraw.Draw(banner, "RGBA")
    draw.rectangle((0, 0, width, 5), fill=(238, 224, 185, 220))
    draw.rectangle((0, height - 5, width, height), fill=(115, 28, 42, 230))
    banner.convert("RGB").save(BANNER, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    args = parser.parse_args()
    files = sorted(args.source.glob("*.png"), key=lambda path: path.name.lower())
    if not files:
        raise SystemExit(f"Nenhum PNG encontrado em {args.source}")

    entries = []
    known_indices = existing_indices()
    next_index = max(known_indices.values(), default=0) + 1
    for path in files:
        if path.name.lower() in EXCLUDED_SOURCE_FILES:
            continue
        index = known_indices.get(path.name.lower())
        if index is None:
            index = next_index
            next_index += 1
        key, suffix, stem = split_identity(path)
        base, anime = CHARACTERS[key]
        theme = display_theme(suffix, stem)
        asset_name = f"skin_ready_{index:03d}.png"
        portrait_name = f"skin_ready_{index:03d}_p.png"
        with Image.open(path) as image:
            normalize_fullbody(image).save(HUD / asset_name, optimize=True)
        with Image.open(path) as image:
            make_portrait(image).save(HUD / portrait_name, optimize=True)
        entries.append({
            "id": ID_BASE + index, "anime": anime, "base": base,
            "name": f"{base} ({theme})", "theme": theme,
            "category": category_for(suffix), "source": path.name,
            "fullbody": asset_name, "portrait": portrait_name,
            "stats": stats_for(ID_BASE + index, path.name),
        })

    entries.sort(key=lambda entry: int(entry["id"]))

    emit_roster(entries)
    emit_report(entries)
    create_jujutsu_banner(entries)
    print(f"Importadas {len(entries)} skins")
    print(f"Roster: {ROSTER}")
    print(f"Relatorio: {REPORT}")
    print(f"Banner: {BANNER}")


if __name__ == "__main__":
    main()
