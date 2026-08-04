"""Reaponta a Oficina de Batalha (07_PREVIEW_ANIMACOES) para os assets do JOGO.

O site lia de `06_FRAMES_PRONTOS_CHATGPT`, o pacote de producao. Isso tem dois
problemas: mostra quadros que podem divergir do que foi importado para o cliente,
e lista 46 personagens que ainda sao so prompt como se fizessem parte do elenco.

Aqui o `anim_data.js` passa a apontar para
`cliente/res/hud/animations`, com a contagem de quadros lida do disco. O schema
e preservado inteiro, entao o index.html continua funcionando sem alteracao.

Os personagens sem quadro processado continuam na lista (o site ja sabe exibi-los
como "ainda nao possui quadros"), mas agora ficam marcados com `semArte`, para
ninguem confundir prompt com arte pronta.

Uso:  python tools/sync_preview_oficina.py
"""

from __future__ import annotations

import json
import re
import shutil
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CLIENTE_ANIM = ROOT / "cliente" / "res" / "hud" / "animations"
SITE = Path("A:/Projetos/gacha-materiais/animacoes_personagens_pacote_2026-07-17/07_PREVIEW_ANIMACOES")
ANIM_JS = SITE / "anim_data.js"

# do site ate o cliente do jogo: 07_PREVIEW -> pacote -> gacha-materiais -> Projetos
BASE_JOGO = "../../../gacha-cliente-prototipo/cliente/res/hud/animations/"
PASTAS = {"basic": "atk_basico", "charged": "atk_carregado", "hud": "hud_main", "ultimate": "ultimate"}


def carregar_atual() -> tuple[str, list[dict]]:
    texto = ANIM_JS.read_text(encoding="utf-8")
    inicio = texto.find("const CHARACTERS")
    fim = texto.find("\n];", inicio)
    dados = json.loads(texto[texto.find("[", inicio): fim + 2])
    return texto, dados


def main() -> int:
    texto, atuais = carregar_atual()
    por_slug = {c["slug"]: c for c in atuais}

    quadros_no_jogo: dict[str, dict[str, int]] = {}
    for pasta in sorted(p for p in CLIENTE_ANIM.iterdir() if p.is_dir()):
        if not pasta.name[0].isdigit():
            continue  # formato antigo, um golpe so
        seqs = {}
        for chave, nome in PASTAS.items():
            arquivos = sorted((pasta / nome).glob("frame_*.png")) if (pasta / nome).is_dir() else []
            if arquivos:
                seqs[chave] = len(arquivos)
        if seqs:
            quadros_no_jogo[pasta.name] = seqs

    saida, no_jogo, sem_arte = [], 0, 0
    for c in atuais:
        novo = dict(c)
        seqs = quadros_no_jogo.get(c["slug"])
        if seqs:
            anims = {}
            for chave, total in seqs.items():
                antigo = (c.get("anims") or {}).get(chave) or {}
                anims[chave] = {
                    "folder": PASTAS[chave],
                    "frames": total,
                    # o nome da tecnica veio da curadoria do pacote; vale manter
                    "skill": antigo.get("skill") or PASTAS[chave],
                }
            novo["anims"] = anims
            novo.pop("base", None)      # passa a usar o FRAMES_BASE do jogo
            novo["noJogo"] = True
            no_jogo += 1
        else:
            novo["semArte"] = True      # so prompt/referencia, nao e arte pronta
            sem_arte += 1
        saida.append(novo)

    # os que estao no jogo mas o site nao conhecia (importados depois)
    conhecidos = {c["slug"] for c in atuais}
    for slug, seqs in quadros_no_jogo.items():
        if slug in conhecidos:
            continue
        partes = slug.split("_", 1)
        saida.append({
            "id": int(partes[0]),
            "slug": slug,
            "franquia": "Importado no cliente",
            "nome": partes[1].replace("_", " ").title() if len(partes) > 1 else slug,
            "skin": "",
            "anims": {k: {"folder": PASTAS[k], "frames": v, "skill": PASTAS[k]} for k, v in seqs.items()},
            "source": {},
            "grupo": "Importado no cliente",
            "noJogo": True,
        })
        no_jogo += 1

    backup = ANIM_JS.with_suffix(f".js.bak-{date.today():%Y%m%d}")
    if not backup.exists():
        shutil.copy(ANIM_JS, backup)

    cabecalho = f"""// GERADO por gacha-cliente-prototipo/tools/sync_preview_oficina.py em {date.today():%Y-%m-%d}.
// Os quadros vem de cliente/res/hud/animations -- os MESMOS arquivos que o jogo
// carrega. `noJogo: true` marca quem esta de fato no cliente; `semArte: true`
// marca quem ainda e so prompt/referencia, sem quadro nenhum.
const FRAMES_BASE = '{BASE_JOGO}';
const NEW_BASE = '../09_NOVOS_PERSONAGENS_MULTIANIME_2026-07-22/';
const ATTACK_SEQUENCE = [1,2,3,4,5,6,5,4,3,2,1];
// PALCO -- basico e carregado, ~79% das acoes do combate real:
// frameDelay 0.035 / STAGE_PLAYBACK_SPEED 0.38 = 0.0921 s por quadro.
// O valor antigo deste arquivo era 0.175, que e o da CINEMATICA; desde a mudanca
// de 2026-07-23 a cinematica ficou reservada a ultimate, entao 0.175 mostrava o
// combate quase duas vezes mais lento do que ele acontece.
const GAME_ATTACK_FRAME_SECONDS = 0.0921;
// CINEMATICA de tela cheia (ultimate): frameDelay 0.035 / PLAYBACK_SPEED 0.20
const GAME_CINEMATIC_FRAME_SECONDS = 0.175;
// idle da HUD: 0.24 s por quadro, em vai-volta para evitar corte seco no loop
const GAME_IDLE_FRAME_SECONDS = 0.24;

"""
    novo_texto = cabecalho + "const CHARACTERS = " + json.dumps(saida, ensure_ascii=False, indent=1) + ";\n"
    # preserva tudo que vinha depois da lista (constantes de tempo, helpers)
    depois = texto[texto.find("\n];", texto.find("const CHARACTERS")) + 3:]
    ANIM_JS.write_text((novo_texto + depois).rstrip() + "\n", encoding="utf-8")

    print(f"no jogo: {no_jogo}  |  so prompt: {sem_arte}  |  total: {len(saida)}")
    print(f"backup: {backup.name}")
    print(f"FRAMES_BASE -> {BASE_JOGO}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
