#!/usr/bin/env python3
"""Decifra imagens JTS no acervo organizado, com troca atomica e manifesto."""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import os
import struct
import zlib
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

from Crypto.Cipher import Blowfish
from PIL import Image


MATERIALS = Path(r"A:\Projetos\gacha-materiais")
ENGINE = Path(r"A:\Projetos\gacha-engenharia-reversa")
SO_PATH = ENGINE / "apk_analysis" / "extracted" / "lib" / "armeabi-v7a" / "libjts.so"
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".tga"}
KEY_OFFSET = 0x8BB46C


def load_key() -> bytes:
    data = SO_PATH.read_bytes()
    end = data.index(b"\x00", KEY_OFFSET)
    key = data[KEY_OFFSET:end]
    if not 4 <= len(key) <= 56:
        raise RuntimeError(f"Chave Blowfish com tamanho invalido: {len(key)}")
    return key


def decrypt_jts(raw: bytes, key: bytes) -> bytes:
    if not raw.startswith(b"jts"):
        raise ValueError("assinatura jts ausente")
    if len(raw) < 11:
        raise ValueError("cabecalho jts incompleto")
    encrypted_size = struct.unpack("<I", raw[3:7])[0]
    payload = raw[11 : 11 + encrypted_size]
    usable = len(payload) // 8 * 8
    if usable == 0:
        raise ValueError("payload cifrado vazio")
    decrypted = Blowfish.new(key, Blowfish.MODE_ECB).decrypt(payload[:usable])
    return zlib.decompress(decrypted)


def image_format(data: bytes) -> str | None:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "PNG"
    if data.startswith(b"\xff\xd8\xff"):
        return "JPEG"
    if data.startswith((b"GIF87a", b"GIF89a")):
        return "GIF"
    if data.startswith(b"BM"):
        return "BMP"
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return "WEBP"
    return None


def validate_image(data: bytes) -> tuple[str, tuple[int, int]]:
    detected = image_format(data)
    if not detected:
        raise ValueError("conteudo decifrado nao possui assinatura de imagem conhecida")
    Image.MAX_IMAGE_PIXELS = None
    with Image.open(io.BytesIO(data)) as image:
        size = image.size
        image.verify()
    return detected, size


def jts_images() -> list[Path]:
    candidates: list[Path] = []
    for current, _, names in os.walk(MATERIALS):
        for name in names:
            path = Path(current) / name
            if path.suffix.lower() in IMAGE_EXTENSIONS:
                candidates.append(path)

    def is_jts(path: Path) -> bool:
        try:
            with path.open("rb") as source:
                return source.read(3) == b"jts"
        except OSError:
            return False

    with ThreadPoolExecutor(max_workers=24) as pool:
        return [path for path, matched in zip(candidates, pool.map(is_jts, candidates, chunksize=256)) if matched]


def atomic_replace(path: Path, data: bytes) -> None:
    temporary = path.with_name(path.name + ".decrypting")
    try:
        with temporary.open("wb") as output:
            output.write(data)
            output.flush()
            os.fsync(output.fileno())
        os.replace(temporary, path)
    finally:
        if temporary.exists():
            temporary.unlink()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--execute", action="store_true")
    args = parser.parse_args()
    if not MATERIALS.is_dir() or not SO_PATH.is_file():
        raise SystemExit("Raiz de materiais ou libjts.so nao encontrada")

    key = load_key()
    paths = jts_images()
    print(f"JTS_ENCONTRADOS={len(paths)}")
    if not args.execute:
        return 0

    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    manifest_dir = MATERIALS / "documentacao" / "manifestos_organizacao"
    manifest_dir.mkdir(parents=True, exist_ok=True)
    manifest = manifest_dir / f"descriptografia_jts_{stamp}.csv"
    counters: Counter[str] = Counter()

    with manifest.open("w", newline="", encoding="utf-8-sig") as output:
        writer = csv.writer(output)
        writer.writerow([
            "arquivo", "status", "formato", "largura", "altura",
            "bytes_cifrados", "bytes_decifrados", "sha256_cifrado", "sha256_decifrado", "erro",
        ])
        for index, path in enumerate(paths, 1):
            raw = b""
            try:
                raw = path.read_bytes()
                decoded = decrypt_jts(raw, key)
                detected, size = validate_image(decoded)
                encrypted_hash = hashlib.sha256(raw).hexdigest()
                decoded_hash = hashlib.sha256(decoded).hexdigest()
                atomic_replace(path, decoded)
                writer.writerow([
                    str(path), "ok", detected, size[0], size[1], len(raw), len(decoded),
                    encrypted_hash, decoded_hash, "",
                ])
                counters["ok"] += 1
                counters[detected] += 1
            except Exception as error:
                writer.writerow([
                    str(path), "falha", "", "", "", len(raw), "", "", "", str(error),
                ])
                counters["falha"] += 1
            if index % 500 == 0:
                output.flush()
                print(f"PROCESSADOS={index} OK={counters['ok']} FALHA={counters['falha']}", flush=True)

    print(f"DECIFRADOS={counters['ok']}")
    print(f"FALHAS={counters['falha']}")
    for fmt in ("PNG", "JPEG", "GIF", "BMP", "WEBP"):
        if counters[fmt]:
            print(f"{fmt}={counters[fmt]}")
    print(f"MANIFESTO={manifest}")
    return 0 if counters["falha"] == 0 else 2


if __name__ == "__main__":
    raise SystemExit(main())
