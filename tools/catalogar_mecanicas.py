"""Catalogo de mecanicas: o que cada kit usa, e quem usa cada mecanica.

Tres saidas, cada uma respondendo uma pergunta que hoje exige varrer o codigo:

  MECANICAS.csv    uma linha por flag de kit: quantos personagens usam, quais,
                   e se o motor de fato LE aquela flag. Esta ultima coluna e a
                   mais importante: em 2026-08-03 uma varredura assim encontrou
                   ONZE mecanicas que existiam so no texto do kit e nunca
                   aconteciam em combate -- entre elas o carregado do Zoro Gutts,
                   que era um passe de turno com zero dano e zero efeito.

  KITS.csv         uma linha por kit: classe, elemento, ratio de cada acao e as
                   flags que ele usa. A coluna `acoes_sem_dano` marca kits com
                   acao de ratio 0, que so valem pelo efeito -- se o efeito for
                   uma flag morta, a acao nao faz nada.

  FAMILIAS.md      agrupa os kits por mecanica compartilhada. E o mapa para
                   desenhar recurso de grupo: uma familia inteira na metade de
                   baixo da tabela pode receber poder sem risco de estourar o
                   topo.

Nao altera nada. Saida em docs/catalogo/.

Uso:  python tools/catalogar_mecanicas.py
"""

from __future__ import annotations

import csv
import json
import re
from collections import defaultdict
from pathlib import Path

from validate_game import ROOT

SRC = ROOT / "cliente" / "src" / "app"
DOCS = ROOT / "docs" / "catalogo"

# arquivos que compoem o motor: se a flag nao aparece em nenhum, ela e morta
RUNTIME = [
    SRC / "logic" / "CharacterKits.lua",
    SRC / "characters" / "CharacterDamageRules.lua",
    SRC / "characters" / "CharacterKitUtils.lua",
    SRC / "logic" / "Combat.lua",
    SRC / "logic" / "Effects.lua",
    SRC / "logic" / "Skills.lua",
]

# chaves estruturais da propria declaracao, nao sao mecanica
IGNORAR = {"hits", "ratio", "name", "desc", "magic", "mag", "dur", "value", "element"}


