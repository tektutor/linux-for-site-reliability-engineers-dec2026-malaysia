# Linux for Site Reliability Engineers: Lab Exercises

Performance Troubleshooting, System Observability and Production Diagnostics. 5-day course, Malaysia, 2026.

Each day has one folder with one `README.md`. That README has all the modules and labs of the day, with a list of contents at the top. The scripts and programs that the labs use are in the `scripts` folder of each day. The lab steps also create these files with `cat`, so you can copy them from either place.

| Day | Topic |
| --- | --- |
| [Day 1](Day1/README.md) | Linux Performance Fundamentals and Production Investigation |
| [Day 2](Day2/README.md) | Memory, Storage, Network and Resource Investigation |
| [Day 3](Day3/README.md) | Linux Observability and Kernel Tracing |
| [Day 4](Day4/README.md) | Performance Profiling and Optimisation |
| [Day 5](Day5/README.md) | Dynamic Tracing and Production Incident Investigation |

## How to use these labs

The course has 20 modules over 5 days. Each module has labs, and each day ends with a hands-on investigation.

Each module starts with:

- A theory section in simple terms.
- A table of the tools in the module: what each tool is and when to use it.

Each lab has the same parts: what you will learn, what you need before you begin, the terms used, and numbered steps. In each step you get the command to type, what the command does, a sample of the output, and how to read the output.

All output in these labs is **sample output**. It matches what the tools print on the course VM: Ubuntu Desktop 26.04 LTS, kernel 7.0, 4 vCPU, 8 GB RAM, user `jegan`, hostname `sre-lab`, timezone Asia/Kuala_Lumpur (+08). Your numbers, PIDs, device names and timestamps will differ. Look at the columns and how they relate to each other, not at the exact values.

Conventions:

- `jegan@sre-lab:~$` or plain commands run as user `jegan`. Commands that start with `sudo` need your password.

- `jegan` is my Linux user. Replace `jegan` with your own Linux user name wherever you see it. Commands that use `$USER` or `$HOME` already use your own user, so you do not need to change them.

- Lines starting with `##` inside a code block are comments, not commands.

- I inject the faults for the hands-on investigations. Those steps are not in this repository, so you cannot see the cause in advance.

- Stop every load generator at the end of each lab. The cleanup command is always given.

- Save evidence. Every investigation step writes its output to `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`. Every finding in an incident report should point to a saved file.

## Clone this repository

All labs work inside a clone (a local copy) of this repository in your home folder. Ubuntu Desktop does not always include `git`, so install it first.

```bash
sudo apt install -y git
cd ~
git clone https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia.git
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia
mkdir -p evidence
```

| Command | What it does |
|---------|--------------|
| `sudo apt install -y git` | Install Git, the tool that downloads and tracks repositories. |
| `git clone URL` | Download the repository into the folder `~/linux-for-site-reliability-engineers-dec2026-malaysia`. |
| `mkdir -p evidence` | Create the folder where every lab saves its output files. |

Folders in the repository:

| Folder | What is in it |
|--------|---------------|
| `scripts` | `lab-check.sh`, the VM readiness check. |
| `Day1` to `Day5` | The `README.md` with all labs of that day. Each lab works inside its day folder, for example `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2`. |
| `DayN/scripts` | The scripts and programs for that day. The lab steps also create them with `cat`, so you can use either. |
| `evidence` | Your output files from all labs and investigations. You create it with the command above. |

The labs create large test files (for example a 2 GB `catalog.dat`) and output files inside the day folders and in `evidence`. The `.gitignore` file in the repository tells Git to ignore them, so they are never added to a commit by mistake. To get the latest version of the labs during the course, run `git pull` inside the repository folder.

## Before Day 1: your VM

Your VM was built with the **Lab Setup Guide v1.4** (Ubuntu 26.04, VirtualBox or UTM). That guide already installed every tool used here: sysstat, htop, iproute2, bind9-dnsutils, iperf3, tcpdump, stress-ng, fio, sysbench, perf (linux-tools), trace-cmd, blktrace, bpftrace, bpftool, bpfcc-tools, build-essential, gdb, strace, docker.io. It also turned on sysstat history, set `kernel.perf_event_paranoid = 1` and `kernel.kptr_restrict = 0` in `/etc/sysctl.d/99-sre-lab.conf`, checked netem, and created the 4 GB `/swap.img`.

At the start of Day 1, after you clone the repository, run the readiness check again. The script is the same `lab-check.sh` as in the Lab Setup Guide, and it is also in the `scripts` folder of this repository. A kernel update since setup is the most common reason a lab fails.

```bash
sudo apt update
sudo bash ~/linux-for-site-reliability-engineers-dec2026-malaysia/scripts/lab-check.sh | tail -4
```

Sample output:

```text
================ Result ================
OK: 50  WARN: 1  FAIL: 0
Your VM is READY for the course.
```

The one WARN is the hardware counter warning. That is expected in VirtualBox and UTM. If `perf` fails after a kernel update, reinstall the matching tools: `sudo apt install -y "linux-tools-$(uname -r)" "linux-headers-$(uname -r)"`.

## Find your disk device name

The storage labs read statistics for the VM disk. Its name depends on your VM software.

```bash
lsblk -d -o NAME,SIZE,ROTA,TYPE,MODEL
findmnt -n -o SOURCE /
```

Sample output (VirtualBox):

```text
NAME  SIZE ROTA TYPE MODEL
sda   100G    0 disk VBOX HARDDISK
sr0  1024M    1 rom  VBOX CD-ROM
/dev/sda2
```

| VM software                     | Disk name | Use in these labs                                        |
|---------------------------------|-----------|-------------------------------------------------------------|
| VirtualBox (Windows, Intel Mac) | `sda`     | as printed                                                  |
| UTM (Apple Silicon)             | `vda`     | replace `sda` with `vda` in every `iostat` and trace filter |

Set a variable once per terminal so the commands work on both:

```bash
export DISK=$(lsblk -no PKNAME $(findmnt -n -o SOURCE /))
echo $DISK
```

## Apple Silicon (arm64) notes

Every lab works on arm64. Three things look different:

- Kernel function names for system calls start with `__arm64_sys_` instead of `__x64_sys_`. Where a lab uses a kprobe on a syscall function, both names are given.

- `uname -m` prints `aarch64`.

- Some ftrace tracers in `available_tracers` differ. `function`, `function_graph`, and the `sched` and `block` events are present on both.

## Hardware performance counters

VirtualBox and UTM do not pass CPU hardware counters to the VM. `perf stat -e cycles,instructions` prints `<not supported>`. In Module 13 you use software counters in your VM. For cycles, instructions and cache misses, I share the output from a physical machine. If you use VMware Workstation Pro (Setup Guide Appendix B), you see real counters.

## Suggested daily timing

| Block                      | Time                                    |
|----------------------------|-----------------------------------------|
| Theory and demo per module | 20 to 30 minutes                        |
| Module lab                 | 30 to 45 minutes                        |
| Hands-on investigation     | 75 to 90 minutes, last block of the day |
| Investigation debrief      | 15 minutes                              |

Two terminals help in most labs: one to run the load or the fault, one to observe. Open a second SSH session from your laptop (`ssh -p 2222 jegan@127.0.0.1` on VirtualBox) or a second tab in the VM Terminal (Ctrl + Shift + T).

## Reset and troubleshooting

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) to reset the VM after the labs and to fix common problems.
