#!/usr/bin/env python3
"""
import_items.py - importa o catalogo organizado em gacha-materiais/geral/itens e gera o
novo items.lua (uso pessoal/estudo).

Categorias: Comida, Pedras (upar atributo), Stamina, XP, Artefatos, Baús.
Ordens pedidas:
  - Pedras (fraca->forte): green, blue, purple, yellow, red  (x niveis 1..3)
  - XP    (fraca->forte): low, common, big, large, giant, ultra
Tambem importa os 3 icones de TIPO de personagem (type_atk/def/skill.png).

Efeitos: comida e potes de stamina restauram stamina (campo staminaRestore).
Pedras/XP guardam metadados (stoneTier/xpValue) pro sistema de progressao futuro.

Substitui items.lua e o inventario default do shared_state pelos itens NOVOS.
Guarda a lista de imagens antigas em tools/_old_item_imgs.txt (pra remocao depois).
NAO apaga nada aqui.
"""
import os
import re
import glob
import random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = r"A:/Projetos/gacha-materiais/geral/itens"
UI_BASE = r"A:/Projetos/gacha-materiais/geral/ui"
HUD = os.path.abspath(os.path.join(HERE, "..", "cliente", "res", "hud"))
APP = os.path.abspath(os.path.join(HERE, "..", "cliente", "src", "app"))
ITEMS_LUA = os.path.join(APP, "items.lua")
SHARED = os.path.join(APP, "shared_state.lua")

ICON = 100  # tamanho padrao do icone de item

RARITY_PRICE = {
    "Branco": ("coin", 500),
    "Verde":  ("coin", 2500),
    "Azul":   ("diamond", 25),
    "Roxo":   ("diamond", 70),
}


SKIPPED = []
_ASSET_INDEX = None


def usable_pngs(folder):
    """Lista PNGs sem incluir copias explicitamente marcadas para revisao."""
    files = glob.glob(os.path.join(folder, "**", "*.png"), recursive=True)
    blocked = {"duplicados", "revisar", "revisar_sem_categoria"}
    return sorted(path for path in files if not blocked.intersection(
        part.lower() for part in os.path.normpath(path).split(os.sep)
    ))


def find_asset(stem):
    """Encontra o primeiro asset pelo nome canonico, ignorando hash de catalogacao."""
    global _ASSET_INDEX
    if _ASSET_INDEX is None:
        _ASSET_INDEX = {}
        for search_root in (BASE, UI_BASE):
            for path in usable_pngs(search_root):
                filename = os.path.splitext(os.path.basename(path))[0]
                canonical = filename.split("__", 1)[0]
                _ASSET_INDEX.setdefault(canonical, path)
    return _ASSET_INDEX.get(stem)

