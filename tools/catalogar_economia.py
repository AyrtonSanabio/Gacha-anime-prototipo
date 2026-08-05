"""Catalogo de economia e do save.

Duas saidas, so de leitura:

  ECONOMIA.md   moedas, custos, recompensas e limites diarios, reunidos dos
                arquivos onde estao espalhados. Hoje a curva inteira nao esta em
                lugar nenhum: cada modo define os proprios numeros e ninguem ve
                o conjunto.

  SAVE.md       arvore do estado persistido, com o tipo de cada campo e o valor
                inicial. Serve para responder o que quebra num save antigo
                quando um campo novo aparece.

Uso:  python tools/catalogar_economia.py
"""

from __future__ import annotations

import re
from pathlib import Path

from validate_game import ROOT, new_runtime

SRC = ROOT / "cliente" / "src" / "app"
DOCS = ROOT / "docs" / "catalogo"

# valores economicos ficam espalhados; estes sao os arquivos que os definem
FONTES = [
    ("Configuracao de combate", SRC / "logic" / "BattleConfig.lua"),
    ("Progressao", SRC / "logic" / "Progression.lua"),
    ("Recrutamento", SRC / "logic" / "Recruit.lua"),
    ("Campanha", SRC / "logic" / "Campaign.lua"),
    ("Mercado", SRC / "logic" / "Market.lua"),
    ("Loja", SRC / "logic" / "Shop.lua"),
    ("Torre", SRC / "logic" / "TrialTower.lua"),
    ("Arena", SRC / "logic" / "Arena.lua"),
    ("Mineracao", SRC / "logic" / "Mining.lua"),
    ("Exploracao", SRC / "logic" / "Explore.lua"),
    ("Equipamento", SRC / "logic" / "EquipmentInstances.lua"),
    ("Desmontagem", SRC / "logic" / "Disassemble.lua"),
    ("Guilda", SRC / "logic" / "Guild.lua"),
    ("Eventos", SRC / "logic" / "Events.lua"),
]

# nomes que denunciam numero de economia
INTERESSE = re.compile(
    r"(cost|custo|price|preco|reward|recompensa|coin|moeda|diamond|diamante|"
    r"stamina|energia|xp|limit|limite|max|chance|rate|taxa|drop|shard|fragmento|"
    r"daily|diario|free|gratis|refresh|cooldown)", re.I)

LUA_SAVE = r'''
local shared = require("app.shared_state")
local function tipo(v)
    local t = type(v)
    if t == "table" then
        local n = 0
        for _ in pairs(v) do n = n + 1 end
        return "tabela(" .. n .. ")"
    end
    if t == "string" then return 'texto "' .. tostring(v):sub(1, 18) .. '"' end
    return t .. " = " .. tostring(v)
end
local linhas = {}
local function anda(t, prefixo, nivel)
    if nivel > 2 then return end
    local chaves = {}
    for k in pairs(t) do if type(k) == "string" then chaves[#chaves + 1] = k end end
    table.sort(chaves)
    for _, k in ipairs(chaves) do
        local v = t[k]
        linhas[#linhas + 1] = string.rep("  ", nivel) .. k .. "~" .. tipo(v)
        if type(v) == "table" and nivel < 2 then anda(v, prefixo .. "." .. k, nivel + 1) end
    end
end
anda(shared, "", 0)
return table.concat(linhas, "\n")
'''


def main() -> int:
    DOCS.mkdir(parents=True, exist_ok=True)

    # ---------- economia ----------
    blocos = []
    for rotulo, caminho in FONTES:
        if not caminho.exists():
            continue
        achados = []
        for numero, linha in enumerate(caminho.read_text(encoding="utf-8", errors="ignore").split("\n"), 1):
            limpa = linha.strip()
            if limpa.startswith("--") or "=" not in limpa:
                continue
            # so linhas que atribuem NUMERO e cujo nome cheira a economia
            atrib = re.match(r"([\w.\[\]\"']+)\s*=\s*([\d.]+)\s*,?\s*(--.*)?$", limpa)
            if atrib and INTERESSE.search(atrib.group(1)):
                achados.append((numero, atrib.group(1), atrib.group(2),
                                (atrib.group(3) or "").lstrip("- ").strip()))
        if achados:
            blocos.append((rotulo, caminho.name, achados))

    with (DOCS / "ECONOMIA.md").open("w", encoding="utf-8") as fh:
        fh.write("# Economia\n\n")
        fh.write("Gerado por `tools/catalogar_economia.py`. Reune os numeros de economia ")
        fh.write("espalhados pelos modulos de modo. **Nao e exaustivo**: pega atribuicao ")
        fh.write("direta de numero cujo nome remete a custo, recompensa, limite ou chance. ")
        fh.write("Formula e tabela composta ficam de fora e precisam ser lidas no arquivo.\n\n")
        total = sum(len(a) for _, _, a in blocos)
        fh.write(f"**{total} valores** em {len(blocos)} modulos.\n\n")
        for rotulo, arquivo, achados in blocos:
            fh.write(f"## {rotulo}\n\n`{arquivo}`\n\n| linha | campo | valor | comentario |\n|---|---|---|---|\n")
            for numero, campo, valor, nota in achados:
                fh.write(f"| {numero} | `{campo}` | {valor} | {nota} |\n")
            fh.write("\n")

    # ---------- save ----------
    bruto = new_runtime().eval(f"function() {LUA_SAVE} end")()
    with (DOCS / "SAVE.md").open("w", encoding="utf-8") as fh:
        fh.write("# Estado persistido\n\n")
        fh.write("Gerado por `tools/catalogar_economia.py` a partir do `shared_state` recem-criado, ")
        fh.write("ou seja: **os valores abaixo sao o estado inicial de um jogador novo**. ")
        fh.write("Dois niveis de profundidade.\n\n")
        fh.write("Serve para responder o que falta num save antigo quando um campo novo aparece — ")
        fh.write("`StateMerge` preenche o que faltar, e esta arvore diz com o que.\n\n```\n")
        for linha in bruto.split("\n"):
            if "~" in linha:
                chave, valor = linha.split("~", 1)
                fh.write(f"{chave:<34} {valor}\n")
        fh.write("```\n")

    campos = sum(1 for linha in bruto.split("\n") if "~" in linha)
    print(f"economia: {total} valores em {len(blocos)} modulos")
    print(f"save: {campos} campos mapeados (dois niveis)")
    print(f"\n{DOCS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
