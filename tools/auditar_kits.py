"""Auditoria dos kits: o texto promete o que o codigo faz?

Tres verificacoes, todas sobre o que o jogador LE contra o que de fato acontece.
Nenhuma altera nada.

1. RATIO PROMETIDO x RATIO REAL
   A descricao quase sempre diz "Causa X% do ATK", e o ratio e o terceiro
   argumento de skill(). Sao dois lugares que precisam concordar e que ninguem
   compara. Divergencia aqui e mentira direta na tela.

2. IDS FIXOS NO MOTOR
   Kits ganham comportamento de duas formas: flag generica (`sk.ignoreDef`), que
   aparece no KitCatalog, e id fixo no codigo (`attacker.id == 20064`), que NAO
   aparece. A segunda e a fragil: quem edita o kit nao ve essas regras e nao
   lembra que existem. Esta secao lista todas, com arquivo e linha.

3. ACAO SEM DANO E SEM EFEITO
   Acao de ratio 0 vale so pelo efeito. Se todas as flags dela forem invisiveis
   ao motor, a acao e um passe de turno -- foi o caso do carregado do Zoro Gutts,
   que passou meses sem fazer absolutamente nada.

Saida em docs/catalogo/. Uso:  python tools/auditar_kits.py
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

MOTOR = [
    SRC / "logic" / "CharacterKits.lua",
    SRC / "characters" / "CharacterDamageRules.lua",
    SRC / "characters" / "CharacterKitUtils.lua",
    SRC / "logic" / "Combat.lua",
    SRC / "logic" / "Effects.lua",
    SRC / "logic" / "Skills.lua",
]

IGNORAR = {"hits", "ratio", "name", "desc", "magic", "mag", "dur", "value", "element"}


def main() -> int:
    catalogo = (SRC / "characters" / "KitCatalog.lua").read_text(encoding="utf-8", errors="ignore")
    motor = "".join(p.read_text(encoding="utf-8", errors="ignore") for p in MOTOR if p.exists())

    nomes, forca = {}, {}
    caminho = ROOT / "docs" / "forca_isolada.json"
    if caminho.exists():
        for x in json.load(caminho.open(encoding="utf-8")):
            nomes[x["id"]] = x["personagem"]
            forca[x["id"]] = x["forca_isolada"]

    # ---------- 1. ratio prometido x real ----------
    divergencias, semDano = [], []
    for m in re.finditer(r"K\[(\d+)\]\s*=\s*kit\(\"(\w+)\"(.*?)(?=\nK\[|\Z)", catalogo, re.S):
        ident, corpo = int(m.group(1)), m.group(3)
        for sk in re.finditer(
                r'skill\(\s*"([^"]+)"\s*,\s*"([^"]*)"\s*,\s*(\d+)\s*(?:,\s*(\{.*?\}))?\s*\)',
                corpo, re.S):
            titulo, texto, ratio, opcoes = sk.group(1), sk.group(2), int(sk.group(3)), sk.group(4) or ""
            # So o "Causa N%" do INICIO da frase e o dano da propria acao. Sem
            # essa ancora o regex pegava "reduz 10% do ATK do alvo" e o bonus
            # condicional "330% contra o Alvo do Odio", que sao outra coisa.
            citado = re.match(r"\s*Causa\s+(\d+)%", texto)
            # hits explicito muda o significado do ratio (ele vira o primeiro golpe)
            temHits = "hits" in opcoes or "bounce" in opcoes
            if citado and not temHits:
                valor = int(citado.group(1))
                if valor != ratio:
                    divergencias.append({
                        "id": ident, "personagem": nomes.get(ident, "?"),
                        "skill": titulo, "texto_diz": f"{valor}%", "codigo_usa": f"{ratio}%",
                        "diferenca_pp": ratio - valor,
                        "descricao": texto[:110],
                    })
            if ratio == 0:
                flags = {f for f in re.findall(r"(\w+)\s*=", opcoes) if f not in IGNORAR}
                vivas = [f for f in flags
                         if re.search(r"[\w\]]\.\s*" + re.escape(f) + r"\b", motor)
                         or re.search(r'"' + re.escape(f) + r'"', motor)]
                semDano.append({
                    "id": ident, "personagem": nomes.get(ident, "?"),
                    "forca_isolada": forca.get(ident, ""),
                    "skill": titulo,
                    "flags": ",".join(sorted(flags)) or "(nenhuma)",
                    "flags_vivas": len(vivas),
                    "risco": "ACAO VAZIA" if not vivas else "ok",
                })

    # ---------- 2. ids fixos no motor ----------
    fixos = defaultdict(list)
    for arquivo in MOTOR:
        if not arquivo.exists():
            continue
        for numero, linha in enumerate(arquivo.read_text(encoding="utf-8", errors="ignore").split("\n"), 1):
            for ident in re.findall(r"\.id\s*==\s*(\d+)", linha):
                fixos[int(ident)].append({
                    "arquivo": arquivo.name, "linha": numero,
                    "trecho": linha.strip()[:120],
                })
    tabelaFixos = []
    for ident, ocorrencias in sorted(fixos.items(), key=lambda kv: -len(kv[1])):
        tabelaFixos.append({
            "id": ident, "personagem": nomes.get(ident, "?"),
            "forca_isolada": forca.get(ident, ""),
            "regras_fixas": len(ocorrencias),
            "arquivos": ",".join(sorted({o["arquivo"] for o in ocorrencias})),
            "linhas": ",".join(str(o["linha"]) for o in ocorrencias[:12]),
        })

    DOCS.mkdir(parents=True, exist_ok=True)
    for nome, dados in (("AUDITORIA_RATIO_TEXTO", divergencias),
                        ("AUDITORIA_IDS_FIXOS", tabelaFixos),
                        ("AUDITORIA_ACOES_SEM_DANO", semDano)):
        if not dados:
            continue
        arq = DOCS / f"{nome}.csv"
        with arq.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(dados[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(dados)

    vazias = [r for r in semDano if r["risco"] == "ACAO VAZIA"]
    print(f"divergencia entre texto e ratio: {len(divergencias)}")
    for d in divergencias[:12]:
        print(f"   {d['personagem'][:30]:<30} {d['skill'][:24]:<24} texto {d['texto_diz']:>5} x codigo {d['codigo_usa']:>5}")
    print(f"\nacoes de ratio 0: {len(semDano)}   |   sem NENHUMA flag viva: {len(vazias)}")
    for v in vazias:
        print(f"   {v['personagem'][:30]:<30} {v['skill'][:26]:<26} flags: {v['flags']}")
    print(f"\npersonagens com regra fixa no motor: {len(tabelaFixos)}")
    for t in tabelaFixos[:12]:
        print(f"   {t['personagem'][:30]:<30}{t['regras_fixas']:>4} regras   {t['arquivos'][:46]}")
    print(f"\n{DOCS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
