"""Auditoria dos textos que o jogador le, e indice dos documentos do projeto.

Duas saidas, so de leitura:

  TEXTOS.md   inconsistencia de terminologia (o mesmo conceito escrito de dois
              jeitos), texto duplicado em varios lugares e string suspeita de ter
              sobrado de mecanica removida.

  DOCS.md     indice dos arquivos de docs/: tamanho, data no nome, e se o
              conteudo cita numeros que provavelmente envelheceram. Um relatorio
              de balanceamento de tres semanas atras nao descreve mais o jogo, e
              decidir em cima dele custa caro.

Uso:  python tools/auditar_textos.py
"""

from __future__ import annotations

import re
import subprocess
from collections import defaultdict
from datetime import date
from pathlib import Path

from validate_game import ROOT

SRC = ROOT / "cliente" / "src" / "app"
DOCSDIR = ROOT / "docs"
SAIDA = DOCSDIR / "catalogo"

# pares que o projeto deveria escrever de um jeito so
TERMOS = [
    ("ultimate", ("ultimate", "definitiva", "especial")),
    ("carregado", ("carregado", "carga", "concentrado")),
    ("vida", ("vida", "HP", "pontos de vida")),
    ("escudo", ("escudo", "barreira")),
    ("critico", ("critico", "crit")),
    ("fileira", ("fileira", "linha", "row")),
    ("aliado", ("aliado", "companheiro")),
]


