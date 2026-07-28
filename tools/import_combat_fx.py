from __future__ import annotations

import csv
import hashlib
from pathlib import Path
import shutil

import numpy as np
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
DOWNLOADS = Path.home() / "Downloads"
OUTPUT = ROOT / "cliente" / "res" / "hud" / "fx" / "combat"
ARCHIVE = Path(r"A:\Projetos\gacha-materiais\geral\fx\gemini_2026-07-16")

# O Gemini usa nomes aleatorios. Esta tabela registra o conteudo verificado
# visualmente para que uma nova importacao continue deterministica.
SHEETS = {
    "impact_physical": "Gemini_Generated_Image_naxfbenaxfbenaxf.png",
    "sword_diagonal": "Gemini_Generated_Image_gnllz6gnllz6gnll.png",
    "sword_cross": "Gemini_Generated_Image_68k8sv68k8sv68k8.png",
    "speed_trail": "Gemini_Generated_Image_dsnnwudsnnwudsnn.png",
    "shockwave": "Gemini_Generated_Image_enlcehenlcehenlc.png",
    "energy_projectile": "Gemini_Generated_Image_a3mfxla3mfxla3mf.png",
    "fire": "Gemini_Generated_Image_h69t5ph69t5ph69t.png",
    "lightning": "Gemini_Generated_Image_wmjmdfwmjmdfwmjm.png",
    "water": "Gemini_Generated_Image_2ul2hj2ul2hj2ul2.png",
    "ice": "Gemini_Generated_Image_lb1n5wlb1n5wlb1n.png",
    "wind": "Gemini_Generated_Image_xmgr34xmgr34xmgr.png",
    "healing": "Gemini_Generated_Image_p4hgavp4hgavp4hg.png",
    "shield_form": "Gemini_Generated_Image_k19h59k19h59k19h.png",
    "shield_break": "Gemini_Generated_Image_ujubs4ujubs4ujub.png",
    "debuff": "Gemini_Generated_Image_gkocdxgkocdxgkoc.png",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def remove_green(image: Image.Image) -> Image.Image:
    """Remove o chroma mesmo quando o Gemini aplica vinheta no verde."""
    rgba = np.asarray(image.convert("RGBA"), dtype=np.float32).copy()
    red, green, blue = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    strongest_other = np.maximum(red, blue)
    dominance = green - strongest_other

    alpha = rgba[..., 3]
    green_candidate = (green >= 72) & (dominance > 8)
    strong_green = green_candidate & (dominance >= 34)
    soft_green = green_candidate & ~strong_green

    alpha[strong_green] = 0
    alpha[soft_green] *= np.clip((34 - dominance[soft_green]) / 26, 0, 1)

    # Remove o spill verde das bordas sem alterar amarelo, azul ou branco.
    surviving_spill = (alpha > 0) & (dominance > 0)
    green[surviving_spill] = np.minimum(green[surviving_spill], strongest_other[surviving_spill])
    rgba[..., 3] = alpha
    rgba[alpha <= 1, :3] = 0
    return Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")


def split_sheet(source: Path, target: Path) -> list[Path]:
    with Image.open(source) as opened:
        sheet = opened.convert("RGBA")
    width, height = sheet.size
    if width < 800 or height < 400:
        raise ValueError(f"Spritesheet pequeno demais: {source} ({width}x{height})")

    target.mkdir(parents=True, exist_ok=True)
    outputs: list[Path] = []
    for index in range(8):
        column, row = index % 4, index // 4
        left = round(column * width / 4)
        right = round((column + 1) * width / 4)
        top = round(row * height / 2)
        bottom = round((row + 1) * height / 2)

        # Alguns resultados desenharam linhas exatamente na divisao da grade.
        trim = max(3, round(min(right - left, bottom - top) * 0.008))
        cell = sheet.crop((left + trim, top + trim, right - trim, bottom - trim))
        cell = cell.resize((512, 512), Image.Resampling.LANCZOS)
        cell = remove_green(cell)

        output = target / f"frame_{index + 1:02d}.png"
        cell.save(output, optimize=True)
        outputs.append(output)
    return outputs


def main() -> None:
    missing = [name for name in SHEETS.values() if not (DOWNLOADS / name).is_file()]
    if missing:
        raise FileNotFoundError("Arquivos ausentes em Downloads: " + ", ".join(missing))

    sheets_archive = ARCHIVE / "sheets"
    sheets_archive.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(parents=True, exist_ok=True)

    rows: list[dict[str, str | int]] = []
    for effect, filename in SHEETS.items():
        source = DOWNLOADS / filename
        archived = sheets_archive / f"{effect}.png"
        shutil.copy2(source, archived)
        frames = split_sheet(source, OUTPUT / effect)
        for frame_index, frame in enumerate(frames, 1):
            rows.append({
                "effect": effect,
                "source_file": filename,
                "source_sha256": sha256(source),
                "frame": frame_index,
                "runtime_file": frame.relative_to(ROOT).as_posix(),
                "runtime_sha256": sha256(frame),
            })
        print(f"{effect}: {len(frames)} quadros")

    manifest = ARCHIVE / "manifest.csv"
    with manifest.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    print(f"Importacao concluida: {len(SHEETS)} efeitos, {len(rows)} quadros")
    print(f"Runtime: {OUTPUT}")
    print(f"Originais: {sheets_archive}")


if __name__ == "__main__":
    main()
