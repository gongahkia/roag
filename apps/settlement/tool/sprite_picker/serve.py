import argparse
import functools
import json
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[4]
parser = argparse.ArgumentParser()
parser.add_argument('--port', type=int, default=37614)
parser.add_argument('--out', type=Path, default=Path('/tmp/roag-sprite-picker-round-02'))
parser.add_argument('--selection', type=Path)
args = parser.parse_args()
summary = json.loads((args.out / 'dist/summary.json').read_text())
round_number = summary.get('round', 2)
args.selection = args.selection or ROOT / f'docs/world-builder/sprite-selections/round-{round_number:02d}.json'
previous_files = {ROOT / f'docs/world-builder/sprite-selections/round-{i:02d}.json' for i in range(1, round_number)}
if args.selection.resolve() in previous_files:
    parser.error('Previous accepted rounds cannot be used as the new shortlist.')
args.selection.parent.mkdir(parents=True, exist_ok=True)
valid_ids = {row['id'] for row in json.loads((args.out / 'dist/sprites.json').read_text())}
lock = threading.Lock()


class Handler(SimpleHTTPRequestHandler):
    def send_json(self, value):
        content = (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()
        self.send_response(200)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(content)))
        self.end_headers()
        self.wfile.write(content)

    def do_GET(self):
        if urlsplit(self.path).path != '/api/shortlist':
            return super().do_GET()
        with lock:
            try:
                selected = json.loads(args.selection.read_text()) if args.selection.exists() else []
            except (OSError, ValueError):
                return self.send_error(500, 'Could not read shortlist')
        self.send_json(selected)

    def do_PUT(self):
        if self.path != '/api/shortlist':
            return self.send_error(404)
        if self.headers.get('Origin') not in (
            f'http://127.0.0.1:{self.server.server_port}',
            f'http://localhost:{self.server.server_port}',
        ) or self.headers.get_content_type() != 'application/json':
            return self.send_error(403)
        try:
            length = int(self.headers.get('Content-Length', '0'))
            if not 2 <= length <= 1_000_000:
                raise ValueError
            rows = json.loads(self.rfile.read(length))
            if not isinstance(rows, list) or len(rows) > len(valid_ids):
                raise ValueError
            if any(not isinstance(row, str) or row not in valid_ids for row in rows):
                raise ValueError
            if len(rows) != len(set(rows)):
                raise ValueError
        except (TypeError, ValueError):
            return self.send_error(400, 'Invalid sprite IDs')
        with lock:
            try:
                pending = args.selection.with_suffix('.tmp')
                pending.write_text(json.dumps(rows, indent=2) + '\n')
                pending.replace(args.selection)
            except OSError:
                return self.send_error(500, 'Could not save shortlist')
        self.send_json(rows)


with ThreadingHTTPServer(('127.0.0.1', args.port), functools.partial(Handler, directory=args.out / 'dist')) as server:
    print(f'http://127.0.0.1:{server.server_port}/', flush=True)
    server.serve_forever()
