"""Corta a arte de um personagem em faixas encadeadas (rig de recorte) e gera
as camadas + a entrada de app/rig_data.lua.

POR QUE RIG E NAO TROCA DE QUADRO
Trocar bitmap sempre da corte seco: entre dois desenhos nao existe intermediario.
Girar uma faixa 1 grau por frame de RENDER, nao. Por isso o rig fica fluido com
POUCO movimento, enquanto a folha de 6 quadros nunca ficaria por mais que se
ajustasse o frameDelay.

DOIS CUIDADOS QUE O TOOL RESOLVE

1. Recorte ROBUSTO. O bbox ingenuo (alpha > limiar) pega pixel perdido: na
   20088_nami_praia havia uma linha de 1 px na borda de baixo que esticava o
   bbox de 353 para 557 px de largura. Como plantHudRig divide maxWidth por essa
   largura, a personagem renderizava a ~63% do tamanho devido. Aqui as bordas
   saem por contagem de pixels solidos por coluna/linha, entao pixel isolado nao
   conta mas detalhe fino de verdade (uma lamina vertical) continua contando.

2. Sobreposicao. Cada faixa tem a borda de CIMA suavizada e a de BAIXO solida,
   estendida OVERLAP alem do pivo. Assim ela cai sempre sobre conteudo identico
   da faixa de tras e a rotacao nao abre buraco -- e por isso a v1 dispensa
   inpainting. Medido na Nami com sobreposicao de 18%: 0.169% de buraco interno
   mesmo com o dobro da amplitude de uso.

MODO BATCH
    python build_character_rig.py --batch
Roda em todos os personagens com folha 03_HUD_MAIN (fonte: hud_idle_data.lua).
Reusa as frações da Nami (BANDS) SEM detectar articulação por personagem: dois
detectores automáticos foram tentados (mínimo de largura, separação topológica
das pernas) e ambos erraram o alvo em testes visuais -- um pegou afinamento do
CABELO em vez do pescoço, outro confundiu TORNOZELO com joelho. Já a checagem
visual mostrou que as frações fixas da Nami caem em lugar anatomicamente
plausível numa amostra bem diversa de roupas (terno, armadura, colete ninja),
porque este pipeline de arte usa proporção adulta padrão em pose parada -- é
a ROUPA que varia, não o esqueleto por baixo dela.
Por isso a única detecção automática mantida é de EXCLUSÃO: personagens cuja
silhueta não tem pelo menos 3 afinamentos claros (manto/vestido/arma cobrindo
o corpo de cima a baixo -- capa da Mihawk, vestido da Hinata, lança do Barba
Branca) ficam de fora do lote e continuam no fallback de folha de quadros da
Fase 0, que já está correto.

Uso:
    python build_character_rig.py 20088 20088_nami_praia
    python build_character_rig.py --batch
"""

import json
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANIM = os.path.join(ROOT, "cliente", "res", "hud", "animations")
RIGS = os.path.join(ROOT, "cliente", "res", "hud", "rigs")
APP = os.path.join(ROOT, "cliente", "src", "app")
HUD_IDLE_DATA = os.path.join(APP, "hud_idle_data.lua")
RIG_DATA = os.path.join(APP, "rig_data.lua")
QA_DIR = os.path.join(ROOT, "tools", "_rig_batch_qa")

OVERLAP = 0.18   # quanto a faixa passa do proprio pivo, em fracao da altura
FEATHER = 0.045  # suavizacao da borda de cima

# (nome, topo, pivo) em fracao da altura, medidos a partir do TOPO.
# gain = quanto gira (multiplica o balanco global); lag = atraso de fase.
# A CABECA tem gain NEGATIVO de proposito: cabecas se estabilizam, entao ela
# contra-gira parte do que veio de baixo. Sem isso o corpo vira um chicote.
# O topo da CABECA fica em -0.06 (e nao -0.02) de proposito: a suavizacao ocupa
# 0.045 da altura, entao com -0.02 a rampa ainda estava subindo ao chegar em y=0
# e o alto do cabelo saia com 44% de alpha. Nada e desenhado atras da cabeca, so
# das faixas do meio, entao ali a rampa tem que terminar ACIMA do canvas.
BANDS = [
    ("shin",  0.700, 1.020,  0.00, 0.00),
    ("thigh", 0.505, 0.735,  0.25, 0.10),
    ("hip",   0.395, 0.545,  0.45, 0.20),
    ("waist", 0.285, 0.435,  0.70, 0.32),
    ("chest", 0.150, 0.325,  0.90, 0.44),
    ("head", -0.060, 0.190, -0.55, 0.56),
]


