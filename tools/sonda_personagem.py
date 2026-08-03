"""Mede direto se o ATK de um personagem muda o resultado do time dele.

O calibrador (calibrar_orcamento.py) estima a inclinacao de todos os 97 kits de
uma vez, com erro padrao de ~0,09. Quando o numero de um kit especifico importa
-- porque ele esta perto de zero, ou porque acabou de ser alterado -- vale medir
sem modelo no meio: o focal entra sempre no mesmo time, com o ATK multiplicado,
e compara-se a taxa de vitoria.

Serve principalmente para kits PARASITAS, que calculam o proprio dano a partir
dos atributos de outra unidade (a Ino usa o ATK do inimigo possuido, a Nami
Cantora usa o do aliado copiado). Neles a inclinacao perto de zero nao e ruido,
e o sintoma: nada que voce der ao personagem chega ao resultado.

Uso:  python tools/sonda_personagem.py <id> [batalhas_por_condicao]
"""

from __future__ import annotations

import math
import sys

from validate_game import new_runtime

FOCAL = int(sys.argv[1]) if len(sys.argv) > 1 else 20034
N = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
LEVEL = 50
MULTIPLICADORES = (0.5, 1.0, 2.0)

LUA = r'''
local batalhas, level, mult, alvoId = ...
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

local pool, focal = {}, nil
for _, c in ipairs(CharacterData.sampleRoster) do
    if c.id == alvoId then focal = c
    elseif CharacterKits.has(c.id) then pool[#pool + 1] = c end
end
if not focal then return "SEM_PERSONAGEM" end

local function sorteia(n, excluidos)
    local vals = {}
    for _, c in ipairs(pool) do if not excluidos[c.id] then vals[#vals + 1] = c end end
    for i = #vals, 2, -1 do local j = math.random(i); vals[i], vals[j] = vals[j], vals[i] end
    local out, ex = {}, {}
    for i = 1, n do out[i] = vals[i]; ex[vals[i].id] = true end
    return out, ex
end

math.randomseed(alvoId)
local vitorias, dano, mortes, perdidas, ults = 0, 0, 0, 0, 0

for _ = 1, batalhas do
    local aliados, ex = sorteia(5, { [alvoId] = true })
    ex[alvoId] = true
    local inimigos = sorteia(6, ex)

    local P, E = {}, {}
    -- slot sorteado para nao fixar o focal na linha de frente, que inflaria a
    -- taxa de morte dele e enviesaria a comparacao
    local slotFocal = math.random(6)
    local fila = {}
    for i, c in ipairs(aliados) do fila[#fila + 1] = c end
    table.insert(fila, slotFocal, focal)
    for slot, c in ipairs(fila) do
        P[slot] = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), "player", slot)
    end
    P[slotFocal].atk = math.max(1, math.floor((P[slotFocal].atk or 0) * mult))
    for i, c in ipairs(inimigos) do
        E[i] = Combat.makeUnit(c, CharacterData.getStatAtLevel(c, level), "enemy", i)
    end

    local battle = Combat.newBattle(P, E)
    CharacterKits.prepareBattle(battle)
    local alvo = P[slotFocal]

    for round = 1, 32 do
        battle.round = round
        for _, unit in ipairs(Combat.buildTurnOrder(battle)) do
            if Combat.isAlive(unit) then
                local ev = Combat.unitTurn(battle, unit)
                if unit == alvo and ev then
                    dano = dano + (ev.damage or 0)
                    if ev.blocked then perdidas = perdidas + 1 end
                    if ev.action == "ultimate" then ults = ults + 1 end
                end
                if Combat.checkOver(battle) then break end
            end
        end
        if battle.over then break end
    end

    if alvo.hp <= 0 then mortes = mortes + 1 end
    local vencedor = battle.winner
    if not vencedor then
        vencedor = Combat.teamHpPct(battle.player) >= Combat.teamHpPct(battle.enemy) and "player" or "enemy"
    end
    if vencedor == "player" then vitorias = vitorias + 1 end
end

return table.concat({ focal.name, vitorias, dano, mortes, perdidas, ults }, "|")
'''


def main() -> int:
    fn = new_runtime().eval(f"function(...) {LUA} end")
    taxa, nome = {}, str(FOCAL)

    print(f"id {FOCAL} -- {N} batalhas por condicao, nivel {LEVEL}\n")
    print(f"{'mult ATK':<10}{'vitoria':>10}{'dano/batalha':>15}"
          f"{'morte':>9}{'ults':>8}{'acoes perdidas':>17}")
    for m in MULTIPLICADORES:
        bruto = fn(N, LEVEL, m, FOCAL)
        if bruto == "SEM_PERSONAGEM":
            print(f"personagem {FOCAL} nao esta no elenco ativo")
            return 1
        nome, vit, dano, mortes, perdidas, ults = bruto.split("|")
        vit, dano, mortes = int(vit), int(dano), int(mortes)
        taxa[m] = vit / N
        print(f"{m:<10.2f}{vit / N * 100:>9.1f}%{dano // N:>15}"
              f"{mortes / N * 100:>8.1f}%{ults:>8}{perdidas:>17}")

    lo, hi = taxa[min(MULTIPLICADORES)], taxa[max(MULTIPLICADORES)]
    se = math.sqrt(lo * (1 - lo) / N + hi * (1 - hi) / N)
    delta = hi - lo
    incl = ((math.log(hi / (1 - hi)) - math.log(lo / (1 - lo)))
            / (math.log(max(MULTIPLICADORES)) - math.log(min(MULTIPLICADORES))))
    print(f"\n{nome}")
    print(f"  diferenca {max(MULTIPLICADORES)}x - {min(MULTIPLICADORES)}x = {delta * 100:+.2f}pp"
          f"   (erro padrao {se * 100:.2f}pp -> {abs(delta) / se:.1f} sigma)")
    print(f"  inclinacao de dano medida: {incl:+.3f}   (media do elenco: +0,846)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
