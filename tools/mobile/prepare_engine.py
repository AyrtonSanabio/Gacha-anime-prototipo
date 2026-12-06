"""Prepara uma copia isolada do Cocos original para compilar no Mac."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import urllib.request
import zipfile

ROOT=Path(__file__).resolve().parents[2]

def digest(path):
    h=hashlib.sha256()
    with Path(path).open('rb') as stream:
        for block in iter(lambda:stream.read(1024*1024),b''):h.update(block)
    return h.hexdigest()

def fetch(url,path,expected):
    path=Path(path);path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists() and digest(path)==expected:return path
    temporary=path.with_suffix('.download')
    print('Baixando dependencia publica:',path.name,flush=True)
    with urllib.request.urlopen(url,timeout=60) as response,temporary.open('wb') as stream:
        while block:=response.read(1024*1024):stream.write(block)
    if digest(temporary)!=expected:raise ValueError('SHA256 diferente: '+path.name)
    os.replace(temporary,path)
    return path

def extract(archive,destination,strip_first=False,ios_dependencies=False):
    destination=Path(destination).resolve();destination.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(archive) as source:
        for entry in source.infolist():
            name=PurePosixPath(entry.filename)
            if name.is_absolute() or '..' in name.parts or '\\' in entry.filename or ':' in entry.filename:
                raise ValueError('Caminho inseguro no ZIP')
            if stat.S_ISLNK(entry.external_attr>>16):raise ValueError('Link simbolico inesperado no ZIP')
            parts=name.parts[1:] if strip_first else name.parts
            if not parts:continue
            if ios_dependencies and 'prebuilt' in parts:
                index=parts.index('prebuilt')
                if len(parts)>index+1 and parts[index+1]!='ios':continue
            target=(destination/Path(*parts)).resolve()
            if not target.is_relative_to(destination):raise ValueError('Saida fora do destino')
            if entry.is_dir():target.mkdir(parents=True,exist_ok=True);continue
            target.parent.mkdir(parents=True,exist_ok=True)
            with source.open(entry) as original,target.open('wb') as output:
                while block:=original.read(1024*1024):output.write(block)
            if os.name!='nt':
                mode=(entry.external_attr>>16)&0o777
                if mode:target.chmod(mode)

def patch_projects(engine,deployment):
    for path in engine.rglob('project.pbxproj'):
        text=path.read_text(encoding='utf-8')
        text=re.sub(r'IPHONEOS_DEPLOYMENT_TARGET = [^;]+;',
            'IPHONEOS_DEPLOYMENT_TARGET = '+deployment+';',text)
        text=re.sub(r'(usr/lib/lib[^/;"\s]+)\.dylib',r'\1.tbd',text)
        path.write_text(text,encoding='utf-8')

def patch_sources(engine):
    path=engine/'extensions/assets-manager/AssetsManager.cpp'
    text=path.read_text(encoding='utf-8')
    old='#if (CC_TARGET_PLATFORM == CC_PLATFORM_WINRT) || (CC_TARGET_PLATFORM == CC_PLATFORM_WP8)\n    FileUtils::getInstance()->removeDirectory(_storagePath.c_str());'
    new='#if (CC_TARGET_PLATFORM == CC_PLATFORM_IOS) || (CC_TARGET_PLATFORM == CC_PLATFORM_WINRT) || (CC_TARGET_PLATFORM == CC_PLATFORM_WP8) // GACHA_IOS_NO_SHELL\n    FileUtils::getInstance()->removeDirectory(_storagePath.c_str());'
    if 'GACHA_IOS_NO_SHELL' not in text:
        if text.count(old)!=1:raise ValueError('AssetsManager diferente da revisao auditada')
        path.write_text(text.replace(old,new),encoding='utf-8')

def prepare(workspace,config):
    workspace=Path(workspace).resolve();workspace.mkdir(parents=True,exist_ok=True)
    engine=workspace/'engine';marker=engine/'gacha-ios-vendor.json'
    if engine.exists() and not marker.exists():
        raise ValueError('Destino de motor ja existe sem manifesto; escolha uma pasta vazia')
    if marker.exists():
        previous=json.loads(marker.read_text(encoding='utf-8'))
        if previous['engine_commit']!=config['engine_commit']:
            raise ValueError('Destino contem outra versao do motor')
    else:
        cache=workspace.parent/'downloads'
        archives={name:fetch(config[name+'_url'],cache/(name+'.zip'),config[name+'_sha256'])
            for name in ('engine','dependencies')}
        extract(archives['engine'],engine,strip_first=True)
        extract(archives['dependencies'],engine/'external',strip_first=True,ios_dependencies=True)
    patch_projects(engine,config['deployment_target'])
    patch_sources(engine)
    marker.write_text(json.dumps({'engine_commit':config['engine_commit'],
        'engine_sha256':config['engine_sha256'],'dependencies_sha256':config['dependencies_sha256']},indent=2)+'\n',encoding='utf-8')
    return engine

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace',type=Path,default=ROOT/'tmp/mobile-ios/vendor')
    args=parser.parse_args()
    config=json.loads((ROOT/'mobile/ios/build-config.json').read_text(encoding='utf-8'))
    print(prepare(args.workspace,config))

if __name__=='__main__':main()
