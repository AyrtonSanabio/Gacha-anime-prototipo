"""Forca isolada (Bradley-Terry) e sinergia real, a partir do bruto ja simulado.

Taxa de vitoria bruta e enganosa em jogo de time de 6: ela mistura o quanto o
personagem contribui com a sorte de quem caiu ao lado dele. Um personagem
medio que por acaso apareceu ao lado de carregadores fortes sobe; um forte que
apareceu ao lado de lixo desce.

Este script separa as duas coisas com um modelo aditivo em logit:

    P(time A vence) = sigmoide( soma dos ratings de A - soma dos ratings de B )

Os 97 ratings sao ajustados por subida de gradiente sobre a verossimilhanca.
O resultado da duas coisas que a taxa bruta nao da:

1. FORCA ISOLADA — o rating em si. E a contribuicao do personagem descontando
   os companheiros. Comparar com a taxa bruta mostra quem esta sendo carregado
   e quem esta carregando.

2. SINERGIA REAL — o residuo. Para cada dupla de aliados, a diferenca media
   entre o resultado observado e o que o modelo aditivo previa. Como o modelo
   ja sabe que os dois sao fortes ou fracos, o que sobra e interacao de
   verdade. O mesmo vale para pares em lados opostos (counters).

Le docs/relacional_bruto.txt, gerado por simulate_sinergia_e_counters.py.
Sem dependencia externa: gradiente em Python puro.

Uso:  python tools/analisar_forca_e_sinergia.py [min_amostras]
"""

from __future__ import annotations

import csv
import itertools
import json
import math
import sys
from collections import defaultdict

from validate_game import ROOT

DOCS = ROOT / "docs"
CACHE = DOCS / "relacional_bruto.txt"
MIN_AMOSTRAS = int(sys.argv[1]) if len(sys.argv) > 1 else 80
ITERACOES = 3000
PASSO = 2.0
REGULARIZACAO = 1e-4      # puxa os ratings para zero; evita estouro em kits raros


def sigmoide(x: float) -> float:
    if x < -30:
        return 0.0
    if x > 30:
        return 1.0
    return 1.0 / (1.0 + math.exp(-x))


def carregar() -> tuple[list[tuple[list[int], list[int], int]], dict[int, str]]:
    """Devolve [(idsA, idsB, venceuA)] e o mapa id -> nome."""
    if not CACHE.exists():
        raise SystemExit(f"faltando {CACHE}. rode simulate_sinergia_e_counters.py antes.")
    batalhas, nomes = [], {}
    for linha in CACHE.read_text(encoding="utf-8").split("\n"):
        if not linha.strip():
            continue
        campos = linha.split("|")
        vencedor = campos[1]
        a, b = [], []
        for campo in campos[2:]:
            ident, nome, time, _fila, _dano, _morte = campo.split("~")
            ident = int(ident)
            nomes[ident] = nome
            (a if time == "player" else b).append(ident)
        batalhas.append((a, b, 1 if vencedor == "player" else 0))
    return batalhas, nomes


def ajustar(batalhas, ids) -> dict[int, float]:
    """Gradiente normalizado POR PERSONAGEM.

    Dividir o gradiente pelo total de batalhas em vez de pelas batalhas do
    proprio personagem deixa o passo ~160x menor do que deveria e o ajuste nao
    converge -- e como o ajuste nao converge, o residuo marginal de cada
    personagem nao vai a zero e contamina todo residuo de par que dependa dele.
    """
    rating = {i: 0.0 for i in ids}
    quantas = defaultdict(int)
    for a, b, _ in batalhas:
        for i in a + b:
            quantas[i] += 1
    for _ in range(ITERACOES):
        grad = defaultdict(float)
        for a, b, venceu in batalhas:
            margem = sum(rating[i] for i in a) - sum(rating[i] for i in b)
            erro = venceu - sigmoide(margem)
            for i in a:
                grad[i] += erro
            for i in b:
                grad[i] -= erro
        for i in ids:
            rating[i] += PASSO * (grad[i] / quantas[i] - REGULARIZACAO * rating[i])
    # centraliza: o nivel absoluto nao tem significado, so a diferenca
    media = sum(rating.values()) / len(rating)
    return {i: r - media for i, r in rating.items()}


