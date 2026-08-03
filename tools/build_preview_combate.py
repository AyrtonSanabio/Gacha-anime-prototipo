"""Gera os dados do preview de combate a partir dos arquivos REAIS do jogo.

O preview antigo (gacha-materiais/.../07_PREVIEW_ANIMACOES) le do pacote de
producao e mostra tambem personagens que ainda sao so prompt. Este aqui le de
`cliente/res`, ou seja, exatamente o que o jogo carrega, e traz junto os
numeros de tempo e os sons que o combate usa de verdade.

Saida: cliente/preview_combate.js (consumido por cliente/preview_combate.html)
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "cliente" / "src" / "app"
RES = ROOT / "cliente" / "res"
OUT = ROOT / "cliente" / "preview_combate.js"

SEQUENCIAS = ["atk_basico", "atk_carregado", "ultimate", "hud_main"]
ROTULO = {
    "atk_basico": "Ataque básico",
    "atk_carregado": "Ataque carregado",
    "ultimate": "Ultimate",
    "hud_main": "Idle da HUD",
}


def ler(caminho: Path) -> str:
    return caminho.read_text(encoding="utf-8", errors="replace")


def numero(texto: str, chave: str, padrao: float) -> float:
    achado = re.search(rf"{chave}\s*=\s*([\d.]+)", texto)
    return float(achado.group(1)) if achado else padrao


def main() -> int:
    anim_lua = ler(SRC / "combat_animation.lua")
    # tempos que o combate usa de verdade -- lidos do codigo, nao chutados
    tempos = {
        "frameDelay": 0.035,
        "stageSpeed": numero(anim_lua, "M.STAGE_PLAYBACK_SPEED", 0.38),
        "cinematicSpeed": numero(anim_lua, "M.PLAYBACK_SPEED", 0.20),
        "fxSpeed": numero(anim_lua, "M.FX_PLAYBACK_SPEED", 0.65),
        "sequencia": [1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1],
        "idleFrameSeconds": 0.24,
    }

    # catalogo de FX: mesma lista de quadros que o CombatVfxDirector usa
    vfx = ler(SRC / "logic" / "CombatVfxDirector.lua")
    fx = {}
    for nome, quadros, tamanho in re.findall(
        r"(\w+)\s*=\s*\{\s*frames\s*=\s*\{([\d,\s]+)\}\s*,\s*size\s*=\s*(\d+)", vfx
    ):
        pasta = RES / "hud" / "fx" / "combat" / nome
        if not pasta.is_dir():
            continue
        indices = [int(n) for n in quadros.replace(" ", "").split(",") if n]
        arquivos = [f"res/hud/fx/combat/{nome}/frame_{i:02d}.png" for i in indices]
        if all((ROOT / "cliente" / a).exists() for a in arquivos):
            fx[nome] = {"frames": arquivos, "size": int(tamanho)}

    # sons: o mapa canonico do CombatAudioProfiles
    perfis = ler(SRC / "logic" / "CombatAudioProfiles.lua")
    sons = {}
    for chave, caminho in re.findall(r'(\w+)\s*=\s*"(sounds/[\w./-]+)"', perfis):
        if (RES / caminho).exists():
            sons[chave] = f"res/{caminho}"

    # elenco: so quem tem quadro em disco no cliente
    nomes = {}
    roster = ler(SRC / "logic" / "roster_curated_skins.lua")
    for ident, corpo in re.findall(r"\{ id = (\d+),(.*?)\},\n", roster):
        achado = re.search(r'name = "(.*?)"', corpo)
        if achado:
            nomes[int(ident)] = achado.group(1)

    pasta_anim = RES / "hud" / "animations"
    personagens = []
    for slug in sorted(p.name for p in pasta_anim.iterdir() if p.is_dir()):
        if not slug[0].isdigit():
            continue  # pastas do formato antigo (um golpe so)
        ident = int(slug.split("_")[0])
        seqs = {}
        for seq in SEQUENCIAS:
            quadros = sorted((pasta_anim / slug / seq).glob("frame_*.png")) if (pasta_anim / slug / seq).is_dir() else []
            if quadros:
                seqs[seq] = [f"res/hud/animations/{slug}/{seq}/{q.name}" for q in quadros]
        if seqs:
            personagens.append({
                "id": ident,
                "slug": slug,
                "nome": nomes.get(ident, slug),
                "sequencias": seqs,
            })

    dados = {
        "tempos": tempos,
        "fx": fx,
        "sons": sons,
        "rotulos": ROTULO,
        "personagens": personagens,
    }
    OUT.write_text("const DADOS = " + json.dumps(dados, ensure_ascii=False, indent=1) + ";\n",
                   encoding="utf-8")
    print(f"personagens: {len(personagens)}")
    print(f"efeitos: {len(fx)}  |  sons: {len(sons)}")
    print(f"tempo de quadro no palco: {tempos['frameDelay'] / tempos['stageSpeed']:.4f}s")
    print(f"saida: {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
