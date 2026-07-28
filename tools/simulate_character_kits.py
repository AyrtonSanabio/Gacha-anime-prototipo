"""Monte Carlo reproducivel para os kits especiais de combate."""

from __future__ import annotations

import csv
from pathlib import Path

from validate_game import ROOT, new_runtime


TRIALS_PER_SIDE = 200
LEVEL = 50
OUT_CSV = ROOT / "docs" / "balanceamento_habilidades.csv"
OUT_MD = ROOT / "docs" / "RELATORIO_BALANCEAMENTO_HABILIDADES.md"


SIMULATION = r'''
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local Combat = require("app.logic.Combat")

local trials, level = ...
local pool = {}
for _, character in ipairs(CharacterData.sampleRoster) do
    if CharacterKits.has(character.id) then pool[#pool + 1] = character end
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

local function draft(focal)
    local team, excluded = { focal }, { [focal.id] = true }
    local options = shuffled(excluded)
    for i = 1, 5 do team[#team + 1] = options[i]; excluded[options[i].id] = true end
    local enemies, remaining = {}, shuffled(excluded)
    for i = 1, 6 do enemies[i] = remaining[i] end
    return team, enemies
end

local function units(characters, team)
    local out = {}
    for slot, character in ipairs(characters) do
        out[slot] = Combat.makeUnit(character,
            CharacterData.getStatAtLevel(character, level), team, slot)
    end
    return out
end

local result = {}
for _, focal in ipairs(pool) do
    local wins, rounds, hpLeft, battles = 0, 0, 0, 0
    for _ = 1, trials do
        local focalTeam, otherTeam = draft(focal)
        local first = Combat.simulate(units(focalTeam, "player"), units(otherTeam, "enemy"), { maxRounds = 24 })
        battles = battles + 1
        if first.winner == "player" then wins = wins + 1 end
        rounds = rounds + first.rounds
        hpLeft = hpLeft + first.playerHpPct

        local second = Combat.simulate(units(otherTeam, "player"), units(focalTeam, "enemy"), { maxRounds = 24 })
        battles = battles + 1
        if second.winner == "enemy" then wins = wins + 1 end
        rounds = rounds + second.rounds
        hpLeft = hpLeft + second.enemyHpPct
    end
    result[#result + 1] = {
        id = focal.id,
        name = focal.name,
        class = CharacterKits.get(focal.id).class,
        battles = battles,
        winRate = wins / battles,
        avgRounds = rounds / battles,
        avgHp = hpLeft / battles,
    }
end
table.sort(result, function(a, b) return a.winRate > b.winRate end)
return result
'''


def main() -> int:
    lua = new_runtime()
    runner = lua.eval(f"function(...) {SIMULATION} end")
    rows_lua = runner(TRIALS_PER_SIDE, LEVEL)
    rows = []
    for index in range(1, len(rows_lua) + 1):
        row = rows_lua[index]
        rows.append({
            "id": int(row["id"]),
            "personagem": row["name"],
            "classe": row["class"],
            "batalhas": int(row["battles"]),
            "taxa_vitoria": round(float(row["winRate"]) * 100, 2),
            "rodadas_medias": round(float(row["avgRounds"]), 2),
            "vida_restante_media": round(float(row["avgHp"]) * 100, 2),
        })

    with OUT_CSV.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=rows[0].keys(), delimiter=";")
        writer.writeheader()
        writer.writerows(rows)

    strong = [row for row in rows if row["taxa_vitoria"] >= 58]
    weak = [row for row in rows if row["taxa_vitoria"] <= 42]
    lines = [
        "# Relatorio de balanceamento dos kits",
        "",
        f"Simulacao Monte Carlo: nivel {LEVEL}, {TRIALS_PER_SIDE * 2} batalhas por personagem, "
        "equipes 6v6 aleatorias e teste espelhado nos dois lados.",
        "",
        "## Fora da faixa recomendada",
        "",
        "Faixa inicial usada: 42% a 58% de vitorias.",
        "",
        "### Muito fortes",
        "",
    ]
    lines.extend(f"- {r['personagem']}: {r['taxa_vitoria']:.2f}%" for r in strong)
    if not strong: lines.append("- Nenhum.")
    lines.extend(["", "### Muito fracos", ""])
    lines.extend(f"- {r['personagem']}: {r['taxa_vitoria']:.2f}%" for r in weak)
    if not weak: lines.append("- Nenhum.")
    lines.extend(["", "## Ranking completo", "", "| # | Personagem | Classe | Vitoria | Rodadas | Vida restante |", "|---:|---|---|---:|---:|---:|"])
    for position, row in enumerate(rows, 1):
        lines.append(f"| {position} | {row['personagem']} | {row['classe']} | {row['taxa_vitoria']:.2f}% | {row['rodadas_medias']:.2f} | {row['vida_restante_media']:.2f}% |")
    OUT_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"Personagens: {len(rows)}")
    print(f"Batalhas: {sum(r['batalhas'] for r in rows)}")
    print(f"Muito fortes: {len(strong)} | Muito fracos: {len(weak)}")
    print(f"CSV: {OUT_CSV}")
    print(f"Relatorio: {OUT_MD}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
