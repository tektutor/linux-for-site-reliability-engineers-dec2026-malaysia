#!/usr/bin/env python3
# fdleak.py: opens a file 5 times a second and never closes it
import time
files = []
while True:
    try:
        files.append(open('/etc/hostname'))
    except OSError as e:
        print('ERROR:', e, flush=True)
        time.sleep(5)
    time.sleep(0.2)
