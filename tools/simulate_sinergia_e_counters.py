"""Metricas relacionais: com quem cada personagem funciona e contra quem ele quebra.

As simulacoes que ja existiam olham para o personagem sozinho (taxa de vitoria,
dano, consistencia, curva de poder). Este mede o que so aparece na interacao,
que e onde um jogo de time de 6 realmente e decidido:

1. SINERGIA — para cada dupla de aliados, compara a taxa de vitoria observada
   quando eles jogam juntos com a taxa esperada pelos desempenhos individuais.
   Lift positivo alto = combo; lift negativo = duas pecas que disputam o mesmo
   espaco (dois curandeiros, dois carregadores lentos).

2. COUNTER — para cada par em lados opostos, quanto a presenca do inimigo B
   derruba a taxa de vitoria de A em relacao a media de A. Um kit sem counter
   nenhum e um kit que nao tem resposta; um kit com counter muito profundo vira
   pedra-papel-tesoura escondido.

3. FILEIRA — taxa de vitoria do personagem na frente contra no fundo. Diz se a
   posicao recomendada do kit bate com o que ele de fato quer.

4. FRAGILIDADE — em que rodada ele costuma morrer e com que frequencia ele morre
   antes da rodada 3, quando nenhum kit de acumulo teve tempo de pagar.

5. PESO NA DERROTA — quanto do dano do time ele fez nas vitorias contra nas
   derrotas. Um personagem cuja fatia sobe nas derrotas costuma ser um kit que
   "faz numero" sem mudar resultado.

Uso:  python tools/simulate_sinergia_e_counters.py [batalhas]
"""

from __future__ import annotations

import csv
import itertools
import json
import sys
from collections import defaultdict
from pathlib import Path

from validate_game import ROOT, new_runtime

BATALHAS = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
LEVEL = 50
MIN_AMOSTRAS_DUPLA = 20
DOCS = ROOT / "docs"
CACHE = DOCS / "relacional_bruto.txt"

LUA = r'''
local batalhas, level = ...
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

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

local function units(chars, team)
    local out = {}
    for slot, c in ipairs(chars) do
        out[slot] = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), team, slot)
    end
    return out
end

local linhas = {}

for b = 1, batalhas do
    local timeA, ex = sorteia(6, {})
    local timeB = sorteia(6, ex)
    local P, E = units(timeA, "player"), units(timeB, "enemy")
    local battle = Combat.newBattle(P, E)
    CharacterKits.prepareBattle(battle)

    local dano, morteEm = {}, {}
    for _, lado in ipairs({ P, E }) do
        for _, u in ipairs(lado) do dano[u] = 0 end
    end

    local ultima = 0
    for round = 1, 32 do
        ultima = round
        battle.round = round
        for _, unit in ipairs(Combat.buildTurnOrder(battle)) do
            if Combat.isAlive(unit) then
                local ev = Combat.unitTurn(battle, unit)
                if ev and (ev.damage or 0) > 0 then dano[unit] = (dano[unit] or 0) + ev.damage end
                for _, lado in ipairs({ P, E }) do
                    for _, u in ipairs(lado) do
                        if u.hp <= 0 and not morteEm[u] then morteEm[u] = round end
                    end
                end
                if Combat.checkOver(battle) then break end
            end
        end
        if battle.over then break end
    end

    local vencedor = battle.winner
    if not vencedor then
        vencedor = Combat.teamHpPct(battle.player) >= Combat.teamHpPct(battle.enemy) and "player" or "enemy"
    end

    -- uma linha por batalha: rodadas | vencedor | 12 unidades
    -- cada unidade: id,nome,time,fileira,dano,rodadaDaMorte(0 = sobreviveu)
    local partes = { ultima, vencedor }
    for _, lado in ipairs({ P, E }) do
        for _, u in ipairs(lado) do
            partes[#partes + 1] = table.concat({
                u.id, u.name, u.team, u.row or "?",
                math.floor(dano[u] or 0), morteEm[u] or 0 }, "~")
        end
    end
    linhas[#linhas + 1] = table.concat(partes, "|")
end

return table.concat(linhas, "\n")
'''


class Acc:
    """Acumulador simples por personagem."""

    def __init__(self, nome: str) -> None:
        self.nome = nome
        self.batalhas = 0
        self.vitorias = 0
        self.dano = 0
        self.mortes = 0
        self.morte_cedo = 0
        self.soma_rodada_morte = 0
        self.fila = defaultdict(lambda: [0, 0])          # "front"/"back" -> [batalhas, vitorias]
        self.fatia_vit = [0.0, 0]                        # soma de fatia, n
        self.fatia_der = [0.0, 0]


