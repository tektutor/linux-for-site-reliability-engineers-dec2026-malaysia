#!/usr/bin/env python3
# shop.py: capstone service. Per request: CPU work, 32 catalog reads, one backend call.
import hashlib, http.server, socketserver, os, random, time, urllib.request
CATALOG = os.path.expanduser('~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat')
BACKEND = 'http://10.10.0.2:9090/item.bin'
fd = os.open(CATALOG, os.O_RDONLY)
blocks = os.fstat(fd).st_size // 4096
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t0 = time.perf_counter()
        d = b'cart'
        for _ in range(20000):
            d = hashlib.sha256(d).digest()
        t1 = time.perf_counter()
        for _ in range(32):
            os.pread(fd, 4096, random.randrange(blocks) * 4096)
        t2 = time.perf_counter()
        urllib.request.urlopen(BACKEND, timeout=10).read()
        t3 = time.perf_counter()
        body = f"cpu={1000*(t1-t0):.1f}ms catalog={1000*(t2-t1):.1f}ms backend={1000*(t3-t2):.1f}ms\n".encode()
        self.send_response(200); self.send_header('Content-Length', str(len(body)))
        self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('127.0.0.1', 8090), H) as s:
    s.serve_forever()
