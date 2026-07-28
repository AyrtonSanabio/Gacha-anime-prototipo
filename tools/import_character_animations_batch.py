from __future__ import annotations

import argparse
from collections import deque
import hashlib
import json
from dataclasses import dataclass
from pathlib import Path
import shutil

import numpy as np
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
DOWNLOADS = Path.home() / "Downloads"
RUNTIME_ROOT = ROOT / "cliente" / "res" / "hud" / "animations"
ARCHIVE_ROOT = Path(
    r"A:\Projetos\gacha-materiais\one_piece\personagens\animacoes"
)

CANVAS_SIZE = (768, 640)
CANONICAL_CELL = (840, 842)
CANVAS_PADDING = 16
VISIBLE_HEIGHT = 560


@dataclass(frozen=True)
class AnimationSource:
    character_id: int
    slug: str
    action: str
    source_file: str
    chroma: str
    edge_clear: int = 12

    @property
    def runtime_folder(self) -> Path:
        return RUNTIME_ROOT / self.slug / self.action

    @property
    def archive_folder(self) -> Path:
        return ARCHIVE_ROOT / f"{self.slug}_{self.action}_2026-07-16"


SOURCES = (
    AnimationSource(20067, "luffy_parkour", "spinning_kick",
                    "Gemini_Generated_Image_fustbefustbefust.png", "green"),
    AnimationSource(20049, "luffy_egghead", "propulsion_punch",
                    "Gemini_Generated_Image_u8o7upu8o7upu8o7.png", "green"),
    AnimationSource(20049, "luffy_egghead", "kizaru_kick",
                    "Gemini_Generated_Image_f7tcovf7tcovf7tc.png", "green"),
    AnimationSource(20050, "luffy_elbaf", "giant_punch",
                    "Gemini_Generated_Image_1kzpyw1kzpyw1kzp.png", "green"),
    AnimationSource(20057, "luffy_monge", "open_palm",
                    "Gemini_Generated_Image_n5png0n5png0n5pn.png", "green", 48),
    AnimationSource(20124, "zoro_ano_novo", "iai_counter",
                    "Gemini_Generated_Image_g11u6fg11u6fg11u.png", "magenta"),
    AnimationSource(20125, "zoro_carnaval", "carnival_slash",
                    "Gemini_Generated_Image_62is7b62is7b62is.png", "magenta"),
    AnimationSource(20126, "zoro_cavaleiro_sombrio", "hunter_execution",
                    "Gemini_Generated_Image_n1aix0n1aix0n1ai.png", "magenta"),
    AnimationSource(20128, "zoro_natal", "triple_slash",
                    "Gemini_Generated_Image_2v5mt72v5mt72v5m.png", "magenta"),
    AnimationSource(20078, "nami_alice", "wonderland_control",
                    "Gemini_Generated_Image_pz4qmfpz4qmfpz4q.png", "green"),
    AnimationSource(20079, "nami_bruxa", "witch_buff",
                    "Gemini_Generated_Image_x6q685x6q685x6q6.png", "green"),
    AnimationSource(20080, "nami_cantora", "echo_song",
                    "Gemini_Generated_Image_6sqi496sqi496sqi.png", "green"),
    AnimationSource(20081, "nami_devil", "demonic_contract",
                    "Gemini_Generated_Image_99cbls99cbls99cb.png", "green"),
    AnimationSource(20083, "nami_halloween", "bat_confusion",
                    "Gemini_Generated_Image_mzx7a6mzx7a6mzx7.png", "magenta"),
    AnimationSource(20085, "nami_hora_do_cha", "tea_support",
                    "Gemini_Generated_Image_ujhzivujhzivujhz.png", "green"),
    AnimationSource(20088, "nami_praia", "volleyball",
                    "Gemini_Generated_Image_8uy9cm8uy9cm8uy9.png", "green"),
    AnimationSource(20089, "nami_professora", "academic_spell",
                    "Gemini_Generated_Image_gxl00ugxl00ugxl0.png", "green"),
    AnimationSource(20090, "nami_verao", "solar_weather",
                    "Gemini_Generated_Image_atk0q8atk0q8atk0.png", "green"),
)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def sample_chroma(sheet: Image.Image, expected: str) -> tuple[int, int, int]:
    rgb = np.asarray(sheet.convert("RGB"), dtype=np.uint8)
    border = 12
    samples = np.concatenate((
        rgb[:border].reshape(-1, 3),
        rgb[-border:].reshape(-1, 3),
        rgb[:, :border].reshape(-1, 3),
        rgb[:, -border:].reshape(-1, 3),
    ))
    if expected == "green":
        candidates = samples[samples[:, 1] > np.maximum(samples[:, 0], samples[:, 2])]
    else:
        candidates = samples[
            (samples[:, 0] > samples[:, 1] + 70)
            & (samples[:, 2] > samples[:, 1] + 70)
        ]
    if len(candidates) < 100:
        raise ValueError(f"Fundo {expected} nao identificado")
    return tuple(int(value) for value in np.median(candidates, axis=0))