def main() -> int:
    if CACHE.exists() and "--cache" in sys.argv:
        bruto = CACHE.read_text(encoding="utf-8")
        print(f"lendo {CACHE.name} ({bruto.count(chr(10)) + 1} batalhas)")
    else:
        lua = new_runtime()
        bruto = lua.eval(f"function(...) {LUA} end")(BATALHAS, LEVEL)
        # guardar o bruto permite reanalisar sem pagar a simulacao de novo
        CACHE.write_text(bruto, encoding="utf-8")

    chars: dict[int, Acc] = {}
    dupla = defaultdict(lambda: [0, 0])       # (a,b) mesmo time -> [batalhas, vitorias]
    contra = defaultdict(lambda: [0, 0])      # (a,b) a enfrenta b -> [batalhas de a, vitorias de a]

    for linha in bruto.split("\n"):
        if not linha.strip():
            continue
        campos = linha.split("|")
        vencedor = campos[1]
        unidades = []
        for campo in campos[2:]:
            ident, nome, time, fila, dano, morte = campo.split("~")
            unidades.append((int(ident), nome, time, fila, int(dano), int(morte)))

        dano_time = {"player": 0, "enemy": 0}
        for _, _, time, _, dano, _ in unidades:
            dano_time[time] += dano

        for ident, nome, time, fila, dano, morte in unidades:
            acc = chars.setdefault(ident, Acc(nome))
            venceu = time == vencedor
            acc.batalhas += 1
            acc.vitorias += int(venceu)
            acc.dano += dano
            if morte:
                acc.mortes += 1
                acc.soma_rodada_morte += morte
                if morte <= 3:
                    acc.morte_cedo += 1
            acc.fila[fila][0] += 1
            acc.fila[fila][1] += int(venceu)
            total = dano_time[time]
            if total > 0:
                alvo = acc.fatia_vit if venceu else acc.fatia_der
                alvo[0] += dano / total
                alvo[1] += 1

        for lado in ("player", "enemy"):
            ids = sorted(u[0] for u in unidades if u[2] == lado)
            venceu = lado == vencedor
            for a, b in itertools.combinations(ids, 2):
                d = dupla[(a, b)]
                d[0] += 1
                d[1] += int(venceu)
        aliados = [u[0] for u in unidades if u[2] == "player"]
        inimigos = [u[0] for u in unidades if u[2] == "enemy"]
        for a in aliados:
            for b in inimigos:
                for chave, ganhou in (((a, b), vencedor == "player"), ((b, a), vencedor == "enemy")):
                    c = contra[chave]
                    c[0] += 1
                    c[1] += int(ganhou)

    base = {i: a.vitorias / max(1, a.batalhas) for i, a in chars.items()}

    # ---- tabela individual ----
    individual = []
    for i, a in chars.items():
        frente = a.fila.get("front", [0, 0])
        fundo = a.fila.get("back", [0, 0])
        individual.append({
            "id": i, "personagem": a.nome, "batalhas": a.batalhas,
            "vitoria": round(base[i] * 100, 2),
            "vitoria_frente": round(frente[1] / frente[0] * 100, 1) if frente[0] > 30 else "",
            "vitoria_fundo": round(fundo[1] / fundo[0] * 100, 1) if fundo[0] > 30 else "",
            "taxa_morte": round(a.mortes / max(1, a.batalhas) * 100, 1),
            "morte_ate_r3": round(a.morte_cedo / max(1, a.batalhas) * 100, 1),
            "rodada_media_morte": round(a.soma_rodada_morte / a.mortes, 2) if a.mortes else "",
            "fatia_dano_vitoria": round(a.fatia_vit[0] / max(1, a.fatia_vit[1]) * 100, 1),
            "fatia_dano_derrota": round(a.fatia_der[0] / max(1, a.fatia_der[1]) * 100, 1),
            "dano_por_batalha": round(a.dano / max(1, a.batalhas)),
        })
    individual.sort(key=lambda r: -r["vitoria"])

    # ---- duplas ----
    duplas = []
    for (a, b), (n, v) in dupla.items():
        if n < MIN_AMOSTRAS_DUPLA:
            continue
        obs = v / n
        esp = (base[a] + base[b]) / 2
        duplas.append({
            "a": chars[a].nome, "b": chars[b].nome, "batalhas": n,
            "vitoria_juntos": round(obs * 100, 1),
            "esperado": round(esp * 100, 1),
            "lift": round((obs - esp) * 100, 1),
        })
    duplas.sort(key=lambda r: -r["lift"])

    # ---- counters ----
    counters = []
    for (a, b), (n, v) in contra.items():
        if n < MIN_AMOSTRAS_DUPLA:
            continue
        obs = v / n
        counters.append({
            "personagem": chars[a].nome, "inimigo": chars[b].nome, "batalhas": n,
            "vitoria_contra": round(obs * 100, 1),
            "media_dele": round(base[a] * 100, 1),
            "delta": round((obs - base[a]) * 100, 1),
        })
    counters.sort(key=lambda r: r["delta"])

    for nome, dados in (("relacional_individual", individual),
                        ("relacional_duplas", duplas),
                        ("relacional_counters", counters)):
        caminho = DOCS / f"{nome}.csv"
        if not dados:
            # com poucas batalhas nenhuma dupla alcanca o minimo de amostras
            print(f"{caminho.name}: vazio (aumente as batalhas)")
            continue
        with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(dados[0].keys()), delimiter=";")
            w.writeheader()
            w.writerows(dados)
        json.dump(dados, open(DOCS / f"{nome}.json", "w"), ensure_ascii=False)
        print(f"{caminho.name}: {len(dados)} linhas")

    print(f"\nbatalhas: {BATALHAS}  |  personagens: {len(chars)}"
          f"  |  duplas com >= {MIN_AMOSTRAS_DUPLA} amostras: {len(duplas)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
