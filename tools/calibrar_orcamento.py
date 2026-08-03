"""Orcamento de cada kit: quanto de dano ou de vida falta (ou sobra) para 50%.

A pergunta e "de quanto e o buraco do personagem X". A forma obvia de responder
seria bissecao: aplicar um multiplicador nele, simular, ver a taxa, repetir.
Isso custa ~200 mil batalhas para 97 kits em dois eixos, porque cada batalha so
informa um personagem.

Aqui cada unidade das 12 em campo recebe um multiplicador de dano e um de vida
sorteados de uma grade log-espacada, e o modelo aditivo ganha uma INCLINACAO por
personagem:

    rating_i(md, mv) = base_i + inclDano_i * ln(md) + inclVida_i * ln(mv)
    P(A vence) = sigmoide( soma dos ratings de A - soma dos ratings de B )

Assim uma unica batalha informa os 12 kits que estavam nela, e o multiplicador
que zera o rating sai fechado em vez de por busca:

    dano necessario  = exp(-base / inclDano)
    vida necessaria  = exp(-base / inclVida)

rating zero significa "contribui exatamente como um personagem medio", que e o
mesmo que 50% de taxa de vitoria com companheiros aleatorios.

O numero e um ORCAMENTO, nao uma receita: ele diz o tamanho do buraco, nao como
paga-lo. Um kit que precisa de +40% de dano pode receber isso como multiplicador,
como um golpe a mais ou como passiva nova -- isso e decisao de design.

Uso:  python tools/calibrar_orcamento.py [batalhas]
"""

from __future__ import annotations

import csv
import json
import math
import sys
from collections import defaultdict

from validate_game import ROOT, new_runtime

BATALHAS = int(sys.argv[1]) if len(sys.argv) > 1 else 30000
LEVEL = 50
ITERACOES = 3000
PASSO = 2.0
REGULARIZACAO = 1e-4
DOCS = ROOT / "docs"
CACHE = DOCS / "calibragem_bruto.txt"

# grade log-espacada. simetrica em ln para nao enviesar o ajuste.
GRADE = [0.50, 0.63, 0.79, 1.00, 1.26, 1.59, 2.00]

LUA = r'''
local batalhas, level, grade = ...
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

local mult = {}
for v in string.gmatch(grade, "[^,]+") do mult[#mult + 1] = tonumber(v) end

local pool = {}
for _, c in ipairs(CharacterData.sampleRoster) do
    if CharacterKits.has(c.id) then pool[#pool + 1] = c end
end

local function sorteia(n, excluidos)
    local vals = {}
    for _, c in ipairs(pool) do if not excluidos[c.id] then vals[#vals + 1] = c end end
    for i = #vals, 2, -1 do local j = math.random(i); vals[i], vals[j] = vals[j], vals[i] end
    local out, ex = {}, {}
    for i = 1, n do out[i] = vals[i]; ex[vals[i].id] = true end
    return out, ex
end

local linhas = {}

for _ = 1, batalhas do
    local timeA, ex = sorteia(6, {})
    local timeB = sorteia(6, ex)
    local P, E, marca = {}, {}, {}

    for _, par in ipairs({ { timeA, P, "player" }, { timeB, E, "enemy" } }) do
        for slot, c in ipairs(par[1]) do
            local u = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), par[3], slot)
            local md = mult[math.random(#mult)]
            local mv = mult[math.random(#mult)]
            -- aplicado ANTES de prepareBattle: kits que guardam atk/vida base
            -- (ssjBaseAtk, blueBaseAtk...) capturam ja o valor escalado
            u.atk = math.max(1, math.floor((u.atk or 0) * md))
            u.maxHp = math.max(1, math.floor((u.maxHp or 1) * mv))
            u.hp = u.maxHp
            par[2][slot] = u
            marca[#marca + 1] = table.concat({ u.id, par[3], md, mv }, "~")
        end
    end

    local battle = Combat.newBattle(P, E)
    CharacterKits.prepareBattle(battle)

    for round = 1, 32 do
        battle.round = round
        for _, unit in ipairs(Combat.buildTurnOrder(battle)) do
            if Combat.isAlive(unit) then
                Combat.unitTurn(battle, unit)
                if Combat.checkOver(battle) then break end
            end
        end
        if battle.over then break end
    end

    local vencedor = battle.winner
    if not vencedor then
        vencedor = Combat.teamHpPct(battle.player) >= Combat.teamHpPct(battle.enemy) and "player" or "enemy"
    end

    linhas[#linhas + 1] = vencedor .. "|" .. table.concat(marca, "|")
end

return table.concat(linhas, "\n")
'''


def sigmoide(x: float) -> float:
    if x < -30:
        return 0.0
    if x > 30:
        return 1.0
    return 1.0 / (1.0 + math.exp(-x))


