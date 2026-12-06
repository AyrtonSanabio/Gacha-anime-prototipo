"""Consulta somente o Gacha no iPhone pareado; nao coleta contas ou identificadores."""
from contextlib import ExitStack
import json
from pathlib import Path
import plistlib
import socket
import ssl
import struct
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def read(sock, size):
    if not 0 <= size <= 32 * 1024 * 1024:
        raise ValueError('Resposta do aparelho fora do limite')
    result = bytearray()
    while len(result) < size:
        block = sock.recv(size - len(result))
        if not block:
            raise ConnectionError('Conexao com o iPhone encerrada')
        result.extend(block)
    return bytes(result)


def mux(message):
    sock = socket.create_connection(('127.0.0.1', 27015), timeout=10)
    body = plistlib.dumps(dict(message, ProgName='GachaDiagnostics',
                              ClientVersionString='GachaLocalTest', kLibUSBMuxVersion=3))
    sock.sendall(struct.pack('<IIII', len(body) + 16, 1, 8, 1) + body)
    size, _, _, _ = struct.unpack('<IIII', read(sock, 16))
    return sock, plistlib.loads(read(sock, size - 16))


def send(sock, message):
    body = plistlib.dumps(message)
    sock.sendall(struct.pack('>I', len(body)) + body)


def receive(sock):
    return plistlib.loads(read(sock, struct.unpack('>I', read(sock, 4))[0]))


def rpc(sock, message):
    send(sock, message)
    return receive(sock)


class Device:
    def __enter__(self):
        self.stack = ExitStack()
        try:
            sock, response = mux({'MessageType': 'ListDevices'})
            sock.close()
            devices = [d for d in response.get('DeviceList', [])
                       if d.get('Properties', {}).get('ConnectionType') == 'USB']
            if len(devices) != 1:
                raise RuntimeError('Conecte somente o iPhone usado no teste por USB')
            self.device = devices[0]
            sock, response = mux({'MessageType': 'ReadPairRecord',
                                 'PairRecordID': self.device['Properties']['SerialNumber']})
            sock.close()
            pair = plistlib.loads(response['PairRecordData'])
            temporary_root = ROOT.parent / 'gacha-materiais/IOS_TESTE_PESSOAL/privado/sessoes'
            temporary_root.mkdir(parents=True, exist_ok=True)
            temporary = Path(self.stack.enter_context(tempfile.TemporaryDirectory(dir=temporary_root))).resolve()
            if not temporary.is_relative_to(temporary_root.resolve()):
                raise ValueError('Destino temporario inesperado')
            certificate, key = temporary / 'host.pem', temporary / 'host-key.pem'
            certificate.write_bytes(pair['HostCertificate'])
            key.write_bytes(pair['HostPrivateKey'])
            self.context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
            self.context.check_hostname = False
            self.context.verify_mode = ssl.CERT_NONE
            self.context.set_ciphers('DEFAULT:@SECLEVEL=0')
            self.context.load_cert_chain(certificate, key)
            self.expected = ssl.PEM_cert_to_DER_cert(pair['DeviceCertificate'].decode())
            self.lockdown = self.connect(62078)
            response = rpc(self.lockdown, {'Label': 'GachaDiagnostics', 'Request': 'StartSession',
                                          'HostID': pair['HostID'], 'SystemBUID': pair['SystemBUID']})
            if response.get('Error'):
                raise RuntimeError('StartSession: ' + response['Error'])
            self.session = response['SessionID']
            if response.get('EnableSessionSSL'):
                self.lockdown = self.secure(self.lockdown)
            return self
        except Exception:
            self.stack.close()
            raise

    def __exit__(self, *error):
        try:
            rpc(self.lockdown, {'Label': 'GachaDiagnostics', 'Request': 'StopSession', 'SessionID': self.session})
        except (OSError, ConnectionError):
            pass
        finally:
            self.stack.close()

    def secure(self, sock):
        wrapped = self.context.wrap_socket(sock)
        self.stack.callback(wrapped.close)
        if wrapped.getpeercert(binary_form=True) != self.expected:
            raise RuntimeError('Certificado diferente do pareamento aprovado')
        return wrapped

    def connect(self, port):
        sock, response = mux({'MessageType': 'Connect', 'DeviceID': self.device['DeviceID'],
                              'PortNumber': socket.htons(port)})
        self.stack.callback(sock.close)
        if response.get('Number') != 0:
            raise RuntimeError('Servico USB indisponivel')
        return sock

    def service(self, name):
        response = rpc(self.lockdown, {'Label': 'GachaDiagnostics', 'Request': 'StartService', 'Service': name})
        if response.get('Error'):
            raise RuntimeError(name + ': ' + response['Error'])
        sock = self.connect(response['Port'])
        return self.secure(sock) if response.get('EnableServiceSSL') else sock

    def game(self):
        sock = self.service('com.apple.mobile.installation_proxy')
        send(sock, {'Command': 'Browse', 'ClientOptions': {'ApplicationType': 'User',
                    'ReturnAttributes': ['CFBundleIdentifier', 'CFBundleDisplayName', 'CFBundleName']}})
        result = None
        while True:
            response = receive(sock)
            if response.get('Error'):
                raise RuntimeError(response['Error'])
            for app in response.get('CurrentList', []):
                name = app.get('CFBundleDisplayName', app.get('CFBundleName', ''))
                if 'gachateste' in app.get('CFBundleIdentifier', '').lower() or name == 'Gacha Teste':
                    result = app['CFBundleIdentifier']
            if response.get('Status') == 'Complete':
                break
        sock.close()
        if not result:
            raise RuntimeError('Gacha Teste nao encontrado instalado')
        return result

    def documents(self):
        sock = self.service('com.apple.mobile.house_arrest')
        response = rpc(sock, {'Command': 'VendDocuments', 'Identifier': self.game()})
        if response.get('Error'):
            raise RuntimeError('Documentos: ' + response['Error'])
        return AFC(sock)


