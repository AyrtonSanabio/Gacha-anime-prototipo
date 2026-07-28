"""Remove fundo verde conectado as bordas sem apagar verdes internos do personagem."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


MARKER = (255, 0, 255)


def remove_background(source: Path, destination: Path, threshold: int = 78) -> None:
    original = Image.open(source).convert("RGBA")
    keyed = original.convert("RGB")
    draw = ImageDraw.Draw(keyed)
    width, height = keyed.size
    seeds = (
        (0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1),
        (width // 2, 0), (width // 2, height - 1),
        (0, height // 2), (width - 1, height // 2),
    )
    for seed in seeds:
        if keyed.getpixel(seed) != MARKER:
            ImageDraw.floodfill(keyed, seed, MARKER, thresh=threshold)

    marker_mask = Image.new("L", keyed.size, 0)
    marker_pixels = marker_mask.load()
    keyed_pixels = keyed.load()
    original_pixels = original.load()
    for y in range(height):
        for x in range(width):
            red, green, blue, _ = original_pixels[x, y]
            bright_chroma = green >= 140 and green - max(red, blue) >= 42
            if keyed_pixels[x, y] == MARKER or bright_chroma:
                marker_pixels[x, y] = 255

    edge_band = marker_mask.filter(ImageFilter.MaxFilter(5))
    edge_pixels = edge_band.load()
    for y in range(height):
        for x in range(width):
            if marker_pixels[x, y] == 0 and edge_pixels[x, y] > 0:
                red, green, blue, _ = original_pixels[x, y]
                if green - max(red, blue) >= 15:
                    marker_pixels[x, y] = 255

    # Um leve desfoque somente no limite evita serrilhado sem apagar o contorno.
    background = marker_mask.filter(ImageFilter.GaussianBlur(0.8))
    alpha = background.point(lambda value: 255 - value)
    original.putalpha(alpha)
    destination.parent.mkdir(parents=True, exist_ok=True)
    original.save(destination, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--threshold", type=int, default=78)
    args = parser.parse_args()
    remove_background(args.source, args.destination, args.threshold)
    print(args.destination)


if __name__ == "__main__":
    main()