def main() -> int:
    if CACHE.exists() and "--cache" in sys.argv:
        bruto = CACHE.read_text(encoding="utf-8")
    else:
        lua = new_runtime()
        bruto = lua.eval(f"function(...) {LUA} end")(
            BATALHAS, LEVEL, ",".join(str(x) for x in GRADE))
        CACHE.write_text(bruto, encoding="utf-8")

    # batalha = (ladoA, ladoB, venceuA); lado = [(id, lnDano, lnVida), ...]
    batalhas, nomes_id = [], set()
    for linha in bruto.split("\n"):
        if not linha.strip():
            continue
        campos = linha.split("|")
        vencedor = campos[0]
        a, b = [], []
        for campo in campos[1:]:
            ident, time, md, mv = campo.split("~")
            ident = int(ident)
            nomes_id.add(ident)
            (a if time == "player" else b).append(
                (ident, math.log(float(md)), math.log(float(mv))))
        batalhas.append((a, b, 1 if vencedor == "player" else 0))

    ids = sorted(nomes_id)
    print(f"batalhas: {len(batalhas)}  |  personagens: {len(ids)}")

    # ---- ajuste vetorizado ----
    # X tem uma linha por batalha e 3 colunas por personagem (base, lnDano,
    # lnVida). O sinal e +1 para quem estava no time A e -1 para o time B, entao
    # X @ theta ja e a margem da batalha inteira. Em Python puro o laco
    # iteracoes x batalhas x 12 nao termina; aqui e um produto de matriz.
    import numpy as np

    pos = {ident: k for k, ident in enumerate(ids)}
    n_bat, n_par = len(batalhas), 3 * len(ids)
    X = np.zeros((n_bat, n_par), dtype=np.float32)
    y = np.zeros(n_bat, dtype=np.float32)
    for linha, (a, b, venceu) in enumerate(batalhas):
        y[linha] = venceu
        for lado, sinal in ((a, 1.0), (b, -1.0)):
            for ident, ld, lv in lado:
                c = 3 * pos[ident]
                X[linha, c] += sinal
                X[linha, c + 1] += sinal * ld
                X[linha, c + 2] += sinal * lv

    # escala de cada parametro = soma do quadrado da sua coluna. dividir o
    # gradiente por ela aproxima um passo de Newton diagonal, o que faz os tres
    # parametros convergirem no mesmo ritmo apesar de escalas bem diferentes.
    escala = (X * X).sum(axis=0)
    escala[escala == 0] = 1.0

    theta = np.zeros(n_par, dtype=np.float32)
    for _ in range(ITERACOES):
        p_ = 1.0 / (1.0 + np.exp(-np.clip(X @ theta, -30, 30)))
        grad = X.T @ (y - p_)
        theta += PASSO * (grad / escala - REGULARIZACAO * theta)
        # o nivel absoluto do base nao tem significado; so a diferenca. sem
        # centralizar, os 97 base derivam juntos e o numero fica ilegivel.
        theta[0::3] -= float(theta[0::3].mean())

    base = {ident: float(theta[3 * pos[ident]]) for ident in ids}
    incl_d = {ident: float(theta[3 * pos[ident] + 1]) for ident in ids}
    incl_v = {ident: float(theta[3 * pos[ident] + 2]) for ident in ids}

    p_ = 1.0 / (1.0 + np.exp(-np.clip(X @ theta, -30, 30)))
    acertos = int(((p_ >= .5) == (y == 1)).sum())
    res = y - p_
    # residuo marginal por personagem: em um ajuste convergido tem de ser ~0.
    # se nao for, o rating do personagem esta errado e o orcamento dele tambem.
    # tem de ser a coluna ASSINADA: quem estava no time B contribui com o
    # residuo invertido. com abs() os dois lados se cancelam errado e o numero
    # nao mede convergencia nenhuma. assinado, isso e o proprio gradiente do
    # base, que no otimo vale zero.
    soma = X[:, 0::3].T @ res
    quantas = np.abs(X[:, 0::3]).sum(axis=0)
    pior = float(np.max(np.abs(soma / np.maximum(quantas, 1)))) * 100
    print(f"acerto do modelo: {acertos / n_bat * 100:.1f}%")
    print(f"maior residuo marginal: {pior:.3f}pp "
          f"({'convergiu' if pior < 0.5 else 'NAO CONVERGIU'})")

    def necessario(b: float, incl: float) -> float | str:
        # rating zero quando base + incl*ln(m) = 0
        if incl <= 0.02:
            # inclinacao nula ou negativa: mexer nesse eixo nao move o kit,
            # entao nao existe multiplicador que resolva
            return ""
        m = math.exp(-b / incl)
        return round(m, 3) if 0.05 <= m <= 20 else ""

    linhas = []
    for i in ids:
        linhas.append({
            "id": i,
            "forca_atual": round(sigmoide(base[i]) * 100, 2),
            "incl_dano": round(incl_d[i], 4),
            "incl_vida": round(incl_v[i], 4),
            "mult_dano_para_50": necessario(base[i], incl_d[i]),
            "mult_vida_para_50": necessario(base[i], incl_v[i]),
        })
    linhas.sort(key=lambda r: r["forca_atual"])

    caminho = DOCS / "orcamento_kits.csv"
    with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=list(linhas[0].keys()), delimiter=";")
        w.writeheader()
        w.writerows(linhas)
    json.dump(linhas, open(DOCS / "orcamento_kits.json", "w"), ensure_ascii=False)
    print(f"{caminho.name}: {len(linhas)} linhas")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
