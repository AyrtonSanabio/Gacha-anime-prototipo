# -*- coding: utf-8 -*-
"""Abre as telas principais e falha se alguma quebrar.

Por que existe: o validate_game.py compila o Lua e roda a logica, mas NAO
instancia cena nenhuma. Um popup que nasce por cima da tela e engole o clique,
ou um onCreate que estoura no meio, passavam batidos por ele.

Duas decisoes que fazem a diferenca:

1. Roda sobre uma COPIA DO SAVE REAL. Com save novo varias telas nem chegam a
   montar o caso interessante -- foi assim que o popup de renda offline se
   escondeu: sem tempo acumulado, ele nao aparece.
2. Le o gacha_log.txt depois de cada cena. Como o console do build nativo nao e
   capturavel por pipe, o log em arquivo e o unico jeito de saber que houve erro
   numa tela que "abriu" mesmo assim.

    python smoke_scenes.py                 # todas as cenas padrao
    python smoke_scenes.py MainScene ...   # so as indicadas
    python smoke_scenes.py --save-novo     # ignora o save real
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

from capture_scenes import find_game_window, print_window

ROOT = Path(__file__).resolve().parents[1]
EXE = ROOT / "cliente" / "runtime" / "win32" / "HelloLua.exe"
SAIDA = ROOT / "_test_output" / "smoke"

CENAS = (
    "MainScene", "CharacterDetailScene", "RosterScene", "FormationScene",
    "InventoryScene", "RecruitScene", "RecruitBannerScene", "ShopScene",
    "ProfileScene", "SettingsScene", "ModesScene", "EventsScene",
    "BattleScene",
)

# Sem contraste nenhum = tela preta ou congelada.
DESVIO_MINIMO = 8.0


def save_real() -> Path | None:
    base = os.environ.get("LOCALAPPDATA") or os.environ.get("HOME") or ""
    caminho = Path(base) / "HelloLua" / "gacha_save.lua"
    return caminho if caminho.is_file() else None


def roda(cena: str, pasta_save: Path) -> tuple[bool, str]:
    log = pasta_save / "gacha_log.txt"
    if log.exists():
        log.unlink()

    env = os.environ.copy()
    env["GACHA_TEST_SCENE"] = cena
    env["GACHA_TEST_SAVE_DIR"] = str(pasta_save)
    proc = subprocess.Popen([str(EXE)], cwd=str(EXE.parent), env=env)
    try:
        hwnd = find_game_window(proc.pid)
        time.sleep(4.0)
        try:
            tamanho, desvio = print_window(hwnd, SAIDA / ("%s.png" % cena))
        except RuntimeError as erro:
            return False, "nao rendeu: %s" % erro
    except Exception as erro:  # janela nunca apareceu = travou no boot
        return False, "%s: %s" % (type(erro).__name__, erro)
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait(timeout=5)

    if max(desvio) < DESVIO_MINIMO:
        return False, "tela praticamente vazia (stddev=%s)" % desvio

    if log.exists():
        texto = log.read_text(encoding="utf-8", errors="replace")
        if "ERRO" in texto or "FALHA" in texto:
            primeira = next((l for l in texto.splitlines()
                             if "ERRO" in l or "FALHA" in l), "")
            return False, "erro no log: %s" % primeira.strip()

    return True, "%dx%d stddev=%s" % (tamanho[0], tamanho[1], desvio)


def main() -> int:
    argumentos = [a for a in sys.argv[1:] if not a.startswith("--")]
    usar_novo = "--save-novo" in sys.argv
    cenas = argumentos or list(CENAS)

    pasta = ROOT / "_test_output" / "smoke_save"
    if pasta.exists():
        shutil.rmtree(pasta, ignore_errors=True)
    pasta.mkdir(parents=True, exist_ok=True)

    origem = None if usar_novo else save_real()
    if origem:
        shutil.copy2(origem, pasta / "gacha_save.lua")
        print("save: copia de %s" % origem)
    else:
        print("save: novo (nenhum save real usado)")

    SAIDA.mkdir(parents=True, exist_ok=True)
    falhas = []
    for cena in cenas:
        ok, detalhe = roda(cena, pasta)
        print("%-4s %-24s %s" % ("OK" if ok else "FALHA", cena, detalhe))
        if not ok:
            falhas.append("%s: %s" % (cena, detalhe))

    shutil.rmtree(pasta, ignore_errors=True)
    print()
    if falhas:
        print("SMOKE FALHOU em %d de %d cenas" % (len(falhas), len(cenas)))
        for f in falhas:
            print("  - %s" % f)
        return 1
    print("SMOKE OK: %d cenas abriram" % len(cenas))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
