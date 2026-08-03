"""Arquiva personagens retirados do elenco e gera as listas de pendências de arte.

Faz três coisas, todas sem alterar o jogo:

1. ARQUIVO MORTO. Copia para `cliente/_arquivo_elenco/` a arte e a linha de roster
   de cada personagem removido. A pasta fica FORA de `cliente/res`, então o jogo
   nunca a carrega e ela não vai para o pacote — mas continua versionada, para
   uma eventual reativação. Cada personagem vira uma subpasta com a arte e um
   `roster.lua` contendo a entrada original.

2. LISTA DE REMOÇÃO. Escreve `docs/REMOCAO_ELENCO_<data>.md` com os ids, os
   arquivos que precisam ser editados e o que fica órfão depois.

3. PENDÊNCIAS DE ARTE. Gera duas pastas de revisão, no mesmo formato das
   anteriores: personagens sem animação de ataque e personagens sem kit próprio.

Uso:  python tools/arquivar_elenco.py <arquivo_com_ids>
"""

from __future__ import annotations

import csv
import re
import shutil
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "cliente" / "src" / "app"
RES = ROOT / "cliente" / "res" / "hud"
ARQUIVO = ROOT / "cliente" / "_arquivo_elenco"
MATERIAIS = Path("A:/Projetos/gacha-materiais")

ROSTERS = [
    SRC / "logic" / "roster_one_piece_extracted.lua",
    SRC / "logic" / "roster_naruto_artfb.lua",
    SRC / "logic" / "roster_curated_skins.lua",
]

LUA_ELENCO = r'''
local CD = require("app.logic.CharacterData")
local CK = require("app.logic.CharacterKits")
local out = {}
for _, c in ipairs(CD.sampleRoster) do
    out[#out + 1] = table.concat({
        c.id, c.name or "?", c.anime or "?", c.rarityName or "?", tostring(c.stars or 0),
        c.charType or "?", c.portrait or "", c.fullbody or "",
        CK.has(c.id) and "kit" or "generico",
        c.assetOrigin == "user_ready_folder" and "ia" or "outro",
    }, "|")
end
return table.concat(out, "\n")
'''


def limpar(t: str) -> str:
    for r in '/\\:*?"<>|':
        t = t.replace(r, "-")
    return t.strip() or "sem_nome"


def linha_roster(ident: str) -> tuple[str, str] | None:
    alvo = re.compile(r"^\s*\{\s*id\s*=\s*%s\s*,.*$" % ident, re.M)
    for arquivo in ROSTERS:
        if not arquivo.exists():
            continue
        achado = alvo.search(arquivo.read_text(encoding="utf-8", errors="replace"))
        if achado:
            return arquivo.name, achado.group(0).strip()
    return None


