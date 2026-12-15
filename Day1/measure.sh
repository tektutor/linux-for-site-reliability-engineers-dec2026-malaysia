#!/usr/bin/env bash
# measure.sh: send N requests, print min/avg/max latency in ms
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -o /dev/null -w '%{time_total}\n' http://127.0.0.1:8080/
done | awk '{ms=$1*1000; s+=ms; if(min==""||ms<min)min=ms; if(ms>max)max=ms}
  END {printf "requests=%d min=%.0fms avg=%.0fms max=%.0fms\n", NR, min, s/NR, max}'
