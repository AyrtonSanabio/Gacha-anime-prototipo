"""Tres metricas que a taxa de vitoria nao enxerga.

`simulate_character_kits.py` responde "quem ganha". Este responde outras
perguntas, que mudam decisao de design de forma diferente:

1. CONSISTENCIA — o personagem entrega sempre, ou depende de sorte de composicao?
   Mede o desvio-padrao da taxa de vitoria dele entre times diferentes. Um kit com
   50% estavel e um projeto pronto; um com 50% oscilando entre 20% e 80% e uma
   armadilha: parece equilibrado na media e frustra na partida.

2. CURVA DE PODER — em que rodada ele entrega o dano? Divide a batalha em tres
   tercos e mede a fatia do dano dele em cada um. Diz se um kit de acumulo
   realmente paga, e quando.

3. DESPERDICIO — quanto do dano dele cai em alvo que ja ia morrer de qualquer
   jeito. Dano alto com desperdicio alto e numero enganoso.

Uso:  python tools/simulate_perfil_de_kit.py [batalhas]
"""

from __future__ import annotations

import csv
import json
import statistics
import sys
from pathlib import Path

from validate_game import ROOT, new_runtime

BATALHAS = int(sys.argv[1]) if len(sys.argv) > 1 else 700
LEVEL = 50
OUT_CSV = ROOT / "docs" / "perfil_de_kit.csv"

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

local R = {}
local function reg(id, nome)
    if not R[id] then
        R[id] = { id = id, nome = nome, batalhas = 0, vitorias = 0,
                  d1 = 0, d2 = 0, d3 = 0, total = 0, overkill = 0, times = {} }
    end
    return R[id]
end

for _ = 1, batalhas do
    local timeA, ex = sorteia(6, {})
    local timeB = sorteia(6, ex)
    local P, E = units(timeA, "player"), units(timeB, "enemy")
    local battle = Combat.newBattle(P, E)
    CharacterKits.prepareBattle(battle)

    -- assinatura da composicao aliada de cada focal, para medir consistencia
    for _, lado in ipairs({ P, E }) do
        for _, u in ipairs(lado) do
            local e = reg(u.id, u.name)
            e.batalhas = e.batalhas + 1
        end
    end

    local rodada = 0
    for round = 1, 32 do
        rodada = round
        battle.round = round
        for _, unit in ipairs(Combat.buildTurnOrder(battle)) do
            if Combat.isAlive(unit) then
                local alvoVida = {}
                for _, lado in ipairs({ P, E }) do
                    for _, u in ipairs(lado) do alvoVida[u] = u.hp end
                end
                local ev = Combat.unitTurn(battle, unit)
                if ev and (ev.damage or 0) > 0 then
                    local e = reg(unit.id, unit.name)
                    e.total = e.total + ev.damage
                    -- terco da batalha: usa a rodada corrente sobre 12 como referencia
                    if round <= 4 then e.d1 = e.d1 + ev.damage
                    elseif round <= 8 then e.d2 = e.d2 + ev.damage
                    else e.d3 = e.d3 + ev.damage end
                    -- desperdicio: dano alem da vida que o alvo tinha
                    for _, lado in ipairs({ P, E }) do
                        for _, u in ipairs(lado) do
                            local antes = alvoVida[u] or 0
                            if antes > 0 and u.hp <= 0 and u.team ~= unit.team then
                                local aplicado = antes - u.hp
                                if aplicado > antes then
                                    e.overkill = e.overkill + (aplicado - antes)
                                end
                            end
                        end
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
    for _, u in ipairs(vencedor == "player" and P or E) do
        local e = reg(u.id, u.name)
        e.vitorias = e.vitorias + 1
    end
    -- amostra por bloco, para desvio entre composicoes
    for _, lado in ipairs({ P, E }) do
        for _, u in ipairs(lado) do
            local e = reg(u.id, u.name)
            local venceu = (u.team == vencedor) and 1 or 0
            e.times[#e.times + 1] = venceu
        end
    end
end

local out = {}
for _, e in pairs(R) do
    local blocos = {}
    local bloco, soma, n = 1, 0, 0
    for i, v in ipairs(e.times) do
        soma = soma + v; n = n + 1
        if n == 10 then blocos[#blocos + 1] = soma / n; soma, n = 0, 0 end
    end
    local texto = {}
    for _, b in ipairs(blocos) do texto[#texto + 1] = string.format("%.2f", b) end
    out[#out + 1] = table.concat({ e.id, e.nome, e.batalhas, e.vitorias,
        e.d1, e.d2, e.d3, e.total, e.overkill, table.concat(texto, ",") }, "|")
end
return table.concat(out, "\n")
'''


def main() -> int:
    lua = new_runtime()
    linhas = lua.eval(f"function(...) {LUA} end")(BATALHAS, LEVEL).split("\n")

    registros = []
    for linha in linhas:
        if not linha.strip():
            continue
        (ident, nome, bat, vit, d1, d2, d3, total, over, blocos) = linha.split("|")
        bat, total = int(bat), float(total)
        amostras = [float(x) for x in blocos.split(",") if x]
        registros.append({
            "id": int(ident), "personagem": nome,
            "batalhas": bat,
            "vitoria": round(int(vit) / max(1, bat) * 100, 2),
            # consistencia: desvio-padrao da taxa entre blocos de 10 batalhas.
            # quanto MENOR, mais previsivel o personagem.
            "consistencia": round(statistics.pstdev(amostras) * 100, 2) if len(amostras) > 2 else 0,
            "dano_inicio": round(float(d1) / max(1, total) * 100, 1),
            "dano_meio": round(float(d2) / max(1, total) * 100, 1),
            "dano_fim": round(float(d3) / max(1, total) * 100, 1),
            "desperdicio": round(float(over) / max(1, total) * 100, 1),
            "dano_por_batalha": round(total / max(1, bat)),
        })
    registros.sort(key=lambda r: -r["vitoria"])

    with OUT_CSV.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=list(registros[0].keys()), delimiter=";")
        w.writeheader()
        w.writerows(registros)

    json.dump(registros, open(ROOT / "docs" / "perfil_de_kit.json", "w"), ensure_ascii=False)
    print(f"personagens: {len(registros)}  |  batalhas: {BATALHAS}")
    print(f"CSV: {OUT_CSV}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
