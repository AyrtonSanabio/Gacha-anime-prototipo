"""Quem realmente resolve um time de tanks.

Ler os kits e apontar quem tem `ignoreDef` ou `bypassShield` responde quem
PARECE anti-tank. Isto mede: cada personagem joga com cinco aliados sorteados
contra um time inteiro de tanks, e contra um time sem tank nenhum. A diferenca
entre as duas taxas e o efeito anti-tank dele, ja descontado o quanto ele e bom
em geral.

O motor tem um ciclo de classes (CharacterData.CLASS_BEATS) em que suporte bate
tank por 1,25x e assassino apanha de tank por 0,80x, entao boa parte do resultado
e estrutural e nao vem do kit. A tabela separa as duas coisas.

Uso:  python tools/simulate_contra_tanks.py [batalhas_por_condicao]
"""

from __future__ import annotations

import csv
import json
import math
import sys
from collections import defaultdict

from validate_game import ROOT, new_runtime

BATALHAS = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
LEVEL = 50
DOCS = ROOT / "docs"

LUA = r'''
local batalhas, level, inimigoTank = ...
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

-- a classe efetiva e a do kit, nao a do roster: Combat.finishUnit sobrescreve
-- unit.type com unit.kit.class quando o kit define uma.
local tanks, resto = {}, {}
for _, c in ipairs(CharacterData.sampleRoster) do
    if CharacterKits.has(c.id) then
        local kit = CharacterKits.kitFor and CharacterKits.kitFor(c) or nil
        local u = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), "player", 1)
        if u.type == "tank" then tanks[#tanks + 1] = c else resto[#resto + 1] = c end
    end
end
if #tanks < 6 then return "TANKS_INSUFICIENTES:" .. #tanks end

local function sorteia(lista, n, excluidos)
    local vals = {}
    for _, c in ipairs(lista) do if not excluidos[c.id] then vals[#vals + 1] = c end end
    for i = #vals, 2, -1 do local j = math.random(i); vals[i], vals[j] = vals[j], vals[i] end
    local out, ex = {}, {}
    for i = 1, math.min(n, #vals) do out[i] = vals[i]; ex[vals[i].id] = true end
    return out, ex
end

math.randomseed(inimigoTank == 1 and 4242 or 8484)
local jogos, vitorias = {}, {}

for _ = 1, batalhas do
    local aliados, ex = sorteia(resto, 6, {})
    local inimigos = sorteia(inimigoTank == 1 and tanks or resto, 6, ex)
    if #aliados == 6 and #inimigos == 6 then
        local P, E = {}, {}
        for s, c in ipairs(aliados) do
            P[s] = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), "player", s)
        end
        for s, c in ipairs(inimigos) do
            E[s] = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), "enemy", s)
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
            vencedor = Combat.teamHpPct(battle.player) >= Combat.teamHpPct(battle.enemy)
                and "player" or "enemy"
        end
        for _, u in ipairs(P) do
            jogos[u.id] = (jogos[u.id] or 0) + 1
            vitorias[u.id] = (vitorias[u.id] or 0) + (vencedor == "player" and 1 or 0)
            if not _NOMES then _NOMES = {} end
            _NOMES[u.id] = u.name
            _CLASSE = _CLASSE or {}
            _CLASSE[u.id] = u.type
        end
    end
end

local out = {}
for id, n in pairs(jogos) do
    out[#out + 1] = table.concat({ id, _NOMES[id], _CLASSE[id], n, vitorias[id] }, "~")
end
return table.concat(out, "|")
'''


def rodar(lua, fn, tank: int) -> dict[int, tuple]:
    bruto = fn(BATALHAS, LEVEL, tank)
    if bruto.startswith("TANKS_INSUFICIENTES"):
        raise SystemExit(bruto)
    saida = {}
    for campo in bruto.split("|"):
        ident, nome, classe, n, v = campo.split("~")
        saida[int(ident)] = (nome, classe, int(n), int(v))
    return saida


def main() -> int:
    lua = new_runtime()
    fn = lua.eval(f"function(...) {LUA} end")
    contra_tank = rodar(lua, fn, 1)
    controle = rodar(lua, fn, 0)

    linhas = []
    for ident, (nome, classe, n1, v1) in contra_tank.items():
        if ident not in controle:
            continue
        _, _, n0, v0 = controle[ident]
        if n1 < 40 or n0 < 40:
            continue
        p1, p0 = v1 / n1, v0 / n0
        erro = math.sqrt(p1 * (1 - p1) / n1 + p0 * (1 - p0) / n0) * 100
        linhas.append({
            "id": ident, "personagem": nome, "classe": classe,
            "vs_tanks": round(p1 * 100, 1),
            "vs_normal": round(p0 * 100, 1),
            "efeito_anti_tank": round((p1 - p0) * 100, 1),
            "erro_padrao": round(erro, 1),
            "batalhas": n1 + n0,
        })
    linhas.sort(key=lambda r: -r["efeito_anti_tank"])

    caminho = DOCS / "anti_tank.csv"
    with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=list(linhas[0].keys()), delimiter=";")
        w.writeheader()
        w.writerows(linhas)
    json.dump(linhas, open(DOCS / "anti_tank.json", "w"), ensure_ascii=False)

    porClasse = defaultdict(list)
    for r in linhas:
        porClasse[r["classe"]].append(r["efeito_anti_tank"])
    print(f"{caminho.name}: {len(linhas)} personagens  |  {BATALHAS} batalhas por condicao")
    print("\nefeito medio por classe (o ciclo do motor aparece aqui):")
    for classe, vals in sorted(porClasse.items(), key=lambda kv: -sum(kv[1]) / len(kv[1])):
        print(f"   {classe:<12}{sum(vals) / len(vals):+6.1f}pp   ({len(vals)} kits)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
