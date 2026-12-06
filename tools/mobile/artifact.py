"""Protege o IPA do workflow publico e o recupera somente neste computador."""
from __future__ import annotations
import argparse
import hashlib
import os
from pathlib import Path
import plistlib
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[2]
LOCAL = ROOT.parent / 'gacha-materiais/IOS_TESTE_PESSOAL'
PRIVATE = LOCAL / 'privado/artifact-private.pem'
CERTIFICATE = ROOT / 'mobile/ios/artifact-recipient.pem'


def openssl():
    configured = os.environ.get('GACHA_OPENSSL')
    if configured:
        return configured
    # O LibreSSL incluido no macOS nao oferece todos os comandos CMS.
    # O runner fornece OpenSSL 3 pelo Homebrew, sem instalacao adicional.
    if sys.platform == 'darwin' and (brew := shutil.which('brew')):
        prefix = subprocess.run([brew, '--prefix', 'openssl@3'], capture_output=True, text=True)
        candidate = Path(prefix.stdout.strip()) / 'bin/openssl'
        if prefix.returncode == 0 and candidate.is_file():
            return str(candidate)
    if installed := shutil.which('openssl'):
        return installed
    git_openssl = Path(os.environ.get('ProgramFiles', 'C:/Program Files')) / 'Git/usr/bin/openssl.exe'
    if git_openssl.is_file():
        return str(git_openssl)
    raise RuntimeError('OpenSSL ausente; indique GACHA_OPENSSL')


def run(*arguments):
    result = subprocess.run([openssl(), *map(str, arguments)], capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError('OpenSSL falhou: ' + result.stderr[-1500:])


def initialize(private=PRIVATE, certificate=CERTIFICATE):
    private, certificate = Path(private).resolve(), Path(certificate).resolve()
    if private.is_relative_to(ROOT):
        raise ValueError('A chave privada deve permanecer fora do repositorio')
    if private.exists() or certificate.exists():
        if not (private.is_file() and certificate.is_file()):
            raise ValueError('Par de chaves incompleto; os arquivos existentes foram preservados')
        return
    private.parent.mkdir(parents=True, exist_ok=True)
    certificate.parent.mkdir(parents=True, exist_ok=True)
    run('req', '-x509', '-newkey', 'rsa:3072', '-nodes', '-days', '3650',
        '-subj', '/CN=GachaIOSLocalArtifact', '-keyout', private, '-out', certificate)
    if os.name != 'nt':
        private.chmod(0o600)


def validate_ipa(path):
    with zipfile.ZipFile(path) as archive:
        if archive.testzip():
            raise ValueError('IPA corrompido')
        name = 'Payload/GachaTeste.app/'
        info = plistlib.loads(archive.read(name + 'Info.plist'))
        executable = archive.read(name + info['CFBundleExecutable'])
        if len(executable) < 8 or struct.unpack('<II', executable[:8]) != (0xfeedfacf, 0x100000c):
            raise ValueError('O executavel nao e Mach-O arm64')
        if name + 'src/main.lua' not in archive.namelist():
            raise ValueError('Lua inicial ausente do aplicativo')
        if any(p.startswith(name + 'res/') or p.endswith('.save') for p in archive.namelist()):
            raise ValueError('O IPA nao deve conter artes ou saves locais')
        return info


def pack(app, output, certificate=CERTIFICATE):
    app, output = Path(app).resolve(), Path(output).resolve()
    if not app.is_dir() or app.name != 'GachaTeste.app':
        raise ValueError('Aplicativo de entrada invalido')
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='ipa-', dir=output) as temporary:
        ipa = Path(temporary) / 'GachaTeste.ipa'
        with zipfile.ZipFile(ipa, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
            for path in sorted(app.rglob('*')):
                if path.is_symlink():
                    raise ValueError('Link inesperado no aplicativo')
                if path.is_file():
                    archive.write(path, 'Payload/GachaTeste.app/' + path.relative_to(app).as_posix())
        validate_ipa(ipa)
        encrypted = output / 'GachaTeste.ipa.cms'
        run('cms', '-encrypt', '-binary', '-aes256', '-in', ipa, '-outform', 'DER',
            '-out', encrypted, certificate)
    checksum = hashlib.sha256(encrypted.read_bytes()).hexdigest()
    encrypted.with_suffix(encrypted.suffix + '.sha256').write_text(checksum + '\n', encoding='ascii')
    print('IPA arm64 validado e criptografado:', encrypted.name)


def decrypt(encrypted, output, private=PRIVATE):
    encrypted, output = Path(encrypted).resolve(), Path(output).resolve()
    if output.is_relative_to(ROOT) and not output.is_relative_to(ROOT / 'tmp'):
        raise ValueError('Grave o IPA fora do repositorio ou em tmp ignorado pelo Git')
    checksum = encrypted.with_suffix(encrypted.suffix + '.sha256').read_text(encoding='ascii').strip()
    if hashlib.sha256(encrypted.read_bytes()).hexdigest() != checksum:
        raise ValueError('SHA256 do artefato diferente; download interrompido ou alterado')
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix('.partial.ipa')
    try:
        run('cms', '-decrypt', '-binary', '-inform', 'DER', '-in', encrypted,
            '-inkey', private, '-out', temporary)
        info = validate_ipa(temporary)
        os.replace(temporary, output)
    finally:
        temporary.unlink(missing_ok=True)
    print('IPA local validado:', output)
    print('Destino:', info.get('MinimumOSVersion', 'configurado no projeto'), 'arm64')
    return info


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('init')
    package = commands.add_parser('pack')
    package.add_argument('--app', type=Path, required=True)
    package.add_argument('--output', type=Path, required=True)
    recover = commands.add_parser('decrypt')
    recover.add_argument('--encrypted', type=Path, required=True)
    recover.add_argument('--output', type=Path, default=LOCAL / 'GachaTeste.ipa')
    args = parser.parse_args()
    if args.command == 'init':
        initialize()
        print('Certificado publico preparado; chave privada preservada somente no acervo local.')
    elif args.command == 'pack':
        pack(args.app, args.output)
    else:
        decrypt(args.encrypted, args.output)


if __name__ == '__main__':
    main()
