"""Exporta a arte de todo personagem que NAO tem kit proprio.

Criterio: `CharacterKits.has(id) == false`. Esses personagens caem no fallback
generico de Skills.lua e jogam com "Ataque" / "Ataque Carregado" -- e por isso
tambem ficam de fora de todas as simulacoes de balanceamento, que so cobrem quem
tem kit.

Nao e o mesmo criterio de `exportar_elenco_generico.py`, que separa por origem da
arte (gerada por IA ou nao). Um personagem pode ter arte de IA e nenhum kit.

Saida em A:/Projetos/gacha-materiais/SEM_KIT_<data>, com a arte de corpo inteiro
de cada um, separada por classe, mais um CSV com o elenco todo.

Nada e alterado no jogo.

Uso:  python tools/exportar_sem_kit.py
"""

from __future__ import annotations

import csv
import shutil
from datetime import date
from pathlib import Path

from validate_game import ROOT, new_runtime

RES = ROOT / "cliente" / "res" / "hud"
DESTINO = Path("A:/Projetos/gacha-materiais") / f"SEM_KIT_{date.today().isoformat()}"

LUA = r'''
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local out = {}
for _, c in ipairs(CharacterData.sampleRoster) do
    if not CharacterKits.has(c.id) then
        local s = CharacterData.getStatAtLevel(c, 50)
        out[#out + 1] = table.concat({
            c.id, c.name or "?", c.anime or "?", c.charType or "?",
            c.rarityName or "?", c.stars or 0,
            math.floor(s.hp or 0), math.floor(s.atk or 0),
            c.fullbody or "", c.portrait or "",
        }, "~")
    end
end
return table.concat(out, "|")
'''


def main() -> int:
    bruto = new_runtime().eval(f"function() {LUA} end")()
    registros = []
    for campo in bruto.split("|"):
        if not campo.strip():
            continue
        ident, nome, anime, classe, raridade, estrelas, hp, atk, corpo, retrato = campo.split("~")
        registros.append({
            "id": int(ident), "personagem": nome, "anime": anime, "classe": classe,
            "raridade": raridade, "estrelas": int(estrelas),
            "hp_nivel50": int(hp), "atk_nivel50": int(atk),
            "arte": corpo, "retrato": retrato,
        })
    registros.sort(key=lambda r: (r["classe"], -r["hp_nivel50"]))

    if DESTINO.exists():
        shutil.rmtree(DESTINO)
    DESTINO.mkdir(parents=True)

    copiadas, faltando = 0, []
    for r in registros:
        pasta = DESTINO / r["classe"]
        pasta.mkdir(exist_ok=True)
        origem = RES / r["arte"] if r["arte"] else None
        if origem and origem.exists():
            # nome do arquivo carrega id e nome, para dar para escolher olhando a pasta
            seguro = "".join(ch if ch.isalnum() or ch in " ()-_" else "_" for ch in r["personagem"])
            shutil.copy2(origem, pasta / f"{r['id']:>05}__{seguro}.png")
            copiadas += 1
        else:
            faltando.append(r["personagem"])

    caminho = DESTINO / "personagens_sem_kit.csv"
    with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=list(registros[0].keys()), delimiter=";")
        w.writeheader()
        w.writerows(registros)

    porClasse: dict[str, int] = {}
    for r in registros:
        porClasse[r["classe"]] = porClasse.get(r["classe"], 0) + 1

    print(f"personagens sem kit: {len(registros)}")
    print(f"artes copiadas: {copiadas}   |   sem arte no disco: {len(faltando)}")
    for classe, quantos in sorted(porClasse.items(), key=lambda kv: -kv[1]):
        print(f"   {classe:<12}{quantos:>4}")
    print(f"\n{DESTINO}")
    if faltando:
        print("\nsem arquivo de arte:", ", ".join(faltando[:8]),
              "..." if len(faltando) > 8 else "")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
