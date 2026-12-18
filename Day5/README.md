# Day 5: Dynamic Tracing and Production Incident Investigation

At the end of Day 5 you can:

- List and inspect BPF (Berkeley Packet Filter: the kernel feature that runs small verified programs inside the kernel) programs.
- Write bpftrace one-liners and short scripts with tracepoints, kprobes and uprobes.
- Read container metrics from the host.
- Run a full investigation, from the first symptom to a written incident report.

bpftrace syntax note: Ubuntu 26.04 ships a recent bpftrace that uses `args.field` to read tracepoint arguments. Older versions (0.20 and earlier) used `args->field`. If a one-liner fails with a syntax error on `args.`, try `args->`.

Back to the [course README](../README.md).

## Contents

- [Today's agenda](#todays-agenda)
- [Install the tools for Day 5](#install-the-tools-for-day-5)
- [Module 17: Introduction to eBPF](#module-17-introduction-to-ebpf)
  - [Module 17 theory](#module-17-theory)
  - [Lab 17.1: BPF programs already running in your VM](#lab-171-bpf-programs-already-running-in-your-vm)
  - [Lab 17.2: Watch a tool load its program](#lab-172-watch-a-tool-load-its-program)
  - [Lab 17.3: The BPF verifier](#lab-173-the-bpf-verifier)
  - [Lab 17.4: Probe types](#lab-174-probe-types)
- [Module 18: Introduction to bpftrace](#module-18-introduction-to-bpftrace)
  - [Module 18 theory](#module-18-theory)
  - [Lab 18.1: Tracepoints](#lab-181-tracepoints)
  - [Lab 18.2: kprobes and kretprobes](#lab-182-kprobes-and-kretprobes)
  - [Lab 18.3: uprobes on user-space functions](#lab-183-uprobes-on-user-space-functions)
  - [Lab 18.4: Maps and aggregations](#lab-184-maps-and-aggregations)
  - [Lab 18.5: Histograms: run queue latency and disk latency](#lab-185-histograms-run-queue-latency-and-disk-latency)
  - [Lab 18.6: Stack traces](#lab-186-stack-traces)
- [Module 19: Linux in Modern Production Platforms](#module-19-linux-in-modern-production-platforms)
  - [Module 19 theory](#module-19-theory)
  - [Lab 19.1: A container is a process](#lab-191-a-container-is-a-process)
  - [Lab 19.2: The container's cgroup](#lab-192-the-containers-cgroup)
  - [Lab 19.3: Host versus container metrics](#lab-193-host-versus-container-metrics)
  - [Lab 19.4: CPU throttling](#lab-194-cpu-throttling)
  - [Lab 19.5: Memory limits and container OOM events](#lab-195-memory-limits-and-container-oom-events)
  - [Lab 19.6: Where observability platforms get their numbers](#lab-196-where-observability-platforms-get-their-numbers)
- [Module 20: Capstone Production Investigation](#module-20-capstone-production-investigation)
  - [Module 20 theory](#module-20-theory)
  - [Capstone: Production investigation](#capstone-production-investigation)

---

## Today's agenda

- The list below is the order of work for Day 5.
- GitHub shows checkboxes in a README.md file, but you cannot click them here. A README is display only.
- To track progress, use the [Day 5 agenda issue](https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia/issues). In a GitHub Issue the same checkboxes can be ticked, and GitHub shows the progress, for example "6 of 18 tasks".
- Only people with write access to the repository can tick the boxes in that issue. I tick each item when the class finishes it.

- [ ] Install the tools for Day 5
- [ ] **Module 17: Introduction to eBPF**
  - [ ] Module 17 theory
  - [ ] Lab 17.1: BPF (Berkeley Packet Filter) programs already running in your VM (Virtual Machine: a computer that runs in software on a physical host)
  - [ ] Lab 17.2: Watch a tool load its program
  - [ ] Lab 17.3: The BPF (Berkeley Packet Filter) verifier
  - [ ] Lab 17.4: Probe types
- [ ] **Module 18: Introduction to bpftrace**
  - [ ] Module 18 theory
  - [ ] Lab 18.1: Tracepoints
  - [ ] Lab 18.2: kprobes and kretprobes
  - [ ] Lab 18.3: uprobes on user-space functions
  - [ ] Lab 18.4: Maps and aggregations
  - [ ] Lab 18.5: Histograms: run queue latency and disk latency
  - [ ] Lab 18.6: Stack traces
- [ ] **Module 19: Linux in Modern Production Platforms**
  - [ ] Module 19 theory
  - [ ] Lab 19.1: A container is a process
  - [ ] Lab 19.2: The container's cgroup
  - [ ] Lab 19.3: Host versus container metrics
  - [ ] Lab 19.4: CPU (Central Processing Unit: the chip that runs program instructions) throttling
  - [ ] Lab 19.5: Memory limits and container OOM (Out Of Memory: the state when the kernel cannot find free memory) events
  - [ ] Lab 19.6: Where observability platforms get their numbers
- [ ] **Module 20: Capstone Production Investigation**
  - [ ] Module 20 theory
  - [ ] Capstone: Production investigation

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

## Install the tools for Day 5

Day 5 uses the eBPF tools and Docker. The capstone at the end of the day uses tools from all five days, so also run the install commands of Days 1 to 4 if you skipped them.

If you built your VM (Virtual Machine) with the Lab Setup Guide, these tools are already installed. Run the check in Step 2 to confirm, and install only what is missing.

### Step 1: Install the packages

```bash
sudo apt update
sudo apt install -y bpftrace bpftool bpfcc-tools "linux-headers-$(uname -r)"
sudo apt install -y docker.io
sudo apt install -y stress-ng fio curl python3 sysstat

sudo apt update && sudo apt install --only-upgrade -y bpfcc-tools python3-bpfcc libbcc
```

**What this command does:** `sudo apt update` downloads the latest list of packages from the Ubuntu servers. Each `sudo apt install -y` line installs a group of packages. `-y` answers "yes" to the question "Do you want to continue?".

| Package | What it gives you |
|---------|-------------------|
| `bpftrace` | The `bpftrace` tracing language (Module 18). |
| `bpftool` | Lists and inspects loaded BPF (Berkeley Packet Filter) programs and maps (Module 17). |
| `bpfcc-tools` | The BCC (BPF Compiler Collection: a set of ready-made BPF tools) tools, such as `execsnoop-bpfcc`, `biolatency-bpfcc`, `runqlat-bpfcc`, `tcpretrans-bpfcc`. |
| `linux-headers-$(uname -r)` | Kernel header files for your running kernel. Some BCC (BPF Compiler Collection) tools need them. |
| `docker.io` | Docker, to create real containers (Module 19). |
| `stress-ng` | Load generator. |
| `fio` | Disk load. |
| `curl` | HTTP (Hypertext Transfer Protocol: the protocol of web requests) requests (capstone). |
| `python3` | Runs the capstone service. |
| `sysstat` | `pidstat`, `iostat`, `sar`. |

### Step 2: Check that every tool is installed

```bash
for c in bpftrace bpftool execsnoop-bpfcc biolatency-bpfcc runqlat-bpfcc docker lsns stress-ng fio curl python3 pidstat; do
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
bpftrace           OK
bpftool            OK
execsnoop-bpfcc    OK
biolatency-bpfcc   OK
runqlat-bpfcc      OK
...
```

Every line must say `OK`. If a line says `MISSING`, run the `apt install` line from Step 1 that contains that tool's package again, and read the error message.

### Step 3: Let your user run Docker

```bash
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
```

| Part | Meaning |
|------|---------|
| `systemctl enable --now docker` | Start the Docker service now, and after every reboot. |
| `usermod -aG docker $USER` | Add your user (`$USER`) to the `docker` group, so you can run `docker` without `sudo`. |

The group change takes effect after you log out and log in again (in SSH (Secure Shell: an encrypted remote login), type `exit` and connect again). Then check:

```bash
docker run --rm hello-world | head -2
```

**Expected output:**

```text

Hello from Docker!
```

## Module 17: Introduction to eBPF

### Module 17 theory

#### eBPF architecture

- **eBPF** (extended Berkeley Packet Filter, often called BPF) lets you run small programs **inside the Linux kernel**, safely, without changing kernel code and without loading a kernel module.
- The program runs when an event happens, for example a function call, a tracepoint, a network packet or a timer.

How a BPF (Berkeley Packet Filter) program gets into the kernel:

| Step | What happens |
|------|--------------|
| 1. Write | A tool (`bpftrace`, a BCC (BPF Compiler Collection) tool, or a program in C) describes what to do when an event happens. |
| 2. Compile | The program is compiled to **BPF (Berkeley Packet Filter) bytecode**: instructions for a small virtual CPU (Central Processing Unit). |
| 3. Load | The `bpf()` system call sends the bytecode to the kernel. This needs root (or the `CAP_BPF` capability). |
| 4. Verify | The **verifier** checks that the program is safe. If not, the load fails. |
| 5. JIT (Just-In-Time: compiling code to machine code while the program runs) compile | The kernel turns the bytecode into native machine code, so it runs at full speed. |
| 6. Attach | The program is attached to its event (hook). |
| 7. Collect | The program stores results in **maps**, which the user-space tool reads and prints. |

Key parts:

| Part | Meaning |
|------|---------|
| Map | A key and value store shared between the BPF (Berkeley Packet Filter) program and user space: hash tables, arrays, histograms, ring buffers. |
| Helper functions | Fixed kernel functions that a BPF (Berkeley Packet Filter) program may call, for example to read the current time, the PID (Process ID: the number the kernel gives to each process), or a stack trace. |
| BTF (BPF Type Format) | Type information about kernel structures, built into the kernel. It lets one BPF (Berkeley Packet Filter) program work on many kernel versions. |

#### Dynamic tracing

- **Static tracing** uses hooks that developers placed in the code in advance (tracepoints).
- **Dynamic tracing** attaches to almost any function at run time, with no restart and no code change.
- The kernel patches the first instruction of the function to jump to the probe, and removes the patch when the tracing stops.
- This is how you can investigate a production problem on a running system, right when it happens.

#### Probe types

| Probe type | Attaches to | Stable across versions? |
|------------|-------------|-------------------------|
| Tracepoint | A static kernel event, for example `sched:sched_switch`. | Yes. First choice. |
| kprobe / kretprobe | The start / the return of almost any kernel function. | No. Kernel functions change between versions. |
| fentry / fexit | The start / the return of a kernel function, faster than kprobes, using BTF (BPF Type Format). | No. |
| uprobe / uretprobe | The start / the return of a function in a user program or library. | Depends on the program. |
| USDT | Static probes that application developers placed in their code (for example in some databases and runtimes). | Yes, for that application. |
| profile / interval | A timer: run N times per second on each CPU (Central Processing Unit), or once every N seconds. | Yes. |
| Software / hardware events | perf events such as page faults or cache misses. | Yes. |

#### The BPF verifier

- The **verifier** is the kernel component that checks every BPF (Berkeley Packet Filter) program before it can run.
- It simulates every possible path through the program and rejects the program if it:

- could read or write memory that it is not allowed to access,
- could use a pointer without checking it first (for example a map lookup that may return nothing),
- could run forever (all loops must have a known limit),
- is too large or too complex to check (the limit is 1 million checked instructions).

- This is why BPF (Berkeley Packet Filter) is safe to run on production systems: a bad program is rejected at load time, before it can crash the kernel.
- When a load fails, the verifier prints a log that explains which instruction was not safe.

#### Role of eBPF in modern observability

eBPF has become the base of many production tools, because it collects detailed data with low overhead and no application changes:

| Area | Examples |
|------|----------|
| Performance tracing | `bpftrace`, BCC (BPF Compiler Collection) tools (`execsnoop`, `biolatency`, `runqlat`, `tcpretrans`) |
| Continuous profiling | Parca, Pyroscope |
| Networking and network visibility | Cilium (Kubernetes networking), Hubble |
| Security monitoring | Falco, Tetragon |
| System services | systemd uses BPF (Berkeley Packet Filter) for per-service IP (Internet Protocol: the protocol that gives each host a network address) firewall and device access rules. |

- In Lab 17.1 you will see that BPF (Berkeley Packet Filter) programs already run on your VM (Virtual Machine), even before you start any tool.

---

**Tools used in this module**

| Tool                                                                          | What it is                                                        | Use it when                                                                                   |
|-------------------------------------------------------------------------------|-------------------------------------------------------------------|-----------------------------------------------------------------------------------------------|
| `bpftool`                                                                     | Lists and inspects the BPF (Berkeley Packet Filter) programs and maps loaded in the kernel | You want to see what BPF (Berkeley Packet Filter) code runs on a host and which tool loaded it                         |
| BCC (BPF Compiler Collection) tools (`execsnoop-bpfcc`, `biolatency-bpfcc`, `runqlat-bpfcc` and others) | Ready-made BPF (Berkeley Packet Filter) tools. Ubuntu names them with a `-bpfcc` suffix    | You need a tested answer to a common question: new processes, disk latency, run queue latency |
| `bpftrace -l`, `bpftrace -lv`                                                 | Lists probe points, and the arguments each one provides           | You need to know what you can attach to                                                       |
| The BPF (Berkeley Packet Filter) verifier                                                              | The kernel check that every BPF (Berkeley Packet Filter) program is safe before it loads   | A program is rejected and you need to read why                                                |

### Lab 17.1: BPF programs already running in your VM

#### What you will learn

**eBPF** lets small, safe programs run **inside the kernel**, attached to events. Many tools already use it, and so does `systemd` on every Ubuntu machine. In this lab you will list the BPF (Berkeley Packet Filter) programs and maps that are already loaded, with `bpftool`.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| eBPF (BPF) | Extended Berkeley Packet Filter. A kernel feature that runs small verified programs inside the kernel. |
| BPF (Berkeley Packet Filter) program | A small program loaded into the kernel and attached to an event (a tracepoint, a function, a cgroup, a network hook). |
| BPF (Berkeley Packet Filter) map | A key-value store in the kernel. BPF (Berkeley Packet Filter) programs use maps to keep state and to send data to user space. |
| JIT | Just-in-time compiler. It turns a BPF (Berkeley Packet Filter) program into native machine code for the CPU (Central Processing Unit). |

---

#### Step 1: List the loaded BPF programs

```bash
sudo bpftool prog list | head -12
```

**Sample output:**

```text
14: cgroup_device  tag 3a32ccd9e03ea87a  gpl
    loaded_at 2026-12-11T08:41:02+0800  uid 0
    xlated 504B  jited 309B  memlock 4096B
22: cgroup_skb  tag 6deef7357e7b4530  gpl
    loaded_at 2026-12-11T08:41:03+0800  uid 0
    xlated 64B  jited 54B  memlock 4096B
31: lsm  name restrict_filesystems  tag aae89fa01fe7ee91  gpl
    loaded_at 2026-12-11T08:41:01+0800  uid 0
    xlated 560B  jited 305B  memlock 4096B  map_ids 9
    btf_id 52
```

**How to read the output:**

| Field | Meaning |
|-------|---------|
| `14:` | Program ID. |
| `cgroup_device`, `cgroup_skb`, `lsm` | Program type: where it is attached. |
| `name restrict_filesystems` | The program's name, if it has one. |
| `loaded_at`, `uid 0` | When and by which user it was loaded. `uid 0` is root. |
| `xlated 504B` | Size after the verifier and kernel rewrites. |
| `jited 309B` | Size of the native machine code. |
| `memlock 4096B` | Kernel memory charged for it. |
| `map_ids 9` | The maps this program uses. |

---

#### Step 2: List the maps

```bash
sudo bpftool map list | head -6
```

**Sample output:**

```text
9: hash_of_maps  name cgroup_hash  flags 0x0
    key 8B  value 4B  max_entries 2048  memlock 165120B
```

Map 9 is a hash table with 8-byte keys, 4-byte values and at most 2,048 entries.

---

#### Step 3: Count the programs by type

```bash
sudo bpftool prog list | grep -oE '^[0-9]+: [a-z_]+' | awk '{print $2}' | sort | uniq -c
```

| Part | Meaning |
|------|---------|
| `grep -oE '^[0-9]+: [a-z_]+'` | Keep only the ID and the type from each first line. |
| `awk '{print $2}'` | Keep only the type. |
| `sort \| uniq -c` | Count each type. |

**Sample output:**

```text
     11 cgroup_device
      6 cgroup_skb
      1 lsm
```

**How to read the output:** `systemd` already uses eBPF for:

| Type | Purpose |
|------|---------|
| `cgroup_device` | Control device access for each service. |
| `cgroup_skb` | Count and filter network traffic for each service. |
| `lsm` | Restrict which filesystems a service can use. |

---

### Lab 17.2: Watch a tool load its program

#### What you will learn

**BCC (BPF Compiler Collection)** is a collection of ready-made BPF (Berkeley Packet Filter) tools. On Ubuntu their names end with `-bpfcc`. In this lab you will run `execsnoop-bpfcc`, read its output, and see the BPF (Berkeley Packet Filter) programs it loads appear in `bpftool`.

#### Before you begin

- You need **two terminals**.
- Time needed: 10 minutes.

---

#### Step 1: Start execsnoop (Terminal 1)

```bash
sudo execsnoop-bpfcc
```

`execsnoop` prints one line each time any process on the system runs a new program. Leave it running.

Troubleshooting
```
sudo apt install -y libbpf-tools
dkpg -L libbpf-tools | grep execsnoop
sudo execsnoop

sudo cp /usr/sbin/execsnoop-bpfcc /usr/sbin/execsnoop-bpfcc.orgit
sudo sed -i 's/b = BPF(text=bpf_text)/b = BPF(text=bpf_text, cflags=["-fms-extensions", "-Wno-microsoft-anon-tag"])/' /usr/sbin/execsnoop-bpfcc
```

---

#### Step 2: Start some programs and list BPF programs (Terminal 2)

```bash
ls /tmp > /dev/null; date; curl -s -o /dev/null https://ubuntu.com
sudo bpftool prog list | tail -6
```

---

#### Step 3: Read execsnoop (Terminal 1)

**Sample output:**

```text
PCOMM            PID     PPID    RET ARGS
ls               15102   3011      0 /usr/bin/ls --color=auto /tmp
date             15103   3011      0 /usr/bin/date
curl             15104   3011      0 /usr/bin/curl -s -o /dev/null https://ubuntu.com
sudo             15105   3011      0 /usr/bin/sudo bpftool prog list
bpftool          15107   15106     0 /usr/sbin/bpftool prog list
```

| Column | Meaning |
|--------|---------|
| `PCOMM` | Program name. |
| `PID`, `PPID` | Process ID and parent process ID. |
| `RET` | Return value of `execve`. 0 means success. |
| `ARGS` | The full command line. |

---

#### Step 4: Read the new BPF programs (Terminal 2)

**Sample output (extract):**

```text
118: tracepoint  name syscall__execve  tag 9d1a0c3b7e2f4a51  gpl
    loaded_at 2026-12-11T09:02:11+0800  uid 0
    xlated 2984B  jited 1630B  memlock 4096B  map_ids 61,62
119: tracepoint  name do_ret_sys_exec  tag 4f0b6e92a1c3d870  gpl
    loaded_at 2026-12-11T09:02:11+0800  uid 0
    xlated 1360B  jited 788B  memlock 4096B  map_ids 61,62
```

**How to read the output:** `execsnoop` loaded two small programs:

- One on the **entry** of `execve` (`syscall__execve`).
- One on the **return** of `execve` (`do_ret_sys_exec`).

They share two maps (61 and 62). One map keeps the arguments between entry and return. The other is a buffer that sends events to user space.

---

#### Step 5: Stop execsnoop and check again

Press `Ctrl+C` in Terminal 1. Then in Terminal 2:

```bash
sudo bpftool prog list | tail -6
```

Programs 118 and 119 are gone. The kernel removes them when the tool exits.

**Compared with `strace`:** nothing stops the traced processes. Each event costs a few hundred nanoseconds in the kernel.

---

### Lab 17.3: The BPF verifier

#### What you will learn

Before any BPF (Berkeley Packet Filter) program runs, the kernel **verifier** checks it. In this lab you will see the verifier accept a safe program, and reject a program with a loop that never ends.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Verifier | The part of the kernel that checks every BPF (Berkeley Packet Filter) program before it loads. |
| `bpftrace` | A high-level language and tool for writing BPF (Berkeley Packet Filter) programs in one line or a short script. |
| Instruction | One BPF (Berkeley Packet Filter) machine operation. |

---

#### Step 1: Load a safe program and show the verifier statistics

```bash
sudo bpftrace -v -e 'tracepoint:syscalls:sys_enter_openat { @[comm] = count(); } interval:s:2 { exit(); }' 2>&1 | grep '^processed'
```

| Part | Meaning |
|------|---------|
| `-v` | Verbose: show verifier statistics. |
| `-e '...'` | The program. |
| `tracepoint:syscalls:sys_enter_openat { @[comm] = count(); }` | Each time a process opens a file, count it by program name. |
| `interval:s:2 { exit(); }` | After 2 seconds, exit. |

**Sample output:**

```text
processed 31 insns (limit 1000000) max_states_per_insn 0 total_states 2 peak_states 2 mark_read 1
processed 9 insns (limit 1000000) max_states_per_insn 0 total_states 0 peak_states 0 mark_read 0
```

The verifier checked the two programs: 31 and 9 instructions. The limit is 1 million.

---

#### Step 2: Try to load a program that never ends

```bash
sudo bpftrace -v -e 'BEGIN { $i = 0; while ($i >= 0) { @n = $i; $i++; } }' 2>&1 | grep -E 'too large|^processed|^ERROR'
```

The loop `while ($i >= 0)` has no end that the verifier can prove.

| Part | Meaning |
|------|---------|
| `-v` | Verbose: print the verifier log when the kernel refuses the program. |
| `@n = $i;` | Write `$i` to a map on every turn of the loop. Without this line, the loop does nothing that anyone can see. Then the compiler removes the whole loop, the program loads, and `bpftrace` waits for ever. |
| `grep -E 'too large\|^processed\|^ERROR'` | Keep only the verifier result and the error. The full log has thousands of lines. |

**Sample output:**

```text
BPF program is too large. Processed 1000001 insn
processed 1000001 insns (limit 1000000) max_states_per_insn 4 total_states 9742 peak_states 9742 mark_read 0
ERROR: Error: Failed to load program, verification log buffer not big enough, try increasing the BPFTRACE_LOG_SIZE environment variable beyond the current value of 1000000 bytes
```

---

#### Step 3: Understand why

The verifier walks **every possible path** through the program before it can run. It proves that:

- The program **ends**.
- It reads only memory it is allowed to read.
- It checks pointers before it uses them.

The loop in Step 2 has no provable end. The verifier stops after 1 million instructions, and the kernel refuses to load the program. The last `ERROR` line only says that the log is long. The important line is `BPF program is too large`.

**This is why eBPF is safe for production:** a mistake in your script cannot hang or crash the kernel.

---

### Lab 17.4: Probe types

#### What you will learn

A **probe** is the place where a BPF (Berkeley Packet Filter) program attaches. In this lab you will list the probes `bpftrace` can use, read the arguments of one, and learn when to use each type.

#### Before you begin

- The `pricing` program from Day 4 (Lab 14.0) exists in `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/`. Check with `ls -l ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing`. If it does not exist, build it from the source file in the repository:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
gcc -O2 -g -fno-omit-frame-pointer -o pricing scripts/pricing.c
```

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Tracepoint | A fixed event placed in the kernel by kernel developers. Stable across kernel versions. |
| kprobe | A dynamic probe on the entry of almost any kernel function. `kretprobe` is on the return. |
| uprobe | A dynamic probe on a function in a user-space program or library. |
| BTF | BPF (Berkeley Packet Filter) Type Format. Type information about the kernel, used by `fentry` probes and to read arguments. |

---

#### Step 1: List scheduler tracepoints

```bash
sudo bpftrace -l 'tracepoint:sched:*' | head -5
```

`-l` lists probes that match the pattern.

**Sample output:**

```text
tracepoint:sched:sched_kthread_stop
tracepoint:sched:sched_kthread_stop_ret
tracepoint:sched:sched_migrate_task
tracepoint:sched:sched_move_numa
tracepoint:sched:sched_process_exec
```

---

#### Step 2: Count kprobes on VFS functions

```bash
sudo bpftrace -l 'kprobe:vfs_*' | wc -l
```

**Sample output:** `71`. There are 71 kernel functions whose names start with `vfs_`.

---

#### Step 3: List uprobes in the pricing program

```bash
sudo bpftrace -l "uprobe:$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:*" | head
```

**Sample output:**

```text
uprobe:/home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:_start
uprobe:/home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:apply_discount
uprobe:/home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:build_label
uprobe:/home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:find_product
uprobe:/home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:main
```

These are the functions of the Day 4 program. You will attach to them in Lab 18.3.

---

#### Step 4: Show the arguments of a tracepoint

```bash
sudo bpftrace -lv 'tracepoint:block:block_rq_complete'
```

`-lv` lists the probe with its arguments (verbose).

**Sample output:**

```text
tracepoint:block:block_rq_complete
    dev_t dev
    sector_t sector
    unsigned int nr_sector
    int error
    unsigned short ioprio
    char rwbs[10]
    __data_loc char[] cmd
```

In a script you read these as `args.dev`, `args.sector`, and so on.

**bpftrace syntax note:** Ubuntu 26.04 has a recent `bpftrace` that uses `args.field`. Older versions (0.20 and earlier) used `args->field`. If a one-liner fails with a syntax error on `args.`, try `args->`.

---

#### Step 5: Learn when to use each probe type

| Probe type | Where it attaches | Stable across kernel versions? | Example |
|------------|-------------------|--------------------------------|---------|
| `tracepoint` | Fixed points placed by kernel developers | Yes | `tracepoint:block:block_rq_complete` |
| `kprobe` / `kretprobe` | Entry or return of almost any kernel function | No: functions change between kernels | `kprobe:vfs_read` |
| `fentry` / `fexit` | Same as kprobe, faster, uses BTF (BPF Type Format) | No | `fentry:vfs_read` |
| `uprobe` / `uretprobe` | Entry or return of a user-space function | Only as stable as the program | `uprobe:/bin/bash:readline` |
| `usdt` | Fixed markers compiled into applications | Yes, if the application defines them | `usdt:/usr/bin/python3:function__entry` |
| `profile` / `interval` | A timer on every CPU (Central Processing Unit) / on one CPU (Central Processing Unit) | Yes | `profile:hz:99` |
| `software` / `hardware` | perf events | Hardware: not in the VM (Virtual Machine) | `software:page-faults:100` |

**Rule:** use a tracepoint when one exists. Use a kprobe when no tracepoint covers the function you need, and expect to adjust the script after a kernel upgrade.

---

## Module 18: Introduction to bpftrace

### Module 18 theory

#### The bpftrace language

- `bpftrace` is a high-level tracing language for eBPF.
- One line can attach to an event, filter it, and aggregate data.
- Every bpftrace program has the same shape:

```text
probe /filter/ { action }
```

| Part | Meaning | Example |
|------|---------|---------|
| Probe | The event to attach to. | `tracepoint:syscalls:sys_enter_openat` |
| Filter (optional) | A condition. The action runs only if it is true. | `/comm == "nginx"/` |
| Action | What to do: print, count, record a value. | `{ @[comm] = count(); }` |

- Useful built-in variables: `pid`, `tid`, `comm` (process name), `nsecs` (time in nanoseconds), `cpu`, `args` (tracepoint fields), `arg0`, `arg1` (function arguments), `retval` (return value), `kstack`, `ustack`.

- List the probes you can use with `bpftrace -l 'tracepoint:sched:*'`, and see the fields of one tracepoint with `bpftrace -lv tracepoint:sched:sched_switch`.

#### Tracepoints

- `tracepoint:CATEGORY:NAME` attaches to a static kernel event.
- Read its fields with `args.FIELD` (older bpftrace versions use `args->FIELD`).
- Use tracepoints first, because they stay the same across kernel versions.

#### kprobes

- `kprobe:FUNCTION` runs at the start of a kernel function, and `kretprobe:FUNCTION` at its return.
- Use them when no tracepoint exists for what you need.
- Arguments are `arg0`, `arg1`, and so on, and the return value is `retval`.
- Kernel function names can change between kernel versions, and some functions are **inlined** (copied into their callers by the compiler), so they cannot be probed.

#### uprobes

- `uprobe:/path/to/binary:FUNCTION` runs at the start of a function in a user-space program or library, and `uretprobe:` at its return.
- With uprobes you can trace an application function (for example `malloc` in `libc`, or a function in your own program) without changing or restarting the application.
- Each uprobe hit costs a few microseconds, so avoid them on functions that run millions of times per second.

#### Maps

- A variable that starts with `@` is a **map**, stored in the kernel. bpftrace prints all maps when the program ends (Ctrl+C).

| Example | Meaning |
|---------|---------|
| `@starts[tid] = nsecs;` | Save the start time for each thread. |
| `@[comm] = count();` | Count events per process name. |
| `@bytes[comm] = sum(args.ret);` | Add up a value per key. |
| `delete(@starts[tid]);` | Remove an entry when it is no longer needed. |

- Aggregating in the kernel is the main strength of bpftrace: millions of events become one small table, and only the table is copied to user space.

#### Histograms

| Function | Buckets | Use |
|----------|---------|-----|
| `hist(value)` | Powers of 2: 1, 2, 4, 8, 16, ... | Latency, which can range from microseconds to seconds. |
| `lhist(value, min, max, step)` | Linear, equal width. | Values in a known range, for example sizes from 0 to 1000. |

- A histogram shows the full distribution, not only the average.
- Two groups of values (for example fast cache hits and slow disk reads) show up as two separate peaks, which an average would hide.

#### Stack traces

| Function | Returns |
|----------|---------|
| `kstack` or `kstack(N)` | The kernel call stack, N levels deep. |
| `ustack` or `ustack(N)` | The user-space call stack, N levels deep. |

- Used as a map key, for example `@[ustack] = count();`, they count how often each code path was seen.
- With the `profile:hz:99` probe this is a small CPU (Central Processing Unit) profiler.
- With scheduler or block events, it shows which code paths cause waiting.

---

**Tools used in this module**

| Tool                                                          | What it is                                                  | Use it when                                                                          |
|---------------------------------------------------------------|-------------------------------------------------------------|--------------------------------------------------------------------------------------|
| `bpftrace`                                                    | A short language for BPF (Berkeley Packet Filter) programs and one-liners            | You need a custom measurement that no ready-made tool gives                          |
| `tracepoint:` probes                                          | Stable, documented kernel events                            | First choice, because they keep working across kernel upgrades                       |
| `kprobe:`, `kretprobe:`                                       | Entry and return of almost any kernel function              | No tracepoint covers what you need. Function names can change between kernels        |
| `uprobe:`, `uretprobe:`                                       | Entry and return of a function in a user program or library | You want to measure application functions without changing or restarting the program |
| Maps and aggregations (`count()`, `sum()`, `avg()`, `hist()`) | Key/value storage and summaries kept in the kernel          | You want a summary instead of one output line per event                              |
| `ustack`, `kstack`, `profile:`                                | Stack traces, and sampling on a timer                       | You want to know which code path is on CPU (Central Processing Unit), or why a task blocks                     |

### Lab 18.1: Tracepoints

#### What you will learn

You will write `bpftrace` one-liners on stable kernel tracepoints, to see which files are opened and which programs start, live.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| One-liner | A complete `bpftrace` program written on one command line with `-e`. |
| Built-in variable | A value `bpftrace` gives you for every event, for example `comm` (program name) and `pid`. |
| `task_struct` | The kernel's record for one task (process or thread). |

---

#### Step 1: See which files are opened

```bash
sudo bpftrace -e 'tracepoint:syscalls:sys_enter_openat { printf("%-16s %-6d %s\n", comm, pid, str(args.filename)); }'
```

| Part | Meaning |
|------|---------|
| `tracepoint:syscalls:sys_enter_openat` | Fire when any process starts the `openat` system call (open a file). |
| `{ ... }` | The action to run each time. |
| `printf("%-16s %-6d %s\n", ...)` | Print the program name (16 characters wide), the PID (6 wide) and the file name. |
| `comm`, `pid` | Built-in variables: program name and PID (Process ID). |
| `str(args.filename)` | Read the `filename` argument of the tracepoint as a string. |

**Sample output:**

```text
Attaching 1 probe...
systemd-oomd     812    /proc/meminfo
systemd-oomd     812    /sys/fs/cgroup/user.slice/user-1000.slice/memory.pressure
gnome-shell      1855   /proc/self/stat
snapd            1102   /var/lib/snapd/state.json
```

Press `Ctrl+C` to stop.

---

#### Step 2: See new programs and their parent

```bash
sudo bpftrace -e 'tracepoint:sched:sched_process_exec { printf("%s (pid %d) started by %s\n", str(args.filename), pid, curtask->real_parent->comm); }'
```

| Part | Meaning |
|------|---------|
| `tracepoint:sched:sched_process_exec` | Fire when a process runs a new program. |
| `curtask` | The `task_struct` of the current task. |
| `curtask->real_parent->comm` | The name of its parent process. |

In another terminal, run a few commands (`ls`, `date`) and watch them appear. Press `Ctrl+C` to stop.

`bpftrace` can follow `curtask` fields because Ubuntu includes **BTF (BPF Type Format)** type information for the kernel, in `/sys/kernel/btf/vmlinux`.

---

### Lab 18.2: kprobes and kretprobes

#### What you will learn

A **kprobe** fires at the entry of a kernel function. A **kretprobe** fires when the function returns. Together, they let you count calls and measure the **latency of any kernel function**.

#### Before you begin

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `tid` | Thread ID. Built-in variable. |
| `nsecs` | Current time in nanoseconds. Built-in variable. |
| Map | A key-value store in the kernel, written `@name[key]`. |
| Filter | A condition between `/ /` before the action. The action runs only when it is true. |

---

#### Step 1: Count calls to `vfs_read` by process

```bash
sudo bpftrace -e 'kprobe:vfs_read { @reads[comm] = count(); } interval:s:5 { exit(); }'
```

| Part | Meaning |
|------|---------|
| `kprobe:vfs_read` | Fire at the entry of the kernel function `vfs_read`. |
| `@reads[comm] = count()` | Count calls in the map `@reads`, with the program name as key. |
| `interval:s:5 { exit(); }` | Stop after 5 seconds. Maps print automatically at exit. |

**Sample output:**

```text
Attaching 2 probes...

@reads[gsd-housekeepin]: 12
@reads[systemd-oomd]: 40
@reads[gnome-shell]: 412
@reads[sshd-session]: 610
```

---

#### Step 2: Measure `vfs_read` latency as a histogram

```bash
sudo bpftrace -e '
kprobe:vfs_read { @start[tid] = nsecs; }
kretprobe:vfs_read /@start[tid]/ {
  @usecs[comm] = hist((nsecs - @start[tid]) / 1000);
  delete(@start[tid]);
}
interval:s:10 { exit(); }'
```

**What the program does:**

| Line | Meaning |
|------|---------|
| `kprobe:vfs_read { @start[tid] = nsecs; }` | At entry, save the time for this thread. |
| `kretprobe:vfs_read /@start[tid]/` | At return, only if the entry was recorded (the filter skips calls that started before tracing). |
| `hist((nsecs - @start[tid]) / 1000)` | Add the elapsed time in microseconds to a histogram, one histogram for each program. |
| `delete(@start[tid])` | Remove the saved time. |

After 10 seconds you see one histogram for each program. Lab 18.5 explains how to read histograms.

**This entry and return pattern measures the latency of any kernel function.**

---

### Lab 18.3: uprobes on user-space functions

#### What you will learn

A **uprobe** attaches to a function in a user program or library. In this lab you will count and time calls to `find_product` inside the Day 4 program, **without changing the program**.

#### Before you begin

- `pricing`, `pricing-fast` and `logsvc` from Day 4 exist in `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/`. Check with `ls -l ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing-fast ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/logsvc`. If any is missing, build all three from the source files in the repository:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
gcc -O2 -g -fno-omit-frame-pointer -o pricing scripts/pricing.c
gcc -O2 -g -fno-omit-frame-pointer -DFAST -o pricing-fast scripts/pricing.c
gcc -O2 -g -fno-omit-frame-pointer -o logsvc scripts/logsvc.c
```

- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `uprobe` / `uretprobe` | Entry / return of a function in a user-space program. |
| `-c CMD` | `bpftrace` starts the command and traces only it. It exits when the command exits. |
| `arg0` | The first argument of the probed function. |

---

#### Step 1: Time every call to `find_product`

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
sudo bpftrace -e "
uprobe:$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:find_product { @start[tid] = nsecs; }
uretprobe:$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing:find_product /@start[tid]/ {
  @us = hist((nsecs - @start[tid]) / 1000);
  @calls = count();
  delete(@start[tid]);
}" -c ./pricing
```

This is the same entry and return pattern as Lab 18.2, on a user function.

**Sample output:**

```text
Attaching 2 probes...
orders=20000 total=2390145.31 last=product 151339:85.75

@calls: 20000

@us:
[8, 16)              321 |@                                                   |
[16, 32)             692 |@@                                                  |
[32, 64)            1388 |@@@@                                                |
[64, 128)           2611 |@@@@@@@@                                            |
[128, 256)         14988 |@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@|
```

**How to read the output:**

- 20,000 calls, one for each order.
- 75% of the calls took 128 to 256 microseconds.
- 20,000 calls x about 150 us (microseconds) = about 3 seconds. This matches the Day 4 profile.

---

#### Step 2: Compare with the fast version

Run Step 1 again, but change `pricing` to `pricing-fast` in both probe lines and in `-c ./pricing-fast`. The histogram moves to the 0 to 1 microsecond bucket.

---

#### Step 3: Probe a shared library

uprobes work the same way on libraries. Find the C library used by `logsvc`, and see the sizes of memory it asks for:

```bash
LIBC=$(ldd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/logsvc | awk '/libc.so/ {print $3}'); echo $LIBC
sudo systemd-run --unit=logsvc -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/logsvc
sudo bpftrace -e "uprobe:$LIBC:malloc /comm == \"logsvc\"/ { @bytes = hist(arg0); } interval:s:3 { exit(); }"
sudo systemctl stop logsvc
```

| Part | Meaning |
|------|---------|
| `ldd` | List the libraries a program uses. The third field is the path. |
| `uprobe:$LIBC:malloc` | Attach to `malloc` in the C library. |
| `/comm == "logsvc"/` | Only calls from `logsvc`. |
| `hist(arg0)` | Histogram of the first argument: the requested size in bytes. |

The command uses double quotes, so the shell replaces `$LIBC`. The inner quotes are written as `\"`.

**Cost:** a uprobe costs more than a kprobe, about 1 to 2 microseconds for each call. Avoid uprobes on functions that are called millions of times per second in production.

---

### Lab 18.4: Maps and aggregations

#### What you will learn

`bpftrace` **maps** live in the kernel. **Aggregation functions** summarise events there, so only the summary goes to user space. This keeps the overhead low even for very frequent events.

#### Before you begin

- Time needed: 10 minutes.

---

#### Step 1: Create some read activity (second terminal)

```bash
for i in $(seq 20); do dd if=/dev/zero of=/dev/null bs=1M count=1000 status=none; sleep 1; done
```

One `dd` reads 1 GB in less than a second. The loop runs it 20 times, once a second, so it keeps reading for about 20 seconds. Start Step 2 while the loop runs.

---

#### Step 2: Summarise bytes read by each program

```bash
sudo bpftrace -e '
tracepoint:syscalls:sys_exit_read /args.ret > 0/ {
  @bytes[comm] = sum(args.ret);
  @avg[comm]   = avg(args.ret);
  @max[comm]   = max(args.ret);
}
interval:s:5 {
  print(@bytes, 3); clear(@bytes);
  exit();
}'
```

| Part | Meaning |
|------|---------|
| `tracepoint:syscalls:sys_exit_read` | Fire when a `read` system call returns. |
| `/args.ret > 0/` | Only reads that returned data. `args.ret` is the number of bytes read. |
| `sum()`, `avg()`, `max()` | Total, average and maximum, for each program. |
| `print(@bytes, 3)` | Print the top 3 entries of `@bytes`. |
| `clear(@bytes)` | Empty the map, so it is not printed again at exit. |

**Sample output:**

```text
Attaching 2 probes...
@bytes[gnome-shell]: 61440
@bytes[sshd-session]: 182212
@bytes[dd]: 5242880000

@avg[dd]: 1048576
@avg[sshd-session]: 412
...
```

**How to read the output:** `dd` read about 5 GB in the 5 seconds (about one run of 1 GB each second), 1 MB (1,048,576 bytes) on average per read. `sshd-session` reads small pieces of 412 bytes on average.

---

#### Aggregation functions

| Function | Result |
|----------|--------|
| `count()` | Number of events. |
| `sum(x)` | Total of x. |
| `avg(x)` | Average of x. |
| `min(x)`, `max(x)` | Smallest and largest x. |
| `hist(x)` | Histogram of x in power-of-2 buckets. |

Maps print automatically when `bpftrace` exits.

---

### Lab 18.5: Histograms: run queue latency and disk latency

#### What you will learn

An average does not show the **shape** of a distribution. A histogram shows it: how many events were fast, and how long the slow **tail** is. In this lab you will build two common histograms: run queue latency and disk I/O (Input/Output: reading data from, or writing data to, a disk or the network) latency.

#### Before you begin

- You need **two terminals**.
- The 2 GB test file `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat` from Lab 7.2 exists. The Day 2 Cleanup deletes this file. Check with `ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat`. If the file does not exist, create it now, **before** you start the histogram. If `fio` has to create the file during the test, the histogram shows the writes that create the file, not the reads:

```bash
mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2
dd if=/dev/urandom of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat bs=1M count=2048 conv=fsync status=progress
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat
```

  `ls` must show `2.0G`. The `dd` options are explained in Lab 7.2, Step 0.

- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Bucket | One row of the histogram. `[8, 16)` means from 8 up to (not including) 16. |
| Tail | The small number of events that are much slower than most. |

---

#### Step 1: Run queue latency (Terminal 1)

```bash
sudo bpftrace -e '
tracepoint:sched:sched_wakeup, tracepoint:sched:sched_wakeup_new { @qtime[args.pid] = nsecs; }
tracepoint:sched:sched_switch /@qtime[args.next_pid]/ {
  @runq_us = hist((nsecs - @qtime[args.next_pid]) / 1000);
  delete(@qtime[args.next_pid]);
}
interval:s:10 { exit(); }
END { clear(@qtime); }'
```

| Line | Meaning |
|------|---------|
| `sched_wakeup, sched_wakeup_new` | A task is woken up, or a new task is ready: save the time. |
| `sched_switch /@qtime[args.next_pid]/` | The woken task gets a CPU (Central Processing Unit). |
| `hist((nsecs - ...) / 1000)` | Add the waiting time in microseconds to the histogram. |
| `END { clear(@qtime); }` | At the end, empty the helper map `@qtime`. Without this, `bpftrace` also prints every task that was still waiting, after the histogram. |

**At the same time, in Terminal 2:**

```bash
stress-ng --cpu $(( $(nproc) * 2 )) --timeout 20s
```

**Sample output (under load):**

```text
@runq_us:
[0]                  410 |@@@                                                 |
[1]                  982 |@@@@@@@                                             |
[2, 4)              2210 |@@@@@@@@@@@@@@@@                                    |
[4, 8)              3104 |@@@@@@@@@@@@@@@@@@@@@@                              |
[8, 16)             7120 |@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@|
[16, 32)            3011 |@@@@@@@@@@@@@@@@@@@@@@                              |
[32, 64)             860 |@@@@@@                                              |
...
[2K, 4K)             331 |@@                                                  |
[4K, 8K)             298 |@@                                                  |
```

**How to read the output:**

- Most wake-ups got a CPU (Central Processing Unit) within 32 microseconds.
- But a **tail** of a few hundred waited 2 to 8 ms (`[2K, 4K)` and `[4K, 8K)` microseconds).
- An average would hide this tail. The tail shows the latency of the slow requests.

---

#### Step 2: Disk I/O latency (Terminal 1)

```bash
sudo bpftrace -e '
tracepoint:block:block_rq_issue { @start[args.dev, args.sector] = nsecs; }
tracepoint:block:block_rq_complete /@start[args.dev, args.sector]/ {
  @disk_us = hist((nsecs - @start[args.dev, args.sector]) / 1000);
  delete(@start[args.dev, args.sector]);
}
interval:s:10 { exit(); }
END { clear(@start); }'
```

The key is the device **and** the sector, so each request is matched with its own completion.

**At the same time, in Terminal 2**, run the queue depth 1 test from Lab 7.2:

```bash
fio --name=qd1 --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/fio.dat --size=2G --rw=randread --bs=4k \
    --direct=1 --ioengine=libaio --iodepth=1 --runtime=15 --time_based
```

Read the histogram the same way: where is most of the distribution, and how long is the tail?

---

#### Ready-made tools

The same measurements exist as installed tools:

| Tool | Measures |
|------|----------|
| `sudo runqlat-bpfcc` | Run queue latency |
| `sudo biolatency-bpfcc` | Disk I/O (Input/Output) latency |

More `bpftrace` scripts come with the package. List them with:

```bash
dpkg -L bpftrace | grep '\.bt$'
```

---

### Lab 18.6: Stack traces

#### What you will learn

You will collect stack traces with `bpftrace`:

- **On-CPU stacks** (`ustack`): where a program spends CPU (Central Processing Unit) time. This is a small profiler.
- **Off-CPU kernel stacks** (`kstack`): why a program blocks.

#### Before you begin

- `pricing` (Day 4) and `latsvc` (Day 3) exist. Check with `ls -l ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/pricing ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3/latsvc`. If either is missing, build it from the source files in the repository:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4 && gcc -O2 -g -fno-omit-frame-pointer -o pricing scripts/pricing.c
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3 && gcc -O1 -g -o latsvc scripts/latsvc.c
```

- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `profile:hz:99` | A probe that fires 99 times per second on every CPU (Central Processing Unit). |
| `ustack(N)` | The user-space call stack, N levels deep. |
| `kstack(N)` | The kernel call stack, N levels deep. |

---

#### Step 1: On-CPU stacks of the pricing program

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4
sudo -v
./pricing > /dev/null &
sudo bpftrace -e 'profile:hz:99 /comm == "pricing"/ { @[ustack(5)] = count(); } interval:s:2 { exit(); }' | tail -14
```

| Part | Meaning |
|------|---------|
| `profile:hz:99` | Take a sample 99 times per second on each CPU (Central Processing Unit). |
| `/comm == "pricing"/` | Only when `pricing` is on the CPU (Central Processing Unit). |
| `sudo -v` | Ask for your password now, so `bpftrace` starts at once. |
| `./pricing > /dev/null &` | Start `pricing` in the background. It runs for about 3 seconds. |
| `@[ustack(5)] = count()` | Count samples for each unique 5-level user stack. |
| `interval:s:2 { exit(); }` | Stop after 2 seconds, while `pricing` still runs. `bpftrace` turns the addresses into function names when it prints the result, and it can do that only while the process exists. With `-c ./pricing`, the process has ended, and you see only addresses such as `0x55d4858a43e8`. |

**Sample output:**

```text
@[
    __strlen_avx2+38
    main+299
    __libc_start_call_main+122
    __libc_start_main_impl+139
    _start+37
]: 12
@[
    find_product+33
    __libc_start_call_main+122
    __libc_start_main_impl+139
    _start+37
]: 11
@[
    find_product+24
    __libc_start_call_main+122
    __libc_start_main_impl+139
    _start+37
]: 168
```

**How to read the output:**

- Each block is one stack, from the running function (top) to `_start` (bottom), with the number of samples.
- `find_product` has the most samples. It appears in several blocks, one for each instruction (`+24`, `+33`). Add them up: 168 + 11 = 179. This matches the Day 4 profile.
- `main` is missing under `find_product`, and `build_label` is missing under `strlen`. `bpftrace` walks the stack with frame pointers. `find_product` and `strlen` call no other function, so they have no frame pointer, and their direct caller is lost. In Day 4 you solved this with `perf record --call-graph dwarf`. `bpftrace` can only use frame pointers.

---

#### Step 2: Off-CPU kernel stacks: why does latsvc block?

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3
sudo bpftrace -e 'tracepoint:sched:sched_switch /args.prev_comm == "latsvc" && args.prev_state == 2/ { @[kstack(10)] = count(); }' -c './latsvc 200' | tail -14
```

| Part | Meaning |
|------|---------|
| `args.prev_comm == "latsvc"` | `latsvc` leaves the CPU (Central Processing Unit). |
| `args.prev_state == 2` | It goes into state `D` (uninterruptible sleep). |
| `@[kstack(10)] = count()` | Count each unique kernel stack at that moment. |

**Sample output:**

```text
@[
    __schedule+1063
    schedule+39
    io_schedule+70
    folio_wait_bit_common+318
    __filemap_fdatawait_range+137
    file_write_and_wait_range+144
    ext4_sync_file+236
    vfs_fsync_range+78
    __x64_sys_fsync+60
    do_syscall_64+130
]: 4
```

**How to read the output:** read from the bottom up.

1. `__x64_sys_fsync`: the `fsync` system call.
2. `ext4_sync_file`: ext4 handles it.
3. `file_write_and_wait_range`, `folio_wait_bit_common`: the kernel waits for page writeback to the disk.
4. `io_schedule`, `schedule`: the task leaves the CPU (Central Processing Unit) to wait for I/O (Input/Output).

With a `ustack` in the same map key, you can link this kernel wait to the **line of application code** that caused it. The Day 3 trace could not do this.

---

## Module 19: Linux in Modern Production Platforms

### Module 19 theory

#### Linux underneath containers

- A **container** is a normal Linux process (or group of processes) that the kernel isolates with two features: **namespaces** and **cgroups**.
- There is no separate kernel inside a container.
- Docker, containerd, Podman and Kubernetes are tools that create these namespaces and cgroups for you.
- Because of this, every Linux tool from this course works on containers from the host.

#### Basic namespaces and cgroups

**Namespaces** control what a process can **see**:

| Namespace | Isolates |
|-----------|----------|
| `pid` | Process IDs. The first process in the container is PID 1 and cannot see host processes. |
| `net` | Network interfaces, IP (Internet Protocol) addresses, routes, ports. |
| `mnt` | Mounted file systems. The container sees its own root file system. |
| `uts` | Hostname. |
| `ipc` | Shared memory and message queues. |
| `user` | User and group IDs. Root in the container can be a normal user on the host. |
| `cgroup` | The view of the cgroup tree. |

- **cgroups** control what a process can **use**: CPU (`cpu.max`), memory (`memory.max`), I/O (`io.max`) and number of processes (`pids.max`).
- Docker puts each container in `/sys/fs/cgroup/system.slice/docker-<ID>.scope`.
- Kubernetes puts pods under `kubepods.slice`.

#### Host versus container metrics

| Question | Host view | Container view |
|----------|-----------|----------------|
| How busy is the CPU (Central Processing Unit)? | Percentage of all host CPUs (Central Processing Units). | Percentage of the container's CPU (Central Processing Unit) limit. |
| How much memory? | Host RAM (Random Access Memory: the main memory of the computer). | The container's memory limit. |
| What do `nproc`, `top` and `/proc/meminfo` show inside the container? | | Mostly **host** values, not the limits. |

- So a container can be at 100% of its CPU (Central Processing Unit) limit while the host is 80% idle.
- And an application that sizes its thread pool or memory heap from `/proc/meminfo` or the CPU (Central Processing Unit) count can use far more than its limit allows.
- Modern runtimes such as Java 10 and newer read the cgroup limits, but many programs do not.

#### CPU throttling

- A CPU (Central Processing Unit) limit is set as a **quota per period**: `cpu.max` of `50000 100000` means 50 ms (milliseconds) of CPU (Central Processing Unit) time in every 100 ms (milliseconds) period (half a CPU (Central Processing Unit)).
- When the container uses its quota before the period ends, the kernel stops its tasks until the next period starts. This is **throttling**.

- Throttling adds waiting time to requests even when the host has free CPUs (Central Processing Units).
- A request that needs 30 ms (milliseconds) of CPU (Central Processing Unit) can take more than 100 ms (milliseconds).
- Check `nr_throttled` and `throttled_usec` in `cpu.stat`.
- In Kubernetes, the CPU (Central Processing Unit) `limit` of a pod sets this quota.
- The CPU (Central Processing Unit) `request` sets `cpu.weight`, a relative share that does not throttle.

#### Memory limits

| File | Meaning |
|------|---------|
| `memory.max` | Hard limit. If the cgroup cannot reclaim memory below it, the OOM (Out Of Memory) killer runs inside the cgroup. |
| `memory.high` | Soft limit. Above it, the kernel reclaims memory from the cgroup harder, which slows it down, but does not kill. |
| `memory.current` | Memory in use now, including page cache charged to the cgroup. |
| `memory.stat` | Details: anonymous memory, file cache, active and inactive pages. |

- Page cache counts towards the limit, but the kernel can reclaim it.
- So `memory.current` close to `memory.max` is not always a problem.
- Look at `memory.events` and memory pressure.

#### Container OOM events

- When a container reaches `memory.max`, the kernel kills a process **inside that cgroup** and logs `Memory cgroup out of memory`.
- The host can have plenty of free memory at the same time.

| Where | What you see |
|-------|--------------|
| `docker inspect` | `OOMKilled=true`, exit code 137 (128 + signal 9), only if the main process was killed. |
| Kubernetes | Pod status `OOMKilled` and a restart, only if the main process was killed. |
| `memory.events` | `oom_kill` counts **every** killed process, including worker processes. |
| Kernel log | `Memory cgroup out of memory: Killed process ...` |

- If a worker process inside the container is killed and the main process survives, the platform may show nothing.
- Always check `memory.events` and the kernel log.

#### Relationship between Linux, containers and observability platforms

```text
Linux kernel (cgroup files, /proc)  ->  agent (cAdvisor, node_exporter)  ->  Prometheus (stores metrics)  ->  Grafana (dashboards, alerts)
```

| Layer | Example |
|-------|---------|
| Kernel | `cpu.stat`, `memory.events`, `/proc/stat` |
| Agent | cAdvisor (part of the Kubernetes kubelet) reads cgroup files. node_exporter reads `/proc` and `/sys` for the node. |
| Storage | Prometheus collects the numbers every 15 to 60 seconds. |
| Display | Grafana dashboards and alerts. |

- Every dashboard number starts in a kernel file.
- When a dashboard looks wrong, or its 60-second average does not show a short problem, read the kernel file directly on the host.

---

Context only: this module does not teach Kubernetes or Docker administration. Docker is used because it is the quickest way to create real containers on the course VM (Virtual Machine). Everything shown is plain Linux: namespaces, cgroup v2 and the same files you used on Days 1 to 3.

**Tools used in this module**

| Tool                                                                                                           | What it is                                                      | Use it when                                        |
|----------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------|----------------------------------------------------|
| `docker run`, `docker exec`                                                                                    | Create a container, and run a command inside it                 | You need real containers to examine                |
| `docker inspect`, `docker stats`                                                                               | Container details (host PID (Process ID), ID, OOMKilled flag) and live usage | You map a container to its host process and cgroup |
| `lsns`                                                                                                         | Lists the namespaces a process belongs to                       | You confirm what a container isolates              |
| `/proc/PID/cgroup` and `/sys/fs/cgroup/.../cpu.max`, `cpu.stat`, `memory.max`, `memory.events`, `cpu.pressure` | The container's cgroup: its limits and counters                 | You prove CPU (Central Processing Unit) throttling or a memory limit hit     |
| `top`, `nproc`, `/proc/meminfo` inside a container                                                             | Views that show the whole host, not the container's limits      | You learn why in-container numbers mislead         |
| `journalctl -k`                                                                                                | Kernel log                                                      | You look for memory cgroup OOM (Out Of Memory) kill messages       |

### Lab 19.1: A container is a process

#### What you will learn

You will start a container and look at it from the host. You will see that a container is an ordinary Linux process. The difference is that it has its own **namespaces**, so it sees a smaller view of the system.

#### Before you begin

- Docker is installed in the lab VM (Virtual Machine) and the `jegan` user can run `docker` commands.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Container | A process (or group of processes) that runs with its own namespaces and cgroup limits. |
| Image | A packaged file system that a container starts from. In this course I use `alpine:3.22`, a very small Linux image. |
| Namespace | A kernel feature that limits what a process can **see**: for example, which processes, which network interfaces, which hostname. |
| PID | Process ID. A number the kernel gives to each process. |
| `lsns` | A tool that lists the namespaces of a process. |

---

#### Step 1: Download the image and start a container

```bash
docker pull alpine:3.22
docker run -d --name c1 alpine:3.22 sleep 3600
```

**What this command does:** downloads the Alpine image, then starts a container named `c1`. The container runs one command: `sleep 3600` (wait for one hour).

| Part | Meaning |
|------|---------|
| `docker pull alpine:3.22` | Download the image named `alpine`, version `3.22`. |
| `-d` | Detached. Run the container in the background and give the terminal back to you. |
| `--name c1` | Give the container the name `c1`, so you can refer to it later. |
| `sleep 3600` | The command that runs inside the container. |

**Sample output:**

```text
3.22: Pulling from library/alpine
Digest: sha256:...
Status: Downloaded newer image for alpine:3.22
5c1e9a0b3f7d2e8c4a6b1d9f0e3c7a2b5d8e1f4a7c0b3d6e9f2a5c8b1d4e7f0a3
```

The long number at the end is the container ID.

---

#### Step 2: Find the container's process on the host

```bash
PID=$(docker inspect -f '{{.State.Pid}}' c1); echo $PID
ps -o pid,ppid,user,comm -p $PID
```

**What this command does:** asks Docker for the host PID (Process ID) of the container's main process, saves it in the variable `PID`, then shows that process with `ps`.

| Part | Meaning |
|------|---------|
| `docker inspect -f '{{.State.Pid}}' c1` | Print one field (`State.Pid`) from the container's details. |
| `PID=$(...)` | Save the output in a shell variable named `PID`. |
| `ps -o pid,ppid,user,comm -p $PID` | Show the PID (Process ID), parent PID (Process ID), user and command name of that one process. |

**Sample output:**

```text
16021
    PID    PPID USER     COMMAND
  16021   15998 root     sleep
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `PPID` | Parent process ID: the process that started it. |
| `USER` | User that owns the process. |
| `COMMAND` | Program name. |

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `PID` 16021 | On the host, the container is process 16021. |
| `PPID` 15998 | Its parent is `containerd-shim`, the small Docker helper process that starts and watches the container. |
| `COMMAND` sleep | It is the same `sleep` program you would run in a normal terminal. |

There is no special "container" object in the kernel. It is a normal process.

---

#### Step 3: List the namespaces of the container process

```bash
sudo lsns -p $PID
```

**What this command does:** lists every namespace that process 16021 belongs to.

**Sample output:**

```text
        NS TYPE   NPROCS   PID USER COMMAND
4026531834 time      301     1 root /sbin/init splash
4026531837 user      301     1 root /sbin/init splash
4026532771 mnt         1 16021 root sleep 3600
4026532772 uts         1 16021 root sleep 3600
4026532773 ipc         1 16021 root sleep 3600
4026532774 pid         1 16021 root sleep 3600
4026532776 net         1 16021 root sleep 3600
4026532843 cgroup      1 16021 root sleep 3600
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `NS` | Namespace ID. |
| `TYPE` | Namespace type (mnt, uts, ipc, pid, net, cgroup, time, user). |
| `NPROCS` | Number of processes in the namespace. |
| `PID` | Process ID of the process. |
| `USER` | User that owns the process. |
| `COMMAND` | Program name. |

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `TYPE` | The kind of namespace. |
| `NPROCS` | How many processes are in this namespace. |
| `PID`, `COMMAND` | The first process in that namespace. |

| Namespace | What it controls |
|-----------|------------------|
| `mnt` | Which file systems the process sees. |
| `uts` | The hostname. |
| `ipc` | Shared memory and message queues. |
| `pid` | Which processes the process sees, and its own PID (Process ID) numbers. |
| `net` | Network interfaces, IP (Internet Protocol) addresses and ports. |
| `cgroup` | Which part of the cgroup tree the process sees. |
| `time`, `user` | Here these are shared with the host (the owner is PID (Process ID) 1, `/sbin/init`). |

The container has its own `mnt`, `uts`, `ipc`, `pid`, `net` and `cgroup` namespaces, each with only 1 process in it.

---

#### Step 4: Look at the processes from inside the container

```bash
docker exec c1 ps
```

**What this command does:** runs `ps` inside the container `c1`.

**Sample output:**

```text
PID   USER     TIME  COMMAND
    1 root      0:00 sleep 3600
    7 root      0:00 ps
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `USER` | User that owns the process. |
| `TIME` | Total CPU (Central Processing Unit) time used since the process started. |
| `COMMAND` | Program name. |

**How to read the output:** inside the container, `sleep` is PID (Process ID) 1. On the host, the same process is PID (Process ID) 16021. The container cannot see any host process. This is the `pid` namespace at work.

---

#### Summary

- A container is a normal Linux process. On the host it has a normal PID (Process ID) and a normal parent.
- **Namespaces** control what a process can **see**. **cgroups** (next lab) control what it can **use**.
- Every host tool from this week works on a container process from the host: `ps`, `pidstat -p`, `perf -p`, and `bpftrace` with `/pid == .../`.

Keep the container `c1` running. You use it in the next lab.

---

### Lab 19.2: The container's cgroup

#### What you will learn

You will find the cgroup of the container `c1` and read its CPU (Central Processing Unit), memory and process limits. These are the same cgroup files you used with `systemd-run` on Days 1 and 2.

#### Before you begin

- Container `c1` from Lab 19.1 is running.
- Time needed: 10 minutes.

If you opened a new terminal, set the `PID` variable again:

```bash
PID=$(docker inspect -f '{{.State.Pid}}' c1); echo $PID
```

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| cgroup | Control group. A kernel feature that limits and counts what a group of processes can **use**: CPU (Central Processing Unit), memory, disk I/O (Input/Output), number of processes. |
| cgroup v2 | The current version of cgroups. All cgroups are in one tree under `/sys/fs/cgroup`. |
| systemd scope | A systemd unit that holds processes started by another program. Docker puts each container in its own scope. |
| `cpu.max` | The CPU (Central Processing Unit) limit of the cgroup. |
| `memory.max` | The memory limit of the cgroup. |
| `pids.max` | The maximum number of processes in the cgroup. |

---

#### Step 1: Find the cgroup path of the container

```bash
cat /proc/$PID/cgroup
CG=/sys/fs/cgroup$(cut -d: -f3 /proc/$PID/cgroup); echo $CG
```

**What this command does:** reads which cgroup the process belongs to, then builds the full directory path of that cgroup and saves it in the variable `CG`.

| Part | Meaning |
|------|---------|
| `/proc/$PID/cgroup` | A file that shows the cgroup of a process. |
| `cut -d: -f3` | Split the line at each `:` and keep the third field (the path). |
| `/sys/fs/cgroup` | The place where the cgroup v2 tree starts. |

**Sample output:**

```text
0::/system.slice/docker-5c1e9a0b3f7d2e8c4a6b1d9f0e3c7a2b5d8e1f4a7c0b3d6e9f2a5c8b1d4e7f0a3.scope
/sys/fs/cgroup/system.slice/docker-5c1e9a0b3f7d2e8c4a6b1d9f0e3c7a2b5d8e1f4a7c0b3d6e9f2a5c8b1d4e7f0a3.scope
```

**How to read the output:** `0::` means cgroup v2. Docker placed the container in a systemd scope named `docker-<container ID>.scope`, under `system.slice`.

---

#### Step 2: List the files in the container's cgroup

```bash
ls $CG | head -20
```

**What this command does:** shows the first 20 files in the cgroup directory.

**Sample output:**

```text
cgroup.controllers
cgroup.events
cgroup.procs
cpu.max
cpu.pressure
cpu.stat
cpu.weight
io.max
io.pressure
io.stat
memory.current
memory.events
memory.high
memory.max
memory.pressure
memory.stat
memory.swap.current
pids.current
pids.max
```

**How to read the output:**

| File | Meaning |
|------|---------|
| `cgroup.procs` | The PIDs (Process IDs) of the processes in this cgroup. |
| `cpu.max`, `cpu.stat`, `cpu.pressure` | CPU (Central Processing Unit) limit, CPU (Central Processing Unit) usage counters and CPU (Central Processing Unit) pressure (PSI). |
| `memory.max`, `memory.current`, `memory.events` | Memory limit, current memory use and memory events such as OOM (Out Of Memory) kills. |
| `io.max`, `io.stat`, `io.pressure` | Disk I/O (Input/Output) limit, I/O (Input/Output) counters and I/O (Input/Output) pressure. |
| `pids.max`, `pids.current` | Process limit and current number of processes. |

---

#### Step 3: Read the limits

```bash
cat $CG/cpu.max $CG/memory.max $CG/pids.max
```

**What this command does:** prints the CPU (Central Processing Unit), memory and process limits of the container.

**Sample output:**

```text
max 100000
max
max
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `max 100000` | CPU (Central Processing Unit): no quota (`max`) in each period of 100000 microseconds (100 ms (milliseconds)). The container can use all CPUs (Central Processing Units). |
| `max` | Memory: no limit. |
| `max` | Processes: no limit. |

You started `c1` without limits, so every value is `max`. In the next labs you start containers with limits and see these values change.

---

#### Summary

- Docker puts each container in a cgroup: `/sys/fs/cgroup/system.slice/docker-<ID>.scope`.
- The limits are plain files: `cpu.max`, `memory.max`, `pids.max`.
- Kubernetes uses the same files. Its pods are under `kubepods.slice` instead of `system.slice`.

---

### Lab 19.3: Host versus container metrics

#### What you will learn

You will run a container with a CPU (Central Processing Unit) limit and compare three views of it: `docker stats`, the host `top`, and tools inside the container. You will see why the numbers differ, and why some numbers inside a container are wrong for the container.

#### Before you begin

- Docker works (Lab 19.1).
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `--cpus 0.5` | A Docker option that limits the container to half of one CPU (Central Processing Unit). |
| `yes` | A program that prints `y` without stopping. You use it to keep a CPU (Central Processing Unit) busy. |
| `docker stats` | Shows CPU (Central Processing Unit) and memory use of containers, measured against their limits. |
| `nproc` | Prints the number of CPUs (Central Processing Units) the program thinks it can use. |
| `/proc/meminfo` | A kernel file with memory information of the whole machine. |

---

#### Step 1: Start a busy container with a CPU limit

```bash
docker run -d --name busy --cpus 0.5 alpine:3.22 sh -c 'yes > /dev/null & yes > /dev/null & wait'
sleep 5
```

**What this command does:** starts a container named `busy` that runs two `yes` processes. Each `yes` wants a full CPU (Central Processing Unit). The container is allowed only half of one CPU (Central Processing Unit).

| Part | Meaning |
|------|---------|
| `--cpus 0.5` | CPU (Central Processing Unit) limit: 0.5 CPU (Central Processing Unit). |
| `yes > /dev/null &` | Run `yes` in the background and throw its output away. |
| `wait` | Keep the shell running until the background processes end. |
| `sleep 5` | Wait 5 seconds so the counters have data. |

---

#### Step 2: Look at the container from Docker and from the host

```bash
docker stats --no-stream busy
top -b -n 1 | grep -w yes
```

**What this command does:** shows the container's CPU (Central Processing Unit) use as Docker reports it, then shows the two `yes` processes as the host `top` sees them.

| Part | Meaning |
|------|---------|
| `--no-stream` | Print one result and exit (do not keep updating). |
| `top -b -n 1` | Run `top` once in batch mode (plain text output). |
| `grep -w yes` | Keep only the lines for the `yes` processes. |

**Sample output:**

```text
CONTAINER ID   NAME   CPU %     MEM USAGE / LIMIT    MEM %   NET I/O       BLOCK I/O   PIDS
8e21f0c4a9b3   busy   50.12%    1.02MiB / 7.75GiB    0.01%   1.1kB / 0B    0B / 0B     3
  16210 root      20   0    1612    512    448 R  25.0   0.0   0:02.61 yes
  16211 root      20   0    1612    512    448 R  25.0   0.0   0:02.60 yes
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `CONTAINER ID` | Short container ID. |
| `NAME` | Container name. |
| `CPU %` | CPU (Central Processing Unit) use, against the container limit. |
| `MEM USAGE / LIMIT` | Memory used and the memory limit. |
| `MEM %` | Memory used as a percent of the limit. |
| `NET I/O` | Network bytes received and sent. |
| `BLOCK I/O` | Disk bytes read and written. |
| `PIDS` | Number of processes in the container. |

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `CPU %` 50.12% | Docker shows 50 percent of one CPU (Central Processing Unit). The container uses its full quota. |
| `MEM USAGE / LIMIT` 1.02 MiB (mebibytes, 1,048,576 bytes) / 7.75 GiB (gibibytes) | No memory limit was set, so the limit shown is the host memory. |
| `top`: 25.0 and 25.0 | On the host, each `yes` uses 25 percent of one CPU (Central Processing Unit). Together they share the 50 percent quota. |

On a 4-CPU VM (Virtual Machine), the whole machine is still about 87 percent idle. The host CPU (Central Processing Unit) graph looks healthy, but this container is at its limit.

---

#### Step 3: Ask the container how many CPUs and how much memory it has

```bash
docker exec busy nproc
docker exec busy grep MemTotal /proc/meminfo
```

**What this command does:** runs `nproc` and reads `MemTotal` inside the container.

**Sample output:**

```text
4
MemTotal:        8130412 kB
```

**How to read the output:** the container reports 4 CPUs (Central Processing Units) and about 7.7 GB of memory. These are the host values. The real limit is 0.5 CPU (Central Processing Unit).

Most tools inside a container read host-wide files such as `/proc/meminfo` and `/proc/cpuinfo`. They do not read the cgroup limits. An application that sizes its thread pool or its memory heap from these numbers will make it too large for its container. Examples: a Java program that sets its heap from total memory, or a web server that starts one worker per CPU (Central Processing Unit).

---

#### Summary

- `docker stats` measures against the container's limit. Host `top` measures against the whole machine.
- A container can be at 100 percent of its quota while the host is mostly idle.
- Inside a container, `nproc` and `/proc/meminfo` show host values. Read the cgroup files for the real limits.

Keep the container `busy` running. You use it in the next lab.

---

### Lab 19.4: CPU throttling

#### What you will learn

You will read `cpu.stat` and `cpu.pressure` of the `busy` container and prove that its CPU (Central Processing Unit) limit slows it down. Then you will measure how a CPU (Central Processing Unit) limit makes a short task take longer.

#### Before you begin

- The `busy` container from Lab 19.3 is running.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| CPU (Central Processing Unit) quota | The amount of CPU (Central Processing Unit) time a cgroup may use in each period. |
| Period | A fixed time window, 100 ms (milliseconds) by default. The quota is reset at the start of each period. |
| Throttling | When a cgroup has used all of its quota, the kernel stops its tasks until the next period starts. |
| `cpu.stat` | A cgroup file with CPU (Central Processing Unit) usage and throttling counters. |
| `cpu.pressure` | The PSI (Pressure Stall Information) file for CPU (Central Processing Unit): how much of the time tasks were ready to run but waited. |
| Wall time | Real elapsed time, as a clock on the wall would measure it. |

---

#### Step 1: Find the cgroup of the busy container and read its limit

```bash
CG=/sys/fs/cgroup/system.slice/docker-$(docker inspect -f '{{.Id}}' busy).scope
cat $CG/cpu.max
```

**What this command does:** builds the cgroup path from the full container ID, then reads the CPU (Central Processing Unit) limit.

| Part | Meaning |
|------|---------|
| `docker inspect -f '{{.Id}}' busy` | Print the full container ID. |
| `CG=...` | Save the cgroup directory path in the variable `CG`. |

**Sample output:**

```text
50000 100000
```

**How to read the output:** 50000 microseconds (50 ms (milliseconds)) of CPU (Central Processing Unit) time in each period of 100000 microseconds (100 ms (milliseconds)). This is `--cpus 0.5`.

---

#### Step 2: Read the throttling counters twice, 10 seconds apart

```bash
cat $CG/cpu.stat; sleep 10; cat $CG/cpu.stat
```

**What this command does:** prints `cpu.stat`, waits 10 seconds, then prints it again. The difference between the two prints is what happened in those 10 seconds.

**Sample output:**

```text
usage_usec 9412220
user_usec 9401102
system_usec 11118
nr_periods 188
nr_throttled 188
throttled_usec 9358331
nr_bursts 0
burst_usec 0
usage_usec 14412901
user_usec 14399880
system_usec 13021
nr_periods 288
nr_throttled 288
throttled_usec 14361120
nr_bursts 0
burst_usec 0
```

**How to read the output:**

| Counter | Meaning | Change in 10 s |
|---------|---------|----------------|
| `usage_usec` | Total CPU (Central Processing Unit) time used, in microseconds. | 9412220 to 14412901: 5.0 s. Exactly the quota (0.5 CPU (Central Processing Unit) x 10 s). |
| `nr_periods` | Number of periods in which the cgroup wanted CPU (Central Processing Unit). | 188 to 288: 100 periods. |
| `nr_throttled` | Number of periods in which the cgroup used all its quota and was stopped. | 188 to 288: 100 periods. |
| `throttled_usec` | Total time the tasks were ready to run but held back. | 9358331 to 14361120: 5.0 s. |

Throttle ratio = throttled periods / periods = 100 / 100 = 100 percent. The container was stopped in every period.

---

#### Step 3: Read the CPU pressure of the container

```bash
head -1 $CG/cpu.pressure
```

**What this command does:** prints the `some` line of the container's CPU (Central Processing Unit) pressure.

**Sample output:**

```text
some avg10=50.02 avg60=49.88 avg300=31.20 total=14382210
```

**How to read the output:** `avg10=50.02` means that in the last 10 seconds, the container's tasks were waiting for CPU (Central Processing Unit) 50 percent of the time. The host still has idle CPUs (Central Processing Units). The waiting comes from the limit, not from a busy machine.

---

#### Step 4: Measure how throttling slows down a short task

```bash
docker run --rm alpine:3.22 sh -c 'time sh -c "i=0; while [ \$i -lt 300000 ]; do i=\$((i+1)); done"'
docker run --rm --cpus 0.2 alpine:3.22 sh -c 'time sh -c "i=0; while [ \$i -lt 300000 ]; do i=\$((i+1)); done"'
```

**What this command does:** runs the same small CPU (Central Processing Unit) task (count to 300000) twice: first with no limit, then with a limit of 0.2 CPU (Central Processing Unit). `time` prints how long it took.

| Part | Meaning |
|------|---------|
| `--rm` | Delete the container when it ends. |
| `--cpus 0.2` | CPU (Central Processing Unit) limit: 0.2 CPU (Central Processing Unit), which is 20 ms (milliseconds) in each 100 ms (milliseconds) period. |
| `time` | Print `real` (wall time), `user` (CPU time in the program) and `sys` (CPU time in the kernel). |
| `\$i` | The backslash stops your shell from replacing `$i`, so the shell inside the container gets it. |

**Sample output:**

```text
real  0m 0.41s
user    0m 0.40s
sys 0m 0.00s
real    0m 2.02s
user    0m 0.40s
sys 0m 0.00s
```

**How to read the output:**

| Run | `user` | `real` |
|-----|--------|--------|
| No limit | 0.40 s | 0.41 s |
| `--cpus 0.2` | 0.40 s | 2.02 s |

The CPU (Central Processing Unit) work is the same (0.40 s of `user` time). With the limit, the task may use only 20 ms (milliseconds) in each 100 ms (milliseconds) period, so it waits for many periods. The wall time grew 5 times.

In Kubernetes, this is a CPU (Central Processing Unit) **limit**. A low CPU (Central Processing Unit) limit on a service that must answer fast causes slow requests, while the node CPU (Central Processing Unit) graphs look fine. When a container is slow, check `nr_throttled` in `cpu.stat` before you look at anything else.

---

#### Summary

- `cpu.max` sets the quota. `cpu.stat` counts the periods (`nr_periods`), the throttled periods (`nr_throttled`) and the waiting time (`throttled_usec`).
- Throttle ratio = `nr_throttled` / `nr_periods`, measured over a time window.
- A CPU (Central Processing Unit) limit does not change how much CPU (Central Processing Unit) work a request needs. It changes how long the request waits.

---

### Lab 19.5: Memory limits and container OOM events

#### What you will learn

You will start containers with a memory limit and make them use more memory than the limit. You will find the evidence of the OOM (Out Of Memory) kill in Docker, in the kernel log and in the cgroup file `memory.events`. You will also see a case where Docker shows a container as healthy while processes inside it are killed.

#### Before you begin

- Docker works (Lab 19.1).
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| OOM | Out Of Memory. |
| OOM (Out Of Memory) killer | The kernel code that kills a process to free memory when there is no memory left. |
| Memory cgroup OOM | An OOM kill caused by the cgroup memory limit, not by the whole machine running out of memory. |
| `--memory 256m` | A Docker option that sets `memory.max` of the container to 256 MB. |
| `--memory-swap 256m` | Memory plus swap limit. Setting it equal to `--memory` means the container gets no swap. |
| Exit code | A number a process returns when it ends. 0 means success. |
| `SIGKILL` | Signal 9. It ends a process at once. The process cannot catch or ignore it. |
| `memory.events` | A cgroup file that counts memory events, including OOM (Out Of Memory) kills. |

---

#### Step 1: Run a container that uses more memory than its limit

```bash
docker run --name memtest --memory 256m --memory-swap 256m alpine:3.22 sh -c 'tail /dev/zero'
echo "exit code: $?"
```

**What this command does:** starts a container with a 256 MB memory limit and no swap. Inside, `tail /dev/zero` reads an endless stream of zero bytes with no line break, and keeps all of it in memory. Memory use grows until the limit is reached.

| Part | Meaning |
|------|---------|
| `tail /dev/zero` | `tail` waits for the last lines. `/dev/zero` never sends a line break, so `tail` keeps everything in memory. |
| `echo "exit code: $?"` | `$?` holds the exit code of the last command (`docker run`). |

**Sample output:**

```text
exit code: 137
```

**How to read the output:** exit code 137 = 128 + 9. A process that is killed by a signal returns 128 plus the signal number. Signal 9 is `SIGKILL`. The OOM (Out Of Memory) killer sends `SIGKILL`.

---

#### Step 2: Confirm the OOM kill in Docker and in the kernel log

```bash
docker inspect -f 'OOMKilled={{.State.OOMKilled}} ExitCode={{.State.ExitCode}}' memtest
journalctl -k --since '-2 min' | grep -i 'memory cgroup out of memory' | tail -1
docker rm memtest
```

**What this command does:** asks Docker whether the container was OOM-killed, then searches the kernel log of the last 2 minutes for the OOM (Out Of Memory) message, then deletes the stopped container.

| Part | Meaning |
|------|---------|
| `{{.State.OOMKilled}}` | `true` if the main process of the container was killed by the OOM (Out Of Memory) killer. |
| `journalctl -k` | Show only kernel messages from the system journal. |
| `--since '-2 min'` | Only messages from the last 2 minutes. |

**Sample output:**

```text
OOMKilled=true ExitCode=137
Dec 11 10:42:18 sre-lab kernel: Memory cgroup out of memory: Killed process 16480 (tail) total-vm:263720kB, anon-rss:260812kB, file-rss:4kB, shmem-rss:0kB, UID:0 pgtables:556kB oom_score_adj:0
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `OOMKilled=true` | Docker knows the main process was OOM-killed. |
| `Memory cgroup out of memory` | The cgroup limit caused the kill. A host-wide OOM says only `Out of memory`. |
| `Killed process 16480 (tail)` | The PID (Process ID) and name of the killed process. |
| `anon-rss:260812kB` | The process had about 255 MB of anonymous memory (heap) when it was killed. This is the 256 MB limit. |

The host had gigabytes of free memory. The container still died, because its own limit was reached.

---

#### Step 3: Run a container whose main process survives

```bash
docker run -d --name memhold --memory 128m --memory-swap 128m alpine:3.22 sh -c 'while true; do tail /dev/zero; sleep 3; done'
sleep 15
docker ps --filter name=memhold --format '{{.Names}} {{.Status}}'
```

**What this command does:** starts a container whose main process is a shell loop. The loop starts `tail /dev/zero` again and again. Each `tail` reaches the 128 MB limit and is killed. The shell (the main process) uses very little memory, so it is not killed.

| Part | Meaning |
|------|---------|
| `while true; do ...; done` | Repeat forever. |
| `--filter name=memhold` | Show only this container. |
| `--format '{{.Names}} {{.Status}}'` | Print only the name and the status. |

**Sample output:**

```text
memhold Up 15 seconds
```

**How to read the output:** Docker says the container is `Up`. It looks healthy.

---

#### Step 4: Read memory.events of the container

```bash
cat /sys/fs/cgroup/system.slice/docker-$(docker inspect -f '{{.Id}}' memhold).scope/memory.events
```

**What this command does:** prints the memory event counters of the `memhold` cgroup.

**Sample output:**

```text
low 0
high 0
max 1622
oom 4
oom_kill 4
oom_group_kill 0
```

**How to read the output:**

| Counter | Meaning |
|---------|---------|
| `max` 1622 | Number of times memory use reached `memory.max` and the kernel had to reclaim (free) memory. |
| `oom` 4 | Number of times reclaim failed and the cgroup was out of memory. |
| `oom_kill` 4 | Number of processes the OOM (Out Of Memory) killer killed in this cgroup. |
| `oom_group_kill` 0 | Number of times the whole cgroup was killed at once. |

The container is `Up`, but 4 processes inside it were killed. Docker and Kubernetes report OOM (Out Of Memory) only when the **main** process of the container dies. When worker processes inside the container are killed, you see it only in `memory.events` and in the kernel log. In production, this looks like a service with random failed requests and no restarts.

---

#### Cleanup

Remove all containers from Module 19:

```bash
docker rm -f c1 busy memhold
```

| Part | Meaning |
|------|---------|
| `docker rm -f` | Stop the containers (with force) and delete them. |

---

#### Summary

- Exit code 137 means `SIGKILL`. Together with `OOMKilled=true`, it means the container was OOM-killed.
- `Memory cgroup out of memory` in the kernel log means a cgroup limit caused the kill, not the host.
- A container can show `Up` while processes inside it are OOM-killed. Check `oom_kill` in `memory.events`.

#### If something goes wrong

| Problem | Fix |
|---------|-----|
| `journalctl -k` shows nothing | Increase the time window: `--since '-10 min'`. Or use `sudo dmesg -T \| grep -i 'out of memory'`. |
| `docker run --name memtest` says the name is in use | You ran Step 1 before. Run `docker rm memtest` and try again. |

---

### Lab 19.6: Where observability platforms get their numbers

#### What you will learn

You will connect common container metrics from monitoring platforms to the kernel files they come from. You already read each of these files in an earlier lab.

#### Before you begin

- Labs 19.1 to 19.5 are done.
- Time needed: 10 minutes. There are no commands to run in this lab.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Metric | A named number that a monitoring system collects again and again over time. |
| Monitoring agent | A program on each server that reads system data and sends it to a monitoring platform. |
| cAdvisor | Container Advisor. The agent that Kubernetes uses to collect container metrics. It is built into the kubelet. |
| Working set | Memory that a container uses and cannot give back fast. Kubernetes uses it to decide on memory evictions. |

---

#### Step 1: Read the mapping table

Container monitoring agents read the same kernel files you read this week. The metric names below are from cAdvisor.

| Platform metric | Kernel source | Lab where you read it |
|-----------------|---------------|-----------------------|
| `container_cpu_usage_seconds_total` | `cpu.stat`: `usage_usec` | 19.4 |
| `container_cpu_cfs_throttled_periods_total` | `cpu.stat`: `nr_throttled` | 19.4 |
| `container_memory_working_set_bytes` | `memory.current` minus inactive file pages from `memory.stat` | 19.2 |
| `container_oom_events_total` | `memory.events`: `oom_kill` | 19.5 |
| `container_pressure_cpu_waiting_seconds_total` | `cpu.pressure`: `some` `total` | 19.4 |
| `container_fs_reads_bytes_total` | `io.stat`: `rbytes` | 7.5 |
| Node CPU (Central Processing Unit), memory, disk, network | `/proc/stat`, `/proc/meminfo`, `/proc/diskstats`, `/proc/net/dev` | Days 1 and 2 |

---

#### Step 2: Practice

For each question, write down the kernel file and the field you would read.

1. A dashboard shows high `container_cpu_cfs_throttled_periods_total` for a payment service. Which file confirms it on the node?
2. A pod restarts with reason `OOMKilled`. Another pod never restarts but has errors. Which counter shows OOM (Out Of Memory) kills in both cases?
3. The dashboard says a container uses 900 MB, but `memory.current` says 1.2 GB. What could explain the difference?

**Answers:**

1. `cpu.stat` in the container's cgroup: compare `nr_throttled` with `nr_periods`.
2. `oom_kill` in `memory.events`. It counts every OOM (Out Of Memory) kill in the cgroup, not only the main process.
3. The dashboard shows the working set. `memory.current` also includes inactive file pages (page cache) that the kernel can free when it needs memory.

---

#### Summary

- Monitoring platforms do not measure these numbers in a different way. They read `/proc` and the cgroup files.
- When a dashboard and a host tool disagree, read the kernel file directly. Both read from it.

---

## Module 20: Capstone Production Investigation

### Module 20 theory

#### The six problem types

- The capstone uses the problem types from the whole week.
- Each one has typical first signs:

| Problem type | First signs | Key evidence |
|--------------|-------------|--------------|
| High CPU (Central Processing Unit) utilisation | `%usr` or `%sys` high, `vmstat r` above the CPU (Central Processing Unit) count | `pidstat -u`, `perf top`, CPU (Central Processing Unit) PSI (Pressure Stall Information) |
| Memory pressure | `available` low, swap in and out, page cache shrinking | `vmstat si/so`, memory PSI (Pressure Stall Information), `memory.events`, OOM (Out Of Memory) messages |
| Storage latency | `r_await` / `w_await` up, tasks in state `D` (uninterruptible sleep, usually waiting for the disk), `wa` high | `iostat -x`, I/O (Input/Output) PSI (Pressure Stall Information), `biolatency`, block trace |
| Network delays | Backend calls slow, retransmissions | `ss -ti` RTT (Round-Trip Time: the time for a packet to reach the other host and for the answer to come back), `nstat` retransmits, `tc -s qdisc`, `ping` |
| Application slowdown | Response time up, system looks normal | Application timings, `perf record`, off-CPU analysis, `strace -c` |
| Resource contention | A second workload started at the same time as the problem | `systemd-cgtop`, per-cgroup PSI (Pressure Stall Information), `pidstat`, `sar` history |

#### The investigation method

You follow the same steps as in every investigation this week:

| Step | What you do | Output |
|------|-------------|--------|
| 1. Collect evidence | Measure the symptom against the baseline, before you change anything. | Saved files with timestamps. |
| 2. Select diagnostic tools | Let the slow stage and the first numbers choose the subsystem and the tool. | A short list of tools and the reason for each. |
| 3. Isolate the affected subsystem | Show that one subsystem changed and the others did not. | One line per subsystem: normal or abnormal, with numbers. |
| 4. Confirm the root cause | Timing, mechanism and an experiment must all agree. | Before and after measurement. |
| 5. Recommend corrective actions | Immediate, short-term and prevention. | Action table with owners. |
| 6. Present findings | A structured incident report. | `incident-report.md` |

#### A good incident report

- A good incident report is **blameless**: it describes what the system and the process allowed to happen, not who made a mistake.
- It is also **evidence-based**: every claim points to a saved file or a command output.
- A reader who was not there should be able to follow the timeline and reach the same conclusion.
- The template is in the capstone lab below.

---

### Capstone: Production investigation

#### What you will learn

You will investigate an unknown problem from start to finish, with the method you used all week:

1. Collect evidence.
2. Choose the right tools.
3. Find the subsystem (CPU, memory, storage or network) that changed.
4. Prove the cause with an experiment.
5. Recommend corrective actions.
6. Present an incident report.

A small web service, `shop`, becomes slow. I start one of five problems on your VM (Virtual Machine) and do not tell you which one. Your team finds it.

#### Before you begin

- You finished Lab 1.1 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh`), Lab 4.1 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh`) and Lab 8.0 (`~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh`).
- Work in teams of two or three.
- Time needed: about 2 hours 30 minutes.

| Part | Time |
|------|------|
| Part A: Setup and baseline | 20 minutes |
| Part B: Investigation | 75 minutes |
| Part C: Incident report | 30 minutes |
| Presentation | 10 minutes for each team |

If there is time, I start a different problem and you do a second round.

Files for this lab: [`shop.py`](scripts/shop.py) and [`shopcheck.sh`](scripts/shopcheck.sh). The steps below create the same files with `cat`, so you can use either.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Capstone | A final exercise that uses everything from the course. |
| Stage | One part of the work the service does for each request. `shop` has three stages: `cpu`, `catalog` and `backend`. |
| Baseline | Measurements taken while the system is healthy, used later for comparison. |
| Root cause | The first problem that started the chain of events that made the service slow. |
| Corrective action | A change that fixes the problem or stops it from happening again. |
| Incident report | A written record of a production problem: what happened, when, why, and what the team will change. |

---

#### Part A: Setup (everyone)

##### Step A1: Prepare the folders, the catalog file and the test network

```bash
mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day5 ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2 ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day5
[ -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat ] || dd if=/dev/urandom of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat bs=1M count=2048 status=none
sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down 2>/dev/null; sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh up
sudo tc qdisc add dev veth-app root netem delay 40ms 10ms
```

**What this command does:** creates the working folders, creates the 2 GB catalog file from Day 2 if it does not exist yet, starts the test network from Lab 8.0, and adds a normal 40 ms (milliseconds) delay to the network.

| Part | Meaning |
|------|---------|
| `[ -f FILE ] \|\| dd ...` | If the file does not exist, create it with `dd`. |
| `dd if=/dev/urandom ... bs=1M count=2048` | Write 2048 blocks of 1 MB of random data (2 GB). |
| `netlab.sh down; netlab.sh up` | Remove the old test network if there is one, then create a new one. The backend is at `10.10.0.2`. |
| `tc qdisc add dev veth-app root netem delay 40ms 10ms` | Add 40 ms (milliseconds) of delay (with 10 ms (milliseconds) variation) to packets that leave `veth-app`. |

The backend is in another data centre. About 40 ms (milliseconds) is the **normal** delay to it.

##### Step A2: Create the shop service

```bash
cat > shop.py <<'EOF'
#!/usr/bin/env python3
# shop.py: capstone service. Per request: CPU work, 32 catalog reads, one backend call.
import hashlib, http.server, socketserver, os, random, time, urllib.request
CATALOG = os.path.expanduser('~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat')
BACKEND = 'http://10.10.0.2:9090/item.bin'
fd = os.open(CATALOG, os.O_RDONLY)
blocks = os.fstat(fd).st_size // 4096
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t0 = time.perf_counter()
        d = b'cart'
        for _ in range(20000):
            d = hashlib.sha256(d).digest()
        t1 = time.perf_counter()
        for _ in range(32):
            os.pread(fd, 4096, random.randrange(blocks) * 4096)
        t2 = time.perf_counter()
        urllib.request.urlopen(BACKEND, timeout=10).read()
        t3 = time.perf_counter()
        body = f"cpu={1000*(t1-t0):.1f}ms catalog={1000*(t2-t1):.1f}ms backend={1000*(t3-t2):.1f}ms\n".encode()
        self.send_response(200); self.send_header('Content-Length', str(len(body)))
        self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('127.0.0.1', 8090), H) as s:
    s.serve_forever()
EOF
```

**What this file does:** a small web service on port 8090. For each request it does three stages and reports the time of each one:

| Stage | Work | Subsystem it depends on |
|-------|------|-------------------------|
| `cpu` | Calculates a SHA-256 hash 20000 times. | CPU (Central Processing Unit) |
| `catalog` | Reads 32 random 4 KB blocks from `catalog.dat`. | Memory (page cache) and storage |
| `backend` | Downloads `item.bin` from the backend at `10.10.0.2`. | Network |

##### Step A3: Create the measurement script

```bash
cat > shopcheck.sh <<'EOF'
#!/usr/bin/env bash
# shopcheck.sh: N requests, average per stage and total
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -w ' total=%{time_total}\n' http://127.0.0.1:8090/
done | paste -d' ' - - | tr '=' ' ' | sed 's/ms//g' | awk '{c+=$2; k+=$4; b+=$6; t+=$8*1000; n++}
  END {printf "requests=%d cpu=%.0fms catalog=%.0fms backend=%.0fms total=%.0fms\n", n, c/n, k/n, b/n, t/n}' | sed "s/^/$(date +%T) /"
EOF
chmod +x shop.py shopcheck.sh
```

**What this script does:** sends N requests (20 if you give no number) and prints the average time of each stage and of the whole request, with the current time in front.

| Part | Meaning |
|------|---------|
| `curl -s -w ' total=%{time_total}\n'` | Send one request quietly, then print the total time in seconds. |
| `paste -d' ' - -` | The service answer ends with a new line, so `total=` comes on a second line. This joins each pair of lines into one. |
| `tr '=' ' '` and `sed 's/ms//g'` | Turn `cpu=16.0ms` into `cpu 16.0`, so `awk` can read the numbers. |
| `awk '{...} END {...}'` | Add up each column, then print the averages. |
| `sed "s/^/$(date +%T) /"` | Put the current time (hh:mm:ss) at the start of the line. |

##### Step A4: Start the service and record the healthy state

```bash
sudo systemd-run --unit=shop -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day5/shop.py
cat ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/catalog.dat > /dev/null
./shopcheck.sh 30 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/capstone-healthy.txt
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh 180
```

**What this command does:** starts `shop` as a systemd service, reads the catalog once so it is in the page cache, measures 30 healthy requests, then records a 3-minute baseline. The baseline takes 3 minutes. Wait for it to finish.

| Part | Meaning |
|------|---------|
| `systemd-run --unit=shop -p User=$USER` | Run `shop.py` as a service named `shop`, as your user (`$USER`), not as root. |
| `cat catalog.dat > /dev/null` | Read the whole file once, so it is in the page cache, as in normal operation. |
| `tee FILE` | Show the output on the screen and also save it to the file. |
| `baseline.sh 180` | Record a healthy baseline for 180 seconds (from Lab 4.1). |

**Sample output (healthy):**

```text
09:40:12 requests=30 cpu=16ms catalog=1ms backend=87ms total=106ms
baseline saved in /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-20261211-0940
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `cpu=16ms` | The hash work takes 16 ms (milliseconds). |
| `catalog=1ms` | 32 reads from the page cache take 1 ms (milliseconds) in total. No disk reads. |
| `backend=87ms` | Two network round trips of about 42 ms (one to open the TCP (Transmission Control Protocol: the network protocol for reliable connections) connection, one for the request and answer). |
| `total=106ms` | The whole request, as the client sees it. |

**Write these numbers down.** Many real services report the time of each stage, as metrics or as fields in their logs. Use these numbers to decide where to look first. Then prove the cause with system evidence.

Now wait. I will start the problem on your VM (Virtual Machine).

| Version | What happens |
|---------|--------------|
| Trainer version (my laptop, 24 CPUs, 64 GB) | I start the problem on my laptop with the same scripts. They size themselves from the number of CPUs (Central Processing Units) and the RAM (Random Access Memory). I wait about 3 to 5 minutes before I show the next step. |
| Trainee version (lab VM (Virtual Machine)) | I start the problem on your VM (Virtual Machine). Wait about 3 to 5 minutes, until I tell you to go on. Do not stop any process that you did not start. |

---

#### Part B: Investigation (students)

Follow the six steps in order. Save every output in `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`, with the step number in the file name, for example `cap-1-symptom.txt`.

##### Step B1: Collect evidence

Confirm the problem against the baseline and record the system state **before** you change anything.

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day5
./shopcheck.sh 20 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/cap-1-symptom.txt
cat ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/capstone-healthy.txt
sudo -v
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh
```

**What this command does:** measures the service now, shows the healthy numbers next to it, then runs the first-60-seconds checklist from Lab 1.1.

| Part | Meaning |
|------|---------|
| `sudo -v` | Enter your password now, so the `sudo` commands inside `first60.sh` do not stop to ask for it. |
| `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh` | Run without `sudo`, so `~` is still `/home/jegan` and the output goes to your evidence folder. |

Write one sentence: **which stage grew, by how much, and since when.** To find the start time, look at `sar -q`, `sar -u`, `sar -r` and `journalctl --since '-30 min'`.

Example: "The `catalog` stage grew from 1 ms (milliseconds) to 240 ms (milliseconds). `sar -r` shows free memory fell at 10:12."

##### Step B2: Choose the diagnostic tools

Use the slow stage and the first-60-seconds output to choose your tools:

| Evidence so far | Subsystem to suspect | First tools | Deeper tools |
|-----------------|----------------------|-------------|--------------|
| `cpu` stage grew, host CPU (Central Processing Unit) busy | CPU (Central Processing Unit) saturation or contention | `vmstat` (column `r` (runnable tasks)), `pidstat -u -p PID` (`%wait`), `systemd-cgtop`, `cpu.pressure` for each cgroup | `perf top`, `runqlat-bpfcc`, run queue bpftrace (Lab 18.5) |
| `cpu` stage grew, host CPU (Central Processing Unit) idle | Throttling (CPU quota) | `cpu.max`, `nr_throttled` in `cpu.stat` for each cgroup, `systemctl show -p CPUQuotaPerSecUSec` | `cpu.pressure` for each cgroup |
| `catalog` stage grew, memory low | Memory pressure | `free`, `vmstat` (`si` (swap in), `so` (swap out)), PSI (Pressure Stall Information) memory, `ps --sort=-rss`, `fincore` | `sar -B`, `memory.events`, `journalctl -k` for OOM (Out Of Memory) |
| `catalog` stage grew, memory normal | Storage latency | `iostat -dx` (`r_await`, `aqu-sz`), PSI (Pressure Stall Information) io, `pidstat -d` | `biolatency-bpfcc`, `blktrace`, trace-cmd block events (Lab 12.4) |
| `backend` stage grew | Network | `ping`, `ss -ti`, `nstat` (retransmits), `sar -n ETCP`, `curl -w` stage times | `tcpretrans-bpfcc`, `tcpdump`, `tc -s qdisc` |

| Term | Meaning |
|------|---------|
| Saturation | A resource has more work than it can do at once, so work waits in a queue. |
| Contention | Two or more workloads compete for the same resource. |

##### Step B3: Find the affected subsystem

Show that **one** subsystem changed and the others did not. For each of CPU (Central Processing Unit), memory, storage and network, write one line: "normal" or "abnormal", with the current number and the baseline number side by side.

Example:

```text
CPU      normal    run queue (vmstat r) 1 now, 1 baseline
Memory   abnormal  available 310 MB now, 6.9 GB baseline; si/so 0, PSI memory some avg10 18
Storage  abnormal  r_await 9 ms now, 0 ms baseline (cache misses go to disk)
Network  normal    backend 88 ms now, 87 ms baseline
```

##### Step B4: Confirm the root cause

A cause is confirmed only when **all three** of these are true:

| Check | Question to answer |
|-------|--------------------|
| Timing | Did it start at the same time as the problem? |
| Mechanism | Can you explain, step by step, how it makes the slow stage slow? |
| Experiment | When you remove or limit it, does `shopcheck.sh` return to the baseline numbers? |

**Ask me before you stop any process that you did not start.** In production, the owner of that workload must agree first.

##### Step B5: Recommend corrective actions

Write actions at three levels:

| Level | Question | Example |
|-------|----------|---------|
| Immediate | What brought the service back today? | Stopped the batch job. |
| Short-term | What will you change this week? | Move the batch job to its own cgroup with `MemoryMax=2G`. |
| Prevention | Which alert, limit or design change makes sure the team sees this problem early next time? | Alert when PSI (Pressure Stall Information) memory `some avg60` is above 10 for 5 minutes. |

##### Step B6: Present your findings

Use the incident report template in Part C. Each team has 10 minutes: timeline, evidence, root cause and actions.

---

#### Part C: Incident report

Copy this template into a file, `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/incident-report.md`, and fill it in. Every claim must name an evidence file. Times are in Malaysia time (+08).

```markdown
# Incident report: <one-line title, for example "Checkout latency 2x due to CPU contention">

## Summary
- Impact: <who was affected, how, for how long>
- Duration: <start time> to <end time> (+08)
- Root cause: <one sentence>
- Status: <resolved / mitigated / monitoring>

## Symptom
- What users saw: <latency, errors, timeouts>
- Measurement: <tool and number> vs baseline <number>  (evidence: <file>)

## Timeline (+08)
| Time | Event | Source |
| --- | --- | --- |
| hh:mm:ss | <what changed or was observed> | <file or command> |

## Investigation
| Subsystem | Normal or abnormal | Key number (now / baseline) | Evidence file |
| --- | --- | --- | --- |
| CPU | | | |
| Memory | | | |
| Storage | | | |
| Network | | | |

Tools used and why: <short list>

## Root cause
<What happened, the mechanism from cause to symptom, and why it started at that time.>

## Confirmation
- Experiment: <what you changed>
- Result: <tool and number after the change>  (evidence: <file>)

## Corrective actions
| Level | Action | Owner | Due |
| --- | --- | --- | --- |
| Immediate | | | |
| Short-term | | | |
| Prevention | | | |

## Lessons learned
- What helped: <baseline, a tool, a metric>
- What slowed us down: <missing data, wrong first guess>
- Detection gap: <which alert would have found it earlier>
```

| Term | Meaning |
|------|---------|
| Mitigated | The impact is reduced or stopped, but the root cause is not fixed yet. |
| Detection gap | A problem the monitoring did not report, or reported too late. |

---

#### Cleanup

Run this after the last round:

```bash
sudo systemctl stop shop
sudo tc qdisc del dev veth-app root 2>/dev/null
sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down
```

| Command | What it does |
|---------|--------------|
| `systemctl stop shop` | Stop the `shop` service. A service started with `systemd-run` is removed when it stops. |
| `tc qdisc del dev veth-app root` | Remove the 40 ms (milliseconds) delay. |
| `netlab.sh down` | Remove the test network and the backend. |

Keep `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`. It has your incident report and all the outputs from this week.

---

#### Summary

- Start from the symptom and the baseline. Let the slow stage choose the subsystem.
- Check all four subsystems and write down the numbers, including the normal ones.
- A cause is confirmed only by timing, mechanism and an experiment.
- An incident report names evidence for every claim and ends with actions at three levels.

#### If something goes wrong

| Problem | Fix |
|---------|-----|
| `systemd-run` says `Unit shop.service already exists` | The service from an earlier round is still there. Run `sudo systemctl stop shop`, then try again. If it failed earlier, also run `sudo systemctl reset-failed shop`. |
| `shopcheck.sh` shows `0ms` for every stage | The service is not running, or it cannot reach the backend. Check `systemctl status shop` and `journalctl -u shop`. Test the backend with `curl -s -o /dev/null -w '%{http_code}\n' http://10.10.0.2:9090/item.bin` (expected: `200`). If the backend does not answer, run the `netlab.sh` and `tc` lines of Step A1 again. |
| `tc qdisc add` says `File exists` | The delay is already set. This is fine. |

---
