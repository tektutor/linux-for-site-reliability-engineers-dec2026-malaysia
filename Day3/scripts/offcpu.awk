# offcpu.awk: off-CPU time by state for one PID, from 'trace-cmd report' output
# usage: trace-cmd report -i FILE | awk -v P=<pid> -f /root/offcpu.awk
/sched_switch:/ {
  ts = $3 + 0
  n = split($5, a, ":"); prev = a[n]
  n = split($9, b, ":"); nxt = b[n]
  if (prev == P) { off = ts; st = $7 }
  if (nxt == P && off) { t[st] += ts - off; c[st]++; off = 0 }
}
END { for (s in t) printf "state %-3s count %6d  total %9.1f ms  avg %8.2f ms\n", s, c[s], t[s]*1000, t[s]*1000/c[s] }