def robust_crop(rgba):
    """Limites do corpo ignorando pixel perdido (conta pixels solidos por eixo)."""
    alpha = rgba[:, :, 3]
    solid = alpha > 128
    h, w = alpha.shape
    cols = np.where(solid.sum(axis=0) >= max(3, int(0.01 * h)))[0]
    rows = np.where(solid.sum(axis=1) >= max(3, int(0.01 * w)))[0]
    if len(cols) == 0 or len(rows) == 0:
        return None
    return int(cols.min()), int(rows.min()), int(cols.max()) + 1, int(rows.max()) + 1


def build(slug):
    src = os.path.join(ANIM, slug, "hud_main", "frame_01.png")
    if not os.path.exists(src):
        raise SystemExit("frame_01.png nao encontrado: " + src)
    rgba = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32)

    naive = np.where(rgba[:, :, 3] > 32)
    box = robust_crop(rgba)
    if box is None:
        raise SystemExit("sem corpo detectavel em " + slug)
    x0, y0, x1, y1 = box
    crop = rgba[y0:y1, x0:x1]
    h, w = crop.shape[:2]
    nw = naive[1].max() - naive[1].min() + 1
    print("recorte %dx%d (bbox ingenuo daria %d de largura -> %.2fx inflado)"
          % (w, h, nw, nw / w))

    dst = os.path.join(RIGS, slug)
    os.makedirs(dst, exist_ok=True)
    over, feather = OVERLAP * h, FEATHER * h
    yy = np.arange(h, dtype=np.float32)[:, None]

    bands, composite = [], np.zeros((h, w, 4), np.float32)
    for name, f0, f1, gain, lag in BANDS:
        top, pivot = f0 * h, f1 * h
        mask = np.clip((yy - top) / feather, 0, 1) * (yy <= pivot + over)
        layer = crop.copy()
        layer[:, :, 3] = layer[:, :, 3] * mask
        Image.fromarray(np.clip(layer, 0, 255).astype(np.uint8), "RGBA").save(
            os.path.join(dst, name + ".png"))
        bands.append((name, round(w / 2.0, 1), round(pivot, 1), gain, lag))
        a = layer[:, :, 3:4] / 255.0
        composite[:, :, :3] = layer[:, :, :3] * a + composite[:, :, :3] * (1 - a)
        composite[:, :, 3:4] = a * 255 + composite[:, :, 3:4] * (1 - a)

    solid = crop[:, :, 3] > 200
    # compara contra o alpha REAL de cada pixel: usar um valor fixo marcaria como
    # buraco todo pixel cujo original ja era translucido
    gap = ((composite[:, :, 3] < crop[:, :, 3] - 12) & solid).sum()
    err = np.abs(composite[:, :, :3] - crop[:, :, :3])[solid].mean()
    print("conferencia em repouso: %d px translucidos (%.3f%%), erro de cor %.2f/255"
          % (gap, gap / max(1, solid.sum()) * 100, err))
    return w, h, bands


def entry_text(cid, slug, w, h, bands, indent="    "):
    lines = ["%s[%s] = {" % (indent, cid)]
    lines.append('%s    slug = "%s", w = %d, h = %d,' % (indent, slug, w, h))
    lines.append("%s    bands = {" % indent)
    for name, px, py, gain, lag in bands:
        lines.append('%s        { name = %-9s px = %6.1f, py = %6.1f, gain = %5.2f, lag = %.2f },'
                      % (indent, '"' + name + '",', px, py, gain, lag))
    lines.append("%s    },\n%s}," % (indent, indent))
    return "\n".join(lines)


