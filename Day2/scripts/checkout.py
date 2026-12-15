#!/usr/bin/env python3
# checkout.py: 64 random catalog reads + 1 backend call per request; reports time per stage
import http.server, socketserver, os, random, time, urllib.request
CATALOG = os.path.expanduser('~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat')
BACKEND = 'http://10.10.0.2:9090/item.bin'
fd = os.open(CATALOG, os.O_RDONLY)
blocks = os.fstat(fd).st_size // 4096
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t0 = time.perf_counter()
        for _ in range(64):
            os.pread(fd, 4096, random.randrange(blocks) * 4096)
        t1 = time.perf_counter()
        urllib.request.urlopen(BACKEND, timeout=10).read()
        t2 = time.perf_counter()
        body = f"catalog={1000*(t1-t0):.1f}ms backend={1000*(t2-t1):.1f}ms\n".encode()
        self.send_response(200); self.send_header('Content-Length', str(len(body)))
        self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('127.0.0.1', 8081), H) as s:
    s.serve_forever()
