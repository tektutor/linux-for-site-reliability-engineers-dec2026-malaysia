#!/usr/bin/env bash
# baseline.sh: capture N seconds of system metrics (default 300)
D=${1:-300}; I=5; C=$((D / I))
DIR=~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-$(date +%Y%m%d-%H%M)
mkdir -p "$DIR"
{ uname -a; nproc; free -m; uptime; } > "$DIR/system.txt"
vmstat -w $I $C          > "$DIR/vmstat.txt" &
mpstat -P ALL $I $C      > "$DIR/mpstat.txt" &
pidstat -u -w $I $C      > "$DIR/pidstat.txt" &
iostat -xz $I $C         > "$DIR/iostat.txt" &
sar -n DEV,TCP,ETCP $I $C > "$DIR/sar-net.txt" &
for f in cpu memory io; do
  ( for n in $(seq $C); do date +%T; cat /proc/pressure/$f; sleep $I; done ) > "$DIR/psi-$f.txt" &
done
wait
echo "baseline saved in $DIR"