def main() -> int:
    batalhas, nomes = carregar()
    ids = sorted(nomes)
    print(f"batalhas: {len(batalhas)}  |  personagens: {len(ids)}")

    rating = ajustar(batalhas, ids)

    # acerto do modelo: se ele nao prever melhor que moeda, nada abaixo vale
    acertos = 0
    marginal = defaultdict(lambda: [0, 0.0])
    for a, b, venceu in batalhas:
        p = sigmoide(sum(rating[i] for i in a) - sum(rating[i] for i in b))
        acertos += int((p >= .5) == (venceu == 1))
        for lado, res in ((a, venceu - p), (b, (1 - venceu) - (1 - p))):
            for i in lado:
                marginal[i][0] += 1
                marginal[i][1] += res
    pior = max(abs(s / n) for n, s in marginal.values()) * 100
    print(f"acerto do modelo aditivo: {acertos / len(batalhas) * 100:.1f}%")
    # criterio de convergencia: se algum personagem ainda tem residuo marginal
    # relevante, o rating dele esta errado e todo residuo de par que o inclua
    # herda esse erro. abaixo de ~0.5pp da para confiar nos pares.
    print(f"maior residuo marginal: {pior:.3f}pp  "
          f"({'convergiu' if pior < 0.5 else 'NAO CONVERGIU -- aumente ITERACOES'})")

    bruto = defaultdict(lambda: [0, 0])
    for a, b, venceu in batalhas:
        for i in a:
            bruto[i][0] += 1
            bruto[i][1] += venceu
        for i in b:
            bruto[i][0] += 1
            bruto[i][1] += 1 - venceu

    # traduz o rating para "taxa de vitoria contra um time medio", que e legivel
    forca = []
    for i in ids:
        n, v = bruto[i]
        forca.append({
            "id": i, "personagem": nomes[i],
            "vitoria_bruta": round(v / n * 100, 2),
            "rating": round(rating[i], 4),
            "forca_isolada": round(sigmoide(rating[i]) * 100, 2),
            "carregado": round(v / n * 100 - sigmoide(rating[i]) * 100, 2),
            "batalhas": n,
        })
    forca.sort(key=lambda r: -r["rating"])

    # residuos por par
    juntos = defaultdict(lambda: [0, 0.0])
    opostos = defaultdict(lambda: [0, 0.0])
    for a, b, venceu in batalhas:
        p = sigmoide(sum(rating[i] for i in a) - sum(rating[i] for i in b))
        for lado, resultado, pred in ((a, venceu, p), (b, 1 - venceu, 1 - p)):
            residuo = resultado - pred
            for x, y in itertools.combinations(sorted(lado), 2):
                j = juntos[(x, y)]
                j[0] += 1
                j[1] += residuo
        for x in a:
            for y in b:
                for chave, res in (((x, y), venceu - p), ((y, x), (1 - venceu) - (1 - p))):
                    o = opostos[chave]
                    o[0] += 1
                    o[1] += res

    sinergia = [{
        "a": nomes[x], "b": nomes[y], "batalhas": n,
        "sinergia_pp": round(s / n * 100, 2),
    } for (x, y), (n, s) in juntos.items() if n >= MIN_AMOSTRAS]
    sinergia.sort(key=lambda r: -r["sinergia_pp"])

    counters = [{
        "personagem": nomes[x], "inimigo": nomes[y], "batalhas": n,
        "counter_pp": round(s / n * 100, 2),
    } for (x, y), (n, s) in opostos.items() if n >= MIN_AMOSTRAS]
    counters.sort(key=lambda r: r["counter_pp"])

    for nome, dados in (("forca_isolada", forca),
                        ("sinergia_real", sinergia),
                        ("counters_reais", counters)):
        caminho = DOCS / f"{nome}.csv"
        with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(dados[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(dados)
        json.dump(dados, open(DOCS / f"{nome}.json", "w"), ensure_ascii=False)
        print(f"{caminho.name}: {len(dados)} linhas")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
