"""Exporta apenas os personagens NÃO gerados por IA, para revisão de exclusão.

Discriminador: os personagens gerados por IA vieram da pasta de artes prontas do
usuário e carregam `assetOrigin = "user_ready_folder"` (ids 20xxx). Todo o resto
tem outra procedência:

  - lote da engenharia reversa (ids até 105) -- arte extraída do APK original
  - lote ARTFB de Naruto (ids 11xxx) -- arte de terceiros selecionada visualmente

São esses dois grupos que este script separa. Saída em
A:/Projetos/gacha-materiais/REVISAO_GENERICOS_<data>, com a mesma estrutura da
revisão completa: imagem por personagem, CSV e lista de exclusão.

Nada é removido do jogo aqui.
"""

from __future__ import annotations

import csv
import shutil
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "cliente" / "res" / "hud"
DEST = Path(f"A:/Projetos/gacha-materiais/REVISAO_GENERICOS_{date.today():%Y-%m-%d}")

LUA = r'''
local CD = require("app.logic.CharacterData")
local CK = require("app.logic.CharacterKits")
local out = {}
for _, c in ipairs(CD.sampleRoster) do
    if c.assetOrigin ~= "user_ready_folder" then
        local origem = "extraido"
        if tonumber(c.id) and tonumber(c.id) >= 11000 then origem = "artfb" end
        out[#out + 1] = table.concat({
            c.id, c.name or "?", c.anime or "?", c.rarityName or "?", tostring(c.stars or 0),
            c.charType or "?", c.portrait or "", c.fullbody or "",
            origem, CK.has(c.id) and "kit" or "generico",
        }, "|")
    end
end
return table.concat(out, "\n")
'''

ROTULO = {
    "extraido": "01_engenharia_reversa",
    "artfb": "02_artfb_naruto",
}


def limpar(texto: str) -> str:
    for ruim in '/\\:*?"<>|':
        texto = texto.replace(ruim, "-")
    return texto.replace("\n", " ").strip() or "sem_nome"


def main() -> int:
    sys.path.insert(0, str(ROOT / "tools"))
    from validate_game import new_runtime

    linhas = [l for l in new_runtime().eval(f"function() {LUA} end")().split("\n") if l.strip()]
    anims = {p.name.split("_")[0] for p in (RES / "animations").iterdir()
             if p.is_dir() and p.name[0].isdigit()}

    DEST.mkdir(parents=True, exist_ok=True)
    registros, copiadas, sem_arte = [], 0, []

    for linha in linhas:
        ident, nome, anime, raridade, estrelas, classe, retrato, corpo, origem, kit = linha.split("|")
        pasta = DEST / ROTULO.get(origem, origem)
        pasta.mkdir(exist_ok=True)

        fonte = None
        for candidato in (corpo, retrato):
            if candidato and (RES / candidato).exists():
                fonte = RES / candidato
                break
        if fonte:
            shutil.copy(fonte, pasta / f"{ident}__{limpar(nome)}.png")
            copiadas += 1
        else:
            sem_arte.append(ident)

        registros.append({
            "id": ident, "nome": nome, "anime": anime, "raridade": raridade,
            "estrelas": estrelas, "classe": classe, "procedencia": origem,
            "kit_proprio": "sim" if kit == "kit" else "nao",
            "tem_animacao": "sim" if ident in anims else "nao",
            "EXCLUIR": "",
        })

    with (DEST / "GENERICOS.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        escritor = csv.DictWriter(fh, fieldnames=list(registros[0].keys()), delimiter=";")
        escritor.writeheader()
        escritor.writerows(registros)

    with (DEST / "EXCLUIR.txt").open("w", encoding="utf-8") as fh:
        fh.write("# Personagens NAO gerados por IA.\n")
        fh.write("# Apague as linhas de quem quer MANTER. O que sobrar sai do elenco.\n\n")
        for r in registros:
            fh.write(f"{r['id']:>6}  # {r['nome']}  [{r['anime']}] {r['raridade']} "
                     f"{r['estrelas']}* {r['procedencia']} kit={r['kit_proprio']} "
                     f"anim={r['tem_animacao']}\n")

    por_origem: dict[str, int] = {}
    com_kit = 0
    for r in registros:
        por_origem[r["procedencia"]] = por_origem.get(r["procedencia"], 0) + 1
        if r["kit_proprio"] == "sim":
            com_kit += 1

    print(f"pasta: {DEST}")
    print(f"nao gerados por IA: {len(registros)}  |  imagens copiadas: {copiadas}")
    for origem, total in sorted(por_origem.items()):
        print(f"   {ROTULO.get(origem, origem):<26} {total}")
    print(f"destes, com kit proprio: {com_kit} (os demais usam skill generica)")
    if sem_arte:
        print(f"sem arte: {len(sem_arte)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