def remove_chroma(image: Image.Image, chroma: tuple[int, int, int]) -> Image.Image:
    rgba = np.asarray(image.convert("RGBA"), dtype=np.float32).copy()
    rgb = rgba[..., :3]
    target = np.asarray(chroma, dtype=np.float32)
    distance = np.sqrt(np.sum((rgb - target) ** 2, axis=2))

    alpha_factor = np.clip((distance - 24.0) / 44.0, 0.0, 1.0)
    rgba[..., 3] *= alpha_factor

    edge = (rgba[..., 3] > 0) & (distance < 100)
    if chroma[1] > chroma[0] and chroma[1] > chroma[2]:
        neutral = np.maximum(rgba[..., 0], rgba[..., 2])
        rgba[..., 1][edge] = np.minimum(rgba[..., 1][edge], neutral[edge])
    else:
        neutral = rgba[..., 1]
        rgba[..., 0][edge] = np.minimum(rgba[..., 0][edge], neutral[edge])
        rgba[..., 2][edge] = np.minimum(rgba[..., 2][edge], neutral[edge])

    rgba[rgba[..., 3] <= 1] = 0
    return Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")


def remove_generator_mark(image: Image.Image) -> Image.Image:
    """Remove the small Gemini star placed in the bottom-right of frame six."""
    rgba = np.asarray(image, dtype=np.uint8).copy()
    height, width = rgba.shape[:2]
    mask = rgba[..., 3] > 8
    search = np.zeros_like(mask)
    search[int(height * 0.64):, int(width * 0.72):] = True
    visited = np.zeros_like(mask)
    seeds = np.argwhere(mask & search)
    for seed_y, seed_x in seeds:
        if visited[seed_y, seed_x]:
            continue
        queue = deque([(int(seed_y), int(seed_x))])
        visited[seed_y, seed_x] = True
        component: list[tuple[int, int]] = []
        while queue:
            y, x = queue.popleft()
            component.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if dx == 0 and dy == 0:
                        continue
                    next_y, next_x = y + dy, x + dx
                    if not (0 <= next_y < height and 0 <= next_x < width):
                        continue
                    if visited[next_y, next_x] or not mask[next_y, next_x]:
                        continue
                    visited[next_y, next_x] = True
                    queue.append((next_y, next_x))
        if len(component) < 5000:
            ys, xs = zip(*component)
            rgba[np.asarray(ys), np.asarray(xs)] = 0
    return Image.fromarray(rgba, "RGBA")


def clear_cell_edges(image: Image.Image, border: int) -> Image.Image:
    """Generated sheets sometimes include separators just inside each cell."""
    rgba = np.asarray(image, dtype=np.uint8).copy()
    rgba[:border] = 0
    rgba[-border:] = 0
    rgba[:, :border] = 0
    rgba[:, -border:] = 0
    return Image.fromarray(rgba, "RGBA")


def foreground_bbox(image: Image.Image) -> tuple[int, int, int, int]:
    alpha = np.asarray(image)[..., 3] > 8
    ys, xs = np.where(alpha)
    if len(xs) == 0:
        raise ValueError("Quadro vazio depois da remocao do chroma")
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def split_sheet(
    sheet: Image.Image,
    chroma: tuple[int, int, int],
    edge_clear: int,
) -> list[Image.Image]:
    frames: list[Image.Image] = []
    for index in range(6):
        column, row = index % 3, index // 3
        left = round(column * sheet.width / 3) + 3
        right = round((column + 1) * sheet.width / 3) - 3
        top = round(row * sheet.height / 2) + 3
        bottom = round((row + 1) * sheet.height / 2) - 3
        cell = sheet.crop((left, top, right, bottom)).resize(
            CANONICAL_CELL, Image.Resampling.LANCZOS
        )
        keyed = remove_chroma(cell, chroma)
        if index == 5:
            keyed = remove_generator_mark(keyed)
        keyed = clear_cell_edges(keyed, edge_clear)
        foreground_bbox(keyed)
        frames.append(keyed)
    return frames


