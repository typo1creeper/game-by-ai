#!/usr/bin/env python3
"""Serve the exported Web build for local testing / live preview.

Usage:  python3 tools/serve_web.py [port] [directory]
Default: port 8080, directory build/web
"""
import http.server
import os
import socketserver
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
DIR = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "build", "web")


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIR, **kwargs)

    def end_headers(self):
        # Cross-origin isolation (harmless for single-threaded builds, required for threaded).
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def guess_type(self, path):
        if path.endswith(".wasm"):
            return "application/wasm"
        if path.endswith(".js"):
            return "application/javascript"
        if path.endswith(".pck"):
            return "application/octet-stream"
        return super().guess_type(path)

    def log_message(self, fmt, *args):
        sys.stdout.write("[%s] %s\n" % (self.log_date_time_string(), fmt % args))
        sys.stdout.flush()


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


if __name__ == "__main__":
    os.makedirs(DIR, exist_ok=True)
    with ThreadingServer(("0.0.0.0", PORT), Handler) as httpd:
        print(f"Serving {os.path.abspath(DIR)} on http://0.0.0.0:{PORT}")
        httpd.serve_forever()
