"""Grava um ensaio real de basic/charged/ultimate no BattleScene.

O processo usa uma copia do save, ativa o modo de ensaio por variaveis de
ambiente e captura a janela OpenGL pela tela. PrintWindow nao captura de forma
confiavel o backbuffer do Cocos neste runtime.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import time
import ctypes
import re
from pathlib import Path

import win32con
import win32gui
from PIL import Image, ImageGrab

from capture_scenes import find_game_window


ROOT = Path(__file__).resolve().parents[1]
EXE = ROOT / "cliente" / "runtime" / "win32" / "HelloLua.exe"
OUTPUT = ROOT / "_test_output" / "combat_impact_sabo"
CHARACTER_ID = 20105
SEQUENCE = "basic,charged,ultimate"
FPS = 12
STARTUP_TIMEOUT_SECONDS = 35.0
SEQUENCE_TIMEOUT_SECONDS = 35.0


def real_save() -> Path:
    local = Path(os.environ.get("LOCALAPPDATA", Path.home() / "AppData" / "Local"))
    path = local / "HelloLua" / "gacha_save.lua"
    if not path.is_file():
        raise FileNotFoundError(f"save real nao encontrado: {path}")
    return path


def client_box(hwnd: int) -> tuple[int, int, int, int]:
    left, top = win32gui.ClientToScreen(hwnd, (0, 0))
    client = win32gui.GetClientRect(hwnd)
    return left, top, left + client[2], top + client[3]


def trace_lines(log: Path) -> list[str]:
    if not log.is_file():
        return []
    return [line for line in log.read_text(encoding="utf-8", errors="replace").splitlines()
            if "COMBAT_TEST" in line]


def relative_time(line: str) -> float | None:
    match = re.search(r"COMBAT_TEST\s+([0-9.]+)", line)
    return float(match.group(1)) if match else None


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Ensaio visual invasivo do combate no simulador Cocos.",
    )
    parser.add_argument(
        "--allow-visible-window",
        action="store_true",
        help="confirma que o simulador pode abrir e assumir o foco da tela",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if not args.allow_visible_window:
        print(
            "ABORTADO: este ensaio abre uma janela visivel e assume o foco. "
            "Execute somente com autorizacao usando --allow-visible-window."
        )
        return 2

    # ClientToScreen retorna coordenadas fisicas somente quando o processo e
    # DPI-aware. Sem isto a captura desloca para o papel de parede ao lado.
    ctypes.windll.user32.SetProcessDPIAware()
    if OUTPUT.exists():
        shutil.rmtree(OUTPUT)
    save_dir = OUTPUT / "save"
    frames_dir = OUTPUT / "frames"
    contacts_dir = OUTPUT / "contatos"
    save_dir.mkdir(parents=True)
    frames_dir.mkdir()
    contacts_dir.mkdir()
    shutil.copy2(real_save(), save_dir / "gacha_save.lua")

    log = save_dir / "gacha_log.txt"
    env = os.environ.copy()
    env.update({
        "GACHA_TEST_SCENE": "BattleScene",
        "GACHA_TEST_SAVE_DIR": str(save_dir) + os.sep,
        "GACHA_TEST_COMBAT_CHARACTER": str(CHARACTER_ID),
        "GACHA_TEST_COMBAT_SEQUENCE": SEQUENCE,
    })
    process = subprocess.Popen([str(EXE)], cwd=str(EXE.parent), env=env)
    captured: list[Image.Image] = []
    seen_trace = 0
    primary_count = 0
    completed_at: float | None = None
    launched_at = time.perf_counter()
    sequence_started_at: float | None = None
    try:
        hwnd = find_game_window(process.pid)
        win32gui.ShowWindow(hwnd, win32con.SW_RESTORE)
        win32gui.SetWindowPos(
            hwnd, win32con.HWND_TOPMOST, 20, 20, 0, 0,
            win32con.SWP_NOSIZE | win32con.SWP_SHOWWINDOW,
        )
        try:
            win32gui.BringWindowToTop(hwnd)
            win32gui.SetForegroundWindow(hwnd)
        except Exception:
            pass
        while time.perf_counter() - launched_at <= STARTUP_TIMEOUT_SECONDS:
            if any("SEQUENCE_START" in line for line in trace_lines(log)):
                sequence_started_at = time.perf_counter()
                break
            time.sleep(0.05)
        next_frame = time.perf_counter()
        while True:
            now = time.perf_counter()
            if sequence_started_at is None and now - launched_at > STARTUP_TIMEOUT_SECONDS:
                break
            if sequence_started_at is not None and now - sequence_started_at > SEQUENCE_TIMEOUT_SECONDS:
                break
            if now < next_frame:
                time.sleep(min(0.01, next_frame - now))
                continue
            next_frame += 1.0 / FPS

            image = ImageGrab.grab(window=hwnd, include_layered_windows=True).convert("RGB")
            captured.append(image.resize((710, 400), Image.Resampling.LANCZOS))

            lines = trace_lines(log)
            for line in lines[seen_trace:]:
                if "SEQUENCE_START" in line:
                    sequence_started_at = sequence_started_at or time.perf_counter()
                if " PRIMARY " in line:
                    primary_count += 1
                    action = next((name for name in ("basic", "charged", "ultimate")
                                   if f" {name} PRIMARY " in line), "unknown")
                    image.save(contacts_dir / f"{primary_count:02d}_{action}_contato.png")
                if "SEQUENCE_COMPLETE" in line:
                    completed_at = completed_at or time.perf_counter()
            seen_trace = len(lines)
            if completed_at and time.perf_counter() - completed_at >= 0.8:
                break
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait(timeout=5)

    lines = trace_lines(log)
    (OUTPUT / "trace_combate.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    if captured:
        captured[0].save(
            OUTPUT / "ensaio_sabo.gif",
            save_all=True,
            append_images=captured[1:],
            duration=round(1000 / FPS),
            loop=0,
            optimize=False,
        )

    starts = {name: any(f" {name} ACTION_START " in line for line in lines)
              for name in ("basic", "charged", "ultimate")}
    primaries = {name: any(f" {name} PRIMARY " in line for line in lines)
                 for name in ("basic", "charged", "ultimate")}
    complete = any("SEQUENCE_COMPLETE" in line for line in lines)
    preparation_ms: dict[str, int] = {}
    for action in ("basic", "charged", "ultimate"):
        begin = next((relative_time(line) for line in lines
                      if f" {action} PRESENTATION_BEGIN" in line), None)
        ready = next((relative_time(line) for line in lines
                      if f" {action} PRESENTATION_READY" in line), None)
        if begin is not None and ready is not None:
            preparation_ms[action] = round((ready - begin) * 1000)
    preparation_ok = len(preparation_ms) == 3 and max(preparation_ms.values()) <= 250
    report = [
        f"personagem={CHARACTER_ID}",
        f"sequencia={SEQUENCE}",
        f"frames_capturados={len(captured)}",
        f"contatos_capturados={primary_count}",
        f"acoes_iniciadas={starts}",
        f"contatos_primarios={primaries}",
        f"preparacao_ms={preparation_ms}",
        f"preparacao_abaixo_250ms={preparation_ok}",
        f"sequencia_completa={complete}",
    ]
    (OUTPUT / "resultado.txt").write_text("\n".join(report) + "\n", encoding="utf-8")
    print("\n".join(report))
    print(f"saida={OUTPUT}")
    return 0 if (complete and all(starts.values()) and all(primaries.values())
                 and preparation_ok) else 1


if __name__ == "__main__":
    raise SystemExit(main())
