# offcpu.awk: off-CPU time by state for one PID, from 'trace-cmd report' output
# usage: trace-cmd report -i FILE | awk -v P=<pid> -f /root/offcpu.awk
/sched_switch:/ {
  for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+:$/) { ts = $i + 0; break }
  split($0, h, " ==> ")
  n = split(h[1], a, ":"); split(a[n], x, " "); prev = x[1]; state = x[3]
  n = split(h[2], b, ":"); split(b[n], y, " "); nxt = y[1]
  if (prev == P) { off = ts; st = state }
  if (nxt == P && off) { t[st] += ts - off; c[st]++; off = 0 }
}
END { for (s in t) printf "state %-3s count %6d  total %9.1f ms  avg %8.2f ms\n", s, c[s], t[s]*1000, t[s]*1000/c[s] }
