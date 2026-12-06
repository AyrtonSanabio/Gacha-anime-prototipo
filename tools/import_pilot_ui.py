"""Importa copias exatas dos pilotos inspecionados, sem editar pixels ou abrir jogo."""
from __future__ import annotations
import argparse
import hashlib
import json
import shutil
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
OUTPUTS={"PILOTO_CENARIO":"cenario.png", "PILOTO_PAINEL":"painel.png",
         "PILOTO_ICONE":"moeda.png", "PILOTO_NAVEGACAO":"mochila.png"}
EXPECTED={"PILOTO_CENARIO":(1920,1080), "PILOTO_COLECAO":(1920,1080),
          "PILOTO_PAINEL":(1024,512), "PILOTO_ICONE":(512,512), "PILOTO_NAVEGACAO":(512,512)}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source",type=Path,required=True)
    args=parser.parse_args()
    source=args.source.resolve()
    destination=ROOT/"cliente/res/hud/pilotos_v1"
    entries=[]
    for name in ["PILOTO_ESTILO",*EXPECTED]:
        path=source/(name+"_v1.png")
        assert path.is_file(),str(path)
        with Image.open(path) as image:
            image.load()
            if name in EXPECTED: assert image.size==EXPECTED[name],(name,image.size)
            alpha=image.getchannel("A").getextrema() if "A" in image.getbands() else None
            if name in ("PILOTO_PAINEL","PILOTO_ICONE","PILOTO_NAVEGACAO"):
                assert alpha and alpha[0]==0 and alpha[1]==255,(name,alpha)
            entries.append({"id":name,"source":str(path),"size":list(image.size),"mode":image.mode,
                "alpha_range":alpha,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),
                "runtime_asset":OUTPUTS.get(name),
                "role":"runtime" if name in OUTPUTS else "layout_reference" if name=="PILOTO_COLECAO" else "style_reference"})
    destination.mkdir(parents=True,exist_ok=True)
    for entry in entries:
        if not entry["runtime_asset"]: continue
        target=destination/entry["runtime_asset"]
        assert target.resolve().is_relative_to(destination.resolve())
        if target.exists():
            assert hashlib.sha256(target.read_bytes()).hexdigest()==entry["sha256"],f"Destino diferente: {target}"
        else: shutil.copy2(entry["source"],target)
    report={"status":"APLICACAO_PARA_AVALIACAO_NO_JOGO", "assets":entries,
        "pixel_edits":False,"artistic_acceptance":"Aguardando avaliacao do usuario no jogo"}
    path=ROOT/"docs/arte_ia/PILOTOS_IMPORTADOS_V1.json"
    path.write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print(f"{len(OUTPUTS)} assets importados sem alterar pixels; 6 referencias conferidas. Manifesto: {path}")

if __name__=="__main__":main()
