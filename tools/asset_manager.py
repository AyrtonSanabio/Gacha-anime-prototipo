#!/usr/bin/env python3
"""
asset_manager.py - gerenciador de imagens do jogo (gacha-cliente-prototipo).

Duas tarefas que davam trabalho na mao:
  1) LIMPAR: achar PNGs corrompidos (nao decodificam / truncados) e com
     nome-lixo (espaco/newline/"(2)" no nome) em res/hud, e mover pra uma
     pasta de quarentena (nao apaga nada).
  2) IMPORTAR EM MASSA: pegar uma pasta cheia de imagens novas e jogar varias
     de uma vez em res/hud ja no formato certo:
        - corpo inteiro -> apara margem transparente e normaliza pra 480x560
        - retrato        -> recorta quadrado central e reduz pra 220x220
        - cru            -> so copia (fundos, icones)

Uso:
    python asset_manager.py                 # abre a janela (GUI)
    python asset_manager.py scan            # so imprime o relatorio da limpeza
    python asset_manager.py clean           # move corrompidos+nome-lixo p/ quarentena
    python asset_manager.py import <pasta> <corpo|retrato|cru> [prefixo]

Depende so de Pillow (PIL) + Tkinter (biblioteca padrao do Python).
"""
import os
import re
import sys
import shutil
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
HUD = os.path.abspath(os.path.join(HERE, "..", "cliente", "res", "hud"))
SRC = os.path.abspath(os.path.join(HERE, "..", "cliente", "src"))
QUARANTINE = os.path.join(HUD, "_quarentena")

CANVAS_W, CANVAS_H = 480, 560   # corpo inteiro (igual ao normalize_hero_art.py)
PORTRAIT = 220                  # retrato quadrado

# ============================================================
# NUCLEO (funcoes puras, testaveis sem GUI)
# ============================================================

def can_decode(path):
    try:
        im = Image.open(path)
        im.load()
        return True
    except Exception:
        return False


def png_has_iend(path):
    """PNG integro tem o chunk terminal IEND perto do fim; truncado nao tem."""
    try:
        with open(path, "rb") as f:
            f.seek(0, os.SEEK_END)
            size = f.tell()
            if size < 33:
                return False
            f.seek(size - min(64, size))
            return b"IEND" in f.read()
    except Exception:
        return False


def is_bad_png(path):
    if not can_decode(path):
        return True
    if path.lower().endswith(".png") and not png_has_iend(path):
        return True
    return False


_JUNK = re.compile(r"[\r\n\t]|\s\.[^.]+$|\s\(\d+\)\.|^\s|\s$| {2,}")

def is_junk_name(name):
    # nome com quebra de linha/tab, espaco antes da extensao, " (2)", espaco
    # no inicio/fim, ou espacos duplos
    stem, ext = os.path.splitext(name)
    return bool(_JUNK.search(name)) or stem != stem.strip()


def sanitized_name(name):
    stem, ext = os.path.splitext(name)
    stem = stem.replace("\r", "").replace("\n", "").replace("\t", "")
    stem = re.sub(r"\s*\(\d+\)\s*$", "", stem)   # remove " (2)" do fim
    stem = stem.strip()
    stem = re.sub(r"\s+", "_", stem)             # espacos -> underscore
    stem = re.sub(r"[^0-9A-Za-z_\-.]", "", stem) # tira caractere estranho
    if not stem:
        stem = "arquivo"
    return stem + ext.lower()


def _unique(dirpath, name):
    """garante nome unico dentro de dirpath (evita sobrescrever)"""
    base, ext = os.path.splitext(name)
    candidate = name
    i = 2
    while os.path.exists(os.path.join(dirpath, candidate)):
        candidate = f"{base}_{i}{ext}"
        i += 1
    return candidate


def lua_referenced_pngs():
    """nomes 'x.png' citados literalmente em qualquer .lua de src/ (subestima:
    itens montados por 'chave'..'.png' nao entram, entao 'sem uso' e so palpite)."""
    refs = set()
    pat = re.compile(r'([\w\-.]+\.png)')
    for root, _, files in os.walk(SRC):
        for fn in files:
            if fn.endswith(".lua"):
                try:
                    txt = open(os.path.join(root, fn), encoding="utf-8", errors="ignore").read()
                except Exception:
                    continue
                for m in pat.findall(txt):
                    refs.add(os.path.basename(m).lower())
    return refs


