#!/usr/bin/env bash
# lab-check.sh : checks that this Ubuntu VM is ready for the
# "Linux for Site Reliability Engineers" course.
# Run it with: sudo bash ~/linux-for-site-reliability-engineers-dec2026-malaysia/scripts/lab-check.sh

if [ "$(id -u)" -ne 0 ]; then
   echo "Please run this script with sudo: sudo bash $0"
   exit 1
fi

PASS=0; FAIL=0; WARN=0
ok()   { echo "[ OK ] $1"; PASS=$((PASS+1)); }
bad()  { echo "[FAIL] $1"; FAIL=$((FAIL+1)); }
warn() { echo "[WARN] $1"; WARN=$((WARN+1)); }

echo "================ System details ================"
. /etc/os-release
MEM_MB=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
DISK_GB=$(df -Pk / | awk 'NR==2 {print int($2/1048576)}')
CPUS=$(nproc)
echo "OS       : $PRETTY_NAME"
echo "Kernel   : $(uname -r)"
echo "CPU arch : $(uname -m)"
echo "CPUs     : $CPUS"
echo "RAM      : $MEM_MB MB"
echo "Disk (/) : $DISK_GB GB"
echo

echo "================ Hardware given to the VM ================"
if   [ "$MEM_MB" -ge 7500 ]; then ok   "RAM is 8 GB or more (recommended)"
elif [ "$MEM_MB" -ge 3500 ]; then warn "RAM is about 4 GB (minimum). 8 GB is better."
else                              bad  "RAM is below 4 GB. Give the VM at least 4 GB."
fi
if   [ "$CPUS" -ge 4 ]; then ok   "CPUs: $CPUS (recommended)"
elif [ "$CPUS" -ge 2 ]; then warn "CPUs: $CPUS (minimum). 4 is better."
else                         bad  "Only 1 CPU. Give the VM at least 2 CPUs."
fi
if   [ "$DISK_GB" -ge 90 ]; then ok   "Disk: $DISK_GB GB (100 GB recommended size)"
elif [ "$DISK_GB" -ge 45 ]; then warn "Disk: $DISK_GB GB (meets the 50 GB minimum). 100 GB is better."
else                             bad  "Disk: $DISK_GB GB. The minimum is 50 GB."
fi
echo

echo "================ Lab commands ================"
for c in ps top htop pidstat vmstat mpstat sar iostat lsof journalctl dmesg \
         ss ip nstat tc dig stress-ng fio strace gdb gcc trace-cmd blktrace bpftrace bpftool docker; do
  if command -v "$c" >/dev/null 2>&1; then ok "$c found"; else bad "$c is missing"; fi
done
if perf --version >/dev/null 2>&1; then
   ok "perf works ($(perf --version))"
else
   bad "perf does not run. Install: sudo apt install -y linux-tools-\$(uname -r)"
fi
echo

echo "================ Kernel features ================"
[ -f /sys/fs/cgroup/cgroup.controllers ] && ok "cgroup v2 is active" || bad "cgroup v2 not found"
[ -r /proc/pressure/cpu ] && ok "Pressure Stall Information (PSI) is available" || bad "PSI is not available"
if grep -qw function_graph /sys/kernel/tracing/available_tracers 2>/dev/null; then
   ok "ftrace is available (function_graph tracer found)"
else
   bad "ftrace not found at /sys/kernel/tracing"
fi
if modprobe sch_netem 2>/dev/null; then
   ok "netem is available (network delay and packet loss labs)"
else
   bad "netem module missing. Install: sudo apt install -y linux-modules-extra-\$(uname -r)"
fi
if [ -n "$(swapon --noheadings 2>/dev/null)" ]; then
   ok "Swap is active (memory labs)"
else
   warn "No swap is active. The swap part of Module 5 needs it. See Step 14.7 of the Lab Setup Guide."
fi
if timeout 60 bpftrace -e 'BEGIN { printf("hello\n"); exit(); }' >/dev/null 2>&1; then
   ok "bpftrace can load a BPF program"
else
   bad "bpftrace failed to run a test program"
fi
if perf stat -e task-clock -- sleep 0.2 >/dev/null 2>&1; then
   ok "perf software events work"
else
   bad "perf software events failed"
fi
if perf record -F 99 -g -o /tmp/lab-check-perf.data -- sleep 1 >/dev/null 2>&1; then
   ok "perf record with call graphs works"
else
   bad "perf record failed"
fi
rm -f /tmp/lab-check-perf.data
HW=$(perf stat -x, -e cycles,instructions -- sleep 0.2 2>&1)
if echo "$HW" | grep -Eq '^[0-9]+,[^,]*,[^,]*cycles'; then
   ok "Hardware performance counters are available"
else
   warn "Hardware counters (cycles, instructions) are NOT available in this VM."
   echo "        This is normal for VirtualBox and UTM. See Section 2 of the Lab Setup Guide."
fi
echo

echo "================ Services and network ================"
systemctl is-enabled sysstat >/dev/null 2>&1 && ok "sysstat data collection is enabled" || warn "sysstat is not enabled"
systemctl is-active docker >/dev/null 2>&1 && ok "docker service is running" || bad "docker service is not running"
getent hosts ubuntu.com >/dev/null 2>&1 && ok "DNS works" || bad "DNS lookup for ubuntu.com failed"
if timeout 120 docker run --rm hello-world >/dev/null 2>&1; then
  ok "docker can pull and run a container"
else
   warn "docker could not run hello-world (check internet or proxy)"
fi
echo

echo "================ Internet access needed for the course ================"
if [ "$(uname -m)" = "aarch64" ]; then UBU="http://ports.ubuntu.com/ubuntu-ports/"; else UBU="http://archive.ubuntu.com/ubuntu/"; fi
if command -v curl >/dev/null 2>&1; then
   for url in "$UBU" \
              http://security.ubuntu.com/ubuntu/ \
              https://debuginfod.ubuntu.com/ \
              https://api.snapcraft.io/ \
              https://registry-1.docker.io/v2/ \
              https://github.com/ \
              https://raw.githubusercontent.com/ \
              https://pypi.org/simple/; do
     code=$(curl -s -o /dev/null --max-time 15 -w '%{http_code}' "$url")
     if [ "$code" != "000" ]; then ok "Can reach $url"; else bad "Cannot reach $url (firewall, proxy or VPN?)"; fi
   done
else
   bad "curl is missing. Install it: sudo apt install -y curl"
fi
echo

echo "================ Result ================"
echo "OK: $PASS    WARN: $WARN   FAIL: $FAIL"
if [ "$FAIL" -eq 0 ]; then
   echo "Your VM is READY for the course."
else
   echo "Please fix the FAIL lines, or send this output to your trainer."
fi