def normalize_frames(frames: list[Image.Image]) -> tuple[list[Image.Image], dict[str, object]]:
    boxes = [foreground_bbox(frame) for frame in frames]
    union = (
        min(box[0] for box in boxes),
        min(box[1] for box in boxes),
        max(box[2] for box in boxes),
        max(box[3] for box in boxes),
    )
    union_width = union[2] - union[0]
    union_height = union[3] - union[1]
    scale = min(
        (CANVAS_SIZE[0] - CANVAS_PADDING * 2) / union_width,
        (CANVAS_SIZE[1] - CANVAS_PADDING * 2) / union_height,
    )
    offset_x = round((CANVAS_SIZE[0] - union_width * scale) / 2 - union[0] * scale)
    offset_y = round((CANVAS_SIZE[1] - union_height * scale) / 2 - union[1] * scale)

    normalized: list[Image.Image] = []
    resized_size = (
        round(CANONICAL_CELL[0] * scale),
        round(CANONICAL_CELL[1] * scale),
    )
    for frame in frames:
        resized = frame.resize(resized_size, Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", CANVAS_SIZE, (0, 0, 0, 0))
        canvas.alpha_composite(resized, (offset_x, offset_y))
        normalized.append(canvas)
    return normalized, {
        "source_union_bbox": list(union),
        "common_scale": round(scale, 6),
        "common_offset": [offset_x, offset_y],
        "frame_source_bboxes": [list(box) for box in boxes],
    }


def build_contact(frames: list[Image.Image]) -> Image.Image:
    contact = Image.new(
        "RGBA",
        (CANVAS_SIZE[0] * 3, CANVAS_SIZE[1] * 2),
        (34, 34, 34, 255),
    )
    for index, frame in enumerate(frames):
        contact.alpha_composite(
            frame,
            ((index % 3) * CANVAS_SIZE[0], (index // 3) * CANVAS_SIZE[1]),
        )
    return contact


def import_animation(config: AnimationSource) -> dict[str, object]:
    source = DOWNLOADS / config.source_file
    if not source.is_file():
        raise FileNotFoundError(source)
    with Image.open(source) as opened:
        opened.load()
        sheet = opened.convert("RGBA")
    if sheet.width < 1200 or sheet.height < 800:
        raise ValueError(f"Folha pequena demais: {source} ({sheet.size})")

    chroma = sample_chroma(sheet, config.chroma)
    frames, placement = normalize_frames(
        split_sheet(sheet, chroma, config.edge_clear)
    )
    config.runtime_folder.mkdir(parents=True, exist_ok=True)
    config.archive_folder.mkdir(parents=True, exist_ok=True)

    shutil.copy2(source, config.archive_folder / "source_sheet.png")
    rows: list[dict[str, object]] = []
    for index, frame in enumerate(frames, 1):
        destination = config.runtime_folder / f"frame_{index:02d}.png"
        frame.save(destination, optimize=True)
        rows.append({
            "frame": index,
            "runtime_file": destination.relative_to(ROOT).as_posix(),
            "runtime_sha256": sha256(destination),
            "runtime_bbox": list(foreground_bbox(frame)),
        })
    build_contact(frames).save(config.archive_folder / "contact.png", optimize=True)

    manifest = {
        "character_id": config.character_id,
        "slug": config.slug,
        "action": config.action,
        "source_file": config.source_file,
        "source_sha256": sha256(source),
        "source_size": list(sheet.size),
        "chroma_mode": config.chroma,
        "sampled_chroma": list(chroma),
        "edge_clear": config.edge_clear,
        "runtime_canvas": list(CANVAS_SIZE),
        "visible_height": VISIBLE_HEIGHT,
        **placement,
        "frames": rows,
    }
    (config.archive_folder / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    return manifest


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--only",
        action="append",
        default=[],
        help="Importa somente o slug informado; pode ser repetido.",
    )
    args = parser.parse_args()
    selected = [source for source in SOURCES if not args.only or source.slug in args.only]
    if not selected:
        raise ValueError("Nenhuma animacao corresponde ao filtro --only")

    for config in selected:
        manifest = import_animation(config)
        print(
            f"{config.character_id} {config.slug}/{config.action}: "
            f"{len(manifest['frames'])} quadros, chroma {manifest['sampled_chroma']}"
        )
    print(f"Importadas {len(selected)} animacoes em {RUNTIME_ROOT}")


if __name__ == "__main__":
    main()
