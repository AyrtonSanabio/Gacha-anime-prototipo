from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "Downloads" / "Gemini_Generated_Image_onkrj0onkrj0onkr.png"
OUTPUT = ROOT / "cliente" / "res" / "hud" / "animations" / "luffy_box" / "punch"
ARCHIVE = Path(
    r"A:\Projetos\gacha-materiais\one_piece\personagens\animacoes"
) / "luffy_box_punch_2026-07-16"

CANVAS_SIZE = (768, 640)
VISIBLE_HEIGHT = 550
BODY_ANCHOR_X = 270
FEET_BASELINE_Y = 610


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def remove_green(image: Image.Image) -> Image.Image:
    rgba = np.asarray(image.convert("RGBA"), dtype=np.float32).copy()
    red, green, blue = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    strongest_other = np.maximum(red, blue)
    dominance = green - strongest_other
    alpha = rgba[..., 3]

    green_candidate = (green >= 70) & (dominance > 7)
    strong_green = green_candidate & (dominance >= 32)
    soft_green = green_candidate & ~strong_green
    alpha[strong_green] = 0
    alpha[soft_green] *= np.clip((32 - dominance[soft_green]) / 25, 0, 1)

    spill = (alpha > 0) & (dominance > 0)
    green[spill] = np.minimum(green[spill], strongest_other[spill])
    rgba[..., 3] = alpha
    rgba[alpha <= 1, :3] = 0
    return Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")


def keep_character_component(image: Image.Image) -> Image.Image:
    """Remove logos and isolated debris while preserving antialiased edges."""
    rgba = np.asarray(image, dtype=np.uint8).copy()
    mask = rgba[..., 3] > 8
    ys, xs = np.where(mask)
    if len(xs) == 0:
        raise ValueError("Quadro vazio depois da remocao do chroma")

    center_x, center_y = image.width / 2, image.height / 2
    nearest = np.argmin((xs - center_x) ** 2 + (ys - center_y) ** 2)
    seed = (int(xs[nearest]), int(ys[nearest]))

    # fromarray pode compartilhar um buffer somente-leitura; copy e necessario
    # porque ImageDraw.floodfill falha silenciosamente nesse caso.
    connected = Image.fromarray(mask.astype(np.uint8), "L").copy()
    ImageDraw.floodfill(connected, seed, 255, thresh=0)
    core = np.asarray(connected) == 255
    expanded = Image.fromarray((core.astype(np.uint8) * 255), "L").filter(
        ImageFilter.MaxFilter(7)
    )
    keep = np.asarray(expanded) > 0
    rgba[~keep] = 0
    return Image.fromarray(rgba, "RGBA")


def body_anchor(image: Image.Image) -> tuple[float, int, tuple[int, int, int, int]]:
    rgba = np.asarray(image)
    alpha = rgba[..., 3] > 8
    ys, xs = np.where(alpha)
    left, top, right, bottom = int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())
    height = bottom - top + 1

    red, green, blue = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    shorts_band = (np.indices(alpha.shape)[0] > top + height * 0.47) & (
        np.indices(alpha.shape)[0] < top + height * 0.76
    )
    red_cloth = (
        alpha
        & shorts_band
        & (red > 105)
        & (red.astype(np.int16) > green.astype(np.int16) + 24)
        & (red.astype(np.int16) > blue.astype(np.int16) + 16)
    )
    _, anchor_pixels = np.where(red_cloth)
    if len(anchor_pixels) < 30:
        lower = alpha & shorts_band
        _, anchor_pixels = np.where(lower)
    return float(np.median(anchor_pixels)), bottom, (left, top, right, bottom)


def normalize_frame(image: Image.Image) -> tuple[Image.Image, dict[str, float | int]]:
    image = keep_character_component(remove_green(image))
    anchor_x, baseline, bbox = body_anchor(image)
    visible_height = bbox[3] - bbox[1] + 1
    scale = VISIBLE_HEIGHT / visible_height
    resized = image.resize(
        (round(image.width * scale), round(image.height * scale)),
        Image.Resampling.LANCZOS,
    )

    canvas = Image.new("RGBA", CANVAS_SIZE, (0, 0, 0, 0))
    offset_x = round(BODY_ANCHOR_X - anchor_x * scale)
    offset_y = round(FEET_BASELINE_Y - baseline * scale)
    canvas.alpha_composite(resized, (offset_x, offset_y))
    return canvas, {
        "source_anchor_x": round(anchor_x, 2),
        "source_baseline": baseline,
        "source_bbox_left": bbox[0],
        "source_bbox_top": bbox[1],
        "source_bbox_right": bbox[2],
        "source_bbox_bottom": bbox[3],
        "scale": round(scale, 6),
        "offset_x": offset_x,
        "offset_y": offset_y,
    }


def main() -> None:
    if not SOURCE.is_file():
        raise FileNotFoundError(SOURCE)
    with Image.open(SOURCE) as opened:
        sheet = opened.convert("RGBA")
    if sheet.width < 1200 or sheet.height < 800:
        raise ValueError(f"Folha pequena demais: {sheet.size}")

    OUTPUT.mkdir(parents=True, exist_ok=True)
    ARCHIVE.mkdir(parents=True, exist_ok=True)
    archived_sheet = ARCHIVE / "luffy_box_punch_sheet.png"
    shutil.copy2(SOURCE, archived_sheet)

    rows: list[dict[str, str | int | float]] = []
    frames: list[Image.Image] = []
    for index in range(6):
        column, row = index % 3, index // 3
        left = round(column * sheet.width / 3)
        right = round((column + 1) * sheet.width / 3)
        top = round(row * sheet.height / 2)
        bottom = round((row + 1) * sheet.height / 2)
        normalized, metadata = normalize_frame(sheet.crop((left, top, right, bottom)))
        destination = OUTPUT / f"frame_{index + 1:02d}.png"
        normalized.save(destination, optimize=True)
        frames.append(normalized)
        rows.append({
            "frame": index + 1,
            "runtime_file": destination.relative_to(ROOT).as_posix(),
            "runtime_sha256": sha256(destination),
            **metadata,
        })

    contact = Image.new("RGBA", (CANVAS_SIZE[0] * 3, CANVAS_SIZE[1] * 2), (32, 32, 32, 255))
    for index, frame in enumerate(frames):
        contact.alpha_composite(frame, ((index % 3) * CANVAS_SIZE[0], (index // 3) * CANVAS_SIZE[1]))
    contact.save(ARCHIVE / "luffy_box_punch_contact.png", optimize=True)

    manifest = {
        "source_file": SOURCE.name,
        "source_sha256": sha256(SOURCE),
        "sheet_size": list(sheet.size),
        "runtime_canvas": list(CANVAS_SIZE),
        "visible_height": VISIBLE_HEIGHT,
        "body_anchor_x": BODY_ANCHOR_X,
        "feet_baseline_y": FEET_BASELINE_Y,
        "frames": rows,
    }
    (ARCHIVE / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(f"Importados {len(frames)} quadros em {OUTPUT}")
    print(f"Originais e manifesto em {ARCHIVE}")


if __name__ == "__main__":
    main()
