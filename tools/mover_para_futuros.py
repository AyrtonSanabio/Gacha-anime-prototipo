"""Move personagens do elenco ativo para `cliente/_personagens_futuros/`.

Diferente de `_arquivo_elenco`, que guarda o que foi descartado, esta pasta é
para quem **vai voltar**: a arte e o kit continuam prontos, só não estão no jogo
agora. As duas ficam fora de `cliente/res`, então nada é carregado nem empacotado.

Uso:  python tools/mover_para_futuros.py 20033 20007 20009 ...
"""

from __future__ import annotations

import re
import shutil
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "cliente" / "src" / "app"
RES = ROOT / "cliente" / "res" / "hud"
DEST = ROOT / "cliente" / "_personagens_futuros"

ROSTERS = [
    SRC / "logic" / "roster_curated_skins.lua",
    SRC / "logic" / "roster_one_piece_extracted.lua",
    SRC / "logic" / "roster_naruto_artfb.lua",
]
# tabelas indexadas por id, uma linha cada
LINHAS = [
    (SRC / "hud_idle_data.lua", r"^\s*\[{id}\]\s*=.*\n"),
    (SRC / "logic" / "CombatFrameAudio.lua", r"^\s*\[{id}\]\s*=.*\n"),
    (SRC / "combat_animation_pack_2026_07_17.lua", r"^\s*\{{ id={id},.*\}},\s*\n"),
]
# blocos multilinha `[id] = { ... }`
BLOCOS = [
    (SRC / "rig_data.lua", "[{id}] = {{"),
    (SRC / "logic" / "CombatAudioProfiles.lua", "[{id}] = {{"),
    (SRC / "logic" / "combat_audio_site.lua", "[{id}] = {{"),
]


def limpar(t: str) -> str:
    for r in '/\\:*?"<>|':
        t = t.replace(r, "-")
    return t.strip() or "sem_nome"


def bloco_balanceado(texto: str, inicio: int) -> int | None:
    nivel, comecou, i = 0, False, inicio
    while i < len(texto):
        if texto[i] == "{":
            nivel += 1
            comecou = True
        elif texto[i] == "}":
            nivel -= 1
            if comecou and nivel == 0:
                fim = i + 1
                while fim < len(texto) and texto[fim] in ", \t":
                    fim += 1
                if fim < len(texto) and texto[fim] == "\n":
                    fim += 1
                return fim
        i += 1
    return None


def main() -> int:
    ids = [a for a in sys.argv[1:] if a.isdigit()]
    if not ids:
        print("uso: python tools/mover_para_futuros.py <id> [<id>...]")
        return 1

    DEST.mkdir(parents=True, exist_ok=True)
    (DEST / "LEIA-ME.txt").write_text(
        "Personagens prontos que estao FORA do elenco ativo por decisao de design.\n\n"
        "Diferente de _arquivo_elenco (descartados), estes devem voltar. Arte, quadros\n"
        "de animacao e kit continuam aqui, completos. A pasta fica fora de cliente/res,\n"
        "entao o jogo nao carrega e nada disso entra no pacote.\n\n"
        "Para reativar: colar de volta a entrada de roster e o kit guardados em\n"
        "trechos_removidos.lua, e devolver as pastas de arte para cliente/res/hud.\n",
        encoding="utf-8")

    for ident in ids:
        nome, linha_roster, arquivo_roster = f"id_{ident}", None, None
        for arquivo in ROSTERS:
            if not arquivo.exists():
                continue
            texto = arquivo.read_text(encoding="utf-8")
            achado = re.search(rf"^\s*\{{ id = {ident},.*\}},\s*\n", texto, re.M)
            if achado:
                linha_roster, arquivo_roster = achado.group(0), arquivo
                m = re.search(r'name = "(.*?)"', linha_roster)
                if m:
                    nome = m.group(1)
                break

        pasta = DEST / f"{ident}__{limpar(nome)}"
        pasta.mkdir(exist_ok=True)
        trechos = []

        # arte estatica
        if linha_roster:
            for campo in ("fullbody", "portrait"):
                m = re.search(rf'{campo} = "(.*?)"', linha_roster)
                if m and (RES / m.group(1)).exists():
                    shutil.copy(RES / m.group(1), pasta / m.group(1))
                    (RES / m.group(1)).unlink()
        # animacao e rig
        for sub in ("animations", "rigs"):
            for origem in (RES / sub).glob(f"{ident}_*"):
                if origem.is_dir():
                    destino = pasta / sub
                    if destino.exists():
                        shutil.rmtree(destino)
                    shutil.copytree(origem, destino)
                    shutil.rmtree(origem)

        # roster
        if linha_roster and arquivo_roster:
            trechos.append(f"-- {arquivo_roster.name}\n{linha_roster}")
            arquivo_roster.write_text(
                arquivo_roster.read_text(encoding="utf-8").replace(linha_roster, "", 1),
                encoding="utf-8")

        # kit
        catalogo = SRC / "characters" / "KitCatalog.lua"
        texto = catalogo.read_text(encoding="utf-8")
        i = texto.find(f"K[{ident}] = kit(")
        if i >= 0:
            j = texto.find("\nK[", i + 1)
            bloco = texto[i:j] if j > 0 else texto[i:]
            trechos.append(f"-- KitCatalog.lua\n{bloco}")
            catalogo.write_text(texto[:i] + (texto[j + 1:] if j > 0 else ""), encoding="utf-8")

        # tabelas de linha unica
        for arquivo, padrao in LINHAS:
            if not arquivo.exists():
                continue
            texto = arquivo.read_text(encoding="utf-8")
            achado = re.search(padrao.format(id=ident), texto, re.M)
            if achado:
                trechos.append(f"-- {arquivo.name}\n{achado.group(0)}")
                arquivo.write_text(texto.replace(achado.group(0), "", 1), encoding="utf-8")

        # blocos multilinha
        for arquivo, marca in BLOCOS:
            if not arquivo.exists():
                continue
            texto = arquivo.read_text(encoding="utf-8")
            inicio = texto.find(marca.format(id=ident))
            if inicio >= 0:
                fim = bloco_balanceado(texto, inicio)
                if fim:
                    trechos.append(f"-- {arquivo.name}\n{texto[inicio:fim]}")
                    arquivo.write_text(texto[:inicio] + texto[fim:], encoding="utf-8")

        # lista solta de franquia
        perfis = SRC / "logic" / "CombatAudioProfiles.lua"
        texto = perfis.read_text(encoding="utf-8")
        novo = re.sub(rf"\b{ident},\s*", "", texto, count=1)
        if novo != texto:
            perfis.write_text(novo, encoding="utf-8")

        (pasta / "trechos_removidos.lua").write_text(
            f"-- {nome} ({ident}) -- movido para futuros em {date.today():%Y-%m-%d}\n"
            f"-- Colar de volta para reativar.\n\n" + "\n\n".join(trechos), encoding="utf-8")
        print(f"  {ident:>6}  {nome:<38} {len(trechos)} trechos")

    print(f"\ndestino: {DEST}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
