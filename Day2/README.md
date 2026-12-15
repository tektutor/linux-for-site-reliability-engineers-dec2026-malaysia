# Day 2: Memory, Storage, Network and Resource Investigation

At the end of Day 2 you can:

- Tell real memory pressure from a full page cache.
- Measure disk latency and queueing.
- Find retransmissions and DNS (Domain Name System: the service that turns host names into IP addresses) delay.
- Use cgroups and Pressure Stall Information (PSI) to see which workload waits for resources.

**Safety note for the memory labs:**

- Ubuntu Desktop runs **systemd-oomd** and the kernel OOM (Out Of Memory: the state when the kernel cannot find free memory) killer.
- systemd-oomd watches memory pressure and swap use per cgroup. It can kill a whole terminal session before the kernel acts.
- So the memory labs run the load as a separate systemd unit. Then oomd or the kernel kills the unit, not your terminal.
- Run `oomctl` to see what oomd watches.

Back to the [course README](../README.md).

## Contents

- [Today's agenda](#todays-agenda)
- [Install the tools for Day 2](#install-the-tools-for-day-2)
- [Module 5: Linux Memory Behaviour](#module-5-linux-memory-behaviour)
  - [Module 5 theory](#module-5-theory)
  - [Lab 5.1: Physical and virtual memory](#lab-51-physical-and-virtual-memory)
  - [Lab 5.2: Page cache](#lab-52-page-cache)
  - [Lab 5.3: Swap, reclaim and memory pressure](#lab-53-swap-reclaim-and-memory-pressure)
  - [Lab 5.4: The OOM killer](#lab-54-the-oom-killer)
- [Module 6: Investigating Linux Resources](#module-6-investigating-linux-resources)
  - [Module 6 theory](#module-6-theory)
  - [Lab 6.1: Reading a process through /proc](#lab-61-reading-a-process-through-proc)
  - [Lab 6.2: Reading the system through /sys](#lab-62-reading-the-system-through-sys)
  - [Lab 6.3: lsof and file descriptors](#lab-63-lsof-and-file-descriptors)
  - [Lab 6.4: journalctl](#lab-64-journalctl)
  - [Lab 6.5: dmesg and kernel messages](#lab-65-dmesg-and-kernel-messages)
  - [Lab 6.6: Hardware and resource statistics](#lab-66-hardware-and-resource-statistics)
- [Module 7: Storage Performance](#module-7-storage-performance)
  - [Module 7 theory](#module-7-theory)
  - [Lab 7.1: Reading iostat](#lab-71-reading-iostat)
  - [Lab 7.2: IOPS and latency with fio](#lab-72-iops-and-latency-with-fio)
  - [Lab 7.3: Queue depth and Little's Law](#lab-73-queue-depth-and-littles-law)
  - [Lab 7.4: Writes, fsync and filesystem behaviour](#lab-74-writes-fsync-and-filesystem-behaviour)
  - [Lab 7.5: Simulating a slow disk and finding block-layer bottlenecks](#lab-75-simulating-a-slow-disk-and-finding-block-layer-bottlenecks)
- [Module 8: Network and Resource Diagnostics](#module-8-network-and-resource-diagnostics)
  - [Module 8 theory](#module-8-theory)
  - [Lab 8.0: Build a small test network](#lab-80-build-a-small-test-network)
  - [Lab 8.1: ip and ss basics](#lab-81-ip-and-ss-basics)
  - [Lab 8.2: TCP connection states](#lab-82-tcp-connection-states)
  - [Lab 8.3: Network latency and retransmissions](#lab-83-network-latency-and-retransmissions)
  - [Lab 8.4: DNS delays](#lab-84-dns-delays)
  - [Lab 8.5: Resource contention with cgroups and PSI](#lab-85-resource-contention-with-cgroups-and-psi)
- [Day 2 Hands-on Investigation: The slow checkout](#day-2-hands-on-investigation-the-slow-checkout)

---

## Today's agenda

- The list below is the order of work for Day 2.
- GitHub shows checkboxes in a README.md file, but you cannot click them here. A README is display only.
- To track progress, use the [Day 2 agenda issue](https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia/issues). In a GitHub Issue the same checkboxes can be ticked, and GitHub shows the progress, for example "6 of 18 tasks".
- Only people with write access to the repository can tick the boxes in that issue. I tick each item when the class finishes it.

- [ ] Install the tools for Day 2
- [ ] **Module 5: Linux Memory Behaviour**
  - [ ] Module 5 theory
  - [ ] Lab 5.1: Physical and virtual memory
  - [ ] Lab 5.2: Page cache
  - [ ] Lab 5.3: Swap, reclaim and memory pressure
  - [ ] Lab 5.4: The OOM (Out Of Memory) killer
- [ ] **Module 6: Investigating Linux Resources**
  - [ ] Module 6 theory
  - [ ] Lab 6.1: Reading a process through /proc
  - [ ] Lab 6.2: Reading the system through /sys
  - [ ] Lab 6.3: lsof and file descriptors
  - [ ] Lab 6.4: journalctl
  - [ ] Lab 6.5: dmesg and kernel messages
  - [ ] Lab 6.6: Hardware and resource statistics
- [ ] **Module 7: Storage Performance**
  - [ ] Module 7 theory
  - [ ] Lab 7.1: Reading iostat
  - [ ] Lab 7.2: IOPS (Input/Output Operations Per Second: how many read and write requests a disk completes each second) and latency with fio
  - [ ] Lab 7.3: Queue depth and Little's Law
  - [ ] Lab 7.4: Writes, fsync and filesystem behaviour
  - [ ] Lab 7.5: Simulating a slow disk and finding block-layer bottlenecks
- [ ] **Module 8: Network and Resource Diagnostics**
  - [ ] Module 8 theory
  - [ ] Lab 8.0: Build a small test network
  - [ ] Lab 8.1: ip and ss basics
  - [ ] Lab 8.2: TCP (Transmission Control Protocol: the network protocol for reliable connections) connection states
  - [ ] Lab 8.3: Network latency and retransmissions
  - [ ] Lab 8.4: DNS (Domain Name System) delays
  - [ ] Lab 8.5: Resource contention with cgroups and PSI (Pressure Stall Information)
- [ ] Day 2 Hands-on Investigation: The slow checkout

---

> **Note:** I use my own Linux user, `jegan`, in the commands and sample outputs. Replace `jegan` with your own Linux user name wherever you see it. Commands that use `$USER` or `$HOME` already use your own user, so you do not need to change them.

---

## Check your machine size

Some labs show a problem only when the machine is busy. A machine with more CPUs (Central Processing Units) and more RAM (Random Access Memory) needs more load before it is busy.

```bash
nproc
free -g | head -2
```

**What this command does:** `nproc` prints the number of CPUs (Central Processing Units). `free -g` prints the memory in GB (gigabytes). Look at the `total` column.

| Machine | `nproc` | `free -g` `total` |
|---------|---------|-------------------|
| Lab VM (Virtual Machine), recommended | 4 | about 7 |
| Lab VM (Virtual Machine), minimum | 2 | about 3 |
| My laptop (trainer) | 24 | about 62 |

- The commands that create CPU (Central Processing Unit) load use `$(nproc)`, for example `stress-ng --cpu $(( $(nproc) * 2 ))`. `$(nproc)` is the number of CPUs (Central Processing Units) of your machine. So the same command creates the right load on the lab VM (Virtual Machine) and on my laptop. You do not need to change these commands.
- The sample outputs come from the 4-CPU lab VM (Virtual Machine). On a machine with more CPUs (Central Processing Units), your numbers are bigger. The pattern is the same.
- The memory labs calculate the load from `MemTotal`, so they also work on any machine. For example, `leak.py` in Lab 5.4 adds 1% of the RAM (Random Access Memory) every 0.5 seconds, so it fills 8 GB and 64 GB in the same time, about 50 seconds.

---

## Install the tools for Day 2

Day 2 adds memory, disk and network tools. It also uses the Day 1 tools, so install those first if you skipped Day 1.

If you built your VM (Virtual Machine: a computer that runs in software on a physical host) with the Lab Setup Guide, these tools are already installed. Run the check in Step 2 to confirm, and install only what is missing.

### Step 1: Install the packages

```bash
sudo apt update
sudo apt install -y sysstat procps lsof util-linux
sudo apt install -y iproute2 iputils-ping bind9-dnsutils iperf3 tcpdump ethtool
sudo apt install -y stress-ng fio blktrace strace curl python3
sudo apt install -y "linux-modules-extra-$(uname -r)"
```

**What this command does:** `sudo apt update` downloads the latest list of packages from the Ubuntu servers. Each `sudo apt install -y` line installs a group of packages. `-y` answers "yes" to the question "Do you want to continue?".

| Package | What it gives you |
|---------|-------------------|
| `sysstat` | `iostat`, `sar -n`, `sar -B`. |
| `procps` | `free`, `vmstat`, `sysctl`, `watch`. |
| `lsof` | Lists open files and sockets of a process (Module 6). |
| `util-linux` | `lsblk`, `findmnt`, `fincore`, `swapon`, `swapoff`, `dmesg`. Ubuntu installs it by default. |
| `iproute2` | `ip`, `ss`, `nstat` and `tc` (Module 8). |
| `iputils-ping` | `ping`. |
| `bind9-dnsutils` | `dig`, for DNS (Domain Name System) lookups. |
| `iperf3` | Measures network throughput between two hosts. If it asks "Start Iperf3 as a daemon automatically?", choose **No**. |
| `tcpdump` | Captures network packets. |
| `ethtool` | Shows network card settings and counters. |
| `stress-ng` | Memory and I/O (Input/Output: reading data from, or writing data to, a disk or the network) load. |
| `fio` | Disk benchmark and load generator (Module 7). |
| `blktrace` | `blktrace` and `blkparse`, trace each disk request in the block layer (Lab 7.5). |
| `strace` | System call tracing. |
| `curl` | HTTP (Hypertext Transfer Protocol: the protocol of web requests) requests (Day 2 investigation). |
| `python3` | Runs the small Python programs in the labs. |
| `linux-modules-extra-$(uname -r)` | Extra kernel modules for your running kernel, including `sch_netem`, which adds network delay and packet loss (Module 8). `$(uname -r)` inserts your kernel version. |

### Step 2: Check that every tool is installed

```bash
for c in free vmstat iostat sar lsof lsblk findmnt fincore swapon ip ss nstat tc ping dig iperf3 tcpdump stress-ng fio blktrace blkparse journalctl systemd-cgtop curl python3; do
  printf '%-18s ' "$c"; command -v "$c" >/dev/null && echo OK || echo MISSING
done
```

| Part | Meaning |
|------|---------|
| `for c in ...; do ... done` | Repeat the commands for each tool name in the list. |
| `printf '%-18s ' "$c"` | Print the tool name, padded to 18 characters, so the results line up. |
| `command -v $c` | Prints the path of the tool if it is installed. Fails if it is not. |
| `>/dev/null` | Hide the path. You only need to know if it worked. |
| `&& echo OK \|\| echo MISSING` | Print `OK` if the tool was found, otherwise `MISSING`. |

**Sample output:**

```text
free               OK
vmstat             OK
iostat             OK
sar                OK
lsof               OK
lsblk              OK
...
```

Every line must say `OK`. If a line says `MISSING`, run the `apt install` line from Step 1 that contains that tool's package again, and read the error message.

### Step 3: Check that netem works

```bash
sudo modprobe sch_netem && echo "netem OK"
```

| Part | Meaning |
|------|---------|
| `modprobe sch_netem` | Load the kernel module that `tc ... netem` needs. |

**Expected output:**

```text
netem OK
```

If it fails after a kernel update, run the `linux-modules-extra` line from Step 1 again.

## Module 5: Linux Memory Behaviour

### Module 5 theory

#### Physical and virtual memory

- **Physical memory** is the RAM (Random Access Memory: the main memory of the computer) in the machine.
- **Virtual memory** is the private address space that the kernel gives to each process.
- Each process sees addresses from 0 to a very large number, as if it had all memory to itself.
- The kernel maps the virtual addresses that a process uses to physical RAM (Random Access Memory), in blocks called **pages** (4 KB on most systems).
- The map is kept in **page tables**.

| Term | Meaning |
|------|---------|
| VSZ (virtual size) | All virtual memory that a process has reserved. Often very large and not important. |
| RSS (resident set size) | The part of the process's memory that is in RAM (Random Access Memory) now. This is the number to watch. |
| Anonymous memory | Memory with no file behind it: heap, stack. It can only go to swap. |
| File-backed memory | Memory that holds the contents of a file. The kernel can free it and read the file again later. |
| Page fault | The process uses an address whose page is not in RAM (Random Access Memory) yet. A minor fault is fixed in memory. A major fault needs a disk read and is much slower. |

- Linux allows processes to reserve more virtual memory than there is RAM (this is called **overcommit**).
- Problems start only when processes use the memory.

#### Page cache

- The **page cache** is RAM (Random Access Memory) that holds file data that was read or written recently.
- The second read of the same file comes from RAM (Random Access Memory), not from disk.
- This is why Linux seems to have "no free memory" after it runs for a while: unused RAM (Random Access Memory) is used as cache.

| Term | Meaning |
|------|---------|
| Clean page | A cached page that matches the file on disk. The kernel can drop it at once. |
| Dirty page | A cached page that was changed and is not written to disk yet. The kernel must write it before it can free it. |
| Writeback | The kernel writing dirty pages to disk in the background. |

- In `free -h`, read the `available` column, not `free`.
- `available` is an estimate of how much memory new work can use, counting cache that the kernel can free.

#### Swap

- **Swap** is disk space that the kernel uses to store anonymous pages when RAM (Random Access Memory) is short.
- Your lab VM (Virtual Machine) has a 4 GB swap file, `/swap.img`.
- Moving pages to swap (swap out) and reading them back (swap in) is thousands of times slower than RAM (Random Access Memory).
- A little swap use is normal.
- Continuous swap in and swap out (`si` (swap in) and `so` (swap out) in `vmstat`) is a sign of memory pressure.
- The setting `vm.swappiness` (default 60) controls how much the kernel prefers to swap anonymous pages over dropping page cache.

#### Memory reclaim

- **Reclaim** is how the kernel frees memory when free memory gets low.
- It drops clean page cache, writes dirty pages, and moves anonymous pages to swap.

| Type | Who does it | Effect on applications |
|------|-------------|------------------------|
| Background reclaim | The `kswapd` kernel thread, when free memory falls below a limit called the low watermark. | Little effect. |
| Direct reclaim | The process that asks for memory must free memory itself before it gets any. | The process is delayed. This shows up as latency. |

#### Memory pressure

- **Memory pressure** is the time that tasks lose because memory is short: waiting in direct reclaim, or waiting for pages to come back from swap or from disk.
- Linux measures it in `/proc/pressure/memory` (PSI, Pressure Stall Information).
- `some avg10=12.00` means that in the last 10 seconds, at least one task waited for memory 12% of the time.
- Memory pressure is a better sign of a memory problem than "used memory", because it measures the delay itself.

#### OOM killer

- When the kernel cannot free enough memory, the **OOM killer** (Out Of Memory killer) chooses one process and kills it with `SIGKILL`.
- It chooses by `oom_score`, which is mostly based on how much memory the process uses.
- You can change the choice with `/proc/PID/oom_score_adj` (-1000 means never kill this process, 1000 means kill this first).

| Type of OOM (Out Of Memory) | Message in the kernel log |
|-------------|---------------------------|
| Whole system out of memory | `Out of memory: Killed process ...` |
| A cgroup reached its memory limit (for example a container or a systemd service with `MemoryMax`) | `Memory cgroup out of memory: Killed process ...` |

- Always check `journalctl -k` or `dmesg` when a process disappears with no error message of its own.

---

**Tools used in this module**

| Tool                                         | What it is                                                   | Use it when                                                                            |
|----------------------------------------------|--------------------------------------------------------------|----------------------------------------------------------------------------------------|
| `free`                                       | Summary of RAM (Random Access Memory) and swap: used, free, cache and available     | First check of memory. Read the available column, not free                             |
| `/proc/meminfo`                              | The kernel's full memory accounting                          | You need detail: page cache, dirty pages, anonymous memory, commit                     |
| `ps`, `/proc/PID/status`                     | Per-process virtual (VSZ) and resident (RSS) memory          | You want to know which process holds the memory                                        |
| `fincore`                                    | Shows how much of a file sits in the page cache              | You want to know whether reads of a file come from memory or from disk                 |
| `vmstat`, `sar -B`, `sar -W`, `/proc/vmstat` | Paging, reclaim and swap rates over time                     | You suspect memory pressure: watch si/so, pgscan and pswpin/pswpout                    |
| `/proc/pressure/memory`                      | Memory PSI (Pressure Stall Information): the share of time tasks stall waiting for memory | You need to know whether a memory shortage slows work, not only whether memory is full |
| `swapon`                                     | Shows and controls swap devices                              | You need to check swap, or turn it off for a test                                      |
| `journalctl -k`, `dmesg`                     | The kernel log, where OOM (Out Of Memory) kill reports appear                | A process died without warning and you suspect the OOM (Out Of Memory) killer                          |

### Lab 5.1: Physical and virtual memory

#### What you will learn

A process can **reserve** a lot of memory but **use** only a small part of it.

- **Virtual memory** is the memory a process has reserved. `ps` shows it as `VSZ`.
- **Resident memory** is the part that is in RAM (Random Access Memory) now. `ps` shows it as `RSS`.

In this lab you will read the system memory counters, then start a process that reserves 1 GiB (gibibytes) but uses only 100 MiB (mebibytes, 1,048,576 bytes).

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2` exists. If not: `mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2`
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Page | The unit of memory the kernel manages. On this VM (Virtual Machine), one page is 4 KiB (kibibytes, 1,024 bytes). |
| Page cache | RAM (Random Access Memory) the kernel uses to keep copies of file data, so later reads do not need the disk. |
| Anonymous memory | Process memory that is not a copy of a file: the heap and the stacks. It can only be moved out of RAM (Random Access Memory) to swap. |
| Dirty page | A page of file data that was changed in RAM (Random Access Memory) but not yet written to disk. |
| Overcommit | Linux lets processes reserve more memory than the RAM (Random Access Memory) and swap together, because most processes never use all they reserve. |
| Page fault | The process touches a page that has no RAM (Random Access Memory) yet, and the kernel must handle it. A **minor** fault needs no disk read. |

---

#### Step 1: Read the memory summary

```bash
free -h
```

`-h` means human-readable: sizes are shown as `Gi`, `Mi` and so on.

**Sample output:**

```text
               total        used        free      shared  buff/cache   available
Mem:           7.7Gi       1.3Gi       4.9Gi        62Mi       1.8Gi       6.4Gi
Swap:          4.0Gi          0B       4.0Gi
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `total` | Total memory (first line) or total swap (second line). |
| `used` | Memory or swap in use. |
| `free` | Memory or swap not used for anything. |
| `shared` | Memory shared between processes (mostly tmpfs). |
| `buff/cache` | Memory used for buffers and page cache. |
| `available` | Memory that new work can use, including cache the kernel can free. |

**How to read the output:**

- `free` is memory that nothing uses.
- `available` is memory that new work can get **without swapping**, because the kernel can drop clean page cache.
- **Judge memory by `available`, never by `free`.**

---

#### Step 2: Read the detailed counters in `/proc/meminfo`

```bash
grep -E 'MemTotal|MemFree|MemAvailable|^Cached|Buffers|AnonPages|Shmem:|SwapTotal|SwapFree|Dirty|Committed_AS|CommitLimit' /proc/meminfo
```

`/proc/meminfo` is the kernel's full memory report. `free` reads its numbers from this file. `grep -E` shows only the lines you need.

**Sample output:**

```text
MemTotal:        8130412 kB
MemFree:         5130220 kB
MemAvailable:    6702184 kB
Buffers:           68412 kB
Cached:          1702310 kB
SwapTotal:       4194300 kB
SwapFree:        4194300 kB
Dirty:               212 kB
AnonPages:       1180544 kB
Shmem:             63880 kB
CommitLimit:     8259504 kB
Committed_AS:    5021336 kB
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `MemTotal` | Total RAM (Random Access Memory) the kernel can use. |
| `MemFree` | RAM (Random Access Memory) not used for anything. |
| `MemAvailable` | RAM (Random Access Memory) available for new work, including cache that can be dropped. |
| `Cached` | File data in the page cache. Clean cache is fast to reclaim (free again). |
| `Dirty` | Changed file data not yet written to disk. It must be written before the kernel can free it. |
| `AnonPages` | Anonymous memory of processes (heap, stacks). It can only go to swap. |
| `Shmem` | Shared memory and files in `tmpfs`. |
| `Committed_AS` | Total virtual memory that all processes have reserved. It can be larger than RAM (Random Access Memory), because of overcommit. |
| `CommitLimit` | A limit that is used only when strict overcommit is on. Ubuntu does not use strict mode by default. |

---

#### Step 3: Reserve 1 GiB but touch only 100 MiB

```bash
python3 - <<'EOF' &
import mmap, time
m = mmap.mmap(-1, 1 << 30, flags=mmap.MAP_PRIVATE)   # reserve 1 GiB of private virtual memory
for off in range(0, 100 << 20, 4096):   # touch 100 MiB, one byte per 4 KiB page
    m[off] = 1
time.sleep(120)
EOF
sleep 2
```

**What this does:**

| Line | Meaning |
|------|---------|
| `python3 - <<'EOF' &` | Run the Python code between the `EOF` markers, in the background. |
| `mmap.mmap(-1, 1 << 30, flags=mmap.MAP_PRIVATE)` | Reserve 1 GiB (`1 << 30` bytes) of anonymous memory. `MAP_PRIVATE` makes it private to this process. Without it, Python makes shared memory, and the touched pages show in `RssShmem`, not in `RssAnon`. |
| `for off in range(0, 100 << 20, 4096)` | Go through the first 100 MiB (mebibytes), one page (4096 bytes) at a time. |
| `m[off] = 1` | Write one byte in each page. This **touches** the page. |
| `time.sleep(120)` | Keep the process alive for 2 minutes. |

---

#### Step 4: Compare VSZ and RSS

```bash
ps -o pid,vsz,rss,comm -p $!
grep -E 'VmSize|VmRSS|RssAnon' /proc/$!/status
```

`$!` is the PID (Process ID: the number the kernel gives to each process) of the Python process you started in the background.

**Sample output:**

```text
    PID    VSZ   RSS COMMAND
   8211 1074520 110844 python3
VmSize:  1074520 kB
VmRSS:    110844 kB
RssAnon:      102620 kB
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `VSZ` | Virtual memory reserved by the process, in KB. |
| `RSS` | Physical memory (RAM) the process uses now, in KB. |
| `COMMAND` | Program name. |

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `VSZ` / `VmSize` = about 1 GiB (gibibytes) | The process has **reserved** 1 GiB (gibibytes). |
| `RSS` / `VmRSS` = about 108 MiB (mebibytes) | Only about 108 MiB (mebibytes) is **in RAM (Random Access Memory)**: the 100 MiB (mebibytes) it touched, plus Python itself. |
| `RssAnon` = about 100 MiB (mebibytes) | The anonymous part of RSS (Resident Set Size): the touched pages. |

The kernel gives a physical page to a process only when the process first touches it (a minor page fault).

**Rules for your investigations:**

- To add up the memory of processes, add **RSS (Resident Set Size)**, not VSZ (Virtual Size).
- Shared pages (for example, shared libraries) are counted in the RSS (Resident Set Size) of **every** process that uses them. So the sum of RSS (Resident Set Size) can be larger than the real memory in use.

The Python process ends by itself after 2 minutes.

#### Summary

| Question | Where to look |
|----------|---------------|
| How much memory can new work use? | `free` `available`, or `MemAvailable` |
| How much is file cache? | `buff/cache`, or `Cached` |
| How much is process memory? | `AnonPages` |
| How much has one process reserved? | `VSZ` / `VmSize` |
| How much does one process use? | `RSS` / `VmRSS` |

---

### Lab 5.2: Page cache

#### What you will learn

When a program reads a file, the kernel keeps a copy of the data in RAM (Random Access Memory), in the **page cache**. The next read of the same data comes from RAM (Random Access Memory), which is much faster than disk. In this lab you will:

1. Measure the first read of a file (from disk) and the second read (from cache).
2. See that page cache memory still counts as **available**.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2` exists.
- You need about 1 GB of free disk space.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Page cache | RAM (Random Access Memory) that holds copies of file data. |
| Clean page | A cached page that is the same as the data on disk. The kernel can drop it at any time. |
| `fincore` | A tool that shows how much of a file is in the page cache now. |

---

#### Step 1: Create a 1 GB test file

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
dd if=/dev/urandom of=cachetest.dat bs=1M count=1024 status=none
```

| Part | Meaning |
|------|---------|
| `if=/dev/urandom` | Input: random data. |
| `of=cachetest.dat` | Output file. |
| `bs=1M count=1024` | 1024 blocks of 1 MiB (mebibytes) = 1 GiB (gibibytes). |
| `status=none` | Do not print progress. |

---

#### Step 2: Empty the page cache

```bash
sync; echo 3 | sudo tee /proc/sys/vm/drop_caches >/dev/null
```

| Part | Meaning |
|------|---------|
| `sync` | Write all dirty pages to disk first. |
| `echo 3 \| sudo tee /proc/sys/vm/drop_caches` | Tell the kernel to drop all clean page cache and other caches. `tee` is used because the file can only be written as root. |
| `>/dev/null` | Hide the output of `tee`. |

**Warning:** `drop_caches` is for labs only. On a production server, it causes a large burst of disk reads, because every application must fill its cache again.

---

#### Step 3: Check memory and cache before reading

```bash
free -m | head -2
fincore cachetest.dat
```

**Sample output:**

```text
               total        used        free      shared  buff/cache   available
Mem:            7939        1301        6512          62         388        6638
  RES PAGES SIZE FILE
   0B     0   1G cachetest.dat
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `total` | Total memory (first line) or total swap (second line). |
| `used` | Memory or swap in use. |
| `free` | Memory or swap not used for anything. |
| `shared` | Memory shared between processes (mostly tmpfs). |
| `buff/cache` | Memory used for buffers and page cache. |
| `available` | Memory that new work can use, including cache the kernel can free. |

`fincore` shows `RES 0B`: no part of the file is in the page cache.

---

#### Step 4: Read the file twice and time each read

```bash
time cat cachetest.dat > /dev/null
time cat cachetest.dat > /dev/null
```

| Part | Meaning |
|------|---------|
| `time` | Run the command and print how long it took. |
| `cat cachetest.dat > /dev/null` | Read the whole file and throw the data away. |

**Sample output:**

```text
real    0m1.412s
user    0m0.004s
sys     0m0.388s

real    0m0.121s
user    0m0.002s
sys     0m0.119s
```

**How to read the output:**

| Field | Meaning |
|-------|---------|
| `real` | Clock time from start to end. |
| `user` | CPU (Central Processing Unit: the chip that runs program instructions) time in program code. |
| `sys` | CPU (Central Processing Unit) time in the kernel. |

The first read took 1.4 seconds (from disk). The second read took 0.12 seconds (from RAM (Random Access Memory)). The second read is more than 10 times faster.

---

#### Step 5: Check memory and cache after reading

```bash
fincore cachetest.dat
free -m | head -2
```

**Sample output:**

```text
  RES  PAGES SIZE FILE
   1G 262144   1G cachetest.dat
               total        used        free      shared  buff/cache   available
Mem:            7939        1309        5480          62        1414        6631
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `RES` | Amount of the file that is in the page cache. |
| `PAGES` | Number of pages of the file in the page cache. |
| `SIZE` | File size. |
| `FILE` | File name. |

**How to read the output:**

- `fincore` shows the whole file (262,144 pages of 4 KiB (kibibytes) = 1 GiB (gibibytes)) is in the page cache.
- `free` dropped by about 1 GB, and `buff/cache` grew by about 1 GB.
- `available` almost did not change (6638 to 6631), because the kernel can drop clean cache at any time.

**Conclusion:** a server with "no free memory" but a large cache is usually healthy. Look at `available`.

---

#### Cleanup

Keep `cachetest.dat` if you continue with Day 2. Otherwise:

```bash
rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/cachetest.dat
```

---

### Lab 5.3: Swap, reclaim and memory pressure

#### What you will learn

When RAM (Random Access Memory) is almost full, the kernel must free memory. This is called **reclaim**. In this lab you will ask for more memory than the VM (Virtual Machine) has, and watch three things happen:

1. The kernel drops page cache first.
2. Then it moves anonymous memory to **swap** on disk.
3. Tasks start to wait for memory: this is **memory pressure**.

#### Before you begin

- Swap is on: `swapon --show` lists `/swap.img`.
- You need **two terminals**.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Reclaim | The kernel frees memory: it drops clean cache, writes dirty pages to disk, or moves anonymous pages to swap. |
| `kswapd` | A kernel thread that reclaims memory in the background. |
| Direct reclaim | A process that asks for memory must free memory itself before it can continue. This adds delay to the process. |
| Swap out / swap in | Move a page from RAM (Random Access Memory) to swap (out), or from swap back to RAM (in). |
| Major page fault | The process touches a page that must be read from disk (for example, from swap). This is slow. |

---

#### Step 1: Watch the system (Terminal 2)

In **Terminal 2**:

```bash
vmstat -w 2
```

This prints one line every 2 seconds until you press `Ctrl+C`. Leave it running.

---

#### Step 2: Ask for more memory than the VM has (Terminal 1)

In **Terminal 1**:

```bash
MB=$(( $(awk '/MemTotal/ {print $2}' /proc/meminfo) / 1024 + 1024 ))
echo $MB
sudo systemd-run --unit=memhog -p User=$USER \
  stress-ng --vm 1 --vm-bytes ${MB}M --vm-keep --vm-method write64 --timeout 150s
```

| Part | Meaning |
|------|---------|
| `awk '/MemTotal/ {print $2}' /proc/meminfo` | Print total RAM (Random Access Memory) in KiB. |
| `/ 1024 + 1024` | Convert to MiB, then add 1024 MiB (1 GiB (gibibytes)). |
| `systemd-run --unit=memhog` | Run the load as a separate service called `memhog`, with its own cgroup. |
| `stress-ng --vm 1` | 1 worker that allocates memory. |
| `--vm-bytes ${MB}M` | Allocate RAM (Random Access Memory) size plus 1 GiB (gibibytes). |
| `--vm-keep` | Keep the memory. Do not free it and allocate again. |
| `--vm-method write64` | Write to all the memory all the time, so every page is in use. |
| `--timeout 150s` | Stop after 150 seconds. |

---

#### Step 3: Collect the evidence (Terminal 1)

Wait 40 seconds, then run:

```bash
sleep 40
cat /proc/pressure/memory
sar -B 2 3
sar -W 2 3
grep -E 'pgmajfault|pswpin|pswpout|pgscan_kswapd|pgscan_direct|pgsteal' /proc/vmstat
```

| Command | What it shows |
|---------|---------------|
| `cat /proc/pressure/memory` | Memory pressure (PSI). |
| `sar -B 2 3` | Paging statistics: page faults and reclaim. |
| `sar -W 2 3` | Swap statistics: pages swapped in and out per second. |
| `grep ... /proc/vmstat` | Total counters since boot for major faults, swap and reclaim. |

---

#### Step 4: Read the vmstat output (Terminal 2)

**Sample output:**

```text
--procs-- -----------------------memory---------------------- ---swap-- -----io---- -system-- ----------cpu----------
   r    b         swpd         free         buff        cache   si   so    bi    bo   in   cs  us  sy  id  wa  st  gu
   1    0            0      5481200        68440      1415210    0    0     0     2  812 1210   1   1  98   0   0   0
   2    0            0      2210380        68450      1412100    0    0     0     0 2311 1802  14  12  74   0   0   0
   1    2       218430       131220         2010       186330  410 112840  1820 113010 6120 4102   4  30  41  25   0   0
   0    3      1180212       122840         1520       151200 2211 98012  4210 98210 7001 5210   3  26  38  33   0   0
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `r` | Tasks running or waiting for a CPU (Central Processing Unit). |
| `b` | Tasks blocked, usually waiting for disk I/O (Input/Output). |
| `swpd` | Swap space used, in KB. |
| `free` | Free memory, in KB. |
| `buff` | Memory used for block device buffers, in KB. |
| `cache` | Memory used for the page cache, in KB. |
| `si` | Memory swapped in from disk, KB per second. |
| `so` | Memory swapped out to disk, KB per second. |
| `bi` | Blocks read from disk per second. |
| `bo` | Blocks written to disk per second. |
| `in` | Interrupts per second. |
| `cs` | Context switches per second. |
| `us` | Percent of CPU (Central Processing Unit) time in user code. |
| `sy` | Percent of CPU (Central Processing Unit) time in kernel code. |
| `id` | Percent of CPU (Central Processing Unit) time idle. |
| `wa` | Percent of CPU (Central Processing Unit) time idle while waiting for I/O (Input/Output). |
| `st` | Percent of CPU (Central Processing Unit) time stolen by the hypervisor. |
| `gu` | Percent of CPU (Central Processing Unit) time running guest VMs (Virtual Machines). |

**How to read the output, line by line:**

| Line | What happens |
|------|--------------|
| 1 | Normal: 5.4 GB free, 1.4 GB cache, no swap. |
| 2 | `free` falls to 2.2 GB. The load takes free RAM (Random Access Memory) first. |
| 3 | `cache` falls from 1.4 GB to 186 MB: the kernel **drops page cache before it swaps**. Then `so` (swap out) jumps to 112,840 KiB (kibibytes)/s, and `swpd` starts to grow. |
| 4 | `si` (swap in) appears. `b` (blocked) is 3 and `wa` (waiting for disk) is 33%: tasks wait for swap I/O (Input/Output). |

**Key points:**

- **Memory pressure shows up as disk I/O (Input/Output).** Swapping is disk reads and writes.
- **`si` hurts most.** A process waits for its own memory to come back from disk.

---

#### Step 5: Read the pressure and paging output (Terminal 1)

**Sample output:**

```text
some avg10=62.11 avg60=31.80 avg300=7.40 total=42110288
full avg10=48.90 avg60=24.02 avg300=5.71 total=33021112

10:21:14 AM  pgpgin/s pgpgout/s   fault/s  majflt/s  pgfree/s pgscank/s pgscand/s pgsteal/s    %vmeff
10:21:16 AM   8422.00 196220.00  51210.00    862.00  71122.00  98110.00  12330.00  52101.00     47.17

10:21:20 AM  pswpin/s pswpout/s
10:21:22 AM    551.00  24530.00
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `pgpgin/s` | KB read in from disk per second (paging). |
| `pgpgout/s` | KB written out to disk per second (paging). |
| `fault/s` | Page faults per second (minor and major). |
| `majflt/s` | Major page faults per second (needed a disk read). |
| `pgfree/s` | Pages freed per second. |
| `pgscank/s` | Pages scanned by kswapd (background reclaim) per second. |
| `pgscand/s` | Pages scanned in direct reclaim per second. |
| `pgsteal/s` | Pages reclaimed per second. |
| `%vmeff` | Reclaim efficiency: pages reclaimed / pages scanned. |

**How to read the output:**

| Value | Meaning |
|-------|---------|
| PSI (Pressure Stall Information) `some avg10=62.11` | For 62% of the last 10 seconds, at least one task waited for memory. |
| PSI (Pressure Stall Information) `full avg10=48.90` | For 49% of the last 10 seconds, **all** active tasks waited for memory at the same time. This is severe. |
| `majflt/s` | Major page faults per second: pages read back from disk. |
| `pgscank/s` | Pages scanned per second by `kswapd` (background reclaim). |
| `pgscand/s` | Pages scanned per second by direct reclaim. Any direct reclaim for a long time adds delay to applications. |
| `pgsteal/s` | Pages freed per second. |
| `%vmeff` | `pgsteal` / pages scanned. Below 30% means the kernel scans a lot and finds little to free. |
| `pswpin/s`, `pswpout/s` | Pages swapped in and out per second. |

---

#### Step 6: Check swap after the load stops

Wait until the `memhog` unit stops (150 seconds in total). In Terminal 2, look at `swpd`. It stays high.

Pages stay in swap until a process touches them again. **Swap used is not a problem by itself. Swap activity (`si` (swap in), `so` (swap out)) is the problem.**

Press `Ctrl+C` in Terminal 2.

---

#### Step 7: Check the swappiness setting

```bash
cat /proc/sys/vm/swappiness
```

Ubuntu uses `60`. A lower value makes the kernel prefer to drop page cache, and swap anonymous memory less.

#### Summary

| Order | What the kernel does | Where you see it |
|-------|----------------------|------------------|
| 1 | Uses free memory | `free` goes down |
| 2 | Drops page cache | `cache` goes down |
| 3 | Swaps out anonymous memory | `so`, `swpd` go up |
| 4 | Processes need their pages back | `si`, `majflt/s` go up |
| 5 | Tasks wait | `b` (blocked tasks), `wa` (waiting for disk), PSI (Pressure Stall Information) `memory` go up |

---

### Lab 5.4: The OOM killer

#### What you will learn

When the system has no memory left and cannot reclaim any more, the kernel stops one process to free its memory. This is the **OOM killer** (Out Of Memory killer). In this lab you will trigger it safely and read its report.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2` exists.
- Time needed: 15 minutes.

Files for this lab: [`leak.py`](scripts/leak.py). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `oom_score` | A number for each process that shows how likely the OOM (Out Of Memory) killer is to choose it. It is mostly based on memory use. |
| `oom_score_adj` | A value from -1000 to 1000 that you add to `oom_score`. -1000 means "never kill this process". |
| `systemd-oomd` | A user-space service that can stop a whole cgroup **before** the kernel OOM (Out Of Memory) killer acts, when memory pressure is high. |

---

#### Step 1: Create the leaking program

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/leak.py <<'EOF'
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
EOF
```

**What the program does:**

| Line | Meaning |
|------|---------|
| `total = ...` | Read `MemTotal` from `/proc/meminfo`: the RAM (Random Access Memory) of the machine, in KiB (kibibytes). Multiply by 1024 to get bytes. |
| `step = total // 100` | Each step is 1% of the RAM (Random Access Memory): about 80 MiB (mebibytes) on the 8 GB lab VM (Virtual Machine), about 640 MiB (mebibytes) on my 64 GB laptop. |
| `page = mmap.PAGESIZE` | The size of one memory page: 4096 bytes on the lab VM (Virtual Machine). |
| `bytearray(step)` | Allocate one step. The kernel gives real RAM (Random Access Memory) to a page only when the program writes to it. |
| `b[::page] = ...` | Write one byte in **every** page, so every page of the step is in RAM (Random Access Memory). |
| `hold.append(b)` | Keep a reference, so the memory is never freed. |
| `print(...)` | Print how much memory the program holds. |
| `time.sleep(0.5)` | Wait 0.5 seconds, then allocate again. 100 steps of 1% take about 50 seconds, on any machine size. |

---

#### Step 2: Turn off swap

```bash
sudo swapoff -a
```

`swapoff -a` turns off all swap. Without swap, the OOM (Out Of Memory) killer acts within seconds, instead of after a long period of swapping. **You will turn swap on again in Step 6.**

---

#### Step 3: Start the program as a service

```bash
sudo systemd-run --unit=leaky -p User=$USER -p OOMScoreAdjust=500 python3 $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/leak.py
```

| Part | Meaning |
|------|---------|
| `--unit=leaky` | Name the service `leaky.service`. |
| `-p User=$USER` | Run the program as your user, not as root. `$USER` is your Linux user name, for example `jegan`. |
| `-p OOMScoreAdjust=500` | Set `oom_score_adj` to 500, so this process is the preferred victim. Other processes are safe. |

---

#### Step 4: Watch memory use grow

```bash
watch -n 1 "systemctl show -p MemoryCurrent leaky; cat /proc/pressure/memory"
```

| Part | Meaning |
|------|---------|
| `watch -n 1 "..."` | Run the commands every 1 second and show the result on a clear screen. |
| `systemctl show -p MemoryCurrent leaky` | The memory used by the `leaky` service, in bytes. |

`MemoryCurrent` grows by about 2% of the RAM (Random Access Memory) every second. After about 40 to 50 seconds, the process is killed and the value stops. Press `Ctrl+C` to leave `watch`.

The program also prints its progress to the journal of the service:

```bash
journalctl -u leaky -n 3 --no-pager -o cat
```

**Sample output (8 GB lab VM (Virtual Machine)):**

```text
held 6240 MiB
held 6320 MiB
held 6400 MiB
```

---

#### Step 5: Read the OOM report

```bash
sudo dmesg -T | grep -A3 -i 'out of memory' | tail -8
journalctl -k --since '-5 min' | grep -iE 'oom|killed process' | tail -5
systemctl status leaky --no-pager | head -6
```

| Command | What it shows |
|---------|---------------|
| `sudo dmesg -T \| grep -A3 -i 'out of memory'` | The OOM lines in the kernel log, plus 3 lines after each one (`-A3`). `-i` ignores upper and lower case. |
| `journalctl -k --since '-5 min'` | Kernel messages (`-k`) from the last 5 minutes. |
| `systemctl status leaky` | The final state of the service. |

**Sample output:**

```text
[Mon Dec  8 10:31:02 2026] python3 invoked oom-killer: gfp_mask=0x140dca(GFP_HIGHUSER_MOVABLE|__GFP_COMP|__GFP_ZERO), order=0, oom_score_adj=500
[Mon Dec  8 10:31:02 2026] Out of memory: Killed process 8840 (python3) total-vm:6981204kB, anon-rss:6702100kB, file-rss:2048kB, shmem-rss:0kB, UID:1000 pgtables:13212kB oom_score_adj:500
[Mon Dec  8 10:31:02 2026] oom_reaper: reaped process 8840 (python3), now anon-rss:0kB, file-rss:0kB, shmem-rss:0kB

× leaky.service - /usr/bin/python3 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/leak.py
     Loaded: loaded (/run/systemd/transient/leaky.service; transient)
     Active: failed (Result: oom-kill) since Mon 2026-12-08 10:31:02 +08; 20s ago
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `python3 invoked oom-killer` | The process that asked for memory when none was left. **This may not be the victim.** |
| `Killed process 8840 (python3)` | The victim: PID (Process ID) 8840. |
| `anon-rss:6702100kB` | The victim held 6.4 GB of anonymous memory. |
| `oom_score_adj:500` | The value you set in Step 3. |
| `oom_reaper: reaped process 8840` | The kernel freed the victim's memory. |
| `Result: oom-kill` | systemd recorded that the service ended because of the OOM (Out Of Memory) killer. You can see this in `systemctl status` and `journalctl -u leaky` even after the kernel log is gone. |

To see the score of any process:

```bash
cat /proc/<PID>/oom_score /proc/<PID>/oom_score_adj
```

**systemd-oomd:** sometimes `systemd-oomd` stops the service first. Then you see a line like `systemd-oomd[...]: Killed /system.slice/leaky.service due to memory pressure`. Check with:

```bash
journalctl -u systemd-oomd --since '-10 min'
```

Both are OOM (Out Of Memory) events. In an investigation, **always check both places**.

---

#### Step 6: Turn swap on again and clean up

```bash
sudo swapon -a; swapon --show
sudo systemctl reset-failed leaky
```

| Command | What it does |
|---------|--------------|
| `swapon -a` | Turn on all swap listed in `/etc/fstab`. |
| `swapon --show` | Show active swap. **`/swap.img` must be listed.** |
| `systemctl reset-failed leaky` | Remove the failed `leaky` service from the list. |

#### Summary

- The OOM (Out Of Memory) killer stops one process when memory is exhausted.
- The victim is chosen by `oom_score`, mostly memory use, plus `oom_score_adj`.
- Find OOM (Out Of Memory) events in `dmesg`, `journalctl -k`, `systemctl status` (`Result: oom-kill`) and `journalctl -u systemd-oomd`.

---

## Module 6: Investigating Linux Resources

### Module 6 theory

#### /proc: process and kernel information

- `/proc` is a virtual file system.
- Its files are not on disk.
- The kernel creates their contents each time you read them.

| Path | Contains |
|------|----------|
| `/proc/PID/status` | Name, state, memory (`VmRSS`), threads, context switch counts of one process. |
| `/proc/PID/cmdline`, `/proc/PID/environ` | The command line and the environment variables of the process. |
| `/proc/PID/fd/` | One link for each open file descriptor. |
| `/proc/PID/limits` | Resource limits, such as the maximum number of open files. |
| `/proc/meminfo`, `/proc/stat`, `/proc/loadavg` | System-wide memory, CPU (Central Processing Unit) time and load. |
| `/proc/sys/` | Kernel settings that you can read and change with `sysctl`. |

#### /sys: devices and kernel objects

- `/sys` (sysfs) is a virtual file system that shows devices, drivers and kernel objects as folders and files.

| Path | Contains |
|------|----------|
| `/sys/block/sda/queue/` | Settings of the disk queue, for example the I/O (Input/Output) scheduler. |
| `/sys/class/net/IFACE/statistics/` | Network counters: bytes, packets, errors, drops. |
| `/sys/fs/cgroup/` | The cgroup tree (Module 8). |
| `/sys/devices/system/cpu/` | CPU (Central Processing Unit) information, CPU (Central Processing Unit) frequency. |

#### File descriptors and lsof

- A **file descriptor** (fd) is a number that a process uses to refer to an open file, socket, pipe or device.
- Every process starts with 0 (standard input), 1 (standard output) and 2 (standard error).
- Each process has a limit (`ulimit -n`, often 1024 by default for interactive shells).
- When a program opens files or sockets and never closes them (an **fd leak**), it reaches the limit and fails with `Too many open files`.

- `lsof` (list open files) shows the open files of a process: `lsof -p PID`.
- Counting the entries in `/proc/PID/fd/` gives the same number faster.

#### Kernel messages: dmesg

- The kernel writes messages about hardware, drivers, file systems, OOM (Out Of Memory) kills and errors to the **kernel ring buffer**, a fixed-size area in memory.
- `dmesg` reads it (on Ubuntu it needs `sudo`).
- Use `dmesg -T` for readable times.
- Because the buffer has a fixed size, old messages are lost after a while.

#### System logs: journalctl

- `journald` is the systemd log service.
- It collects kernel messages and the output of every service, and stores them with exact timestamps. `journalctl` reads them.

| Command | Shows |
|---------|-------|
| `journalctl -k` | Kernel messages (like `dmesg`, but kept across reboots when the journal is persistent). |
| `journalctl -u nginx` | Messages from one service. |
| `journalctl --since '10 min ago'` | Messages from a time window. |
| `journalctl -p err` | Only messages with priority error or worse. |

#### Hardware and resource statistics

Before you trust a tool, know the raw counter it reads:

| Resource | Raw counters |
|----------|--------------|
| CPU (Central Processing Unit) | `/proc/stat` |
| Interrupts | `/proc/interrupts`, `/proc/softirqs` |
| Disks | `/proc/diskstats` |
| Network | `/proc/net/dev`, `/sys/class/net/IFACE/statistics/` |
| Memory | `/proc/meminfo`, `/proc/vmstat` |

- Most of these counters only go up.
- To get a rate, read the counter twice and divide the difference by the time between the reads.
- Tools such as `vmstat`, `iostat` and `sar` do exactly this.

---

**Tools used in this module**

| Tool                                 | What it is                                                                                | Use it when                                                                           |
|--------------------------------------|-------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------|
| `/proc/PID/*`                        | The kernel's live view of one process: status, open descriptors, limits, memory maps, I/O (Input/Output) | You need facts about a process with no extra tools installed                          |
| `/sys`                               | The kernel's view of devices, cgroups and tunables                                        | You need to check a device setting (I/O scheduler, MTU (Maximum Transmission Unit: the largest packet size a network interface sends), link speed) or a cgroup limit |
| `lsof`                               | Lists the open files, sockets and pipes of each process                                   | You suspect a descriptor leak, or a deleted file that still uses disk space           |
| `df`, `du`                           | Space used per filesystem, and space used per directory                                   | The disk is full, or `df` and `du` disagree                                           |
| `journalctl`                         | Query tool for the systemd journal                                                        | You need service and system logs filtered by unit, time, priority or boot             |
| `dmesg`                              | Prints the kernel ring buffer                                                             | You need kernel messages: OOM (Out Of Memory) kills, disk errors, driver resets, hung tasks           |
| `lscpu`, `lsblk`                     | CPU (Central Processing Unit) topology and caches, and block devices                                                | You need to know the hardware you are measuring                                       |
| `/proc/interrupts`, `/proc/softirqs` | Interrupt and softirq counts per CPU (Central Processing Unit)                                                      | You suspect one CPU (Central Processing Unit) handles too many interrupts                                       |

### Lab 6.1: Reading a process through /proc

#### What you will learn

The folder `/proc/<PID>/` holds the kernel's live view of one process: its command line, state, memory, limits, open files, I/O (Input/Output) counters, kernel stack and cgroup. You can read all of it **without installing any tool**. In this lab you will start a sample process and read each of these files.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2` exists.
- Time needed: 15 minutes.

Files for this lab: [`fdleak.py`](scripts/fdleak.py). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| File descriptor (fd) | A number a process uses to refer to an open file, socket or pipe. Each process has a limit on how many it can have open. |
| Descriptor leak | A program opens files but never closes them, so the number of open descriptors grows until it hits the limit. |
| Soft limit / hard limit | The soft limit is the limit in force now. A process can raise its soft limit up to the hard limit. |
| Kernel stack | The list of kernel functions a task is in now. It shows what the task waits for. |

---

#### Step 1: Create a program that leaks file descriptors

You will use this program in Lab 6.3 too.

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fdleak.py <<'EOF'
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
EOF
```

The program opens `/etc/hostname` 5 times per second and keeps every file open. When it cannot open more, it prints an error.

---

#### Step 2: Start it as a service with a limit of 1024 open files

```bash
sudo systemd-run --unit=fdleak -p User=$USER -p LimitNOFILE=1024 python3 $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fdleak.py
P=$(systemctl show -p MainPID --value fdleak)
echo $P
```

| Part | Meaning |
|------|---------|
| `-p LimitNOFILE=1024` | The process can have at most 1024 open file descriptors. |
| `P=$(systemctl show -p MainPID --value fdleak)` | Save the PID (Process ID) of the service in `P`. |

---

#### Step 3: Read the command line

```bash
cat /proc/$P/cmdline | tr '\0' ' '; echo
```

The arguments in `cmdline` are separated by a zero byte. `tr '\0' ' '` changes each zero byte to a space so you can read it. `echo` adds a new line at the end.

**Sample output:**

```text
/usr/bin/python3 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fdleak.py
```

---

#### Step 4: Read the status

```bash
grep -E 'Name|State|PPid|Threads|VmRSS|voluntary' /proc/$P/status
```

**Sample output:**

```text
Name:   python3
State:  S (sleeping)
PPid:   1
Threads:    1
VmRSS:      9812 kB
voluntary_ctxt_switches:    188
nonvoluntary_ctxt_switches: 2
```

| Line | Meaning |
|------|---------|
| `State: S` | Sleeping: it waits in `time.sleep()` most of the time. |
| `PPid: 1` | Its parent is PID (Process ID) 1 (`systemd`), because it runs as a service. |
| `VmRSS` | RAM (Random Access Memory) in use: about 10 MB. |
| `voluntary_ctxt_switches` | It gave up the CPU (Central Processing Unit) 188 times, each time it called `sleep`. |

---

#### Step 5: Read the limits and count the open files

```bash
grep 'open files' /proc/$P/limits
ls /proc/$P/fd | wc -l
```

| Part | Meaning |
|------|---------|
| `/proc/$P/limits` | All resource limits of the process. |
| `/proc/$P/fd` | A folder with one entry for each open file descriptor. |
| `wc -l` | Count the lines: the number of open descriptors. |

**Sample output:**

```text
Max open files            1024                 1024                 files
191
```

The soft and hard limits are both 1024. The process has 191 descriptors open now. Run `ls /proc/$P/fd | wc -l` again after a few seconds: the number grows by about 5 per second.

---

#### Step 6: Read the I/O counters

```bash
sudo cat /proc/$P/io
```

**Sample output:**

```text
rchar: 4821
wchar: 0
syscr: 380
syscw: 0
read_bytes: 0
write_bytes: 0
cancelled_write_bytes: 0
```

| Line | Meaning |
|------|---------|
| `rchar`, `wchar` | Bytes the process asked to read and write (from any source). |
| `syscr`, `syscw` | Number of read and write system calls. |
| `read_bytes`, `write_bytes` | Bytes that came from, or went to, the **disk**. |

`rchar` is 4821 but `read_bytes` is 0: all reads came from the page cache, not from the disk.

---

#### Step 7: Read the kernel stack

```bash
sudo cat /proc/$P/stack
```

**Sample output:**

```text
[<0>] hrtimer_nanosleep+0xb4/0x180
[<0>] __x64_sys_clock_nanosleep+0xc6/0x130
[<0>] do_syscall_64+0x82/0x190
[<0>] entry_SYSCALL_64_after_hwframe+0x76/0x7e
```

Read it from the bottom up: the process made a system call (`do_syscall_64`), the call was `clock_nanosleep`, and now it waits in a timer (`hrtimer_nanosleep`). This file is the **fastest way to see what a `D` (uninterruptible sleep, usually waiting for the disk) state task is stuck on**.

---

#### Step 8: Read the cgroup

```bash
cat /proc/$P/cgroup
```

**Sample output:**

```text
0::/system.slice/fdleak.service
```

The process belongs to the cgroup of the `fdleak` service.

**Leave `fdleak` running.** You need it in Lab 6.3.

#### Summary

| File | What it tells you |
|------|-------------------|
| `/proc/PID/cmdline` | The full command line |
| `/proc/PID/status` | Name, state, parent, threads, memory, context switches |
| `/proc/PID/limits` | Resource limits, such as open files |
| `/proc/PID/fd/` | Open file descriptors |
| `/proc/PID/io` | I/O (Input/Output) requested, and I/O (Input/Output) that reached the disk |
| `/proc/PID/stack` | What the task waits for in the kernel |
| `/proc/PID/cgroup` | The cgroup (service) of the process |

---

### Lab 6.2: Reading the system through /sys

#### What you will learn

- `/proc` is mostly about **processes** and kernel counters.
- `/sys` describes **devices and kernel objects**: CPUs (Central Processing Units), disks, network cards, cgroups and memory settings. Each file holds **one value**.

In this lab you will read CPU (Central Processing Unit), disk, network, cgroup and memory settings from `/sys`.

#### Before you begin

- Time needed: 10 minutes.
- Set the name of your disk. VirtualBox uses `sda`. UTM on Apple Silicon uses `vda`.

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1); echo $DISK
```

This lists the disks (`-d`) without headers (`-n`), shows only the name (`-o NAME`), and keeps the first real disk.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| I/O (Input/Output) scheduler | The part of the kernel that decides the order in which disk requests go to the disk. |
| MTU | Maximum Transmission Unit. The largest packet size, in bytes, on a network interface. |
| Transparent Huge Pages (THP) | A kernel feature that uses 2 MiB (mebibytes) memory pages instead of 4 KiB (kibibytes) pages, to make some programs faster. |
| Tunable | A setting you can change by writing a new value into the file. |

---

#### Step 1: Online CPUs

```bash
cat /sys/devices/system/cpu/online
```

**Sample output:** `0-3`. CPUs (Central Processing Units) 0 to 3 are online: 4 CPUs (Central Processing Units).

---

#### Step 2: Disk settings

```bash
cat /sys/block/$DISK/queue/{scheduler,nr_requests,rotational,read_ahead_kb}
```

The `{a,b,c}` braces make the shell expand this into four file names, so `cat` prints four files.

**Sample output:**

```text
[mq-deadline] none
64
0
128
```

| File | Value | Meaning |
|------|-------|---------|
| `scheduler` | `[mq-deadline] none` | The available I/O (Input/Output) schedulers. The one in `[ ]` is active. |
| `nr_requests` | `64` | The maximum number of requests in the queue. |
| `rotational` | `0` | 0 = SSD-like (no moving parts). 1 = spinning hard disk. |
| `read_ahead_kb` | `128` | When a program reads a file in order, the kernel reads 128 KiB (kibibytes) ahead. |

---

#### Step 3: Network interface settings

```bash
IF=$(ip route show default | awk '{print $5; exit}'); echo $IF
cat /sys/class/net/$IF/{speed,mtu,statistics/rx_bytes,statistics/rx_dropped}
```

| Part | Meaning |
|------|---------|
| `ip route show default` | Show the default route. The 5th field is the interface name. |
| `awk '{print $5; exit}'` | Print the 5th field of the first line. |

**Sample output:**

```text
enp0s3
1000
1500
81822014
0
```

| File | Value | Meaning |
|------|-------|---------|
| `speed` | `1000` | Link speed in Mbit/s. |
| `mtu` | `1500` | MTU (Maximum Transmission Unit) in bytes. |
| `statistics/rx_bytes` | `81822014` | Bytes received since boot. |
| `statistics/rx_dropped` | `0` | Received packets dropped. |

---

#### Step 4: cgroup controllers

```bash
cat /sys/fs/cgroup/cgroup.controllers
```

**Sample output:** `cpuset cpu io memory hugetlb pids rdma misc dmem`

These are the resource controllers available in cgroup v2. You will use `cpu`, `io` and `memory` in Lab 8.5 and on Day 5.

---

#### Step 5: Transparent Huge Pages

```bash
cat /sys/kernel/mm/transparent_hugepage/enabled
```

**Sample output:** `always [madvise] never`

The active value is `madvise`: only programs that ask for huge pages get them.

---

#### Important: record before you change

Many `/sys` files are tunables. **Before you change one, write down the current value**, so you can put it back.

#### Summary

| Path | What it shows |
|------|---------------|
| `/sys/devices/system/cpu/` | CPUs (Central Processing Units) |
| `/sys/block/<disk>/queue/` | Disk queue and I/O (Input/Output) scheduler |
| `/sys/class/net/<if>/` | Network interface settings and counters |
| `/sys/fs/cgroup/` | cgroups and their limits |
| `/sys/kernel/mm/` | Memory management settings |

---

### Lab 6.3: lsof and file descriptors

#### What you will learn

`lsof` (list open files) lists the open files, sockets and pipes of each process. In this lab you will use it to find two common production problems:

- **Part A:** a file descriptor leak.
- **Part B:** a deleted file that still uses disk space.

#### Before you begin

- The `fdleak` service from Lab 6.1 is running: `systemctl is-active fdleak` prints `active`. If not, do Lab 6.1, Steps 1 and 2.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `EMFILE` (errno 24) | The error "Too many open files". The process has reached its open file limit. |
| Link count | The number of names (directory entries) a file has. A deleted file has link count 0. |
| Inode | The kernel object that holds a file's data and information. The file is freed only when its link count is 0 **and** no process has it open. |

---

#### Part A: Find the descriptor leak

##### Step A1: Count the open descriptors

```bash
P=$(systemctl show -p MainPID --value fdleak)
ls /proc/$P/fd | wc -l
```

**Sample output:** `1024`. The process has reached its limit.

##### Step A2: Find which file is open many times

```bash
sudo lsof -p $P | awk '{print $NF}' | sort | uniq -c | sort -rn | head -3
```

| Part | Meaning |
|------|---------|
| `lsof -p $P` | List the open files of this process. |
| `awk '{print $NF}'` | Print the last field of each line: the file name. |
| `sort \| uniq -c` | Count how many times each name appears. |
| `sort -rn` | Sort by the count, highest first. |
| `head -3` | Show the top 3. |

**Sample output:**

```text
   1019 /etc/hostname
      1 /usr/bin/python3.14
      1 /dev/null
```

1,019 descriptors point to **the same file**. This is a leak, not real demand.

##### Step A3: Read the error in the service log

```bash
journalctl -u fdleak --no-pager | tail -2
```

**Sample output:**

```text
Dec 08 10:47:12 sre-lab python3[9120]: ERROR: [Errno 24] Too many open files: '/etc/hostname'
Dec 08 10:47:17 sre-lab python3[9120]: ERROR: [Errno 24] Too many open files: '/etc/hostname'
```

Every new `open()` fails with `EMFILE` (errno 24). If you raise `LimitNOFILE`, the problem only comes later. **Fix the program: it must close its files.**

##### Step A4: Check the system-wide descriptor count

```bash
cat /proc/sys/fs/file-nr
```

**Sample output:** `11264   0   9223372036854775807`

The three numbers are: descriptors allocated now, allocated but unused, and the maximum for the whole system.

---

#### Part B: Find a deleted file that still uses disk space

##### Step B1: Create a 2 GB file and keep it open

```bash
dd if=/dev/zero of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/big.log bs=1M count=2048 status=none
tail -f $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/big.log > /dev/null &
TAIL_PID=$!
```

`tail -f` opens the file and keeps it open, as a program that writes a log file would.

##### Step B2: Delete the file

```bash
rm $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/big.log
```

##### Step B3: Compare `df` and `du`

```bash
df -h /; du -sh $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
```

| Command | What it measures |
|---------|------------------|
| `df -h /` | Used and free space on the filesystem, from the filesystem itself. |
| `du -sh <folder>` | The total size of the files it can find in the folder. |

**Sample output:**

```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2        98G   21G   72G  23% /
12K /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Filesystem` | Device or source of the file system. |
| `Size` | Total size. |
| `Used` | Space used. |
| `Avail` | Space available. |
| `Use%` | Percent of space used. |
| `Mounted on` | Folder where it is mounted. |

`df` still counts the 2 GB. `du` cannot find it, because the file has no name any more.

##### Step B4: Find the deleted file with `lsof`

```bash
sudo lsof +L1 | grep big.log
```

`+L1` lists open files with a link count less than 1, which means deleted files.

**Sample output:**

```text
COMMAND   PID    USER FD   TYPE DEVICE   SIZE/OFF NLINK    NODE NAME
tail    9302 jegan  3r   REG    8,2 2147483648     0 1311022 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/big.log (deleted)
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `COMMAND` | Program name. |
| `PID` | Process ID of the process. |
| `USER` | User that owns the process. |
| `FD` | File descriptor number and mode (r read, w write, u both), or a special name such as cwd. |
| `TYPE` | File type: REG regular file, DIR folder, IPv4 or IPv6 socket, FIFO pipe, CHR device. |
| `DEVICE` | Device numbers. |
| `SIZE/OFF` | File size or current offset. |
| `NLINK` | Number of hard links. |
| `NODE` | Inode number, or protocol for sockets. |
| `NAME` | File name, or socket addresses. |

`tail` (PID 9302) still has the file open as descriptor 3, for reading (`3r`). `NLINK 0` and `(deleted)` confirm it is deleted. The space comes back only when `tail` closes the file.

##### Step B5: Free the space

```bash
kill $TAIL_PID
df -h /
```

`$TAIL_PID` is the PID (Process ID) of the `tail` command, saved in Step B1. Run this in the same terminal. After it stops, `df` shows 2 GB less used space.

On production, the same thing happens when a log file is rotated (renamed or deleted) but the program that writes it is not restarted. The result: "the disk is full, but there are no big files".

---

#### Other useful `lsof` commands

| Command | What it shows |
|---------|---------------|
| `sudo lsof -i :22` | Processes that listen on, or connect to, port 22. |
| `sudo lsof +D /var/log` | Open files under the folder `/var/log`. |
| `sudo lsof -u jegan \| wc -l` | The number of open files of the user `jegan`. |

---

#### Cleanup

```bash
sudo systemctl stop fdleak
```

---

### Lab 6.4: journalctl

#### What you will learn

`journalctl` reads the **systemd journal**: the central log for services, the kernel and the system. In this lab you will filter the journal by boot, priority, unit (service) and time, to find the events around an incident.

#### Before you begin

- You did Labs 5.4 and 6.1, so the journal has messages from `leaky` and `fdleak`.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Unit | Anything systemd manages, for example a service (`fdleak.service`). |
| Priority | The importance of a log message: `emerg`, `alert`, `crit`, `err`, `warning`, `notice`, `info`, `debug`. |
| Boot | One run of the system, from start to shutdown. The journal keeps messages from several boots. |

---

#### Step 1: Warnings and errors from this boot

```bash
journalctl -b -p warning --no-pager | tail -10
```

| Part | Meaning |
|------|---------|
| `-b` | Only this boot. |
| `-p warning` | Priority `warning` and more important (`err`, `crit`, ...). |
| `--no-pager` | Print directly, without `less`. |

---

#### Step 2: Messages from chosen services in a time window

```bash
journalctl --since '30 min ago' -u fdleak -u leaky --no-pager | tail
```

| Part | Meaning |
|------|---------|
| `--since '30 min ago'` | Only messages from the last 30 minutes. You can also use a time: `--since '10:30' --until '10:45'`. |
| `-u fdleak -u leaky` | Only these units. You can give `-u` more than once. |

---

#### Step 3: Kernel messages with precise time

```bash
journalctl -k --since today -o short-precise | grep -iE 'oom|error|fail' | tail -5
```

| Part | Meaning |
|------|---------|
| `-k` | Only kernel messages. |
| `--since today` | From midnight. |
| `-o short-precise` | Show time with microseconds. You need this to put events from different sources in the right order. |

---

#### Step 4: List the boots

```bash
journalctl --list-boots | tail -3
```

**Sample output:**

```text
 -2 6f1d0c0e8a6b4f02a1e2c0b6a4f3d9e1 Fri 2026-12-04 08:55:10 +08 Fri 2026-12-04 18:02:44 +08
 -1 0a91c3e2b07d4b7f9a55d1e3a8b9c612 Sat 2026-12-05 09:12:03 +08 Sat 2026-12-05 17:30:19 +08
  0 d2b4a7f1c9e34e0a8f6b2c1d0e9a7b53 Mon 2026-12-08 08:40:51 +08 Mon 2026-12-08 10:52:30 +08
```

| Column | Meaning |
|--------|---------|
| `0`, `-1`, `-2` | Boot number. `0` is now, `-1` is the boot before. Use it with `-b -1`. |
| Long ID | A unique ID for the boot. |
| Two times | The first and last message of that boot. |

If a server rebooted when nobody planned it, you see a boot that ends at an unexpected time. Read the end of that boot with `journalctl -b -1 -e`.

---

#### Step 5: Check the journal size

```bash
journalctl --disk-usage
```

This shows how much disk space the journal uses.

---

#### Step 6: Follow new messages live

```bash
journalctl -f -u ssh
```

`-f` (follow) prints new messages as they arrive, like `tail -f`. Here it shows only the SSH (Secure Shell: an encrypted remote login) service. Press `Ctrl+C` to stop.

#### Summary

| Option | Use it to |
|--------|-----------|
| `-b`, `-b -1` | Choose this boot or the previous boot. |
| `-p warning` | Show only important messages. |
| `-u <unit>` | Show one service. |
| `--since`, `--until` | Choose a time window. |
| `-k` | Show only kernel messages. |
| `-o short-precise` | Show times with microseconds. |
| `-f` | Follow live. |

---

### Lab 6.5: dmesg and kernel messages

#### What you will learn

`dmesg` prints the **kernel ring buffer**: the messages the kernel writes about hardware, drivers, memory and errors. In this lab you will read and follow kernel messages, and write your own **marker** line, so you can match kernel events with your own actions.

#### Before you begin

- Time needed: 10 minutes.
- On Ubuntu, `dmesg` needs `sudo`.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Ring buffer | A fixed-size memory area. When it is full, the oldest messages are overwritten. |
| `/dev/kmsg` | A special file. Text written to it goes into the kernel ring buffer. |
| Hung task | A task that has been in state `D` (uninterruptible sleep, usually waiting for the disk) for more than 120 seconds. The kernel prints a warning. |

---

#### Step 1: Write a marker into the kernel log

```bash
echo "SRE-LAB marker $(date +%T)" | sudo tee /dev/kmsg
```

| Part | Meaning |
|------|---------|
| `$(date +%T)` | The current time, for example `10:55:40`. |
| `sudo tee /dev/kmsg` | Write the text into the kernel log. Only root can write to this file. |

Write a marker **before you start a test**. Then it is easy to find what the kernel said during the test.

---

#### Step 2: Read the last messages

```bash
sudo dmesg -T | tail -3
```

`-T` shows each time as a normal date and time.

**Sample output:**

```text
[Mon Dec  8 10:31:02 2026] Out of memory: Killed process 8840 (python3) total-vm:6981204kB, anon-rss:6702100kB, ...
[Mon Dec  8 10:31:02 2026] oom_reaper: reaped process 8840 (python3), now anon-rss:0kB, file-rss:0kB, shmem-rss:0kB
[Mon Dec  8 10:55:40 2026] SRE-LAB marker 10:55:40
```

You see the OOM (Out Of Memory) kill from Lab 5.4, then your marker.

**Note:** the `-T` time can be wrong after the VM (Virtual Machine) was suspended. When the exact time matters, use `journalctl -k` instead.

---

#### Step 3: Show only errors and warnings

```bash
sudo dmesg -T -l err,warn | tail -5
```

`-l err,warn` shows only messages at level `err` (error) and `warn` (warning).

---

#### Step 4: Follow new messages live

```bash
sudo dmesg -T -w
```

`-w` (wait) keeps running and prints new messages as they arrive. In a second terminal, write another marker (Step 1) and watch it appear. Press `Ctrl+C` to stop.

---

#### What to look for in kernel messages

| Message | Meaning |
|---------|---------|
| `Out of memory: Killed process` | The OOM killer stopped a process. |
| `hung_task` / `blocked for more than 120 seconds` | A task was in state `D` (uninterruptible sleep, usually waiting for the disk) too long. Usually storage problems. |
| `I/O error`, `blk_update_request` | A disk read or write failed. |
| `nf_conntrack: table full, dropping packet` | The firewall connection table is full. New connections fail. |
| `NIC Link is Down` | A network card lost its link. |
| `soft lockup` | A CPU (Central Processing Unit) was stuck in kernel code for a long time. |

---

### Lab 6.6: Hardware and resource statistics

#### What you will learn

Record the hardware the VM (Virtual Machine) sees: CPUs (Central Processing Units), caches, disks, NUMA (Non-Uniform Memory Access: a design where each CPU socket has its own nearer memory) nodes and interrupts. These are the limits you measure against. Two hosts with the same "4 CPUs (Central Processing Units)" can differ in speed by two times, so always write the hardware in your incident report.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Core | A physical processing unit inside a CPU (Central Processing Unit) chip. |
| Thread (hardware) | With hyper-threading, one core runs two hardware threads. Each one appears as a CPU (Central Processing Unit). |
| Socket | A physical CPU (Central Processing Unit) chip on the motherboard. |
| CPU (Central Processing Unit) cache (L2, L3) | Small, fast memory inside the CPU (Central Processing Unit) chip. It holds recently used data. |
| NUMA (Non-Uniform Memory Access) node | A group of CPUs (Central Processing Units) and the memory closest to them. Large servers have more than one. |
| Hypervisor | The software that runs VMs (Virtual Machines), for example VirtualBox or UTM (QEMU). |

---

#### Step 1: CPU information

```bash
lscpu | grep -E 'Model name|^CPU\(s\)|Thread|Core|Socket|NUMA node\(s\)|Hypervisor|L2|L3'
```

**Sample output:**

```text
CPU(s):                   4
Model name:               13th Gen Intel(R) Core(TM) i7-1365U
Thread(s) per core:       1
Core(s) per socket:       4
Socket(s):                1
Hypervisor vendor:        KVM
L2 cache:                 5 MiB (4 instances)
L3 cache:                 48 MiB (4 instances)
```

| Line | Meaning |
|------|---------|
| `CPU(s): 4` | The VM (Virtual Machine) sees 4 CPUs (Central Processing Units). |
| `Model name` | The real CPU (Central Processing Unit) of the host. Write this in every report. |
| `Thread(s) per core: 1`, `Core(s) per socket: 4`, `Socket(s): 1` | 1 x 4 x 1 = 4 CPUs (Central Processing Units). |
| `Hypervisor vendor` | The VM (Virtual Machine) runs under a hypervisor. VirtualBox often shows `KVM` here, because it uses the KVM (Kernel-based Virtual Machine: the virtualisation feature built into Linux) interface for its guests. |
| `L2`, `L3` | Cache sizes. In a VM (Virtual Machine), these numbers may be different from the real hardware. |

---

#### Step 2: Disks

```bash
lsblk -o NAME,SIZE,TYPE,MOUNTPOINTS
```

This lists the disks, their partitions, sizes and where they are mounted.

---

#### Step 3: Interrupts

```bash
head -5 /proc/interrupts
```

Each line is one interrupt source (a device or a kernel event). Each column is a CPU (Central Processing Unit). The numbers are **counts since boot**.

---

#### Step 4: Soft interrupts

```bash
grep -E 'NET_RX|TIMER|BLOCK|SCHED' /proc/softirqs
```

| Line | Meaning |
|------|---------|
| `NET_RX` | Received network packets. |
| `TIMER` | Timer events. |
| `BLOCK` | Finished disk requests. |
| `SCHED` | Scheduler work (load balancing between CPUs (Central Processing Units)). |

These are also counts since boot. To get a **rate**, read the file twice, a few seconds apart, and subtract. You will do this in detail on Day 3 (Lab 11.3).

---

#### Step 5: NUMA nodes

```bash
cat /sys/devices/system/node/online
```

**Sample output:** `0`. The VM (Virtual Machine) has one NUMA (Non-Uniform Memory Access) node.

#### Summary

Write these in every incident report: CPU (Central Processing Unit) model, number of CPUs (Central Processing Units), hypervisor, RAM (Random Access Memory) size, disk name and type.

---

## Module 7: Storage Performance

### Module 7 theory

#### The storage I/O path

- When an application reads a file, the request passes through several layers.
- A delay can come from any of them.

| Layer | Role |
|-------|------|
| Application | Calls `read()`, `write()` or `fsync()`. |
| VFS (Virtual File System) | The common kernel interface for all file systems. |
| Page cache | If the data is in RAM (Random Access Memory), the read ends here, with no disk I/O (Input/Output). |
| File system (ext4, XFS) | Finds where the file's data is on the disk, and keeps a journal of changes. |
| Block layer | Queues requests, merges neighbouring requests, and applies the I/O (Input/Output) scheduler and cgroup limits. |
| Device driver and device | The disk (SSD, NVMe (Non-Volatile Memory Express: a fast interface for SSDs), or a virtual disk in a VM (Virtual Machine)) does the work. |

#### Disk latency

- **Latency** is the time one I/O (Input/Output) request takes, from when it is sent until it is completed.
- `iostat -x` shows it as `r_await` (reads) and `w_await` (writes), in milliseconds, including the time the request waited in the queue.
- Typical values:
  - NVMe (Non-Volatile Memory Express): under 1 ms (milliseconds).
  - SATA (Serial ATA: an older, slower disk interface) SSD (Solid State Drive) or cloud disks: 1 to 10 ms (milliseconds).
  - Spinning disks: 5 to 20 ms (milliseconds).
- Your application waits for every millisecond of latency.

#### IOPS and throughput

| Term | Meaning | iostat columns |
|------|---------|----------------|
| IOPS (Input/Output Operations Per Second) | I/O (Input/Output) operations per second. | `r/s`, `w/s` |
| Throughput | Data per second. | `rkB/s`, `wkB/s` |
| Request size | Average size of one request. | `rareq-sz`, `wareq-sz` |

- Throughput = IOPS (Input/Output Operations Per Second) x request size.
- Many small random requests (for example 4 KB database reads) reach the IOPS (Input/Output Operations Per Second) limit of a disk long before its throughput limit.
- Cloud disks often have a fixed IOPS (Input/Output Operations Per Second) limit, for example 3000 IOPS (Input/Output Operations Per Second).

#### Queue depth

- **Queue depth** is the number of I/O (Input/Output) requests that are waiting or in progress at the same time.
- `iostat` shows the average as `aqu-sz`.
- SSD (Solid State Drive) and NVMe (Non-Volatile Memory Express) disks work on many requests in parallel, so they need some queue depth to reach full speed.
- When the queue grows and latency grows with it, the disk is saturated.

#### Disk utilisation

- `%util` is the percentage of time that the device had at least one request in progress.
- For one spinning disk, 100% means it is saturated.
- For SSD (Solid State Drive), NVMe (Non-Volatile Memory Express) and virtual disks, which serve many requests in parallel, 100% `%util` does **not** mean full.
- Use latency (`r_await`, `w_await`) and queue size (`aqu-sz`) to judge saturation on these devices.

#### Filesystem performance

| Factor | Effect |
|--------|--------|
| `fsync()` | Forces data to disk before it returns. Databases call it often, so write latency matters a lot. |
| Journaling | ext4 and XFS write a journal before they change metadata. This adds small writes. |
| Direct I/O (`O_DIRECT`) | Skips the page cache. Every read goes to the disk. |
| Free space and fragmentation | A nearly full file system works harder to find free blocks. |
| Many small files | Each file needs metadata reads and writes. |

#### Block-layer bottlenecks

- A **bottleneck** is the one place in a system that limits the speed of the whole system.
- In the block layer, the request can wait before it ever reaches the device: in the I/O (Input/Output) scheduler queue, or because a cgroup I/O (Input/Output) limit (`io.max`) makes it wait.
- With `blktrace` you see each request's events: `Q` (queued), `D` (sent to the device) and `C` (completed).
- A long `Q` (queued) to `D` (dispatched to the device) time means the wait is in the block layer.
- A long `D` (dispatched to the device) to `C` (completed) time means the device is slow.

#### Using iostat

```bash
iostat -dxz 1
```

- Read these columns first: `r/s` and `w/s` (IOPS), `rkB/s` and `wkB/s` (throughput), `r_await` and `w_await` (latency), `aqu-sz` (queue), `%util` (busy time).
- Ignore the first report: it shows averages since boot.

---

**Tools used in this module**

| Tool                                                    | What it is                                                       | Use it when                                                                     |
|---------------------------------------------------------|------------------------------------------------------------------|---------------------------------------------------------------------------------|
| `iostat -x`                                             | Per-device IOPS (Input/Output Operations Per Second), throughput, latency, queue size and utilisation | First look at any disk question                                                 |
| `fio`                                                   | Flexible I/O (Input/Output) benchmark                                           | You need to measure what a disk can do, or create a known I/O (Input/Output) load              |
| `/proc/meminfo` (Dirty, Writeback), `sysctl vm.dirty_*` | Dirty page counts and the writeback thresholds                   | Writes are fast, then suddenly stall                                            |
| `systemd-run -p IOReadIOPSMax=...` (cgroup `io.max`)    | Limits IOPS (Input/Output Operations Per Second) or bandwidth for a group of processes                | You need a slow disk for a lab, or want to protect one workload from another    |
| `/proc/pressure/io`                                     | I/O (Input/Output) PSI (Pressure Stall Information): the share of time tasks stall waiting for I/O (Input/Output)           | You need to know how much work is lost to I/O (Input/Output) waits                             |
| `blktrace`, `blkparse`                                  | Record every block request event, then print them                | You need per-request detail on where time goes between queue, driver and device |

For every lab in this module, set `DISK` first (see "Find your disk device name" in the [course README](../README.md#find-your-disk-device-name)). Each lab below also sets it for you.

### Lab 7.1: Reading iostat

#### What you will learn

`iostat -x` is the first tool for any disk question. In this lab you will learn what each column means, and which columns show **throughput**, **latency**, **queueing** and **utilisation**.

#### Before you begin

- Set the name of your disk in this terminal. VirtualBox uses `sda`, UTM on Apple Silicon uses `vda`:

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1); echo $DISK
```

  Run this again in every new terminal.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| IOPS (Input/Output Operations Per Second) | I/O (Input/Output) operations per second: the number of read or write requests finished each second. |
| Throughput | The amount of data moved per second, for example kB/s. |
| Latency (await) | The time for one request, from when it enters the queue until it finishes. |
| Queue depth | The number of requests in flight (waiting or being served) at the same time. |
| Merge | The kernel joins two requests for neighbouring disk blocks into one larger request. |
| Flush | A request that tells the disk to write its own internal cache to permanent storage. |

---

#### Step 1: Run iostat for your disk

```bash
iostat -dx $DISK 2 3
```

| Part | Meaning |
|------|---------|
| `-d` | Show only the device report (no CPU (Central Processing Unit) summary). |
| `-x` | Extended statistics: all columns. |
| `$DISK` | Only your disk. |
| `2 3` | Every 2 seconds, 3 times. |

**The first report is the average since boot. Skip it.**

**Sample output (idle system, last report):**

```text
Device            r/s     rkB/s   rrqm/s  %rrqm r_await rareq-sz     w/s     wkB/s   wrqm/s  %wrqm w_await wareq-sz     d/s     dkB/s   drqm/s  %drqm d_await dareq-sz     f/s f_await  aqu-sz  %util
sda              0.00      0.00     0.00   0.00    0.00     0.00    3.50     30.00     4.00  53.33    0.86     8.57    0.00      0.00     0.00   0.00    0.00     0.00    1.50    0.67    0.00   0.40
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Device` | Disk name. |
| `r/s` | Read requests per second. |
| `rkB/s` | KB read per second. |
| `rrqm/s` | Read requests merged per second. |
| `%rrqm` | Percent of read requests that were merged. |
| `r_await` | Average time of a read request, including queue time, in ms. |
| `rareq-sz` | Average size of a read request, in KB. |
| `w/s` | Write requests per second. |
| `wkB/s` | KB written per second. |
| `wrqm/s` | Write requests merged per second. |
| `%wrqm` | Percent of write requests that were merged. |
| `w_await` | Average time of a write request, including queue time, in ms. |
| `wareq-sz` | Average size of a write request, in KB. |
| `d/s` | Discard requests per second. |
| `dkB/s` | KB discarded per second. |
| `drqm/s` | Discard requests merged per second. |
| `%drqm` | Percent of discard requests merged. |
| `d_await` | Average time of a discard request, in ms. |
| `dareq-sz` | Average size of a discard request, in KB. |
| `f/s` | Flush requests per second. |
| `f_await` | Average time of a flush request, in ms. |
| `aqu-sz` | Average number of requests waiting or in progress (queue size). |
| `%util` | Percent of time the device was busy. |

---

#### Step 2: Learn the columns

The `r` columns are reads, `w` columns are writes, `d` columns are discards (the filesystem tells the SSD (Solid State Drive) that blocks are free), and `f` columns are flushes.

| Column | Meaning | What to watch |
|--------|---------|---------------|
| `r/s`, `w/s` | Reads and writes finished per second (IOPS). | Compare with what the device can do. |
| `rkB/s`, `wkB/s` | Throughput in kB per second. | Compare with the device bandwidth. |
| `r_await`, `w_await` | Average time per request in ms: queue time plus service time. | **The main latency signal.** |
| `rareq-sz`, `wareq-sz` | Average request size in kB. | Small (4 kB): random I/O (Input/Output). Large (128 kB or more): sequential I/O (Input/Output). |
| `rrqm/s`, `wrqm/s` | Requests merged per second, before they reach the device. | Many merges: sequential access. |
| `aqu-sz` | Average number of requests in flight. | Queue depth. |
| `%util` | Percent of time the device had at least one request in flight. | Near 100 on a spinning disk means full. On an SSD (Solid State Drive) or a virtual disk it **does not** mean full, because they serve many requests in parallel (see Lab 7.2). |
| `f/s`, `f_await` | Flush requests per second, and their average time. | High with programs that call `fsync` often (see Lab 7.4). |

#### Summary

| Question | Columns |
|----------|---------|
| How much work? | `r/s`, `w/s`, `rkB/s`, `wkB/s` |
| How fast is each request? | `r_await`, `w_await` |
| How many requests wait? | `aqu-sz` |
| Random or sequential? | `rareq-sz`, `wareq-sz`, merges |

---

### Lab 7.2: IOPS and latency with fio

#### What you will learn

You will measure random 4 KiB (kibibytes) reads with `fio` two times: with 1 request in flight (queue depth 1), then with 32 requests in flight (queue depth 32). You will see that:

- `%util` near 100 does not mean the disk is full.
- More requests in flight give more IOPS (Input/Output Operations Per Second), but each request takes longer.

#### Before you begin

- Set the name of your disk in this terminal. VirtualBox uses `sda`, UTM on Apple Silicon uses `vda`:

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1); echo $DISK
```

  Run this again in every new terminal.
- You need **two terminals**, and about 2 GB of free disk space.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Percentile | The 99th percentile (p99) latency is the value that 99% of requests are faster than. It shows the latency of the slowest 1% of requests. |
| `libaio` | Linux asynchronous I/O (Input/Output). A program can send many requests without waiting for each one. |
| Direct I/O (Input/Output) | Reads and writes that skip the page cache and go straight to the disk. |

---

#### Step 0: Create the test file fio.dat (Terminal 1)

`fio` reads from a 2 GB test file. Create the file with `dd`:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
dd if=/dev/urandom of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat bs=1M count=2048 conv=fsync status=progress
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat
```

| Part | Meaning |
|------|---------|
| `dd` | Copies data, one block at a time. Here it creates a file. |
| `if=/dev/urandom` | Input file. `/dev/urandom` is a special file that returns random bytes. |
| `of=.../fio.dat` | Output file. `dd` creates this file. |
| `bs=1M` | Each block is 1 MiB (mebibyte, 1,048,576 bytes). |
| `count=2048` | Write 2048 blocks. 2048 x 1 MiB = 2 GiB. `ls -lh` shows it as `2.0G`. |
| `conv=fsync` | Write all data to the disk before `dd` ends. |
| `status=progress` | Show the progress while `dd` runs. |
| `ls -lh` | Show the file and its size in a human-readable unit. |

**Sample output:**

```text
2048+0 records in
2048+0 records out
2147483648 bytes (2.1 GB, 2.0 GiB) copied, 9.84 s, 218 MB/s
-rw-rw-r-- 1 jegan jegan 2.0G Dec 10 10:02 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `2048+0 records in` / `out` | `dd` read and wrote 2048 full blocks of 1 MiB. `+0` means no partial blocks. |
| `9.84 s, 218 MB/s` | Time taken and write speed. Your numbers will be different. |
| `2.0G` | The test file is ready. |

If `dd` says `No space left on device`, the disk is full. Check the free space with `df -h ~`. You need about 2 GB.

---

#### Step 1: Run fio at queue depth 1 (Terminal 1)

```bash
fio --name=qd1 --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat --size=2G --rw=randread --bs=4k \
    --direct=1 --ioengine=libaio --iodepth=1 --runtime=30 --time_based --group_reporting
```

| Part | Meaning |
|------|---------|
| `--name=qd1` | A name for this test. |
| `--filename=... --size=2G` | Read from the 2 GB test file you created in Step 0. |
| `--rw=randread` | Random reads. |
| `--bs=4k` | Each read is 4 KiB (kibibytes). |
| `--direct=1` | Skip the page cache, so every read goes to the disk. |
| `--ioengine=libaio` | Use asynchronous I/O (Input/Output). |
| `--iodepth=1` | Keep 1 request in flight. |
| `--runtime=30 --time_based` | Run for 30 seconds. |
| `--group_reporting` | Print one summary for the whole test. |

---

#### Step 2: Watch the disk while fio runs (Terminal 2)

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1)
iostat -dx $DISK 2
```

Press `Ctrl+C` when `fio` finishes.

**Sample output (iostat during the run, columns shortened):**

```text
Device            r/s     rkB/s   rrqm/s  %rrqm r_await rareq-sz     w/s  ...  aqu-sz  %util
sda           4198.50  16794.00     0.00   0.00    0.23     4.00    1.00  ...    0.97  96.20
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Device` | Disk name. |
| `r/s` | Read requests per second. |
| `rkB/s` | KB read per second. |
| `rrqm/s` | Read requests merged per second. |
| `%rrqm` | Percent of read requests that were merged. |
| `r_await` | Average time of a read request, including queue time, in ms. |
| `rareq-sz` | Average size of a read request, in KB. |
| `w/s` | Write requests per second. |
| `aqu-sz` | Average number of requests waiting or in progress (queue size). |
| `%util` | Percent of time the device was busy. |

---

#### Step 3: Read the fio result (Terminal 1)

**Sample output (extract):**

```text
qd1: (groupid=0, jobs=1): err= 0: pid=9561: Mon Dec  8 11:05:13 2026
  read: IOPS=4210, BW=16.4MiB/s (17.2MB/s)(493MiB/30001msec)
    slat (usec): min=3, max=211, avg= 6.80, stdev= 2.90
    clat (usec): min=88, max=14210, avg=229.41, stdev=101.22
     lat (usec): min=93, max=14219, avg=236.21, stdev=101.50
    clat percentiles (usec):
     |  1.00th=[  117],  5.00th=[  139], 10.00th=[  155], 20.00th=[  178],
     | 30.00th=[  194], 40.00th=[  208], 50.00th=[  221], 60.00th=[  233],
     | 70.00th=[  249], 80.00th=[  269], 90.00th=[  306], 95.00th=[  347],
     | 99.00th=[  515], 99.50th=[  644], 99.90th=[ 1287], 99.95th=[ 2008],
     | 99.99th=[ 6194]
  cpu          : usr=1.62%, sys=6.91%, ctx=126301, majf=0, minf=13
  IO depths    : 1=100.0%, 2=0.0%, 4=0.0%, 8=0.0%, 16=0.0%, 32=0.0%, >=64=0.0%
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `IOPS=4210` | 4,210 reads per second. |
| `BW=16.4MiB/s` | Bandwidth (throughput). 4,210 x 4 KiB (kibibytes) = 16.4 MiB (mebibytes)/s. |
| `slat` | Submission latency: time to send the request to the kernel. |
| `clat` | Completion latency: time from sending until the request finished. |
| `lat` | Total latency: `slat` + `clat`. Average 236 microseconds (0.24 ms (milliseconds)). |
| `clat percentiles` | 50% of reads took under 221 us (microseconds). 99% took under 515 us (microseconds). 99.9% took under 1,287 us (microseconds). |
| `IO depths: 1=100.0%` | All the time, exactly 1 request was in flight. |

In iostat, `%util` was 96%, and `aqu-sz` was about 1.

---

#### Step 4: Run fio at queue depth 32 (Terminal 1)

```bash
fio --name=qd32 --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat --size=2G --rw=randread --bs=4k \
    --direct=1 --ioengine=libaio --iodepth=32 --runtime=30 --time_based --group_reporting | grep -E 'IOPS|clat \(|99.00th'
```

The only change is `--iodepth=32`. `grep` keeps only the IOPS (Input/Output Operations Per Second), the average `clat` and the 99th percentile lines.

**Sample output:**

```text
  read: IOPS=38.1k, BW=149MiB/s (156MB/s)(4466MiB/30001msec)
    clat (usec): min=142, max=21052, avg=838.20, stdev=410.11
     | 99.00th=[ 2147], 99.50th=[ 2802], 99.90th=[ 5145], 99.95th=[ 6587],
```

---

#### Step 5: Compare the two tests

| | Queue depth 1 | Queue depth 32 |
|-|---------------|----------------|
| IOPS (Input/Output Operations Per Second) | 4,210 | 38,100 (9 times more) |
| Average latency | 0.23 ms (milliseconds) | 0.84 ms (3.7 times more) |
| p99 latency | 0.52 ms (milliseconds) | 2.15 ms (milliseconds) |
| `%util` | 96% | about 100% |

**Conclusions:**

1. At queue depth 1, `%util` was 96%, but the disk could do 9 times more work. **`%util` near 100 did not mean the disk was full.** SSDs (Solid State Drives) and virtual disks serve many requests in parallel. `%util` only means "at least one request was in flight".
2. More requests in flight gave more IOPS (Input/Output Operations Per Second), but each request took longer. **Throughput and latency trade against each other.**
3. Read the percentiles, not only the average. The 99.9th percentile is the latency that your slowest users get.

Keep `fio.dat`. You need it in Lab 7.5.

---

### Lab 7.3: Queue depth and Little's Law

#### What you will learn

**Little's Law** connects three numbers in any queue:

> requests in flight = arrival rate x time in the system

For a disk, this means:

> `aqu-sz` = IOPS (Input/Output Operations Per Second) x `await` (in seconds)

You will use it to check that the numbers in `iostat` agree, and to tell a **slow device** from a **long queue**.

#### Before you begin

- You finished Lab 7.2.
- Set the name of your disk in this terminal. VirtualBox uses `sda`, UTM on Apple Silicon uses `vda`:

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1); echo $DISK
```

  Run this again in every new terminal.
- Time needed: 10 minutes.

---

#### Step 1: Check the Lab 7.2 numbers with Little's Law

At queue depth 32, `fio` measured 38,100 IOPS (Input/Output Operations Per Second) and an average latency of 0.838 ms (0.000838 seconds).

```text
aqu-sz = IOPS x await = 38,100 x 0.000838 = 31.9
```

The result is 31.9, which matches `iodepth=32`. Do the same calculation for queue depth 1: 4,210 x 0.000229 = 0.96. This matches `aqu-sz` 0.97 in iostat.

---

#### Step 2: Use the law to read any iostat line

| You see in iostat | Meaning |
|-------------------|---------|
| `aqu-sz` high, `await` high, IOPS (Input/Output Operations Per Second) low | Requests wait in a queue in front of a slow device. |
| `aqu-sz` about 1, `await` high | The device itself is slow for each request. |
| `aqu-sz` high, `await` low, IOPS (Input/Output Operations Per Second) high | The device is busy but keeps up. Healthy. |

If the three numbers do not agree with Little's Law, check that you read the same interval for all of them.

---

#### Step 3: Read the queue sizes

```bash
cat /sys/block/$DISK/queue/nr_requests
cat /sys/block/$DISK/device/queue_depth 2>/dev/null
```

| File | Meaning |
|------|---------|
| `queue/nr_requests` | The size of the block layer queue in the kernel. |
| `device/queue_depth` | The size of the device's own queue. A SATA (Serial ATA) disk in VirtualBox shows 32. Some virtual disks do not have this file. `2>/dev/null` does not show the error. |

---

### Lab 7.4: Writes, fsync and filesystem behaviour

#### What you will learn

- **Buffered writes** go into the page cache in RAM (Random Access Memory). The kernel writes them to the disk later. This is called **writeback**. The program does not wait for the disk.
- **`fsync`** is a system call that tells the kernel: "write my data to the disk now, and wait until it is safe". Databases call it at every commit.

In this lab you will see how much slower writes are with `fsync`, and how writeback keeps disk latency away from the application.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2` exists.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Dirty page | A page in the page cache that was changed but is not yet on disk. |
| Writeback | The kernel writes dirty pages to the disk in the background. |
| Inode | The filesystem object that describes one file. Each filesystem has a fixed or limited number of inodes. |

---

#### Step 0: Create the test file

```bash
dd if=/dev/zero of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat bs=1M count=512 conv=fsync status=progress
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat
```

**What this command does:** it creates the 512 MB test file `w.dat` for Steps 1 and 2. `conv=fsync` writes the file to the disk before `dd` ends. `ls -lh` must show `512M`.

---

#### Step 1: Buffered writes

```bash
fio --name=buffered --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat --size=512M --rw=write --bs=4k \
    --ioengine=psync --runtime=20 --time_based | grep -E 'write:| lat \((n|u|m)sec\)'
```

| Part | Meaning |
|------|---------|
| `--rw=write` | Sequential writes. |
| `--ioengine=psync` | Normal `pwrite` system calls, one at a time. |
| No `--direct=1` | Writes go into the page cache. |
| `grep -E 'write:\| lat \((n\|u\|m)sec\)'` | Keep the summary line and the total latency line. `fio` prints latency in `nsec`, `usec` or `msec` (nanoseconds, microseconds or milliseconds), whichever fits the numbers. |

---

#### Step 2: The same writes with fsync after each one

```bash
fio --name=fsync --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat --size=512M --rw=write --bs=4k \
    --ioengine=psync --fsync=1 --runtime=20 --time_based | grep -E 'write:| lat \((n|u|m)sec\)|sync \((n|u|m)sec\)'
```

`--fsync=1` calls `fsync` after every write, like a database commit.

**Sample output (Step 1, then Step 2):**

```text
  write: IOPS=312k, BW=1219MiB/s (1278MB/s)(23.8GiB/20001msec); 0 zone resets
     lat (usec): min=1, max=31209, avg= 2.81, stdev=41.30
  write: IOPS=1641, BW=6564KiB/s (6722kB/s)(128MiB/20001msec); 0 zone resets
     lat (usec): min=4, max=2210, avg= 9.40, stdev= 8.12
    sync (usec): min=318, max=18820, avg=598.30, stdev=290.71
```

**How to read the output:**

| | Buffered | With fsync |
|-|----------|------------|
| IOPS (Input/Output Operations Per Second) | 312,000 | 1,641 |
| Write latency | 2.8 us (microseconds) | 9.4 us (microseconds) |
| `sync` latency | none | 598 us (0.6 ms (milliseconds)) on average |

Buffered writes only copied data into memory, so they were very fast. With `fsync`, each write waited for the disk, and the rate fell to 1,641 per second.

**In an investigation:** when an application becomes slower after a storage change, check if it calls `fsync`. Count its system calls with:

```bash
sudo strace -c -f -p <PID>
```

Press `Ctrl+C` after a few seconds. Look for `fsync` or `fdatasync` in the table.

---

#### Step 3: Check dirty pages and writeback settings

```bash
grep -E 'Dirty|Writeback:' /proc/meminfo
sysctl vm.dirty_ratio vm.dirty_background_ratio vm.dirty_expire_centisecs
```

**Sample output:**

```text
Dirty:             89120 kB
Writeback:             0 kB
vm.dirty_ratio = 20
vm.dirty_background_ratio = 10
vm.dirty_expire_centisecs = 3000
```

| Setting | Meaning |
|---------|---------|
| `Dirty` | Data in RAM (Random Access Memory) waiting to be written. |
| `Writeback` | Data being written now. |
| `vm.dirty_background_ratio = 10` | When dirty pages reach 10% of available memory, background writeback starts. |
| `vm.dirty_ratio = 20` | When dirty pages reach 20%, a program that writes **must wait** and help write. Writes are fast, then suddenly stall. |
| `vm.dirty_expire_centisecs = 3000` | A dirty page older than 3000 hundredths of a second (30 seconds) is written back. |

---

#### Step 4: Check the filesystem

```bash
df -hT /; df -i /
findmnt -no OPTIONS /
```

| Command | What it shows |
|---------|---------------|
| `df -hT /` | Size, used and free space, and the filesystem type (`-T`), for example `ext4`. |
| `df -i /` | Inodes: total, used and free. |
| `findmnt -no OPTIONS /` | The mount options of `/`, for example `rw,relatime`. |

**Important:** a filesystem with free space but **100% of inodes used** also fails with "No space left on device". This happens when there are millions of very small files. Always check `df -i` too.

---

#### Cleanup

```bash
rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat
```

---

### Lab 7.5: Simulating a slow disk and finding block-layer bottlenecks

#### What you will learn

You will limit a workload to 200 read IOPS (Input/Output Operations Per Second) with the **cgroup v2 I/O (Input/Output) controller**. Then you will look at the problem from three places:

1. `iostat`: the device statistics.
2. PSI (Pressure Stall Information) for the cgroup: how much the workload waits.
3. `blktrace`: each block request.

You will see that the device can look healthy while the workload waits all the time.

#### Before you begin

- The 2 GB test file `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat` from Lab 7.2 exists. Check with `ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat`. If it does not exist, create it (Lab 7.2, Step 0):

```bash
dd if=/dev/urandom of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat bs=1M count=2048 conv=fsync status=progress
```

- Set the name of your disk in this terminal. VirtualBox uses `sda`, UTM on Apple Silicon uses `vda`:

```bash
DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1); echo $DISK
```

  Run this again in every new terminal.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Block layer | The part of the kernel between filesystems and disk drivers. It queues, merges and sends block requests. |
| `io.max` | A cgroup v2 file that limits the IOPS (Input/Output Operations Per Second) or bandwidth of a cgroup on one device. |
| `blktrace` | A tool that records every event of every block request. `blkparse` prints the records as text. |

---

#### Step 1: Start a workload limited to 200 read IOPS

```bash
sudo systemd-run --unit=slowio -p User=$USER -p "IOReadIOPSMax=/dev/$DISK 200" \
  fio --name=slow --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat --size=2G --rw=randread \
      --bs=4k --direct=1 --ioengine=libaio --iodepth=16 --runtime=60 --time_based
sleep 5
```

| Part | Meaning |
|------|---------|
| `--unit=slowio` | Run `fio` as the service `slowio`, in its own cgroup. |
| `-p User=$USER` | Run `fio` as your user, not as root. `$USER` is your Linux user name, for example `jegan`. |
| `-p "IOReadIOPSMax=/dev/$DISK 200"` | The cgroup can do at most 200 read requests per second on this disk. |
| `--iodepth=16` | `fio` tries to keep 16 requests in flight. |
| `--runtime=60` | Run for 60 seconds. Do Steps 2 to 4 within this time. |

---

#### Step 2: Check the limit and the cgroup pressure

```bash
cat /sys/fs/cgroup/system.slice/slowio.service/io.max
cat /sys/fs/cgroup/system.slice/slowio.service/io.pressure
```

**Sample output:**

```text
8:0 rbps=max wbps=max riops=200 wiops=max
some avg10=98.70 avg60=31.02 avg300=6.91 total=6102231
full avg10=98.70 avg60=31.02 avg300=6.91 total=6102188
```

| Value | Meaning |
|-------|---------|
| `8:0` | The device number of the disk (major 8, minor 0 = `sda`). |
| `riops=200` | Read IOPS (Input/Output Operations Per Second) limit: 200. The other limits are `max` (no limit). |
| `io.pressure some avg10=98.70` | The tasks in this cgroup waited for I/O (Input/Output) 99% of the last 10 seconds. |

---

#### Step 3: Look at the device with iostat

```bash
iostat -dx $DISK 2 2 | tail -2
```

**Sample output (columns shortened):**

```text
sda            200.00    800.00     0.00   0.00    0.24     4.00    2.00  ...    0.05   4.80
```

**How to read the output:** 200 reads per second, `r_await` 0.24 ms (milliseconds), `aqu-sz` 0.05, `%util` 5%. **The device looks healthy.**

The limit is **above the device**, in the block layer. So device statistics do not show it. A cloud disk with a provisioned IOPS (Input/Output Operations Per Second) limit behaves the same way: low latency on the device inside the VM (Virtual Machine), but requests wait before they are allowed to go. You see the problem only in:

- the cgroup `io.pressure`, and
- the application's own latency (for `fio`, the `clat` value).

---

#### Step 4: Look at the block requests with blktrace

Run this while `slowio` is still running:

```bash
sudo blktrace -d /dev/$DISK -w 2 -o - | blkparse -i - | head -12
```

| Part | Meaning |
|------|---------|
| `blktrace -d /dev/$DISK` | Trace this disk. |
| `-w 2` | Stop after 2 seconds. |
| `-o -` | Write the binary trace to standard output. |
| `blkparse -i -` | Read the trace from standard input and print it as text. |

**Sample output:**

```text
  8,0    2        1     0.000000000  9812  Q   R 18220544 + 8 [fio]
  8,0    2        2     0.000002110  9812  G   R 18220544 + 8 [fio]
  8,0    2        3     0.000003422  9812  P   N [fio]
  8,0    2        4     0.000004002  9812  I   R 18220544 + 8 [fio]
  8,0    2        5     0.000004890  9812  D   R 18220544 + 8 [fio]
  8,0    1        1     0.000233810     0  C   R 18220544 + 8 [0]
```

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `8,0` | Device number. |
| `2` | The CPU (Central Processing Unit) that recorded the event. |
| `1`, `2`, ... | Sequence number. |
| `0.000000000` | Time in seconds since the trace started. |
| `9812` | PID (Process ID). |
| `Q`, `G`, `P`, `I`, `D`, `C` | The action. The next table explains each letter. |
| `R` | Read. |
| `18220544 + 8` | Start sector and number of 512-byte sectors (8 x 512 = 4 KiB (kibibytes)). |

**Actions for one request:**

| Letter | Action |
|--------|--------|
| `Q` | Queued: the request enters the block layer. |
| `G` | Get request: the kernel allocates a request structure. |
| `P` | Plug: requests are held briefly so they can be merged. |
| `I` | Inserted into the I/O (Input/Output) scheduler. |
| `D` | Dispatched (sent) to the device. |
| `C` | Completed by the device. |

- **`D` (dispatched to the device) to `C` (completed)** is device time: 0.000233810 - 0.000004890 = 0.23 ms (milliseconds).
- **`Q` (queued) to `D` (dispatched to the device)** is time in the block layer: about 5 microseconds.

When `Q` (queued) to `D` (dispatched to the device) is large and `D` (dispatched to the device) to `C` (completed) is small, the bottleneck is in the block layer queue, above the device. When `D` (dispatched to the device) to `C` (completed) is large, the device is slow.

In this lab, both are small. The cgroup limit holds requests back **before** the `Q` (queued) event, so `blktrace` only shows that requests arrive slowly: about 200 per second. The cgroup `io.pressure` from Step 2 is the evidence that the workload waits. For a longer capture, the tool `btt` calculates the average `Q` (queued) to `D` (dispatched to the device) and `D` (dispatched to the device) to `C` (completed) times for you.

---

#### Cleanup

```bash
sudo systemctl stop slowio 2>/dev/null; rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/w.dat
```

#### Summary

| Where you look | What it shows in this lab |
|----------------|---------------------------|
| `iostat` | The device is healthy. |
| cgroup `io.pressure` | The workload waits 99% of the time. |
| `blktrace` | Requests arrive slowly. Each one is fast on the device. |
| Conclusion | The limit is above the device. |

---

## Module 8: Network and Resource Diagnostics

### Module 8 theory

#### Socket and connection analysis

- A **socket** is the kernel object that a program uses to send and receive network data.
- A TCP (Transmission Control Protocol) connection is identified by four values: local IP (Internet Protocol: the protocol that gives each host a network address), local port, remote IP (Internet Protocol), remote port.
- `ss` (socket statistics) lists sockets and their state.

| Command | Shows |
|---------|-------|
| `ss -tan` | All TCP (Transmission Control Protocol) sockets with numeric addresses. |
| `ss -tlnp` | Listening TCP (Transmission Control Protocol) sockets and the process that owns each one. |
| `ss -ti` | Internal TCP (Transmission Control Protocol) details per connection: RTT (Round-Trip Time: the time for a packet to reach the other host and for the answer to come back), retransmissions, congestion window. |
| `ss -s` | A summary count by state. |

- For listening sockets, `Recv-Q` is the number of connections waiting for the application to accept them.
- If it stays near the `Send-Q` value (the backlog size), the application does not accept connections fast enough.

#### TCP connection states

| State | Meaning | Common problem |
|-------|---------|----------------|
| `LISTEN` | A server waits for new connections. | |
| `SYN-SENT` | A client sent a connection request and waits for the answer. | Many of these: the server is unreachable or slow. |
| `SYN-RECV` | A server received a request and answered. | Many of these: a SYN (Synchronise: the first packet of a new TCP connection) flood, or the client cannot reach back. |
| `ESTABLISHED` | The connection is open. | |
| `CLOSE-WAIT` | The other side closed the connection. This side has not closed it yet. | Many of these: an application bug, it does not close sockets. |
| `TIME-WAIT` | This side closed the connection and waits about 60 seconds before the port can be reused. | Many thousands: many short connections, consider keep-alive. |
| `FIN-WAIT-1`, `FIN-WAIT-2` | This side is closing and waits for the other side. | |

#### Network latency

- **Round-trip time** (RTT) is the time for a packet to go to the other host and for the answer to come back.
- `ping` measures it with ICMP (Internet Control Message Protocol: the protocol that ping uses), and `ss -ti` shows the RTT (Round-Trip Time) that TCP (Transmission Control Protocol) measures for each connection.
- A new HTTPS (Hypertext Transfer Protocol Secure: HTTP encrypted with TLS) connection needs several round trips before the first byte of data: the TCP handshake, the TLS (Transport Layer Security: the encryption used by HTTPS) handshake, then the request. So a 40 ms (milliseconds) RTT (Round-Trip Time) can add 120 ms (milliseconds) or more to a request.
- Connection reuse (keep-alive) removes most of this.

#### Retransmissions

- When TCP (Transmission Control Protocol) does not receive an acknowledgement in time, it sends the data again. This is a **retransmission**.
- On Linux the minimum retransmission timeout is 200 ms (milliseconds), and a lost connection request (SYN) waits 1 second before it is sent again.
- So even 1% packet loss can add hundreds of milliseconds to some requests.
- Count retransmissions with `nstat -az TcpRetransSegs` or `sar -n ETCP 1`.

#### DNS delays

- Most requests start with a DNS (Domain Name System) lookup to turn a name into an IP (Internet Protocol) address.
- The default timeout in `/etc/resolv.conf` is 5 seconds.
- When the first DNS (Domain Name System) server does not answer, every lookup waits 5 seconds before it tries again.
- A request that is slow by "exactly 5 seconds" is usually a DNS (Domain Name System) problem.
- Test with `dig`, and look at the `Query time` line.
- On Ubuntu, `systemd-resolved` is the local DNS (Domain Name System) cache (`resolvectl status`).

#### Resource contention

- **Contention** is when two or more workloads compete for the same resource: CPU (Central Processing Unit), memory, disk, network, or a lock.
- One busy workload, for example a backup or a batch job, can slow down another service that has no problem of its own.
- To find contention, look for a second workload that started at the same time as the problem.

#### cgroups

- **cgroups** (control groups) are a kernel feature that groups processes and limits and measures their use of resources.
- Ubuntu uses cgroup v2: one tree under `/sys/fs/cgroup`. systemd puts each service in its own cgroup.

| Controller | Example limit file | Meaning |
|------------|--------------------|---------|
| cpu | `cpu.max` | CPU (Central Processing Unit) quota per period, for example `50000 100000` = half a CPU (Central Processing Unit). |
| cpu | `cpu.weight` | Relative CPU (Central Processing Unit) share when CPUs (Central Processing Units) are busy. |
| memory | `memory.max`, `memory.high` | Hard memory limit, and a softer limit that starts reclaim. |
| io | `io.max` | Limit on IOPS (Input/Output Operations Per Second) or bytes per second for a device. |
| pids | `pids.max` | Maximum number of processes. |

- `systemd-cgtop` shows the resource use of each cgroup, live.
- `systemd-run -p CPUQuota=50%` starts a command in a new cgroup with a limit.

#### Pressure Stall Information

- **PSI** (Pressure Stall Information) measures how much time tasks lose because they wait for a resource.
- It exists for CPU (Central Processing Unit), memory and I/O (Input/Output), system-wide in `/proc/pressure/` and per cgroup in `cpu.pressure`, `memory.pressure` and `io.pressure`.

```text
some avg10=8.50 avg60=3.20 avg300=1.10 total=12345678
full avg10=2.00 avg60=0.80 avg300=0.30 total=2345678
```

| Field | Meaning |
|-------|---------|
| `some` | Percentage of time that at least one task was waiting. |
| `full` | Percentage of time that all non-idle tasks were waiting at the same time (no useful work at all). For CPU (Central Processing Unit) at the system level this line is always 0. |
| `avg10`, `avg60`, `avg300` | Averages over 10, 60 and 300 seconds. |
| `total` | Total waiting time in microseconds since boot. |

#### Network tools

| Tool | Use |
|------|-----|
| `ss` | Sockets, states, queues, per-connection TCP (Transmission Control Protocol) details. |
| `ip -s link`, `ip addr`, `ip route` | Interfaces with error and drop counters, addresses, routes. |
| `nstat` | Kernel network counters (TCP, UDP (User Datagram Protocol: a network protocol that sends single messages with no connection), IP (Internet Protocol)), shown as changes since the last run. |
| `sar -n DEV`, `sar -n TCP,ETCP` | Interface throughput, TCP (Transmission Control Protocol) connection rates and errors, with history. |

---

**Tools used in this module**

| Tool                                             | What it is                                                                | Use it when                                                                             |
|--------------------------------------------------|---------------------------------------------------------------------------|-----------------------------------------------------------------------------------------|
| `ip`                                             | Shows and configures interfaces, addresses, routes and network namespaces | You check link state and routes, or build the test network                              |
| `ss`                                             | Lists sockets with their state, queues and TCP (Transmission Control Protocol) internals (`-ti`)          | You count connection states, find listeners, or read RTT (Round-Trip Time) and retransmits per connection |
| `tc` with `netem`                                | Traffic control. The netem qdisc adds delay, jitter and loss              | You need to simulate a slow or lossy network                                            |
| `ping`                                           | Measures round-trip time with ICMP (Internet Control Message Protocol)                                        | First check of latency and packet loss to a host                                        |
| `nstat`, `sar -n DEV,TCP,ETCP`                   | System-wide network counters and rates                                    | You need retransmission, timeout and traffic numbers over time                          |
| `iperf3`                                         | Network throughput test                                                   | You want to measure bandwidth or create network load                                    |
| `resolvectl`, `getent`                           | Query the system resolver the way applications do                         | Name lookups seem slow or wrong                                                         |
| `systemd-run -p CPUWeight=...`, `/sys/fs/cgroup` | Runs a command in its own cgroup, with limits you can read back           | You need to share or cap resources between workloads and read per-group pressure        |

### Lab 8.0: Build a small test network

#### What you will learn

All network faults in this course go on a **private virtual link**, so your SSH (Secure Shell) session and internet access are not affected. In this lab you build that link with a script:

- A **network namespace** called `backend`, with address `10.10.0.2`.
- A **veth pair** that joins the VM (`10.10.0.1`) to the namespace.
- A small web server (port 9090) and an `iperf3` server (port 5201) inside the namespace.

You will use this network in Labs 8.1 to 8.3 and in the Day 2 investigation.

#### Before you begin

- Time needed: 10 minutes.

Files for this lab: [`netlab.sh`](scripts/netlab.sh). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Network namespace | A separate copy of the network stack: its own interfaces, addresses, routes and sockets. Processes inside it see only its network. |
| veth pair | Two virtual network interfaces joined like the two ends of a cable. A packet sent into one end comes out of the other end. |
| `iperf3` | A tool that measures network throughput between a client and a server. |

---

#### Step 1: Create the script

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh <<'EOF'
#!/usr/bin/env bash
# netlab.sh up|down : private test network 10.10.0.1 <-> 10.10.0.2 (namespace backend)
set -e
if [ "$1" = down ]; then
  ip netns pids backend 2>/dev/null | xargs -r kill
  ip link del veth-app 2>/dev/null || true
  ip netns del backend 2>/dev/null || true
  exit 0
fi
ip netns add backend
ip link add veth-app type veth peer name veth-be
ip link set veth-be netns backend
ip addr add 10.10.0.1/24 dev veth-app
ip link set veth-app up
ip netns exec backend ip addr add 10.10.0.2/24 dev veth-be
ip netns exec backend ip link set veth-be up
ip netns exec backend ip link set lo up
mkdir -p /tmp/www; head -c 20000 /dev/urandom > /tmp/www/item.bin
ip netns exec backend nohup python3 -m http.server 9090 --bind 10.10.0.2 --directory /tmp/www >/dev/null 2>&1 &
ip netns exec backend nohup iperf3 -s -B 10.10.0.2 >/dev/null 2>&1 &
sleep 1
echo "backend ready on 10.10.0.2 (http 9090, iperf3 5201)"
EOF
chmod +x ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh
```

**What the script does:**

| Line | Meaning |
|------|---------|
| `set -e` | Stop at the first command that fails. |
| `if [ "$1" = down ]; then ... fi` | With the argument `down`: stop the servers, delete the link and the namespace, then exit. |
| `ip netns add backend` | Create the namespace `backend`. |
| `ip link add veth-app type veth peer name veth-be` | Create the veth pair: `veth-app` and `veth-be`. |
| `ip link set veth-be netns backend` | Move `veth-be` into the namespace. |
| `ip addr add 10.10.0.1/24 dev veth-app` | Give the VM (Virtual Machine) end the address `10.10.0.1`. |
| `ip netns exec backend ip addr add 10.10.0.2/24 ...` | Run a command inside the namespace: give `veth-be` the address `10.10.0.2`. |
| `ip link set ... up` | Turn the interfaces on. |
| `head -c 20000 /dev/urandom > /tmp/www/item.bin` | Create a 20 KB file for the web server. |
| `python3 -m http.server 9090 ...` | Start a simple web server on port 9090 inside the namespace. |
| `iperf3 -s -B 10.10.0.2` | Start an `iperf3` server (`-s`) on that address (`-B` bind). |
| `nohup ... &` | Run in the background, and keep running after the script ends. |

---

#### Step 2: Start the test network

```bash
sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh up
```

**Expected output:**

```text
backend ready on 10.10.0.2 (http 9090, iperf3 5201)
```

---

#### Step 3: Check the link and test it

```bash
ip -br addr show veth-app
ping -c 3 10.10.0.2
```

| Part | Meaning |
|------|---------|
| `ip -br addr show veth-app` | Show the address of `veth-app` in brief (`-br`) format. |
| `ping -c 3 10.10.0.2` | Send 3 ping packets to the backend. |

**Sample output:**

```text
veth-app         UP             10.10.0.1/24 fe80::5c3a:8eff:fe21:7a10/64
PING 10.10.0.2 (10.10.0.2) 56(84) bytes of data.
64 bytes from 10.10.0.2: icmp_seq=1 ttl=64 time=0.061 ms
64 bytes from 10.10.0.2: icmp_seq=2 ttl=64 time=0.048 ms
64 bytes from 10.10.0.2: icmp_seq=3 ttl=64 time=0.052 ms
```

The link is `UP`, and the round-trip time is about 0.05 ms (milliseconds). This is the baseline for Lab 8.3.

---

#### Note: after a reboot

The namespace is removed when the VM (Virtual Machine) restarts. Run `sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh up` again after a restart. To remove it by hand: `sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down`.

---

### Lab 8.1: ip and ss basics

#### What you will learn

- `ip` shows interfaces, addresses and routes.
- `ss` (socket statistics) lists sockets: their state, queues, and the process that owns them.

In this lab you will list interfaces, routes and sockets, and find which process listens on which port.

#### Before you begin

- The test network from Lab 8.0 is up: `ping -c 1 10.10.0.2` works.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Socket | One end of a network connection, inside a process. |
| Listening socket | A socket that waits for new incoming connections on a port. |
| Backlog | The maximum number of new connections that can wait to be accepted by the application. |

---

#### Step 1: Interfaces and their counters

```bash
ip -br link
ip -s link show veth-app
```

| Part | Meaning |
|------|---------|
| `ip -br link` | One line for each interface: name, state, MAC address. |
| `ip -s link show veth-app` | Statistics (`-s`) for one interface: bytes, packets, errors and dropped packets, for receive (RX) and transmit (TX). |

---

#### Step 2: Find the route to a host

```bash
ip route get 10.10.0.2
```

This shows which interface and source address the kernel uses to reach `10.10.0.2`. Here it is `dev veth-app src 10.10.0.1`.

---

#### Step 3: Socket summary

```bash
ss -s
```

**Sample output:**

```text
Total: 812
TCP:   9 (estab 2, closed 0, orphaned 0, timewait 0)

Transport Total     IP        IPv6
RAW   1         0         1
UDP   6         4         2
TCP   9         6         3
```

This counts all sockets, and shows how many TCP (Transmission Control Protocol) connections are established (`estab`) or in TIME-WAIT (`timewait`).

---

#### Step 4: List listening TCP sockets with their process

```bash
ss -tlnp
```

| Option | Meaning |
|--------|---------|
| `-t` | TCP (Transmission Control Protocol) only. |
| `-l` | Listening sockets only. |
| `-n` | Show numbers for ports and addresses, not names. |
| `-p` | Show the process that owns each socket. Some processes are shown only with `sudo`. |

**Sample output:**

```text
State   Recv-Q  Send-Q   Local Address:Port    Peer Address:Port  Process
LISTEN  0       4096     127.0.0.53%lo:53           0.0.0.0:*
LISTEN  0       128            0.0.0.0:22           0.0.0.0:*
LISTEN  0       4096         127.0.0.1:631          0.0.0.0:*
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `State` | TCP (Transmission Control Protocol) connection state. |
| `Recv-Q` | Bytes received but not yet read by the application (for LISTEN: connections waiting to be accepted). |
| `Send-Q` | Bytes sent but not yet acknowledged (for LISTEN: the backlog size). |
| `Local Address:Port` | Address and port on this host. |
| `Peer Address:Port` | Address and port of the other side. |
| `Process` | Process that owns the socket. |

| Port | Service |
|------|---------|
| 53 on `127.0.0.53` | `systemd-resolved`, the local DNS (Domain Name System) cache. |
| 22 | SSH (Secure Shell) server. |
| 631 | CUPS, the printing service. |

---

#### Step 5: List all TCP sockets

```bash
ss -tanp | head
```

`-a` shows all sockets (listening and connected).

---

#### How to read Recv-Q and Send-Q

The meaning depends on the socket state.

| Socket | `Recv-Q` | `Send-Q` |
|--------|----------|----------|
| `LISTEN` | Connections waiting to be accepted by the application. | The backlog size. |
| `ESTAB` | Data received but **not yet read by the application**. | Data sent but **not yet acknowledged by the peer**. |

What to watch:

- **LISTEN:** if `Recv-Q` reaches `Send-Q`, new connections are dropped. `nstat` shows this as `TcpExtListenOverflows`.
- **ESTAB, growing `Recv-Q`:** the application is slow to read.
- **ESTAB, growing `Send-Q`:** the network or the peer is slow.

---

### Lab 8.2: TCP connection states

#### What you will learn

Every TCP (Transmission Control Protocol) connection moves through **states**, from opening to closing. When many connections are stuck in one state, the state tells you the cause. In this lab you will create three states on purpose:

- `TIME-WAIT`
- `CLOSE-WAIT`
- `SYN-SENT`

#### Before you begin

- The test network from Lab 8.0 is up: `ping -c 1 10.10.0.2` works.
- Time needed: 15 minutes.

Files for this lab: [`closewait.py`](scripts/closewait.py). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| SYN (Synchronise) | The first packet of a new TCP (Transmission Control Protocol) connection: "I want to connect". |
| ACK | Acknowledgement: "I received your data". |
| FIN | "I have finished sending, and I want to close." |
| Keep-alive (HTTP) | The client uses one connection for many requests, instead of opening a new one for each request. |

---

#### Step 1: Create TIME-WAIT connections

```bash
for i in $(seq 200); do curl -s -o /dev/null http://10.10.0.2:9090/item.bin; done
ss -Htan state time-wait | wc -l
sudo ip netns exec backend ss -Htan state time-wait | wc -l
```

| Part | Meaning |
|------|---------|
| `for i in $(seq 200); do curl ...; done` | Send 200 short HTTP (Hypertext Transfer Protocol) requests. Each `curl` opens and closes its own connection. |
| `ss -Htan state time-wait` | List TCP (Transmission Control Protocol) sockets in state TIME-WAIT. `-H` does not print the header line. |
| `wc -l` | Count them. |
| `sudo ip netns exec backend ss ...` | The same count inside the `backend` namespace: the server side of the connections. |

**Sample output:**

```text
55
172
```

The side that closes the connection first keeps it in **TIME-WAIT for 60 seconds**. This makes sure late packets from the old connection do not mix with a new one. Here both sides close: the Python server closes after it sends the reply, and `curl` closes after it reads it. So most TIME-WAIT entries are on the server side (172), some are on the VM (Virtual Machine) side (55), and a few connections are in TIME-WAIT on both sides. Your numbers will be different, but the two numbers together are about 200 or more. Run the `ss` commands again after 60 seconds: both counts drop to 0.

---

#### Step 2: Create a server that never closes connections

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/closewait.py <<'EOF'
import socket
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(('127.0.0.1', 7070)); s.listen(100)
keep = []
while True:
    c, _ = s.accept(); keep.append(c)   # bug: never reads, never closes
EOF
python3 ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/closewait.py &
```

The server accepts each connection, keeps it in a list, and **never closes it**. This is a bug on purpose.

---

#### Step 3: Connect and close from the client side

```bash
for i in $(seq 20); do timeout 1 bash -c 'exec 3<>/dev/tcp/127.0.0.1/7070; exec 3>&-'; done
ss -tanp state close-wait '( sport = :7070 )' | head -4
```

| Part | Meaning |
|------|---------|
| `exec 3<>/dev/tcp/127.0.0.1/7070` | A bash feature: open a TCP (Transmission Control Protocol) connection to port 7070 as file descriptor 3. |
| `exec 3>&-` | Close file descriptor 3: the client closes the connection (sends FIN (Finish)). |
| `timeout 1` | Stop the command after 1 second if it hangs. |
| `state close-wait '( sport = :7070 )'` | Show only CLOSE-WAIT sockets whose source port is 7070. |

**Sample output:**

```text
Recv-Q  Send-Q   Local Address:Port    Peer Address:Port   Process
1       0            127.0.0.1:7070       127.0.0.1:51822   users:(("python3",pid=9930,fd=4))
1       0            127.0.0.1:7070       127.0.0.1:51824   users:(("python3",pid=9930,fd=5))
1       0            127.0.0.1:7070       127.0.0.1:51830   users:(("python3",pid=9930,fd=6))
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Recv-Q` | Bytes received but not yet read by the application (for LISTEN: connections waiting to be accepted). |
| `Send-Q` | Bytes sent but not yet acknowledged (for LISTEN: the backlog size). |
| `Local Address:Port` | Address and port on this host. |
| `Peer Address:Port` | Address and port of the other side. |
| `Process` | Process that owns the socket. |

**How to read the output:** the client closed each connection, but the server (`python3`, PID (Process ID) 9930) did not. Each connection stays in **CLOSE-WAIT** and uses one file descriptor (`fd=4`, `fd=5`, ...). `Recv-Q 1` is the FIN (Finish) from the client that the application never read.

**Many CLOSE-WAIT sockets always mean an application bug:** a missing `close()`. Over time, the process runs out of file descriptors (see Lab 6.3).

---

#### Step 4: Create a SYN-SENT connection

```bash
timeout 5 curl -s http://10.10.0.99:80/ &
sleep 1; ss -tan state syn-sent
```

`10.10.0.99` does not exist, so nothing answers.

**Sample output:**

```text
Recv-Q  Send-Q   Local Address:Port    Peer Address:Port   Process
0       1            10.10.0.1:43120      10.10.0.99:80
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Recv-Q` | Bytes received but not yet read by the application (for LISTEN: connections waiting to be accepted). |
| `Send-Q` | Bytes sent but not yet acknowledged (for LISTEN: the backlog size). |
| `Local Address:Port` | Address and port on this host. |
| `Peer Address:Port` | Address and port of the other side. |
| `Process` | Process that owns the socket. |

The client sent SYN (Synchronise) and waits for an answer. Many SYN-SENT sockets mean the peer is down, a firewall drops the packets, or the route is wrong.

---

#### Step 5: Learn the common states

| State | Meaning | Usual cause when there are many |
|-------|---------|----------------------------------|
| `ESTAB` | Connection is open. | Normal. Compare with your baseline. |
| `TIME-WAIT` | This side closed first. It waits 60 s. | Many short connections, no keep-alive. Usually harmless. |
| `CLOSE-WAIT` | The peer closed. This application has not closed yet. | Application bug: missing `close()`. Leaks file descriptors. |
| `SYN-SENT` | SYN (Synchronise) sent, no answer yet. | Peer down, firewall drops packets, routing problem. |
| `SYN-RECV` | SYN (Synchronise) received, waiting for the final ACK (Acknowledgement). | SYN (Synchronise) flood attack, or a slow client network. |
| `FIN-WAIT-2` | This side closed, waiting for the peer to close. | The peer application does not close. |

---

#### Cleanup

```bash
pkill -f closewait.py
```

---

### Lab 8.3: Network latency and retransmissions

#### What you will learn

You will add **delay** and **packet loss** to the test network with `netem`. Then you will find them with four tools: `ping`, `ss -ti`, `nstat` and `sar -n`. You will also see how much loss and delay reduce TCP (Transmission Control Protocol) throughput.

#### Before you begin

- The test network from Lab 8.0 is up: `ping -c 1 10.10.0.2` works.
- You need **two terminals**.
- Time needed: 20 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| RTT | Round-trip time: the time for a packet to go to the peer and for the answer to come back. |
| Jitter | Variation in delay from one packet to the next. |
| Retransmission | TCP (Transmission Control Protocol) sends a segment again because no acknowledgement came back in time. |
| RTO | Retransmission timeout: how long TCP (Transmission Control Protocol) waits before it sends a segment again. |
| Congestion window (cwnd) | The amount of data TCP (Transmission Control Protocol) may send before it must wait for acknowledgements. TCP (Transmission Control Protocol) makes it smaller after a loss. |
| qdisc | Queueing discipline. The part of the kernel that queues packets on an interface. `netem` is a qdisc that adds delay and loss. |

---

#### Step 1: Measure the baseline

```bash
nstat -n
iperf3 -c 10.10.0.2 -t 10 | tail -4
nstat | grep -E 'TcpRetransSegs|TcpOutSegs|TcpExtTCPLostRetransmit|TcpExtTCPTimeouts'
```

| Command | Meaning |
|---------|---------|
| `nstat -n` | Reset the `nstat` history. The next `nstat` shows only new counts. `-n` prints nothing now. |
| `iperf3 -c 10.10.0.2 -t 10` | Run a throughput test as a client (`-c`) to the backend for 10 seconds. |
| `nstat \| grep ...` | Show the TCP (Transmission Control Protocol) counters that changed during the test. |

**Sample output (iperf3):**

```text
[ ID] Interval           Transfer     Bitrate         Retr
[  5]   0.00-10.00  sec  21.4 GBytes  18.4 Gbits/sec    0             sender
```

18.4 Gbit/s and 0 retransmissions (`Retr`). This is the healthy baseline.

---

#### Step 2: Add delay and loss

```bash
sudo tc qdisc add dev veth-app root netem delay 40ms 10ms loss 2%
tc -s qdisc show dev veth-app
```

| Part | Meaning |
|------|---------|
| `tc qdisc add dev veth-app root` | Add a qdisc to `veth-app`, for packets that leave the VM (Virtual Machine) towards the backend. |
| `netem` | Network emulator. |
| `delay 40ms 10ms` | Add 40 ms (milliseconds) delay, with 10 ms (milliseconds) jitter (random variation). |
| `loss 2%` | Drop 2% of packets at random. |
| `tc -s qdisc show` | Show the qdisc and its statistics (`-s`): packets sent and dropped. |

---

#### Step 3: Measure with ping

```bash
ping -c 10 -q 10.10.0.2
```

`-q` (quiet) shows only the summary.

**Sample output:**

```text
--- 10.10.0.2 ping statistics ---
10 packets transmitted, 10 received, 0% packet loss, time 9012ms
rtt min/avg/max/mdev = 31.208/41.905/52.330/6.114 ms
```

The RTT (Round-Trip Time) went from 0.05 ms (milliseconds) to about 42 ms (milliseconds), with 6 ms (milliseconds) variation (`mdev`). `netem` on `veth-app` delays only one direction, so the delay appears once in the round trip. With only 10 packets, you may see 0% loss. Send more packets to see the 2% loss.

---

#### Step 4: Run iperf3 again (Terminal 1)

```bash
nstat -n; iperf3 -c 10.10.0.2 -t 10 | tail -4
nstat | grep -E 'TcpRetransSegs|TcpOutSegs|TcpExtTCPLostRetransmit|TcpExtTCPTimeouts'
```

---

#### Step 5: Look inside the connection (Terminal 2, during the iperf3 test)

```bash
ss -ti dst 10.10.0.2
sar -n TCP,ETCP 2 3
```

| Part | Meaning |
|------|---------|
| `ss -ti` | TCP (Transmission Control Protocol) sockets (`-t`) with internal TCP (Transmission Control Protocol) information (`-i`). |
| `dst 10.10.0.2` | Only connections to this address. |
| `sar -n TCP,ETCP 2 3` | TCP (Transmission Control Protocol) and TCP (Transmission Control Protocol) error rates, every 2 seconds, 3 times. |

---

#### Step 6: Read the results

**iperf3 after the fault:**

```text
[  5]   0.00-10.00  sec  9.12 MBytes  7.65 Mbits/sec  132             sender
```

Throughput fell from 18.4 Gbit/s to 7.65 Mbit/s, with 132 retransmissions. TCP (Transmission Control Protocol) reduces its sending rate after every loss, and with a longer RTT (Round-Trip Time) it takes longer to recover.

**ss -ti:**

```text
ESTAB 0 1301120 10.10.0.1:51234 10.10.0.2:5201
     cubic wscale:7,7 rto:252 rtt:45.12/8.41 ato:40 mss:1448 pmtu:1500 rcvmss:536 advmss:1448 cwnd:14 ssthresh:10 bytes_sent:6201344 bytes_retrans:191136 bytes_acked:5101122 segs_out:4290 segs_in:2210 data_segs_out:4288 send 3.59Mbps lastsnd:4 lastrcv:9120 lastack:4 pacing_rate 4.31Mbps delivery_rate 3.98Mbps busy:9116ms unacked:899 retrans:1/132 lost:1 sacked:61 reordering:9 rcv_space:14480 rcv_ssthresh:64088 minrtt:30.877
```

| Field | Meaning |
|-------|---------|
| `cubic` | The congestion control algorithm. |
| `rto:252` | Retransmission timeout: 252 ms (milliseconds). |
| `rtt:45.12/8.41` | Smoothed RTT (Round-Trip Time) 45.12 ms (milliseconds), variation 8.41 ms (milliseconds). |
| `cwnd:14` | Congestion window: 14 segments. Small, because of the losses. |
| `bytes_retrans:191136` | Bytes sent again. |
| `retrans:1/132` | 1 retransmission not yet acknowledged / 132 in total. |
| `minrtt:30.877` | The lowest RTT (Round-Trip Time) seen. |

A small `cwnd` with many retransmissions means **loss limits the throughput**.

**nstat:**

```text
TcpOutSegs                      6890               0.0
TcpRetransSegs                  132                0.0
TcpExtTCPLostRetransmit         4                  0.0
TcpExtTCPTimeouts               3                  0.0
```

| Counter | Meaning |
|---------|---------|
| `TcpOutSegs` | Segments sent. |
| `TcpRetransSegs` | Segments sent again. |
| `TcpExtTCPLostRetransmit` | Retransmissions that were lost too. |
| `TcpExtTCPTimeouts` | Retransmission timeouts. These cost a lot of time: the sender waited a full RTO (here 252 ms (milliseconds)) before it sent again. |

**Retransmission rate** = `TcpRetransSegs` / `TcpOutSegs` = 132 / 6890 = 1.9%. Above about 1%, users see slow responses.

**sar -n ETCP:**

```text
11:42:10 AM  atmptf/s  estres/s retrans/s isegerr/s   orsts/s
11:42:12 AM      0.00      0.00     13.50      0.00      0.00
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `atmptf/s` | Failed TCP (Transmission Control Protocol) connection attempts per second. |
| `estres/s` | Established TCP (Transmission Control Protocol) connections reset per second. |
| `retrans/s` | TCP (Transmission Control Protocol) segments sent again (retransmitted) per second. |
| `isegerr/s` | Bad TCP (Transmission Control Protocol) segments received per second. |
| `orsts/s` | TCP (Transmission Control Protocol) resets sent per second. |

13.5 retransmissions per second. `sar` gives you the rate over time, so you can see when the problem started.

---

#### Cleanup

Remove the fault:

```bash
sudo tc qdisc del dev veth-app root
```

#### Summary

| Tool | What it shows |
|------|---------------|
| `ping` | RTT (Round-Trip Time) and loss to a host. |
| `ss -ti` | RTT (Round-Trip Time), retransmissions and congestion window for each connection. |
| `nstat` | System-wide TCP (Transmission Control Protocol) counters, including retransmissions and timeouts. |
| `sar -n TCP,ETCP` | TCP (Transmission Control Protocol) rates over time. |

---

### Lab 8.4: DNS delays

#### What you will learn

Before a program can connect to a host name, it must look up the IP (Internet Protocol) address with **DNS (Domain Name System)**. If DNS (Domain Name System) is slow, **every new connection** is slow. In this lab you will measure DNS (Domain Name System) lookup time, then add a delay to DNS (Domain Name System) packets and see the effect.

#### Before you begin

- The VM (Virtual Machine) has internet access.
- Time needed: 15 minutes.
- **I may run Steps 3 to 6 as a demo**, because they change the main network interface of the VM (Virtual Machine).

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| DNS | Domain Name System. It translates names such as `ubuntu.com` into IP (Internet Protocol) addresses. |
| Resolver | The service that sends DNS (Domain Name System) queries. On Ubuntu it is `systemd-resolved`, at `127.0.0.53`. It also keeps a cache of answers. |
| Upstream DNS (Domain Name System) server | The DNS (Domain Name System) server that the local resolver asks when the answer is not in its cache. |
| `getent hosts` | Looks up a name the same way most applications do (through the system resolver). |

---

#### Step 1: Find your DNS server

```bash
resolvectl status | grep -E 'Current DNS|DNS Servers' | head -3
```

**Sample output:**

```text
Current DNS Server: 10.0.2.3
       DNS Servers: 10.0.2.3
```

`10.0.2.3` is the DNS (Domain Name System) server of VirtualBox NAT (Network Address Translation: rewriting addresses of packets as they pass a router). UTM shows a different address.

---

#### Step 2: Measure a normal lookup

```bash
time getent hosts ubuntu.com
dig ubuntu.com | grep -E 'Query time|SERVER'
```

| Command | What it does |
|---------|--------------|
| `time getent hosts ubuntu.com` | Look up the name as an application would, and time it. |
| `dig ubuntu.com` | Send a DNS (Domain Name System) query and show the full answer, including the query time and the server used. |

**Sample output:**

```text
185.125.190.20    ubuntu.com

real    0m0.031s
;; Query time: 0 msec
;; SERVER: 127.0.0.53#53(127.0.0.53) (UDP)
```

The answer came from the local `systemd-resolved` cache in 0 ms (milliseconds).

---

#### Step 3: Add 800 ms delay to DNS packets only

```bash
IF=$(ip route show default | awk '{print $5; exit}')
sudo tc qdisc add dev $IF root handle 1: prio
sudo tc qdisc add dev $IF parent 1:3 handle 30: netem delay 800ms
sudo tc filter add dev $IF protocol ip parent 1:0 prio 1 u32 match ip dport 53 0xffff flowid 1:3
```

| Command | What it does |
|---------|--------------|
| `IF=...` | Save the name of the main interface (for example `enp0s3`). |
| `tc qdisc add ... root handle 1: prio` | Add a `prio` qdisc with 3 bands (queues). Normal traffic uses bands 1 and 2. |
| `tc qdisc add ... parent 1:3 ... netem delay 800ms` | Add 800 ms (milliseconds) delay to band 3 only. |
| `tc filter add ... match ip dport 53 0xffff flowid 1:3` | Send packets with destination port 53 (DNS) to band 3. |

Only DNS (Domain Name System) packets that leave the VM (Virtual Machine) are delayed. Other traffic is not changed.

---

#### Step 4: Measure lookups with the delay

```bash
sudo resolvectl flush-caches
time getent hosts github.com
time getent hosts github.com
```

`resolvectl flush-caches` empties the resolver cache, so the first lookup must go to the upstream server.

**Sample output:**

```text
140.82.112.4    github.com
real    0m0.822s

140.82.112.4    github.com
real    0m0.006s
```

The first lookup took 822 ms (milliseconds), because it went through the delay. The second came from the cache in 6 ms (milliseconds).

---

#### Step 5: See DNS time as part of a web request

```bash
sudo resolvectl flush-caches
curl -s -o /dev/null -w 'dns=%{time_namelookup} connect=%{time_connect} tls=%{time_appconnect} first_byte=%{time_starttransfer} total=%{time_total}\n' https://github.com/
```

`curl -w` prints the time at the end of each stage, in seconds from the start.

| Value | Meaning |
|-------|---------|
| `time_namelookup` | DNS (Domain Name System) lookup finished. |
| `time_connect` | TCP (Transmission Control Protocol) connection open. |
| `time_appconnect` | TLS (HTTPS) handshake finished. |
| `time_starttransfer` | First byte of the answer received. |
| `time_total` | Everything finished. |

**Sample output:**

```text
dns=0.818342 connect=0.835110 tls=0.872004 first_byte=1.233210 total=1.402118
```

DNS (Domain Name System) took 0.82 seconds of the 1.40 second total: more than half.

**In production**, slow DNS (Domain Name System) looks like this:

- "The first request is slow, the retry is fast" (the second request uses the cache).
- A fixed extra delay on every new connection, when the application does not cache lookups.

Check the resolver cache with `resolvectl statistics`: it shows cache hits and misses.

---

#### Cleanup

Remove the fault:

```bash
sudo tc qdisc del dev $IF root
```

If you opened a new terminal, set `IF` again first: `IF=$(ip route show default | awk '{print $5; exit}')`

---

### Lab 8.5: Resource contention with cgroups and PSI

#### What you will learn

When two workloads compete for the same CPUs (Central Processing Units), **cgroups** decide how the CPU (Central Processing Unit) time is shared. In this lab you will run two workloads in separate cgroups, give them different **CPU (Central Processing Unit) weights**, and read the CPU (Central Processing Unit) pressure of each cgroup.

#### Before you begin

- No other load is running: `pgrep -a stress-ng` lists nothing.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `CPUWeight` | A systemd setting (cgroup file `cpu.weight`, 1 to 10000, default 100). When cgroups compete, CPU (Central Processing Unit) time is shared in proportion to their weights. |
| `cpu.max` | A hard limit (quota) on CPU (Central Processing Unit) time. When a cgroup reaches it, its tasks must wait. This is **throttling**. |
| `systemd-cgtop` | A `top`-like view of cgroups instead of processes. |

---

#### Step 1: Start two workloads with different weights

```bash
sudo systemd-run --unit=team-a -p CPUWeight=100 stress-ng --cpu $(nproc) --timeout 120s
sudo systemd-run --unit=team-b -p CPUWeight=400 stress-ng --cpu $(nproc) --timeout 120s
sleep 15
```

**What the numbers mean:**

| Number | 4-CPU lab VM (Virtual Machine) | 24-CPU laptop | Meaning |
|--------|------|------|---------|
| `$(nproc)` workers in each team | 4 | 24 | Each team starts one worker for each CPU (Central Processing Unit). |
| Workers in total | 8 | 48 | Two times the number of CPUs (Central Processing Units). The two teams must share the CPUs (Central Processing Units), so the weights decide who gets more. |
| `team-b` share: 400 / (100 + 400) | 80% = 3.2 CPUs (Central Processing Units) | 80% = 19.2 CPUs (Central Processing Units) | `team-b` gets 4 times the CPU (Central Processing Unit) time of `team-a`. |
| `team-a` share: 100 / (100 + 400) | 20% = 0.8 CPU (Central Processing Unit) | 20% = 4.8 CPUs (Central Processing Units) | `team-a` waits for a CPU (Central Processing Unit) most of the time. |

**What you will see:**

- `vmstat 1`: column `r` (runnable tasks) is about 2 x the number of CPUs (Central Processing Units): about 8 on the lab VM (Virtual Machine), 48 on my laptop. Column `id` (idle) is 0.
- `cpu.pressure` of `team-a`: `some avg10` is about 80%. Its tasks wait for a CPU (Central Processing Unit) about 80% of the time.
- `cpu.pressure` of `team-b`: `some avg10` is about 20%.
- `cpu.stat`: `nr_throttled` stays 0 for both teams. A weight never throttles. Only a quota (`cpu.max`) throttles.

**With a fixed number instead:** with `--cpu 4` on my 24-CPU laptop, the two teams start only 8 workers for 24 CPUs (Central Processing Units). Every worker gets its own CPU (Central Processing Unit). There is no contention, so both teams get 100% of what they ask, the weights change nothing, and the pressure stays near 0%. You would see no difference between `team-a` and `team-b`.

Each workload starts one worker for each CPU (Central Processing Unit), so each one wants all the CPUs (Central Processing Units). `team-b` has 4 times the weight of `team-a`.

---

#### Step 2: Read the cgroup files

```bash
for u in team-a team-b; do
  echo "== $u"; G=/sys/fs/cgroup/system.slice/$u.service
  cat $G/cpu.weight; grep -E 'usage_usec|throttled' $G/cpu.stat; head -1 $G/cpu.pressure
done
```

| File | Meaning |
|------|---------|
| `cpu.weight` | The weight of the cgroup. |
| `cpu.stat` `usage_usec` | Total CPU (Central Processing Unit) time used by the cgroup, in microseconds. |
| `cpu.stat` `nr_throttled`, `throttled_usec` | How many times, and for how long, the cgroup was throttled by `cpu.max`. |
| `cpu.pressure` | CPU (Central Processing Unit) PSI (Pressure Stall Information) for this cgroup only. |

**Sample output:**

```text
== team-a
100
usage_usec 11920312
nr_throttled 0
throttled_usec 0
some avg10=79.84 avg60=40.11 avg300=9.88 total=11622011
== team-b
400
usage_usec 47811004
nr_throttled 0
throttled_usec 0
some avg10=19.92 avg60=10.40 avg300=2.51 total=2901230
```

---

#### Step 3: See the CPU share with systemd-cgtop

```bash
systemd-cgtop -b -n 1 --order=cpu | head -6
```

| Option | Meaning |
|--------|---------|
| `-b` | Batch mode: plain text. |
| `-n 1` | One report, then exit. |
| `--order=cpu` | Sort by CPU (Central Processing Unit) use. |

**Sample output:**

```text
Control Group                       Tasks   %CPU   Memory  Input/s Output/s
/                                     402  398.9     2.1G        -        -
system.slice                          121  396.2   890.1M        -        -
system.slice/team-b.service             5  318.7    11.2M        -        -
system.slice/team-a.service             5   79.8    10.9M        -        -
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Control Group` | The cgroup path. |
| `Tasks` | Number of tasks in the cgroup. |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `Memory` | Memory used by the cgroup. |
| `Input/s` | Bytes read per second. |
| `Output/s` | Bytes written per second. |

---

#### Step 4: Read the results

| | team-a | team-b |
|-|--------|--------|
| Weight | 100 | 400 |
| CPU (Central Processing Unit) use | 80% (0.8 CPU (Central Processing Unit)) | 319% (3.2 CPUs (Central Processing Units)) |
| CPU (Central Processing Unit) pressure (`some avg10`) | 80% | 20% |
| Throttled | 0 | 0 |

- With weights 100 and 400, `team-b` gets 4 times the CPU (Central Processing Unit) of `team-a`: 400 / (100 + 400) = 80% of the CPUs (Central Processing Units). On the 4-CPU lab VM (Virtual Machine) that is 3.2 CPUs (Central Processing Units). On my 24-CPU laptop it is 19.2 CPUs (Central Processing Units).
- `team-a` has 80% CPU (Central Processing Unit) pressure: its tasks wait for a CPU (Central Processing Unit) most of the time.
- **Weight shares CPU (Central Processing Unit) only when there is contention. It never throttles**, so `nr_throttled` stays 0. Throttling comes from `cpu.max` (a quota). You used it on Day 1, and you will see it again in Module 19.

---

#### PSI at two levels

| Level | Files | Question it answers |
|-------|-------|---------------------|
| Whole system | `/proc/pressure/cpu`, `memory`, `io` | Is the host short of a resource? |
| One cgroup | `cpu.pressure`, `memory.pressure`, `io.pressure` in the cgroup folder | Which workload suffers? |

---

#### Cleanup

```bash
sudo systemctl stop team-a team-b 2>/dev/null
```

---

## Day 2 Hands-on Investigation: The slow checkout

### The scenario

The checkout service reads product data from a local catalog file, and calls a pricing backend over the network. Normally a request takes about 95 ms (milliseconds). Since late morning, requests take 300 ms (milliseconds) to over 1 second. The operations team sees warnings for **memory, disk and network at the same time**. Three teams each blame another team.

Your task: find the real root cause with evidence, and explain each of the three symptoms.

### What you will learn

- Split a slow request into its stages, to see which stage became slower.
- Decide which resource (memory, disk, network or a cgroup limit) causes the slowdown.
- Tell the root cause apart from its effects, when several alarms fire at the same time.

### Before you begin

- You finished Lab 1.1 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh`), Lab 4.1 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh`) and Lab 8.0 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh`).
- Set `DISK` in your terminal: `DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1)`
- You need about 2 GB of free disk space.
- Time needed: 75 minutes.

Files for this investigation: [`checkout.py`](scripts/checkout.py), [`measure2.sh`](scripts/measure2.sh). The steps below create the same files with `cat`, so you can use either.

---

### Part A: Setup (everyone)

#### Step A1: Start the test network with a normal 40 ms delay

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down 2>/dev/null; sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh up
sudo tc qdisc add dev veth-app root netem delay 40ms 10ms
```

The pricing backend is in another data centre. About 40 ms (milliseconds) round trip is **normal** here. The `netem` delay simulates this distance.

#### Step A2: Create a 2 GB catalog file

```bash
dd if=/dev/urandom of=catalog.dat bs=1M count=2048 status=none
```

#### Step A3: Create the checkout service

```bash
cat > checkout.py <<'EOF'
#!/usr/bin/env python3
# checkout.py: 64 random catalog reads + 1 backend call per request; reports time per stage
import http.server, socketserver, os, random, time, urllib.request
CATALOG = os.path.expanduser('~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat')
BACKEND = 'http://10.10.0.2:9090/item.bin'
fd = os.open(CATALOG, os.O_RDONLY)
blocks = os.fstat(fd).st_size // 4096
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t0 = time.perf_counter()
        for _ in range(64):
            os.pread(fd, 4096, random.randrange(blocks) * 4096)
        t1 = time.perf_counter()
        urllib.request.urlopen(BACKEND, timeout=10).read()
        t2 = time.perf_counter()
        body = f"catalog={1000*(t1-t0):.1f}ms backend={1000*(t2-t1):.1f}ms\n".encode()
        self.send_response(200); self.send_header('Content-Length', str(len(body)))
        self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('127.0.0.1', 8081), H) as s:
    s.serve_forever()
EOF
```

**What the service does for each request:**

| Stage | What happens | Reported as |
|-------|--------------|-------------|
| 1 | Read 64 random 4 KiB (kibibytes) blocks from the catalog file (`os.pread`). | `catalog=...ms` |
| 2 | Call the pricing backend over the network (`urlopen`). | `backend=...ms` |

#### Step A4: Create the measurement script

```bash
cat > measure2.sh <<'EOF'
#!/usr/bin/env bash
# measure2.sh: N requests, average per stage and total
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -w ' total=%{time_total}\n' http://127.0.0.1:8081/
done | paste -d' ' - - | tr '=' ' ' | sed 's/ms//g' | awk '{c+=$2; b+=$4; t+=$6*1000; n++}
  END {printf "requests=%d catalog_avg=%.0fms backend_avg=%.0fms total_avg=%.0fms\n", n, c/n, b/n, t/n}'
EOF
chmod +x checkout.py measure2.sh
```

The script sends N requests and prints the average time of each stage and of the whole request. The service ends its answer with a new line, so `curl` prints the `total=` value on a second line. `paste -d' ' - -` joins each pair of lines into one line before `awk` adds up the numbers.

#### Step A5: Start the service, warm the cache and measure

```bash
sudo systemd-run --unit=checkout -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/checkout.py
cat catalog.dat > /dev/null
./measure2.sh 30 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day2-healthy.txt
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh 120 &
```

| Command | What it does |
|---------|--------------|
| `systemd-run --unit=checkout` | Start the service. |
| `cat catalog.dat > /dev/null` | Read the whole file once, so it is in the page cache, as in normal operation. |
| `./measure2.sh 30` | Measure 30 healthy requests and save the result. |
| `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh 120 &` | Record a 2-minute healthy baseline in the background, for later comparison. |

**Sample output (healthy):**

```text
requests=30 catalog_avg=1ms backend_avg=87ms total_avg=95ms
```

The backend stage takes about 87 ms (milliseconds): two network round trips of about 42 ms (milliseconds) each (one to open the TCP (Transmission Control Protocol) connection, one for the request and answer). **Write these numbers down.**

Now wait. I will start the problem on your VM (Virtual Machine).

| Version | What happens |
|---------|--------------|
| Trainer version (my laptop, 24 CPUs, 64 GB) | I start the problem on my laptop with the same scripts. They size themselves from the number of CPUs (Central Processing Units) and the RAM (Random Access Memory). I wait about 5 minutes before I show the next step. |
| Trainee version (lab VM (Virtual Machine)) | I start the problem on your VM (Virtual Machine). Wait about 5 minutes, until I tell you to go on. Do not stop any process that you did not start. |

---

### Part B: Investigation steps

Save every output in `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`. After each step, write one sentence: what you saw, and what it rules in or rules out.

#### Step 1: Confirm and split the symptom

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
./measure2.sh 20 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day2-slow.txt
cat ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day2-healthy.txt
```

**Sample output:**

```text
requests=20 catalog_avg=412ms backend_avg=96ms total_avg=522ms
requests=30 catalog_avg=1ms backend_avg=87ms total_avg=95ms
```

**How to read the output:**

| Stage | Healthy | Now |
|-------|---------|-----|
| catalog (local file reads) | 1 ms (milliseconds) | 412 ms (milliseconds) |
| backend (network) | 87 ms (milliseconds) | 96 ms (milliseconds) |

**Most of the slowdown is in the local file reads.** The network stage changed only a little.

#### Step 2: Run the first-60-seconds script

```bash
sudo -v
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh
less $(ls -t ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/first60-*.txt | head -1)
```

**Sample output (extract):**

```text
### uptime
 11:58:12 up  3:18,  2 users,  load average: 3.92, 3.10, 1.84

### vmstat 1 5
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
 1  3 1622108 118220   1102  98114 6210 7022 31420  7180 9120 8810  3 22 31 44  0  0
 0  4 1640312 121004    980  97210 5822 6812 30110  6950 8930 8560  2 21 32 45  0  0

### free -m
               total        used        free      shared  buff/cache   available
Mem:            7939        7600         115          41         210         214
Swap:           4095        1584        2511
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `r` | Tasks running or waiting for a CPU (Central Processing Unit). |
| `b` | Tasks blocked, usually waiting for disk I/O (Input/Output). |
| `swpd` | Swap space used, in KB. |
| `free` | Free memory, in KB. |
| `buff` | Memory used for block device buffers, in KB. |
| `cache` | Memory used for the page cache, in KB. |
| `si` | Memory swapped in from disk, KB per second. |
| `so` | Memory swapped out to disk, KB per second. |
| `bi` | Blocks read from disk per second. |
| `bo` | Blocks written to disk per second. |
| `in` | Interrupts per second. |
| `cs` | Context switches per second. |
| `us` | Percent of CPU (Central Processing Unit) time in user code. |
| `sy` | Percent of CPU (Central Processing Unit) time in kernel code. |
| `id` | Percent of CPU (Central Processing Unit) time idle. |
| `wa` | Percent of CPU (Central Processing Unit) time idle while waiting for I/O (Input/Output). |
| `st` | Percent of CPU (Central Processing Unit) time stolen by the hypervisor. |
| `gu` | Percent of CPU (Central Processing Unit) time running guest VMs (Virtual Machines). |

**How to read the output:**

| Value | Meaning |
|-------|---------|
| Load 3.9, but `id` 31% and `wa` 45% | The CPUs (Central Processing Units) are not the problem. Tasks wait for I/O (Input/Output). |
| `b` = 3 to 4 | Tasks are blocked on I/O (Input/Output). |
| `available` 214 MB of 7.9 GB | Memory is almost exhausted. |
| `cache` under 100 MB | The 2 GB catalog **cannot** be in the page cache any more. |
| `si`, `so` = thousands of KB/s | The system swaps in and out actively. |
| `bi` = 30 MB/s | Many disk reads. |

#### Step 3: Check memory pressure, and find who holds the memory

```bash
cat /proc/pressure/memory /proc/pressure/io | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day2-psi.txt
ps -eo pid,user,rss,vsz,etime,comm --sort=-rss | head -4
sar -B 2 2 | tail -1
fincore ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat
```

| Command | What it shows |
|---------|---------------|
| `cat /proc/pressure/memory /proc/pressure/io` | Memory and I/O (Input/Output) pressure for the whole system. |
| `ps ... --sort=-rss` | The processes that use the most RAM (Random Access Memory). |
| `sar -B 2 2 \| tail -1` | The average paging and reclaim rates. |
| `fincore catalog.dat` | How much of the catalog is in the page cache now. |

**Sample output:**

```text
some avg10=71.20 avg60=66.84 avg300=40.12 total=210331980
full avg10=52.81 avg60=49.90 avg300=29.33 total=159220100
some avg10=84.11 avg60=80.62 avg300=49.70 total=301220011
full avg10=61.30 avg60=58.84 avg300=35.10 total=220110302

    PID USER       RSS    VSZ     ELAPSED COMMAND
  10422 nobody   5803312 7334120     07:12 session-cache
   1855 jegan  121004 4102230    03:17:40 gnome-shell
  10210 jegan   12880  33012       28:02 checkout.py

Average:     1080.11  9811.20  4120.00   1420.32  6012.00  41120.00  22310.00  8410.00     13.24

  RES PAGES SIZE FILE
  19M  4851   2G catalog.dat
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `USER` | User that owns the process. |
| `RSS` | Physical memory (RAM) the process uses now, in KB. |
| `VSZ` | Virtual memory reserved by the process, in KB. |
| `ELAPSED` | Time since the process started. |
| `COMMAND` | Program name. |

**How to read the output:**

| Value | Meaning |
|-------|---------|
| Memory PSI (Pressure Stall Information) `full avg10=52.81` | For 53% of the time, all active tasks waited for memory. |
| I/O (Input/Output) PSI (Pressure Stall Information) `some avg10=84.11` | For 84% of the time, at least one task waited for I/O (Input/Output). |
| `session-cache`, RSS (Resident Set Size) 5.8 GB | One process holds 5.8 GB of RAM (Random Access Memory). It started 7 minutes ago. |
| `sar -B`: `pgscand/s` 22,310 | Very high direct reclaim: processes must free memory before they can continue. |
| `sar -B`: `%vmeff` 13 | The kernel scans a lot and frees little. |
| `fincore`: 19 MB of 2 GB | The catalog was fully cached at baseline. Now almost nothing is cached. |

#### Step 4: Is the disk slow, or busy because of memory?

```bash
iostat -dx $DISK 2 3 | tail -2
swapon --show
pidstat -d 2 1 | grep Average | sort -k4 -n -r | head -4
```

| Command | What it shows |
|---------|---------------|
| `iostat -dx $DISK 2 3 \| tail -2` | The last disk report. |
| `swapon --show` | Where swap is, and how much is used. |
| `pidstat -d 2 1 \| grep Average \| sort -k4 -n -r` | Disk I/O (Input/Output) for each process, sorted by read rate (column 4), highest first. |

**Sample output:**

```text
Device            r/s     rkB/s   rrqm/s  %rrqm r_await rareq-sz     w/s     wkB/s  ...  w_await wareq-sz ... aqu-sz  %util
sda           7210.50  30120.00     2.00   0.03    3.84     4.18 1702.00   6930.00  ...     9.12     4.07 ...  43.20  99.60

NAME      TYPE SIZE USED PRIO
/swap.img file   4G 1.6G   -2

Average:    65534     10422  22410.00   6880.00      0.00     188  session-cache
Average:     1000     10210   1290.00      0.00      0.00     173  checkout.py
Average:        0        98      0.00      0.00      0.00      91  kswapd0
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Device` | Disk name. |
| `r/s` | Read requests per second. |
| `rkB/s` | KB read per second. |
| `rrqm/s` | Read requests merged per second. |
| `%rrqm` | Percent of read requests that were merged. |
| `r_await` | Average time of a read request, including queue time, in ms. |
| `rareq-sz` | Average size of a read request, in KB. |
| `w/s` | Write requests per second. |
| `wkB/s` | KB written per second. |
| `w_await` | Average time of a write request, including queue time, in ms. |
| `wareq-sz` | Average size of a write request, in KB. |
| `aqu-sz` | Average number of requests waiting or in progress (queue size). |
| `%util` | Percent of time the device was busy. |

The `pidstat -d` columns are: `UID`, `PID`, `kB_rd/s`, `kB_wr/s`, `kB_ccwr/s` (cancelled writes), `iodelay`, `Command`. `iodelay` is the time the process waited for block I/O (Input/Output), in clock ticks.

**How to read the output:**

- `r_await` is 3.8 ms (milliseconds). In Lab 7.2 it was 0.23 ms (milliseconds). `aqu-sz` is 43: requests wait in a queue.
- **The disk is not faulty. It is overloaded.**
- Most reads come from `session-cache` (22 MB/s): these are swap-ins.
- `/swap.img` is on the **same disk** as the catalog.
- `checkout.py` reads only 1.3 MB/s, but its `iodelay` is 173: it waits behind the swap traffic.

#### Step 5: Is the network the cause?

```bash
ping -c 10 -q 10.10.0.2
nstat -n; sleep 10; nstat | grep -E 'TcpRetransSegs|TcpOutSegs'
tc qdisc show dev veth-app
```

**Sample output:**

```text
rtt min/avg/max/mdev = 31.022/41.880/50.917/5.993 ms
TcpOutSegs                      402                0.0
netem 8001: root refcnt 2 limit 1000 delay 40ms  10ms
```

**How to read the output:**

- RTT (Round-Trip Time) is 42 ms (milliseconds): the same as at baseline.
- `TcpRetransSegs` does not appear, so it is zero: no retransmissions.
- The `netem` delay is the simulated distance to the other data centre. It was there **before** the incident too.

**Conclusion:** the network did not change. It adds about 87 ms (milliseconds) to every request, which deserves its own improvement ticket (reusing connections would remove one round trip). The extra 9 ms (milliseconds) in the backend stage comes from the checkout process itself, which is slowed by memory stalls.

#### Step 6: Find when it started and what changed

```bash
systemctl status session-cache --no-pager | sed -n '1,6p'
sar -r -s $(date -d '-40 min' +%H:%M:00) | tail -6
```

| Command | What it shows |
|---------|---------------|
| `systemctl status ... \| sed -n '1,6p'` | Lines 1 to 6 of the service status. |
| `sar -r -s ...` | Memory use history from 40 minutes ago. |

**Sample output:**

```text
● session-cache.service - /usr/local/bin/session-cache
     Loaded: loaded (/run/systemd/transient/session-cache.service; transient)
  Transient: yes
     Active: active (running) since Mon 2026-12-08 11:50:58 +08; 7min ago
   Main PID: 10422 (session-cache)
     Memory: 5.6G (peak: 7.1G, swap: 1.5G, swap peak: 1.6G)
```

The service started at 11:50:58. Its memory reached a peak of 7.1 GB, with 1.5 GB in swap. In the `sar -r` output, `%memused` rises from that time. The first slow requests came about 2.5 minutes after it started, when it reached its full size.

#### Step 7: Contain, fix and verify

Put a memory limit on the service that leaks. Then it fails **inside its own cgroup**, instead of pushing all other workloads out of memory.

```bash
sudo systemctl set-property --runtime session-cache.service MemoryMax=1G MemorySwapMax=0
sleep 10
systemctl status session-cache --no-pager | sed -n '3,4p'
journalctl -k --since '-2 min' | grep -i 'memory cgroup out of memory' | tail -1
cat ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat > /dev/null
./measure2.sh 20
```

| Part | Meaning |
|------|---------|
| `MemoryMax=1G` | The service can use at most 1 GB of RAM (Random Access Memory). |
| `MemorySwapMax=0` | The service cannot use swap. |
| `--runtime` | The change is lost at reboot. |
| `cat catalog.dat > /dev/null` | Fill the page cache again, as normal reads would do over time. |

**Sample output:**

```text
     Active: failed (Result: oom-kill) since Mon 2026-12-08 12:01:44 +08; 8s ago
Dec 08 12:01:44 sre-lab kernel: Memory cgroup out of memory: Killed process 10422 (session-cache) total-vm:7334120kB, anon-rss:1046220kB, file-rss:1880kB, shmem-rss:0kB, UID:65534 pgtables:14320kB oom_score_adj:0
requests=20 catalog_avg=1ms backend_avg=88ms total_avg=96ms
```

**How to read the output:**

- `Memory cgroup out of memory`: the OOM killer acted **inside the cgroup** only, because the service went over its 1 GB limit.
- Latency is back to the baseline (96 ms (milliseconds)).

The limit changed a slowdown of the whole host into a contained, logged failure of one service. **The permanent fix is in the service code.** Until then, run it with `MemoryMax=` and `Restart=on-failure`, and set an alert on its memory growth.

#### Step 8: Explain all three symptoms as one chain

Copy and complete this table in your notes.

| Team | What they saw | Cause or effect? |
|------|---------------|------------------|
| Memory | `available` 214 MB, swap 1.6 GB used, memory PSI (Pressure Stall Information) `full` 53% | **Root cause:** `session-cache` leaked to 5.8 GB RSS (Resident Set Size). |
| Storage | `r_await` 3.8 ms (milliseconds), `aqu-sz` 43, `%util` 100% | **Effect:** swap I/O (Input/Output), plus catalog reads that used to come from the page cache. |
| Network | Backend stage 87 ms (milliseconds) to 96 ms (milliseconds) | **Not part of this incident.** The 42 ms (milliseconds) RTT (Round-Trip Time) existed before and did not change. |

---

### Cleanup

```bash
sudo systemctl stop checkout 2>/dev/null; sudo systemctl reset-failed session-cache 2>/dev/null
sudo tc qdisc del dev veth-app root 2>/dev/null
rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/cachetest.dat
```

Keep `catalog.dat` and the test network if you want to repeat the investigation. To remove the network: `sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down`.

---
