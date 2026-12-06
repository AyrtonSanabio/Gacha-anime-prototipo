"""Reabre somente o Gacha no iPhone, com depuracao USB e saida sem identificadores."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import time
from iphone_diagnostics import Device, ROOT, mux


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tool', type=Path,
        default=ROOT.parent.parent / 'Tools/ios-debug/pmd3.py')
    parser.add_argument('--wait', type=int, default=45)
    args = parser.parse_args()
    tool = args.tool.resolve()
    python = tool.parent / 'venv/Scripts/python.exe'
    if not tool.is_file() or not python.is_file():
        raise RuntimeError('Ferramenta de depuracao iOS nao instalada')
    deadline = time.monotonic() + args.wait
    print('Aguardando conexao de dados do iPhone por USB...', flush=True)
    while True:
        sock, response = mux({'MessageType': 'ListDevices'})
        sock.close()
        devices = [d for d in response.get('DeviceList', [])
                   if d.get('Properties', {}).get('ConnectionType') == 'USB']
        if len(devices) == 1:
            break
        if time.monotonic() >= deadline:
            print('iPhone ainda sem acesso de dados por USB.', flush=True)
            return 2
        time.sleep(2)
    with Device() as device:
        bundle = device.game()
    env = os.environ.copy()
    env['NO_COLOR'] = '1'
    env['TEMP'] = str(tool.parent / 'tmp')
    env['TMP'] = env['TEMP']
    arguments = [str(python), str(tool), 'developer', 'dvt', 'launch',
                 '--usbmux', '127.0.0.1:27015', '--userspace', '--stream', bundle]
    process = subprocess.Popen(arguments, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, encoding='utf-8', errors='replace', env=env)
    try:
        for line in process.stdout:
            line = re.sub(r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{16}\b|\b[0-9a-fA-F]{40}\b',
                          '[aparelho]', line)
            line = re.sub(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}', '[conta]', line)
            print(line.rstrip(), flush=True)
        return process.wait()
    finally:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=10)


if __name__ == '__main__':
    raise SystemExit(main())
