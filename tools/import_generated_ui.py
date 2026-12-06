"""Importa somente PNGs completos cujo SHA256 tenha revisao visual registrada."""
from __future__ import annotations
import argparse
import hashlib
from io import BytesIO
import json
import os
import time
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
PNG_SIGNATURE=b'\x89PNG\r\n\x1a\n'
PNG_END=b'\x00\x00\x00\x00IEND\xaeB\x60\x82'

def png_complete(payload):
    return payload.startswith(PNG_SIGNATURE) and payload.endswith(PNG_END)

def image_crop(payload,job):
    if not png_complete(payload):raise ValueError('PNG sem assinatura ou final IEND completo')
    with Image.open(BytesIO(payload)) as im:
        im.load()
        if im.size!=(job['width'],job['height']):raise ValueError('Dimensoes diferentes do prompt: '+job['id'])
        if not job.get('alpha_requested',True):
            return {'x':0,'y':0,'width':im.width,'height':im.height}
        if 'A' not in im.getbands():raise ValueError('Transparencia obrigatoria: '+job['id'])
        alpha=im.getchannel('A')
        if alpha.getextrema()!=(0,255):raise ValueError('Alfa sem areas transparentes e opacas: '+job['id'])
        box=alpha.point(lambda v:255 if v>8 else 0).getbbox()
        if not box:raise ValueError('Imagem vazia: '+job['id'])
        box=(max(0,box[0]-2),max(0,box[1]-2),min(im.width,box[2]+2),min(im.height,box[3]+2))
        return {'x':box[0],'y':box[1],'width':box[2]-box[0],'height':box[3]-box[1]}

def lua(value):
    if isinstance(value,bool):return 'true' if value else 'false'
    if isinstance(value,(int,float)):return str(value)
    if value is None:return 'nil'
    if isinstance(value,str):return json.dumps(value,ensure_ascii=False)
    if isinstance(value,list):return '{'+','.join(lua(v) for v in value)+'}'
    return '{'+','.join('['+lua(k)+']='+lua(v) for k,v in sorted(value.items()))+'}'

def scan(source):
    out=[]
    for p in sorted(source.rglob('*.png')):
        before=p.stat()
        row={'file':str(p.relative_to(source)),'bytes':before.st_size,'mtime':before.st_mtime}
        if time.time()-before.st_mtime<4:
            row['status']='EM_GRAVACAO';out.append(row);continue
        try:
            payload=p.read_bytes()
            if not png_complete(payload):raise ValueError('PNG sem final IEND completo')
            with Image.open(BytesIO(payload)) as im:im.load();row['size']=list(im.size)
            row['sha256']=hashlib.sha256(payload).hexdigest()
            after=p.stat()
            row['status']='PRONTO_PARA_REVISAO' if (before.st_size,before.st_mtime_ns)==(after.st_size,after.st_mtime_ns) else 'EM_GRAVACAO'
        except (OSError,ValueError) as e:row.update(status='INCOMPLETO',reason=str(e))
        out.append(row)
    return out

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source',type=Path,required=True)
    parser.add_argument('--scan-only',action='store_true')
    args=parser.parse_args();source=args.source.resolve()
    state=scan(source)
    if args.scan_only:
        print(json.dumps(state,ensure_ascii=False,indent=2));return
    review_paths=sorted((ROOT/'docs/arte_ia').glob('REVISAO_*.json'))
    reviews=[];review_ids=set()
    for review_path in review_paths:
        for review in json.loads(review_path.read_text(encoding='utf-8')):
            if review['id'] in review_ids:
                raise ValueError('Revisao duplicada: '+review['id'])
            review_ids.add(review['id']);reviews.append(review)
    queue=source.parent/'05_FILA_PORTATIL.jsonl'
    jobs={j['id']:j for j in (json.loads(line) for line in queue.read_text(encoding='utf-8').splitlines())}
    ready={r['file'] for r in state if r['status']=='PRONTO_PARA_REVISAO'}
    destination=ROOT/'cliente/res/hud/generated_ui';destination.mkdir(parents=True,exist_ok=True)
    entries={};report=[]
    for review in reviews:
        row=dict(review)
        if review['review']!='REVISADO':report.append(row);continue
        relative=Path(review['source']);p=(source/relative).resolve()
        assert p.is_relative_to(source)
        if str(relative) not in ready:
            row['import_status']='AGUARDANDO_ARQUIVO_ESTAVEL';report.append(row);continue
        payload=p.read_bytes();digest=hashlib.sha256(payload).hexdigest()
        if digest!=review['sha256']:
            row['import_status']='CONTEUDO_MUDOU_REVISAR_NOVAMENTE';report.append(row);continue
        job=jobs[review['id']]
        crop=image_crop(payload,job)
        filename=review['id'].lower()+'_'+digest[:12]+'.png'
        target=destination/filename
        if not target.exists() or hashlib.sha256(target.read_bytes()).hexdigest()!=digest:
            temp=target.with_suffix('.tmp')
            temp.write_bytes(payload)
            os.replace(temp,target)
        kind=job['kind'];scale=.22 if kind=='button' else .13 if kind=='card' else .14
        if review['id']=='UI_CARD_PORTRAIT':scale=.18
        entry={'file':'generated_ui/'+filename,'crop':crop,'scale':scale,'kind':kind,'sha256':digest}
        if kind in ('panel','card','button'):
            w,h=crop['width'],crop['height']
            left=int(w*(.18 if kind in ('button','card') else .27))
            top=int(h*(.28 if kind=='button' else .21))
            bottom=int(h*(.28 if kind in ('card','button') else .21))
            entry['caps']={'x':left,'y':top,'width':w-2*left,'height':h-top-bottom}
        entries[review['id']]=entry;row['import_status']='IMPORTADO';row['runtime_file']=entry['file'];report.append(row)
    # Estados de uma familia compartilham o canvas visivel, inclusive ao pressionar.
    for family in ('PRIMARY','SECONDARY','DANGER','TAB'):
        ids=['UI_BUTTON_'+family+'_'+s for s in ('NORMAL','PRESSED','SELECTED','DISABLED')]
        if not all(id in entries for id in ids):continue
        rs=[entries[id]['crop'] for id in ids]
        x,y=min(r['x'] for r in rs),min(r['y'] for r in rs)
        w=max(r['x']+r['width'] for r in rs)-x;h=max(r['y']+r['height'] for r in rs)-y
        for id in ids:
            entries[id]['crop']={'x':x,'y':y,'width':w,'height':h}
            left,top=int(w*.18),int(h*.28)
            entries[id]['caps']={'x':left,'y':top,'width':w-2*left,'height':h-2*top}
    revision=hashlib.sha256(json.dumps(entries,sort_keys=True).encode()).hexdigest()
    catalog={'revision':revision,'entries':entries}
    path=ROOT/'cliente/src/app/ui/GeneratedArtCatalog.lua'
    temp=path.with_suffix('.tmp')
    content='-- GERADO: somente arquivos inspecionados, completos e com hash conferido.\nreturn {\n    revision='+lua(revision)+',\n    entries={\n'
    content+=''.join('        ['+lua(id)+']='+lua(entry)+',\n' for id,entry in sorted(entries.items()))
    content+='    },\n}\n'
    temp.write_text(content,encoding='utf-8')
    os.replace(temp,path)
    (ROOT/'docs/arte_ia/ARQUIVOS_IMPORTADOS.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({'imported':len(entries),'reviewed_records':len(reviews),'outputs_seen':len(state),'revision':revision[:12]},ensure_ascii=False))

if __name__=='__main__':main()
