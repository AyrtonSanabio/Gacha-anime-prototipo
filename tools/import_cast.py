#!/usr/bin/env python3
"""
import_cast.py - importa um elenco de personagens pro jogo, POR ANIME
(uso PESSOAL/ESTUDO, sem publicacao comercial -- decisao do usuario).

Uso:
  python import_cast.py                                   # One Piece (padrao, recria o elenco atual)
  python import_cast.py --anime "Naruto" --src A:/pasta   # importa um anime novo
  (slug e id-base vem do registro em cliente/src/app/logic/animes.lua;
   pode sobrescrever com --slug/--id-base se precisar)

O que faz, pra cada imagem da pasta:
  1) normaliza a arte -> res/hud/<prefixo>NNN.png  (corpo inteiro 480x560, pes no rodape)
  2) recorta retrato  -> res/hud/<prefixo>NNN_p.png (220x220, cabeca/busto)
  3) gera cliente/src/app/logic/roster_<slug>.lua (uma entrada por personagem,
     ids = id_base + 1..N, stats deterministicos por raridade, campo anime)

roster_data.lua e um AGREGADOR que soma os roster_<slug>.lua dos animes
registrados em animes.lua -- este script NUNCA mexe nos rosters dos outros
animes.
"""
import os
import re
import glob
import random
import argparse
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_SRC = r"A:/Projetos/gacha-materiais/onepiece/fontes_brutas/apk/Characters"
HUD = os.path.abspath(os.path.join(HERE, "..", "cliente", "res", "hud"))
LOGIC = os.path.abspath(os.path.join(HERE, "..", "cliente", "src", "app", "logic"))
ANIMES_LUA = os.path.join(LOGIC, "animes.lua")

CANVAS_W, CANVAS_H = 480, 560
PORTRAIT = 220

# raridade: (code, nome, estrelas, ranges de stat base)
RARITIES = {
    "Branco": dict(code=0, stars=3, hp=(6000, 8200),  atk=(1400, 1850), dfp=(380, 500), crit=(0.07, 0.10)),
    "Verde":  dict(code=1, stars=4, hp=(7500, 9800),  atk=(1800, 2250), dfp=(470, 610), crit=(0.10, 0.14)),
    "Azul":   dict(code=2, stars=4, hp=(9000, 11500), atk=(2100, 2650), dfp=(560, 700), crit=(0.14, 0.18)),
    "Roxo":   dict(code=3, stars=5, hp=(10500, 13500), atk=(2500, 3200), dfp=(640, 820), crit=(0.17, 0.22)),
}
FACTIONS = ["Facção A", "Facção B", "Facção C", "Facção D"]


def load_anime_registry():
    """le animes.lua (formato gerado por nos, uma entrada por linha) pra puxar
    slug e idBase do anime pedido sem depender de interpretador Lua."""
    reg = {}
    try:
        text = open(ANIMES_LUA, encoding="utf-8").read()
        for m in re.finditer(
                r'\{\s*name\s*=\s*"([^"]+)"\s*,\s*slug\s*=\s*"([^"]+)"\s*,\s*idBase\s*=\s*(\d+)', text):
            reg[m.group(1)] = dict(slug=m.group(2), id_base=int(m.group(3)))
    except OSError:
        pass
    return reg


def rarity_assignment(n, seed):
    """distribui raridades entre n personagens (mais comuns, poucos raros),
    de forma deterministica."""
    counts = {"Branco": round(n * 0.35), "Verde": round(n * 0.32),
              "Azul": round(n * 0.22), "Roxo": 0}
    counts["Roxo"] = n - sum(counts.values())  # o resto
    bag = []
    for name, c in counts.items():
        bag += [name] * max(0, c)
    while len(bag) < n:
        bag.append("Branco")
    bag = bag[:n]
    random.Random(seed).shuffle(bag)
    return bag


def gen_char(idnum, localnum, rarity, anime, prefix):
    r = RARITIES[rarity]
    rng = random.Random(idnum * 7919 + 13)
    hp = rng.randint(*r["hp"])
    atk = rng.randint(*r["atk"])
    dfp = rng.randint(*r["dfp"])
    dfm = round(dfp * 0.8)
    crit = round(rng.uniform(*r["crit"]), 2)
    dmg_type = 1 if idnum % 2 == 0 else 2
    ctype = rng.choice(["tank", "atk", "skill", "assassino", "suporte"])  # classe unica (5 classes, 2026-07-10)
    return {
        "anime": anime,
        "charType": ctype,
        "typeIcon": f"type_{ctype}.png",
        "id": idnum,
        "name": f"Herói {idnum:03d}",
        "faction": FACTIONS[idnum % len(FACTIONS)],
        "unitType": 1,
        "rarityCode": r["code"],
        "rarityName": rarity,
        "stars": r["stars"],
        "recruitable": True,
        "hpBase": hp, "atkBase": atk, "defPhysicalBase": dfp, "defMagicalBase": dfm,
        "critRateBase": crit, "critResistBase": round(crit * 0.3, 2),
        "dodgeBase": round(rng.uniform(0.02, 0.09), 2), "accuracyBase": round(rng.uniform(0.02, 0.11), 2),
        "blockBase": round(rng.uniform(0.0, 0.06), 2),
        "growthHp": round(hp * 0.009, 2), "growthAtk": round(atk * 0.009, 2),
        "growthDefPhysical": round(dfp * 0.009, 2), "growthDefMagical": round(dfm * 0.009, 2),
        "normalSkillId": rng.choice([1, 2, 4, 12, 16, 21]),
        "ultimateSkillId": rng.choice([3, 5, 6]),
        "recruitCost": 0, "startingLevel": 1, "damageType": dmg_type,
        "portrait": f"{prefix}{localnum:03d}_p.png",
        "fullbody": f"{prefix}{localnum:03d}.png",
    }