def main() -> int:
    if len(sys.argv) < 2:
        print("uso: python tools/arquivar_elenco.py <arquivo_com_ids>")
        return 1

    ids = [x for x in Path(sys.argv[1]).read_text(encoding="utf-8").split() if x.isdigit()]
    sys.path.insert(0, str(ROOT / "tools"))
    from validate_game import new_runtime

    elenco = {}
    for linha in new_runtime().eval(f"function() {LUA_ELENCO} end")().split("\n"):
        if not linha.strip():
            continue
        campos = linha.split("|")
        elenco[campos[0]] = campos

    anims = {p.name.split("_")[0] for p in (RES / "animations").iterdir()
             if p.is_dir() and p.name[0].isdigit()}

    # ---------- 1. arquivo morto ----------
    ARQUIVO.mkdir(parents=True, exist_ok=True)
    (ARQUIVO / "LEIA-ME.txt").write_text(
        "Personagens retirados do elenco ativo.\n\n"
        "Esta pasta fica FORA de cliente/res de proposito: o jogo nunca a carrega e\n"
        "ela nao entra no pacote. Existe para permitir reativar um personagem sem\n"
        "precisar regerar arte nem reescrever a entrada de roster.\n\n"
        "Cada subpasta tem a arte original e um roster.lua com a linha exata que\n"
        "estava no roster, incluindo o arquivo de origem.\n",
        encoding="utf-8")

    arquivados, sem_arte = 0, []
    for ident in ids:
        dados = elenco.get(ident)
        nome = dados[1] if dados else f"id_{ident}"
        pasta = ARQUIVO / f"{ident}__{limpar(nome)}"
        pasta.mkdir(exist_ok=True)
        copiou = False
        if dados:
            for candidato in (dados[7], dados[6]):
                if candidato and (RES / candidato).exists():
                    shutil.copy(RES / candidato, pasta / Path(candidato).name)
                    copiou = True
        origem = linha_roster(ident)
        if origem:
            (pasta / "roster.lua").write_text(
                f"-- retirado do elenco em {date.today():%Y-%m-%d}\n"
                f"-- arquivo de origem: {origem[0]}\n\n{origem[1]}\n", encoding="utf-8")
        if copiou:
            arquivados += 1
        else:
            sem_arte.append(ident)

    # ---------- 2. documento de remocao ----------
    doc = ROOT / "docs" / f"REMOCAO_ELENCO_{date.today():%Y-%m-%d}.md"
    linhas = [
        f"# Remoção de elenco — {date.today():%Y-%m-%d}", "",
        f"São **{len(ids)} personagens** retirados do elenco ativo. Nenhum deles tem",
        "kit próprio nem animação de ataque, então a remoção não perde jogabilidade",
        "nem arte animada.", "",
        "A arte e a entrada de roster de cada um foram copiadas para",
        "`cliente/_arquivo_elenco/`, fora de `cliente/res` — o jogo não carrega essa",
        "pasta e ela não entra no pacote, mas fica versionada para reativação futura.",
        "", "## Arquivos a editar", "",
        "| Arquivo | O que fazer |", "|---|---|",
        "| `logic/roster_naruto_artfb.lua` | remover as entradas dos ids 11xxx listados |",
        "| `logic/roster_one_piece_extracted.lua` | remover as entradas dos ids abaixo de 106 |",
        "| `logic/character_identity_overrides.lua` | remover os overrides correspondentes |",
        "| `logic/BattleFacing.lua` | remover as exceções órfãs: 11001, 11026, 11070, 11071 |",
        "",
        "> `logic/Skills.lua` contém `id = 99` num teste interno. É fixture, não",
        "> referência de personagem — não mexer.", "",
        "## Por que não quebra o save", "",
        "`shared_state.lua` já filtra o save por `filterActiveCharacterIds`: quem sai",
        "do catálogo é removido de `ownedCharacters` e dos slots de formação, sem",
        "apagar o resto do progresso. A remoção deve ser feita **no roster**, nunca",
        "no save.", "",
        "**Aceite:** conta que possuía um removido continua abrindo; o slot de",
        "formação é limpo em vez de quebrar; `validate_game.py` passa.", "",
        "## Lista completa", "",
        "| ID | Personagem | Anime | Raridade |", "|---|---|---|---|",
    ]
    for ident in sorted(ids, key=int):
        d = elenco.get(ident)
        if d:
            linhas.append(f"| {ident} | {d[1]} | {d[2]} | {d[3]} {d[4]}★ |")
    doc.write_text("\n".join(linhas) + "\n", encoding="utf-8")

    # ---------- 3. pendencias de arte ----------
    removidos = set(ids)
    grupos = {
        "SEM_ANIMACAO": [d for i, d in elenco.items() if i not in removidos and i not in anims],
        "SEM_KIT": [d for i, d in elenco.items() if i not in removidos and d[8] != "kit"],
    }
    saidas = {}
    for rotulo, lista in grupos.items():
        destino = MATERIAIS / f"REVISAO_{rotulo}_{date.today():%Y-%m-%d}"
        destino.mkdir(parents=True, exist_ok=True)
        registros = []
        for d in sorted(lista, key=lambda x: int(x[0])):
            sub = destino / ("gerado_por_ia" if d[9] == "ia" else "outra_procedencia")
            sub.mkdir(exist_ok=True)
            for candidato in (d[7], d[6]):
                if candidato and (RES / candidato).exists():
                    shutil.copy(RES / candidato, sub / f"{d[0]}__{limpar(d[1])}.png")
                    break
            registros.append({
                "id": d[0], "nome": d[1], "anime": d[2], "raridade": d[3],
                "estrelas": d[4], "classe": d[5],
                "gerado_por_ia": "sim" if d[9] == "ia" else "nao",
                "tem_kit": "sim" if d[8] == "kit" else "nao",
                "tem_animacao": "sim" if d[0] in anims else "nao",
            })
        with (destino / "LISTA.csv").open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(registros[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(registros)
        saidas[rotulo] = (destino, len(registros))

    print(f"arquivo morto: {ARQUIVO}  ({arquivados} com arte, {len(sem_arte)} sem)")
    print(f"documento:     {doc}")
    for rotulo, (caminho, total) in saidas.items():
        print(f"{rotulo:<14} {total:>3} personagens -> {caminho}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
