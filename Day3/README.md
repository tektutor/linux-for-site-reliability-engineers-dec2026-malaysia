# Day 3: Linux Observability and Kernel Tracing

At the end of Day 3 you can:

- Capture kernel events with ftrace and trace-cmd.
- Filter the events to one process.
- Read the trace format.
- Show where the time goes inside a slow request: on CPU (Central Processing Unit: the chip that runs program instructions), waiting for a CPU (Central Processing Unit), or waiting for I/O (Input/Output: reading data from, or writing data to, a disk or the network).

Tracing labs need root. Open a root shell once and work from the tracing directory:

```bash
sudo -s
cd /sys/kernel/tracing
```

When you finish a lab, reset everything with `trace-cmd reset` and leave the root shell with `exit`. A tracer left running fills the buffer and costs CPU (Central Processing Unit).

Back to the [course README](../README.md).

## Contents

- [Today's agenda](#todays-agenda)
- [Install the tools for Day 3](#install-the-tools-for-day-3)
- [Module 9: Linux Observability Concepts](#module-9-linux-observability-concepts)
  - [Module 9 theory](#module-9-theory)
  - [Exercise 9.1: Map the Day 2 evidence to signal types](#exercise-91-map-the-day-2-evidence-to-signal-types)
  - [Exercise 9.2: Build a correlated timeline](#exercise-92-build-a-correlated-timeline)
- [Module 10: Kernel Event Tracing](#module-10-kernel-event-tracing)
  - [Module 10 theory](#module-10-theory)
  - [Lab 10.1: A tour of tracefs](#lab-101-a-tour-of-tracefs)
  - [Lab 10.2: Enable a kernel event by hand](#lab-102-enable-a-kernel-event-by-hand)
  - [Lab 10.3: Event filtering](#lab-103-event-filtering)
  - [Lab 10.4: Trace capture with trace-cmd](#lab-104-trace-capture-with-trace-cmd)
  - [Lab 10.5: Interpreting a trace](#lab-105-interpreting-a-trace)
- [Module 11: Scheduler and System Behaviour](#module-11-scheduler-and-system-behaviour)
  - [Module 11 theory](#module-11-theory)
  - [Lab 11.1: Context switches with a kernel histogram](#lab-111-context-switches-with-a-kernel-histogram)
  - [Lab 11.2: Scheduler latency](#lab-112-scheduler-latency)
  - [Lab 11.3: Interrupts and soft interrupts](#lab-113-interrupts-and-soft-interrupts)
  - [Lab 11.4: System calls](#lab-114-system-calls)
- [Module 12: Latency Investigation](#module-12-latency-investigation)
  - [Module 12 theory](#module-12-theory)
  - [Lab 12.1: Function tracing and the function profiler](#lab-121-function-tracing-and-the-function-profiler)
  - [Lab 12.2: Function graph tracing](#lab-122-function-graph-tracing)
  - [Lab 12.3: Scheduler tracing: where did the process spend its time?](#lab-123-scheduler-tracing-where-did-the-process-spend-its-time)
  - [Lab 12.4: Block I/O tracing](#lab-124-block-io-tracing)
  - [Lab 12.5: Correlating trace events with application symptoms](#lab-125-correlating-trace-events-with-application-symptoms)
- [Day 3 Hands-on Investigation: Intermittent latency](#day-3-hands-on-investigation-intermittent-latency)

---

## Today's agenda

- The list below is the order of work for Day 3.
- GitHub shows checkboxes in a README.md file, but you cannot click them here. A README is display only.
- To track progress, use the [Day 3 agenda issue](https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia/issues). In a GitHub Issue the same checkboxes can be ticked, and GitHub shows the progress, for example "6 of 18 tasks".
- Only people with write access to the repository can tick the boxes in that issue. I tick each item when the class finishes it.

- [ ] Install the tools for Day 3
- [ ] **Module 9: Linux Observability Concepts**
  - [ ] Module 9 theory
  - [ ] Exercise 9.1: Map the Day 2 evidence to signal types
  - [ ] Exercise 9.2: Build a correlated timeline
- [ ] **Module 10: Kernel Event Tracing**
  - [ ] Module 10 theory
  - [ ] Lab 10.1: A tour of tracefs
  - [ ] Lab 10.2: Enable a kernel event by hand
  - [ ] Lab 10.3: Event filtering
  - [ ] Lab 10.4: Trace capture with trace-cmd
  - [ ] Lab 10.5: Interpreting a trace
- [ ] **Module 11: Scheduler and System Behaviour**
  - [ ] Module 11 theory
  - [ ] Lab 11.1: Context switches with a kernel histogram
  - [ ] Lab 11.2: Scheduler latency
  - [ ] Lab 11.3: Interrupts and soft interrupts
  - [ ] Lab 11.4: System calls
- [ ] **Module 12: Latency Investigation**
  - [ ] Module 12 theory
  - [ ] Lab 12.1: Function tracing and the function profiler
  - [ ] Lab 12.2: Function graph tracing
  - [ ] Lab 12.3: Scheduler tracing: where did the process spend its time?
  - [ ] Lab 12.4: Block I/O (Input/Output) tracing
  - [ ] Lab 12.5: Correlating trace events with application symptoms
- [ ] Day 3 Hands-on Investigation: Intermittent latency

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

## Install the tools for Day 3

Day 3 uses the kernel tracing tools and a C compiler for the investigation program.

If you built your VM (Virtual Machine: a computer that runs in software on a physical host) with the Lab Setup Guide, these tools are already installed. Run the check in Step 2 to confirm, and install only what is missing.

### Step 1: Install the packages

```bash
sudo apt update
sudo apt install -y trace-cmd blktrace
sudo apt install -y build-essential sysstat stress-ng iperf3 strace
```

**What this command does:** `sudo apt update` downloads the latest list of packages from the Ubuntu servers. Each `sudo apt install -y` line installs a group of packages. `-y` answers "yes" to the question "Do you want to continue?".

| Package | What it gives you |
|---------|-------------------|
| `trace-cmd` | The command line front end for ftrace (Modules 10 to 12). |
| `blktrace` | Block layer tracing (Lab 12.4). |
| `build-essential` | `gcc`, `make` and the C library headers, to build `latsvc.c`. |
| `sysstat` | `mpstat`, `iostat`. |
| `stress-ng` | Creates CPU (Central Processing Unit) and I/O (Input/Output) load to trace. |
| `iperf3` | Creates network traffic for the interrupt labs (Lab 11.3). |
| `strace` | System call counts (Lab 11.4). |

### Step 2: Check that every tool is installed

```bash
for c in trace-cmd blktrace gcc make mpstat iostat stress-ng iperf3 strace; do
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
trace-cmd          OK
blktrace           OK
gcc                OK
make               OK
mpstat             OK
...
```

Every line must say `OK`. If a line says `MISSING`, run the `apt install` line from Step 1 that contains that tool's package again, and read the error message.

### Step 3: Check that the tracing file system is available

```bash
sudo ls /sys/kernel/tracing | head -5
```

| Part | Meaning |
|------|---------|
| `/sys/kernel/tracing` | The tracefs folder where ftrace is controlled. Only root can read it. |

**Sample output:**

```text
available_events
available_filter_functions
available_filter_functions_addrs
available_tracers
buffer_percent
```

If the folder is empty, mount it: `sudo mount -t tracefs tracefs /sys/kernel/tracing`.

## Module 9: Linux Observability Concepts

### Module 9 theory

#### Metrics

- A **metric** is a number measured again and again over time, with a name and a timestamp.
- Examples: CPU (Central Processing Unit) utilisation every 10 seconds, requests per second, p95 response time.
- Metrics need little storage. Use them for dashboards, alerts and trends.
- They tell you **that** something changed and **when**, but not **why**.
- Sources in Linux: `/proc`, `/sys`, cgroup files, `sar`.

#### Logs

- A **log** is a record of one event, with a timestamp and a message.
- Examples: `Memory cgroup out of memory: Killed process 1234`, an application error with a stack trace, a web server access line.
- Logs tell you **what happened** to a specific request or process.
- They need a lot of storage at high volume. They contain only what a developer decided to write.
- Sources in Linux: `journalctl`, `dmesg`, files in `/var/log`.

#### Traces

The term **trace** has two meanings in production work:

| Type | What it records | Examples |
|------|-----------------|----------|
| Kernel and system tracing | Every event of a chosen type in the kernel or in a program, with exact timestamps: each context switch, each disk request, each system call. | ftrace, `trace-cmd`, `perf trace`, `bpftrace` (Days 3 and 5) |
| Distributed tracing | The path of one user request through several services, with the time spent in each one. | OpenTelemetry, Jaeger |

- Traces explain **where the time goes** in detail.
- They produce a lot of data, so you collect them for a short time, for a specific question.

#### Production diagnostics

- Use the three signals in this order:
  1. Metrics: is there a problem, and when did it start?
  2. Logs: which events happened at that time?
  3. Traces: where does the time go?
- Profiles (Day 4) are a fourth signal: they show which code uses the CPU (Central Processing Unit).

#### Selecting the correct evidence source

| Question | Best evidence source |
|----------|----------------------|
| When did it start, and how big is it? | Metrics (`sar`, dashboards) |
| Did a process crash or get killed? | Logs (`journalctl -k`, service logs) |
| Which requests are slow, and with what error? | Application logs |
| Where does a slow request wait? | Traces (ftrace, bpftrace) |
| Which function uses the CPU (Central Processing Unit)? | Profiles (`perf record`) |

#### Correlating multiple signals

- **Correlation** means putting events from different sources on one timeline, so that you can see which change came first. To do this correctly:

- Make sure all sources use the same clock and time zone. Your lab VM (Virtual Machine) uses Asia/Kuala_Lumpur (+08). Many cloud tools show UTC (Coordinated Universal Time: the world reference time zone, +00).
- Write down the exact start time of the symptom first.
- Line up each signal against that time: a metric that changed at 10:02, a log message at 10:02:15, a trace that shows long disk waits.
- Two things at the same time are not proof that one caused the other. Confirm with an experiment.

---

**Tools used in this module**

| Tool                                  | What it is                                              | Use it when                                                   |
|---------------------------------------|---------------------------------------------------------|---------------------------------------------------------------|
| `timedatectl`                         | Shows the system clock, time zone and NTP (Network Time Protocol: the protocol that keeps clocks in sync) sync status   | Before you compare timestamps from different sources          |
| `date -Is`                            | Prints the time in ISO 8601 format with the zone offset | You need a timestamp that sorts correctly and states its zone |
| `journalctl -o short-iso`, `dmesg -T` | Logs and kernel messages with readable timestamps       | You place log and kernel events on one timeline               |

Theory module, about 5 minutes on slides. The exercise connects it to the evidence you collected on Day 2.

### Exercise 9.1: Map the Day 2 evidence to signal types

#### What you will learn

Observability data comes in three main **signal types**: metrics, logs and traces. Each type answers some questions well and cannot answer others. In this exercise you will sort the Day 2 evidence into the three types.

#### Before you begin

- Have your Day 2 evidence files open: `ls ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`
- Work in pairs. This is a discussion exercise. You do not run commands.
- Time needed: 10 minutes.

**Terms used in this exercise**

| Term | Meaning |
|------|---------|
| Metric | A number measured again and again over time, for example "swap-in per second". |
| Log | A record of one event, with a time stamp, for example "service started at 11:50:58". |
| Trace | A record of each event on a code path, with exact timing, for example every context switch of one process. |
| Signal | Any of these three types of data. |

---

#### Step 1: Read the table

| Signal type | What it is | Day 2 example | What it could not tell you |
|-------------|------------|---------------|----------------------------|
| Metric | A number sampled over time | `vmstat si/so`, PSI (Pressure Stall Information: kernel counters of time lost waiting for CPU, memory or I/O) memory, `iostat r_await` | Which request was slow, or why |
| Log | A time-stamped event record | `systemctl status session-cache` start time, OOM (Out Of Memory: the state when the kernel cannot find free memory) kill in `journalctl -k` | How much resource was used between events |
| Trace | A record of each event on a code path, with timing | Not used yet. This is today's tool. | Long-term trends. Traces cost too much to run all the time. |

---

#### Step 2: Discuss with your partner

1. For each Day 2 conclusion (memory leak, disk overload, network unchanged), which signal type proved it?
2. If an alert had existed, which signal would have found the problem **fastest**?
3. Which question from Day 2 could only a trace answer?

Write your answers in your notes. I will go through them with the class.

---

### Exercise 9.2: Build a correlated timeline

#### What you will learn

To **correlate** evidence means to put events from different sources on one timeline, so you can see what happened first and what followed. This only works if all sources use the **same clock and time zone**. In this exercise you will check the clock, then build a timeline from your Day 2 evidence.

#### Before you begin

- Your Day 2 evidence files are in `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`.
- Time needed: 15 minutes.

**Terms used in this exercise**

| Term | Meaning |
|------|---------|
| NTP | Network Time Protocol. It keeps the system clock correct by comparing it with time servers. |
| ISO 8601 | A standard time format, for example `2026-12-09T09:05:12+08:00`. It sorts correctly and states the time zone. |
| Time zone offset | The difference from UTC (Coordinated Universal Time). Malaysia is `+08`. |

---

#### Step 1: Check the clock and time zone

```bash
timedatectl | grep -E 'Local time|Time zone|synchronized'
```

**Sample output:**

```text
               Local time: Tue 2026-12-09 09:05:12 +08
                Time zone: Asia/Kuala_Lumpur (+08, +0800)
System clock synchronized: yes
```

| Line | What to check |
|------|---------------|
| `Time zone` | All your servers should use the same time zone, or you must convert every time. |
| `System clock synchronized: yes` | NTP (Network Time Protocol) keeps the clock correct. If it says `no`, times from this host may be wrong. |

---

#### Step 2: Check that each source shows the same time

```bash
date -Is; sudo dmesg -T | tail -1; journalctl -n 1 -o short-iso --no-pager
```

| Command | What it prints |
|---------|----------------|
| `date -Is` | The current time in ISO 8601 format, to the second. |
| `sudo dmesg -T \| tail -1` | The last kernel message with its time. |
| `journalctl -n 1 -o short-iso` | The last journal message (`-n 1`) with an ISO time. |

**Sample output:**

```text
2026-12-09T09:05:12+08:00
[Tue Dec  9 09:05:12 2026] SRE-LAB marker 09:05:12
2026-12-09T09:05:12+08:00 sre-lab sudo[2210]: jegan : TTY=pts/0 ; PWD=/home/jegan ; USER=root ; COMMAND=/usr/bin/dmesg -T
```

All three sources show `09:05:12` in the same time zone. You can put their events on one timeline.

---

#### Step 3: Build the Day 2 timeline

Go through your Day 2 evidence files. Write one row for each event, sorted by time, with the file or command where you found it.

| Time (+08) | Source | Event |
|------------|--------|-------|
| 11:50:58 | `journalctl -u session-cache` | session-cache started |
| 11:53:30 | `sar -r` history | Memory available below 5% |
| 11:54 | `measure2.sh` output | First slow checkout request |
| 12:01:44 | `journalctl -k` | Cgroup OOM (Out Of Memory) kill after `MemoryMax` applied |

Add more rows from your own files. Use your own times.

Keep this table. It becomes the "Timeline" section of the incident report on Day 5.

---

## Module 10: Kernel Event Tracing

### Module 10 theory

#### The Linux ftrace facility

- **ftrace** (function tracer) is the tracing framework built into the Linux kernel.
- It needs no extra software.
- You control it by writing to files in **tracefs**, mounted at `/sys/kernel/tracing`.
- You need root to use it.

| File | Purpose |
|------|---------|
| `available_tracers` | The tracers this kernel offers, for example `function`, `function_graph`, `nop`. |
| `current_tracer` | The tracer in use now. `nop` means no tracer. |
| `available_events` | All kernel events you can enable. |
| `events/` | One folder for each event group and event, each with an `enable` and a `filter` file. |
| `tracing_on` | `1` records into the buffer, `0` pauses recording. |
| `trace` | The contents of the trace buffer, as text. |
| `trace_pipe` | The same data, as a stream that waits for new events. |
| `buffer_size_kb` | The size of the buffer for each CPU (Central Processing Unit). |

- The kernel writes trace data into a **ring buffer** in memory, one per CPU (Central Processing Unit).
- When the buffer is full, the oldest events are overwritten.

#### Kernel events

- A **tracepoint** (also called a static kernel event) is a fixed place in the kernel source code where the developers placed a hook.
- Each event has defined fields. Examples:

| Event | When it fires |
|-------|---------------|
| `sched:sched_switch` | A CPU (Central Processing Unit) switches from one task to another. |
| `sched:sched_wakeup` | A sleeping task becomes ready to run. |
| `block:block_rq_issue`, `block:block_rq_complete` | A disk request is sent to the device, and completed. |
| `irq:irq_handler_entry` | A hardware interrupt handler starts. |
| `syscalls:sys_enter_openat` | A process calls `openat()`. |

- Tracepoints stay the same across kernel versions much more than internal kernel functions do, so they are the first choice for tracing.

#### Event filtering

- A busy system produces millions of events per second.
- A **filter** keeps only the events you need, inside the kernel, before they reach the buffer.
- You write an expression on the event fields into the event's `filter` file:

```bash
echo 'prev_comm == "latsvc"' > events/sched/sched_switch/filter
```

- Filtering in the kernel keeps the buffer small and the overhead low.
- You can also limit tracing to one process with `set_event_pid`.

#### Trace capture

- `trace-cmd` is a command line front end for ftrace.
- It writes the tracefs files for you and saves the result to a file (`trace.dat`), which you can read later or copy to another machine.

| Command | What it does |
|---------|--------------|
| `trace-cmd record -e sched:sched_switch sleep 5` | Record an event for 5 seconds. |
| `trace-cmd report` | Print the recorded events as text. |
| `trace-cmd list -e` | List events. |
| `trace-cmd reset` | Turn tracing off and clean up. |

- Always limit a capture: by time, by event, by filter or by process.
- Tracing has overhead, and a long capture of a busy event can be very large.

#### Trace interpretation

Each line of trace output has the same columns:

```text
  latsvc-4211   [002] d..2.  5321.104512: sched_switch: prev_comm=latsvc prev_pid=4211 prev_state=D ==> next_comm=swapper/2 next_pid=0
```

| Part | Meaning |
|------|---------|
| `latsvc-4211` | Task name and PID (Process ID: the number the kernel gives to each process) that was running when the event happened. |
| `[002]` | CPU (Central Processing Unit) number. |
| `d..2.` | Flags: interrupts disabled, preemption count, and similar context information. |
| `5321.104512` | Timestamp in seconds since boot, with microseconds. |
| `sched_switch:` | Event name. |
| The rest | Event fields. |

- To find a delay, look at the time **between** related events: between `sched_wakeup` and the next `sched_switch` to that task, or between `block_rq_issue` and `block_rq_complete` for the same sector.

---

**Tools used in this module**

| Tool                            | What it is                                                           | Use it when                                                                         |
|---------------------------------|----------------------------------------------------------------------|-------------------------------------------------------------------------------------|
| tracefs (`/sys/kernel/tracing`) | The kernel's built-in tracer, ftrace, controlled by writing to files | You need kernel events with no extra software, even on a minimal server             |
| Event filters, `set_event_pid`  | Filters that run inside the kernel on event fields and PIDs (Process IDs)          | You want only the events that matter, to keep overhead and output small             |
| `trace-cmd`                     | Command-line front end to ftrace that records to a file              | You want to record, save and share a trace instead of editing tracefs files by hand |
| `trace_marker`                  | A file an application writes to, to put its own line in the trace    | You need to line up application requests with kernel events                         |
| `awk`                           | A small text-processing language                                     | You need counts, rates or averages from trace output                                |

### Lab 10.1: A tour of tracefs

#### What you will learn

**ftrace** is the tracer built into the Linux kernel. You control it by reading and writing files in **tracefs**, mounted at `/sys/kernel/tracing`. No extra software is needed, so it works even on a minimal server. In this lab you will find the main control files.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`. All commands in this lab run in this root shell unless the step says otherwise.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Tracer | A kernel feature that records what happens, for example every function call. |
| Tracepoint (static event) | A fixed point in the kernel code, placed by kernel developers, that can record an event with its data, for example "a task was switched out". |
| Ring buffer | The memory area where trace events are stored. One buffer for each CPU (Central Processing Unit). When it is full, old events are overwritten. |

---

#### Step 1: Check the current tracer

```bash
cat current_tracer
cat available_tracers
```

**Sample output:**

```text
nop
timerlat osnoise hwlat blk mmiotrace function_graph wakeup_dl wakeup_rt wakeup function nop
```

| Value | Meaning |
|-------|---------|
| `nop` | "No operation": no function tracer runs. You can still enable events with `nop`. |
| `function`, `function_graph` | Trace kernel functions (Labs 12.1 and 12.2). |
| `wakeup*`, `hwlat`, `timerlat`, `osnoise` | Measure specific kinds of latency. |

---

#### Step 2: Check if tracing is on

```bash
cat tracing_on
```

**Sample output:** `1`. Tracing is allowed. Nothing is recorded until you enable a tracer or events.

---

#### Step 3: Count and list the events

```bash
wc -l available_events
ls events | head -20
ls events/sched
```

| Command | What it shows |
|---------|---------------|
| `wc -l available_events` | The number of static events (tracepoints) in this kernel. |
| `ls events` | The event groups. Each group is a kernel subsystem (`block`, `sched`, `net`, ...). |
| `ls events/sched` | The events of the scheduler. |

**Sample output:**

```text
2894 available_events
alarmtimer
block
cgroup
clk
compaction
cpuhp
...
sched_process_exec  sched_process_exit  sched_process_fork  sched_stat_runtime  sched_switch  sched_wakeup  sched_wakeup_new  sched_waking ...
```

There are about 2,900 events in this kernel, grouped by subsystem.

---

#### Step 4: Check the buffer size

```bash
cat buffer_size_kb
```

**Sample output:** `1410`. Each CPU (Central Processing Unit) has a ring buffer of 1,410 KB. When it fills, old events are overwritten.

If nobody used tracing since the VM (Virtual Machine) started, you see `7 (expanded: 1408)`. The kernel keeps the buffer small until the first trace. It grows to the full size when you start tracing.

#### Summary

| File | Purpose |
|------|---------|
| `current_tracer` | The active tracer. Write a name to change it. |
| `available_tracers` | Tracers in this kernel. |
| `tracing_on` | 1 = recording allowed, 0 = paused. |
| `available_events`, `events/` | Static events and their controls. |
| `trace` | Read the recorded events. Write to it to clear the buffer. |
| `buffer_size_kb` | Buffer size for each CPU (Central Processing Unit). |

---

### Lab 10.2: Enable a kernel event by hand

#### What you will learn

You will record every program that starts on the system for 10 seconds, by enabling one kernel event with `echo`. Then you will learn to read a trace line, and to find the fields of an event.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`. All commands in this lab run in this root shell unless the step says otherwise.
- Time needed: 15 minutes.

---

#### Step 1: Clear the buffer and enable the event

```bash
echo > trace
echo 1 > events/sched/sched_process_exec/enable
```

| Command | What it does |
|---------|--------------|
| `echo > trace` | Write an empty line to `trace`. This clears the buffer. |
| `echo 1 > events/sched/sched_process_exec/enable` | Enable the event `sched_process_exec`. It fires each time a process runs a new program (the `execve` system call). |

---

#### Step 2: Start a few programs

```bash
sleep 10 &  (ls /tmp; date; uname -r) > /dev/null
wait
```

This starts `sleep`, `ls`, `date` and `uname`. `wait` waits until `sleep 10` finishes.

---

#### Step 3: Disable the event and read the trace

```bash
echo 0 > events/sched/sched_process_exec/enable
cat trace
```

**Always disable an event when you finish.** An enabled event keeps recording.

**Sample output:**

```text
# tracer: nop
#
# entries-in-buffer/entries-written: 4/4   #P:4
#
#                                _-----=> irqs-off/BH-disabled
#                               / _----=> need-resched
#                              | / _---=> hardirq/softirq
#                              || / _--=> preempt-depth
#                              ||| / _-=> migrate-disable
#                              |||| /     delay
#           TASK-PID     CPU#  |||||  TIMESTAMP  FUNCTION
#              | |         |   |||||     |         |
           sleep-12011   [002] ..... 15201.330415: sched_process_exec: filename=/usr/bin/sleep pid=12011 old_pid=12011
              ls-12013   [000] ..... 15201.331022: sched_process_exec: filename=/usr/bin/ls pid=12013 old_pid=12013
            date-12014   [000] ..... 15201.332870: sched_process_exec: filename=/usr/bin/date pid=12014 old_pid=12014
           uname-12015   [003] ..... 15201.334011: sched_process_exec: filename=/usr/bin/uname pid=12015 old_pid=12015
```

The order of the lines can be different on your VM (Virtual Machine). You may also see `<...>` in place of a name, for example `<...>-12013`. This means the trace did not save the process name yet. The `filename=` field still shows the program.

---

#### Step 4: Read one trace line

Take the line for `ls`:

```text
              ls-12013   [000] ..... 15201.331022: sched_process_exec: filename=/usr/bin/ls pid=12013 old_pid=12013
```

| Part | Meaning |
|------|---------|
| `ls-12013` | Task name and PID (Process ID). |
| `[000]` | The CPU (Central Processing Unit) it ran on. |
| `.....` | Five flag characters: interrupts off, need-resched, in a hardware or software interrupt, preempt depth, migration disabled. A `.` means "not set". |
| `15201.331022` | Time stamp: seconds since boot. |
| `sched_process_exec` | The event name. |
| `filename=... pid=... old_pid=...` | The event's fields. |

**Lost events:** the header line `entries-in-buffer/entries-written: 4/4` shows how many events are in the buffer and how many were written. If the second number is larger, the buffer was full and old events were overwritten.

---

#### Step 5: Find the fields of an event

Each event has a `format` file that lists its fields.

```bash
cat events/sched/sched_switch/format | sed -n '/field:char prev_comm/,$p'
```

`sed -n '/pattern/,$p'` prints from the first line that matches the pattern to the end of the file.

**Sample output:**

```text
  field:char prev_comm[16];   offset:8;   size:16;    signed:0;
    field:pid_t prev_pid;   offset:24;  size:4; signed:1;
    field:int prev_prio;    offset:28;  size:4; signed:1;
    field:long prev_state;  offset:32;  size:8; signed:1;
    field:char next_comm[16];   offset:40;  size:16;    signed:0;
    field:pid_t next_pid;   offset:56;  size:4; signed:1;
    field:int next_prio;    offset:60;  size:4; signed:1;

print fmt: "prev_comm=%s prev_pid=%d prev_prio=%d prev_state=%s%s ==> next_comm=%s next_pid=%d next_prio=%d", ...
```

`sched_switch` has fields for the task that leaves the CPU (`prev_*`) and the task that gets the CPU (`next_*`). You will filter on these field names in the next lab.

---

### Lab 10.3: Event filtering

#### What you will learn

A busy system creates thousands of events per second. A **filter** keeps only the events you need. The filter runs **inside the kernel**, so events that do not match cost almost nothing and do not fill the buffer. In this lab you will trace only the context switches of one program.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`. All commands in this lab run in this root shell unless the step says otherwise.
- You need a second terminal as the normal user `jegan`.
- Time needed: 10 minutes.

---

#### Step 1: Start a CPU load (second terminal, as jegan)

```bash
stress-ng --cpu $(( $(nproc) * 3 / 2 )) --timeout 120s &
```

**What the numbers mean:**

| Number | 4-CPU lab VM (Virtual Machine) | 24-CPU laptop | Meaning |
|--------|------|------|---------|
| `$(( $(nproc) * 3 / 2 ))` | 4 x 3 / 2 = 6 | 24 x 3 / 2 = 36 | 1.5 workers for each CPU (Central Processing Unit). The shell uses whole numbers only. |
| Share of a CPU (Central Processing Unit) for each worker | 4 / 6 = about 67% | 24 / 36 = about 67% | There are more workers than CPUs (Central Processing Units), so each worker runs only part of the time. |

**What you will see:**

- `vmstat 1`: column `r` (runnable tasks) is about 6 on the lab VM (Virtual Machine), 36 on my laptop.
- The trace shows many `sched_switch` events with `prev_state=R`. `R` means the worker was still running or ready to run when the scheduler took the CPU (Central Processing Unit) away. This is preemption: other workers needed the CPU (Central Processing Unit).
- `top`: each `stress-ng-cpu` worker shows about 67% CPU (Central Processing Unit), not 100%.

**With a fixed number instead:** with `--cpu 6` on my 24-CPU laptop, there are 6 workers and 18 idle CPUs (Central Processing Units). Each worker keeps its own CPU (Central Processing Unit), so the scheduler does not need to switch them. The trace shows almost no `sched_switch` events for `stress-ng-cpu`, and the filter seems to show nothing.

1.5 workers for each CPU (Central Processing Unit) (6 on the 4-CPU lab VM (Virtual Machine)), so the workers are switched often.

---

#### Step 2: Set a filter and record (root shell)

```bash
echo > trace
echo 'prev_comm == "stress-ng-cpu"' > events/sched/sched_switch/filter
echo 1 > events/sched/sched_switch/enable
sleep 2
echo 0 > events/sched/sched_switch/enable
```

| Command | What it does |
|---------|--------------|
| `echo 'prev_comm == "stress-ng-cpu"' > .../filter` | Keep only `sched_switch` events where the task leaving the CPU (Central Processing Unit) is `stress-ng-cpu`. |
| `echo 1 > .../enable` ... `echo 0 > .../enable` | Record for 2 seconds. |

Filters can use `==`, `!=`, `<`, `>`, `&&` (and), `||` (or), and `~` for wildcard matches on text, for example `prev_comm ~ "stress*"`.

---

#### Step 3: Read the result

```bash
grep -c sched_switch trace
grep sched_switch trace | head -3
```

**Sample output:**

```text
3611
   stress-ng-cpu-12230   [001] d..2. 15402.110233: sched_switch: prev_comm=stress-ng-cpu prev_pid=12230 prev_prio=120 prev_state=R ==> next_comm=stress-ng-cpu next_pid=12233 next_prio=120
   stress-ng-cpu-12233   [001] d..2. 15402.111498: sched_switch: prev_comm=stress-ng-cpu prev_pid=12233 prev_prio=120 prev_state=R ==> next_comm=stress-ng-cpu next_pid=12231 next_prio=120
   stress-ng-cpu-12231   [001] d..2. 15402.114121: sched_switch: prev_comm=stress-ng-cpu prev_pid=12231 prev_prio=120 prev_state=R ==> next_comm=stress-ng-cpu next_pid=12230 next_prio=120
```

**How to read the output:**

- 3,611 switches in 2 seconds, only for `stress-ng-cpu`.
- `prev_state=R`: the task was still runnable when it left the CPU (Central Processing Unit). It was **preempted**: an involuntary switch.
- If `prev_state` is `S` (sleeping) or `D` (uninterruptible sleep, usually waiting for the disk), the task went to sleep by itself: a voluntary switch.
- `prev_prio=120` is the kernel priority for nice 0.

---

#### Step 4: Remove the filter

```bash
echo 0 > events/sched/sched_switch/filter
```

Writing `0` to a `filter` file removes the filter.

---

#### Step 5 (optional): Trace everything one PID does

Instead of a field filter, you can trace all events of one process:

```bash
echo 12230 > set_event_pid
```

Use a real PID (Process ID) from your output. Clear it when you finish:

```bash
echo > set_event_pid
```

---

#### Cleanup

In the second terminal: `pkill stress-ng`

---

### Lab 10.4: Trace capture with trace-cmd

#### What you will learn

Writing to tracefs files by hand is slow. `trace-cmd` is a command-line front end to ftrace. It enables events, runs a command, saves the trace to a file, and resets everything after. In this lab you will also write your own **markers** into the trace, to line up an application's steps with kernel events.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`. All commands in this lab run in this root shell unless the step says otherwise.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `trace_marker` | A file in tracefs. Any text written to it appears in the trace as a `tracing_mark_write` event, on the same timeline as kernel events. |
| `sched_wakeup` | An event that fires when a sleeping task becomes runnable again. |

---

#### Step 1: Record a command with markers

```bash
cd /root
trace-cmd record -e sched_switch -e sched_wakeup -e sched_process_exec -o /root/lab104.dat \
  bash -c 'echo "app: step 1" > /sys/kernel/tracing/trace_marker; sleep 0.2; ls / >/dev/null; echo "app: step 2" > /sys/kernel/tracing/trace_marker'
```

| Part | Meaning |
|------|---------|
| `trace-cmd record` | Record a trace. |
| `-e sched_switch -e sched_wakeup -e sched_process_exec` | Enable these three events. |
| `-o /root/lab104.dat` | Save the trace in this file. |
| `bash -c '...'` | The command to trace. When it finishes, recording stops. |
| `echo "app: step 1" > .../trace_marker` | Write a marker into the trace. |
| `sleep 0.2; ls /` | Sleep 200 ms (milliseconds), then run `ls`. |

**Sample output:**

```text
CPU0 data recorded at offset=0x6a1000
    12.288 KB written
...
```

---

#### Step 2: Print the trace

```bash
trace-cmd report -i /root/lab104.dat 2>/dev/null | grep -E 'tracing_mark|exec|sleep' | head -12
```

| Part | Meaning |
|------|---------|
| `trace-cmd report -i FILE` | Print the trace file as text. |
| `2>/dev/null` | Hide warnings. |
| `grep -E 'tracing_mark\|exec\|sleep'` | Keep the markers, the exec events and the lines about `sleep`. |

**Sample output:**

```text
            bash-12401 [002] 15610.199820: sched_process_exec:   filename=/usr/bin/bash pid=12401 old_pid=12401
            bash-12401 [002] 15610.200114: print:                tracing_mark_write: app: step 1
           sleep-12402 [000] 15610.201201: sched_process_exec:   filename=/usr/bin/sleep pid=12402 old_pid=12402
           sleep-12402 [000] 15610.201388: sched_switch:         sleep:12402 [120] S ==> swapper/0:0 [120]
          <idle>-0     [000] 15610.401502: sched_wakeup:         sleep:12402 [120] CPU:000
          <idle>-0     [000] 15610.401524: sched_switch:         swapper/0:0 [120] R ==> sleep:12402 [120]
           sleep-12402 [000] 15610.401671: sched_switch:         sleep:12402 [120] Z ==> swapper/0:0 [120]
              ls-12403 [001] 15610.402480: sched_process_exec:   filename=/usr/bin/ls pid=12403 old_pid=12403
            bash-12401 [002] 15610.403710: print:                tracing_mark_write: app: step 2
```

---

#### Step 3: Read the trace

| Time | Event | Meaning |
|------|-------|---------|
| 15610.199820 | `sched_process_exec ... bash` | `trace-cmd` starts your `bash -c` command. |
| 15610.200114 | `print: tracing_mark_write: app: step 1` | Your first marker. Markers are `print` events. |
| 15610.201201 | `sched_process_exec ... sleep` | `sleep` starts. |
| 15610.201388 | `sched_switch: sleep:12402 [120] S ==> swapper/0:0` | `sleep` leaves the CPU (Central Processing Unit) in state `S` (sleeping). The CPU (Central Processing Unit) becomes idle (`swapper` is the idle task). |
| 15610.401502 | `sched_wakeup: sleep:12402` | `sleep` is woken up: 15610.401502 - 15610.201388 = **200.1 ms (milliseconds) later**, as asked. |
| 15610.401524 | `sched_switch: swapper/0:0 [120] R ==> sleep:12402` | `sleep` gets the CPU (Central Processing Unit) back. |
| 15610.401671 | `sched_switch: sleep:12402 [120] Z ==> swapper/0:0` | `sleep` ends. `Z` means the process has exited. |
| 15610.402480 | `sched_process_exec ... ls` | `ls` starts. |
| 15610.403710 | `print: tracing_mark_write: app: step 2` | Your second marker. |

The markers are on the **same timeline** as the kernel events. This is how you correlate an application's own view (for example "request 42 started") with what the kernel did at that moment.

---

#### Useful trace-cmd options

| Option | Meaning |
|--------|---------|
| `-P PID` | Trace a process that is already running. |
| `-b 8192` | Set the buffer to 8 MB for each CPU (Central Processing Unit). |
| `-e 'block:*'` | Enable all events of one subsystem. |
| `trace-cmd stream ...` | Print events live instead of saving to a file. |
| `trace-cmd reset` | Turn off all tracing and clear all settings. |

Keep `/root/lab104.dat`. You need it in Lab 10.5.

---

### Lab 10.5: Interpreting a trace

#### What you will learn

A trace is a long list of events. To use it as evidence, you turn events into **numbers**: how long a task slept, how long it waited for a CPU (Central Processing Unit), how often an event happened. In this lab you will calculate one duration from the Lab 10.4 trace, and get a summary of the trace file.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`. All commands in this lab run in this root shell unless the step says otherwise.
- You finished Lab 10.4, so `/root/lab104.dat` exists.
- Time needed: 10 minutes.

---

#### Step 1: Calculate how long `sleep` slept

```bash
trace-cmd report -i /root/lab104.dat 2>/dev/null | awk '
  { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+:$/) { t = $i + 0; break } }
  /sched_switch:/ && $1 ~ /^sleep-/ && / S ==> / { t1 = t }
  /sched_wakeup:/ && /sleep:/ { printf "sleep slept for %.1f ms\n", (t - t1) * 1000 }'
```

**What the `awk` program does:**

| Part | Meaning |
|------|---------|
| `for (i = 1; ...) if ($i ~ /^[0-9]+\.[0-9]+:$/)` | On every line, find the time stamp: the field that looks like `15610.201388:`. Save it in `t`. I search for it because some thread names contain spaces, for example `KMS thread`. Then the time stamp is not always field 3. |
| `/sched_switch:/ && $1 ~ /^sleep-/ && / S ==> /` | On the `sched_switch` line where `sleep` leaves the CPU (Central Processing Unit) in state `S` (sleeping), save the time in `t1`. |
| `/sched_wakeup:/ && /sleep:/` | On the `sched_wakeup` line for `sleep`: |
| `printf ... (t - t1) * 1000` | Subtract the two times and print the result in milliseconds. |

**Sample output:**

```text
sleep slept for 200.1 ms
```

---

#### Step 2: Get a summary of the trace file

```bash
trace-cmd report -i /root/lab104.dat --stat 2>/dev/null | head -12
```

`--stat` prints statistics about the recording: for each CPU (Central Processing Unit), how many events were recorded, and how many were lost (overrun). If events were lost, record again with a larger buffer (`-b`).

---

#### The method

Use the same method for every trace question:

1. Find the **start event** and the **end event** for the same task.
2. **Subtract** the time stamps.
3. Ask what the task was doing in between:
   - State `R` (running or ready to run): it waited for a CPU (Central Processing Unit).
   - State `S` (sleeping): it slept, waiting for an event (timer, network, lock).
   - State `D` (uninterruptible sleep, usually waiting for the disk): it waited for I/O (Input/Output).
4. Look at which events **from other tasks** happened in that time window.

---

#### Cleanup

```bash
trace-cmd reset
```

---

## Module 11: Scheduler and System Behaviour

### Module 11 theory

#### Context switches

- Every context switch is recorded by the `sched:sched_switch` event.
- Its `prev_state` field tells you why the old task left the CPU (Central Processing Unit):

| `prev_state` | Meaning |
|--------------|---------|
| `R` or `R+` | The task was still runnable. The scheduler took the CPU (Central Processing Unit) away (involuntary switch, also called **preemption**). |
| `S` | The task went to sleep to wait for an event (voluntary switch). |
| `D` | The task waits in uninterruptible sleep, usually for disk I/O (Input/Output). |

- Counting `sched_switch` events per task, together with `prev_state`, tells you whether a task loses time because it waits for something or because other tasks take its CPU (Central Processing Unit).
- A kernel **histogram trigger** (`hist`) can do this counting inside the kernel, with no large trace file.

#### Scheduler latency

- **Scheduler latency** (also called wakeup latency or run queue latency) is the time from when a task becomes ready to run until it runs on a CPU (Central Processing Unit).

```text
sched_wakeup (task is ready)  --->  wait in the run queue  --->  sched_switch (task gets the CPU)
```

- On a quiet system this is a few microseconds.
- When CPUs (Central Processing Units) are saturated, it can be many milliseconds, and it adds directly to request time.
- Tasks with `SCHED_FIFO` priority, or a task pinned to a busy CPU (Central Processing Unit), can make it worse for others.

#### Interrupts

- A **hardware interrupt** (IRQ) is a signal from a device to the CPU (Central Processing Unit): "I need attention".
- Examples: a network card received packets, a disk finished a request, a timer expired.
- The CPU (Central Processing Unit) stops what it is doing and runs the **interrupt handler**, a short piece of kernel code.
- `/proc/interrupts` shows how many interrupts each CPU (Central Processing Unit) handled, for each device.
- If one CPU (Central Processing Unit) handles almost all interrupts of a busy network card, that CPU (Central Processing Unit) can become a bottleneck while the others are idle.

#### Soft interrupts

- The hardware interrupt handler must be very short, so it leaves the larger work for later.
- That later work is a **soft interrupt** (softirq).
- It runs soon after the hardware interrupt, still in the kernel.

| Softirq | Work |
|---------|------|
| `NET_RX`, `NET_TX` | Processing received and sent network packets. |
| `TIMER`, `HRTIMER` | Timers. |
| `BLOCK` | Completing disk requests. |
| `RCU` | A kernel memory clean-up mechanism. |
| `SCHED` | Scheduler balancing between CPUs (Central Processing Units). |

- `/proc/softirqs` shows counts per CPU (Central Processing Unit).
- When there is too much softirq work, the kernel moves it to the `ksoftirqd/N` threads.
- High `%soft` in `mpstat` and busy `ksoftirqd` threads usually point to heavy network traffic.

#### System calls

- A **system call** (syscall) is how a program asks the kernel to do something: open a file (`openat`), read (`read`), write (`write`), wait for events (`epoll_wait`), allocate memory (`mmap`), and so on.
- During a system call, the CPU (Central Processing Unit) runs kernel code.
- That time is counted as `%sys`.

| Tool | Use | Overhead |
|------|-----|----------|
| `strace -c -p PID` | Count system calls and their time for one process. | High: it slows the process a lot. Use for short periods. |
| `raw_syscalls:sys_enter` / `sys_exit` events with ftrace | Count or time system calls across the system. | Low. |
| `perf trace` | `strace`-like output with lower overhead. | Medium. |

- A process that makes a very large number of small system calls (for example `read()` of 1 byte at a time) spends its time switching between user mode and kernel mode.

---

**Tools used in this module**

| Tool                                               | What it is                                             | Use it when                                                                                                |
|----------------------------------------------------|--------------------------------------------------------|------------------------------------------------------------------------------------------------------------|
| Histogram triggers (`hist:` on an event)           | Aggregation done inside the kernel for any trace event | You want counts or totals per task, CPU (Central Processing Unit) or value with low overhead                                         |
| `trace-cmd` with `sched_wakeup` and `sched_switch` | Records when tasks are woken and when they get a CPU (Central Processing Unit)   | You need scheduler latency per task                                                                        |
| `mpstat -I`, `/proc/interrupts`, `/proc/softirqs`  | Interrupt and softirq rates per CPU (Central Processing Unit)                    | One CPU (Central Processing Unit) shows high `%irq` or `%soft`                                                                       |
| `strace -c`                                        | Counts system calls by tracing a process               | You want a quick syscall summary in a test. Its overhead is high, so avoid it on busy production processes |
| `iperf3`, `dd`                                     | Load generators for network and disk                   | You need interrupts or syscalls to look at                                                                 |

### Lab 11.1: Context switches with a kernel histogram

#### What you will learn

In Lab 10.3 you wrote every context switch into the buffer, then counted them. A **histogram trigger** counts events **inside the kernel** instead, and stores only the totals. This has much lower overhead. In this lab you will count context switches by task name and state.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- A second terminal as `jegan`, with a CPU (Central Processing Unit) load running:

```bash
stress-ng --cpu $(( $(nproc) * 3 / 2 )) --timeout 300s &
```

  This is the same load as in Lab 10.3, Step 1: 6 workers on the 4-CPU lab VM (Virtual Machine), 36 on my 24-CPU laptop. "What the numbers mean" in Lab 10.3 explains the numbers.

- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Trigger | An action attached to an event. It runs each time the event fires. |
| Histogram (`hist`) | A trigger that groups events by key fields and keeps a count or sum for each group. |
| `hitcount` | The number of times the event fired for that key. |

---

#### Step 1: Attach a histogram trigger to `sched_switch`

```bash
echo 'hist:keys=prev_comm,prev_state:vals=hitcount:sort=hitcount.descending' > events/sched/sched_switch/trigger
```

| Part | Meaning |
|------|---------|
| `hist:` | Create a histogram. |
| `keys=prev_comm,prev_state` | One row for each combination of task name and state. |
| `vals=hitcount` | Count the events. |
| `sort=hitcount.descending` | Sort by the count, highest first. |

---

#### Step 2: Wait, then read the histogram

```bash
sleep 5
head -20 events/sched/sched_switch/hist
```

**Sample output:**

```text
# event histogram
#
# trigger info: hist:keys=prev_comm,prev_state:vals=hitcount:sort=hitcount.descending:size=2048 [active]
#

{ prev_comm: stress-ng-cpu   , prev_state:          0 } hitcount:       8811
{ prev_comm: swapper/2       , prev_state:          0 } hitcount:       1204
{ prev_comm: gnome-shell     , prev_state:          1 } hitcount:        611
{ prev_comm: kworker/u16:2   , prev_state:        128 } hitcount:        402
{ prev_comm: Xwayland        , prev_state:          1 } hitcount:        210
{ prev_comm: jbd2/sda2-8     , prev_state:          2 } hitcount:         18

Totals:
    Hits: 11891
    Entries: 41
    Dropped: 0
```

**How to read the output:** here `prev_state` is a number.

| `prev_state` | Letter | Meaning |
|----------------|--------|---------|
| 0 | `R` (running or ready to run) | Preempted while runnable: involuntary switch. |
| 1 | `S` (sleeping) | Went to sleep (interruptible): voluntary switch. |
| 2 | `D` | Went to uninterruptible sleep, usually I/O (Input/Output). |
| 128 | `I` | Idle kernel thread. |

- In 5 seconds, `stress-ng-cpu` was preempted 8,811 times. This shows **CPU (Central Processing Unit) contention**.
- `jbd2` (the ext4 journal thread) went to state `D` (uninterruptible sleep, usually waiting for the disk) 18 times while it wrote to disk.
- `Dropped: 0` means no events were lost.

---

#### Step 3: Remove the trigger

```bash
echo '!hist:keys=prev_comm,prev_state:vals=hitcount:sort=hitcount.descending' > events/sched/sched_switch/trigger
```

The same text with `!` in front removes the trigger.

Keep the `stress-ng` load for Lab 11.2, or stop it with `pkill stress-ng` in the user terminal.

---

### Lab 11.2: Scheduler latency

#### What you will learn

**Scheduler latency** (also called wake-up latency or run queue latency) is the time between a task being **woken up** and it **getting a CPU (Central Processing Unit)**. In this lab you will measure it from a trace, first on an idle VM (Virtual Machine), then on an overloaded VM (Virtual Machine).

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- A second terminal as `jegan`.
- Time needed: 15 minutes.

---

#### Step 1: Make sure the VM is idle (user terminal)

```bash
pkill stress-ng
```

---

#### Step 2: Record wake-up and switch events (root shell)

```bash
cd /root
trace-cmd record -e sched_wakeup -e sched_switch -o /root/lab112.dat sleep 3 > /dev/null
```

This records the two events for 3 seconds, for all tasks.

---

#### Step 3: Calculate the latency

```bash
trace-cmd report -i /root/lab112.dat 2>/dev/null | awk '
  { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+:$/) { t = $i + 0; break } }
  /sched_wakeup:/ { n = split($0, f, ":"); p = f[n-1]; sub(/ .*/, "", p); w[p] = t }
  /sched_switch:/ { n = split($0, f, ":"); p = f[n];   sub(/ .*/, "", p)
                    if (p in w) { d = (t - w[p]) * 1e6; s += d; c++; if (d > m) m = d; delete w[p] } }
  END { if (c) printf "wakeups=%d avg=%.0f us max=%.0f us\n", c, s/c, m }'
```

**What the `awk` program does:**

| Part | Meaning |
|------|---------|
| `for (i = 1; ...) if ($i ~ /^[0-9]+\.[0-9]+:$/)` | Find the time stamp on the line and save it in `t`. I search for it because some thread names contain spaces, for example `KMS thread`. Then the time stamp is not always field 3. |
| `/sched_wakeup:/ { ... w[p] = t }` | For each wake-up, save the time, using the PID (Process ID) of the woken task. The line ends with `name:PID [prio] CPU:003`, so the PID (Process ID) is the text after the second-to-last `:`. |
| `/sched_switch:/ { ... p = f[n] ... }` | For each switch, find the PID (Process ID) of the task that **gets** the CPU (Central Processing Unit). The line ends with `name:PID [prio]`, so the PID (Process ID) is the text after the last `:`. |
| `if (p in w) { d = ... }` | If that task was woken earlier, the difference is its scheduler latency, in microseconds. Add it to the sum (`s`), count it (`c`), and keep the maximum (`m`). |
| `END { printf ... }` | Print the number of wake-ups, the average and the maximum. |

**Sample output (idle VM (Virtual Machine)):**

```text
wakeups=2210 avg=21 us max=310 us
```

---

#### Step 4: Repeat on an overloaded VM

In the **user terminal**:

```bash
stress-ng --cpu $(( $(nproc) * 3 )) --timeout 60s &
```

**What the numbers mean:**

| Number | 4-CPU lab VM (Virtual Machine) | 24-CPU laptop | Meaning |
|--------|------|------|---------|
| `$(( $(nproc) * 3 ))` | 4 x 3 = 12 | 24 x 3 = 72 | 3 workers for each CPU (Central Processing Unit). |
| Share of a CPU (Central Processing Unit) for each worker | 4 / 12 = about 33% | 24 / 72 = about 33% | Each worker runs about one third of the time and waits the rest. |
| Tasks in front of a task that wakes up | about 2 | about 2 | A task that wakes up must wait until the tasks in front of it on that CPU (Central Processing Unit) have had their turn. |

**What you will see:**

- Scheduler latency (the time from wake-up until the task runs on a CPU (Central Processing Unit)) grows from a few microseconds on an idle system to several milliseconds.
- `vmstat 1`: column `r` (runnable tasks) is about 12 on the lab VM (Virtual Machine), 72 on my laptop.
- The load average climbs toward 12 (lab VM (Virtual Machine)) or 72 (laptop) if the load runs long enough.
- The `sleep` process in the trace still wakes up on time, but it gets the CPU (Central Processing Unit) later. That gap is the scheduler latency.

**With a fixed number instead:** with `--cpu 12` on my 24-CPU laptop, there are 12 workers and 12 idle CPUs (Central Processing Units). A task that wakes up finds a free CPU (Central Processing Unit) at once. The scheduler latency stays at a few microseconds, the same as on an idle system, so the lab shows no difference.

In the **root shell**, run Steps 2 and 3 again.

**Sample output (lab VM (Virtual Machine): 12 workers on 4 CPUs (Central Processing Units)):**

```text
wakeups=3954 avg=260 us max=6900 us
```

Your numbers will be different. Compare your two runs: the average grows about 10 times, and the maximum grows from under 1 ms (millisecond) to several ms (milliseconds).

---

#### Step 5: Compare

| | Idle | 3 times oversubscribed |
|-|------|------------------------|
| Average latency | 21 us (microseconds) | 260 us (microseconds) (0.26 ms (milliseconds)) |
| Maximum latency | 310 us (microseconds) | 6,900 us (microseconds) (6.9 ms (milliseconds)) |

**Effect on a request:** a request that wakes up 20 times (for network reads, lock waits) gets about 20 x 0.26 ms (milliseconds) = 5.2 ms (milliseconds) extra delay. One unlucky wake-up alone can add 6.9 ms (milliseconds).

This is the same run queue wait you saw in `/proc/PID/schedstat` on Day 1, now measured for each event. On Day 4, `perf sched latency` prints the same numbers for each task.

---

#### Cleanup

In the user terminal:

```bash
pkill stress-ng
```

---

### Lab 11.3: Interrupts and soft interrupts

#### What you will learn

- A **hardware interrupt** (IRQ) is a signal from a device, for example a network card, that makes a CPU (Central Processing Unit) stop and handle an event.
- A **soft interrupt** (softirq) is the follow-up work that the kernel does a little later, for example processing received network packets.

In this lab you will create network load, and see which CPUs (Central Processing Units) handle the interrupts and softirqs.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- A second terminal as `jegan`.
- The Day 2 test network is up. If not, in the user terminal: `sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh up`
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| IRQ (Interrupt Request) affinity | The list of CPUs (Central Processing Units) allowed to handle one interrupt. Set in `/proc/irq/<n>/smp_affinity_list`. |
| Receive-side scaling (RSS) | A network card feature that spreads received packets over several queues, each handled by a different CPU (Central Processing Unit). |
| Vector | The number of a softirq type, for example 3 = `NET_RX`. |

---

#### Step 1: Create network load (user terminal)

```bash
iperf3 -c 10.10.0.2 -t 30 -P 4 > /dev/null &
```

`-P 4` opens 4 parallel connections. The test runs for 30 seconds. Do Steps 2 to 4 during this time.

---

#### Step 2: Interrupts and softirqs per CPU (user terminal)

```bash
mpstat -I SUM -P ALL 2 1 | tail -6
mpstat -I SCPU -P ALL 2 1 | grep Average | head -6
```

| Part | Meaning |
|------|---------|
| `-I SUM` | Total hardware interrupts per second, for each CPU (Central Processing Unit). |
| `-I SCPU` | Softirqs per second, by type, for each CPU (Central Processing Unit). |

**Sample output (`-I SCPU`):**

```text
Average:     CPU      HI/s    TIMER/s   NET_TX/s   NET_RX/s    BLOCK/s IRQ_POLL/s  TASKLET/s    SCHED/s  HRTIMER/s      RCU/s
Average:       0      0.00     250.10       2.00   41022.50       0.50       0.00       0.00     411.20       0.00     380.10
Average:       1      0.00     248.80       0.00   38810.10       0.00       0.00       0.00     398.00       0.00     355.40
Average:       2      0.00     251.00       1.00   40107.70       0.00       0.00       0.00     402.50       0.00     368.20
Average:       3      0.00     249.60       0.50   39552.30       1.00       0.00       0.00     390.10       0.00     360.00
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `HI/s` | High-priority tasklets per second. |
| `TIMER/s` | Timer soft interrupts per second. |
| `NET_TX/s` | Network send soft interrupts per second. |
| `NET_RX/s` | Network receive soft interrupts per second. |
| `BLOCK/s` | Block I/O (Input/Output) completion soft interrupts per second. |
| `IRQ_POLL/s` | I/O (Input/Output) polling soft interrupts per second. |
| `TASKLET/s` | Tasklet soft interrupts per second. |
| `SCHED/s` | Scheduler balancing soft interrupts per second. |
| `HRTIMER/s` | High-resolution timer soft interrupts per second. |
| `RCU/s` | RCU (Read-Copy-Update) soft interrupts per second. |

**How to read the output:** `NET_RX/s` (network receive) is about 40,000 per second on **each** CPU (Central Processing Unit). The work is spread evenly. `TIMER/s` is about 250 per CPU (Central Processing Unit): the kernel timer tick.

---

#### Step 3: Count softirqs inside the kernel (root shell)

```bash
echo 'hist:keys=common_cpu,vec:vals=hitcount:sort=common_cpu' > events/irq/softirq_entry/trigger
sleep 3; grep -v '^#' events/irq/softirq_entry/hist | head -12
```

| Part | Meaning |
|------|---------|
| `events/irq/softirq_entry` | The event that fires when a softirq starts. |
| `keys=common_cpu,vec` | One row for each CPU (Central Processing Unit) and softirq type. |
| `grep -v '^#'` | Hide the comment lines. |

**Sample output:**

```text
{ common_cpu:          0, vec:          1 } hitcount:        751
{ common_cpu:          0, vec:          3 } hitcount:     123110
{ common_cpu:          0, vec:          7 } hitcount:       1230
{ common_cpu:          0, vec:          9 } hitcount:       1144
{ common_cpu:          1, vec:          3 } hitcount:     116404
...
```

**Softirq vector numbers:**

| `vec` | Type |
|---------|------|
| 1 | TIMER |
| 2 | NET_TX (network send) |
| 3 | NET_RX (network receive) |
| 4 | BLOCK (disk requests finished) |
| 6 | TASKLET |
| 7 | SCHED |
| 8 | HRTIMER |
| 9 | RCU |

During the `iperf3` test, `NET_RX` (vector 3) is by far the largest.

---

#### Step 4: Remove the trigger (root shell)

```bash
echo '!hist:keys=common_cpu,vec:vals=hitcount:sort=common_cpu' > events/irq/softirq_entry/trigger
```

---

#### What to check on real servers

Network card interrupts and `NET_RX` work should be **spread over several CPUs (Central Processing Units)**. If `mpstat` shows **one CPU (Central Processing Unit) at 100% `%soft`** while the others are idle, check:

- Receive-side scaling on the network card (`ethtool -l <interface>` shows the number of queues).
- IRQ (Interrupt Request) affinity: `cat /proc/irq/<n>/smp_affinity_list`. Find the IRQ (Interrupt Request) numbers of the card in `/proc/interrupts`.

---

### Lab 11.4: System calls

#### What you will learn

You will count the system calls of a process in two ways:

1. With `strace -c`: easy, but with **high overhead**.
2. With a kernel histogram: **low overhead**.

You will see how much `strace` slows the process down.

#### Before you begin

- Tracing needs root. Open a root shell and go to the tracing folder:

```bash
sudo -s
cd /sys/kernel/tracing
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- A second terminal as `jegan`.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| `raw_syscalls:sys_enter` | A kernel event that fires at the start of **every** system call. Its field `id` is the system call number. |
| Overhead | Extra work caused by the measuring tool itself, which slows down the thing you measure. |

---

#### Step 1: Count system calls with strace (user terminal)

```bash
sudo -v
dd if=/dev/zero of=/dev/null bs=512 count=200000000 &
sudo timeout -s INT 3 strace -c -p $!
```

| Part | Meaning |
|------|---------|
| `sudo -v` | Ask for your password now. Then the `sudo` in the last line does not stop to ask for it, and `strace` attaches to `dd` at once. |
| `dd ... bs=512 count=200000000` | Copy 512 bytes at a time, 200 million times. Each copy is one `read` and one `write` system call. Without `strace`, `dd` finishes 2 million copies in less than 1 second. With 200 million, it runs long enough for `strace` to attach. |
| `strace -c` | Count system calls and their time, and print a table at the end. |
| `-p $!` | Attach to the `dd` process that just started. |
| `sudo` | Needed on Ubuntu to attach to a process that `strace` did not start. |
| `timeout -s INT 3` | Stop `strace` after 3 seconds with the `INT` signal (like `Ctrl+C`), so it prints its table. |

**Sample output:**

```text
% time     seconds  usecs/call     calls    errors syscall
------ ----------- ----------- --------- --------- ----------------
 51.22    1.410021           9    151230           write
 48.78    1.342901           8    151231           read
------ ----------- ----------- --------- --------- ----------------
100.00    2.752922           9    302461           total
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `% time` | Share of total system call time. |
| `seconds` | Total time in this system call. |
| `usecs/call` | Average microseconds per call. |
| `calls` | Number of calls. |
| `errors` | Number of calls that returned an error. |
| `syscall` | System call name. |

In 3 seconds, `dd` made about 302,000 system calls: about **100,000 per second**.

---

#### Step 2: Start dd again (user terminal)

```bash
pkill dd; dd if=/dev/zero of=/dev/null bs=512 count=200000000 &
```

`pkill dd` stops the `dd` from Step 1. The new `dd` runs without `strace`, long enough for Step 3.

---

#### Step 3: Count system calls with a kernel histogram (root shell)

```bash
echo 'hist:keys=common_pid.execname,id.syscall:vals=hitcount:sort=hitcount.descending' > events/raw_syscalls/sys_enter/trigger
sleep 3; grep -v '^#' events/raw_syscalls/sys_enter/hist | head -6
echo '!hist:keys=common_pid.execname,id.syscall:vals=hitcount:sort=hitcount.descending' > events/raw_syscalls/sys_enter/trigger
```

| Part | Meaning |
|------|---------|
| `common_pid.execname` | Key by PID (Process ID), and show the program name next to it. |
| `id.syscall` | Key by system call number, and show the system call name. |
| Last line with `!` | Remove the trigger. |

**Sample output:**

```text
{ common_pid: dd              [     12910], id: sys_read            [  0] } hitcount:    1288114
{ common_pid: dd              [     12910], id: sys_write           [  1] } hitcount:    1288113
{ common_pid: gnome-shell     [      1855], id: sys_poll            [  7] } hitcount:       1120
{ common_pid: gnome-shell     [      1855], id: sys_recvmsg         [ 47] } hitcount:        903
```

In 3 seconds, `dd` made about 2.58 million system calls: about **860,000 per second** (430,000 reads and 430,000 writes).

---

#### Step 4: Compare

| Method | System calls per second by `dd` |
|--------|-----------------------------------|
| With `strace` attached | about 100,000 |
| With the kernel histogram | about 860,000 |

`strace` stops the process at **every** system call. It can slow a busy process by 4 times or more.

- **On production:** use tracepoints and histograms.
- **Use `strace`** for a quick look at a quiet process, or in a lab.

---

#### Cleanup

In the user terminal:

```bash
pkill dd
```

In the root shell:

```bash
trace-cmd reset
```

---

## Module 12: Latency Investigation

### Module 12 theory

#### Function tracing

- The `function` tracer records every call to a kernel function, with the caller.
- The kernel has tens of thousands of functions, so you must limit it:

| File | Purpose |
|------|---------|
| `available_filter_functions` | Functions that can be traced. |
| `set_ftrace_filter` | Trace only these functions. Wildcards work: `vfs_*`. |
| `set_ftrace_notrace` | Never trace these functions. |
| `set_ftrace_pid` | Trace only this process. |

- Function tracing answers "which kernel code paths does this task use?"

#### Function graph tracing

The `function_graph` tracer records the entry **and** the exit of each function, so it shows the call tree and the time spent in each function:

```text
 2)               |  vfs_read() {
 2)               |    ext4_file_read_iter() {
 2) + 15.210 us   |      filemap_read();
 2) + 16.880 us   |    }
 2) + 18.020 us   |  }
```

- The `+` and `!` signs mark long durations (`+` more than 10 microseconds, `!` more than 100 microseconds).
- Use `set_graph_function` to start the graph at one function, and `max_graph_depth` to limit the depth.
- Function graph tracing has higher overhead than events.
- Use it for short captures only.

#### Scheduler tracing

- A task that is slow but does not use much CPU (Central Processing Unit) spends its time **off-CPU**: sleeping, waiting for I/O (Input/Output), a lock, or a CPU (Central Processing Unit). Scheduler events show where:

| Time between | Means |
|--------------|-------|
| `sched_switch` (task leaves, state `S` or `D`) and `sched_wakeup` | The task was blocked: waiting for I/O (Input/Output), a lock, a timer. |
| `sched_wakeup` and `sched_switch` (task gets the CPU (Central Processing Unit)) | The task waited in the run queue for a CPU (Central Processing Unit). |

- Adding the off-CPU time of each kind gives you the full picture of where a slow request loses its time.

#### Block I/O tracing

Block events show each disk request with its timestamps:

| Event | Meaning |
|-------|---------|
| `block_bio_queue` | The request enters the block layer. |
| `block_rq_insert` | The request goes into the I/O (Input/Output) scheduler queue. |
| `block_rq_issue` | The request is sent to the device. |
| `block_rq_complete` | The device finished the request. |

- `issue` to `complete` is the device time.
- `queue` to `issue` is the time in the block layer.
- `blktrace` and `blkparse` show the same steps with letter codes (`Q` (queued), `G` (get request), `I` (inserted into the scheduler), `D` (dispatched to the device), `C` (completed)).

#### Correlating trace events with application symptoms

- A trace is only useful when you can match it to what the user saw. Practical ways:

- Use the same time base. Trace timestamps count seconds since boot. Run `date; cat /proc/uptime` once during the capture: the first number of `/proc/uptime` is the time since boot at that clock time, so you can convert trace times to clock times.
- Write a marker from the application or a script: `echo "request 42 start" > /sys/kernel/tracing/trace_marker`. The text appears in the trace at the exact time.
- Filter by the PID (Process ID) of the slow process, so the trace shows only its events.
- Compare a slow request with a fast request. The difference shows where the extra time goes.

---

**Tools used in this module**

| Tool                                          | What it is                                                             | Use it when                                                                              |
|-----------------------------------------------|------------------------------------------------------------------------|------------------------------------------------------------------------------------------|
| `function` tracer, `function_profile_enabled` | Records, or counts and times, every call to chosen kernel functions    | You want to know which kernel functions run, how often and how long they take on average |
| `function_graph` tracer                       | Shows the call tree under a kernel function with the time of each call | You know the slow function and want to see where its time goes                           |
| `sched_switch`, `sched_wakeup` events         | One event each time a task leaves or gets a CPU (Central Processing Unit), with its state        | You want to split off-CPU time into runnable (R), sleeping (S) and I/O (Input/Output) wait (D)          |
| `block_rq_issue`, `block_rq_complete` events  | One event when a request goes to the device and one when it completes  | You want the latency of every disk request                                               |
| `trace_marker`                                | Application-written lines in the trace                                 | You want to tie kernel events to individual slow requests                                |

### Lab 12.1: Function tracing and the function profiler

#### What you will learn

The `function` tracer records calls to kernel **functions** (not only fixed events). The **function profiler** counts calls and measures their time, without recording each call. In this lab you will use both, to see which kernel functions run, how often, and how long they take.

#### Before you begin

- Tracing needs root. Open a root shell:

```bash
sudo -s
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Kernel function | A function in the kernel code, for example `vfs_read`, which handles the `read` system call for every filesystem. |
| VFS | Virtual File System. The kernel layer that gives the same file interface for all filesystems. |
| Caller | The function that called this function. |

---

#### Step 1: Trace three kernel functions for one command

```bash
cd /root
trace-cmd record -p function -l 'vfs_read' -l 'vfs_write' -l 'vfs_open' -o /root/lab121.dat dd if=/etc/hostname of=/dev/null status=none
trace-cmd report -i /root/lab121.dat 2>/dev/null | grep -w dd | tail -5
```

| Part | Meaning |
|------|---------|
| `-p function` | Use the `function` tracer. |
| `-l 'vfs_read'` | Trace only this function. You can give `-l` more than once, and use wildcards: `-l 'ext4_*'`. |
| `dd if=/etc/hostname of=/dev/null status=none` | The command to trace. `dd` reads the file with `read()` and writes it with `write()`. I do not use `cat` here: the `cat` in Ubuntu 26.04 can copy with `splice()`, and then `vfs_read` and `vfs_write` do not appear. |
| `grep -w dd` | Keep only the lines of the `dd` process. |
| `tail -5` | Show the last 5 lines. The first lines are from loading the program libraries. The last lines are the file copy. |

**Sample output:**

```text
              dd-13011 [002] 16002.110201: function:             vfs_open <-- path_openat
              dd-13011 [002] 16002.110274: function:             vfs_open <-- path_openat
              dd-13011 [002] 16002.110388: function:             vfs_read <-- ksys_read
              dd-13011 [002] 16002.110421: function:             vfs_write <-- ksys_write
              dd-13011 [002] 16002.110433: function:             vfs_read <-- ksys_read
```

Each line shows the function, and after `<--` the function that called it. `dd` opened the input file (`/etc/hostname`) and the output file (`/dev/null`), read the input, wrote the content to the output, and read again to find the end of the file.

**Always use a filter.** Tracing every kernel function creates millions of events per second.

---

#### Step 2: Turn on the function profiler

```bash
cd /sys/kernel/tracing
echo 'vfs_read vfs_write vfs_fsync_range' > set_ftrace_filter
echo 1 > function_profile_enabled
sleep 5
echo 0 > function_profile_enabled
```

| Command | What it does |
|---------|--------------|
| `echo '...' > set_ftrace_filter` | Profile only these functions. |
| `echo 1 > function_profile_enabled` | Start counting and timing calls. |
| `sleep 5` | Collect for 5 seconds. Use the VM (Virtual Machine) normally during this time. |
| `echo 0 > function_profile_enabled` | Stop. |

---

#### Step 3: Read the profile

```bash
cat trace_stat/function* | sort -k2 -n -r | head -6
echo > set_ftrace_filter
```

| Part | Meaning |
|------|---------|
| `trace_stat/function*` | One result file for each CPU (`function0`, `function1`, ...). |
| `sort -k2 -n -r` | Sort by column 2 (hits), highest first. |
| `echo > set_ftrace_filter` | Clear the filter when you finish. |

**Sample output:**

```text
  vfs_read                              5120    8211.302 us     1.603 us        22.110 us
  vfs_write                             3044    6102.881 us     2.004 us        14.020 us
  vfs_fsync_range                         12    38811.42 us     3234.285 us     4120117 us
```

| Column | Meaning |
|--------|---------|
| 1 | Function name. |
| 2 | Hits: number of calls. |
| 3 | Total time in the function. |
| 4 | Average time per call. |
| 5 | Variance (how much the time changes from call to call). |

**How to read the output:** `vfs_fsync_range` ran only 12 times, but it used the most total time: 3.2 ms (milliseconds) per call. **Rare but slow calls like this cause intermittent latency.**

---

### Lab 12.2: Function graph tracing

#### What you will learn

The `function_graph` tracer shows the **call tree** under one kernel function, with the time of each call. Use it when you know which function is slow and want to see where its time goes.

#### Before you begin

- Tracing needs root. Open a root shell:

```bash
sudo -s
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- Time needed: 10 minutes.

---

#### Step 1: Record the call tree of one function

```bash
cd /root
trace-cmd record -p function_graph -g do_sys_openat2 --max-graph-depth 3 -o /root/lab122.dat cat /etc/hostname > /dev/null
```

| Part | Meaning |
|------|---------|
| `-p function_graph` | Use the function graph tracer. |
| `-g do_sys_openat2` | Show the tree under this function. `do_sys_openat2` is the kernel function that opens a file. |
| `--max-graph-depth 3` | Show only 3 levels of calls. |

---

#### Step 2: Print the tree

```bash
trace-cmd report -i /root/lab122.dat 2>/dev/null | grep -w cat | head -16
```

**Sample output:**

```text
             cat-13020 [001] 16010.220011: funcgraph_entry:                   |  do_sys_openat2() {
             cat-13020 [001] 16010.220012: funcgraph_entry:                   |    getname() {
             cat-13020 [001] 16010.220013: funcgraph_entry:        1.022 us   |      getname_flags();
             cat-13020 [001] 16010.220015: funcgraph_exit:         1.810 us   |    }
             cat-13020 [001] 16010.220016: funcgraph_entry:        0.301 us   |    get_unused_fd_flags();
             cat-13020 [001] 16010.220017: funcgraph_entry:                   |    do_filp_open() {
             cat-13020 [001] 16010.220018: funcgraph_entry:      + 21.430 us  |      path_openat();
             cat-13020 [001] 16010.220040: funcgraph_exit:       + 22.611 us  |    }
             cat-13020 [001] 16010.220041: funcgraph_entry:        0.250 us   |    fd_install();
             cat-13020 [001] 16010.220042: funcgraph_exit:       + 29.844 us  |  }
```

---

#### Step 3: Read the tree

| Rule | Example |
|------|---------|
| Indentation shows who calls whom. | `do_sys_openat2` calls `getname`, `get_unused_fd_flags`, `do_filp_open` and `fd_install`. |
| A function with no children prints its time on one line, ending with `;`. | `get_unused_fd_flags();` took 0.301 us (microseconds). |
| A function with children prints its time on the closing `}`. | `do_filp_open` took 22.611 us (microseconds). |

**Markers in front of the time:**

| Marker | Time is more than |
|--------|-------------------|
| `+` | 10 us (microseconds) |
| `!` | 100 us (microseconds) |
| `#` | 1 ms (milliseconds) |
| `*` | 10 ms (milliseconds) |
| `@` | 100 ms (milliseconds) |
| `$` | 1 s |

Search the report for `@` or `*` to find a slow path quickly.

**In the sample:** the whole open took 29.8 us (microseconds). `path_openat` (finding the file by its path) used 21.4 us (microseconds) of it.

**Tip:** start with a small `--max-graph-depth`. Go deeper only under the slow branch.

---

### Lab 12.3: Scheduler tracing: where did the process spend its time?

#### What you will learn

When a process is not on a CPU (Central Processing Unit), it is in one of three states:

| State | Meaning | Points to |
|-------|---------|-----------|
| `R` | Runnable: waits for a CPU (Central Processing Unit). | CPU (Central Processing Unit) contention |
| `S` | Sleeping: waits for an event (network, timer, another process). | Something else the process depends on |
| `D` | Uninterruptible: usually waits for I/O (Input/Output). | Storage or kernel locks |

In this lab you will write a small `awk` helper that splits a process's **off-CPU time** into these three states. You will use it again in the Day 3 investigation.

#### Before you begin

- Tracing needs root. Open a root shell:

```bash
sudo -s
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- A second terminal as `jegan`.
- Time needed: 15 minutes.

Files for this lab: [`offcpu.awk`](scripts/offcpu.awk). The steps below create the same file with `cat`, so you can use either.

---

#### Step 1: Create the helper (root shell)

```bash
cat > /root/offcpu.awk <<'EOF'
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
EOF
```

**What the helper does:**

| Line | Meaning |
|------|---------|
| `/sched_switch:/ { ... }` | Look only at `sched_switch` lines. |
| `for (i = 1; ...) if ($i ~ /^[0-9]+\.[0-9]+:$/)` | Find the time stamp on the line and save it in `ts`. I search for it because some thread names contain spaces, for example `KMS thread`. Then the time stamp is not always field 3. |
| `split($0, h, " ==> ")` | Cut the line in two at `==>`. `h[1]` ends with the task that leaves the CPU (Central Processing Unit): `name:PID [prio] state`. `h[2]` is the task that gets it: `name:PID [prio]`. |
| `prev = ...`, `state = ...`, `nxt = ...` | Take the text after the last `:` in each part. Its first word is the PID (Process ID). In `h[1]`, the third word is the state. |
| `if (prev == P) { off = ts; st = state }` | The process leaves the CPU (Central Processing Unit): save the time and its state (`R` (running or ready to run), `S` (sleeping) or `D` (uninterruptible sleep, usually waiting for the disk)). |
| `if (nxt == P && off) { ... }` | The process gets the CPU (Central Processing Unit) back: add the time it was away to the total for that state. |
| `END { ... }` | Print the count, total and average for each state. |

---

#### Step 2: Start a CPU load (user terminal)

```bash
stress-ng --cpu $(( $(nproc) * 2 )) --timeout 60s &
```

**What the numbers mean:**

| Number | 4-CPU lab VM (Virtual Machine) | 24-CPU laptop | Meaning |
|--------|------|------|---------|
| `$(( $(nproc) * 2 ))` | 4 x 2 = 8 | 24 x 2 = 48 | 2 workers for each CPU (Central Processing Unit). |
| Share of a CPU (Central Processing Unit) for each worker | 4 / 8 = 50% | 24 / 48 = 50% | Half of the workers always wait in the run queue. |

**What you will see:**

- `dd` in Step 3 waits in two ways: in state `D` (uninterruptible sleep, usually waiting for the disk) while its write goes to the disk, and in state `R` (running or ready to run) while it waits for a CPU (Central Processing Unit) after the write.
- `offcpu.awk` shows time for both `D` and `R`. The `R` time comes from this load.
- `vmstat 1`: column `r` (runnable tasks) is about 8 on the lab VM (Virtual Machine), 48 on my laptop.

**With a fixed number instead:** with `--cpu 8` on my 24-CPU laptop, there are 8 workers and 16 idle CPUs (Central Processing Units). `dd` finds a free CPU (Central Processing Unit) after each write, so the `R` time is close to 0. You see only the `D` time, and you cannot show that a process can wait for the disk and for a CPU (Central Processing Unit) in the same request.

---

#### Step 3: Trace a process that writes to disk and shares the CPUs (root shell)

```bash
cd /root
trace-cmd record -e sched_switch -o /root/lab123.dat bash -c \
  'for i in 1 2 3 4 5; do dd if=/dev/urandom of=/root/t.dat bs=1M count=64 oflag=direct status=none; sleep 0.2; done'
```

The command runs `dd` 5 times. Each `dd` reads 64 MB of random numbers from `/dev/urandom`, so it needs CPU (Central Processing Unit) time. It writes them with direct I/O (it waits for the disk: state `D` (uninterruptible sleep, usually waiting for the disk)). `dd` creates `/root/t.dat`, and Step 4 deletes it. Between them, `sleep 0.2` sleeps (state `S` (sleeping)). `stress-ng` keeps the CPUs (Central Processing Units) busy (state `R` (running or ready to run) for others).

---

#### Step 4: Run the helper on the first `dd` process

```bash
P=$(trace-cmd report -i /root/lab123.dat 2>/dev/null | grep -m1 -oE 'dd-[0-9]+' | cut -d- -f2)
echo $P
trace-cmd report -i /root/lab123.dat 2>/dev/null | awk -v P=$P -f /root/offcpu.awk
rm -f /root/t.dat
```

| Part | Meaning |
|------|---------|
| `grep -m1 -oE 'dd-[0-9]+'` | Find the first `dd-<PID>` in the report. `-o` prints only the match. |
| `cut -d- -f2` | Keep the part after `-`: the PID (Process ID). |
| `awk -v P=$P -f /root/offcpu.awk` | Run the helper with `P` set to that PID (Process ID). |

**Sample output:**

```text
state D   count     64  total     187.2 ms  avg     2.93 ms
state R   count     80  total      19.2 ms  avg     0.24 ms
```

**How to read the output:**

- `dd` was away 187 ms (milliseconds) after it left in state `D` (uninterruptible sleep, usually waiting for the disk): the direct writes. The helper adds the whole time away to the state the task had when it left the CPU (Central Processing Unit). So this time also has the wait for a free CPU (Central Processing Unit) after the disk finished.
- `dd` was preempted 80 times while it made random numbers, and waited 19 ms (milliseconds) in total for a CPU (Central Processing Unit) while `stress-ng` used them (`R` (running or ready to run)).
- Run Step 3 and Step 4 again after `pkill stress-ng`. The `R` line is gone or very small, and the `D` total is lower.
- `S` (sleeping) does not appear for `dd`, because `sleep` runs in its own separate processes.

**Three states, three different fixes:**

| State | Fix direction |
|-------|---------------|
| `D` | Storage or locks |
| `R` | CPU (Central Processing Unit) contention |
| `S` | The thing the process waits for: network, a timer, another process |

---

#### Cleanup

In the user terminal: `pkill stress-ng`

---

### Lab 12.4: Block I/O tracing

#### What you will learn

The kernel has an event when a disk request is **sent to the device** (`block_rq_issue`) and an event when it is **completed** (`block_rq_complete`). The time between them is the latency of that request. In this lab you will measure the latency of every request, and group them into a simple histogram.

#### Before you begin

- Tracing needs root. Open a root shell:

```bash
sudo -s
```

  `sudo -s` starts a shell as root. The prompt ends with `#` instead of `$`.
- Time needed: 10 minutes.

---

#### Step 1: Record block events while writing 256 MB

```bash
cd /root
trace-cmd record -e block_rq_issue -e block_rq_complete -o /root/lab124.dat \
  dd if=/dev/zero of=/root/blk.dat bs=1M count=256 oflag=direct status=none
```

`dd` writes 256 blocks of 1 MiB (mebibytes, 1,048,576 bytes) with direct I/O (Input/Output). Each block becomes one disk request.

---

#### Step 2: Look at one issue and one complete event

```bash
trace-cmd report -i /root/lab124.dat 2>/dev/null | grep -m2 -E 'block_rq_(issue|complete)'
```

**Sample output:**

```text
              dd-13410 [003] 16220.410201: block_rq_issue:       8,0 WS 1048576 () 52441088 + 2048 none,0,0 [dd]
          <idle>-0     [003] 16220.411622: block_rq_complete:    8,0 WS () 52441088 + 2048 none,0,0 [0]
```

| Field | Meaning |
|-------|---------|
| `8,0` | Device number (`sda`). |
| `WS` | Write (`W`) with sync (`S` (sleeping)). |
| `1048576` | Bytes in the request (1 MiB (mebibytes)). Only in the issue event. |
| `52441088 + 2048` | Start sector, and number of 512-byte sectors. This identifies the request. |
| `[dd]` / `[0]` | The task running when the event fired. |

The completion runs in **interrupt context**, often while the CPU (Central Processing Unit) is idle (`<idle>-0`). This is why you must trace the whole system, not only the `dd` process.

---

#### Step 3: Calculate the latency of every request

```bash
trace-cmd report -i /root/lab124.dat 2>/dev/null | awk '
  { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+:$/) { t = $i + 0; break }
    for (i = 1; i < NF; i++) if ($i == "()") { sec = $(i + 1); break } }
  /block_rq_issue:/    { s[sec] = t }
  /block_rq_complete:/ { if (sec in s) { d = (t - s[sec]) * 1000; n++; sum += d; if (d > m) m = d
                         b = (d < 1) ? "<1ms" : (d < 5) ? "1-5ms" : (d < 20) ? "5-20ms" : ">=20ms"; h[b]++; delete s[sec] } }
  END { printf "requests=%d avg=%.2f ms max=%.2f ms\n", n, sum/n, m; for (k in h) printf "  %-7s %d\n", k, h[k] }'
rm -f /root/blk.dat
```

**What the `awk` program does:**

| Part | Meaning |
|------|---------|
| `for (i = 1; ...) if ($i ~ /^[0-9]+\.[0-9]+:$/)` | Find the time stamp on the line and save it in `t`. I search for it because the completion often runs while another task is on the CPU (Central Processing Unit), and some task names contain spaces. Then the time stamp is not always field 3. |
| `if ($i == "()") { sec = $(i + 1) }` | The start sector is the field after `()`. Save it in `sec`. |
| `/block_rq_issue:/ { s[sec] = t }` | Save the issue time, using the start sector as the key. |
| `/block_rq_complete:/ { ... }` | Find the issue time for the same sector, calculate the latency in ms (milliseconds), and add it to the totals. |
| `b = (d < 1) ? "<1ms" : ...` | Put each latency into a group: under 1 ms (milliseconds), 1 to 5 ms (milliseconds), 5 to 20 ms (milliseconds), 20 ms (milliseconds) or more. |
| `END { ... }` | Print the count, average, maximum and the groups. |

**Sample output:**

```text
requests=256 avg=1.38 ms max=7.92 ms
  <1ms    41
  1-5ms   209
  5-20ms  6
```

**How to read the output:** 256 requests, average 1.38 ms (milliseconds), worst 7.92 ms (milliseconds). You may see a few more than 256 requests, for example 262. The extra requests are ext4 journal writes during the test. Most took 1 to 5 ms (milliseconds). 6 requests took 5 to 20 ms (milliseconds): these are the slow ones.

**Note:** issue to complete is **device service time**. It does not include time waiting in the I/O (Input/Output) scheduler queue before issue. The event `block_rq_insert` marks when a request enters that queue.

---

### Lab 12.5: Correlating trace events with application symptoms

#### What you will learn

Kernel events are only useful when you can link them to **one slow request**. In this lab you will learn the two ways to do this. You will use the first way in the Day 3 investigation.

#### Before you begin

- You finished Lab 10.4 (trace markers).
- Time needed: 10 minutes.

---

#### Method 1: The application writes trace markers

You saw this in Lab 10.4.

1. At the **start** of each request, the application writes a line to `/sys/kernel/tracing/trace_marker`, for example `req 42 start`.
2. At the **end** of the request, it writes `req 42 end`.
3. Every kernel event **between the two markers, on the same task**, belongs to that request.

Example in Python:

```python
with open('/sys/kernel/tracing/trace_marker', 'w') as m:
    m.write(f'req {n} start\n'); m.flush()
    # ... handle the request ...
    m.write(f'req {n} end\n'); m.flush()
```

Then, for a slow request, look at the events of that task between its two markers:

- `sched_switch` with state `R` (running or ready to run): it waited for a CPU (Central Processing Unit).
- `sched_switch` with state `S` (sleeping) or `D` (uninterruptible sleep, usually waiting for the disk): it slept or waited for I/O (Input/Output).
- `block_rq_issue` / `block_rq_complete`: disk requests at that time.

---

#### Method 2: Use system calls as markers

When you **cannot change** the application, use its system calls as markers. For a network server, on the server thread:

| System call event | Meaning |
|-------------------|---------|
| `syscalls:sys_enter_recvfrom` (or `read`, `recvmsg`) | The request comes in. |
| `syscalls:sys_enter_sendto` (or `write`, `sendmsg`) | The response goes out. |

The events between these two belong to one request.

Example:

```bash
sudo trace-cmd record -P <PID> -e syscalls:sys_enter_recvfrom -e syscalls:sys_enter_sendto -e sched_switch sleep 10
```

`-P <PID>` traces only that process.

#### Summary

| Can you change the application? | Use |
|---------------------------------|-----|
| Yes | `trace_marker` lines at the start and end of each request. |
| No | The receive and send system calls as start and end. |

---

## Day 3 Hands-on Investigation: Intermittent latency

### The scenario

A request-processing service usually answers in 2 to 3 ms (milliseconds), but its **p99 latency is over 100 ms (milliseconds)**. Dashboards show low CPU (Central Processing Unit), plenty of memory and a quiet disk. The developers say "the code does the same thing every time".

Your task: find where the delay happens, prove it with a trace, and recommend a fix.

### What you will learn

- Use kernel tracing to explain **rare** slow requests that averages and dashboards hide.
- Use trace markers to look inside one slow request.
- Prove the cause from the trace, then confirm it with an experiment.

### Before you begin

- You finished Lab 10.4 (trace markers) and Lab 12.3 (`/root/offcpu.awk` exists). Check with `sudo ls -l /root/offcpu.awk`. If it does not exist, copy it from the repository: `sudo cp ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3/scripts/offcpu.awk /root/`
- Set `DISK` in your terminal: `DISK=$(lsblk -dno NAME | grep -E '^(sd|vd|nvme)' | head -1)`
- You need **two terminals**.
- Time needed: 75 minutes.

Files for this investigation: [`latsvc.c`](scripts/latsvc.c). The steps below create the same file with `cat`, so you can use either.

**Terms used in this investigation**

| Term | Meaning |
|------|---------|
| p50, p90, p99 | Percentiles. p99 = 98 ms (milliseconds) means 99% of requests were faster than 98 ms (milliseconds), and 1% were slower. |
| `fsync()` | A system call that writes all changed data of a file to the disk and waits until it is safe. |
| Journal (ext4) | The ext4 filesystem writes changes to a journal first, so it can recover after a crash. `jbd2` is the kernel thread that commits the journal. |

---

### Part A: Setup (everyone)

#### Step A1: Create the service program

```bash
mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3 && cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3
cat > latsvc.c <<'EOF'
// latsvc.c: simulated request loop with intermittent latency
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static double now_ms(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}
static void mark(int fd, const char *s) { if (fd >= 0) write(fd, s, strlen(s)); }
static void work(void) {                     /* about 2 ms of CPU: tune LOOPS if needed */
    volatile unsigned long x = 0;
    for (long i = 0; i < 1500000; i++) x += i * i;
}
static void save_state(int n) {              /* the hidden part: a synchronous 32 MB flush */
    static char buf[1 << 20];
    memset(buf, n & 0xff, sizeof buf);
    int fd = open("journal.dat", O_WRONLY | O_CREAT | O_TRUNC, 0644);
    for (int i = 0; i < 32; i++) write(fd, buf, sizeof buf);
    fsync(fd);
    close(fd);
}
static int cmp(const void *a, const void *b) {
    double d = *(const double *)a - *(const double *)b; return (d > 0) - (d < 0);
}
int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    int every = getenv("SAVE_EVERY") ? atoi(getenv("SAVE_EVERY")) : 50;
    int tm = open("/sys/kernel/tracing/trace_marker", O_WRONLY);
    double *lat = malloc(n * sizeof *lat);
    char m[80]; int slow = 0;
    for (int i = 1; i <= n; i++) {
        snprintf(m, sizeof m, "req %d start\n", i); mark(tm, m);
        double t = now_ms();
        work();
        if (every > 0 && i % every == 0) save_state(i);
        lat[i - 1] = now_ms() - t;
        snprintf(m, sizeof m, "req %d end %.1f ms\n", i, lat[i - 1]); mark(tm, m);
        if (lat[i - 1] > 20) { printf("SLOW req %d: %.1f ms\n", i, lat[i - 1]); slow++; }
        usleep(50000);                     /* about 20 requests per second */
    }
    qsort(lat, n, sizeof *lat, cmp);
    printf("requests=%d p50=%.1fms p90=%.1fms p99=%.1fms max=%.1fms slow=%d\n",
           n, lat[n / 2], lat[n * 90 / 100], lat[n * 99 / 100], lat[n - 1], slow);
    return 0;
}
EOF
```

**What the program does:** it runs a loop of requests. For each request it:

1. Writes `req N start` to `trace_marker`.
2. Does about 2 ms (milliseconds) of CPU (Central Processing Unit) work.
3. Writes `req N end <time> ms` to `trace_marker`.
4. Prints a `SLOW` line if the request took more than 20 ms (milliseconds).
5. Sleeps 50 ms (about 20 requests per second).

At the end it prints p50, p90, p99 and the maximum.

**Do not read the function `save_state()` before the investigation.** Find out what it does from the evidence.

#### Step A2: Compile the program

```bash
gcc -O1 -g -o latsvc latsvc.c
```

| Part | Meaning |
|------|---------|
| `gcc` | The C compiler. |
| `-O1` | Basic optimisation. |
| `-g` | Add debug information. |
| `-o latsvc` | Name the program `latsvc`. |

The program writes to `trace_marker`, which needs root. So you run it with `sudo`.

---

### Part B: Investigation steps

#### Step 1: Reproduce and measure the distribution

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3
mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence
sudo ./latsvc 1000 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day3-latsvc.txt | tail -6
```

This runs 1,000 requests (about 55 seconds) and saves the output. `mkdir -p` creates the `evidence` folder if it does not exist.

**Sample output:**

```text
SLOW req 850: 104.2 ms
SLOW req 900: 97.8 ms
SLOW req 950: 121.0 ms
SLOW req 1000: 99.6 ms
requests=1000 p50=2.3ms p90=2.6ms p99=98.4ms max=164.3ms slow=20
```

**How to read the output:**

- 98% of requests take 2 to 3 ms (p50 and p90).
- 20 of 1,000 requests take about 100 ms (milliseconds).
- Look at the request numbers: 850, 900, 950, 1000. All are **multiples of 50**. A regular pattern suggests something periodic, in the code or on the host.

#### Step 2: Check the usual metrics while it runs

Start `sudo ./latsvc 1000` again in Terminal 1. In **Terminal 2**:

```bash
vmstat 1 10
iostat -dx $DISK 1 10 | awk '/^(sd|vd|nvme)/ {print $1, "w/s="$8, "wkB/s="$9, "w_await="$12, "util="$NF}'
```

The `awk` program prints only the disk lines, with the write columns and `%util` (the last field, `$NF`).

**Sample output (iostat):**

```text
sda w/s=1.00 wkB/s=8.00 w_await=0.50 util=0.40
sda w/s=34.00 wkB/s=32768.00 w_await=61.20 util=48.80
sda w/s=0.00 wkB/s=0.00 w_await=0.00 util=0.00
sda w/s=0.00 wkB/s=0.00 w_await=0.00 util=0.00
sda w/s=2.00 wkB/s=12.00 w_await=0.60 util=0.80
```

**How to read the output:**

- `vmstat` shows the CPU (Central Processing Unit) about 75% idle, and no swapping.
- The disk is quiet most seconds. But about every 2.7 seconds there is a **32 MB write burst** (`wkB/s=32768`). 50 requests x about 54 ms (milliseconds) each (2 ms (milliseconds) work + 50 ms (milliseconds) sleep + overhead) = about 2.7 seconds.
- A one-minute average on a dashboard shows about 12 MB/s and 18% utilisation: a "quiet disk".

The burst is suspicious. But it does not yet **prove** that the slow requests wait for it.

#### Step 3: Record a trace with request markers

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3
sudo -s
trace-cmd record -b 20000 -e sched_switch -e sched_wakeup -e block_rq_issue -e block_rq_complete \
  -e syscalls:sys_enter_fsync -e syscalls:sys_exit_fsync -o /root/lat.dat ./latsvc 300
```

| Part | Meaning |
|------|---------|
| `-b 20000` | 20 MB buffer for each CPU (Central Processing Unit), so no events are lost. |
| `-e sched_switch -e sched_wakeup` | Scheduler events: when the process leaves and gets the CPU (Central Processing Unit). |
| `-e block_rq_issue -e block_rq_complete` | Disk request events. |
| `-e syscalls:sys_enter_fsync -e syscalls:sys_exit_fsync` | Start and end of every `fsync()` system call. |
| `./latsvc 300` | Run 300 requests. |

Find the slow requests in the trace:

```bash
trace-cmd report -i /root/lat.dat 2>/dev/null | grep tracing_mark_write | grep end | awk '$NF=="ms" && $(NF-1)+0 > 20'
```

This keeps the `req N end <time> ms` markers where the time (the field before the last) is more than 20.

**Sample output:**

```text
          latsvc-14210 [001] 21033.529402: print:                tracing_mark_write: req 50 end 117.3 ms
          latsvc-14210 [002] 21036.231110: print:                tracing_mark_write: req 100 end 96.1 ms
          latsvc-14210 [000] 21038.932881: print:                tracing_mark_write: req 150 end 102.8 ms
          latsvc-14210 [003] 21041.630013: print:                tracing_mark_write: req 200 end 99.0 ms
          latsvc-14210 [001] 21044.331457: print:                tracing_mark_write: req 250 end 104.5 ms
          latsvc-14210 [002] 21047.033190: print:                tracing_mark_write: req 300 end 98.7 ms
```

#### Step 4: Look inside one slow request

```bash
trace-cmd report -i /root/lat.dat 2>/dev/null | sed -n '/req 50 start/,/req 50 end/p' | \
  grep -E 'tracing_mark|fsync|latsvc.*sched_switch|sched_wakeup.*latsvc|block_rq' | \
  awk '/tracing_mark|fsync/ || (/block_rq_issue/ && b++ < 2) || (/D ==>|sched_wakeup/ && k++ < 4)'
```

| Part | Meaning |
|------|---------|
| `sed -n '/req 50 start/,/req 50 end/p'` | Print only the lines from the start marker to the end marker of request 50. |
| `grep -E '...'` | Keep markers, `fsync` events, switches and wake-ups of `latsvc`, and disk events. |
| `awk '...'` | Keep the markers and the `fsync` lines. Of the many disk events, keep the first 2 `block_rq_issue` lines. Of the many switches and wake-ups, keep the first 4. |

**Sample output:**

```text
          latsvc-14210 [001] 21033.412060: print:                tracing_mark_write: req 50 start
          latsvc-14210 [001] 21033.414301: sys_enter_fsync:      fd: 0x00000004
          latsvc-14210 [001] 21033.414822: block_rq_issue:       8,0 WS 524288 () 41213952 + 1024 none,0,0 [latsvc]
          latsvc-14210 [001] 21033.414840: block_rq_issue:       8,0 WS 524288 () 41214976 + 1024 none,0,0 [latsvc]
          latsvc-14210 [001] 21033.415102: sched_switch:         latsvc:14210 [120] D ==> swapper/1:0 [120]
          <idle>-0     [001] 21033.512944: sched_wakeup:         latsvc:14210 [120] CPU:001
          latsvc-14210 [001] 21033.513377: sched_switch:         latsvc:14210 [120] D ==> swapper/1:0 [120]
          <idle>-0     [002] 21033.528911: sched_wakeup:         latsvc:14210 [120] CPU:002
          latsvc-14210 [002] 21033.529377: sys_exit_fsync:       0x0
          latsvc-14210 [002] 21033.529402: print:                tracing_mark_write: req 50 end 117.3 ms
```

**How to read the output:**

| Time | Event | Meaning |
|------|-------|---------|
| .412060 | `req 50 start` | The request starts. |
| .414301 | `sys_enter_fsync` | 2.2 ms (milliseconds) later, the program calls `fsync()`. |
| .414822 | `block_rq_issue ... 524288` | The kernel sends 512 KB writes to the disk (64 of them = 32 MB). |
| .415102 | `sched_switch ... D ==>` | The process leaves the CPU (Central Processing Unit) in state `D` (uninterruptible sleep, usually waiting for the disk): it waits for the disk. |
| .512944 | `sched_wakeup` | It is woken **98 ms (milliseconds) later**. |
| .513377 | `sched_switch ... D ==>` | It waits in `D` (uninterruptible sleep, usually waiting for the disk) again, for the journal commit. |
| .529377 | `sys_exit_fsync` | `fsync()` returns, 115 ms (milliseconds) after it started. |
| .529402 | `req 50 end 117.3 ms` | The request ends. |

**Conclusion:** almost the whole request was spent **waiting for the disk inside `fsync()`**.

#### Step 5: Measure off-CPU time for the whole run

```bash
P=$(trace-cmd report -i /root/lat.dat 2>/dev/null | grep -m1 -oE 'latsvc-[0-9]+' | cut -d- -f2)
trace-cmd report -i /root/lat.dat 2>/dev/null | awk -v P=$P -f /root/offcpu.awk
```

This uses the helper from Lab 12.3.

**Sample output:**

```text
state S   count    300  total   15412.4 ms  avg    51.37 ms
state D   count     18  total     611.0 ms  avg    33.94 ms
state R   count     21  total       4.1 ms  avg     0.20 ms
```

**How to read the output:**

| State | Total | Meaning |
|-------|-------|---------|
| `S` | 15,412 ms (milliseconds) | The 50 ms (milliseconds) `usleep` between requests. Expected. |
| `D` | 611 ms (milliseconds) in 18 waits | All inside the 6 slow requests. |
| `R` | 4 ms (milliseconds) | The process almost never waited for a CPU (Central Processing Unit). **CPU (Central Processing Unit) is not the cause.** |

#### Step 6: See where in the kernel fsync spends its time

```bash
trace-cmd record -p function_graph -g ext4_sync_file --max-graph-depth 3 -o /root/fsync.dat \
  env SAVE_EVERY=10 ./latsvc 20 > /dev/null
trace-cmd report -i /root/fsync.dat 2>/dev/null | grep -E '[@*#!] [0-9]' | head -8
```

| Part | Meaning |
|------|---------|
| `-g ext4_sync_file` | Show the call tree under `ext4_sync_file`, the ext4 code for `fsync()`. |
| `env SAVE_EVERY=10 ./latsvc 20` | Run 20 requests, with the extra save every 10 requests. |
| `grep -E '[@*#!] [0-9]'` | Keep only lines with a slow-call marker (see Lab 12.2). |

**Sample output:**

```text
          latsvc-14390 [002] 21310.204180: funcgraph_exit:       @ 101220.4 us |      }  /* file_write_and_wait_range */
          latsvc-14390 [000] 21310.217002: funcgraph_exit:       * 12801.33 us |      }  /* jbd2_complete_transaction */
          latsvc-14390 [000] 21310.217010: funcgraph_exit:       @ 114081.9 us |    }  /* ext4_sync_file */
```

**How to read the output:**

- `file_write_and_wait_range` took 101 ms (milliseconds): writing 32 MB of changed data and waiting for it.
- `jbd2_complete_transaction` took 13 ms (milliseconds): the ext4 journal commit.
- In total, `ext4_sync_file` took 114 ms (milliseconds).

The delay is in writing data that the program itself just created. **The disk is not slow or failing.**

#### Step 7: Confirm by experiment

```bash
exit
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3
sudo env SAVE_EVERY=0 ./latsvc 1000 | tail -1
```

`exit` leaves the root shell. `SAVE_EVERY=0` turns off the periodic save.

**Sample output:**

```text
requests=1000 p50=2.3ms p90=2.6ms p99=3.1ms max=6.8ms slow=0
```

Without the periodic save, p99 drops from 98 ms (milliseconds) to 3.1 ms (milliseconds). **The cause is confirmed.**

Now read the function `save_state()` in `latsvc.c`. It writes 32 MB and calls `fsync()` inside the request.

#### Step 8: Write your findings

| Item | Finding |
|------|---------|
| Symptom | p99 98 ms (milliseconds), p50 2.3 ms (milliseconds). Every 50th request is slow. |
| Where the time goes | `fsync()` on a 32 MB file inside the request path. The process is in state `D` (uninterruptible sleep, usually waiting for the disk) for about 100 ms (milliseconds). |
| Evidence | `day3-latsvc.txt`, `lat.dat` (request 50 window), `offcpu.awk` output, `fsync.dat` function graph. |
| Not the cause | CPU (`R` time 4 ms (milliseconds) in total), memory, disk health (device time per 512 KB request about 1.5 ms (milliseconds)). |
| Recommendation | Move the state save off the request path (a background thread, or `sync_file_range` in small steps). Keep only a small `fsync` per request if durability needs it. |
| Verification | `SAVE_EVERY=0` gives p99 3.1 ms (milliseconds). Test again after the code change. |

---

### Cleanup

```bash
sudo trace-cmd reset
sudo systemctl stop noisy 2>/dev/null
sudo rm -f /root/*.dat ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day3/journal.dat
```

---