def scan_hud():
    """retorna dict: corrupt[], junk[], maybe_unused[] (nomes de arquivo)."""
    corrupt, junk, allpng = [], [], []
    for fn in sorted(os.listdir(HUD)):
        full = os.path.join(HUD, fn)
        if not os.path.isfile(full):
            continue
        if not fn.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        allpng.append(fn)
        if is_bad_png(full):
            corrupt.append(fn)
        elif is_junk_name(fn):
            junk.append(fn)
    refs = lua_referenced_pngs()
    maybe_unused = [fn for fn in allpng
                    if fn.lower() not in refs and fn not in corrupt and fn not in junk]
    return {"corrupt": corrupt, "junk": junk, "maybe_unused": maybe_unused, "total": len(allpng)}


def quarantine(names):
    os.makedirs(QUARANTINE, exist_ok=True)
    moved = []
    for name in names:
        src = os.path.join(HUD, name)
        if os.path.exists(src):
            dst = os.path.join(QUARANTINE, _unique(QUARANTINE, name.strip() or "arquivo.png"))
            shutil.move(src, dst)
            moved.append(name)
    return moved


def fix_names(names):
    renamed = []
    for name in names:
        src = os.path.join(HUD, name)
        if not os.path.exists(src):
            continue
        newname = _unique(HUD, sanitized_name(name))
        os.rename(src, os.path.join(HUD, newname))
        renamed.append((name, newname))
    return renamed


# --- importacao / normalizacao ---

