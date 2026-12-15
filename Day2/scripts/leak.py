#!/usr/bin/env python3
# leak.py: allocate and touch 1% of the RAM (Random Access Memory) every 0.5 s until killed
import mmap, time
with open('/proc/meminfo') as f:
    total = int(f.readline().split()[1]) * 1024    # MemTotal, in bytes
step = total // 100                                 # 1% of RAM for each step
page = mmap.PAGESIZE                                # 4096 bytes on the lab VM
hold = []
while True:
    b = bytearray(step)
    b[::page] = b'x' * len(b[::page])               # write one byte in every page
    hold.append(b)
    print(f"held {len(hold) * step >> 20} MiB", flush=True)
    time.sleep(0.5)
