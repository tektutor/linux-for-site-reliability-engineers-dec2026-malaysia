import socket
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(('127.0.0.1', 7070)); s.listen(100)
keep = []
while True:
    c, _ = s.accept(); keep.append(c)   # bug: never reads, never closes
