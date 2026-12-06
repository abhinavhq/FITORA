"""Run the real Flutter UI locally. The backend Swagger page is a separate tool."""
import argparse
import functools
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import subprocess
import webbrowser

ROOT = Path(__file__).resolve().parents[1]

def main():
    parser = argparse.ArgumentParser(description='Open the FITORA Flutter guest workspace')
    parser.add_argument('--port', type=int, default=5173)
    parser.add_argument('--no-open', action='store_true')
    parser.add_argument('--rebuild', action='store_true')
    args = parser.parse_args()
    output = ROOT / 'mobile' / 'build' / 'web'
    if args.rebuild or not (output / 'index.html').exists():
        flutter = ROOT / '.tooling' / 'flutter' / 'bin' / 'flutter.bat'
        command = str(flutter) if flutter.exists() else 'flutter'
        print('Building the Flutter interface. This can take a few minutes.', flush=True)
        subprocess.run([command, 'build', 'web', '--release', '--no-wasm-dry-run'], cwd=ROOT / 'mobile', check=True)
    class PreviewHandler(SimpleHTTPRequestHandler):
        def end_headers(self):
            self.send_header('Cache-Control', 'no-store')
            super().end_headers()
    handler = functools.partial(PreviewHandler, directory=str(output))
    try:
        server = ThreadingHTTPServer(('127.0.0.1', args.port), handler)
    except OSError:
        raise SystemExit(f'Port {args.port} is unavailable. Try --port {args.port + 1}.')
    address = f'http://127.0.0.1:{args.port}'
    print(f'FITORA user interface: {address}\nGuest exploration works without credentials. Ctrl+C stops the preview.', flush=True)
    if not args.no_open:
        webbrowser.open(address)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()

if __name__ == '__main__':
    main()