# ============================================================
# Detecção de EXCLUSÃO (não de articulação -- ver docstring do módulo)
# ============================================================
def _smooth(x, k=9):
    pad = np.pad(x, (k // 2, k // 2), mode="edge")
    return np.convolve(pad, np.ones(k) / k, mode="valid")


def _local_minima(x, min_gap):
    cands = []
    for i in range(2, len(x) - 2):
        if x[i] <= x[i - 1] and x[i] <= x[i + 1] and x[i] < x[i - 2] and x[i] < x[i + 2]:
            cands.append(i)
    cands.sort(key=lambda i: x[i])
    chosen = []
    for i in cands:
        if all(abs(i - j) >= min_gap for j in chosen):
            chosen.append(i)
    return sorted(chosen)


def has_readable_silhouette(crop_rgba):
    """False = provável manto/vestido/arma cobrindo o corpo (ver docstring)."""
    h, w = crop_rgba.shape[:2]
    prof = _smooth((crop_rgba[:, :, 3] > 128).sum(axis=1).astype(np.float32))
    lo, hi = int(h * 0.08), int(h * 0.94)
    minima = [m + lo for m in _local_minima(prof[lo:hi], int(h * 0.10))][:4]
    good = 0
    for m in minima:
        local_max = max(prof[max(0, m - int(h * 0.06)):m + 1].max(),
                         prof[m:m + int(h * 0.06) + 1].max())
        if local_max > 0 and (local_max - prof[m]) / local_max > 0.08:
            good += 1
    return good >= 3


def load_id_slug_pairs():
    text = open(HUD_IDLE_DATA, encoding="utf-8").read()
    return re.findall(r'\[(\d+)\]\s*=\s*\{\s*slug="([^"]+)"', text)


def already_ported():
    if not os.path.exists(RIG_DATA):
        return set()
    text = open(RIG_DATA, encoding="utf-8").read()
    return {int(i) for i in re.findall(r'\[(\d+)\]\s*=\s*\{', text)}


def batch():
    pairs = load_id_slug_pairs()
    skip = already_ported()
    entries, excluded, failed = [], [], []
    os.makedirs(QA_DIR, exist_ok=True)

    for cid, slug in pairs:
        cid = int(cid)
        if cid in skip:
            continue
        src = os.path.join(ANIM, slug, "hud_main", "frame_01.png")
        if not os.path.exists(src):
            failed.append((slug, "sem frame_01.png"))
            continue
        rgba = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32)
        box = robust_crop(rgba)
        if box is None:
            excluded.append((slug, "sem corpo detectavel"))
            continue
        x0, y0, x1, y1 = box
        if not has_readable_silhouette(rgba[y0:y1, x0:x1]):
            excluded.append((slug, "silhueta sem afinamentos claros (provavel manto/vestido/arma)"))
            continue
        try:
            w, h, bands = build(slug)
        except SystemExit as e:
            failed.append((slug, str(e)))
            continue
        entries.append((cid, slug, w, h, bands))

    print("\n%d portados | %d excluidos | %d falharam | %d ja existiam\n"
          % (len(entries), len(excluded), len(failed), len(skip)))

    if entries:
        block = "\n".join(entry_text(cid, slug, w, h, bands) for cid, slug, w, h, bands in entries)
        with open(RIG_DATA, "r", encoding="utf-8") as f:
            text = f.read()
        marker = "\n}\n"
        assert text.rstrip().endswith("}"), "rig_data.lua nao termina com '}' -- ajuste manual"
        text = text.rstrip()[:-1].rstrip() + "\n\n" + block + "\n}\n"
        open(RIG_DATA, "w", encoding="utf-8").write(text)
        print("rig_data.lua atualizado com %d entradas novas." % len(entries))

    if excluded:
        print("\nEXCLUIDOS (ficam no fallback de folha de quadros da Fase 0):")
        for s, r in excluded:
            print("  %-42s %s" % (s, r))
    if failed:
        print("\nFALHARAM (revisar manualmente):")
        for s, r in failed:
            print("  %-42s %s" % (s, r))

    json.dump({"entries": [(cid, slug) for cid, slug, *_ in entries],
               "excluded": excluded, "failed": failed},
              open(os.path.join(QA_DIR, "_result.json"), "w"), indent=2, ensure_ascii=False)


def main():
    if "--batch" in sys.argv:
        batch()
        return
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    cid, slug = sys.argv[1], sys.argv[2]
    w, h, bands = build(slug)
    print("\n-- cole em cliente/src/app/rig_data.lua:")
    print(entry_text(cid, slug, w, h, bands))


if __name__ == "__main__":
    main()
