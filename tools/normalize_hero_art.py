#!/usr/bin/env python3
"""
normalize_hero_art.py

Deixa as artes de personagem do hub TODAS DO MESMO TAMANHO na tela.

Problema que resolve: alguns PNGs sao quadrados com muita margem transparente
em volta do personagem (ex.: opa1/2/3/8, 450x450) e outros sao recortes justos
(fullbody_unit09/10). Escalados pela altura do arquivo, uns ficam gigantes e
outros minusculos. Aqui a gente:
  1) apara a margem transparente (bounding box do que nao e transparente);
  2) reescala pra uma altura unica;
  3) centraliza numa tela unica (mesma largura/altura pra todos),
     com os pes no rodape.
Assim, quando o jogo planta a figura pela altura, TODAS saem do mesmo tamanho
e alinhadas pelo chao.

Uso:
    python normalize_hero_art.py                 # normaliza a lista padrao do hub
    python normalize_hero_art.py a.png b.png     # normaliza arquivos especificos

Faz backup dos originais em res/hud/_hub_art_orig/ antes de sobrescrever.
So depende de Pillow (PIL).
"""
import os
import sys
import shutil
from PIL import Image

HUD = os.path.join(os.path.dirname(__file__), "..", "cliente", "res", "hud")
HUD = os.path.abspath(HUD)

# artes de corpo inteiro usadas no hub (campo `fullbody` em CharacterData.lua)
DEFAULT_FILES = [
    "opa1.png", "opa2.png", "opa3.png", "opa8.png",
    "fullbody_unit09.png", "fullbody_unit10.png",
]

# TELA FIXA: toda arte vira exatamente CANVAS_W x CANVAS_H, com o personagem
# alinhado pelos pes no rodape. Como o tamanho e FIXO (nao depende do conjunto),
# da pra normalizar UM arquivo por vez que ele sai do mesmo tamanho dos outros
# -- por isso "trocar so o nome da imagem" funciona de verdade.
CANVAS_W = 480
CANVAS_H = 560


def main(files):
    backup_dir = os.path.join(HUD, "_hub_art_orig")
    os.makedirs(backup_dir, exist_ok=True)

    done = 0
    for name in files:
        path = os.path.join(HUD, name)
        if not os.path.exists(path):
            print(f"  [pulado] nao existe: {name}")
            continue

        # sempre processa a partir do ORIGINAL guardado (backup), pra rodar de
        # novo nao degradar a imagem. Primeira vez: guarda o arquivo atual.
        bpath = os.path.join(backup_dir, name)
        if not os.path.exists(bpath):
            shutil.copy2(path, bpath)
        src = bpath

        im = Image.open(src).convert("RGBA")
        orig = im.size
        bbox = im.getbbox()  # limites do que NAO e totalmente transparente
        if bbox:
            im = im.crop(bbox)
        w, h = im.size

        # escala pra encher a ALTURA; se ficar largo demais, limita pela largura
        # (nunca corta o personagem)
        scale = CANVAS_H / h
        if w * scale > CANVAS_W:
            scale = CANVAS_W / w
        nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
        im = im.resize((nw, nh), Image.LANCZOS)

        canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
        x = (CANVAS_W - nw) // 2   # centraliza na horizontal
        y = CANVAS_H - nh          # pes no rodape
        canvas.paste(im, (x, y), im)
        canvas.save(path)
        done += 1
        print(f"  {name:22} {orig[0]}x{orig[1]}  ->  {CANVAS_W}x{CANVAS_H}")

    if done:
        print(f"\nOK: {done} arte(s) normalizada(s) pra {CANVAS_W}x{CANVAS_H} "
              f"(originais preservados em {os.path.relpath(backup_dir, HUD)}/).")
    else:
        print("Nada pra normalizar.")


if __name__ == "__main__":
    args = sys.argv[1:]
    main(args if args else DEFAULT_FILES)
