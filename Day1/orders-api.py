#!/usr/bin/env python3
# orders-api.py: a small HTTP service that does a fixed amount of CPU work per request
import hashlib, http.server, socketserver, time
WORK = 1000000   # tune so one request takes 20-50 ms on an idle VM
class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t = time.perf_counter()
        d = b"order"
        for _ in range(WORK):
            d = hashlib.sha256(d).digest()
        body = f"ok work={time.perf_counter()-t:.3f}s\n".encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass
# single-threaded on purpose: one process, one thread, easy to measure
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("127.0.0.1", 8080), Handler) as s:
    s.serve_forever()
