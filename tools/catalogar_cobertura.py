"""Catalogo de cobertura: o que cada personagem tem e o que falta.

Responde de uma vez perguntas que hoje exigem varrer o codigo na mao: quem nao
tem kit, quem nao tem animacao de ataque, quem nao tem voz, quem nao tem rig,
quem nao tem som de franquia, quem colide de nome com outro na interface.

Le doze fontes diferentes e cruza tudo por id:

  roster            logic/roster_*.lua              nome, classe, raridade, arte
  kit               characters/KitCatalog.lua       habilidades proprias
  forca             docs/forca_isolada.json         medicao mais recente
  arte              res/hud/*.png                   arquivo no disco
  art_bounds        logic/art_bounds.lua            ancora e area visivel
  animacao          combat_animation_pack_*.lua     perfil de animacao de ataque
  quadros           res/hud/animations/<slug>/      as imagens em si
  idle              hud_idle_data.lua               respiro na HUD
  rig               rig_data.lua + res/hud/rigs/    articulacao
  audio perfil      logic/CombatAudioProfiles.lua   som por acao
  audio quadro      logic/CombatFrameAudio.lua      som sincronizado ao quadro
  audio franquia    logic/combat_audio_site.lua     som tematico do anime
  voz               logic/CharacterAudio.lua        grito do personagem

Nao altera nada. Saida em docs/catalogo/.

Uso:  python tools/catalogar_cobertura.py
"""

from __future__ import annotations

import csv
import json
import re
from collections import defaultdict
from pathlib import Path

from validate_game import ROOT, new_runtime

SRC = ROOT / "cliente" / "src" / "app"
RES = ROOT / "cliente" / "res" / "hud"
DOCS = ROOT / "docs" / "catalogo"

LUA = r'''
local CharacterData = require("app.logic.CharacterData")
local CharacterKits = require("app.logic.CharacterKits")
local CharacterAudio = require("app.logic.CharacterAudio")

local function temVoz(c)
    if CharacterAudio.VOICES and CharacterAudio.VOICES[c.id] then return true end
    local base = c.baseCharacter or c.name or ""
    if CharacterAudio.VOICES_BY_BASE and CharacterAudio.VOICES_BY_BASE[base] then return true end
    if CharacterAudio.ACTION_VOICES_BY_BASE and CharacterAudio.ACTION_VOICES_BY_BASE[base] then return true end
    return false
end

local out = {}
for _, c in ipairs(CharacterData.sampleRoster) do
    local s = CharacterData.getStatAtLevel(c, 50)
    out[#out + 1] = table.concat({
        c.id,
        c.name or "?",
        c.baseCharacter or "",
        c.anime or "?",
        c.charType or "?",
        c.rarityName or "?",
        c.stars or 0,
        CharacterKits.has(c.id) and "1" or "0",
        temVoz(c) and "1" or "0",
        c.fullbody or "",
        c.portrait or "",
        math.floor(s.hp or 0),
        math.floor(s.atk or 0),
    }, "~")
end
return table.concat(out, "|")
'''

CAMPOS = ["id", "personagem", "base", "anime", "classe", "raridade", "estrelas",
          "kit", "voz", "arte", "retrato", "hp50", "atk50"]


def ids_em(caminho: Path, padrao: str) -> set[int]:
    """Ids citados num arquivo Lua, pelo padrao dado."""
    if not caminho.exists():
        return set()
    texto = caminho.read_text(encoding="utf-8", errors="ignore")
    return {int(m) for m in re.findall(padrao, texto)}


def slugs_em(caminho: Path) -> dict[int, str]:
    if not caminho.exists():
        return {}
    texto = caminho.read_text(encoding="utf-8", errors="ignore")
    return {int(i): s for i, s in re.findall(r'id\s*=\s*(\d+).*?slug\s*=\s*"([^"]+)"', texto)}


def elementos_por_id() -> dict[int, str]:
    catalogo = SRC / "characters" / "KitCatalog.lua"
    if not catalogo.exists():
        return {}
    texto = catalogo.read_text(encoding="utf-8", errors="ignore")
    saida = {}
    for m in re.finditer(r"K\[(\d+)\]\s*=(.*?)(?=\nK\[|\Z)", texto, re.S):
        elem = re.search(r'element\s*=\s*"(\w+)"', m.group(2))
        if elem:
            saida[int(m.group(1))] = elem.group(1)
    return saida


def compacto(nome: str, base: str) -> str:
    valor = base or nome or ""
    valor = re.sub(r"\s*\([^)]*\)\s*$", "", valor)
    return valor


