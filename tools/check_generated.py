# -*- coding: utf-8 -*-
"""Avisa quando um arquivo GERADO foi editado a mao.

Sete modulos Lua do jogo sao saida de ferramenta, mas moram lado a lado com os
escritos a mao e nada no caminho denuncia isso. Editar um deles parece funcionar
-- ate a proxima execucao do gerador jogar a alteracao fora em silencio. Com
mais de um assistente mexendo no projeto, isso ja custou trabalho.

    python check_generated.py            # confere; sai 1 se algo divergiu
    python check_generated.py --update   # aceita o estado atual como referencia
                                         # (rode DEPOIS de regerar de verdade)
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "cliente" / "src" / "app"
MANIFESTO = Path(__file__).resolve().parent / "generated_manifest.json"

# arquivo -> ferramenta que o produz
GERADOS = {
    "combat_animation_pack_2026_07_17.lua": "gacha-materiais/_pipeline/gen_lua.py",
    "hud_idle_data.lua": "tools/fix_hud_idle_alignment.py",
    "items.lua": "tools/import_items.py",
    "rig_data.lua": "tools/build_character_rig.py",
    "logic/art_bounds.lua": "tools/build_art_bounds.py",
    "logic/roster_curated_skins.lua": "tools/import_ready_skins.py",
    "logic/roster_naruto_artfb.lua": "tools/import_cast.py",
    "logic/roster_one_piece_extracted.lua": "tools/preserve_extracted_one_piece_roster.py",
    "logic/combat_audio_site.lua": "gacha-materiais/_pipeline/gerar_audio_do_site.py",
}


def digest(caminho: Path) -> str:
    return hashlib.sha256(caminho.read_bytes()).hexdigest()


def main() -> int:
    atualizar = "--update" in sys.argv
    anterior = {}
    if MANIFESTO.is_file():
        anterior = json.loads(MANIFESTO.read_text(encoding="utf-8")).get("arquivos", {})

    atual, ausentes, sem_aviso, alterados = {}, [], [], []
    for relativo, ferramenta in sorted(GERADOS.items()):
        caminho = APP / relativo
        if not caminho.is_file():
            ausentes.append(relativo)
            continue
        atual[relativo] = digest(caminho)
        cabeca = caminho.read_text(encoding="utf-8", errors="replace")[:200].upper()
        if "GERADO" not in cabeca:
            sem_aviso.append((relativo, ferramenta))
        if relativo in anterior and anterior[relativo] != atual[relativo]:
            alterados.append((relativo, ferramenta))

    if atualizar:
        MANIFESTO.write_text(json.dumps({
            "nota": "Impressao digital dos modulos Lua GERADOS. Rode "
                    "check_generated.py --update depois de regerar de verdade.",
            "arquivos": atual,
        }, ensure_ascii=False, indent=2), encoding="utf-8")
        print("referencia atualizada: %d arquivos" % len(atual))
        return 0

    problemas = 0
    if ausentes:
        problemas += len(ausentes)
        print("AUSENTES:")
        for r in ausentes:
            print("  %s" % r)
    if sem_aviso:
        print("SEM AVISO no cabecalho (quem abrir nao sabe que e gerado):")
        for r, ferramenta in sem_aviso:
            print("  %-44s produzido por %s" % (r, ferramenta))
        problemas += len(sem_aviso)
    if alterados:
        print("MUDARAM desde a ultima referencia:")
        for r, ferramenta in alterados:
            print("  %-44s regere com %s" % (r, ferramenta))
        print("  (se a mudanca veio do proprio gerador, rode --update)")
        problemas += len(alterados)

    if problemas:
        print("\n%d pendencia(s) em arquivos gerados" % problemas)
        return 1
    print("OK: %d arquivos gerados conferem com a referencia" % len(atual))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
