"""Catalogo de estrutura: telas, navegacao e dependencias entre modulos.

Tres saidas, todas so de leitura:

  TELAS.csv         uma linha por cena: tamanho, quantos modulos ela puxa, para
                    onde ela navega, quem navega para ela. Cena que ninguem
                    alcanca esta orfa; cena que nao leva a lugar nenhum e beco
                    sem saida.

  DEPENDENCIAS.csv  uma linha por modulo: quem ele importa e quem o importa.
                    Serve para achar modulo-deus (importado por todo mundo, caro
                    de mexer) e modulo morto (ninguem importa).

  ESTRUTURA.md      o resumo legivel, com telas orfas, ciclos de dependencia e
                    os maiores arquivos do projeto.

Uso:  python tools/catalogar_estrutura.py
"""

from __future__ import annotations

import csv
import re
from collections import defaultdict
from pathlib import Path

from validate_game import ROOT

SRC = ROOT / "cliente" / "src" / "app"
DOCS = ROOT / "docs" / "catalogo"


def modulo_de(caminho: Path) -> str:
    return caminho.relative_to(SRC).with_suffix("").as_posix().replace("/", ".")


def main() -> int:
    arquivos = [p for p in SRC.rglob("*.lua") if "_backups" not in str(p)]
    texto = {modulo_de(p): p.read_text(encoding="utf-8", errors="ignore") for p in arquivos}
    tamanho = {modulo_de(p): len(p.read_text(encoding="utf-8", errors="ignore").split("\n"))
               for p in arquivos}

    # ---- dependencias ----
    importa = defaultdict(set)
    for mod, conteudo in texto.items():
        for alvo in re.findall(r'require\("app\.([\w.]+)"\)', conteudo):
            if alvo != mod:
                importa[mod].add(alvo)
    importado_por = defaultdict(set)
    for mod, alvos in importa.items():
        for alvo in alvos:
            importado_por[alvo].add(mod)

    # ciclos simples (A importa B e B importa A)
    ciclos = sorted({tuple(sorted((a, b)))
                     for a, alvos in importa.items()
                     for b in alvos if a in importa.get(b, set())})

    dependencias = []
    for mod in sorted(texto):
        dependencias.append({
            "modulo": mod,
            "linhas": tamanho[mod],
            "importa": len(importa.get(mod, ())),
            "importado_por": len(importado_por.get(mod, ())),
            "quem_importa": ", ".join(sorted(importado_por.get(mod, ()))[:8]),
        })

    # ---- telas ----
    cenas = {m for m in texto if m.startswith("views.")}
    # Sao DOIS caminhos de navegacao no projeto e ler so um dava 43 de 50 telas
    # como orfas: ui.enterPageScene (com transicao) e app:enterScene (direto).
    ROTAS = (r'enterPageScene\([^,]+,\s*"(\w+)"', r'enterScene\(\s*"(\w+)"')
    navega_para, navegado_de = defaultdict(set), defaultdict(set)
    for mod in texto:                       # qualquer modulo pode rotear, nao so cena
        for padrao in ROTAS:
            for destino in re.findall(padrao, texto[mod]):
                alvo = f"views.{destino}"
                if mod in cenas:
                    navega_para[mod].add(destino)
                if alvo in cenas and alvo != mod:
                    navegado_de[alvo].add(mod.split(".")[-1])
    # destino em variavel nao da para resolver lendo o codigo
    dinamicas = {mod for mod in texto
                 if re.search(r'enter(?:Page)?Scene\((?:[^,]+,\s*)?[a-zA-Z_]\w*\s*[,)]', texto[mod])}

    telas = []
    for mod in sorted(cenas):
        nome = mod.split(".")[-1]
        telas.append({
            "cena": nome,
            "linhas": tamanho[mod],
            "modulos_que_puxa": len(importa.get(mod, ())),
            "navega_para": ", ".join(sorted(navega_para.get(mod, ()))) or "—",
            "alcancada_de": ", ".join(sorted(navegado_de.get(mod, ()))) or "—",
            "destino_dinamico": "1" if mod in dinamicas else "0",
            "orfa": "1" if not navegado_de.get(mod) and mod not in dinamicas else "0",
        })
    telas.sort(key=lambda t: -t["linhas"])

    DOCS.mkdir(parents=True, exist_ok=True)
    for nome, dados in (("TELAS", telas), ("DEPENDENCIAS", dependencias)):
        arq = DOCS / f"{nome}.csv"
        with arq.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(dados[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(dados)

    orfas = [t for t in telas if t["orfa"] == "1"]
    becos = [t for t in telas if t["navega_para"] == "—"]
    mortos = [d for d in dependencias if d["importado_por"] == 0 and not d["modulo"].startswith("views.")]
    deuses = sorted(dependencias, key=lambda d: -d["importado_por"])[:10]
    maiores = sorted(dependencias, key=lambda d: -d["linhas"])[:12]

    with (DOCS / "ESTRUTURA.md").open("w", encoding="utf-8") as fh:
        fh.write("# Estrutura: telas, navegação e dependências\n\n")
        fh.write(f"Gerado por `tools/catalogar_estrutura.py`. ")
        fh.write(f"**{len(texto)} módulos**, dos quais **{len(cenas)} são telas**.\n\n")
        fh.write("## Telas sem entrada estática\n\n")
        fh.write(f"{len(orfas)} telas não são alcançadas por nenhum `enterPageScene` com destino "
                 "literal. Algumas são alcançadas por variável — a coluna `destino_dinamico` "
                 "marca as cenas que navegam assim, e o destino delas não dá para resolver "
                 "lendo o código.\n\n")
        for t in orfas:
            fh.write(f"- **{t['cena']}** ({t['linhas']} linhas)\n")
        fh.write(f"\n## Becos sem saída\n\n{len(becos)} telas não navegam para lugar nenhum.\n\n")
        for t in becos:
            fh.write(f"- **{t['cena']}** — alcançada de: {t['alcancada_de']}\n")
        fh.write("\n## Módulos mais importados\n\n")
        fh.write("Mexer neles atinge muita coisa.\n\n| módulo | importado por | linhas |\n|---|---|---|\n")
        for d in deuses:
            fh.write(f"| `{d['modulo']}` | {d['importado_por']} | {d['linhas']} |\n")
        fh.write("\n## Maiores arquivos\n\n| módulo | linhas |\n|---|---|\n")
        for d in maiores:
            fh.write(f"| `{d['modulo']}` | {d['linhas']} |\n")
        if ciclos:
            fh.write(f"\n## Ciclos de dependência\n\n{len(ciclos)} pares se importam mutuamente. "
                     "Em Lua isso funciona por causa do require tardio, mas indica acoplamento.\n\n")
            for a, b in ciclos:
                fh.write(f"- `{a}` ↔ `{b}`\n")
        if mortos:
            fh.write(f"\n## Módulos que ninguém importa\n\n{len(mortos)} módulos fora de `views` "
                     "não são importados por nada. Podem ser pontos de entrada, dados carregados "
                     "por outro caminho, ou código morto.\n\n")
            for d in mortos:
                fh.write(f"- `{d['modulo']}` ({d['linhas']} linhas)\n")

    print(f"{len(texto)} modulos  |  {len(cenas)} telas")
    print(f"telas sem entrada estatica: {len(orfas)}")
    print(f"becos sem saida: {len(becos)}")
    print(f"ciclos de dependencia: {len(ciclos)}")
    print(f"modulos que ninguem importa: {len(mortos)}")
    print(f"\nmais importados:")
    for d in deuses[:5]:
        print(f"   {d['modulo']:<34}{d['importado_por']:>4} vezes  {d['linhas']:>5} linhas")
    print(f"\n{DOCS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
