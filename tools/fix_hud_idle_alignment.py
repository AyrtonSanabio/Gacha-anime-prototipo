"""Alinha os quadros da idle de HUD principal e separa pose calma de pose dramatica.

PROBLEMA QUE ESTE TOOL RESOLVE
As folhas 03_HUD_MAIN foram geradas quadro a quadro pela IA, entao cada quadro
desenha o personagem num ponto/escala um pouco diferente do canvas. O
hud_idle_data.lua guarda so o bbox da UNIAO dos quadros, que ancora o CONJUNTO
mas nao corrige quadro a quadro -- na pratica a figura anda ate ~220 px de lado
durante o loop (medido em 20002_portgas_d_ace_verao). Nenhum ajuste de
frameDelay conserta um salto de posicao.

Alem disso varios quadros nao sao "idle": sao poses dramaticas com VFX (o quadro
4 do Ace e ele dentro de um tornado de fogo). Corte seco entre pose parada e
tornado nunca fica fluido, entao esses quadros saem do loop ocioso e viram
reacao disparada por toque.

COMO FUNCIONA
1. Alinhamento: correlacao de fase (FFT) do canal alpha de cada quadro contra o
   quadro 1. Devolve o deslocamento (dx, dy) que replanta a silhueta no lugar.
2. Classificacao: com os quadros ja alinhados, mede a diferenca de cada um
   contra o quadro 1 num downscale (remove ruido de textura). Abaixo do limiar
   = pose calma (entra no loop de idle); acima = pose dramatica (vira reacao).

Uso:
    python fix_hud_idle_alignment.py            # so analisa e imprime
    python fix_hud_idle_alignment.py --write    # regrava hud_idle_data.lua
"""

import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANIM_DIR = os.path.join(ROOT, "cliente", "res", "hud", "animations")
DATA_LUA = os.path.join(ROOT, "cliente", "src", "app", "hud_idle_data.lua")

# Acima desta diferenca (%) contra o quadro 1 ja alinhado, o quadro deixa de ser
# considerado pose calma. Calibrado olhando a distribuicao real -- ver --report.
DRAMATIC_THRESHOLD = 6.0


def load_frames(slug, count=6):
    frames = []
    for i in range(1, count + 1):
        path = os.path.join(ANIM_DIR, slug, "hud_main", "frame_%02d.png" % i)
        if not os.path.exists(path):
            return None
        frames.append(np.asarray(Image.open(path).convert("RGBA"), dtype=np.float32))
    return frames


def phase_align(ref_alpha, alpha):
    """Deslocamento (dx, dy) que leva `alpha` a coincidir com `ref_alpha`."""
    fa = np.fft.fft2(ref_alpha)
    fb = np.fft.fft2(alpha)
    cross = fa * np.conj(fb)
    mag = np.abs(cross)
    mag[mag == 0] = 1e-9
    corr = np.fft.ifft2(cross / mag).real
    peak = np.unravel_index(np.argmax(corr), corr.shape)
    dy, dx = peak
    h, w = ref_alpha.shape
    if dy > h // 2:
        dy -= h
    if dx > w // 2:
        dx -= w
    return int(dx), int(dy)