class AFC:
    def __init__(self, sock):
        self.sock, self.packet = sock, 0

    def command(self, operation, data=b'', trailer=b''):
        self.packet += 1
        self.sock.sendall(struct.pack('<8sQQQQ', b'CFA6LPAA', 40 + len(data) + len(trailer),
                                     40 + len(data), self.packet, operation) + data + trailer)
        magic, size, _, packet, operation = struct.unpack('<8sQQQQ', read(self.sock, 40))
        if magic != b'CFA6LPAA' or packet != self.packet or size < 40:
            raise RuntimeError('Resposta AFC invalida')
        payload = read(self.sock, size - 40)
        if operation == 1:
            status = struct.unpack('<Q', payload)[0]
            if status:
                raise FileNotFoundError('AFC status ' + str(status))
        return operation, payload

    def read_file(self, name, limit=2 * 1024 * 1024):
        _, payload = self.command(13, struct.pack('<Q', 1) + name.encode() + b'\0')
        handle = struct.unpack('<Q', payload)[0]
        result = bytearray()
        try:
            while len(result) < limit:
                operation, block = self.command(15, struct.pack('<QQ', handle, min(65536, limit - len(result))))
                if operation == 1 or not block:
                    break
                result.extend(block)
        finally:
            self.command(20, struct.pack('<Q', handle))
        return bytes(result)

    def write_file(self, name, contents):
        if not name.startswith('Documents/src/') or '..' in name.split('/') or '\\' in name:
            raise ValueError('Escrita de diagnostico restrita a Documents/src')
        _, payload = self.command(13, struct.pack('<Q', 3) + name.encode() + b'\0')
        handle = struct.unpack('<Q', payload)[0]
        try:
            for offset in range(0, len(contents), 65536):
                self.command(16, struct.pack('<Q', handle), contents[offset:offset + 65536])
        finally:
            self.command(20, struct.pack('<Q', handle))


def main():
    with Device() as device:
        mode = rpc(device.lockdown, {'Label': 'GachaDiagnostics', 'Request': 'GetValue',
                   'Domain': 'com.apple.security.mac.amfi', 'Key': 'DeveloperModeStatus'})
        print('Modo Desenvolvedor:', mode.get('Value', mode.get('Error')))
        afc = device.documents()
        for name in ('Documents/gacha_native_boot.txt',
                     'Documents/gacha_boot.txt', 'gacha_boot.txt',
                     'Documents/gacha_log.txt', 'gacha_log.txt',
                     'Documents/res/gacha-resources.json', 'res/gacha-resources.json'):
            try:
                data = afc.read_file(name)
            except FileNotFoundError:
                print(name + ': ausente')
                continue
            if name.endswith('.json'):
                metadata = json.loads(data)
                print(name + ': ' + str(metadata.get('file_count')) + ' recursos instalados')
            else:
                destination = ROOT / 'tmp/mobile-ios' / ('iphone-' + Path(name).name)
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(data)
                print(name + ':\n' + data.decode('utf-8', errors='replace')[-6000:])


if __name__ == '__main__':
    main()