def main() -> int:
    catalogo = (SRC / "characters" / "KitCatalog.lua").read_text(encoding="utf-8", errors="ignore")
    motor = "".join(p.read_text(encoding="utf-8", errors="ignore") for p in RUNTIME if p.exists())

    nomes, forca = {}, {}
    caminho = ROOT / "docs" / "forca_isolada.json"
    if caminho.exists():
        for x in json.load(caminho.open(encoding="utf-8")):
            nomes[x["id"]] = x["personagem"]
            forca[x["id"]] = x["forca_isolada"]

    kits, usoDaFlag = [], defaultdict(set)
    for m in re.finditer(r"K\[(\d+)\]\s*=\s*kit\(\"(\w+)\"(.*?)(?=\nK\[|\Z)", catalogo, re.S):
        ident, classe, corpo = int(m.group(1)), m.group(2), m.group(3)
        flags = set()
        for tabela in re.finditer(r"\{([^{}]*(?:\{[^{}]*\}[^{}]*)*)\}", corpo):
            for fl in re.findall(r"(\w+)\s*=", tabela.group(1)):
                if fl not in IGNORAR and not fl.isdigit():
                    flags.add(fl)
                    usoDaFlag[fl].add(ident)
        ratios = [int(r) for r in re.findall(r'skill\("[^"]+",\s*"[^"]*",\s*(\d+)', corpo)]
        elemento = re.search(r'element\s*=\s*"(\w+)"', corpo)
        kits.append({
            "id": ident,
            "personagem": nomes.get(ident, "?"),
            "classe": classe,
            "forca_isolada": forca.get(ident, ""),
            "elemento": elemento.group(1) if elemento else "",
            "ratios": "/".join(str(r) for r in ratios),
            "acoes_sem_dano": sum(1 for r in ratios if r == 0),
            "qtd_mecanicas": len(flags),
            "mecanicas": ",".join(sorted(flags)),
        })
    kits.sort(key=lambda k: (k["classe"], -(k["forca_isolada"] or 0)))

    mecanicas = []
    for flag, ids in usoDaFlag.items():
        # qualquer acesso por ponto conta: o motor le a flag como sk.X, skill.X,
        # custom.ultimate.X, copied.X... restringir a uma lista de prefixos dava
        # falso positivo -- spCost aparecia como morta e e lida em dois lugares.
        lida = bool(re.search(r"[\w\]]\.\s*" + re.escape(flag) + r"\b", motor))             or bool(re.search(r'"' + re.escape(flag) + r'"', motor))
        donos = sorted(ids, key=lambda i: -(forca.get(i) or 0))
        mecanicas.append({
            "mecanica": flag,
            "usada_por": len(ids),
            "motor_le": "1" if lida else "0",
            "forca_media": round(sum(forca.get(i, 0) for i in ids if i in forca)
                                 / max(1, len([i for i in ids if i in forca])), 1),
            "personagens": ", ".join(nomes.get(i, str(i)) for i in donos[:6]),
        })
    mecanicas.sort(key=lambda r: (r["motor_le"], -r["usada_por"]))

    DOCS.mkdir(parents=True, exist_ok=True)
    for nome, dados in (("MECANICAS", mecanicas), ("KITS", kits)):
        arq = DOCS / f"{nome}.csv"
        with arq.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(dados[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(dados)

    mortas = [r for r in mecanicas if r["motor_le"] == "0"]
    compartilhadas = [r for r in mecanicas if r["usada_por"] >= 3 and r["motor_le"] == "1"]
    compartilhadas.sort(key=lambda r: r["forca_media"])

    with (DOCS / "FAMILIAS.md").open("w", encoding="utf-8") as fh:
        fh.write("# Familias de mecanica\n\n")
        fh.write(f"Gerado por `tools/catalogar_mecanicas.py`. **{len(kits)} kits**, ")
        fh.write(f"**{len(usoDaFlag)} mecanicas distintas**.\n\n")
        if mortas:
            fh.write("## Mecanicas que o motor NAO le\n\n")
            fh.write("Existem no kit e nunca acontecem em combate. Verificar uma a uma: ")
            fh.write("algumas sao falso positivo (a flag e lida por outro caminho).\n\n")
            fh.write("| mecanica | usada por | personagens |\n|---|---|---|\n")
            for r in mortas:
                fh.write(f"| `{r['mecanica']}` | {r['usada_por']} | {r['personagens']} |\n")
            fh.write("\n")
        fh.write("## Familias compartilhadas\n\n")
        fh.write("Mecanicas usadas por tres ou mais kits, da familia mais fraca para a mais forte. ")
        fh.write("Familia inteira na metade de baixo pode receber poder sem estourar o topo.\n\n")
        fh.write("| mecanica | kits | forca media | personagens |\n|---|---|---|---|\n")
        for r in compartilhadas[:30]:
            fh.write(f"| `{r['mecanica']}` | {r['usada_por']} | {r['forca_media']}% | {r['personagens']} |\n")
        semDano = [k for k in kits if k["acoes_sem_dano"] > 0]
        fh.write(f"\n## Kits com acao de ratio 0\n\n")
        fh.write(f"{len(semDano)} kits tem pelo menos uma acao que nao causa dano nenhum -- ")
        fh.write("ela vale so pelo efeito. Se o efeito for uma mecanica morta, a acao e um passe de turno.\n\n")
        fh.write("| personagem | classe | forca | acoes sem dano | ratios |\n|---|---|---|---|---|\n")
        for k in sorted(semDano, key=lambda k: -(k["acoes_sem_dano"])):
            fh.write(f"| {k['personagem']} | {k['classe']} | {k['forca_isolada']}% | {k['acoes_sem_dano']} | {k['ratios']} |\n")

    print(f"{len(kits)} kits  |  {len(usoDaFlag)} mecanicas distintas")
    print(f"mecanicas que o motor nao le: {len(mortas)}")
    if mortas:
        for r in mortas:
            print(f"   {r['mecanica']:<20}{r['usada_por']:>3} kit(s)   {r['personagens'][:60]}")
    print(f"kits com acao de ratio 0: {sum(1 for k in kits if k['acoes_sem_dano'] > 0)}")
    print(f"\n{DOCS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