def shifted(arr, dx, dy):
    out = np.zeros_like(arr)
    h, w = arr.shape[:2]
    xs0, xs1 = max(0, dx), min(w, w + dx)
    ys0, ys1 = max(0, dy), min(h, h + dy)
    out[ys0:ys1, xs0:xs1] = arr[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
    return out


def pose_diff(a, b, size=48):
    """Diferenca de pose (%) entre dois quadros RGBA, ignorando ruido de textura."""
    def small(x):
        im = Image.fromarray(x.astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)
        v = np.asarray(im, dtype=np.float32)
        return v[:, :, :3] * (v[:, :, 3:4] / 255.0)  # premultiplica: alpha entra na silhueta
    return float(np.abs(small(a) - small(b)).mean() / 255 * 100)


def alpha_bbox(rgba):
    """Limites do corpo por CONTAGEM de pixels solidos por coluna/linha.

    O limiar simples (alpha > n) pega pixel perdido: a 20088_nami_praia tem uma
    linha de 1 px na borda de baixo que esticava o bbox de 353 para 557 px de
    largura. Como plantHudIdle/plantHudRig dividem maxWidth por essa largura, a
    personagem renderizava a ~63% do tamanho devido. Contando por eixo, pixel
    isolado nao conta, mas detalhe fino real (uma lamina vertical) continua
    contando porque soma muitos pixels na propria coluna.
    """
    solid = rgba[:, :, 3] > 128
    h, w = solid.shape
    cols = np.where(solid.sum(axis=0) >= max(3, int(0.01 * h)))[0]
    rows = np.where(solid.sum(axis=1) >= max(3, int(0.01 * w)))[0]
    if len(cols) == 0 or len(rows) == 0:
        return None
    return int(cols.min()), int(rows.min()), int(cols.max()), int(rows.max())


def analyze(slug):
    frames = load_frames(slug)
    if frames is None:
        return None
    ref = frames[0][:, :, 3]
    offsets, diffs = [(0, 0)], [0.0]
    aligned = [frames[0]]
    for f in frames[1:]:
        dx, dy = phase_align(ref, f[:, :, 3])
        a = shifted(f, dx, dy)
        offsets.append((dx, dy))
        aligned.append(a)
        diffs.append(pose_diff(frames[0], a))
    idle = [i + 1 for i, d in enumerate(diffs) if d <= DRAMATIC_THRESHOLD]
    react = [i + 1 for i, d in enumerate(diffs) if d > DRAMATIC_THRESHOLD]
    if not idle:
        idle = [1]

    # bbox da UNIAO dos quadros JA ALINHADOS e so dos quadros de idle. O bbox
    # antigo unia quadros desalinhados, entao carregava a deriva inteira (no Ace
    # dava 520 px de largura para um personagem de ~300) e o maxWidth encolhia a
    # figura sem motivo. Quadros de reacao ficam de fora porque o VFX (tornado de
    # fogo) inflaria o bbox e miniaturizaria o personagem no loop ocioso.
    boxes = [b for b in (alpha_bbox(aligned[i - 1]) for i in idle) if b]
    if boxes:
        bbox = [min(b[0] for b in boxes), min(b[1] for b in boxes),
                max(b[2] for b in boxes), max(b[3] for b in boxes)]
    else:
        bbox = None
    return {"offsets": offsets, "diffs": diffs, "idle": idle,
            "react": react, "bbox": bbox}


def parse_entries():
    """Le hud_idle_data.lua preservando id/slug/bbox (o bbox da uniao continua valendo)."""
    text = open(DATA_LUA, encoding="utf-8").read()
    out = []
    for m in re.finditer(
        r'\[(\d+)\]\s*=\s*\{\s*slug="([^"]+)",\s*frames=(\d+),\s*frameDelay=([\d.]+),\s*bbox=\{([^}]+)\}',
        text,
    ):
        out.append({
            "id": int(m.group(1)),
            "slug": m.group(2),
            "frames": int(m.group(3)),
            "frameDelay": float(m.group(4)),
            "bbox": [int(v) for v in m.group(5).split(",")],
        })
    return out


def main():
    write = "--write" in sys.argv
    entries = parse_entries()
    print("entradas em hud_idle_data.lua: %d\n" % len(entries))

    results, drift_stats, missing = {}, [], []
    for e in entries:
        r = analyze(e["slug"])
        if r is None:
            missing.append(e["slug"])
            continue
        results[e["id"]] = r
        drift = max(abs(dx) for dx, _ in r["offsets"]), max(abs(dy) for _, dy in r["offsets"])
        drift_stats.append((e["slug"], drift[0], drift[1], len(r["idle"]), r["diffs"]))

    drift_stats.sort(key=lambda t: -t[1])
    print("%-40s %7s %7s %6s   diferenca por quadro (apos alinhar)" %
          ("personagem", "driftX", "driftY", "idle"))
    print("-" * 108)
    for slug, dx, dy, nidle, diffs in drift_stats[:14]:
        print("%-40s %6dpx %6dpx %5d   %s" %
              (slug, dx, dy, nidle, " ".join("%4.1f" % d for d in diffs)))

    dx_all = [d[1] for d in drift_stats]
    n_idle = [d[3] for d in drift_stats]
    print("\nresumo: %d personagens | driftX medio %.0fpx, maximo %dpx" %
          (len(drift_stats), sum(dx_all) / max(1, len(dx_all)), max(dx_all) if dx_all else 0))
    print("quadros calmos por personagem: min %d, media %.1f, max %d" %
          (min(n_idle), sum(n_idle) / len(n_idle), max(n_idle)))
    only_one = [s for s, _, _, n, _ in drift_stats if n <= 1]
    print("personagens que sobram com <=1 quadro calmo: %d %s" %
          (len(only_one), only_one[:6]))
    if missing:
        print("sem quadros no disco: %d %s" % (len(missing), missing[:5]))

    if not write:
        print("\n(modo analise -- rode com --write para regravar hud_idle_data.lua)")
        return

    lines = [
        "-- GERADO por tools/fix_hud_idle_alignment.py. Nao editar manualmente.",
        "-- id -> { slug, bbox={x0,y0,x1,y1} da UNIAO dos quadros, frames, frameDelay,",
        "--         off={{dx,dy},...} deslocamento por quadro que replanta a figura no",
        "--         mesmo lugar (a IA desenhou cada quadro num ponto diferente do canvas),",
        "--         idle={...} quadros da pose calma (loop ocioso),",
        "--         react={...} quadros dramaticos/VFX (reacao ao toque, fora do loop) }.",
        "-- Consumido por MainScene.lua via ui.plantHudIdle.",
        "return {",
    ]
    for e in entries:
        r = results.get(e["id"])
        if r is None:
            continue
        off = ",".join("{%d,%d}" % (dx, dy) for dx, dy in r["offsets"])
        idle = ",".join(str(i) for i in r["idle"]) or "1"
        react = ",".join(str(i) for i in r["react"])
        bbox = r["bbox"] or e["bbox"]
        lines.append(
            '  [%d] = { slug="%s", frames=%d, frameDelay=%s, bbox={%s}, off={%s}, idle={%s}, react={%s} },'
            % (e["id"], e["slug"], e["frames"], e["frameDelay"],
               ",".join(str(v) for v in bbox), off, idle, react)
        )
    lines.append("}")
    open(DATA_LUA, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("\nhud_idle_data.lua regravado com %d entradas." % len(results))


if __name__ == "__main__":
    main()
