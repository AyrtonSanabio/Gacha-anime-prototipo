"""Metrica secundaria de balanceamento: valor de UTILIDADE, nao taxa de vitoria.

Por que existe
--------------
`simulate_character_kits.py` mede taxa de vitoria em 6x6 com times aleatorios.
Essa metrica nao enxerga cura entregue, dano evitado, SP negado nem acao inimiga
anulada, entao TODO kit de suporte/controle aparece quebrado por construcao --
a cauda fraca daquele relatorio e quase toda suporte (Nami Hora do Cha, Luffy
Natal, Nami Cantora, Luffy Carnaval) e o topo e quase todo tank/sustain.

Aqui a pergunta e outra: com este personagem no time, o TIME inteiro vai melhor?
Cada personagem e medido por diferenca contra um controle:

    time COM o personagem  x  o MESMO time com ele trocado por um kit neutro

O kit neutro e o Luffy Base (20043), documentado no proprio kit como
"propositalmente simples e de baixo poder". A diferenca isola a contribuicao.

Saidas por personagem (todas em pontos percentuais de diferenca vs. o controle):
  delta_vitoria    -- quanto ele muda a chance de vitoria do time
  delta_vida_time  -- quanto de vida a mais o time termina (mede cura/mitigacao)
  delta_rodadas    -- quanto ele alonga ou encurta a luta (mede controle)
  indice_utilidade -- combinacao ponderada; e por ele que suporte deve ser julgado

Uso:
    python tools/simulate_support_value.py            # 300 pares por personagem
    python tools/simulate_support_value.py 600        # mais amostra, menos ruido
"""

from __future__ import annotations

import csv
import sys
from pathlib import Path

from validate_game import ROOT, new_runtime

PAIRS_DEFAULT = 300
LEVEL = 50
NEUTRAL_ID = 20043  # Luffy Base: kit declaradamente simples, serve de regua
OUT_CSV = ROOT / "docs" / "valor_de_utilidade.csv"
OUT_MD = ROOT / "docs" / "RELATORIO_VALOR_DE_UTILIDADE.md"

SIMULATION = r'''
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

local pairs_count, level, neutralId = ...

local pool, neutral = {}, nil
for _, character in ipairs(CharacterData.sampleRoster) do
    if CharacterKits.has(character.id) then
        pool[#pool + 1] = character
        if character.id == neutralId then neutral = character end
    end
end

local function shuffled(excluded)
    local values = {}
    for _, character in ipairs(pool) do
        if not excluded[character.id] then values[#values + 1] = character end
    end
    for i = #values, 2, -1 do
        local j = math.random(i)
        values[i], values[j] = values[j], values[i]
    end
    return values
end

local function units(characters, team)
    local out = {}
    for slot, character in ipairs(characters) do
        out[slot] = Combat.makeUnit(character,
            CharacterData.getStatAtLevel(character, level), team, slot)
    end
    return out
end

-- Roda a MESMA composicao duas vezes: uma com o focal, outra com o neutro no
-- lugar dele. Inimigos identicos nos dois casos.
local function measure(focal, allies, enemies)
    local withTeam, withoutTeam = { focal }, { neutral }
    for index = 1, 5 do
        withTeam[index + 1] = allies[index]
        withoutTeam[index + 1] = allies[index]
    end
    local a = Combat.simulate(units(withTeam, "player"), units(enemies, "enemy"), { maxRounds = 24 })
    local b = Combat.simulate(units(withoutTeam, "player"), units(enemies, "enemy"), { maxRounds = 24 })
    return a, b
end

local result = {}
for _, focal in ipairs(pool) do
    if focal.id ~= neutralId then
        local winWith, winWithout, hpWith, hpWithout, roundsWith, roundsWithout, samples =
            0, 0, 0, 0, 0, 0, 0
        for _ = 1, pairs_count do
            local excluded = { [focal.id] = true, [neutralId] = true }
            local options = shuffled(excluded)
            local allies = {}
            for index = 1, 5 do
                allies[index] = options[index]
                excluded[options[index].id] = true
            end
            local remaining = shuffled(excluded)
            local enemies = {}
            for index = 1, 6 do enemies[index] = remaining[index] end

            local a, b = measure(focal, allies, enemies)
            samples = samples + 1
            if a.winner == "player" then winWith = winWith + 1 end
            if b.winner == "player" then winWithout = winWithout + 1 end
            hpWith, hpWithout = hpWith + a.playerHpPct, hpWithout + b.playerHpPct
            roundsWith, roundsWithout = roundsWith + a.rounds, roundsWithout + b.rounds
        end
        result[#result + 1] = {
            id = focal.id,
            name = focal.name,
            class = CharacterKits.get(focal.id).class,
            samples = samples,
            deltaWin = (winWith - winWithout) / samples,
            deltaHp = (hpWith - hpWithout) / samples,
            deltaRounds = (roundsWith - roundsWithout) / samples,
        }
    end
end
table.sort(result, function(a, b) return a.deltaWin > b.deltaWin end)
return result
'''


