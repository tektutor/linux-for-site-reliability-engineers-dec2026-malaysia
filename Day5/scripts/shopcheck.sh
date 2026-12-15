#!/usr/bin/env bash
# shopcheck.sh: N requests, average per stage and total
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -w ' total=%{time_total}\n' http://127.0.0.1:8090/
done | paste -d' ' - - | tr '=' ' ' | sed 's/ms//g' | awk '{c+=$2; k+=$4; b+=$6; t+=$8*1000; n++}
  END {printf "requests=%d cpu=%.0fms catalog=%.0fms backend=%.0fms total=%.0fms\n", n, c/n, k/n, b/n, t/n}' | sed "s/^/$(date +%T) /"
