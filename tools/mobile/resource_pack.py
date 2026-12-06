"""Monta somente os recursos locais para importar no iPhone, sem saves."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import zipfile

ROOT=Path(__file__).resolve().parents[2]

def resource_files(root):
    root=Path(root).resolve()
    for directory,folders,files in os.walk(root,followlinks=False):
        directory=Path(directory)
        folders[:]=sorted(folder for folder in folders if not folder.startswith('.') and
            not (directory/folder).is_symlink() and
            not getattr(directory/folder,'is_junction',lambda:False)())
        for name in sorted(files):
            if name.startswith('.') or name.lower() in {'thumbs.db','desktop.ini'}:continue
            if name.startswith('gacha_save') or name.endswith(('.save','.bak','.corrompido.bak')):continue
            path=directory/name
            if path.is_symlink() or not path.resolve().is_relative_to(root):
                raise ValueError('Recurso fora do diretorio autorizado')
            yield path

def create_pack(root,output,revision='local'):
    root=Path(root).resolve();output=Path(output).resolve()
    if output.is_relative_to(root):raise ValueError('O pacote nao pode ficar dentro dos recursos')
    files=list(resource_files(root))
    if not files:raise ValueError('Nenhum recurso encontrado')
    total=sum(path.stat().st_size for path in files)
    output.parent.mkdir(parents=True,exist_ok=True)
    if shutil.disk_usage(output.parent).free<total*1.1:raise ValueError('Espaco insuficiente para o pacote local')
    temporary=output.with_suffix('.partial.zip')
    manifest={'format':1,'source_revision':revision,'file_count':len(files),
        'unpacked_bytes':total,'files':{}}
    with zipfile.ZipFile(temporary,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=1,strict_timestamps=False) as archive:
        for path in files:
            before=path.stat();name='res/'+path.relative_to(root).as_posix();sha=hashlib.sha256()
            with path.open('rb') as source,archive.open(name,'w',force_zip64=True) as target:
                while data:=source.read(1024*1024):sha.update(data);target.write(data)
            after=path.stat()
            if (before.st_size,before.st_mtime_ns)!=(after.st_size,after.st_mtime_ns):
                raise ValueError('Recurso mudou durante o empacotamento: '+name)
            manifest['files'][name]={'size':before.st_size,'sha256':sha.hexdigest()}
        archive.writestr('gacha-resources.json',json.dumps(manifest,ensure_ascii=False,separators=(',',':')))
    with zipfile.ZipFile(temporary) as archive:
        broken=archive.testzip()
        if broken:raise ValueError('CRC invalido no pacote: '+broken)
    os.replace(temporary,output)
    return manifest

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,default=ROOT.parent/'gacha-materiais/IOS_TESTE_PESSOAL/GachaResources.zip')
    args=parser.parse_args()
    revision=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip()
    result=create_pack(ROOT/'cliente/res',args.output,revision)
    print(json.dumps({'file':str(args.output.resolve()),'files':result['file_count'],
        'unpacked_MiB':round(result['unpacked_bytes']/1024**2,1),'zip_MiB':round(args.output.stat().st_size/1024**2,1)}))

if __name__=='__main__':main()