def fit_icon(src_path, dst_path, size=ICON):
    """importa 1 icone; devolve True/False (pula imagem truncada/corrompida)."""
    try:
        im = Image.open(src_path).convert("RGBA")
        im.thumbnail((size, size), Image.LANCZOS)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        canvas.paste(im, ((size - im.width) // 2, (size - im.height) // 2), im)
        canvas.save(dst_path)
        return True
    except Exception:
        SKIPPED.append(os.path.basename(src_path))
        return False


def copy_rgba(src_path, dst_path):
    Image.open(src_path).convert("RGBA").save(dst_path)


def lua_str(s):
    return '"' + s.replace('"', '\\"') + '"'


def emit_item(it):
    parts = [f'key = {lua_str(it["key"])}', f'img = {lua_str(it["img"])}',
             f'name = {lua_str(it["name"])}', f'rarity = {lua_str(it["rarity"])}',
             f'category = {lua_str(it["category"])}',
             f'price = {it["price"]}', f'currency = {lua_str(it["currency"])}']
    for meta in ("staminaRestore", "xpValue", "stoneTier", "stoneColor", "stoneLevel", "gearSlot"):
        if meta in it:
            parts.append(f'{meta} = {it[meta]}' if not isinstance(it[meta], str) else f'{meta} = {lua_str(it[meta])}')
    if "desc" in it:
        parts.append(f'desc = {lua_str(it["desc"])}')
    return "    { " + ", ".join(parts) + " },"


def build():
    items = []
    invqty = {}   # key -> quantidade inicial (pra testar a mochila cheia)

    # ---------------- COMIDA (55) ----------------
    foods = usable_pngs(os.path.join(BASE, "comida"))
    for i, src in enumerate(foods, 1):
        key = f"food_{i:02d}"
        img = f"{key}.png"
        if not fit_icon(src, os.path.join(HUD, img)):
            continue
        rar = ["Branco", "Branco", "Verde", "Azul"][i % 4]
        cur, price = RARITY_PRICE[rar]
        items.append(dict(key=key, img=img, name=f"Comida {i:02d}", rarity=rar,
                          category="Comida", price=price, currency=cur,
                          staminaRestore=15 + (i % 4) * 10,
                          desc="Restaura um pouco de stamina."))
        invqty[key] = 12

    # ---------------- PEDRAS (green<blue<purple<yellow<red, niveis 1..3) ----------------
    order = ["green", "blue", "purple", "yellow", "red"]
    pt = {"green": "Verde", "blue": "Azul", "purple": "Roxa", "yellow": "Amarela", "red": "Vermelha"}
    rar_of = {"green": "Branco", "blue": "Verde", "purple": "Azul", "yellow": "Roxo", "red": "Roxo"}
    for ci, color in enumerate(order):
        for lvl in (1, 2, 3):
            src = find_asset(f"{color}{lvl}")
            if not src:
                continue
            key = f"stone_{color}{lvl}"
            img = f"{key}.png"
            if not fit_icon(src, os.path.join(HUD, img)):
                continue
            rar = rar_of[color]
            cur, price = RARITY_PRICE[rar]
            tier = ci * 3 + lvl  # 1..15, fraca->forte
            items.append(dict(key=key, img=img, name=f"Pedra {pt[color]} {['I','II','III'][lvl-1]}",
                              rarity=rar, category="Pedras", price=price * lvl, currency=cur,
                              stoneTier=tier, stoneColor=lua_str(color).strip('"'), stoneLevel=lvl,
                              desc="Usada pra subir atributos de personagem."))
            invqty[key] = 8

    # ---------------- STAMINA (3) ----------------
    st_names = ["I", "II", "III"]
    st_restore = [100, 250, 600]
    st_rar = ["Branco", "Verde", "Azul"]
    for i in (1, 2, 3):
        src = find_asset(f"pote{i}")
        if not src:
            continue
        key = f"stamina_{i}"
        img = f"{key}.png"
        if not fit_icon(src, os.path.join(HUD, img)):
            continue
        rar = st_rar[i - 1]
        cur, price = RARITY_PRICE[rar]
        items.append(dict(key=key, img=img, name=f"Poção de Stamina {st_names[i-1]}",
                          rarity=rar, category="Stamina", price=price, currency=cur,
                          staminaRestore=st_restore[i - 1],
                          desc=f"Restaura {st_restore[i-1]} de stamina."))
        invqty[key] = 15

    # ---------------- XP (low<common<big<large<giant<ultra) ----------------
    xp_order = ["low", "common", "big", "large", "giant", "ultra"]
    xp_pt = {"low": "Baixo", "common": "Comum", "big": "Grande", "large": "Enorme",
             "giant": "Gigante", "ultra": "Ultra"}
    xp_rar = ["Branco", "Verde", "Verde", "Azul", "Azul", "Roxo"]
    xp_val = [200, 500, 1200, 3000, 8000, 20000]
    for i, nm in enumerate(xp_order):
        src = find_asset(nm)
        if not src:
            continue
        key = f"xp_{nm}"
        img = f"{key}.png"
        if not fit_icon(src, os.path.join(HUD, img)):
            continue
        rar = xp_rar[i]
        cur, price = RARITY_PRICE[rar]
        items.append(dict(key=key, img=img, name=f"Essência de XP ({xp_pt[nm]})",
                          rarity=rar, category="XP", price=price, currency=cur,
                          xpValue=xp_val[i], desc=f"Concede {xp_val[i]} de XP a um personagem."))
        invqty[key] = 10

    # ---------------- ARTEFATOS (104) ----------------
    # gearSlot: cada artefato pertence a UM slot tipado do personagem
    # (CharacterDetail, decisao do usuario 2026-07-16); ciclo deterministico
    # pelo numero do artefato pra sobreviver a regeneracoes.
    GEAR_ORDER = ["anel", "capacete", "bota", "peitoral", "luva", "colar"]
    GEAR_LABEL = {"anel": "Anel", "capacete": "Capacete", "bota": "Bota",
                  "peitoral": "Peitoral", "luva": "Luva", "colar": "Colar"}
    arts = usable_pngs(os.path.join(BASE, "artefatos_e_itens", "artefatos"))
    for i, src in enumerate(arts, 1):
        key = f"artifact_{i:03d}"
        img = f"{key}.png"
        if not fit_icon(src, os.path.join(HUD, img)):
            continue
        rar = ["Branco", "Verde", "Azul", "Roxo"][i % 4]
        cur, price = RARITY_PRICE[rar]
        slot = GEAR_ORDER[(i - 1) % 6]
        items.append(dict(key=key, img=img, name=f"Artefato {i:03d}", rarity=rar,
                          category="Artefatos", price=price, currency=cur,
                          gearSlot=slot,
                          desc=f"Equipável no slot {GEAR_LABEL[slot]} (bônus % por raridade)."))
        invqty[key] = 4

    # ---------------- BAUS (3; icones ja existentes em res/hud, nao gerados) ----------------
    # InventoryActions.useDirect abre "Baús" rendendo 3x-6x o price na currency
    # do item; a missao diaria "Abra 1 bau" e a questline dependem da categoria.
    chests = [
        ("chest_bronze", "chest_bronze.png", "Baú de Bronze", "Branco",
         "Abrir rende de 3x a 6x o valor do baú em moedas."),
        ("chest_gift", "icon_gift_box.png", "Baú de Presente", "Verde",
         "Abrir rende de 3x a 6x o valor do baú em moedas."),
        ("chest_premium", "op_gift.png", "Baú Premium", "Azul",
         "Abrir rende de 3x a 6x o valor do baú em diamantes."),
    ]
    for key, img, name, rar, desc in chests:
        if not os.path.exists(os.path.join(HUD, img)):
            continue
        cur, price = RARITY_PRICE[rar]
        items.append(dict(key=key, img=img, name=name, rarity=rar,
                          category="Baús", price=price, currency=cur, desc=desc))
        invqty[key] = 2

    # ---------------- ICONES DE TIPO ----------------
    tmap = {"xz_sx_icon_1.png": "type_atk.png", "xz_sx_icon_2.png": "type_def.png",
            "xz_sx_icon_3.png": "type_skill.png"}
    for srcname, dst in tmap.items():
        src = find_asset(os.path.splitext(srcname)[0])
        if src:
            copy_rgba(src, os.path.join(HUD, dst))

    return items, invqty


def capture_old_imgs():
    if not os.path.exists(ITEMS_LUA):
        return []
    txt = open(ITEMS_LUA, encoding="utf-8").read()
    imgs = sorted(set(re.findall(r'img\s*=\s*"([^"]+)"', txt)
                      + re.findall(r'openImg\s*=\s*"([^"]+)"', txt)))
    with open(os.path.join(HERE, "_old_item_imgs.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(imgs))
    return imgs


def write_items_lua(items):
    lines = ["-- items.lua  (GERADO por tools/import_items.py -- NAO editar a mao)",
             "-- Catalogo de itens importado de gacha-materiais/geral/itens (uso pessoal/estudo).",
             "-- Categorias: Comida, Pedras, Stamina, XP, Artefatos, Baús.",
             "local ITEMS = {"]
    lines += [emit_item(it) for it in items]
    lines += ["}", "", "return ITEMS", ""]
    open(ITEMS_LUA, "w", encoding="utf-8").write("\n".join(lines))


def patch_inventory(invqty):
    text = open(SHARED, encoding="utf-8").read()
    marker = "inventory = {"
    i = text.index(marker)
    k = i + len(marker) - 1
    depth = 0
    while k < len(text):
        if text[k] == "{":
            depth += 1
        elif text[k] == "}":
            depth -= 1
            if depth == 0:
                break
        k += 1
    body = "inventory = {\n"
    for key in invqty:
        body += f"        {key} = {invqty[key]},\n"
    body += "    }"
    new = text[:i] + body + text[k + 1:]
    open(SHARED, "w", encoding="utf-8").write(new)


def main():
    old = capture_old_imgs()
    items, invqty = build()
    write_items_lua(items)
    patch_inventory(invqty)
    from collections import Counter
    dist = Counter(it["category"] for it in items)
    print(f"Gerados {len(items)} itens -> {dict(dist)}")
    print(f"items.lua reescrito; inventario default do shared_state atualizado ({len(invqty)} chaves).")
    print(f"{len(old)} imagens de item ANTIGAS anotadas em tools/_old_item_imgs.txt (remover depois).")
    print("Icones de tipo: type_atk.png / type_def.png / type_skill.png")
    if SKIPPED:
        print(f"PULADAS (origem truncada, {len(SKIPPED)}): {SKIPPED}")


if __name__ == "__main__":
    main()
