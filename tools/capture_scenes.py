"""Capture Cocos scenes through their native GLFW window.

The launcher creates both a console and the game window.  Selecting the GLFW
window by PID keeps captures deterministic and avoids touching an already-open
player session.
"""

from __future__ import annotations

import argparse
import ctypes
import os
import subprocess
import time
from pathlib import Path

import win32gui
import win32process
import win32ui
from PIL import Image, ImageStat


DEFAULT_SCENES = (
    "MainScene",
    "RecruitScene",
    "RosterScene",
    "RecruitBannerScene",
    "InventoryScene",
    "ShopScene",
    "EventsScene",
    "ModesScene",
    "ExploreScene",
    "BattleScene",
)


def find_game_window(pid: int, timeout: float = 12.0) -> int:
    deadline = time.time() + timeout
    while time.time() < deadline:
        matches: list[int] = []

        def collect(hwnd: int, _extra: object) -> None:
            if not win32gui.IsWindowVisible(hwnd):
                return
            _thread_id, window_pid = win32process.GetWindowThreadProcessId(hwnd)
            if window_pid != pid:
                return
            class_name = win32gui.GetClassName(hwnd)
            title = win32gui.GetWindowText(hwnd)
            if class_name == "GLFW30" or "Cocos Simulator" in title:
                matches.append(hwnd)

        win32gui.EnumWindows(collect, None)
        if matches:
            return matches[0]
        time.sleep(0.2)
    raise RuntimeError(f"GLFW window for PID {pid} was not found")


def print_window(hwnd: int, output: Path) -> tuple[tuple[int, int], list[float]]:
    left, top, right, bottom = win32gui.GetWindowRect(hwnd)
    width, height = right - left, bottom - top
    window_dc = win32gui.GetWindowDC(hwnd)
    source_dc = win32ui.CreateDCFromHandle(window_dc)
    memory_dc = source_dc.CreateCompatibleDC()
    bitmap = win32ui.CreateBitmap()
    bitmap.CreateCompatibleBitmap(source_dc, width, height)
    memory_dc.SelectObject(bitmap)

    try:
        rendered = ctypes.windll.user32.PrintWindow(
            hwnd, memory_dc.GetSafeHdc(), 2  # PW_RENDERFULLCONTENT
        )
        if not rendered:
            raise RuntimeError("PrintWindow returned false")
        info = bitmap.GetInfo()
        bits = bitmap.GetBitmapBits(True)
        image = Image.frombuffer(
            "RGB",
            (info["bmWidth"], info["bmHeight"]),
            bits,
            "raw",
            "BGRX",
            0,
            1,
        )
        client_x, client_y = win32gui.ClientToScreen(hwnd, (0, 0))
        client = win32gui.GetClientRect(hwnd)
        client_width = client[2] - client[0]
        client_height = client[3] - client[1]
        crop_x = client_x - left
        crop_y = client_y - top
        image = image.crop(
            (crop_x, crop_y, crop_x + client_width, crop_y + client_height)
        )
        output.parent.mkdir(parents=True, exist_ok=True)
        image.save(output)
        deviation = [round(value, 2) for value in ImageStat.Stat(image).stddev]
        if max(deviation) < 2:
            raise RuntimeError(f"capture is effectively blank: stddev={deviation}")
        return image.size, deviation
    finally:
        win32gui.DeleteObject(bitmap.GetHandle())
        memory_dc.DeleteDC()
        source_dc.DeleteDC()
        win32gui.ReleaseDC(hwnd, window_dc)


def capture_scene(
    root: Path,
    scene: str,
    output_dir: Path,
    settle_seconds: float,
) -> None:
    executable = root / "cliente" / "runtime" / "win32" / "HelloLua.exe"
    save_dir = root / "_test_output" / "saves" / f"capture-{scene}"
    save_dir.mkdir(parents=True, exist_ok=True)
    environment = os.environ.copy()
    environment["GACHA_TEST_SCENE"] = scene
    environment["GACHA_TEST_SAVE_DIR"] = str(save_dir)
    process = subprocess.Popen(
        [str(executable)], cwd=str(executable.parent), env=environment
    )
    try:
        hwnd = find_game_window(process.pid)
        time.sleep(settle_seconds)
        try:
            size, deviation = print_window(hwnd, output_dir / f"{scene}.png")
        except RuntimeError as error:
            if "effectively blank" not in str(error):
                raise
            time.sleep(1.5)
            size, deviation = print_window(hwnd, output_dir / f"{scene}.png")
        print(f"OK {scene}: {size[0]}x{size[1]}, stddev={deviation}")
    finally:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=5)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "scenes",
        nargs="*",
        default=DEFAULT_SCENES,
        help="Scene module names to capture",
    )
    parser.add_argument("--settle", type=float, default=2.5)
    parser.add_argument("--root", type=Path, default=Path(__file__).parents[1])
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()

    root = args.root.resolve()
    output = args.output or root / "_test_output" / "screenshots"
    failures: list[str] = []
    for scene in args.scenes:
        try:
            capture_scene(root, scene, output, args.settle)
        except Exception as error:
            failures.append(f"{scene}: {error}")
            print(f"FAIL {scene}: {error}")
    if failures:
        raise SystemExit("\n".join(failures))


if __name__ == "__main__":
    main()
