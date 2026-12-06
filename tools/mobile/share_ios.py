"""Entrega somente o IPA e as artes ao iPhone na rede local."""
import argparse
import functools
import html
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import secrets
import shutil
from urllib.parse import quote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
LOCAL = ROOT.parent / 'gacha-materiais/IOS_TESTE_PESSOAL'


def handler(files, token, public_url, qr):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, format, *args):
            # Nao registra enderecos de aparelhos ou tokens de sessao.
            pass

        def do_GET(self):
            prefix = '/' + token + '/'
            path = urlsplit(self.path).path
            if not path.startswith(prefix):
                self.send_error(404)
                return
            name = path[len(prefix):]
            if name in ('', 'index.html'):
                install = 'altstore://install?url=' + quote(public_url + 'GachaTeste.ipa', safe='')
                content = ('<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">'
                    '<meta charset="utf-8"><title>Gacha no iPhone</title><style>'
                    'body{font:20px system-ui;max-width:650px;margin:35px auto;padding:20px}'
                    'a{display:block;margin:20px 0;padding:18px;background:#173456;color:white;'
                    'border-radius:12px;text-align:center;text-decoration:none}img{width:280px;background:white}'
                    '</style><h1>Gacha no iPhone</h1>'
                    '<p>No iPhone, abra esta pagina no Safari. O PC e o iPhone devem estar na mesma rede.</p>'
                    '<img alt="Escaneie no iPhone" src="qr.svg">'
                    '<p>' + html.escape(public_url) + '</p>'
                    '<a href="' + html.escape(install, quote=True) + '">1. Instalar jogo pelo AltStore</a>'
                    '<a href="GachaTeste.ipa" download>Alternativa: baixar instalador do jogo</a>'
                    '<a href="GachaResources.zip" download>2. Baixar artes e sons (953 MiB)</a>'
                    '<p>Depois de instalar, abra Gacha Teste e escolha Importar recursos do jogo.</p>'
                    '<p>Se usar o download alternativo, selecione GachaTeste.ipa no botao + do AltStore.</p>').encode()
                self.send_response(200); self.send_header('Content-Type', 'text/html; charset=utf-8')
                self.send_header('Content-Length', str(len(content))); self.end_headers()
                self.wfile.write(content)
                return
            if name == 'qr.svg' and qr:
                content = qr.read_bytes()
                self.send_response(200); self.send_header('Content-Type', 'image/svg+xml')
                self.send_header('Content-Length', str(len(content))); self.end_headers()
                self.wfile.write(content)
                return
            source = files.get(name)
            if source is None or not source.is_file():
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header('Content-Type', 'application/octet-stream')
            self.send_header('Content-Disposition', 'attachment; filename="' + name + '"')
            self.send_header('Content-Length', str(source.stat().st_size))
            self.end_headers()
            print('Transferencia iniciada:', name, flush=True)
            try:
                with source.open('rb') as stream:
                    shutil.copyfileobj(stream, self.wfile, 256 * 1024)
                print('Transferencia concluida:', name, flush=True)
            except (BrokenPipeError, ConnectionResetError):
                print('Transferencia interrompida:', name, flush=True)
    return Handler


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', required=True, help='IPv4 do PC na rede do iPhone')
    parser.add_argument('--port', type=int, default=8768)
    parser.add_argument('--qr-libs', type=Path)
    args = parser.parse_args()
    token = secrets.token_urlsafe(9)
    url = 'http://' + args.host + ':' + str(args.port) + '/' + token + '/'
    state_dir = ROOT / 'tmp/mobile-ios/share'
    state_dir.mkdir(parents=True, exist_ok=True)
    qr = None
    if args.qr_libs:
        import sys
        sys.path.insert(0, str(args.qr_libs.resolve()))
        import qrcode
        import qrcode.image.svg
        qr = state_dir / 'qr.svg'
        qrcode.make(url, image_factory=qrcode.image.svg.SvgPathImage, border=4).save(qr)
    files = {name: LOCAL / name for name in ('GachaTeste.ipa', 'GachaResources.zip')}
    if not all(p.is_file() for p in files.values()):
        raise FileNotFoundError('IPA ou pacote de recursos ausente')
    server = ThreadingHTTPServer((args.host, args.port), handler(files, token, url, qr))
    (state_dir / 'state.json').write_text(json.dumps({'url': url, 'port': args.port}) + '\n', encoding='utf-8')
    print('Pagina para o iPhone:', url, flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
