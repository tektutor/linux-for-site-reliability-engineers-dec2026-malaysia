# Day 4: Performance Profiling and Optimisation

At the end of Day 4 you can:

- Count events with `perf stat`.
- Find CPU (Central Processing Unit: the chip that runs program instructions) hotspots with `perf record`, `perf report` and `perf top`.
- Read call graphs and fix missing symbols.
- Prove an optimisation with before and after numbers.

**About counters in the course VM (Virtual Machine: a computer that runs in software on a physical host):**

- VirtualBox and UTM do not give hardware counters to the VM (Virtual Machine). So `cycles`, `instructions` and cache events show `<not supported>`.
- Software events (`task-clock`, `cpu-clock`, `context-switches`, `page-faults`) work. Sampling with `-e cpu-clock` finds hotspots as well as `cycles` does.
- Where a lab needs hardware counters, I run it on a physical Linux machine and share the output. That output is marked "physical host" in this README.

On Apple Silicon (arm64) VMs (Virtual Machines), libc function names differ slightly (for example `__strlen_asimd` instead of `__strlen_avx2`). The method is the same.

Back to the [course README](../README.md).

## Contents

- [Today's agenda](#todays-agenda)
- [Install the tools for Day 4](#install-the-tools-for-day-4)
- [Module 13: Linux Performance Counters](#module-13-linux-performance-counters)
  - [Module 13 theory](#module-13-theory)
  - [Lab 13.1: What can perf count here?](#lab-131-what-can-perf-count-here)
  - [Lab 13.2: Software counters](#lab-132-software-counters)
  - [Lab 13.3: Hardware counters: cycles, instructions and IPC (physical host)](#lab-133-hardware-counters-cycles-instructions-and-ipc-physical-host)
  - [Lab 13.4: Cache behaviour and memory access performance](#lab-134-cache-behaviour-and-memory-access-performance)
- [Module 14: Application Profiling with perf](#module-14-application-profiling-with-perf)
  - [Module 14 theory](#module-14-theory)
  - [Lab 14.0: Build the pricing program](#lab-140-build-the-pricing-program)
  - [Lab 14.1: perf stat](#lab-141-perf-stat)
  - [Lab 14.2: perf record](#lab-142-perf-record)
  - [Lab 14.3: perf report](#lab-143-perf-report)
  - [Lab 14.4: perf top](#lab-144-perf-top)
- [Module 15: Advanced Performance Analysis](#module-15-advanced-performance-analysis)
  - [Module 15 theory](#module-15-theory)
  - [Lab 15.1: Call graphs: self time and children time](#lab-151-call-graphs-self-time-and-children-time)
  - [Lab 15.2: Debug symbols](#lab-152-debug-symbols)
  - [Lab 15.3: Finding hot instructions with perf annotate](#lab-153-finding-hot-instructions-with-perf-annotate)
  - [Lab 15.4: Performance regressions with perf diff](#lab-154-performance-regressions-with-perf-diff)
  - [Lab 15.5: Reading stacks as a flame graph](#lab-155-reading-stacks-as-a-flame-graph)
- [Module 16: Measuring Improvements](#module-16-measuring-improvements)
  - [Module 16 theory](#module-16-theory)
  - [Lab 16.1: Measure before and after properly](#lab-161-measure-before-and-after-properly)
  - [Lab 16.2: Find the next opportunity](#lab-162-find-the-next-opportunity)
  - [Lab 16.3: Avoiding premature optimisation](#lab-163-avoiding-premature-optimisation)
  - [Lab 16.4: Document the improvement](#lab-164-document-the-improvement)
- [Day 4 Hands-on Investigation: Profiling a production service](#day-4-hands-on-investigation-profiling-a-production-service)

---

## Today's agenda

- The list below is the order of work for Day 4.
- GitHub shows checkboxes in a README.md file, but you cannot click them here. A README is display only.
- To track progress, use the [Day 4 agenda issue](https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia/issues). In a GitHub Issue the same checkboxes can be ticked, and GitHub shows the progress, for example "6 of 18 tasks".
- Only people with write access to the repository can tick the boxes in that issue. I tick each item when the class finishes it.

- [ ] Install the tools for Day 4
- [ ] **Module 13: Linux Performance Counters**
  - [ ] Module 13 theory
  - [ ] Lab 13.1: What can perf count here?
  - [ ] Lab 13.2: Software counters
  - [ ] Lab 13.3: Hardware counters: cycles, instructions and IPC (physical host)
  - [ ] Lab 13.4: Cache behaviour and memory access performance
- [ ] **Module 14: Application Profiling with perf**
  - [ ] Module 14 theory
  - [ ] Lab 14.0: Build the pricing program
  - [ ] Lab 14.1: perf stat
  - [ ] Lab 14.2: perf record
  - [ ] Lab 14.3: perf report
  - [ ] Lab 14.4: perf top
- [ ] **Module 15: Advanced Performance Analysis**
  - [ ] Module 15 theory
  - [ ] Lab 15.1: Call graphs: self time and children time
  - [ ] Lab 15.2: Debug symbols
  - [ ] Lab 15.3: Finding hot instructions with perf annotate
  - [ ] Lab 15.4: Performance regressions with perf diff
  - [ ] Lab 15.5: Reading stacks as a flame graph
- [ ] **Module 16: Measuring Improvements**
  - [ ] Module 16 theory
  - [ ] Lab 16.1: Measure before and after properly
  - [ ] Lab 16.2: Find the next opportunity
  - [ ] Lab 16.3: Avoiding premature optimisation
  - [ ] Lab 16.4: Document the improvement
- [ ] Day 4 Hands-on Investigation: Profiling a production service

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

---

## Install the tools for Day 4

Day 4 uses `perf` and a C compiler. `perf` comes from the kernel source, so its package must match your running kernel exactly.

If you built your VM (Virtual Machine) with the Lab Setup Guide, these tools are already installed. Run the check in Step 2 to confirm, and install only what is missing.

### Step 1: Install the packages

```bash
sudo apt update
sudo apt install -y linux-tools-common linux-tools-generic "linux-tools-$(uname -r)"
sudo apt install -y build-essential gdb git libdebuginfod-common
sudo apt install -y sysstat
```

**What this command does:** `sudo apt update` downloads the latest list of packages from the Ubuntu servers. Each `sudo apt install -y` line installs a group of packages. `-y` answers "yes" to the question "Do you want to continue?".

| Package | What it gives you |
|---------|-------------------|
| `linux-tools-common` | The `perf` command wrapper. |
| `linux-tools-generic` | Keeps `perf` installed for future generic kernels. |
| `linux-tools-$(uname -r)` | The `perf` binary for your running kernel. `$(uname -r)` inserts your kernel version. |
| `build-essential` | `gcc` and `make`, to build `pricing.c`, `matrix.c` and `logsvc.c`. |
| `gdb` | The GNU debugger. Also reads debug symbols. |
| `git` | Downloads the FlameGraph scripts (Lab 15.5). |
| `libdebuginfod-common` | Sets `DEBUGINFOD_URLS`, so `perf` can download debug symbols for Ubuntu packages. Log out and log in again after you install it. |
| `sysstat` | `pidstat`, to watch the CPU (Central Processing Unit) use of the programs you profile. |

### Step 2: Check that every tool is installed

```bash
for c in perf gcc make gdb git perl strip pidstat; do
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
perf               OK
gcc                OK
make               OK
gdb                OK
...
```

Every line must say `OK`. If a line says `MISSING`, run the `apt install` line from Step 1 that contains that tool's package again, and read the error message.

### Step 3: Check that perf matches your kernel

```bash
perf version
uname -r
echo $DEBUGINFOD_URLS
```

| Command | What it shows |
|---------|---------------|
| `perf version` | The version of `perf`. |
| `uname -r` | The version of the running kernel. |
| `echo $DEBUGINFOD_URLS` | The debuginfod server address. |

**Sample output:**

```text
perf version 7.0.0
7.0.0-12-generic
https://debuginfod.ubuntu.com
```

The first numbers of `perf version` and `uname -r` must match. If `perf` prints `WARNING: perf not found for kernel ...`, the kernel was updated. Run the `linux-tools` line from Step 1 again. Do this after every kernel update and reboot.

Hardware counters (cycles, instructions, cache misses) do not work in VirtualBox or UTM. This is expected. See Module 13.

## Module 13: Linux Performance Counters

### Module 13 theory

#### Hardware performance counters

- Modern CPUs (Central Processing Units) contain a **PMU** (Performance Monitoring Unit): a small set of hardware registers that count events inside the CPU (Central Processing Unit), such as clock cycles, finished instructions, cache misses and branch mispredictions.
- Counting costs almost nothing, because the hardware does it.
- `perf` reads these counters through the kernel.

- VirtualBox and UTM do not give the PMU (Performance Monitoring Unit) to the VM (Virtual Machine), so in your lab VM (Virtual Machine) `perf stat -e cycles` prints `<not supported>`.
- I show these counters on a physical machine (Lab 13.3).
- On cloud VMs (Virtual Machines), larger instance types usually do give access to the PMU (Performance Monitoring Unit).

#### Software counters

- **Software counters** are counted by the kernel, not by the CPU (Central Processing Unit).
- They work everywhere, including your VM (Virtual Machine).

| Counter | Meaning |
|---------|---------|
| `task-clock` | CPU (Central Processing Unit) time used by the task, in milliseconds. |
| `context-switches` | Number of context switches. |
| `cpu-migrations` | Number of times the task moved to another CPU (Central Processing Unit). |
| `page-faults` (`minor-faults`, `major-faults`) | Number of page faults. Major faults needed a disk read. |

#### CPU cycles

- A **cycle** is one tick of the CPU (Central Processing Unit) clock.
- A CPU (Central Processing Unit) at 3 GHz runs 3 billion cycles per second.
- The `cycles` counter shows how many cycles the program used.
- Cycles and time are related through the clock speed, which changes all the time (power saving, turbo).

#### Instructions

- An **instruction** is one basic machine operation, such as add, compare, load from memory, or jump.
- The `instructions` counter counts the instructions that the CPU (Central Processing Unit) finished.
- From the two counters you get:

- **IPC** (instructions per cycle) = instructions / cycles

| IPC (Instructions Per Cycle) | Usual meaning |
|-----|---------------|
| Below 1 | The CPU (Central Processing Unit) often waits, usually for data from memory. The code is **memory-bound** (stalled). |
| Above 1 | The CPU (Central Processing Unit) finishes several instructions per cycle. The code is mostly **compute-bound**. Modern CPUs (Central Processing Units) can reach 3 to 4. |

- `%usr` tells you that the CPU (Central Processing Unit) is busy.
- IPC (Instructions Per Cycle) tells you whether it is busy doing work or busy waiting.

#### Cache behaviour

- The CPU (Central Processing Unit) cannot wait for RAM (Random Access Memory: the main memory of the computer) on every access, so it keeps recent data in small, fast **caches**.
- Data moves between memory and the caches in blocks of 64 bytes, called **cache lines**.

| Level | Typical size | Typical access time |
|-------|--------------|---------------------|
| L1 cache | 32 to 48 KB per core | About 1 ns (4 cycles) |
| L2 cache | 0.5 to 2 MB per core | About 4 ns (nanoseconds) |
| L3 cache (LLC, last level cache) | 8 to 64 MB, shared | About 10 to 20 ns (nanoseconds) |
| Main memory (RAM) | GBs | About 80 to 100 ns (nanoseconds) |

- A **cache hit** means the data was in the cache.
- A **cache miss** means the CPU (Central Processing Unit) had to get it from a slower level.
- A miss in the last level cache costs about 100 times more than an L1 hit.
- `perf stat -e cache-references,cache-misses` shows the ratio.

#### Memory access performance

How a program walks through its data decides how well the caches work:

| Access pattern | Cache use | Example |
|----------------|-----------|---------|
| Sequential | Very good. Each 64-byte line serves many accesses, and the CPU (Central Processing Unit) **prefetches** (loads in advance) the next lines. | Reading an array from start to end. |
| Large stride | Poor. Each access touches a new cache line. | Reading a 2D array column by column. |
| Random | Very poor. Almost every access is a miss. | Following pointers in a large linked list or hash table. |

- In Lab 13.4 the same amount of work runs several times slower only because the program reads the matrix in a different order.
- The instruction count stays the same.
- The difference is time spent waiting for memory.

---

**Tools used in this module**

| Tool                                                                           | What it is                                      | Use it when                                                                                        |
|--------------------------------------------------------------------------------|-------------------------------------------------|----------------------------------------------------------------------------------------------------|
| `perf list`                                                                    | Lists the events perf can count on this machine | You need to check what the CPU (Central Processing Unit) and kernel support before you measure                               |
| `perf stat`                                                                    | Counts events over a whole program run          | You want task-clock, context switches and page faults, or cycles and instructions on real hardware |
| Software events (`task-clock`, `cpu-clock`, `page-faults`, `context-switches`) | Counters kept by the kernel                     | They work everywhere, including VMs (Virtual Machines)                                                                |
| Hardware events (`cycles`, `instructions`, `cache-misses`)                     | Counters inside the CPU (Central Processing Unit) itself                  | You need IPC (Instructions Per Cycle) or cache miss rates. They need a physical host or a VM (Virtual Machine) that passes them through       |

### Lab 13.1: What can perf count here?

#### What you will learn

`perf` counts **events**. There are two main kinds:

| Kind | Who counts it | Works in the course VM (Virtual Machine)? |
|------|---------------|-------------------------|
| **Software events** | The kernel, for example `task-clock`, `context-switches`, `page-faults`. | Yes |
| **Hardware events** | The CPU's own counters, for example `cycles`, `instructions`, `cache-misses`. | No. The hypervisor must pass them through. |

In this lab you will check which events work in your VM (Virtual Machine).

#### Before you begin

- Time needed: 5 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| PMU | Performance Monitoring Unit. The hardware inside the CPU (Central Processing Unit) that counts cycles, instructions, cache misses and more. |
| Hypervisor | The software that runs VMs (VirtualBox, UTM). It decides if the VM (Virtual Machine) can see the PMU (Performance Monitoring Unit). |

---

#### Step 1: Check the perf version

```bash
perf --version
```

**Sample output:** `perf version 7.0.0`. The version matches the kernel. If `perf` says "not found for kernel", see [TROUBLESHOOTING.md](../TROUBLESHOOTING.md).

---

#### Step 2: List the software events

```bash
perf list sw
```

**Sample output:**

```text
List of pre-defined events (to be used in -e or -M):

  alignment-faults                                   [Software event]
  bpf-output                                         [Software event]
  cgroup-switches                                    [Software event]
  context-switches OR cs                             [Software event]
  cpu-clock                                          [Software event]
  cpu-migrations OR migrations                       [Software event]
  dummy                                              [Software event]
  emulation-faults                                   [Software event]
  major-faults                                       [Software event]
  minor-faults                                       [Software event]
  page-faults OR faults                              [Software event]
  task-clock                                         [Software event]
```

---

#### Step 3: List the hardware events

```bash
perf list hw
```

In VirtualBox and UTM this prints **nothing**, because the VM (Virtual Machine) cannot see a PMU (Performance Monitoring Unit).

---

#### Step 4: Try to count cycles and instructions

```bash
perf stat -e cycles,instructions -- sleep 1 2>&1 | grep -E 'cycles|instructions'
```

| Part | Meaning |
|------|---------|
| `perf stat -e cycles,instructions` | Count these two events. |
| `-- sleep 1` | The program to measure. `--` marks the end of the `perf` options. |
| `2>&1` | `perf stat` prints its result on standard error. This sends it to standard output, so `grep` can read it. |

**Sample output (VirtualBox VM (Virtual Machine)):**

```text
   <not supported>      cycles
   <not supported>      instructions
```

**Conclusion:** in the course VM (Virtual Machine), use software events. Sampling with `-e cpu-clock` finds hotspots as well as `cycles` does. I show hardware counters on a physical machine (Lab 13.3).

---

### Lab 13.2: Software counters

#### What you will learn

You will use `perf stat` with software counters to describe how two programs use the CPU (Central Processing Unit) and memory.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `task-clock` | CPU (Central Processing Unit) time used by the program, in milliseconds. |
| CPU (Central Processing Unit) migration | The scheduler moves a task from one CPU (Central Processing Unit) to another. |
| Minor page fault | The program uses a page for the first time. The kernel gives it RAM (Random Access Memory). No disk read. Fast. |
| Major page fault | The page must be read from disk. Slow. |

---

#### Step 1: Create the Day 4 folder

```bash
mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4 && cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
```

---

#### Step 2: Measure a Python program that builds a large list

```bash
perf stat -e task-clock,context-switches,cpu-migrations,page-faults,minor-faults,major-faults -- \
  python3 -c 'x = [i for i in range(10_000_000)]; print(len(x))'
```

The Python program builds a list of 10 million numbers. This needs a lot of new memory.

**Sample output:**

```text
10000000

 Performance counter stats for 'python3 -c x = [i for i in range(10_000_000)]; print(len(x))':

            612.40 msec task-clock                       #    0.998 CPUs utilized
                 9      context-switches                 #   14.696 /sec
                 1      cpu-migrations                   #    1.633 /sec
            98,315      page-faults                      #  160.541 K/sec
            98,315      minor-faults                     #  160.541 K/sec
                 0      major-faults                     #    0.000 /sec

       0.613622014 seconds time elapsed

       0.401107000 seconds user
       0.210880000 seconds sys
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `612.40 msec task-clock` | The program used 612 ms (milliseconds) of CPU (Central Processing Unit) time. |
| `0.998 CPUs utilized` | task-clock / elapsed time. 0.998 means it used one CPU (Central Processing Unit) all the time and never waited. It is single-threaded. |
| `98,315 minor-faults` | It touched about 384 MB of new memory (98,315 x 4 KiB (kibibytes, 1,024 bytes)). |
| `0 major-faults` | Nothing was read from disk. |
| `0.21 seconds sys` | Kernel time: mostly handling the page faults. |

---

#### Step 3: Measure dd

```bash
perf stat -e task-clock,context-switches,cpu-migrations,page-faults -- dd if=/dev/zero of=/dev/null bs=1M count=20000 status=none
```

**Sample output:**

```text
 Performance counter stats for 'dd if=/dev/zero of=/dev/null bs=1M count=20000 status=none':

          1,402.11 msec task-clock                       #    0.999 CPUs utilized
                 6      context-switches                 #    4.279 /sec
                 0      cpu-migrations                   #    0.000 /sec
               158      page-faults                      #  112.687 /sec
```

**How to read the output:** `dd` used 1.4 seconds of CPU (Central Processing Unit), mostly copying data in the kernel. It had almost no page faults, because it reuses one 1 MB buffer.

#### Summary

| Counter | Question it answers |
|---------|---------------------|
| `task-clock` and `CPUs utilized` | How much CPU (Central Processing Unit)? Does the program use more than one CPU (Central Processing Unit), or wait? |
| `context-switches` | Does it often give up the CPU (Central Processing Unit) or lose it? |
| `page-faults` (minor and major) | How much new memory does it touch? Does it read pages from disk? |

---

### Lab 13.3: Hardware counters: cycles, instructions and IPC (physical host)

#### What you will learn

Hardware counters show **how well** the CPU (Central Processing Unit) runs a program. The most useful number is **IPC**: instructions per cycle.

**I run this lab on a physical machine and share the output**, because the course VM (Virtual Machine) has no hardware counters. If you use VMware Workstation Pro (Setup Guide Appendix B), you can run it yourself.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Cycle | One tick of the CPU (Central Processing Unit) clock. A 4.5 GHz CPU (Central Processing Unit) has 4.5 billion cycles per second. |
| Instruction | One machine operation, for example "add two numbers". |
| IPC | Instructions per cycle = instructions / cycles. |
| Branch | A point where the program chooses one of two paths, for example an `if` or the end of a loop. |
| Branch miss | The CPU (Central Processing Unit) guessed the wrong path and must throw away work. |

---

#### Step 1: Count cycles, instructions and branches

```bash
perf stat -e cycles,instructions,branches,branch-misses -- python3 -c 'sum(range(50_000_000))'
```

**Sample output (physical host):**

```text
 Performance counter stats for 'python3 -c sum(range(50_000_000))':

     4,512,330,118      cycles                           #    4.512 GHz
    14,214,880,402      instructions                     #    3.15  insn per cycle
     2,801,224,019      branches                         #    2.801 G/sec
         1,102,331      branch-misses                    #    0.04% of all branches

       1.000814228 seconds time elapsed
```

---

#### Step 2: Read the output

| Line | Meaning |
|------|---------|
| `cycles` | CPU (Central Processing Unit) clock ticks spent on this program. |
| `instructions` | Instructions completed. |
| `3.15 insn per cycle` | IPC (Instructions Per Cycle) = 14.2 billion / 4.5 billion = 3.15. |
| `branch-misses 0.04%` | Very few wrong guesses: the loop is easy to predict. |

**How to judge IPC (Instructions Per Cycle):**

| IPC (Instructions Per Cycle) | Meaning |
|-----|---------|
| Above about 1.5 | The CPU (Central Processing Unit) is busy doing useful work. Modern x86 cores can complete 4 or more instructions per cycle. |
| Below about 0.7 | The CPU (Central Processing Unit) is **stalled**: usually waiting for data from memory. |

---

#### Step 3: Use IPC to choose a fix

| Hotspot has | Fix |
|-------------|-----|
| **Low IPC (Instructions Per Cycle)** | Access memory less, or in a more predictable order (see Lab 13.4). |
| **High IPC (Instructions Per Cycle)** | Execute fewer instructions: use a better algorithm. |

---

### Lab 13.4: Cache behaviour and memory access performance

#### What you will learn

The CPU (Central Processing Unit) reads memory in blocks of 64 bytes, called **cache lines**, and keeps recent lines in small fast **caches**. If a program reads memory in order, one cache line serves many reads. If it jumps around, almost every read must wait for RAM (Random Access Memory). In this lab you will see the **same work take 10 times longer** only because of the order of memory access.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4` exists.
- Time needed: 15 minutes.

Files for this lab: [`matrix.c`](scripts/matrix.c). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Cache line | 64 bytes. The unit the CPU (Central Processing Unit) moves between RAM (Random Access Memory) and its caches. |
| L1 cache | The smallest and fastest cache, inside each core. |
| LLC (Last Level Cache) | Last-level cache (usually L3). The largest cache, shared by all cores. A miss here means a read from RAM (Random Access Memory). |
| Row-major order | A 2D array stored one row after the other. Reading along a row reads memory in order. |

---

#### Step 1: Create the test program

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
cat > matrix.c <<'EOF'
// matrix.c: sum a 4096 x 4096 int matrix by rows or by columns, 10 times
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define N 4096
int main(int argc, char **argv) {
    int bycol = argc > 1 && strcmp(argv[1], "col") == 0;
    int *m = malloc(sizeof(int) * N * N);
    for (long i = 0; i < (long)N * N; i++) m[i] = i & 7;
    long sum = 0;
    for (int rep = 0; rep < 10; rep++)
        for (int a = 0; a < N; a++)
            for (int b = 0; b < N; b++)
                sum += bycol ? m[(long)b * N + a] : m[(long)a * N + b];
    printf("%s sum=%ld\n", bycol ? "col" : "row", sum);
    return 0;
}
EOF
gcc -O2 -g -o matrix matrix.c
```

**What the program does:** it fills a 4096 x 4096 matrix of integers (64 MB), then adds up all values 10 times.

| Argument | Order | Memory access |
|----------|-------|---------------|
| `row` | Row by row: `m[a*N + b]` | In order. The next value is 4 bytes after the last one. |
| `col` | Column by column: `m[b*N + a]` | Jumps 16 KB (4096 x 4 bytes) for every value. |

---

#### Step 2: Measure both orders

```bash
perf stat -e task-clock,page-faults -- ./matrix row
perf stat -e task-clock,page-faults -- ./matrix col
```

**Sample output (VM):**

```text
row sum=587202560
            241.80 msec task-clock                       #    0.997 CPUs utilized
            16,450      page-faults                      #   68.032 K/sec
col sum=587202560
          2,388.12 msec task-clock                       #    0.999 CPUs utilized
            16,450      page-faults                      #    6.888 K/sec
```

**How to read the output:** the same result, the same page faults, the same number of instructions, but **6 to 10 times more time** (242 ms (milliseconds) against 2,388 ms (milliseconds) in the sample; 259 ms against 1,576 ms on my test VM (Virtual Machine)). The only difference is the order of memory access.

---

#### Step 3: Read the cache counters (physical host)

I run this on a physical machine:

```text
 perf stat -e cycles,instructions,L1-dcache-loads,L1-dcache-load-misses,LLC-loads,LLC-load-misses -- ./matrix row
       812,330,114      cycles
     1,941,220,885      instructions                     #    2.39  insn per cycle
       691,002,441      L1-dcache-loads
        43,180,226      L1-dcache-load-misses            #    6.25% of all L1-dcache accesses
           310,442      LLC-loads
            92,110      LLC-load-misses                  #   29.67% of all LL-cache accesses

 perf stat -e cycles,instructions,L1-dcache-loads,L1-dcache-load-misses,LLC-loads,LLC-load-misses -- ./matrix col
     9,104,662,031      cycles
     1,943,118,207      instructions                     #    0.21  insn per cycle
       692,880,114      L1-dcache-loads
       681,220,559      L1-dcache-load-misses            #   98.32% of all L1-dcache accesses
       180,224,330      LLC-loads
       160,882,001      LLC-load-misses                  #   89.27% of all LL-cache accesses
```

**How to read the output:**

| | row | col |
|-|-----|-----|
| Instructions | 1.94 billion | 1.94 billion (the same) |
| Cycles | 0.81 billion | 9.10 billion |
| IPC (Instructions Per Cycle) | 2.39 | 0.21 |
| L1 miss rate | 6% | 98% |
| LLC (Last Level Cache) misses | 92 thousand | 161 million |

- **By rows:** one 64-byte cache line holds 16 integers, so only 1 read in 16 misses L1 (6%). IPC (Instructions Per Cycle) is 2.39.
- **By columns:** every read touches a new cache line, 16 KB away from the last one. 98% of reads miss L1, and most also miss the LLC (Last Level Cache) and go to RAM (Random Access Memory). IPC (Instructions Per Cycle) falls to 0.21. **The CPU (Central Processing Unit) spends about 90% of its cycles waiting for memory.**

---

## Module 14: Application Profiling with perf

### Module 14 theory

#### What perf is

- `perf` is the standard Linux performance tool.
- It comes from the kernel source tree, so its version must match the running kernel (the `linux-tools` package on Ubuntu).
- It works in two basic modes:

| Mode | How it works | Commands |
|------|--------------|----------|
| Counting | Counts events over the whole run and prints the totals. Very low overhead. | `perf stat` |
| Sampling | Stops the program many times per second and records where it was (which function, which call stack). | `perf record`, `perf top` |

- The setting `kernel.perf_event_paranoid` controls what normal users can do.
- Your VM (Virtual Machine) sets it to `1`, which allows user-space and kernel profiling of your own processes.

#### perf stat

- `perf stat` runs a command, or watches a PID (Process ID: the number the kernel gives to each process) or the whole system. It prints counter totals: task-clock, context switches and page faults. On real hardware it also prints cycles, instructions and IPC (Instructions Per Cycle).
- Use it first, to see what **kind** of problem you have, before you look for **where** it is.

```bash
perf stat -r 5 ./pricing
```

- `-r 5` runs the command 5 times and shows the average with the variation (`+-`), so you know whether a difference between two runs is real.

#### perf record

- `perf record` samples the program and saves the samples to a file, `perf.data`.

| Option | Meaning |
|--------|---------|
| `-F 99` | Take 99 samples per second on each CPU (Central Processing Unit). An odd number like 99 avoids sampling in step with timers that run at 100 Hz. |
| `-g` | Record the call stack with each sample, not only the current function. |
| `-p PID` | Sample a running process. |
| `-a` | Sample all CPUs (the whole system). |
| `-- sleep 30` | Stop after 30 seconds. |

- Sampling is statistical: a function that appears in 30% of the samples used about 30% of the CPU (Central Processing Unit) time.
- You need enough samples (at least a few hundred) for the percentages to be reliable.

#### perf report

- `perf report` reads `perf.data` and shows the functions sorted by their share of samples.

| Column | Meaning |
|--------|---------|
| `Children` | Samples in this function **and** in all functions it called. |
| `Self` | Samples in this function's own code only. |
| `Command`, `Shared Object` | The process name, and the binary or library that contains the function. |
| `Symbol` | The function name. `[k]` means kernel, `[.]` means user space. |

- Use `--no-children` to sort by `Self`, and `--stdio` to print plain text that you can save as evidence.

#### perf top

- `perf top` shows a live, updating list of the hottest functions on the whole system, like `top` but for functions.
- Use it for a first look at a busy server.
- For evidence that you can save and compare, use `perf record` and `perf report`.

---

**Tools used in this module**

| Tool                             | What it is                                                           | Use it when                                                   |
|----------------------------------|----------------------------------------------------------------------|---------------------------------------------------------------|
| `gcc -g -fno-omit-frame-pointer` | Builds a program with debug symbols and frame pointers               | You want profiles to show function names and full call stacks |
| `perf stat -r N`                 | Runs a program N times and reports the mean and the variation        | You need a timing you can trust and compare                   |
| `perf record -g`                 | Samples the call stack many times per second into a `perf.data` file | You want to find where a program spends its CPU (Central Processing Unit) time          |
| `perf report`                    | Reads `perf.data` and ranks functions by sampled time                | You analyse a recorded profile                                |
| `perf top`                       | Live sampling view of the whole system or one process                | You want to see the hotspots now, without saving         |

### Lab 14.0: Build the pricing program

#### What you will learn

Modules 14, 15 and 16 all use **one sample program**: a pricing engine. It has three functions that you will profile:

| Function | What it does |
|----------|--------------|
| `find_product` | Finds a product by its ID in a catalog of 200,000 products. |
| `build_label` | Builds a text label such as `product 151339:85.75`. |
| `apply_discount` | Gives 5% discount when the quantity is more than 10. |

The program has a slow version and a fast version (built with `-DFAST`), so you can compare them later. In this step you build both versions.

#### Before you begin

- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4` exists. If not: `mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4`
- Time needed: 5 minutes.

Files for this lab: [`pricing.c`](scripts/pricing.c). The steps below create the same file with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Debug symbols | Information added to a program that maps machine code back to function names and source lines. |
| Frame pointer | A CPU (Central Processing Unit) register that points to the current function's stack frame. With it, `perf` can walk the call stack quickly. |
| `-D` (gcc) | Define a name for the C preprocessor. `-DFAST` turns on the code between `#ifdef FAST` and `#else`. |

---

#### Step 1: Create the source file

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
cat > pricing.c <<'EOF'
// pricing.c: simulated pricing engine with CPU hotspots. Build with -DFAST for the optimised version
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define NPROD 200000
#define NORD  20000
struct product { unsigned id; char name[24]; double price; };
static struct product *catalog;

static int cmp_id(const void *a, const void *b) {
    unsigned x = ((const struct product *)a)->id, y = ((const struct product *)b)->id;
    return (x > y) - (x < y);
}
__attribute__((noinline)) struct product *find_product(unsigned id) {
#ifdef FAST
    struct product key = { .id = id };
    return bsearch(&key, catalog, NPROD, sizeof *catalog, cmp_id);
#else
    for (int i = 0; i < NPROD; i++)               /* linear search */
        if (catalog[i].id == id) return &catalog[i];
    return NULL;
#endif
}
__attribute__((noinline)) void build_label(char *out, const struct product *p) {
    snprintf(out, 64, "%s:%.2f", p->name, p->price);
#ifdef FAST
    for (size_t i = 0, n = strlen(out); i < n; i++)
#else
    for (size_t i = 0; i < strlen(out); i++)      /* strlen on every iteration */
#endif
        if (out[i] == '_') out[i] = ' ';
}
__attribute__((noinline)) double apply_discount(double price, unsigned qty) {
    return qty > 10 ? price * 0.95 : price;
}
int main(void) {
    catalog = malloc(NPROD * sizeof *catalog);
    for (unsigned i = 0; i < NPROD; i++) {
        catalog[i].id = i * 7 + 3;
        snprintf(catalog[i].name, sizeof catalog[i].name, "product_%u", i);
        catalog[i].price = 1.0 + (i % 1000) * 0.25;
    }
    srand(42);
    double total = 0; char label[64];
    for (int o = 0; o < NORD; o++) {
        unsigned id = (rand() % NPROD) * 7 + 3;
        struct product *p = find_product(id);
        for (int r = 0; r < 50; r++) build_label(label, p);   /* 50 receipt lines */
        total += apply_discount(p->price, rand() % 20);
    }
    printf("orders=%d total=%.2f last=%s\n", NORD, total, label);
    return 0;
}
EOF
```

**Do not read the `#ifdef FAST` parts yet.** In Modules 14 and 15 you will find the slow code from the profile.

---

#### Step 2: Build the slow and the fast version

```bash
gcc -O2 -g -fno-omit-frame-pointer -o pricing pricing.c
gcc -O2 -g -fno-omit-frame-pointer -DFAST -o pricing-fast pricing.c
```

| Part | Meaning |
|------|---------|
| `-O2` | Normal optimisation, as for production. |
| `-g` | Add debug information: function names and source lines. |
| `-fno-omit-frame-pointer` | Keep the frame pointer, so `perf` can walk the call stack cheaply. |
| `-DFAST` | Build the optimised version. |
| `-o pricing`, `-o pricing-fast` | The output program names. |

Ubuntu builds its own packages (including the C library, glibc) with frame pointers since version 24.04. So call stacks through system libraries also work.

---

#### Step 3: Run the program

```bash
./pricing
```

**Sample output:**

```text
orders=20000 total=2390145.31 last=product 151339:85.75
```

The program processes 20,000 orders. For each order it finds the product, builds 50 receipt labels, and applies the discount. It runs for about 3 seconds.

---

### Lab 14.1: perf stat

#### What you will learn

`perf stat` counts events for a whole program run. With `-r` it runs the program several times and reports the **mean and the variation**. This gives you a run time you can trust and compare.

#### Before you begin

- You built `pricing` in Lab 14.0.
- Time needed: 5 minutes.

---

#### Step 1: Run the program 5 times and count events

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf stat -r 5 -e task-clock,context-switches,page-faults -- ./pricing > /dev/null
```

| Part | Meaning |
|------|---------|
| `-r 5` | Run the program 5 times. Report the mean and the variation. |
| `-e task-clock,context-switches,page-faults` | Count these software events. |
| `> /dev/null` | Hide the program's own output. `perf stat` prints on standard error, so you still see it. |

**Sample output:**

```text
 Performance counter stats for './pricing' (5 runs):

          2,914.62 msec task-clock                       #    0.999 CPUs utilized            ( +-  0.82% )
                 7      context-switches                 #    2.402 /sec                     ( +- 18.21% )
             2,553      page-faults                      #  875.928 /sec                     ( +-  0.02% )

            2.9172 +- 0.0241 seconds time elapsed  ( +-  0.83% )
```

---

#### Step 2: Read the output

| Value | Meaning |
|-------|---------|
| `2,914.62 msec task-clock` | Average CPU (Central Processing Unit) time per run: 2.9 seconds. |
| `( +- 0.82% )` | The variation between the 5 runs. |
| `2.9172 +- 0.0241 seconds time elapsed` | Average clock time, and its variation (24 ms (milliseconds)). |

**Rules:**

- **Always repeat a measurement.** One run is only an anecdote.
- **A difference smaller than the variation is not a real difference.** If a change makes the program 0.5% faster, but the variation is 0.83%, you cannot claim an improvement.

---

### Lab 14.2: perf record

#### What you will learn

`perf record` **samples** the program: many times per second, it records which function is running and its call stack. It saves the samples in a file. Functions that appear in many samples use the most CPU (Central Processing Unit) time.

#### Before you begin

- You built `pricing` in Lab 14.0.
- Time needed: 5 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Sample | One record of what the CPU (Central Processing Unit) was running at one moment, with the call stack. |
| Sampling frequency | How many samples per second, for each CPU (Central Processing Unit). |
| Call stack | The list of functions that called each other to reach the current function. |

---

#### Step 1: Record a profile

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf record -e cpu-clock -F 999 --call-graph dwarf -o pricing.data -- ./pricing > /dev/null
ls -lh pricing.data
```

| Part | Meaning |
|------|---------|
| `-e cpu-clock` | Take samples on a timer. On a physical host, the default is the hardware event `cycles`. In the VM (Virtual Machine), use `cpu-clock`. |
| `-F 999` | 999 samples per second per CPU (Central Processing Unit). An odd number avoids sampling in step with things that repeat at round intervals. |
| `--call-graph dwarf` | Record the call stack of each sample. `perf` copies 8 KB of the stack for each sample and finds the callers later from the unwind information in the program. I use `dwarf` here, not `-g` (frame pointers): `gcc` leaves out the frame pointer in small functions that call no other function, such as `find_product`. With `-g`, the caller `main` is then missing from the stack of `find_product`. |
| `-o pricing.data` | Save the samples in this file. |

**Sample output:**

```text
[ perf record: Woken up 4 times to write data ]
[ perf record: Captured and wrote 24.112 MB pricing.data (2911 samples) ]
-rw------- 1 jegan jegan 24M Dec 10 10:12 pricing.data
```

**How to read the output:** 2,911 samples in 2.9 seconds: one sample about every 1 ms (milliseconds). The file is about 24 MB because each sample has a copy of the stack. You will read this file in Lab 14.3.

---

### Lab 14.3: perf report

#### What you will learn

`perf report` reads the samples from `perf record` and ranks functions by the share of samples. In this lab you will find which functions use the most CPU (Central Processing Unit) time, and which program or library they are in.

#### Before you begin

- You recorded `pricing.data` in Lab 14.2.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Overhead | The percent of all samples that fell in this function. |
| Shared object (DSO) | The program or library file that contains the function, for example `libc.so.6`. |
| Hotspot | A function that uses a large share of CPU (Central Processing Unit) time. |

---

#### Step 1: Print the report as text

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf report -i pricing.data --stdio --no-children --sort comm,dso,sym 2>/dev/null | grep -v -e '^$' -e '^#$' | head -30
```

| Part | Meaning |
|------|---------|
| `-i pricing.data` | Read this file. |
| `--stdio` | Print plain text instead of the interactive screen. |
| `--no-children` | Count only the time **in** each function itself, not in the functions it calls. |
| `--sort comm,dso,sym` | Group by command, shared object and symbol (function). |
| `grep -v '^$'` | Remove empty lines. |

**Sample output:**

```text
# To display the perf.data header info, please use --header/--header-only options.
# Total Lost Samples: 0
# Samples: 2K of event 'cpu-clock'
# Event count (approx.): 2911000000
# Overhead  Command  Shared Object      Symbol
# ........  .......  .................  ..............................
    71.24%  pricing  pricing            [.] find_product
            |
            ---main
               find_product
    14.86%  pricing  libc.so.6          [.] __strlen_avx2
            |
            ---main
               build_label
               __strlen_avx2
     6.07%  pricing  libc.so.6          [.] __printf_buffer
     3.30%  pricing  pricing            [.] build_label
     1.41%  pricing  libc.so.6          [.] __printf_fp_buffer_1
     0.86%  pricing  [kernel.kallsyms]  [k] clear_page_erms
     0.03%  pricing  pricing            [.] apply_discount
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Overhead` | Share of samples in this function. |
| `Command` | Program name. |
| `Shared Object` | Binary or library that contains the function. |
| `Symbol` | Function name ([k] kernel, [.] user space). |

---

#### Step 2: Read the report

| Line | Meaning |
|------|---------|
| `71.24% ... find_product` | 71% of CPU (Central Processing Unit) time is **inside** `find_product`. This is the main hotspot. |
| `[.]` / `[k]` | User space function / kernel function. |
| `14.86% ... __strlen_avx2` | 15% is in `strlen` from the C library. The call chain under it shows who called it: `main` called `build_label`, which called `strlen`. |
| Your numbers | The shares depend on the CPU (Central Processing Unit). On my test VM (Virtual Machine) with a newer CPU, `find_product` was 92% and `strlen` (`__strlen_evex`) only 1.5%. `find_product` is always the top function. |
| `0.03% ... apply_discount` | Almost no time. **Optimising this function cannot help**, however clever the change. |

On Apple Silicon (arm64) VMs (Virtual Machines), the C library names are a little different, for example `__strlen_asimd`. The method is the same.

---

#### Step 3 (optional): Use the interactive view

```bash
perf report -i pricing.data
```

| Key | Action |
|-----|--------|
| Arrow keys | Move between functions. |
| `Enter` | Expand or collapse the call chain. |
| `a` | Annotate: show the source and machine code of the function (Lab 15.3). |
| `q` | Quit. |

---

### Lab 14.4: perf top

#### What you will learn

`perf top` shows hotspots **live**, for the whole system or for one process. It is the profiler version of `top`: useful to look, not to keep.

#### Before you begin

- You built `pricing` in Lab 14.0.
- You need **two terminals**.
- Time needed: 5 minutes.

---

#### Step 1: Run the program again and again (Terminal 1)

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
while true; do ./pricing > /dev/null; done
```

This loop runs `pricing` until you press `Ctrl+C`.

---

#### Step 2: Watch the whole system (Terminal 2)

```bash
sudo perf top -e cpu-clock -F 999
```

**Sample output:**

```text
Samples: 24K of event 'cpu-clock', 999 Hz, Event count (approx.): 6123110000 lost: 0/0 drop: 0/0
Overhead  Shared Object                 Symbol
  70.12%  pricing                       [.] find_product
  14.20%  libc.so.6                     [.] __strlen_avx2
   5.88%  libc.so.6                     [.] __printf_buffer
   3.10%  pricing                       [.] build_label
   0.91%  [kernel]                      [k] clear_page_erms
   0.54%  gnome-shell                   [.] 0x00000000000c1b2e
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Overhead` | Share of samples in this function. |
| `Shared Object` | Binary or library that contains the function. |
| `Symbol` | Function name ([k] kernel, [.] user space). |

**How to read the output:**

- The same hotspots as in Lab 14.3, now live.
- `gnome-shell ... 0x00000000000c1b2e`: a hex address instead of a function name. That program has **no symbols** installed. Lab 15.2 shows how to fix this.

Press `q` to quit.

---

#### Step 3: Watch one process only (Terminal 2)

```bash
sudo perf top -e cpu-clock -F 999 -p $(pgrep -n pricing)
```

`-p` limits `perf top` to one PID (Process ID). `pgrep -n pricing` gives the newest `pricing` process. Because the loop starts a new process every 3 seconds, the view stops when that process ends. Press `q` to quit.

---

#### Cleanup

In Terminal 1, press `Ctrl+C` to stop the loop.

---

## Module 15: Advanced Performance Analysis

### Module 15 theory

#### Call graphs

- A flat profile tells you which function used the CPU (Central Processing Unit).
- A **call graph** tells you **who called it**.
- That matters: `memcpy` at 30% means little until you know which part of your program calls `memcpy` so often.

- To build call graphs, `perf` must walk the stack of each sample. There are three ways:

| Method | Option | Notes |
|--------|--------|-------|
| Frame pointers | `-g` (or `--call-graph fp`) | Fast and small. Needs code built with frame pointers. Ubuntu 24.04 and newer build their packages with frame pointers. Build your own code with `-fno-omit-frame-pointer`. |
| DWARF | `--call-graph dwarf` | Works without frame pointers, using debug information. Much larger `perf.data` files and more overhead. |
| LBR (Last Branch Record) | `--call-graph lbr` | A hardware feature of Intel CPUs (Central Processing Units). Not available in your VM (Virtual Machine). |

#### Debug symbols

- A **symbol** is the name of a function or variable, linked to its address in the binary.
- Without symbols, `perf report` shows hex addresses such as `0x00000000000011a9` instead of function names.

| Situation | Fix |
|-----------|-----|
| Your own program shows addresses | Build with `-g` and do not strip the binary. |
| A system library shows addresses | Ubuntu provides debug symbols through **debuginfod**, a server that tools query over the internet. `perf` and `gdb` use it when `DEBUGINFOD_URLS` is set. |
| A program in Java, Python or Node.js shows interpreter functions only | These runtimes need extra support (for example `perf-PID.map` files) to show their own function names. |

#### CPU hotspots

- A **hotspot** is a function or code path that uses a large share of the CPU (Central Processing Unit) time. Find it in two views:

| View | Shows | Use |
|------|-------|-----|
| `Self` | Time in the function's own code. | Where the CPU (Central Processing Unit) instructions run. |
| `Children` | Time in the function and everything it calls. | Which high-level operation uses the most CPU (Central Processing Unit) time. |

- A **flame graph** draws all sampled stacks in one picture.
- Each box is a function.
- The width of a box is its share of samples.
- Boxes above a box are the functions it called.
- Look for wide boxes, especially wide boxes near the top: that is where the CPU (Central Processing Unit) time is spent.
- The colours have no meaning.
- The order from left to right is alphabetical, not time.

#### Performance regressions

- A **regression** is when a new version of software is slower than the old version.
- To find the cause, profile both versions with the same workload and compare:

```bash
perf diff old.data new.data
```

- `perf diff` shows, for each function, the share in the old profile and the change in the new one.
- A function that grew from 5% to 35% is where to look first.
- Keep a profile of every release as a baseline, so you have something to compare with.

#### Interpreting stack and call-path evidence

- Read a stack from the bottom (`main`, `_start`, thread start) to the top (the function that was running).
- A function at the top of many stacks is a hotspot. The functions below it tell you which feature of the program caused the work.
- Check the full path before you blame a function. `malloc` at 20% may be correct and fast, while the real problem is the caller that allocates memory a million times in a loop.
- Kernel functions in user stacks (`[k]`) show system call or page fault work caused by the program.

---

**Tools used in this module**

| Tool                                            | What it is                                                                                               | Use it when                                               |
|-------------------------------------------------|----------------------------------------------------------------------------------------------------------|-----------------------------------------------------------|
| `perf report --children`, `--no-children`, `-G` | Shows time spent in a function itself (self) and including what it calls (children), with the call graph | You need the call path that leads to a hotspot            |
| `gcc -g`, `strip`, `file`, debuginfod           | Add, remove, check or download debug symbols                                                             | A profile shows hex addresses instead of function names   |
| `perf annotate`                                 | Shows the hot instructions and source lines inside one function                                          | You know the hot function and need the exact line         |
| `perf diff`                                     | Compares two profiles function by function                                                               | A new release is slower and you need to know what changed |
| `perf script` with the FlameGraph scripts       | Dumps every sampled stack, then draws them as an SVG (Scalable Vector Graphics: an image format that a web browser can open and zoom) flame graph                                         | You want to see the whole profile at once                 |

### Lab 15.1: Call graphs: self time and children time

#### What you will learn

A function can use a lot of CPU (Central Processing Unit) time in two ways:

| Term | Meaning |
|------|---------|
| **Self time** | Time in the function's **own code**. |
| **Children time** | Self time **plus** the time in all functions it calls. |

In this lab you will read both views, and find the **call path** that leads to a hotspot.

#### Before you begin

- You recorded `pricing.data` in Lab 14.2 (with `-g`).
- Time needed: 15 minutes.

---

#### Step 1: Show self and children time

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf report -i pricing.data --stdio --children --sort sym 2>/dev/null | grep -E '^ +[0-9]' | head -8
```

| Part | Meaning |
|------|---------|
| `--children` | Show two columns: children time and self time. Sort by children time. |
| `--sort sym` | One line for each function. |
| `grep -E '^ +[0-9]'` | Keep only the lines that start with a percent value. |

**Sample output:**

```text
    99.71%     0.00%  [.] __libc_start_call_main
    99.71%     0.00%  [.] main
    71.24%    71.24%  [.] find_product
    25.92%     3.30%  [.] build_label
    14.86%    14.86%  [.] __strlen_avx2
     7.70%     0.41%  [.] __snprintf
     6.07%     6.07%  [.] __printf_buffer
     0.03%     0.03%  [.] apply_discount
```

The first column is **children**, the second is **self**.

---

#### Step 2: Read the two columns

| Function | Children | Self | Meaning |
|----------|----------|------|---------|
| `main` | 99.7% | 0% | It does nothing itself. It only calls other functions. |
| `find_product` | 71.2% | 71.2% | All its time is in its own code. |
| `build_label` | 25.9% | 3.3% | Its own code uses little CPU (Central Processing Unit) time, but the functions it calls (`strlen`, `snprintf`) use a lot. |

**Important:** if you sort by self time only, `build_label` looks small (3.3%). But it is the **second target**: 26% of the time is under it.

**Method:**

1. Start from the top of the **children** view to find the branch that uses the most CPU (Central Processing Unit) time.
2. Use the **self** view to find the exact function that uses the time.

---

#### Step 3: Show the call path to a hotspot

```bash
perf report -i pricing.data --stdio --no-children -G --sort sym 2>/dev/null | sed -n '/find_product/,/^$/p' | head -8
```

| Part | Meaning |
|------|---------|
| `-G` | Show the call graph from the caller down (inverted), so you read from `main` to the hot function. |
| `sed -n '/find_product/,/^$/p'` | Print from the `find_product` line to the next empty line. |

The output shows the call path: `main` calls `find_product`.

---

#### How perf collects call stacks

| Option | How stacks are collected | Use when |
|--------|--------------------------|----------|
| `-g` or `--call-graph fp` | Frame pointers. Small and fast. | Code built with frame pointers (default on Ubuntu 24.04 and later). `gcc` still leaves out the frame pointer in a function that calls no other function, so that function's caller can be missing. |
| `--call-graph dwarf` | Copies part of the stack, then unwinds it with debug information. | Code built without frame pointers. Files are 10 to 50 times larger. |
| `--call-graph lbr` | CPU (Central Processing Unit) branch records. | Physical Intel hosts only, not in the VM (Virtual Machine). |

---

### Lab 15.2: Debug symbols

#### What you will learn

`perf` needs **symbols** to turn addresses into function names. In this lab you will see what a profile looks like without symbols, and learn how tools find the right debug information.

#### Before you begin

- You have `pricing.c` and `pricing.data` from Labs 14.0 and 14.2.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Symbol table | A list in a program file that maps addresses to function names. |
| Strip | Remove the symbol table and debug information from a program file, to make it smaller. |
| Build ID | A unique ID stored in each program file. Tools use it to find the matching debug information. |
| debuginfod | A server that sends debug information for a build ID, on demand. Ubuntu runs one at `https://debuginfod.ubuntu.com`. |

---

#### Step 1: Build a stripped copy of the program

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
gcc -O2 -o pricing-stripped pricing.c && strip pricing-stripped
file pricing pricing-stripped
```

| Part | Meaning |
|------|---------|
| `gcc -O2` (no `-g`) | Build without debug information. |
| `strip pricing-stripped` | Remove the symbol table too. |
| `file` | Show the file type and whether it has symbols. |

**Sample output:**

```text
pricing:          ELF 64-bit LSB pie executable, x86-64, ..., with debug_info, not stripped
pricing-stripped: ELF 64-bit LSB pie executable, x86-64, ..., stripped
```

---

#### Step 2: Profile the stripped program

```bash
perf record -e cpu-clock -F 999 -o stripped.data -- ./pricing-stripped > /dev/null 2>&1
perf report -i stripped.data --stdio --no-children 2>/dev/null | grep -E '^ +[0-9]' | head -4
```

**Sample output:**

```text
    70.88%  pricing-strippe  pricing-stripped   [.] 0x00000000000012e4
    14.91%  pricing-strippe  libc.so.6          [.] __strlen_avx2
     6.20%  pricing-strippe  libc.so.6          [.] __printf_buffer
     3.41%  pricing-strippe  pricing-stripped   [.] 0x0000000000001389
```

**How to read the output:**

- The program's own functions show only as addresses (`0x12e4`). The profile is still correct, but **you cannot tell which function is hot**.
- `libc.so.6` still shows names. Its exported function names stay after stripping, and Ubuntu can download its full debug information when needed.

---

#### Step 3: See the build IDs

```bash
perf buildid-list -i pricing.data | head -3
```

**Sample output:**

```text
4a1f0c6d2e9b8a31f05c7d2e1b9a4f60c3d8e2a7 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing
f2c9b1e07a5d3c48e1f69b20a7d4c8e3b15f0a92 /usr/lib/x86_64-linux-gnu/libc.so.6
6b10e2f4c8a19d73e05b2f6a1c9d8e4b7a3f2c10 [kernel.kallsyms]
```

Each file has a build ID. Tools use it to find matching debug information in three places:

1. In the program file itself.
2. In `/usr/lib/debug/.build-id/`.
3. From a debuginfod server.

---

#### Step 4: Check debuginfod support

```bash
perf version --build-options | grep -iE 'debuginfod|libdw|libunwind'
echo $DEBUGINFOD_URLS
```

**Sample output:**

```text
             debuginfod: [ on  ]  # HAVE_DEBUGINFOD_SUPPORT
                   libdw: [ on  ]  # HAVE_LIBDW_SUPPORT
https://debuginfod.ubuntu.com
```

`perf` was built with debuginfod support, and `DEBUGINFOD_URLS` points to the Ubuntu server (set up in the Setup Guide, step 14.8).

---

#### Production practice

- Ship stripped programs, but **keep the debug information**: in a `-dbgsym` package, or with `objcopy --only-keep-debug`.
- **Never profile in production with no way to get symbols back.**
- Kernel symbols need `kernel.kptr_restrict = 0` (already set in `/etc/sysctl.d/99-sre-lab.conf`). Otherwise kernel samples show as `[k] 0xffffffff...`.

---

### Lab 15.3: Finding hot instructions with perf annotate

#### What you will learn

`perf annotate` shows the **source lines and machine instructions** inside one function, with the share of samples on each. In this lab you will find where `find_product` spends its time.

#### Before you begin

- You recorded `pricing.data` in Lab 14.2.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Disassembly | The machine instructions of a function, shown as text. |
| Skid | In sampling, the sample is often recorded on the instruction **after** the slow one. |
| Linear search | Checking every item one by one until the right one is found. |
| Binary search | Searching a sorted list by halving the range each time. Much faster for large lists. |

---

#### Step 1: Annotate the hottest function

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf annotate -i pricing.data --stdio -s find_product --no-source 2>/dev/null | grep -vE '^\s*:?\s*$' | head -20
```

| Part | Meaning |
|------|---------|
| `-s find_product` | Annotate this function (symbol). |
| `--stdio` | Plain text output. |
| `--no-source` | Show only the machine instructions. With the source lines, `perf` also prints lines from the functions next to `find_product`, and the output is hard to read. |
| `grep -vE '^\s*:?\s*$'` | Hide empty lines. |
| `grep -vE '^\s*$'` | Remove empty lines. |

**Sample output (x86_64):**

```text
 Percent |      Source code & Disassembly of pricing for cpu-clock (2691 samples, percent: local period)
------------------------------------------------------------------------------------------------------
         : 3    Disassembly of section .text:
         : 5    00000000000013d0 <find_product>:
    0.00 :   13d0:   endbr64
    0.00 :   13d4:   mov    0x2c3d(%rip),%rax        # 4018 <catalog>
    0.04 :   13db:   lea    0x7a1200(%rax),%rdx
    0.00 :   13e2:   jmp    13f1 <find_product+0x21>
    0.00 :   13e4:   nopl   0x0(%rax)
   91.60 :   13e8:   add    $0x28,%rax
    3.31 :   13ec:   cmp    %rdx,%rax
    0.00 :   13ef:   je     13f6 <find_product+0x26>
    5.05 :   13f1:   cmp    %edi,(%rax)
    0.00 :   13f3:   jne    13e8 <find_product+0x18>
    0.00 :   13f5:   ret
    0.00 :   13f6:   xor    %eax,%eax
    0.00 :   13f8:   ret
```

---

#### Step 2: Read the annotation

| Column | Meaning |
|--------|---------|
| `Percent` | Share of this function's samples on this instruction. |
| `13e8:` | The address of the instruction. Your addresses can be different. |
| `add`, `cmp`, `jne` ... | The instruction. |

**What it shows:**

- 99.96% of the samples are in a loop of 5 instructions (addresses `13e8` to `13f3`).
- `cmp %edi,(%rax)`: compare one product ID with the ID that the program looks for.
- `add $0x28,%rax`: move 40 bytes (`0x28`, the size of `struct product`) to the next product.
- This is a **linear search**: on average it checks 100,000 products for each lookup.

**Conclusion:** the cost is not one slow instruction. It is **how many times the loop runs**. The fix is a better algorithm: a sorted array with binary search, or a hash table.

**Note on skid:** the sample is often recorded on the instruction after the slow one. Read the **hot area**, not one exact line.

---

### Lab 15.4: Performance regressions with perf diff

#### What you will learn

A **regression** is when a new release is slower than the old one. `perf diff` compares two profiles function by function, to show what changed.

**Scenario:** release 1.1 (`pricing-fast`) was fine. Release 1.2 (`pricing`) is 8 times slower. Compare the two profiles.

#### Before you begin

- You built `pricing` and `pricing-fast` in Lab 14.0.
- Time needed: 10 minutes.

---

#### Step 1: Put both releases under the same name

`perf diff` matches functions by program name. So run both builds under the same name, `app`, in two folders.

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
mkdir -p r11 r12
cp pricing-fast r11/app; cp pricing r12/app
```

---

#### Step 2: Record a profile of each release

```bash
(cd r11 && perf record -e cpu-clock -F 999 -g -o ../r11.data -- ./app > /dev/null)
(cd r12 && perf record -e cpu-clock -F 999 -g -o ../r12.data -- ./app > /dev/null)
```

The `( ... )` brackets run the commands in a sub-shell, so `cd` does not change your current folder.

---

#### Step 3: Compare the profiles

```bash
perf diff r11.data r12.data --sort sym 2>/dev/null | grep -E '^# Baseline|^ +[0-9]' | head -10
```

**Sample output:**

```text
# Baseline  Delta Abs  Symbol
    11.20%    +60.04%  [.] find_product
     2.10%    +12.76%  [.] __strlen_avx2
    44.81%    -38.74%  [.] __printf_buffer
    15.30%    -13.89%  [.] __printf_fp_buffer_1
     9.62%     -9.62%  [.] cmp_id
     5.88%     -5.88%  [.] bsearch
     8.02%     -4.72%  [.] build_label
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Baseline` | Share of samples in the old profile. |
| `Delta Abs` | Change in share in the new profile. |
| `Symbol` | Function name ([k] kernel, [.] user space). |

---

#### Step 4: Read the comparison

| Column | Meaning |
|--------|---------|
| `Baseline` | Share of samples in the old release (1.1). |
| `Delta Abs` | Change in percentage points in the new release (1.2). |

**What changed:**

| Function | Change | Meaning |
|----------|--------|---------|
| `find_product` | +60 points | It became the main hotspot. |
| `bsearch`, `cmp_id` | disappeared | Release 1.2 replaced the binary search with a linear search. |
| `__strlen_avx2` | +12.8 points | `strlen` moved into the loop condition in `build_label`. On a newer CPU (Central Processing Unit) `strlen` is so fast that its share can go down. On my test VM (Virtual Machine) it was -4.1 points. Then `find_product` is the only big change. |
| `__printf_buffer` and others | went down | They did **not** get faster. They are a smaller share of a much larger total. |

**Rule:** `perf diff` shows **shares**, not time. Always pair it with the absolute time from `perf stat`.

---

### Lab 15.5: Reading stacks as a flame graph

#### What you will learn

A **flame graph** draws all recorded call stacks in one picture, so you can see in one view where CPU (Central Processing Unit) time goes. In this lab you will make one from `pricing.data` and learn to read it.

#### Before you begin

- You recorded `pricing.data` in Lab 14.2.
- The VM (Virtual Machine) has internet access (to download the FlameGraph scripts).
- Time needed: 15 minutes.

---

#### Step 1: Download the FlameGraph scripts

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
git clone --depth 1 https://github.com/brendangregg/FlameGraph.git
```

`--depth 1` downloads only the latest version, not the full history.

---

#### Step 2: Convert the samples into a flame graph

```bash
perf script -i pricing.data -F comm,tid,time,ip,sym,dso > pricing.stacks
./FlameGraph/stackcollapse-perf.pl pricing.stacks > pricing.folded
./FlameGraph/flamegraph.pl --title "pricing v1.2 (cpu-clock)" pricing.folded > pricing.svg
```

| Command | What it does |
|---------|--------------|
| `perf script -i pricing.data` | Print every sample with its full call stack, as text. |
| `-F comm,tid,time,ip,sym,dso` | Print only these fields. Without `-F`, `perf script` also prints the sample period (1,001,001 ns (nanoseconds) at 999 Hz). Then `stackcollapse-perf.pl` adds up nanoseconds, not samples. |
| `stackcollapse-perf.pl` | Fold the stacks: one line for each unique stack, with the number of samples. |
| `flamegraph.pl` | Draw the folded stacks as an SVG (Scalable Vector Graphics) picture. |

---

#### Step 3: Look at the folded file

```bash
sort -t' ' -k2 -n -r pricing.folded | head -3
```

`sort -t' ' -k2 -n -r` sorts the lines by the number after the space, largest first.

**Sample output:**

```text
pricing;_start;__libc_start_main_impl;__libc_start_call_main;main;find_product 2074
pricing;_start;__libc_start_main_impl;__libc_start_call_main;main;build_label;__strlen_avx2 433
pricing;_start;__libc_start_main_impl;__libc_start_call_main;main;build_label;snprintf;__vsnprintf_internal;__printf_buffer 177
```

Each line is one stack, from the outer function to the inner function, separated by `;`, then the number of samples. This is plain text, so you can use `grep` on it or compare two files.

---

#### Step 4: Open the flame graph

```bash
firefox pricing.svg &
```

---

#### Step 5: Read the flame graph

| Rule | Meaning |
|------|---------|
| Each box is a function. | |
| **Width** = share of samples where the function was on the stack. | A wide box uses a lot of CPU (Central Processing Unit) time, itself or in its children. |
| **Y axis** = stack depth. | Callers are below, the functions they call are above. |
| **X axis** is sorted alphabetically. | It is **not** time. Left and right mean nothing. |
| Colours have no meaning. | |

**Look for the widest boxes near the top.** That is where the CPU (Central Processing Unit) spends its time. In this profile: `find_product`, then `__strlen_avx2` above `build_label`.

Click a box to zoom in. Click the bottom box to zoom out.

**Note:** `perf script report flamegraph` makes an HTML flame graph directly, but the page loads a JavaScript library from the internet when you open it.

---

## Module 16: Measuring Improvements

### Module 16 theory

#### Identifying optimisation opportunities

- Optimise only what the profile shows.
- A good opportunity has three properties:

1. It uses a large share of the time. Making a function that uses 2% of the time twice as fast saves only 1%.
2. There is a clear reason why it is slow: wrong algorithm, repeated work, poor memory access pattern, too many system calls.
3. The fix is safe and can be tested.

The maximum gain is limited by **Amdahl's law**:

```text
overall speed-up = 1 / ( (1 - p) + p / s )
```

- `p` is the part of the time that you improve, and `s` is how much faster that part becomes.
- Example: a function uses 60% of the time (`p = 0.6`) and you make it 3 times faster (`s = 3`).
- Overall speed-up = 1 / (0.4 + 0.2) = 1.67.
- The program is 1.67 times faster, not 3 times.

#### Comparing profiling results

- Compare profiles only when the conditions are the same: same input, same machine, same load, same build options.
- Use the same `perf record` options for both runs.
- Use `perf diff` for function-level changes, and compare `perf stat` counters (task-clock, instructions, IPC (Instructions Per Cycle)) for overall changes.

#### Measuring before and after performance

- Measurements vary from run to run, because of caches, CPU (Central Processing Unit) frequency and other work on the system. So:

- Run each test several times. `perf stat -r 10` gives the average and the variation.
- Warm up first if the real system runs warm (page cache, JIT (Just-In-Time: compiling code to machine code while the program runs) compilers).
- Measure what users see: response time or job duration, not only CPU (Central Processing Unit) percentage.
- Treat a difference smaller than the run-to-run variation as no difference.

| Measurement | Before | After | Change |
|-------------|--------|-------|--------|
| Nightly report job time (average of 10 runs) | 2.41 s +- 0.6% | 1.38 s +- 0.8% | 1.75 times faster |
| task-clock | 2,390 ms (milliseconds) | 1,361 ms (milliseconds) | -43% |

#### Avoiding premature optimisation

- **Premature optimisation** is changing code for speed before you have measured that it is slow.
- It makes code harder to read and maintain, and often improves a part that did not matter.
- Measure first, find the hotspot, fix that, then measure again.
- After every fix the hotspot moves: profile again before you choose the next change.

#### Documenting performance improvements

- Write down each improvement so that others can check it and repeat it.
- Example for a nightly report job (Lab 16.4 does the same for the `pricing` program):

| Item | Example |
|------|---------|
| Problem | `parse_date` used 62% of the CPU (Central Processing Unit) time of the nightly report job (perf report, file `report-before.txt`). |
| Cause | The date format was compiled again for every one of 2 million lines. |
| Change | Compile the date format once, at program start. |
| Test method | `perf stat -r 10 ./report`, same input file, same VM (Virtual Machine). |
| Result | 2.41 s to 1.38 s, 1.75 times faster, identical output (file `report-after.txt`). |
| Risks | None found. Memory use unchanged. |

---

**Tools used in this module**

| Tool                                 | What it is                                            | Use it when                                                             |
|--------------------------------------|-------------------------------------------------------|-------------------------------------------------------------------------|
| `perf stat -r 10`                    | Repeated runs with mean and variation                 | You need before and after timings that hold up to questions             |
| `md5sum`                             | Checksum of a program's output                        | You check that the faster version still gives the same answer           |
| `perf record`, `perf report`         | Sampling profile                                      | You look for the next hotspot after a fix                               |
| Amdahl's law (a formula, not a tool) | The best overall speed-up from making one part faster | You decide whether an optimisation is useful before you start |

### Lab 16.1: Measure before and after properly

#### What you will learn

To prove an optimisation, you need two things:

1. A **timing difference** that is larger than the normal variation.
2. The **same output** as before. An optimisation that changes the result is a bug.

In this lab you will compare the slow and the fast pricing program in this way.

#### Before you begin

- You built `pricing` and `pricing-fast` in Lab 14.0.
- Nothing else heavy is running. Check with `mpstat 1 3`: `%idle` should be above 90.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Speed-up | Old time / new time. 8 means 8 times faster. |
| Checksum (`md5sum`) | A short code calculated from data. If two outputs have the same checksum, they are the same. |

---

#### Step 1: Time each version 10 times

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf stat -r 10 -e task-clock -- ./pricing      > /dev/null 2> before.txt
perf stat -r 10 -e task-clock -- ./pricing-fast > /dev/null 2> after.txt
grep -E 'task-clock|elapsed' before.txt after.txt
```

| Part | Meaning |
|------|---------|
| `-r 10` | Run 10 times. |
| `> /dev/null` | Hide the program output. |
| `2> before.txt` | Save the `perf stat` result (standard error) in a file. |
| `grep ... before.txt after.txt` | Show the main lines of both files. |

**Sample output:**

```text
before.txt:          2,911.40 msec task-clock     #    0.999 CPUs utilized   ( +-  0.61% )
before.txt:            2.9142 +- 0.0178 seconds time elapsed  ( +-  0.61% )
after.txt:             351.22 msec task-clock     #    0.998 CPUs utilized   ( +-  1.12% )
after.txt:             0.3519 +- 0.0039 seconds time elapsed  ( +-  1.12% )
```

---

#### Step 2: Check that the output is the same

```bash
./pricing | md5sum; ./pricing-fast | md5sum
```

**Sample output:**

```text
9d1e2c4b7a0f3e6d5c8b1a2f4e7d0c9b  -
9d1e2c4b7a0f3e6d5c8b1a2f4e7d0c9b  -
```

The two checksums match: the fast version gives the same output.

---

#### Step 3: Calculate the result

- Speed-up = 2.914 / 0.352 = **8.3 times**.
- The variation is about 1% for each version. This is far smaller than the difference, so **the improvement is real**.

---

#### Rules for a fair comparison

- Same machine.
- Same input.
- Same build options, except for the change.
- At least 5 runs of each version.
- Nothing else heavy running (check `mpstat` first).
- Report the **mean with its variation**.

Keep `before.txt` and `after.txt`. You need them in Lab 16.4.

---

### Lab 16.2: Find the next opportunity

#### What you will learn

Every fix **moves the bottleneck**. After an optimisation, profile again to see where the time goes now.

#### Before you begin

- You built `pricing-fast` in Lab 14.0.
- Time needed: 10 minutes.

---

#### Step 1: Profile the fast version

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
perf record -e cpu-clock -F 999 -g -o fast.data -- ./pricing-fast > /dev/null
perf report -i fast.data --stdio --no-children --sort sym 2>/dev/null | grep -E '^ +[0-9]' | head -6
```

**Sample output:**

```text
    21.99%  [.] __printf_fp_buffer_1.isra.0
    14.14%  [.] __mpn_divrem
    13.09%  [.] __printf_buffer
     7.85%  [.] __strlen_evex
     6.81%  [.] build_label
     4.71%  [.] __printf_buffer_write
```

---

#### Step 2: Read the new profile

- `find_product` is gone from the top. The binary search (`bsearch`, `cmp_id`) is so small now that it is not in the top 6.
- `__printf_fp_buffer_1`, `__mpn_divrem`, `__printf_buffer` and `__printf_buffer_write` are parts of `snprintf`. Together, more than 50% of the time is now **formatting the label** with `snprintf`. `__mpn_divrem` and `__printf_fp_buffer_1` turn the price (a `double`) into text.
- `build_label` formats the same label **50 times for each order**, for the same product.

**Next fix:** build the label once for each product, and reuse it.

**Rule:** profile again after every change.

---

### Lab 16.3: Avoiding premature optimisation

#### What you will learn

**Premature optimisation** means spending time to make code faster before you know that this code matters. **Amdahl's law** tells you the most an optimisation **can** gain, before you start work on it.

#### Before you begin

- You have the `pricing` profile from Lab 14.3.
- Time needed: 10 minutes.

---

#### Step 1: Learn the formula

```text
overall speed-up = 1 / ( (1 - p) + p / s )
```

| Symbol | Meaning |
|--------|---------|
| `p` | The fraction of total time in the part you change (from the profile). |
| `s` | How many times faster that part becomes. |

When `s` is very large (the part becomes "infinitely fast"), the speed-up is `1 / (1 - p)`. **This is the upper limit.**

---

#### Step 2: Calculate the limit for each function

Use the self and children times from Labs 14.3 and 15.1.

| Target in v1.2 | p (from profile) | If made 10 times faster | If made infinitely fast |
|----------------|------------------|-------------------------|-------------------------|
| `find_product` | 0.712 | 2.8 times | 3.5 times |
| `build_label` and its calls | 0.259 | 1.3 times | 1.35 times |
| `apply_discount` | 0.0003 | 1.0003 times | 1.0003 times (saves 0.9 ms (milliseconds)) |

Example for `find_product`, 10 times faster: 1 / (0.288 + 0.0712) = 1 / 0.359 = 2.8.

---

#### Step 3: Draw the conclusion

A developer who spends one day making `apply_discount` faster saves **less than 1 ms (milliseconds) out of 2.9 seconds**.

**Profile first. Then work on the part with the largest `p`.**

---

### Lab 16.4: Document the improvement

#### What you will learn

Record every optimisation in a form that **another engineer can check**: what changed, why, how it was measured, and the numbers.

#### Before you begin

- You have `before.txt` and `after.txt` from Lab 16.1, and the profiles from Labs 14.2, 15.4 and 15.5.
- Time needed: 10 minutes.

---

#### Step 1: Copy the template and fill it in

Use your own numbers. The example shows the values from the sample outputs.

| Field | Example |
|-------|---------|
| Change | `find_product`: linear search replaced by `bsearch` on the sorted catalog. `strlen` moved out of the `build_label` loop. |
| Evidence for the change | `perf report`: `find_product` 71% self; `__strlen_avx2` 15%, called from `build_label`. |
| Test setup | sre-lab VM (Virtual Machine), 4 vCPU, kernel 7.0, `gcc -O2 -g -fno-omit-frame-pointer`, input NORD=20000. |
| Before | 2.914 s +- 0.6% (10 runs) |
| After | 0.352 s +- 1.1% (10 runs) |
| Result | 8.3 times faster, identical output (md5). |
| Files | `before.txt`, `after.txt`, `r11.data`, `r12.data`, `pricing.svg` |
| Next opportunity | Label formatting, about 65% of the remaining time. |

---

#### Step 2: Check your record

Ask a partner to read your record and answer:

1. Can they repeat the test from the "Test setup" line alone?
2. Does each claim point to a file?
3. Is the difference larger than the variation?

If any answer is "no", add the missing information.

---

## Day 4 Hands-on Investigation: Profiling a production service

### The scenario

`logsvc` reads application log lines and reports latency statistics. Since a recent release, it uses a full CPU (Central Processing Unit) and processes only about **90,000 lines per second**. The upstream system sends **400,000 lines per second** at peak.

Your task: find the CPU (Central Processing Unit) hotspot **on the running service, without restarting it for diagnosis**, and recommend a measurable improvement.

### What you will learn

- Profile a running service with `perf top` and `perf record -p`.
- Use the children view and the call graph to find **who calls** the slow library functions.
- Test a fix, measure the gain, and profile again to decide when to stop.

### Before you begin

- You finished Modules 14 and 15.
- Time needed: 60 minutes.

Files for this investigation: [`logsvc.c`](scripts/logsvc.c). The steps below create the same file with `cat`, so you can use either.

**Terms used in this investigation**

| Term | Meaning |
|------|---------|
| Regular expression (regex) | A text pattern, for example `latency_ms=([0-9]+)`, used to find and extract parts of a line. |
| `regcomp` | Compiles a regex pattern into an internal form. This is slow. |
| `regexec` | Matches a compiled regex against a line. This is fast. |
| `malloc`, `free` | Allocate and release memory. |
| Throughput | Work done per second, here lines per second. |

---

### Part A: Setup (everyone)

#### Step A1: Create the service

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
cat > logsvc.c <<'EOF'
// logsvc.c: simulated log-processing service. Prints throughput every 5 s.
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static const char *levels[] = { "INFO", "WARN", "ERROR", "DEBUG" };

/* make_line simulates reading one line of input */
__attribute__((noinline)) static void make_line(char *b, size_t n, unsigned i) {
    snprintf(b, n, "2026-12-10T10:%02u:%02u.%03u host%u app[%u]: %s user=%u order=%u latency_ms=%u",
             (i / 60) % 60, i % 60, i % 1000, i % 8, 1000 + i % 50, levels[i % 4],
             i % 9973, i * 7 % 100000, i % 500);
}
__attribute__((noinline)) static int parse_line(const char *line, unsigned *lat) {
#ifdef FIXED
    static regex_t re; static int ready;
    if (!ready) { regcomp(&re, "latency_ms=([0-9]+)", REG_EXTENDED); ready = 1; }
#else
    regex_t re;
    regcomp(&re, "latency_ms=([0-9]+)", REG_EXTENDED);
#endif
    regmatch_t m[2];
    int ok = regexec(&re, line, 2, m, 0) == 0;
    if (ok) *lat = (unsigned)atoi(line + m[1].rm_so);
#ifndef FIXED
    regfree(&re);
#endif
    return ok;
}
static int cmp(const void *a, const void *b) {
    unsigned x = *(const unsigned *)a, y = *(const unsigned *)b; return (x > y) - (x < y);
}
int main(void) {
    char line[256]; unsigned lat[1000]; unsigned long total = 0, i = 0;
    time_t last = time(NULL);
    for (;;) {
        for (int k = 0; k < 1000; k++) { make_line(line, sizeof line, i++); parse_line(line, &lat[k]); }
        qsort(lat, 1000, sizeof lat[0], cmp);
        total += 1000;
        if (time(NULL) - last >= 5) {
            printf("lines/s=%lu p99_latency_ms=%u\n", total / 5, lat[989]); fflush(stdout);
            total = 0; last = time(NULL);
        }
    }
}
EOF
```

**What the service does:** in a loop, it creates a log line (`make_line`, simulates reading input), finds `latency_ms=<number>` in it (`parse_line`), and every 5 seconds prints the lines per second and the p99 latency value.

**Do not read the `#ifdef FIXED` parts yet.** Find the problem from the profile.

#### Step A2: Build both versions and start the service

```bash
gcc -O2 -g -fno-omit-frame-pointer -o logsvc logsvc.c
gcc -O2 -g -fno-omit-frame-pointer -DFIXED -o logsvc-fixed logsvc.c
sudo systemd-run --unit=logsvc -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/logsvc
```

The service now runs as `logsvc.service`.

---

### Part B: Investigation steps

#### Step 1: Measure the symptom

```bash
sleep 20; journalctl -u logsvc -n 3 --no-pager -o cat | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-before.txt
P=$(systemctl show -p MainPID --value logsvc)
pidstat -u -p $P 5 1 | tail -1
```

| Part | Meaning |
|------|---------|
| `journalctl -u logsvc -n 3 -o cat` | The last 3 lines of the service output, without time stamps (`-o cat`). |
| `P=$(systemctl show ...)` | Save the PID (Process ID) of the service. |
| `pidstat -u -p $P 5 1` | CPU (Central Processing Unit) use of the service over 5 seconds. |

**Sample output:**

```text
lines/s=100800 p99_latency_ms=494
lines/s=86400 p99_latency_ms=494
lines/s=90800 p99_latency_ms=494
Average:     1000      15320   99.20    0.40    0.00    0.00   99.60     -  logsvc
```

**How to read the output:**

- About 90,000 lines per second (the average of the three lines). Your numbers can be different.
- One CPU (Central Processing Unit) at 100%, almost all in user space (`%usr` 99.2).
- CPU (Central Processing Unit) cost per line = 1 CPU (Central Processing Unit) second / 91,000 lines = **11 microseconds per line**.

#### Step 2: Look live with perf top

```bash
sudo perf top -e cpu-clock -p $P
```

**Sample output:**

```text
Overhead  Shared Object     Symbol
  17.85%  libc.so.6         [.] _int_malloc
  10.59%  libc.so.6         [.] malloc_consolidate
   8.49%  libc.so.6         [.] build_trtable
   7.24%  libc.so.6         [.] _int_free
   6.40%  libc.so.6         [.] re_compile_internal
   4.94%  libc.so.6         [.] unlink_chunk.isra.0
   4.31%  libc.so.6         [.] malloc
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Overhead` | Share of samples in this function. |
| `Shared Object` | Binary or library that contains the function. |
| `Symbol` | Function name ([k] kernel, [.] user space). |

**How to read the output:** none of the top functions belong to `logsvc` itself. They are C library functions for memory allocation (`_int_malloc`, `malloc_consolidate`, `_int_free`, `malloc`) and for regular expressions (`build_trtable`, `re_compile_internal`). You need the call graph to see **who calls them**.

Press `q` to quit.

#### Step 3: Record with call graphs for 20 seconds, without stopping the service

```bash
sudo perf record -e cpu-clock -F 999 -g -p $P -o ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-before.data -- sleep 20
sudo chown $USER ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-before.data
perf report -i ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-before.data --stdio --children --sort sym 2>/dev/null | grep -E '^ +[0-9]' | \
  grep -E ' main$|parse_line|regexec|regcomp|regfree|build_trtable|_int_malloc|make_line' | grep -v plt
```

| Part | Meaning |
|------|---------|
| `-p $P` | Attach to the running service. It does not stop. |
| `-- sleep 20` | Record for 20 seconds. |
| `grep -E ' main$\|parse_line\|...'` | Keep only the lines of the functions in this list. The full report has more than 50 lines. |
| `grep -v plt` | Hide the `@plt` lines. They are small jump entries, not real work. |
| `chown $USER` | `perf record` ran as root, so the file belongs to root. Give it to your user (`$USER`), so you can read it without `sudo`. |

**Sample output:**

```text
   100.00%     0.01%  [.] main
    96.77%     0.03%  [.] parse_line.isra.0
    50.78%     0.14%  [.] regexec@@GLIBC_2.3.4
    28.47%     8.49%  [.] build_trtable
    25.65%     0.06%  [.] __GI___regcomp
    24.38%    17.85%  [.] _int_malloc
    20.02%     0.03%  [.] __GI___regfree
     2.95%     0.05%  [.] make_line.constprop.0
```

**How to read the output (first column = children time):**

| Function | Children | Meaning |
|----------|----------|---------|
| `parse_line` | 97% | Almost all the work is under this function. |
| `regcomp` | 26% | **Compiling** the regex. |
| `regfree` | 20% | **Freeing** the compiled regex. |
| `regexec` | 51% | **Matching** the line. More than half of it is `build_trtable` (28%). |
| `build_trtable` | 28% | The matcher builds its state tables. It keeps them inside the compiled regex, so a regex that is used again does not build them again. Here every line gets a new regex, so the tables are built for every line. |
| `_int_malloc` | 24% | Memory allocation, under `regcomp` and `build_trtable`. |
| `make_line` | 3% | The simulated input. Out of scope. |

`regcomp`, `regfree` and `build_trtable` together are about 74% of the CPU (Central Processing Unit) time. All three come from making a new regex for every line.

#### Step 4: Confirm the call path

```bash
perf report -i ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-before.data --stdio --no-children -S _int_malloc -G 2>/dev/null | grep -v -e '^$' -e '^#' | head -16
```

| Part | Meaning |
|------|---------|
| `-S _int_malloc` | Show only this symbol. |
| `-G` | Show the call graph from the caller down. |
| `grep -v -e '^$' -e '^#'` | Hide empty lines and the header lines that start with `#`. |

**Sample output:**

```text
    17.85%  logsvc   libc.so.6
            |
            ---_start
               __libc_start_main@@GLIBC_2.34
               __libc_start_call_main
               main
               |
                --17.81%--parse_line.isra.0
                          |
                          |--11.61%--regexec@@GLIBC_2.3.4
                          |          re_search_internal
                          |          |
                          |          |--7.81%--build_trtable
                          |          |          |
                          |          |          |--2.75%--__libc_calloc
                          |          |          |          _int_malloc
```

The stack proves that the memory allocation cost comes from the regex functions, called by `parse_line`, **for every line**. The rest of `_int_malloc` (about 6%) is under `regcomp`. Scroll further down the full output to see it.

#### Step 5: Form a hypothesis from the source code

Now read the function `parse_line` in `logsvc.c` (the part **without** `FIXED`).

For every line, the service **compiles** the regex, uses it once, and frees it. But the pattern **never changes**.

**Hypothesis:** compile the regex once at start-up. This removes `regcomp`, `regfree` and most of `build_trtable`: about 74% of the CPU (Central Processing Unit) cost per line. So throughput should rise about 4 times or more.

#### Step 6: Test the fix and measure

```bash
sudo systemctl stop logsvc
sudo systemd-run --unit=logsvc -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/logsvc-fixed
sleep 20; journalctl -u logsvc -n 3 --no-pager -o cat | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-after.txt
P=$(systemctl show -p MainPID --value logsvc)
sudo perf stat -e task-clock -p $P -- sleep 10 2>&1 | grep -E 'task-clock|elapsed'
```

**Sample output:**

```text
lines/s=809800 p99_latency_ms=494
lines/s=763200 p99_latency_ms=494
lines/s=870000 p99_latency_ms=494
         10,001.41 msec task-clock                       #    1.000 CPUs utilized
      10.001792460 seconds time elapsed
```

**How to read the output:**

| | Before | After |
|-|--------|-------|
| Lines per second | 91,000 | 815,000 (9 times more) |
| CPU (Central Processing Unit) per line | 11 us (microseconds) | 1.2 us (microseconds) |
| CPU (Central Processing Unit) use | 1 full CPU (Central Processing Unit) | 1 full CPU (it works as fast as it can) |
| `p99_latency_ms` | 494 | 494 (the output is the same) |

#### Step 7: Profile again

```bash
sudo perf record -e cpu-clock -F 999 -g -p $P -o ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-after.data -- sleep 10
sudo chown $USER ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-after.data
perf report -i ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day4-after.data --stdio --children --sort sym 2>/dev/null | grep -E '^ +[0-9]' | \
  grep -E 'parse_line|regexec|regcomp|make_line|_int_malloc|__printf_buffer$' | grep -v plt
```

**Sample output:**

```text
    73.71%     0.22%  [.] parse_line.isra.0
    72.53%     1.00%  [.] regexec@@GLIBC_2.3.4
    24.11%     0.73%  [.] make_line.constprop.0
    14.62%     8.46%  [.] __printf_buffer
     3.46%     2.56%  [.] _int_malloc
```

**How to read the output:** `regcomp` is gone. `_int_malloc` fell from 24% to 3.5%. Now `regexec` (72%) is the real work: matching each line. `make_line`, the simulated input, is 24%. 815,000 lines per second is 2 times the 400,000 peak requirement. **Stop optimising here.**

#### Step 8: Write the recommendation

| Item | Finding |
|------|---------|
| Symptom | 91,000 lines/s at 100% of one CPU (Central Processing Unit). The peak need is 400,000 lines/s. |
| Hotspot | A new regex for every line inside `parse_line`: `regcomp` 26%, `regfree` 20%, `build_trtable` 28% of CPU (children), with their `malloc`/`free`. |
| Evidence | `day4-before.data` (children view and `_int_malloc` call graph), `day4-before.txt`. |
| Change | Compile the regex once at start-up (`logsvc-fixed`). |
| Result | 815,000 lines/s, 9 times more. 1.2 us (microseconds) CPU (Central Processing Unit) per line instead of 11 us (microseconds). Same output. |
| Evidence after | `day4-after.txt`, `day4-after.data`. |
| Next step | None needed for the target. Optional: replace the regex with `strstr` + `strtoul` for a further gain. |

---

### Cleanup

```bash
sudo systemctl stop logsvc
rm -rf ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/r11 ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/r12 ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/*.data
```

---
