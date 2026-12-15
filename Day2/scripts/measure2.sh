#!/usr/bin/env bash
# measure2.sh: N requests, average per stage and total
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -w ' total=%{time_total}\n' http://127.0.0.1:8081/
done | paste -d' ' - - | tr '=' ' ' | sed 's/ms//g' | awk '{c+=$2; b+=$4; t+=$6*1000; n++}
  END {printf "requests=%d catalog_avg=%.0fms backend_avg=%.0fms total_avg=%.0fms\n", n, c/n, b/n, t/n}'