def main() -> int:
    bruto = new_runtime().eval(f"function() {LUA} end")()
    personagens = []
    for campo in bruto.split("|"):
        if not campo.strip():
            continue
        valores = campo.split("~")
        registro = dict(zip(CAMPOS, valores))
        registro["id"] = int(registro["id"])
        registro["estrelas"] = int(registro["estrelas"])
        registro["hp50"] = int(registro["hp50"])
        registro["atk50"] = int(registro["atk50"])
        personagens.append(registro)

    # --- fontes de cobertura ---
    idle = ids_em(SRC / "hud_idle_data.lua", r"\[(\d+)\]\s*=")
    rig = ids_em(SRC / "rig_data.lua", r"\[(\d+)\]\s*=")
    perfil_audio = ids_em(SRC / "logic" / "CombatAudioProfiles.lua", r"\[(\d+)\]\s*=")
    audio_quadro = ids_em(SRC / "logic" / "CombatFrameAudio.lua", r"\[(\d+)\]\s*=")
    audio_franquia = ids_em(SRC / "logic" / "combat_audio_site.lua", r"\[(\d+)\]\s*=")
    anim = slugs_em(SRC / "combat_animation_pack_2026_07_17.lua")
    anim.update(slugs_em(SRC / "combat_animation.lua"))
    bounds_txt = (SRC / "logic" / "art_bounds.lua").read_text(encoding="utf-8", errors="ignore") \
        if (SRC / "logic" / "art_bounds.lua").exists() else ""
    elementos = elementos_por_id()

    pastas_anim = {p.name for p in (RES / "animations").iterdir()} if (RES / "animations").exists() else set()
    pastas_rig = {p.name for p in (RES / "rigs").iterdir()} if (RES / "rigs").exists() else set()

    forca = {}
    caminho_forca = ROOT / "docs" / "forca_isolada.json"
    if caminho_forca.exists():
        forca = {x["id"]: x["forca_isolada"] for x in json.load(caminho_forca.open(encoding="utf-8"))}

    # colisao de nome curto na interface
    contagem = defaultdict(int)
    for p in personagens:
        contagem[compacto(p["personagem"], p["base"])] += 1

    linhas = []
    for p in personagens:
        slug = anim.get(p["id"], "")
        curto = compacto(p["personagem"], p["base"])
        linhas.append({
            "id": p["id"],
            "personagem": p["personagem"],
            "anime": p["anime"],
            "classe": p["classe"],
            "raridade": p["raridade"],
            "estrelas": p["estrelas"],
            "hp_nivel50": p["hp50"],
            "atk_nivel50": p["atk50"],
            "kit_proprio": p["kit"],
            "forca_isolada": forca.get(p["id"], ""),
            "elemento": elementos.get(p["id"], ""),
            "arte_corpo": "1" if p["arte"] and (RES / p["arte"]).exists() else "0",
            "arte_retrato": "1" if p["retrato"] and (RES / p["retrato"]).exists() else "0",
            "art_bounds": "1" if p["arte"] and f'["{p["arte"]}"]' in bounds_txt else "0",
            "anim_perfil": "1" if p["id"] in anim else "0",
            "anim_quadros": "1" if slug and slug in pastas_anim else "0",
            "idle_hud": "1" if p["id"] in idle else "0",
            "rig": "1" if (p["id"] in rig and slug in pastas_rig) else "0",
            "audio_perfil": "1" if p["id"] in perfil_audio else "0",
            "audio_quadro": "1" if p["id"] in audio_quadro else "0",
            "audio_franquia": "1" if p["id"] in audio_franquia else "0",
            "voz": p["voz"],
            "nome_colide": "1" if contagem[curto] > 1 else "0",
            "nome_curto": curto,
        })
    linhas.sort(key=lambda r: (r["classe"], -r["hp_nivel50"]))

    DOCS.mkdir(parents=True, exist_ok=True)
    geral = DOCS / "COBERTURA_GERAL.csv"
    with geral.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=list(linhas[0].keys()), delimiter=";")
        w.writeheader()
        w.writerows(linhas)

    # --- listas de pendencia, uma por lacuna ---
    LACUNAS = [
        ("SEM_KIT", "kit_proprio", "usa o ataque generico de Skills.lua"),
        ("SEM_ANIMACAO_ATAQUE", "anim_perfil", "sem perfil de animacao de ataque"),
        ("SEM_QUADROS_ANIMACAO", "anim_quadros", "perfil existe mas as imagens nao estao no disco"),
        ("SEM_IDLE", "idle_hud", "sem respiro animado na HUD"),
        ("SEM_RIG", "rig", "sem articulacao"),
        ("SEM_AUDIO_PERFIL", "audio_perfil", "sem som por acao"),
        ("SEM_AUDIO_QUADRO", "audio_quadro", "sem som sincronizado ao quadro"),
        ("SEM_AUDIO_FRANQUIA", "audio_franquia", "sem som tematico do anime"),
        ("SEM_VOZ", "voz", "sem grito proprio"),
        ("SEM_ART_BOUNDS", "art_bounds", "sem ancora: a arte pode ficar desalinhada no palco"),
    ]
    resumo = []
    for nome, coluna, motivo in LACUNAS:
        faltando = [r for r in linhas if r[coluna] == "0"]
        if faltando:
            caminho = DOCS / f"PENDENCIA_{nome}.csv"
            with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
                w = csv.DictWriter(fh, fieldnames=list(faltando[0].keys()), delimiter=";")
                w.writeheader()
                w.writerows(faltando)
        resumo.append((nome, len(faltando), len(linhas), motivo))

    colisoes = sorted({r["nome_curto"] for r in linhas if r["nome_colide"] == "1"})
    com_kit = [r for r in linhas if r["kit_proprio"] == "1"]

    # --- indice legivel ---
    indice = DOCS / "INDICE.md"
    with indice.open("w", encoding="utf-8") as fh:
        fh.write("# Catalogo de cobertura\n\n")
        fh.write(f"Gerado por `tools/catalogar_cobertura.py`. **{len(linhas)} personagens ativos**, ")
        fh.write(f"dos quais **{len(com_kit)} com kit proprio**.\n\n")
        fh.write("Planilha completa: `COBERTURA_GERAL.csv` (uma linha por personagem, ")
        fh.write("uma coluna por recurso, `1` = tem, `0` = falta).\n\n## Lacunas\n\n")
        fh.write("| lacuna | faltam | % | o que significa | arquivo |\n")
        fh.write("|---|---|---|---|---|\n")
        for nome, quantos, total, motivo in sorted(resumo, key=lambda t: -t[1]):
            arq = f"`PENDENCIA_{nome}.csv`" if quantos else "—"
            fh.write(f"| {nome.replace('_', ' ').title()} | **{quantos}** | {quantos/total*100:.0f}% | {motivo} | {arq} |\n")
        fh.write(f"\n## Nomes que colidem na interface\n\n")
        fh.write(f"{len(colisoes)} nomes curtos sao produzidos por mais de um personagem ativo. ")
        fh.write("A interface desempata mostrando o tema entre parenteses.\n\n")
        for nome in colisoes:
            quantos = contagem[nome]
            fh.write(f"- **{nome}** — {quantos} personagens\n")
        fh.write("\n## Por classe\n\n| classe | total | com kit | sem kit |\n|---|---|---|---|\n")
        porClasse = defaultdict(lambda: [0, 0])
        for r in linhas:
            porClasse[r["classe"]][0] += 1
            if r["kit_proprio"] == "1":
                porClasse[r["classe"]][1] += 1
        for classe, (total, comkit) in sorted(porClasse.items(), key=lambda kv: -kv[1][0]):
            fh.write(f"| {classe} | {total} | {comkit} | {total - comkit} |\n")

    # --- assets orfaos: arquivo no disco que personagem nenhum referencia ---
    referenciadas = set()
    for reg in personagens:
        if reg["arte"]:
            referenciadas.add(reg["arte"])
        if reg["retrato"]:
            referenciadas.add(reg["retrato"])
    fonte = "".join(
        arq.read_text(encoding="utf-8", errors="ignore")
        for arq in SRC.rglob("*.lua") if "_backups" not in str(arq)
    )
    orfaos = []
    for arquivo in sorted(RES.glob("*.png")):
        if arquivo.name in referenciadas:
            continue
        # pode ser arte de item, fundo ou icone: so conta como orfa se NENHUM
        # arquivo Lua do projeto cita o nome
        if f'"{arquivo.name}"' not in fonte:
            orfaos.append({"arquivo": arquivo.name,
                           "kb": round(arquivo.stat().st_size / 1024, 1)})
    if orfaos:
        caminho = DOCS / "PENDENCIA_ASSETS_ORFAOS.csv"
        with caminho.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=["arquivo", "kb"], delimiter=";")
            w.writeheader()
            w.writerows(orfaos)

    print(f"{len(linhas)} personagens catalogados  |  {len(com_kit)} com kit\n")
    print(f"assets orfaos em res/hud: {len(orfaos)}  |  {sum(o[chr(39)+chr(39)] if False else o['kb'] for o in orfaos)/1024:.1f} MB")
    print(f"{'lacuna':<26}{'faltam':>8}{'%':>7}")
    for nome, quantos, total, _ in sorted(resumo, key=lambda t: -t[1]):
        print(f"{nome:<26}{quantos:>8}{quantos/total*100:>6.0f}%")
    print(f"\nnomes que colidem na interface: {len(colisoes)}")
    print(f"\n{DOCS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
