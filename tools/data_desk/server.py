#!/usr/bin/env python3
"""The Data Desk: a local page for reading and editing data/*.csv and locale/*.csv together.
Standard library only. It listens on this computer only.

  python tools/data_desk/server.py [--open] [--port 8765]
"""

import argparse
import json
import subprocess
import sys
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
PUBLIC = HERE / "public"
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))

import desk_core  # noqa: E402
import gd  # noqa: E402

TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8"}


def run_check():
    """The game's own validation, through gd.py check-data."""
    r = subprocess.run([sys.executable, str(HERE.parent / "gd.py"), "check-data"], capture_output=True, text=True,
                       encoding="utf-8", errors="replace", timeout=180)
    for line in r.stdout.splitlines():
        if line.startswith("CHECK "):
            return json.loads(line[len("CHECK "):])
    raise RuntimeError((r.stdout + r.stderr).strip()[-500:] or "no result")


def reload_game(texts_only):
    """Shows the saved changes in a running game. Changed texts appear at once; changed data
    restarts today, as F5 does. Returns what happened, or None with no game running."""
    if not gd.ping(gd.DEFAULT_PORT):
        return None
    reply = gd.send("reload_texts" if texts_only else "reload_data")
    return ("texts" if texts_only else "data") if reply.get("ok") else "failed"


desk = desk_core.Desk(ROOT, run_check, reload_game)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_args):
        pass

    def _allowed(self):
        # Only pages from this tool, so a web page elsewhere can't read or change the files.
        port = self.server.server_address[1]
        hosts = {f"127.0.0.1:{port}", f"localhost:{port}"}
        if self.headers.get("Host") not in hosts:
            return False
        origin = self.headers.get("Origin")
        return origin is None or origin in {f"http://{h}" for h in hosts}

    def _send(self, status, body, content_type):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, status, value):
        self._send(status, json.dumps(value, ensure_ascii=False).encode("utf-8"), "application/json; charset=utf-8")

    def do_GET(self):
        if not self._allowed():
            self._json(403, {"error": "Not allowed."})
            return
        if self.path == "/api/data":
            self._json(200, desk.snapshot())
            return
        name = "index.html" if self.path == "/" else self.path.lstrip("/")
        path = PUBLIC / name
        if "/" in name or "\\" in name or not path.is_file() or path.suffix not in TYPES:
            self._json(404, {"error": "Not found."})
            return
        self._send(200, path.read_bytes(), TYPES[path.suffix])

    def do_POST(self):
        if not self._allowed() or self.headers.get("Content-Type") != "application/json":
            self._json(403, {"error": "Not allowed."})
            return
        try:
            request = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
            edits, hashes = request["edits"], request["hashes"]
            if self.path == "/api/preview":
                self._json(200, {"changes": desk.preview(edits, hashes)})
            elif self.path == "/api/save":
                self._json(200, desk.save(edits, hashes))
            else:
                self._json(404, {"error": "Not found."})
        except desk_core.Conflict as e:
            self._json(409, {"conflict": str(e)})
        except (desk_core.BadEdit, KeyError, ValueError, TypeError) as e:
            self._json(400, {"error": str(e)})


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--open", action="store_true", help="open the page in the browser")
    p.add_argument("--port", type=int, default=8765)
    a = p.parse_args()
    try:
        server = HTTPServer(("127.0.0.1", a.port), Handler)
    except OSError:
        sys.exit(f"Port {a.port} is in use. Is the Data Desk already open? Try http://127.0.0.1:{a.port}/")
    url = f"http://127.0.0.1:{a.port}/"
    print(f"Data Desk: {url}  (Ctrl+C to stop)", flush=True)
    if a.open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
