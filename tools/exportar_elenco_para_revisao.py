"""Exporta o elenco inteiro para uma pasta de revisão, para o usuário marcar exclusões.

Gera, em A:/Projetos/gacha-materiais/REVISAO_ELENCO_<data>:
  - uma imagem por personagem, nomeada `<id>__<anime>__<nome>.png`, para browsing
    direto no Explorer;
  - subpastas por anime, para reduzir a carga visual;
  - `ELENCO.csv`, com uma linha por personagem e uma coluna EXCLUIR em branco;
  - `EXCLUIR.txt`, lista simples de ids, um por linha, para o usuário só apagar
    as linhas que quer manter (ou o contrário, como preferir).

Nada é removido do jogo aqui. Este script só produz o material de decisão.
"""

from __future__ import annotations

import csv
import shutil
import subprocess
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "cliente" / "res" / "hud"
DEST = Path(f"A:/Projetos/gacha-materiais/REVISAO_ELENCO_{date.today():%Y-%m-%d}")

LUA = r'''
local CD = require("app.logic.CharacterData")
local CK = require("app.logic.CharacterKits")
local out = {}
for _, c in ipairs(CD.sampleRoster) do
    out[#out + 1] = table.concat({
        c.id, c.name or "?", c.anime or "?", c.rarityName or "?", tostring(c.stars or 0),
        c.charType or "?", c.portrait or "", c.fullbody or "",
        tostring(c.baseCharacter or ""), tostring(c.skinTheme or ""),
        CK.has(c.id) and "kit" or "generico",
    }, "|")
end
return table.concat(out, "\n")
'''


def limpar(texto: str) -> str:
    for ruim, bom in [("/", "-"), ("\\", "-"), (":", ""), ("*", ""), ("?", ""),
                      ('"', ""), ("<", ""), (">", ""), ("|", ""), ("\n", " ")]:
        texto = texto.replace(ruim, bom)
    return texto.strip() or "sem_nome"


def main() -> int:
    sys.path.insert(0, str(ROOT / "tools"))
    from validate_game import new_runtime

    linhas = new_runtime().eval(f"function() {LUA} end")().split("\n")
    anims = {p.name.split("_")[0] for p in (RES / "animations").iterdir()
             if p.is_dir() and p.name[0].isdigit()}

    DEST.mkdir(parents=True, exist_ok=True)
    registros, copiadas, sem_arte = [], 0, []

    for linha in linhas:
        if not linha.strip():
            continue
        (ident, nome, anime, raridade, estrelas, classe, retrato,
         corpo, base, skin, kit) = linha.split("|")
        pasta = DEST / limpar(anime)
        pasta.mkdir(exist_ok=True)

        origem = None
        for candidato in (corpo, retrato):
            if candidato and (RES / candidato).exists():
                origem = RES / candidato
                break

        destino_nome = f"{ident}__{limpar(nome)}.png"
        if origem:
            shutil.copy(origem, pasta / destino_nome)
            copiadas += 1
        else:
            sem_arte.append(f"{ident} {nome}")

        registros.append({
            "id": ident, "nome": nome, "anime": anime, "raridade": raridade,
            "estrelas": estrelas, "classe": classe, "base": base, "skin": skin,
            "kit_proprio": "sim" if kit == "kit" else "nao",
            "tem_animacao": "sim" if ident in anims else "nao",
            "tem_arte": "sim" if origem else "NAO",
            "EXCLUIR": "",
        })

    with (DEST / "ELENCO.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        escritor = csv.DictWriter(fh, fieldnames=list(registros[0].keys()), delimiter=";")
        escritor.writeheader()
        escritor.writerows(registros)

    with (DEST / "EXCLUIR.txt").open("w", encoding="utf-8") as fh:
        fh.write("# Um id por linha. Apague as linhas dos personagens que quer MANTER.\n")
        fh.write("# O que sobrar aqui sera tratado como pedido de exclusao do elenco.\n\n")
        for r in registros:
            fh.write(f"{r['id']:>6}  # {r['nome']}  [{r['anime']}] "
                     f"{r['raridade']} {r['estrelas']}* kit={r['kit_proprio']} anim={r['tem_animacao']}\n")

    print(f"pasta: {DEST}")
    print(f"personagens: {len(registros)}  |  imagens copiadas: {copiadas}")
    if sem_arte:
        print(f"sem arte encontrada: {len(sem_arte)} -> {', '.join(sem_arte[:5])}...")
    por_anime: dict[str, int] = {}
    for r in registros:
        por_anime[r["anime"]] = por_anime.get(r["anime"], 0) + 1
    for anime, total in sorted(por_anime.items(), key=lambda kv: -kv[1]):
        print(f"   {anime:<28} {total}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