def normalize_fullbody(im):
    im = im.convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    w, h = im.size
    scale = CANVAS_H / h
    if w * scale > CANVAS_W:
        scale = CANVAS_W / w
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    im = im.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    canvas.paste(im, ((CANVAS_W - nw) // 2, CANVAS_H - nh), im)
    return canvas


def make_portrait(im):
    im = im.convert("RGBA")
    w, h = im.size
    s = min(w, h)
    left, top = (w - s) // 2, (h - s) // 2
    im = im.crop((left, top, left + s, top + s)).resize((PORTRAIT, PORTRAIT), Image.LANCZOS)
    return im


def import_one(src_path, dest_name, mode):
    """mode: 'corpo' | 'retrato' | 'cru'. Devolve o nome final salvo em res/hud."""
    dest_name = sanitized_name(dest_name)
    if not dest_name.lower().endswith(".png"):
        dest_name = os.path.splitext(dest_name)[0] + ".png"
    dest_name = _unique(HUD, dest_name)
    dst = os.path.join(HUD, dest_name)
    if mode == "cru":
        Image.open(src_path).convert("RGBA").save(dst)
    else:
        im = Image.open(src_path)
        out = normalize_fullbody(im) if mode == "corpo" else make_portrait(im)
        out.save(dst)
    return dest_name


def import_folder(folder, mode, prefix="hero_"):
    exts = (".png", ".jpg", ".jpeg", ".webp", ".bmp")
    files = sorted(f for f in os.listdir(folder) if f.lower().endswith(exts))
    out = []
    for i, f in enumerate(files, 1):
        src = os.path.join(folder, f)
        if not can_decode(src):
            print(f"  [pulado, nao decodifica] {f}")
            continue
        name = f"{prefix}{i:02d}.png" if prefix else f
        out.append(import_one(src, name, mode))
    return out


# ============================================================
# CLI
# ============================================================

def cli_scan():
    r = scan_hud()
    print(f"res/hud: {r['total']} imagens")
    print(f"  CORROMPIDAS ({len(r['corrupt'])}): {r['corrupt']}")
    print(f"  NOME-LIXO   ({len(r['junk'])}): {r['junk']}")
    print(f"  possivelmente sem uso ({len(r['maybe_unused'])}) -- CONFIRA antes, "
          f"itens/dinamicos dao falso positivo:")
    for fn in r["maybe_unused"][:40]:
        print(f"      {fn}")
    if len(r["maybe_unused"]) > 40:
        print(f"      ... e mais {len(r['maybe_unused']) - 40}")


def cli_clean():
    r = scan_hud()
    victims = r["corrupt"] + r["junk"]
    if not victims:
        print("Nada corrompido nem com nome-lixo. res/hud limpo.")
        return
    moved = quarantine(victims)
    print(f"Movidos {len(moved)} arquivos pra {os.path.relpath(QUARANTINE, HUD)}/:")
    for m in moved:
        print(f"   {m}")


def main_cli(args):
    cmd = args[0]
    if cmd == "scan":
        cli_scan()
    elif cmd == "clean":
        cli_clean()
    elif cmd == "import":
        if len(args) < 3:
            print("uso: import <pasta> <corpo|retrato|cru> [prefixo]")
            return
        folder, mode = args[1], args[2]
        prefix = args[3] if len(args) > 3 else "hero_"
        out = import_folder(folder, mode, prefix)
        print(f"Importadas {len(out)} imagens pra res/hud ({mode}): {out}")
    else:
        print(__doc__)


# ============================================================
# GUI (Tkinter) - so carrega quando aberto sem argumento de CLI
# ============================================================

def launch_gui():
    import tkinter as tk
    from tkinter import ttk, filedialog, messagebox
    from PIL import ImageTk

    root = tk.Tk()
    root.title("Gerenciador de Assets - Gacha")
    root.geometry("880x600")
    nb = ttk.Notebook(root)
    nb.pack(fill="both", expand=True)

    # ---------------- aba LIMPAR ----------------
    clean_tab = ttk.Frame(nb)
    nb.add(clean_tab, text="Limpar res/hud")

    tree = ttk.Treeview(clean_tab, columns=("problema",), height=18)
    tree.heading("#0", text="Arquivo")
    tree.heading("problema", text="Problema")
    tree.column("#0", width=520)
    tree.column("problema", width=260)
    tree.pack(side="top", fill="both", expand=True, padx=8, pady=8)

    def do_scan():
        for i in tree.get_children():
            tree.delete(i)
        r = scan_hud()
        for fn in r["corrupt"]:
            tree.insert("", "end", text=fn, values=("corrompido",))
        for fn in r["junk"]:
            tree.insert("", "end", text=fn, values=("nome-lixo",))
        for fn in r["maybe_unused"]:
            tree.insert("", "end", text=fn, values=("possivelmente sem uso",))
        status.config(text=f"{r['total']} imagens | {len(r['corrupt'])} corrompidas, "
                           f"{len(r['junk'])} nome-lixo, {len(r['maybe_unused'])} talvez sem uso")

    def sel_names():
        return [tree.item(i, "text") for i in tree.selection()]

    def do_quarantine():
        names = sel_names()
        if not names:
            messagebox.showinfo("Quarentena", "Selecione arquivos na lista.")
            return
        moved = quarantine(names)
        messagebox.showinfo("Quarentena", f"Movidos {len(moved)} pra _quarentena/.")
        do_scan()

    def do_fix():
        names = [n for n in sel_names() if is_junk_name(n)]
        if not names:
            messagebox.showinfo("Consertar nome", "Selecione arquivos com nome-lixo.")
            return
        ren = fix_names(names)
        messagebox.showinfo("Consertar nome", "\n".join(f"{a} -> {b}" for a, b in ren) or "nada")
        do_scan()

    bar = ttk.Frame(clean_tab); bar.pack(fill="x", padx=8, pady=4)
    ttk.Button(bar, text="Escanear", command=do_scan).pack(side="left")
    ttk.Button(bar, text="Mover selecionados p/ quarentena", command=do_quarantine).pack(side="left", padx=6)
    ttk.Button(bar, text="Consertar nome dos selecionados", command=do_fix).pack(side="left")
    status = ttk.Label(clean_tab, text="Clique em Escanear"); status.pack(side="bottom", pady=4)

    # ---------------- aba IMPORTAR ----------------
    imp_tab = ttk.Frame(nb)
    nb.add(imp_tab, text="Importar imagens")

    state = {"folder": None, "thumb": None}
    top = ttk.Frame(imp_tab); top.pack(fill="x", padx=8, pady=6)
    folder_lbl = ttk.Label(top, text="Nenhuma pasta escolhida")

    itree = ttk.Treeview(imp_tab, columns=("dim",), height=14)
    itree.heading("#0", text="Imagem"); itree.heading("dim", text="Tamanho")
    itree.column("#0", width=360); itree.column("dim", width=120)

    preview = ttk.Label(imp_tab)

    def choose_folder():
        d = filedialog.askdirectory(title="Pasta com as imagens novas")
        if not d:
            return
        state["folder"] = d
        folder_lbl.config(text=d)
        for i in itree.get_children():
            itree.delete(i)
        exts = (".png", ".jpg", ".jpeg", ".webp", ".bmp")
        for f in sorted(os.listdir(d)):
            if f.lower().endswith(exts):
                try:
                    w, h = Image.open(os.path.join(d, f)).size
                    itree.insert("", "end", text=f, values=(f"{w}x{h}",))
                except Exception:
                    itree.insert("", "end", text=f, values=("(erro)",))

    def on_select(_evt):
        sel = itree.selection()
        if not sel or not state["folder"]:
            return
        f = itree.item(sel[0], "text")
        try:
            im = Image.open(os.path.join(state["folder"], f)).convert("RGBA")
            im.thumbnail((240, 300))
            state["thumb"] = ImageTk.PhotoImage(im)
            preview.config(image=state["thumb"])
        except Exception:
            preview.config(image="")

    itree.bind("<<TreeviewSelect>>", on_select)

    mode_var = tk.StringVar(value="corpo")
    prefix_var = tk.StringVar(value="hero_")

    def do_import():
        if not state["folder"]:
            messagebox.showinfo("Importar", "Escolha uma pasta primeiro."); return
        sel = itree.selection()
        names = [itree.item(i, "text") for i in sel] if sel else \
                [itree.item(i, "text") for i in itree.get_children()]
        if not names:
            messagebox.showinfo("Importar", "Nada pra importar."); return
        mode = mode_var.get()
        prefix = prefix_var.get()
        out = []
        for i, f in enumerate(names, 1):
            src = os.path.join(state["folder"], f)
            if not can_decode(src):
                continue
            dest = f"{prefix}{i:02d}.png" if prefix else f
            out.append(import_one(src, dest, mode))
        messagebox.showinfo("Importar", f"{len(out)} imagens importadas pra res/hud:\n" + "\n".join(out[:20]))

    ttk.Button(top, text="Escolher pasta...", command=choose_folder).pack(side="left")
    folder_lbl.pack(side="left", padx=8)

    itree.pack(side="left", fill="both", expand=True, padx=8, pady=4)
    right = ttk.Frame(imp_tab); right.pack(side="right", fill="y", padx=8, pady=4)
    preview.pack(in_=right)
    ttk.Label(right, text="Tipo:").pack(anchor="w", pady=(8, 0))
    ttk.Radiobutton(right, text="Corpo inteiro (480x560)", variable=mode_var, value="corpo").pack(anchor="w")
    ttk.Radiobutton(right, text="Retrato (220x220)", variable=mode_var, value="retrato").pack(anchor="w")
    ttk.Radiobutton(right, text="Cru (só copiar)", variable=mode_var, value="cru").pack(anchor="w")
    ttk.Label(right, text="Prefixo do nome:").pack(anchor="w", pady=(8, 0))
    ttk.Entry(right, textvariable=prefix_var, width=16).pack(anchor="w")
    ttk.Label(right, text="(vazio = mantém o nome original)").pack(anchor="w")
    ttk.Button(right, text="Importar (selecionados\nou todos)", command=do_import).pack(anchor="w", pady=10)

    root.mainloop()


if __name__ == "__main__":
    if len(sys.argv) > 1:
        main_cli(sys.argv[1:])
    else:
        launch_gui()