def normalize_fullbody(im):
    im = im.convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    w, h = im.size
    scale = CANVAS_H / h
    if w * scale > CANVAS_W:
        scale = CANVAS_W / w
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    im = im.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    canvas.paste(im, ((CANVAS_W - nw) // 2, CANVAS_H - nh), im)
    return canvas


def make_portrait(im):
    """recorta um quadrado da parte de cima (cabeca/busto) do conteudo."""
    im = im.convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    w, h = im.size
    side = min(w, h) if h <= w else w  # quadrado com a largura do personagem
    side = min(side, h)
    crop = im.crop((0, 0, w, side))          # topo, altura = side
    # centra na largura num quadrado side x side
    sq = Image.new("RGBA", (w, side), (0, 0, 0, 0))
    sq.paste(crop, (0, 0), crop)
    return sq.resize((PORTRAIT, PORTRAIT), Image.LANCZOS)


def lua_bool(b):
    return "true" if b else "false"


def emit_roster_lua(chars, slug):
    path = os.path.join(LOGIC, f"roster_{slug}.lua")
    lines = [
        f"-- roster_{slug}.lua  (GERADO por tools/import_cast.py -- NAO editar a mao)",
        "-- Elenco importado (uso pessoal/estudo).",
        "-- Stats gerados por raridade de forma deterministica; da pra recalibrar depois.",
        "return {",
    ]
    for c in chars:
        lines.append(
            "    {{ id = {id}, anime = \"{anime}\", name = \"{name}\", faction = \"{faction}\", unitType = {unitType}, "
            "rarityCode = {rarityCode}, rarityName = \"{rarityName}\", stars = {stars}, recruitable = {rec}, "
            "hpBase = {hpBase}, atkBase = {atkBase}, defPhysicalBase = {defPhysicalBase}, defMagicalBase = {defMagicalBase}, "
            "critRateBase = {critRateBase}, critResistBase = {critResistBase}, dodgeBase = {dodgeBase}, "
            "accuracyBase = {accuracyBase}, blockBase = {blockBase}, "
            "growthHp = {growthHp}, growthAtk = {growthAtk}, growthDefPhysical = {growthDefPhysical}, growthDefMagical = {growthDefMagical}, "
            "normalSkillId = {normalSkillId}, ultimateSkillId = {ultimateSkillId}, recruitCost = {recruitCost}, "
            "startingLevel = {startingLevel}, damageType = {damageType}, "
            "charType = \"{charType}\", typeIcon = \"{typeIcon}\", "
            "portrait = \"{portrait}\", fullbody = \"{fullbody}\" }},".format(
                rec=lua_bool(c["recruitable"]), **c)
        )
    lines.append("}")
    lines.append("")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    return path


def main():
    ap = argparse.ArgumentParser(description="importa elenco de personagens por anime")
    ap.add_argument("--anime", default="One Piece", help='nome do anime (igual ao animes.lua, ex. "Naruto")')
    ap.add_argument("--src", default=None, help="pasta com os PNG dos personagens")
    ap.add_argument("--slug", default=None, help="sobrescreve o slug do registro")
    ap.add_argument("--id-base", type=int, default=None, help="sobrescreve o idBase do registro")
    args = ap.parse_args()

    reg = load_anime_registry()
    if args.anime not in reg and (args.slug is None or args.id_base is None):
        print(f'Anime "{args.anime}" nao esta em animes.lua -- registre la primeiro')
        print("Registrados:", ", ".join(sorted(reg)) or "(nenhum)")
        return
    slug = args.slug or reg[args.anime]["slug"]
    id_base = args.id_base if args.id_base is not None else reg[args.anime]["id_base"]
    src = args.src or (DEFAULT_SRC if slug == "one_piece" else None)
    if not src:
        print("--src e obrigatorio pra animes novos (pasta com os PNG)")
        return
    # One Piece mantem o prefixo original char_ (compatibilidade com os saves
    # e com os assets ja importados); animes novos ganham prefixo proprio
    prefix = "char_" if slug == "one_piece" else f"char_{slug}_"

    files = sorted(glob.glob(os.path.join(src, "*.png")))
    if not files:
        print("Nenhuma imagem em", src)
        return
    rarities = rarity_assignment(len(files), seed=20260709 + id_base)
    chars = []
    for idx, path in enumerate(files, 1):
        try:
            im = Image.open(path)
            normalize_fullbody(im).save(os.path.join(HUD, f"{prefix}{idx:03d}.png"))
            make_portrait(Image.open(path)).save(os.path.join(HUD, f"{prefix}{idx:03d}_p.png"))
        except Exception as e:
            print(f"  [ERRO] {os.path.basename(path)}: {e}")
            continue
        chars.append(gen_char(id_base + idx, idx, rarities[idx - 1], args.anime, prefix))
    out = emit_roster_lua(chars, slug)
    from collections import Counter
    dist = Counter(c["rarityName"] for c in chars)
    print(f"Importados {len(chars)} personagens ({args.anime}) -> res/hud/{prefix}NNN(.png/_p.png)")
    print(f"  raridades: {dict(dist)}")
    print(f"  gerado: {out} (ids {id_base + 1}..{id_base + len(chars)})")


if __name__ == "__main__":
    main()
