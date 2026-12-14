#!/usr/bin/env bash
# first60.sh: collect the first-60-seconds evidence into one file
OUT=~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/first60-$(date +%Y%m%d-%H%M%S).txt
{
  echo "### host: $(hostname)  time: $(date -Is)"
  for c in "uptime" "sudo dmesg -T | tail -20" "vmstat 1 5" "mpstat -P ALL 1 1" \
           "pidstat 1 1" "iostat -xz 1 2" "free -m" "sar -n DEV 1 1" \
           "sar -n TCP,ETCP 1 1" "top -b -n 1 | head -20"; do
    echo; echo "### $c"; eval "$c" 2>&1
  done
} > "$OUT"
echo "saved $OUT"