def utility_index(delta_win: float, delta_hp: float) -> float:
    """Vitoria continua sendo o que importa, mas vida preservada pelo time conta.

    Peso 1.0 na vitoria e 0.5 na vida do time: um suporte que nao muda a chance
    de vitoria mas faz o time terminar com muito mais vida ainda pontua, porque
    esse colchao vira vitoria em conteudo mais duro (torre, chefe, arena).
    """
    return delta_win + 0.5 * delta_hp


def main() -> int:
    pairs_count = int(sys.argv[1]) if len(sys.argv) > 1 else PAIRS_DEFAULT
    lua = new_runtime()
    runner = lua.eval(f"function(...) {SIMULATION} end")
    rows_lua = runner(pairs_count, LEVEL, NEUTRAL_ID)

    rows = []
    for index in range(1, len(rows_lua) + 1):
        row = rows_lua[index]
        delta_win = float(row["deltaWin"]) * 100
        delta_hp = float(row["deltaHp"]) * 100
        rows.append({
            "id": int(row["id"]),
            "personagem": row["name"],
            "classe": row["class"],
            "pares": int(row["samples"]),
            "delta_vitoria": round(delta_win, 2),
            "delta_vida_time": round(delta_hp, 2),
            "delta_rodadas": round(float(row["deltaRounds"]), 2),
            "indice_utilidade": round(utility_index(delta_win, delta_hp), 2),
        })
    rows.sort(key=lambda item: item["indice_utilidade"], reverse=True)

    with OUT_CSV.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=rows[0].keys(), delimiter=";")
        writer.writeheader()
        writer.writerows(rows)

    by_class: dict[str, list[dict]] = {}
    for row in rows:
        by_class.setdefault(row["classe"], []).append(row)

    lines = [
        "# Relatorio de valor de utilidade",
        "",
        f"Cada personagem jogou {pairs_count} pares de batalhas: a mesma composicao e os mesmos",
        f"inimigos, uma vez com ele e uma vez com o kit neutro (id {NEUTRAL_ID}) no lugar dele.",
        "Os numeros sao a DIFERENCA entre os dois casos, entao medem a contribuicao dele,",
        "nao a forca do time sorteado.",
        "",
        "`indice_utilidade` = delta_vitoria + 0,5 x delta_vida_time. Kits de suporte e",
        "controle devem ser julgados por esta coluna, nao pela taxa de vitoria bruta de",
        "`RELATORIO_BALANCEAMENTO_HABILIDADES.md`.",
        "",
        "## Media por classe",
        "",
        "| Classe | Personagens | Indice medio | Delta vitoria medio | Delta vida medio |",
        "|---|---:|---:|---:|---:|",
    ]
    for classe, items in sorted(by_class.items(), key=lambda kv: -sum(r["indice_utilidade"] for r in kv[1]) / len(kv[1])):
        count = len(items)
        lines.append("| {} | {} | {:+.2f} | {:+.2f} | {:+.2f} |".format(
            classe, count,
            sum(r["indice_utilidade"] for r in items) / count,
            sum(r["delta_vitoria"] for r in items) / count,
            sum(r["delta_vida_time"] for r in items) / count))

    lines += ["", "## Ranking completo", "",
              "| # | Personagem | Classe | Indice | Delta vitoria | Delta vida time | Delta rodadas |",
              "|---:|---|---|---:|---:|---:|---:|"]
    for position, row in enumerate(rows, start=1):
        lines.append("| {} | {} | {} | {:+.2f} | {:+.2f} | {:+.2f} | {:+.2f} |".format(
            position, row["personagem"], row["classe"], row["indice_utilidade"],
            row["delta_vitoria"], row["delta_vida_time"], row["delta_rodadas"]))

    OUT_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Personagens: {len(rows)}")
    print(f"Pares por personagem: {pairs_count} ({pairs_count * 2} batalhas)")
    print(f"CSV: {OUT_CSV}")
    print(f"Relatorio: {OUT_MD}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
