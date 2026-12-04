"""Local Windows voice bridge. Run from Windows with py nova_server.py."""
import base64
import json
import os
import subprocess
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent
PORT = 8000
SCRIPT = r'''
$ErrorActionPreference = 'Stop'
[Console]::InputEncoding = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.Speech
$text = [Console]::In.ReadToEnd()
$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
try { $voice.Volume = 100; $voice.Rate = -1; $voice.Speak($text) } finally { $voice.Dispose() }
'''
COMMAND = ['powershell.exe', '-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', base64.b64encode(SCRIPT.encode('utf-16le')).decode('ascii')]

class Speaker:
    def __init__(self):
        self.lock = threading.Lock()
        self.current = None
        self.latest = {}

    def _stop(self):
        if self.current and self.current[2].poll() is None:
            self.current[2].terminate()
        self.current = None

    def cancel(self, client, seq):
        with self.lock:
            if seq < self.latest.get(client, -1):
                return
            self.latest[client] = seq
            if self.current and self.current[0] == client:
                self._stop()

    def speak(self, client, seq, message):
        with self.lock:
            if seq <= self.latest.get(client, -1):
                return 'cancelled'
            self.latest[client] = seq
            self._stop()
            proc = subprocess.Popen(COMMAND, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
            self.current = (client, seq, proc)
        try:
            _, err = proc.communicate(message.encode('utf-8'), timeout=120)
            if proc.returncode != 0:
                with self.lock:
                    if not self.current or self.current[2] is not proc:
                        return 'cancelled'
                raise RuntimeError(err.decode('utf-8', errors='replace')[:300] or 'Windows speech failed')
            return 'done'
        except subprocess.TimeoutExpired:
            proc.kill(); proc.communicate()
            raise RuntimeError('Voice timeout')
        finally:
            with self.lock:
                if self.current and self.current[2] is proc:
                    self.current = None

speaker = Speaker()

class Handler(SimpleHTTPRequestHandler):
    def allowed(self):
        hosts = {f'localhost:{PORT}', f'127.0.0.1:{PORT}'}
        return self.headers.get('Host') in hosts and self.headers.get('Origin') == 'http://' + self.headers.get('Host', '') and self.headers.get('Sec-Fetch-Site', 'same-origin') == 'same-origin'

    def respond(self, status, data):
        payload = json.dumps(data, ensure_ascii=False).encode('utf-8')
        self.send_response(status); self.send_header('Content-Type', 'application/json; charset=utf-8'); self.send_header('Cache-Control', 'no-store'); self.send_header('Content-Length', str(len(payload))); self.end_headers()
        try: self.wfile.write(payload)
        except (BrokenPipeError, ConnectionResetError): pass

    def do_GET(self):
        url = urlsplit(self.path)
        if url.path == '/api/nova-local/status':
            return self.respond(200, {'windowsVoice': os.name == 'nt'})
        # Match the public URLs of the D server in the local preview. Redirect
        # to the /public/ path so relative assets and navigation stay consistent.
        public_routes = {'/', '/museum-world.html', '/museum-plan.html',
                         '/future-2045.html', '/data-detective.html',
                         '/archives.html', '/shared-detective.html',
                         '/sport-lab/', '/sport-lab/index.html'}
        if url.path in public_routes or url.path.startswith(('/css/', '/js/', '/assets/')):
            path = '/museum-world.html' if url.path == '/' else url.path
            destination = '/public' + path + (('?' + url.query) if url.query else '')
            self.send_response(302)
            self.send_header('Location', destination)
            self.send_header('Content-Length', '0')
            self.end_headers()
            return
        return super().do_GET()

    def do_POST(self):
        path = urlsplit(self.path).path
        if path not in ('/api/nova-local/speak', '/api/nova-local/cancel'):
            return self.respond(404, {'error': 'Unknown endpoint'})
        if not self.allowed(): return self.respond(403, {'error': 'Local same-origin requests only'})
        try:
            n = int(self.headers.get('Content-Length', '0'))
            if not 0 < n <= 12000 or self.headers.get_content_type() != 'application/json': raise ValueError()
            data = json.loads(self.rfile.read(n)); client, seq = data['client'], data['seq']
            if not isinstance(client, str) or not 1 <= len(client) <= 100 or type(seq) is not int or not 0 <= seq < 10**12: raise ValueError()
            if path.endswith('/cancel'):
                speaker.cancel(client, seq); return self.respond(200, {'status': 'cancelled'})
            message = data['text']
            if not isinstance(message, str) or not 1 <= len(message) <= 2000: raise ValueError()
        except (ValueError, KeyError, TypeError, UnicodeError): return self.respond(400, {'error': 'Invalid voice request'})
        if os.name != 'nt': return self.respond(503, {'error': 'Windows voice unavailable'})
        try: return self.respond(200, {'status': speaker.speak(client, seq, message)})
        except (RuntimeError, OSError) as exc: return self.respond(503, {'error': str(exc)})

if __name__ == '__main__':
    with ThreadingHTTPServer(('127.0.0.1', PORT), partial(Handler, directory=str(ROOT))) as server:
        print('HUMANITY 2046 - http://localhost:8000/public/museum-world.html?renderer=software', flush=True)
        print('Voix Windows locale active' if os.name == 'nt' else 'Voix Windows indisponible sur ce systeme', flush=True)
        try: server.serve_forever()
        except KeyboardInterrupt: pass
        finally:
            with speaker.lock: speaker._stop()
