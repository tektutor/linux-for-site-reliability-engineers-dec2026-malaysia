#!/usr/bin/env python3
# leak.py: allocate and touch 100 MiB every 0.2 s until killed
import time
hold = []
while True:
    b = bytearray(10000 << 20)
    b[::16384] = b'x' * len(b[::16384])
    hold.append(b)
    time.sleep(0.2)