def main() -> int:
    SAIDA.mkdir(parents=True, exist_ok=True)

    # ---------- textos ----------
    # strings longas o bastante para serem frase de jogador, com origem
    strings = defaultdict(list)
    for arquivo in SRC.rglob("*.lua"):
        if "_backups" in str(arquivo):
            continue
        rel = arquivo.relative_to(SRC).as_posix()
        for numero, linha in enumerate(arquivo.read_text(encoding="utf-8", errors="ignore").split("\n"), 1):
            if linha.strip().startswith("--"):
                continue
            for texto in re.findall(r'"([^"]{12,})"', linha):
                # descarta caminho de arquivo, chave tecnica e formato
                if re.search(r"\.(png|mp3|lua|json)$|^app\.|^sounds/|^hud/|%[sd]", texto):
                    continue
                if not re.search(r"[a-zA-Z]{3}\s+[a-zA-Z]{3}", texto):
                    continue
                strings[texto].append(f"{rel}:{numero}")

    duplicadas = {t: locais for t, locais in strings.items() if len(locais) > 2}

    corpo = " ".join(strings.keys()).lower()
    inconsistencias = []
    for conceito, variantes in TERMOS:
        contagem = {v: len(re.findall(r"\b" + re.escape(v.lower()) + r"\b", corpo)) for v in variantes}
        usadas = {v: n for v, n in contagem.items() if n > 0}
        if len(usadas) > 1:
            inconsistencias.append((conceito, usadas))

    # texto que cita mecanica que nao existe mais no motor
    motor = "".join(
        p.read_text(encoding="utf-8", errors="ignore")
        for p in (SRC / "logic").rglob("*.lua")
    ) + (SRC / "characters" / "CharacterDamageRules.lua").read_text(encoding="utf-8", errors="ignore")
    suspeitas = []
    for termo, chave in (("dano dobrado", "mult * 2"), ("velocidade", "speed"),
                         ("invoca", "summon"), ("troca de fileira", "swapRow")):
        citados = [t for t in strings if termo in t.lower()]
        if citados and chave not in motor:
            suspeitas.append((termo, chave, citados[:4]))

    with (SAIDA / "TEXTOS.md").open("w", encoding="utf-8") as fh:
        fh.write("# Textos do jogador\n\n")
        fh.write(f"Gerado por `tools/auditar_textos.py`. **{len(strings)} frases distintas** ")
        fh.write("encontradas no codigo (strings com pelo menos duas palavras, ")
        fh.write("descontando caminho de arquivo e chave tecnica).\n\n")
        fh.write("## Terminologia inconsistente\n\n")
        fh.write("O mesmo conceito escrito de mais de um jeito. Nem toda variacao e erro — ")
        fh.write("algumas sao sinonimo legitimo — mas vale padronizar o que o jogador le.\n\n")
        for conceito, usadas in inconsistencias:
            partes = ", ".join(f"**{v}** ({n})" for v, n in sorted(usadas.items(), key=lambda kv: -kv[1]))
            fh.write(f"- `{conceito}`: {partes}\n")
        fh.write(f"\n## Frases repetidas em tres ou mais lugares\n\n")
        fh.write(f"{len(duplicadas)} frases. Mudar o texto exige mudar em todos, ")
        fh.write("e esquecer um deixa a interface incoerente.\n\n")
        for texto, locais in sorted(duplicadas.items(), key=lambda kv: -len(kv[1]))[:25]:
            fh.write(f"- \"{texto[:70]}\" — {len(locais)}x: {', '.join(locais[:4])}\n")
        if suspeitas:
            fh.write("\n## Texto que pode ter sobrado de mecanica removida\n\n")
            for termo, chave, citados in suspeitas:
                fh.write(f"- fala em **{termo}**, mas o motor nao tem `{chave}`:\n")
                for c in citados:
                    fh.write(f"  - \"{c[:80]}\"\n")

    # ---------- indice de docs ----------
    hoje = date.today()
    arquivos = sorted([p for p in DOCSDIR.iterdir() if p.is_file()],
                      key=lambda p: p.name.lower())
    linhas_doc = []
    for p in arquivos:
        m = re.search(r"(\d{4})-(\d{2})-(\d{2})", p.name)
        datado = date(int(m.group(1)), int(m.group(2)), int(m.group(3))) if m else None
        idade = (hoje - datado).days if datado else None
        try:
            conteudo = p.read_text(encoding="utf-8", errors="ignore")
        except Exception:
            conteudo = ""
        numerico = bool(re.search(r"\d+[,.]\d+%|\d+%", conteudo))
        linhas_doc.append({
            "arquivo": p.name,
            "kb": round(p.stat().st_size / 1024, 1),
            "data_no_nome": datado.isoformat() if datado else "",
            "idade_dias": idade if idade is not None else "",
            "tem_numero": numerico,
        })

    with (SAIDA / "DOCS.md").open("w", encoding="utf-8") as fh:
        fh.write("# Indice dos documentos\n\n")
        fh.write(f"Gerado por `tools/auditar_textos.py`. **{len(linhas_doc)} arquivos** em `docs/`.\n\n")
        fh.write("A coluna **numeros** marca documentos que citam porcentagem. ")
        fh.write("Esses envelhecem: o elenco muda a cada lote de kits, e decidir sobre ")
        fh.write("numero velho custa caro. Regerar antes de usar como base.\n\n")
        fh.write("| arquivo | KB | data no nome | idade | numeros |\n|---|---|---|---|---|\n")
        for d in sorted(linhas_doc, key=lambda x: (x["data_no_nome"] == "", x["data_no_nome"])):
            idade = f"{d['idade_dias']} dias" if d["idade_dias"] != "" else "—"
            fh.write(f"| `{d['arquivo']}` | {d['kb']} | {d['data_no_nome'] or '—'} | {idade} "
                     f"| {'sim' if d['tem_numero'] else '—'} |\n")

    print(f"textos: {len(strings)} frases distintas")
    print(f"   terminologia inconsistente: {len(inconsistencias)} conceitos")
    print(f"   frases repetidas 3x ou mais: {len(duplicadas)}")
    print(f"   suspeita de texto orfao: {len(suspeitas)}")
    print(f"docs: {len(linhas_doc)} arquivos indexados")
    print(f"\n{SAIDA}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
