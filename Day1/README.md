# Day 1: Linux Performance Fundamentals and Production Investigation

At the end of Day 1 you can:

- Tell CPU (Central Processing Unit: the chip that runs program instructions) utilisation, CPU (Central Processing Unit) saturation and scheduling delay apart.
- Use `ps`, `top`, `htop`, `pidstat`, `vmstat`, `mpstat` and `sar`.
- Write a baseline of a healthy VM (Virtual Machine: a computer that runs in software on a physical host). You compare against this baseline for the rest of the week.

Back to the [course README](../README.md).

## Contents

- [Today's agenda](#todays-agenda)
- [Install the tools for Day 1](#install-the-tools-for-day-1)
- [Module 1: Linux Site Reliability Engineering](#module-1-linux-site-reliability-engineering)
  - [Module 1 theory](#module-1-theory)
  - [Lab 1.1: The first 60 seconds on a slow server](#lab-11-the-first-60-seconds-on-a-slow-server)
  - [Exercise 1.2: Symptom or root cause?](#exercise-12-symptom-or-root-cause)
- [Module 2: Linux Processes and CPU Behaviour](#module-2-linux-processes-and-cpu-behaviour)
  - [Module 2 theory](#module-2-theory)
  - [Lab 2.1: Process states](#lab-21-process-states)
  - [Lab 2.2: Process lifecycle: fork, exec, exit, wait](#lab-22-process-lifecycle-fork-exec-exit-wait)
  - [Lab 2.3: CPU scheduling and context switching](#lab-23-cpu-scheduling-and-context-switching)
  - [Lab 2.4: Process priorities and nice](#lab-24-process-priorities-and-nice)
  - [Lab 2.5: Load average and CPU saturation](#lab-25-load-average-and-cpu-saturation)
- [Module 3: Monitoring System Health](#module-3-monitoring-system-health)
  - [Module 3 theory](#module-3-theory)
  - [Lab 3.1: ps](#lab-31-ps)
  - [Lab 3.2: top](#lab-32-top)
  - [Lab 3.3: htop](#lab-33-htop)
  - [Lab 3.4: pidstat](#lab-34-pidstat)
  - [Lab 3.5: vmstat](#lab-35-vmstat)
  - [Lab 3.6: mpstat](#lab-36-mpstat)
  - [Lab 3.7: sar](#lab-37-sar)
- [Module 4: Establishing a Performance Baseline](#module-4-establishing-a-performance-baseline)
  - [Module 4 theory](#module-4-theory)
  - [Lab 4.1: Capture a baseline](#lab-41-capture-a-baseline)
  - [Lab 4.2: Fill in the baseline worksheet](#lab-42-fill-in-the-baseline-worksheet)
  - [Lab 4.3: Utilisation versus saturation, side by side](#lab-43-utilisation-versus-saturation-side-by-side)
  - [Lab 4.4: Choosing the right tool](#lab-44-choosing-the-right-tool)
- [Day 1 Hands-on Investigation: The slow orders API](#day-1-hands-on-investigation-the-slow-orders-api)

---

## Today's agenda

- The list below is the order of work for Day 1.
- GitHub shows checkboxes in a README.md file, but you cannot click them here. A README is display only.
- To track progress, use the [Day 1 agenda issue](https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia/issues). In a GitHub Issue the same checkboxes can be ticked, and GitHub shows the progress, for example "6 of 18 tasks".
- Only people with write access to the repository can tick the boxes in that issue. I tick each item when the class finishes it.

- [ ] Install the tools for Day 1
- [ ] **Module 1: Linux Site Reliability Engineering**
  - [ ] Module 1 theory
  - [ ] Lab 1.1: The first 60 seconds on a slow server
  - [ ] Exercise 1.2: Symptom or root cause?
- [ ] **Module 2: Linux Processes and CPU (Central Processing Unit) Behaviour**
  - [ ] Module 2 theory
  - [ ] Lab 2.1: Process states
  - [ ] Lab 2.2: Process lifecycle: fork, exec, exit, wait
  - [ ] Lab 2.3: CPU (Central Processing Unit) scheduling and context switching
  - [ ] Lab 2.4: Process priorities and nice
  - [ ] Lab 2.5: Load average and CPU (Central Processing Unit) saturation
- [ ] **Module 3: Monitoring System Health**
  - [ ] Module 3 theory
  - [ ] Lab 3.1: ps
  - [ ] Lab 3.2: top
  - [ ] Lab 3.3: htop
  - [ ] Lab 3.4: pidstat
  - [ ] Lab 3.5: vmstat
  - [ ] Lab 3.6: mpstat
  - [ ] Lab 3.7: sar
- [ ] **Module 4: Establishing a Performance Baseline**
  - [ ] Module 4 theory
  - [ ] Lab 4.1: Capture a baseline
  - [ ] Lab 4.2: Fill in the baseline worksheet
  - [ ] Lab 4.3: Utilisation versus saturation, side by side
  - [ ] Lab 4.4: Choosing the right tool
- [ ] Day 1 Hands-on Investigation: The slow orders API (Application Programming Interface: the set of requests a program accepts from other programs)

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

## Install the tools for Day 1

Day 1 uses process and CPU (Central Processing Unit) monitoring tools, a load generator, and a few general tools for the investigation.

If you built your VM (Virtual Machine) with the Lab Setup Guide, these tools are already installed. Run the check in Step 2 to confirm, and install only what is missing.

### Step 1: Install the packages

```bash
sudo apt update
sudo apt install -y sysstat htop procps psmisc lsof
sudo apt install -y stress-ng fio sysbench
sudo apt install -y strace curl python3 git
```

**What this command does:** `sudo apt update` downloads the latest list of packages from the Ubuntu servers. Each `sudo apt install -y` line installs a group of packages. `-y` answers "yes" to the question "Do you want to continue?".

| Package | What it gives you |
|---------|-------------------|
| `sysstat` | `pidstat`, `mpstat`, `iostat` and `sar`. |
| `htop` | `htop`, an interactive process viewer. |
| `procps` | `ps`, `top`, `vmstat`, `free`, `uptime`, `pkill`, `sysctl`. Ubuntu installs it by default. |
| `psmisc` | `pstree`, `killall`, `fuser`. |
| `lsof` | `lsof`, lists open files of processes. |
| `stress-ng` | Creates CPU (Central Processing Unit), memory and I/O (Input/Output: reading data from, or writing data to, a disk or the network) load on purpose. |
| `fio` | Creates disk I/O (Input/Output) load (Lab 4.4). |
| `sysbench` | A second load generator. I use it for demos. |
| `strace` | Shows the system calls of a process (Lab 2.2). |
| `curl` | Sends HTTP (Hypertext Transfer Protocol: the protocol of web requests) requests (Day 1 investigation). |
| `python3` | Runs the small Python services in the labs. Ubuntu installs it by default. |
| `git` | Clones this repository. |

### Step 2: Check that every tool is installed

```bash
for c in uptime nproc lscpu ps top htop vmstat free pidstat mpstat iostat sar strace stress-ng taskset chrt renice fio curl python3 git lsof; do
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
uptime             OK
nproc              OK
lscpu              OK
ps                 OK
top                OK
htop               OK
...
```

Every line must say `OK`. If a line says `MISSING`, run the `apt install` line from Step 1 that contains that tool's package again, and read the error message.

### Step 3: Turn on sysstat history

`sar` (Lab 3.7) can show the past only if the sysstat data collector is running. It saves CPU (Central Processing Unit), memory, disk and network numbers every 10 minutes.

```bash
sudo sed -i 's/^ENABLED="false"/ENABLED="true"/' /etc/default/sysstat
sudo systemctl enable --now sysstat
systemctl is-enabled sysstat
```

| Part | Meaning |
|------|---------|
| `sed -i 's/A/B/' FILE` | Replace text A with text B inside FILE. Here it changes `ENABLED="false"` to `ENABLED="true"`. |
| `systemctl enable --now sysstat` | Start the sysstat service now, and start it again after every reboot. |
| `systemctl is-enabled sysstat` | Check the result. |

**Expected output:**

```text
enabled
```

The first history data appears after about 10 minutes.

## Module 1: Linux Site Reliability Engineering

### Module 1 theory

#### Linux in modern production environments

- Most production servers run Linux.
- Cloud virtual machines on AWS (Amazon Web Services: the Amazon cloud platform), Azure and Google Cloud, Kubernetes nodes, database servers, network appliances and many embedded devices all run the Linux kernel.
- A container is not a small virtual machine: every container on a host uses the same Linux kernel as the host.
- So when an application in production is slow, the evidence is almost always in Linux: in the processes, memory, disks, network and kernel counters.

#### Responsibilities of Linux SRE and operations teams

- **SRE** (Site Reliability Engineering) is a way of running production systems with engineering methods: measure, automate, and fix the cause, not only the symptom.
- A Linux SRE (Site Reliability Engineering) or operations team usually owns these tasks:

| Responsibility | What it means in practice |
|----------------|---------------------------|
| Availability | The service answers requests. Example target: 99.9% of requests succeed each month. |
| Latency and performance | The service answers fast enough. Example target: 95% of requests finish in under 300 ms (milliseconds). |
| Capacity planning | There is enough CPU (Central Processing Unit), memory, disk and network for the expected load, with room for peaks. |
| Monitoring and alerting | Problems are detected by the team before users report them. |
| Incident response | When something breaks, the team restores service, finds the cause and prevents a repeat. |
| Change management | Deployments and configuration changes are tested, recorded and can be rolled back. |
| Automation | Repeated manual work (called **toil**) is replaced by scripts and tools. |

Three terms you will hear often:

| Term | Meaning | Example |
|------|---------|---------|
| SLI (Service Level Indicator) | A measured number that shows how the service behaves. | Percentage of requests that finish in under 300 ms (milliseconds). |
| SLO (Service Level Objective) | The target for an SLI (Service Level Indicator). | 95% of requests in under 300 ms (milliseconds), measured over 30 days. |
| Error budget | The amount of failure the SLO (Service Level Objective) allows. | With a 99.9% availability SLO (Service Level Objective), about 43 minutes of downtime in 30 days. |

#### Where SRE came from

- Google started SRE (Site Reliability Engineering) in 2003, when Ben Treynor Sloss was asked to run a production operations team and staffed it with software engineers.
- Google described the practice in the book *Site Reliability Engineering* (2016), which is free to read at https://sre.google.

- The main idea: 100% reliability is the wrong target.
- Users cannot tell 99.99% from 100%, because their own Wi-Fi and phone fail more often than that.
- Every extra "nine" costs more and slows down change.
- So SRE (Site Reliability Engineering) agrees a reliability target with the product owner, measures it, and uses the gap between the target and 100% as a budget for change.

| Term | Meaning | Example |
|------|---------|---------|
| SLA (Service Level Agreement) | A contract with customers, with penalties if it is missed. It is set lower than the SLO (Service Level Objective). | SLA 99.5%, internal SLO (Service Level Objective) 99.9%, so the team acts long before it owes the customer money. |
| Toil | Manual, repeated work that a script could do, and that grows with the service. | Restarting a stuck worker by hand every Monday. Google limits toil to 50% of an SRE's time. |
| Blameless postmortem | A written review after an incident that looks for causes in the system and the process, not a person to blame. | The incident report you write in the Day 5 capstone. |
| Symptom-based alerting | Alert a person for what users see (errors, slow responses), not for every possible cause. | Alert when the error budget is used up too fast, not when one CPU (Central Processing Unit) reaches 90%. |

How to calculate the allowed outage:

```text
Error budget           = 100% - SLO
Minutes in 30 days     = 30 days x 24 hours x 60 minutes = 43,200 minutes
Allowed outage minutes = error budget x 43,200
```

Worked example for an SLO (Service Level Objective) of 99.9%:

| Step | Calculation | Result |
|------|-------------|--------|
| 1. Error budget | 100% - 99.9% | 0.1% = 0.001 |
| 2. Allowed outage in minutes | 0.001 x 43,200 | 43.2 minutes |
| 3. Turn the decimal part into seconds | 0.2 minutes x 60 | 12 seconds |
| Answer | | 43 minutes 12 seconds |

- The same formula works for any time window.
- Only the number of minutes changes:

| Window | Minutes in the window | Allowed outage at 99.9% |
|--------|-----------------------|-------------------------|
| 7 days | 7 x 24 x 60 = 10,080 | 0.001 x 10,080 = 10.08 minutes = 10 minutes 5 seconds |
| 30 days | 30 x 24 x 60 = 43,200 | 0.001 x 43,200 = 43.2 minutes = 43 minutes 12 seconds |
| 365 days | 365 x 24 x 60 = 525,600 | 0.001 x 525,600 = 525.6 minutes = 8 hours 45 minutes 36 seconds |

How much full outage each SLO (Service Level Objective) allows in 30 days:

| SLO (Service Level Objective) | Error budget | Allowed full outage per 30 days |
|-----|--------------|---------------------------------|
| 99% | 1% | 0.01 x 43,200 = 432 minutes = 7 hours 12 minutes |
| 99.9% | 0.1% | 0.001 x 43,200 = 43.2 minutes = 43 minutes 12 seconds |
| 99.95% | 0.05% | 0.0005 x 43,200 = 21.6 minutes = 21 minutes 36 seconds |
| 99.99% | 0.01% | 0.0001 x 43,200 = 4.32 minutes = 4 minutes 19 seconds |

- While error budget is left, the team releases changes at its normal speed.
- When an incident or a bad release uses up the budget, the team stops risky changes and works on reliability until the budget recovers.
- Product and SRE (Site Reliability Engineering) agree this rule in advance.

#### SRE and DevOps

- **DevOps** is a culture and a set of practices.
- It started as a community movement in 2009 (the first DevOpsDays conference in Ghent, Belgium).
- Its aim is to remove the separation between the people who write software and the people who run it: shared ownership, automation, continuous integration and delivery (CI/CD), and fast feedback from production.
- DevOps says what good practice looks like, but leaves the details to each organisation.

- **SRE (Site Reliability Engineering)** is one specific way to do DevOps, with defined practices, numbers and a job role.

| Aspect | DevOps | SRE (Site Reliability Engineering) |
|--------|--------|-----|
| What it is | A culture and a set of practices | An engineering discipline and a job role |
| Started | Community movement, 2009 | Google, 2003 |
| Main goal | Deliver changes quickly and safely, with no separation between teams | Keep services at an agreed reliability level while changes continue |
| How reliability is decided | Shared responsibility, often with no stated target | SLOs (Service Level Objectives) and error budgets, agreed with the product owner |
| Main measures | DORA (DevOps Research and Assessment: a research team that measures software delivery performance) metrics (explained below) | SLO (Service Level Objective) compliance, error budget use, number of incidents, time to restore service, share of time spent on toil |
| Typical work | CI/CD (Continuous Integration and Continuous Delivery) pipelines, infrastructure as code, automated environments | On-call, incident response, postmortems, capacity planning, performance analysis, reliability automation |
| View of failure | Reduce it with small, frequent, automated changes | Expect it, budget for it, and spend the budget on change |

- The two support each other.
- A team that deploys 20 times a day still needs someone to decide how reliable the service must be. The team also needs someone to find out why it was slow last night.
- A team with strict SLOs (Service Level Objectives) still needs fast, automated delivery to ship fixes.
- Many job adverts use "DevOps Engineer" as a job title, although DevOps describes a culture.
- Read the responsibilities in a job description, not only the title.

#### DORA metrics

- **DORA** stands for DevOps Research and Assessment.
- It is a research team, now part of Google Cloud, that surveys thousands of software teams every year and publishes the results in the "State of DevOps" report.
- The team found four measures that separate high-performing software delivery teams from low-performing ones.
- These are the **DORA (DevOps Research and Assessment) metrics**.

| Metric | What it measures | Example question | Elite teams (approx.) |
|--------|------------------|------------------|-----------------------|
| Deployment frequency | How often you release code to production. | How many deployments did we do this week? | Many times a day |
| Lead time for changes | Time from a code commit until that code runs in production. | A fix was committed at 10:00. When did users get it? | Less than 1 day |
| Change failure rate | Percentage of deployments that cause a failure in production, such as an outage or a rollback. | 2 of 40 deployments failed = 5% | About 5% |
| Failed deployment recovery time (earlier called "time to restore service") | How long it takes to recover after a bad deployment. | The outage started at 14:00 and was fixed at 14:40 = 40 minutes | Less than 1 hour |

How to read them:

- The first two measure **speed**: how fast changes reach users.
- The last two measure **stability**: how often changes break things, and how fast you recover.
- DORA's research found that strong teams are good at both. A team does not have to give up stability to get speed.

- Recent reports also added a fifth metric, **rework rate**: the share of deployments that only fix problems in production and were not planned.
- The four metrics above are still the standard set.

**DORA (DevOps Research and Assessment) and SRE (Site Reliability Engineering) measures**

| | DORA (DevOps Research and Assessment) metrics | SRE (Site Reliability Engineering) measures (SLI, SLO (Service Level Objective), error budget) |
|-|--------------|----------------------------------------|
| What they measure | The **delivery process**: how changes move into production | The **service as users see it**: is it available, and is it fast enough? |

- The two are connected.
- A high change failure rate uses up the error budget.
- When the budget is used up, SRE (Site Reliability Engineering) practice slows down or stops releases, which lowers deployment frequency for a while.

- Example: a team deploys 20 times a week (good speed), but 6 of those deployments cause errors (a 30% change failure rate).
- Their 99.9% SLO (Service Level Objective) allows 43 minutes of outage per 30 days, and these failures use up that budget in the first week.
- So the team stops feature releases and works on testing and rollback until the service is reliable again.

#### From change failure rate to error budget

**Step 1: What a 30% change failure rate means**

```text
Change failure rate (CFR) = failed deployments / total deployments x 100
```

- Example: a team deploys 20 times a week, and 6 of those deployments cause errors.
- CFR (change failure rate: the percentage of deployments that cause a failure in production) = 6 / 20 x 100 = 30%.
- About 1 in 3 releases breaks something.
- DORA (DevOps Research and Assessment) elite teams are around 5%. Under 15% is a healthy target. 30% is high: the team is fast, but each release is risky.

**Step 2: Why CFR (change failure rate) alone cannot give you the error budget**

- CFR (change failure rate) counts **deployments**. The error budget counts **bad minutes** (or failed requests).
- To connect them, you need the **impact** of each failed deployment: how long it lasted, and how many requests failed.

```text
Budget used (minutes) = number of failures x minutes of impact per failure x fraction of requests that failed
```

**Step 3: Worked example**

- SLO (Service Level Objective): 99.9% over 30 days. Error budget: 43.2 minutes of full outage (see the formula above).
- Deployments in 30 days: 20 per week x 30 / 7 = about 86 deployments.
- Failed deployments in 30 days: 30% of 86 = about 26 failures.

| Case | Impact of each failure | Budget used | Share of the 43.2-minute budget | Result |
|------|------------------------|-------------|---------------------------------|--------|
| A | Full outage for 10 minutes | 26 x 10 x 1.0 = 260 minutes | 260 / 43.2 x 100 = about 602% | Budget is gone by day 5. |
| B | 2% of requests fail for 15 minutes | 26 x 15 x 0.02 = 7.8 minutes | 7.8 / 43.2 x 100 = about 18% | Inside the budget. |

- Same CFR (change failure rate) in both cases, but a very different result for users.
- Reverse check: 43.2 / 26 = about 1.7 minutes of full outage allowed for each failed deployment.

**Step 4: What each number in 26 x 10 x 1.0 = 260 means**

| Number | Meaning |
|--------|---------|
| 26 | Failed deployments in 30 days (86 deployments x 30%, from Step 3). |
| 10 | Minutes of impact for each failed deployment, until it is rolled back or fixed. Here it is an assumed value. In real life you take it from incident records or monitoring. |
| 1.0 | Fraction of requests that failed during those minutes. 1.0 = 100% = full outage. For 2% use 0.02. |
| 260 | Total bad minutes in 30 days. |

- The fraction turns a partial outage into **equivalent full outage minutes**.
- Example: 10 minutes where half of the requests fail = 10 x 0.5 = 5 minutes of full outage.
- 260 / 43.2 x 100 = about 602%. The team used 6 times the outage that the SLO (Service Level Objective) allows.

**Step 5: Budget utilisation**

```text
Budget utilised (%) = bad minutes used / allowed bad minutes x 100
```

| Utilisation | Meaning | Normal SRE (Site Reliability Engineering) practice |
|-------------|---------|---------------------|
| Under 100% | The SLO (Service Level Objective) is met. | Keep releasing at the normal speed. |
| Over 100% | The SLO (Service Level Objective) is broken. | Slow down or stop feature releases, and do reliability work. |

**Step 6: What the Case A team should do**

- **Lower the CFR (change failure rate):**
  - Automated tests in the pipeline.
  - Code review.
  - Tests in a staging environment before production.
- **Lower the impact of each failure:**
  - Canary releases: send 5% of traffic to the new version first.
  - Feature flags: turn a new feature off without a new deployment.
  - Automatic rollback in under 2 minutes.
- Cutting the impact from 10 minutes to 1 minute brings Case A to 26 x 1 x 1.0 = 26 minutes = about 60% of the budget.

#### How SRE compares with other roles

- People in this course come from many roles.
- The table shows what each role usually owns, and how SRE (Site Reliability Engineering) work is different.
- In a small company one person may do three of these roles.
- In a large company each is a separate team.

| Role | What they own | Typical daily work | Typical tools | How SRE (Site Reliability Engineering) work is different |
|------|---------------|--------------------|---------------|---------------------------|
| System Administrator | Individual servers | Install and configure servers, manage users and permissions, patch, back up, fix problems by hand | Shell, cron, configuration files, ssh | SRE (Site Reliability Engineering) looks after a **service** (many servers) against an SLO (Service Level Objective), and automates repeated fixes instead of doing them by hand. |
| Linux Engineer | The operating system layer | Build OS images, tune the kernel and system settings, troubleshoot Linux problems | Linux tools, systemd, package managers, Ansible | Same Linux skills. SRE (Site Reliability Engineering) adds service targets (SLOs), on-call and incident ownership. |
| Infrastructure Engineer | Compute, network, storage, data centre or cloud accounts | Build servers, VMs (Virtual Machines), networks, load balancers, DNS (Domain Name System: the service that turns host names into IP addresses), storage and backups. Plan capacity and patching | VMware or KVM (Kernel-based Virtual Machine: the virtualisation feature built into Linux), AWS (Amazon Web Services), Azure or GCP (Google Cloud Platform: the Google cloud platform), Terraform, Ansible | Infrastructure is measured by uptime of components. SRE (Site Reliability Engineering) is measured by what users of the service experience. |
| Cloud Engineer | Cloud resources and architecture | Design and run cloud networks, compute, managed services, access control and cost | AWS (Amazon Web Services), Azure or GCP (Google Cloud Platform) consoles and CLIs, Terraform, CloudWatch or Azure Monitor | SRE (Site Reliability Engineering) uses the cloud as a platform and focuses on the reliability and performance of what runs on it. |
| DevOps Engineer | The path from code commit to production | Build CI/CD (Continuous Integration and Continuous Delivery) pipelines, write infrastructure as code, automate environments and releases | GitHub Actions, GitLab CI or Jenkins, Terraform, Ansible, Docker | DevOps engineers make change fast and safe. SRE (Site Reliability Engineering) decides how much risk is allowed (error budget) and handles what happens in production. |
| Platform Engineer | An internal platform that developers use | Build self-service tools to deploy, create environments and databases. Run Kubernetes clusters. Make logs and metrics work by default | Kubernetes, Argo CD, Backstage, Crossplane, Terraform modules | The platform team builds the platform as a product. SRE (Site Reliability Engineering) uses it, and sets reliability goals for the services on it. |
| Network Engineer | Routers, switches, firewalls, load balancers, WAN (Wide Area Network: a network that connects distant sites) links | Configure and monitor the network, fix connectivity, plan bandwidth | Router and switch CLIs, SNMP (Simple Network Management Protocol: a protocol for reading counters from network devices) monitoring, Wireshark, tcpdump | SRE (Site Reliability Engineering) looks at the network from the host and the application: retransmissions, latency, DNS (Domain Name System) delays (Module 8). |
| Database Administrator (DBA) | Databases | Install, tune, back up and restore databases, manage schemas and access, fix slow queries | SQL (Structured Query Language: the language used to query databases) clients, database monitoring, backup tools | SRE (Site Reliability Engineering) treats the database as one part of the service, and investigates the host resources (CPU, memory, disk latency) under it. |
| Production / Application Support Engineer, NOC (Network Operations Centre), L1 and L2 support (Level 1 first response, Level 2 deeper troubleshooting) | Day-to-day operation and first response | Watch dashboards and alerts, follow runbooks, restart services, escalate to other teams | Monitoring consoles, ticket systems, runbooks | Support follows the runbook and escalates. SRE (Site Reliability Engineering) writes the runbooks, finds root causes, and removes the cause so the alert does not return. |
| Release / Build Engineer | Builds and releases | Manage build systems, version control, release schedules, artifacts | Jenkins, Git, Maven or Gradle, artifact repositories | Release engineers deliver the change. SRE (Site Reliability Engineering) watches its effect on production and can stop releases when the error budget is used up. |
| Software Developer | Features and the code of their service | Write and test code, fix bugs, review code, sometimes on-call for their own service | Programming languages, Git, IDE (Integrated Development Environment: an editor with build and debug tools for programmers), unit tests | Developers own what the code does. SRE (Site Reliability Engineering) owns how the service behaves in production and gives developers evidence (profiles, traces) about it. |
| Embedded Linux / System Software Engineer | Kernel, drivers, firmware, low-level software | Write and port kernel code and drivers, optimise for limited hardware | gcc, gdb, perf, ftrace, cross-compilers | Same kernel tools (Days 3 to 5). SRE (Site Reliability Engineering) uses them on production servers, under time pressure, to restore a service. |
| Security Engineer (DevSecOps) | Security of systems and data | Scan code and images, manage secrets and access, harden the OS (Operating System), respond to security incidents | Vulnerability scanners, secret stores, SIEM (Security Information and Event Management: a system that collects and analyses security logs) | Security protects against attacks. SRE (Site Reliability Engineering) protects against failures and slowness. Both use the same logs and kernel data. |
| Technical Lead | Technical direction of a team | Make design decisions, review work, coordinate with other teams | Architecture documents, code review, planning tools | A technical lead decides how the system is built. SRE (Site Reliability Engineering) input (SLOs, incident reports, capacity data) helps those decisions. |

- **What everyone takes from this course:** the same evidence-based method to find out why a Linux system is slow or failing, whatever your role.

#### One incident, many roles

- Example: the checkout page of an online shop becomes slow at 10:00, and the SLO (Service Level Objective) alert fires.

1. The **NOC** (Network Operations Centre: the team that watches monitoring screens around the clock and reacts first to alerts) sees the alert. It **pages** the SRE (Site Reliability Engineer) who is **on call**. To page someone means to send an urgent alert to their phone. On call means it is that engineer's turn to respond to incidents, at any hour, for a fixed period such as one week.
2. The **SRE (Site Reliability Engineer)** takes charge of the incident, confirms the symptom against the baseline, and uses the method from this course. `iostat` shows disk read latency rose from 2 ms (milliseconds) to 60 ms (milliseconds) on the database host.
3. The **DBA (Database Administrator)** finds that a new nightly report started at 10:00 instead of 02:00 and reads a large table.
4. The **release engineer** confirms that a configuration change to the report schedule was released at 09:45.
5. The **developers** fix the schedule. The **DevOps engineer** adds a check to the pipeline that rejects report jobs scheduled during business hours.
6. The **SRE (Site Reliability Engineer)** writes the blameless postmortem, with the timeline, the evidence, the actions, and the error budget that the incident used.

#### Production incident lifecycle

- An **incident** is an unplanned event that reduces the quality of a service.
- Most teams handle an incident in these stages:

| Stage | Question the team answers |
|-------|---------------------------|
| 1. Detect | How did we find out? An alert, a dashboard, or a user report? |
| 2. Triage | How bad is it? Who is affected? What is the severity? |
| 3. Mitigate | How do we stop the impact now? For example: restart, roll back, add capacity, stop a batch job. |
| 4. Investigate | What is the root cause? |
| 5. Resolve | What permanent fix removes the cause? |
| 6. Review | What do we learn? The team writes an incident report (also called a postmortem). |
| 7. Follow up | Are the actions from the review done? |

- Mitigation and root cause are different steps.
- A restart can bring the service back in one minute, but the cause is still there, and the problem will come back.

#### Symptoms versus root causes

- A **symptom** is what users or monitoring see.
- A **root cause** is the first condition in the chain of events that produced the symptom.

Example chain:

| Level | Observation |
|-------|-------------|
| Symptom | The orders API (Application Programming Interface) answers in 2 seconds instead of 100 ms (milliseconds). |
| Intermediate cause | Disk read latency rose from 1 ms (milliseconds) to 40 ms (milliseconds). |
| Intermediate cause | The page cache was emptied, so reads go to disk. |
| Root cause | A new log-archive job at 10:00 reads 30 GB of old files and pushes the API's data out of memory. |

- High CPU (Central Processing Unit), high load, or "the disk is busy" are usually symptoms or intermediate causes, not root causes.
- Keep asking "what caused this?" until you reach a change or a condition that you can act on.

#### Structured incident investigation

In this course you use the same seven steps for every problem:

1. **Observe the system symptoms.** What is slow or failing, since when, for whom?
2. **Establish a performance baseline.** What are the normal numbers when the system is healthy?
3. **Isolate the affected subsystem.** CPU (Central Processing Unit), memory, storage, network or the application itself?
4. **Collect supporting evidence.** Save command outputs with timestamps.
5. **Validate the suspected root cause.** Prove it with an experiment: remove the cause and see the symptom go away.
6. **Recommend corrective actions.** Immediate, short-term and prevention.
7. **Document the findings.** Write an incident report that names the evidence for every claim.

- A fixed method stops you from jumping to the first tool you know.
- Lab 1.1 gives you a fixed first set of commands for step 1.

---

### Lab 1.1: The first 60 seconds on a slow server

#### What you will learn

When a user reports "the server is slow", you need a fixed list of checks. You run the same checks every time, in the same order. This list takes about 60 seconds. It tells you which resource (CPU, memory, disk or network) to look at next.

In this lab you will:

1. Run 10 commands one by one, and learn what each one tells you.
2. Save all 10 commands in one script.
3. Run the script and save the output in a file. This file is called **evidence**: a record of what the system looked like at a known time.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as the user `jegan`.
- Open a terminal: press `Ctrl+Alt+T`.
- Time needed: 30 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Process | A program that is running. Each process has a number called the **PID** (process ID). |
| Kernel | The core part of Linux. It controls the CPU (Central Processing Unit), memory, disks and network for all processes. |
| Load average | The average number of tasks that are running or waiting to run, measured over 1, 5 and 15 minutes. |
| Swap | Disk space that Linux uses as extra memory when RAM (Random Access Memory: the main memory of the computer) is full. Swap is much slower than RAM (Random Access Memory). |
| I/O | Input/Output. Reading data from, or writing data to, a disk or the network. |
| Interface | A network card, real or virtual. In this VM (Virtual Machine) it is usually named `enp0s3` (VirtualBox) or `enp0s1` (UTM). |

---

#### Step 1: Go to the lab repository and create the evidence folder

All labs in this course work inside the course repository that you cloned from GitHub: `~/linux-for-site-reliability-engineers-dec2026-malaysia`. The `~` sign means your home folder, `/home/jegan`. Each day has its own folder (`Day1` to `Day5`). The scripts for each day are in its `scripts` folder.

If you have not cloned the repository yet, do it first:

```bash
cd ~
git clone https://github.com/tektutor/linux-for-site-reliability-engineers-dec2026-malaysia.git
```

| Part | Meaning |
|------|---------|
| `git clone URL` | Download a copy of the repository from GitHub into a new folder with the same name. |

Now create the folder for your evidence files:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia
mkdir -p evidence
```

**What this command does:** it goes into the repository folder and creates the folder `evidence` inside it. Every lab saves its output files there.

| Part | Meaning |
|------|---------|
| `cd` | Change directory. Go into a folder. |
| `mkdir` | Make directory. Creates a folder. |
| `-p` | Do not show an error if the folder already exists. |

**Check:**

```bash
ls
```

**Expected output:**

```text
Day1  Day2  Day3  Day4  Day5  evidence  README.md  scripts  TROUBLESHOOTING.md
```

The repository has a `.gitignore` file. It tells Git to ignore the `evidence` folder and the test files that the labs create, so they are not added to a commit by mistake.

---

#### Step 2: Check the load average with `uptime`

```bash
uptime
nproc
```

**What this command does:** `uptime` shows the current time, how long the system has been running, how many users are logged in, and the load average. `nproc` prints the number of logical CPUs (Central Processing Units) that Linux can use. You need both numbers to read the load average.

**Sample output:**

```text
 10:15:32 up  1:02,  1 user,  load average: 0.46, 0.48, 0.42
4
```

**How to read the output:**

| Field | Meaning |
|-------|---------|
| `10:15:32` | The current time. |
| `up 1:02` | The system started 1 hour and 2 minutes ago. |
| `1 user` | One user is logged in. |
| `load average: 0.46, 0.48, 0.42` | The average load over the last 1 minute, 5 minutes and 15 minutes. |
| `4` (from `nproc`) | This VM (Virtual Machine) has 4 logical CPUs (Central Processing Units). |

##### What the load average counts

The **load** is the number of tasks that are, at that moment:

- running on a CPU (Central Processing Unit), or
- ready to run and waiting for a CPU (Central Processing Unit), or
- in state `D` (uninterruptible sleep), which usually means waiting for disk I/O (Input/Output).

The load average is the average of this number over time. `0.46` means that over the last minute, on average, about half of one task was running or waiting.

##### First, divide by the number of CPUs

A load number means nothing until you compare it with the number of CPUs (Central Processing Units). Divide the load by the output of `nproc`:

| Machine | Logical CPUs (Central Processing Units) | 1-minute load | Load / CPUs (Central Processing Units) | Meaning |
|---------|--------------|---------------|-------------|---------|
| Lab VM (Virtual Machine) | 4 | 0.46 | 0.46 / 4 = about 11% | The CPUs (Central Processing Units) are mostly free. |
| My laptop | 24 | 0.46 | 0.46 / 24 = about 1.9% | The CPUs (Central Processing Units) are almost completely free. |
| Lab VM (Virtual Machine), busy | 4 | 6.00 | 6.00 / 4 = 150% | 4 tasks run, and about 2 more wait all the time. |

Use this table to judge the result:

| Load compared with the number of CPUs (Central Processing Units) | Meaning | What to do |
|---------------------------------------|---------|------------|
| Below the number of CPUs (Central Processing Units) | Some CPUs (Central Processing Units) are free. | Nothing. |
| About equal to the number of CPUs (Central Processing Units) | All CPUs (Central Processing Units) are busy, but tasks do not wait much. | Watch it. |
| Above the number of CPUs (Central Processing Units) for several minutes | Tasks wait, for a CPU (Central Processing Unit) or for disk I/O (Input/Output). | Run `vmstat 1`. Column `r` (runnable tasks) counts tasks that wait for a CPU (Central Processing Unit). Column `b` (blocked tasks) counts tasks that wait for disk I/O (state `D` (uninterruptible sleep, usually waiting for the disk)). |

##### Then, read the trend from the three numbers

| Pattern | Example | Meaning |
|---------|---------|---------|
| 1-minute number larger than 15-minute number | `3.80, 2.10, 0.90` | Load is going up. The problem started recently. |
| 1-minute number smaller than 15-minute number | `0.40, 1.90, 3.20` | Load is going down. The problem may be over. |
| All three numbers are close | `0.46, 0.48, 0.42` | Load is steady. |

In the sample, `0.46, 0.48, 0.42` are close to each other and far below 4. The VM (Virtual Machine) is steady and not busy.

##### The 1, 5 and 15 minute periods are fixed

You cannot change the three periods. They are fixed in the Linux kernel source code (`EXP_1`, `EXP_5` and `EXP_15` in `include/linux/sched/loadavg.h`). The kernel counts the load every 5 seconds and updates each average with an **exponential moving average**: a type of average where new values count more than old values. Old load never disappears at once. It becomes smaller step by step.

When you need a shorter period, use these tools instead:

| Tool | What it shows |
|------|---------------|
| `vmstat 1` | Running (`r` (runnable tasks)) and blocked (`b` (blocked tasks)) tasks, every second. |
| `sar -q` | Run queue size and load average, saved in history (Lab 3.7). |
| `cat /proc/pressure/cpu` | CPU (Central Processing Unit) pressure (PSI) over 10, 60 and 300 seconds (Lab 2.5). |

##### Logical CPUs and physical cores

`nproc` counts **logical CPUs (Central Processing Units)**. A logical CPU (Central Processing Unit) is one CPU (Central Processing Unit) that Linux can schedule a task on. It is not always a separate physical core. To see how the logical CPUs (Central Processing Units) are built, run:

```bash
lscpu | grep -E 'Model name|^CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket'
```

| Part | Meaning |
|------|---------|
| `lscpu` | Show details about the CPUs (Central Processing Units). |
| `grep -E '...'` | Keep only the lines that match one of the names. The `\(` and `\)` match the brackets in the names. |

**Sample output (lab VM (Virtual Machine) in VirtualBox):**

```text
CPU(s):                               4
Model name:                           Intel(R) Core(TM) i7-1165G7 @ 2.80GHz
Thread(s) per core:                   1
Core(s) per socket:                   4
Socket(s):                            1
```

**Sample output (my laptop, Intel Core i9-12950HX):**

```text
CPU(s):                               24
Model name:                           12th Gen Intel(R) Core(TM) i9-12950HX
Thread(s) per core:                   2
Core(s) per socket:                   16
Socket(s):                            1
```

**How to read the output:**

| Field | Meaning |
|-------|---------|
| `CPU(s)` | The number of logical CPUs (Central Processing Units). This is the number to divide the load by. It matches `nproc`. |
| `Thread(s) per core` | How many logical CPUs (Central Processing Units) share one physical core. `2` means **hyper-threading** (Intel's name for 2 logical CPUs (Central Processing Units) on one core). |
| `Core(s) per socket` | Physical cores in one CPU (Central Processing Unit) chip. |
| `Socket(s)` | Number of CPU (Central Processing Unit) chips on the motherboard. |

The laptop has a **hybrid CPU (Central Processing Unit)**: two types of core in one chip.

| Core type | Cores | Hyper-threading | Logical CPUs (Central Processing Units) |
|-----------|-------|-----------------|--------------|
| P-cores (performance cores) | 8 | Yes | 16 |
| E-cores (efficiency cores) | 8 | No | 8 |
| Total | 16 | | 24 |

On a hybrid CPU (Central Processing Unit), `Thread(s) per core` shows the highest value (2), so 16 x 2 = 32 does not match 24. Always use `CPU(s)`. To see the cores one by one, run `lscpu --extended=CPU,CORE,MAXMHZ`. Two logical CPUs (Central Processing Units) with the same `CORE` number share one physical core.

You may also see a line `CPU(s) scaling MHz: 25%`. It means that the CPU (Central Processing Unit) clock now runs at 25% of its maximum speed. The CPU (Central Processing Unit) lowers its clock when it has little work, to save power.

Two logical CPUs (Central Processing Units) on one core share that core. So a load of 24 on this laptop is less real computing power than a load of 24 on a machine with 24 separate cores.

In your lab VM (Virtual Machine) you see only the vCPUs (virtual CPUs (Central Processing Units)) that the VM (Virtual Machine) was given, for example 4. Use that number for all load calculations in this course.

---

#### Step 3: Check kernel messages with `dmesg`

```bash
sudo dmesg -T | tail -20
```

**What this command does:** it shows the last 20 messages from the kernel.

| Part | Meaning |
|------|---------|
| `sudo` | Run the command as the administrator (root). On Ubuntu, `dmesg` needs root. It asks for the `jegan` password. |
| `dmesg` | Display messages. Prints the kernel message buffer. |
| `-T` | Show each time as a normal date and time, not as seconds since boot. |
| `\|` | Pipe. Sends the output of the first command to the second command. |
| `tail -20` | Show only the last 20 lines. |

**Sample output (healthy system):**

```text
[Mon Dec  7 09:14:02 2026] e1000 0000:00:03.0 enp0s3: NIC Link is Up 1000 Mbps Full Duplex
[Mon Dec  7 09:14:05 2026] audit: type=1400 audit(1765070045.120:52): apparmor="STATUS" ...
```

**How to read the output:** look for these terms. Each one points to a real problem.

| Term in the message | Meaning |
|---------------------|---------|
| `Out of memory: Killed process` | The kernel stopped a process because memory was full. This is called the **OOM killer** (Out Of Memory killer). |
| `I/O error`, `blk_update_request` | The disk failed to read or write. |
| `NIC Link is Down` | The network card lost its connection. |
| `Possible SYN flooding` | Too many new network connections arrive at the same time. |

If you see none of these, the kernel did not report a problem. Go to the next step.

---

#### Step 4: Check CPU, memory and waiting tasks with `vmstat`

```bash
vmstat 1 5
```

**What this command does:** it prints one line of system statistics every 1 second, 5 times.

| Part | Meaning |
|------|---------|
| `vmstat` | Virtual memory statistics. Shows processes, memory, swap, I/O (Input/Output) and CPU (Central Processing Unit) in one line. |
| `1` | Interval: print a new line every 1 second. |
| `5` | Count: stop after 5 lines. |

**Sample output:**

```text
procs -----------memory---------- ---swap-- -----io---- -system-- -------cpu-------
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
 1  0      0 5821340  61220 1402112    0    0    35    20  180  320  2  1 97  0  0  0
 0  0      0 5821100  61220 1402120    0    0     0     0  150  290  1  0 99  0  0  0
 0  0      0 5821100  61220 1402120    0    0     0    12  160  300  1  1 98  0  0  0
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

The first data line shows averages since boot. Read the lines after it: they show the current state.

**How to read the output:**

| Column | Meaning | When to worry |
|--------|---------|---------------|
| `r` | Tasks running or waiting for a CPU (Central Processing Unit). | Larger than the number of CPUs (4) for many seconds. This is **CPU (Central Processing Unit) saturation**: more work than CPUs (Central Processing Units). |
| `b` | Tasks blocked, usually waiting for disk I/O (Input/Output). | Greater than 0 for many seconds. |
| `si`, `so` | Memory swapped in from disk, and swapped out to disk, per second. | Greater than 0 for many seconds. The system is short of memory. |
| `us` | Percent of CPU (Central Processing Unit) time spent in user programs. | High, together with a high `r` (runnable tasks). |
| `sy` | Percent of CPU (Central Processing Unit) time spent in the kernel. | Higher than about 30. |
| `id` | Percent of CPU (Central Processing Unit) time idle (not used). | Close to 0. |
| `wa` | Percent of CPU (Central Processing Unit) time idle while waiting for I/O (Input/Output). | Higher than about 10. |
| `st` | Steal: percent of time the hypervisor gave this VM's CPU (Central Processing Unit) to another VM (Virtual Machine). | Greater than 0 for many seconds. |

---

#### Step 5: Check each CPU with `mpstat`

```bash
mpstat -P ALL 1 1
```

**What this command does:** it shows CPU (Central Processing Unit) usage for each CPU (Central Processing Unit) separately, over 1 second.

| Part | Meaning |
|------|---------|
| `mpstat` | Multiprocessor statistics. Part of the `sysstat` package. |
| `-P ALL` | Show every CPU (Central Processing Unit), plus one line for all CPUs (Central Processing Units) together. |
| `1 1` | Interval 1 second, count 1 report. |

**Sample output (shortened):**

```text
10:16:01 AM  CPU    %usr   %nice    %sys %iowait    %irq   %soft  %steal  %idle
10:16:02 AM  all    1.00    0.00    0.50    0.00    0.00    0.00    0.00   98.50
10:16:02 AM    0    2.00    0.00    1.00    0.00    0.00    0.00    0.00   97.00
10:16:02 AM    1    1.00    0.00    0.00    0.00    0.00    0.00    0.00   99.00
10:16:02 AM    2    0.00    0.00    1.00    0.00    0.00    0.00    0.00   99.00
10:16:02 AM    3    1.00    0.00    0.00    0.00    0.00    0.00    0.00   99.00
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%nice` | CPU (Central Processing Unit) time in user code of processes with a positive nice value. |
| `%sys` | CPU (Central Processing Unit) time in kernel code. |
| `%iowait` | CPU (Central Processing Unit) idle while a task waits for disk I/O (Input/Output). |
| `%irq` | CPU (Central Processing Unit) time handling hardware interrupts. |
| `%soft` | CPU (Central Processing Unit) time handling soft interrupts. |
| `%steal` | Time the hypervisor gave this CPU (Central Processing Unit) to another VM (Virtual Machine). |
| `%idle` | CPU (Central Processing Unit) time with nothing to do. |

**How to read the output:** compare the CPUs (Central Processing Units) with each other. If one CPU (Central Processing Unit) shows `%usr` near 100 and the others are idle, one single-threaded program is using that CPU (Central Processing Unit). A **single-threaded** program can use only one CPU (Central Processing Unit) at a time, so more CPUs (Central Processing Units) do not make it faster.

---

#### Step 6: Find the busy processes with `pidstat`

```bash
pidstat 1 1
```

**What this command does:** it shows CPU (Central Processing Unit) usage for each process, over 1 second. Processes that used no CPU (Central Processing Unit) are not shown.

| Part | Meaning |
|------|---------|
| `pidstat` | Per-process statistics. Part of the `sysstat` package. |
| `1 1` | Interval 1 second, count 1 report. |

**Sample output:**

```text
10:16:20 AM   UID       PID    %usr %system  %guest   %wait    %CPU   CPU  Command
10:16:21 AM  1000      2214    1.00    0.00    0.00    0.00    1.00     2  gnome-shell
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `UID` | Numeric user ID of the owner. |
| `PID` | Process ID of the process. |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%system` | CPU (Central Processing Unit) time in kernel code. |
| `%guest` | CPU (Central Processing Unit) time spent running a virtual machine. |
| `%wait` | Time the task was ready but waited for a CPU (Central Processing Unit). |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `Command` | Program name. |

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `UID` | User ID of the owner. `1000` is `jegan`. `0` is root. |
| `PID` | Process ID. |
| `%CPU` | Percent of one CPU (Central Processing Unit) used by this process. 100 means one full CPU (Central Processing Unit). |
| `%wait` | Percent of time the process was ready to run but waited for a CPU (Central Processing Unit). High values mean CPU (Central Processing Unit) saturation. |
| `CPU` | The CPU (Central Processing Unit) number the process ran on. |
| `Command` | The program name. |

---

#### Step 7: Check the disks with `iostat`

```bash
iostat -xz 1 2
```

**What this command does:** it shows detailed statistics for each disk.

| Part | Meaning |
|------|---------|
| `iostat` | Input/output statistics. Part of the `sysstat` package. |
| `-x` | Extended statistics: show the latency and queue columns. |
| `-z` | Hide disks with no activity. |
| `1 2` | Interval 1 second, count 2 reports. |

The first report shows averages since boot. Read the second report.

**Sample output (second report, shortened):**

```text
Device   r/s   rkB/s  r_await   w/s   wkB/s  w_await  aqu-sz  %util
sda     0.00    0.00     0.00  3.00   24.00     0.67    0.00   0.40
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `Device` | Disk name. |
| `r/s` | Read requests per second. |
| `rkB/s` | KB read per second. |
| `r_await` | Average time of a read request, including queue time, in ms. |
| `w/s` | Write requests per second. |
| `wkB/s` | KB written per second. |
| `w_await` | Average time of a write request, including queue time, in ms. |
| `aqu-sz` | Average number of requests waiting or in progress (queue size). |
| `%util` | Percent of time the device was busy. |

VirtualBox shows the disk as `sda`. UTM on Apple Silicon shows it as `vda`.

**How to read the output:**

| Column | Meaning | When to worry |
|--------|---------|---------------|
| `r/s`, `w/s` | Read and write requests per second. This is called **IOPS (Input/Output Operations Per Second: how many read and write requests a disk completes each second)** (I/O operations per second). | Compare with your baseline (Lab 4.1). |
| `r_await`, `w_await` | Average time in milliseconds for one read or one write, including time in the queue. This is **latency**. | Higher than about 10 ms (milliseconds) on an SSD (Solid State Drive: a disk with flash memory and no moving parts). |
| `aqu-sz` | Average queue size: requests waiting for the disk. | Greater than 1 for many seconds. The disk is saturated. |
| `%util` | Percent of time the disk was busy. | Close to 100. On an SSD (Solid State Drive), also check `aqu-sz`, because an SSD (Solid State Drive) serves many requests at the same time. |

---

#### Step 8: Check memory with `free`

```bash
free -m
```

**What this command does:** it shows memory and swap usage.

| Part | Meaning |
|------|---------|
| `free` | Shows free and used memory. |
| `-m` | Show values in mebibytes (MiB). |

**Sample output:**

```text
               total        used        free      shared  buff/cache   available
Mem:            7940        1320        5684          42        1370        6620
Swap:           4095           0        4095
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

| Column | Meaning |
|--------|---------|
| `used` | Memory used by programs. |
| `free` | Memory not used for anything. |
| `buff/cache` | Memory Linux uses to keep copies of disk data. This is called the **page cache**. Linux gives it back to programs when they need it. |
| `available` | Memory programs can still use, including the cache Linux can give back. **Read this column, not `free`.** |

When `available` is low (less than about 10% of `total`) and the `used` value on the `Swap` line grows, the system is short of memory.

---

#### Step 9: Check network traffic with `sar -n DEV`

```bash
sar -n DEV 1 1
```

**What this command does:** it shows network traffic for each interface, over 1 second.

| Part | Meaning |
|------|---------|
| `sar` | System activity reporter. Part of the `sysstat` package. |
| `-n DEV` | Network statistics for each device (interface). |
| `1 1` | Interval 1 second, count 1 report. |

**Sample output (shortened):**

```text
IFACE   rxpck/s   txpck/s    rxkB/s    txkB/s   %ifutil
lo         0.00      0.00      0.00      0.00      0.00
enp0s3     4.00      2.00      0.35      0.20      0.00
```

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `IFACE` | Interface name. `lo` is the loopback interface: traffic inside the same machine. |
| `rxpck/s`, `txpck/s` | Packets received and sent per second. |
| `rxkB/s`, `txkB/s` | Kilobytes received and sent per second. |
| `%ifutil` | Percent of the interface speed in use. Close to 100 means the link is full. |

---

#### Step 10: Check TCP connections and errors with `sar -n TCP,ETCP`

```bash
sar -n TCP,ETCP 1 1
```

**What this command does:** it shows TCP connection rates and TCP errors. **TCP** (Transmission Control Protocol) is the network protocol used by most services, such as web servers and databases.

| Part | Meaning |
|------|---------|
| `-n TCP` | TCP (Transmission Control Protocol) statistics: new connections per second. |
| `-n ETCP` | TCP (Transmission Control Protocol) error statistics: retransmissions and failed connections. |
| `1 1` | Interval 1 second, count 1 report. |

**Sample output (shortened):**

```text
active/s passive/s    iseg/s    oseg/s
    0.00      0.00      3.00      2.00

atmptf/s  estres/s retrans/s isegerr/s   orsts/s
    0.00      0.00      0.00      0.00      0.00
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `active/s` | TCP (Transmission Control Protocol) connections this host opened per second. |
| `passive/s` | TCP (Transmission Control Protocol) connections this host accepted per second. |
| `iseg/s` | TCP (Transmission Control Protocol) segments received per second. |
| `oseg/s` | TCP (Transmission Control Protocol) segments sent per second. |

**How to read the output:**

| Column | Meaning | When to worry |
|--------|---------|---------------|
| `active/s` | New outgoing connections per second (this machine connects to another machine). | Compare with your baseline. |
| `passive/s` | New incoming connections per second (another machine connects to this one). | Compare with your baseline. |
| `retrans/s` | TCP (Transmission Control Protocol) segments sent again per second, because no acknowledgement came back. This is called **retransmission**. | Greater than 0 for many seconds. It points to packet loss or a slow network. |
| `orsts/s` | Connection resets sent per second. A **reset** ends a connection immediately. | A sudden increase. |

---

#### Step 11: See the overall summary with `top`

```bash
top -b -n 1 | head -15
```

**What this command does:** it prints one screen of `top` as plain text and exits.

| Part | Meaning |
|------|---------|
| `top` | Shows a live list of processes, sorted by CPU (Central Processing Unit) use. |
| `-b` | Batch mode: print plain text instead of an interactive screen. |
| `-n 1` | Print 1 screen, then exit. |
| `head -15` | Show only the first 15 lines. |

**Sample output (shortened):**

```text
top - 10:17:40 up  1:04,  1 user,  load average: 0.05, 0.10, 0.09
Tasks: 245 total,   1 running, 244 sleeping,   0 stopped,   0 zombie
%Cpu(s):  1.5 us,  0.8 sy,  0.0 ni, 97.7 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   7940.0 total,   5680.2 free,   1322.5 used,   1370.1 buff/cache
MiB Swap:   4095.0 total,   4095.0 free,      0.0 used.   6617.5 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   2214 jegan   20   0 4851232 312400 128840 S   2.0   3.8   0:41.12 gnome-shell
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `USER` | User that owns the process. |
| `PR` | Kernel scheduling priority. |
| `NI` | Nice value, from -20 (highest priority) to 19 (lowest). |
| `VIRT` | Virtual memory reserved by the process. |
| `RES` | Physical memory (RAM) the process uses now. |
| `SHR` | Part of RES that is shared with other processes. |
| `S` | Process state: R running, S sleeping, D waiting for I/O (Input/Output), T stopped, Z zombie. |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `%MEM` | Share of total RAM (Random Access Memory) used. |
| `TIME+` | Total CPU (Central Processing Unit) time used since the process started. |
| `COMMAND` | Program name. |

**How to read the output:** the first 5 lines show the same information as Steps 2, 4 and 8. The process list shows the processes that use the most CPU (Central Processing Unit). In the `S` (state) column, `R` means running and `S` means sleeping (waiting for something). You will study process states in Lab 2.1.

---

#### Step 12: Save all the checks in one script

You will run these checks at the start of every investigation this week. A script runs them all with one command and saves the output in a file.

Create the script:

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh <<'EOF'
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
EOF
```

**What this command does:** it writes all the lines between `<<'EOF'` and the last `EOF` into the file `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh`.

| Part | Meaning |
|------|---------|
| `cat > FILE` | Write the input into FILE. If FILE exists, replace it. |
| `<<'EOF'` ... `EOF` | A **here document**: the lines between the two markers are the input. The quotes around `'EOF'` stop the shell from changing `$` values while it writes the file. |

**What the script does, line by line:**

| Line | Meaning |
|------|---------|
| `#!/usr/bin/env bash` | Run this file with the `bash` shell. |
| `OUT=...` | The output file name. It contains the date and time, for example `first60-20261207-093015.txt`. |
| `{ ... } > "$OUT"` | Send all output from inside the braces to the output file. |
| `for c in ...` | Repeat the next lines once for each command in the list. |
| `echo "### $c"` | Write the command as a heading in the file. |
| `eval "$c" 2>&1` | Run the command. `2>&1` also saves error messages in the file. |

Make the script executable (allowed to run as a program):

```bash
chmod +x ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh
```

| Part | Meaning |
|------|---------|
| `chmod` | Change mode. Changes the permissions of a file. |
| `+x` | Add execute permission. |

A copy of this script is also in the scripts folder: [`first60.sh`](scripts/first60.sh).

---

#### Step 13: Run the script

First, enter your password for `sudo` once, so the script does not stop to ask for it:

```bash
sudo -v
```

`sudo -v` checks your password and remembers it for about 15 minutes.

Now run the script. Do **not** put `sudo` in front of the script. With `sudo`, `~` means `/root` inside the script, and the script cannot find `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence`.

```bash
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh
```

The script runs for about 15 seconds, because `vmstat`, `iostat` and the other tools wait between reports.

**Expected output:**

```text
saved ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/first60-20261207-093015.txt
```

---

#### Step 14: Read the evidence file

List the evidence files:

```bash
ls -l ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/
```

Open the newest file:

```bash
less $(ls -t ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/first60-*.txt | head -1)
```

| Part | Meaning |
|------|---------|
| `ls -t` | List files, newest first. |
| `head -1` | Take only the first name: the newest file. |
| `$( ... )` | Run the command inside the brackets and use its output as text. Here it gives the file name to `less`. |
| `less` | Show a file one screen at a time. Press `Space` for the next screen, `/` to search, `q` to quit. |

**Expected result:** the first line is `### host: sre-lab  time: ...`. After it, there is one `###` heading and its output for each of the 10 commands.

The file name contains the date and time. This has two benefits:

- The files sort in time order.
- You can name the exact file in your investigation report.

---

#### Check your understanding

Answer these questions using your evidence file.

1. What is the 1-minute load average? Is it lower or higher than 4 (the number of CPUs (Central Processing Units))?
2. In the `vmstat` output, what are the values of `r` (runnable tasks), `b` (blocked tasks) and `wa` (waiting for disk)?
3. In the `free -m` output, how much memory is `available`?
4. In the `iostat` output, what is the name of your disk (`sda` or `vda`), and what is its `%util`?
5. Did `dmesg` show any of the problem terms from Step 3?

Keep this file. In Lab 4.1 you will capture a full baseline, and you will compare later evidence files with it.

#### Summary

| Command | Question it answers |
|---------|---------------------|
| `uptime` | Is load going up or down over the last 15 minutes? |
| `sudo dmesg -T \| tail -20` | Did the kernel report out-of-memory kills, disk errors or network problems? |
| `vmstat 1 5` | Are tasks waiting for a CPU (`r` (runnable tasks)) or for I/O (`b` (blocked tasks))? Is the system swapping? |
| `mpstat -P ALL 1 1` | Is one CPU (Central Processing Unit) busy while the others are idle? |
| `pidstat 1 1` | Which processes use the CPU (Central Processing Unit) now? |
| `iostat -xz 1 2` | Are the disks slow (`r_await`, `w_await`) or full (`aqu-sz`)? |
| `free -m` | How much memory is available? |
| `sar -n DEV 1 1` | How much traffic goes through each interface? |
| `sar -n TCP,ETCP 1 1` | How many new connections and retransmissions per second? |
| `top -b -n 1` | Overall summary, and the processes that use the most CPU (Central Processing Unit). |

#### If something goes wrong

| Problem | Fix |
|---------|-----|
| `No such file or directory` when the script saves the file | Run Step 1 again: `mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence` |
| `dmesg: read kernel buffer failed: Operation not permitted` | Use `sudo dmesg`. On Ubuntu, normal users cannot read kernel messages. |
| `mpstat`, `pidstat`, `iostat` or `sar`: `command not found` | Install the `sysstat` package: `sudo apt install -y sysstat` |
| `Permission denied` when you run the script | Run the `chmod` command in Step 12 again: `chmod +x ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh` |

---

### Exercise 1.2: Symptom or root cause?

#### What you will learn

In an investigation you must keep two things apart:

- A **symptom** is what users or monitoring see. For example: "the checkout page takes 4 seconds".
- A **root cause** is the event or condition that produces the symptom. For example: "a cron job started 8 copies of a report script".

A symptom tells you *where to look*. A root cause tells you *what to fix*. **Evidence** is the saved output (from a command, log or graph) that links the two.

In this exercise you will:

1. Read 6 statements from real incidents.
2. Mark each one as S (Symptom) or C (Cause).
3. Write the evidence you would collect next.

This is a paper exercise. You do not run any commands.

#### Before you begin

- Work in pairs.
- Time needed: 15 minutes.

**Terms used in this exercise**

| Term | Meaning |
|------|---------|
| Load average | The average number of tasks running or waiting to run. On a 4-CPU host, a load above 4 means tasks are waiting. |
| Cron job | A command that Linux runs automatically at a fixed time, for example every day at 09:00. |
| `w_await` | From `iostat`: the average time in milliseconds for one disk write, including time in the queue. |
| `gzip` | A program that compresses files. It uses a lot of CPU (Central Processing Unit) and disk I/O (Input/Output) on large files. |
| Log rotation | A scheduled job that closes the current log file, renames it and often compresses it, so log files do not grow forever. |
| OOM killer | Out Of Memory killer. The part of the kernel that stops a process when the system has no free memory left. |

---

#### Step 1: Copy the table

Copy this table into your notes.

| Statement | S (Symptom) or C (Cause) | Evidence you would collect next |
|-----------|--------------------------|---------------------------------|
| Checkout page takes 4 seconds | | |
| Load average is 12 on a 4-CPU host | | |
| A cron job started 8 copies of a report script at 09:00 | | |
| Disk `w_await` is 180 ms (milliseconds) | | |
| The log rotation job ran `gzip` on a 20 GB file on the data disk | | |
| The kernel OOM (Out Of Memory) killer stopped `java` | | |

---

#### Step 2: Mark each statement S (Symptom) or C (Cause)

For each statement, ask this question:

> "Can I ask *why* this happened, and get a more useful answer?"

- If **yes**, the statement is S (Symptom). Something else produced it.
- If **no**, or the answer is "because someone or something started it", the statement is probably C (Cause).

Some statements can be both. For example, a high load average is a cause of slow pages, but it is also a symptom of something that uses the CPUs (Central Processing Units). Write "S (Symptom)" if you still need to ask *why*.

---

#### Step 3: Write the evidence you would collect next

For each S (Symptom), write the command or log you would check to find its cause. For each C (Cause), write the command or log that proves it happened at the time of the problem.

Use the tools from Lab 1.1. Examples of evidence:

| Evidence | What it proves |
|----------|----------------|
| `vmstat 1 5` shows `r` larger than the number of CPUs (Central Processing Units) | Tasks are waiting for a CPU (Central Processing Unit). |
| `pidstat 1 5` shows the processes with the highest `%CPU` | Which processes use the CPU (Central Processing Unit). |
| `iostat -xz 1 5` shows high `w_await` on one disk | Which disk is slow. |
| `sudo dmesg -T \| grep -i "out of memory"` | The time the OOM killer ran, and which process it stopped. |
| `journalctl -u cron --since "09:00"` | Which cron jobs started, and when. |
| `sar -q` for the time of the problem | The load average history, so you can see when it started. |

---

#### Step 4: Compare with another pair

Compare your table with the pair next to you. Discuss each statement where your answers are different. Then I go through the answers with the class.

#### Summary

- Start from the symptom. Do not stop at the first number that looks bad.
- Keep asking *why* until you reach something that a person or a program started or changed.
- For every step, name the evidence (a saved command output or log line) that links one statement to the next.

---

## Module 2: Linux Processes and CPU Behaviour

### Module 2 theory

#### Process lifecycle and states

- A **process** is a running program.
- Every process has a PID (process ID) and a parent process.
- A new process is created in four steps:

| Step | System call | What happens |
|------|-------------|--------------|
| 1 | `fork()` (or `clone()`) | The parent makes a copy of itself. The copy is the child process. |
| 2 | `execve()` | The child replaces its program with a new program, for example `/usr/bin/ls`. |
| 3 | `exit()` | The child finishes and returns an exit code (0 means success). |
| 4 | `wait()` | The parent reads the exit code. The kernel then removes the child completely. |

- If the parent never calls `wait()`, the finished child stays in the process table as a **zombie** (state `Z`).
- A zombie uses no CPU (Central Processing Unit) or memory, but it keeps its PID (Process ID).

- Every process is always in one state.
- `ps` shows it in the `STAT` column:

| State | Name | Meaning |
|-------|------|---------|
| `R` | Running or runnable | On a CPU (Central Processing Unit) now, or ready and waiting for a CPU (Central Processing Unit). |
| `S` | Interruptible sleep | Waiting for an event, such as network data or a timer. Most processes are in this state. |
| `D` | Uninterruptible sleep | Waiting inside the kernel, usually for disk I/O (Input/Output). It cannot be killed until the wait ends. |
| `T` | Stopped | Paused by a signal (for example Ctrl+Z) or by a debugger. |
| `Z` | Zombie | Finished, but the parent has not read the exit code. |
| `I` | Idle | An idle kernel thread. It is not counted in the load average. |

- Many processes in state `D` (uninterruptible sleep, usually waiting for the disk) usually point to a slow disk or a slow network file system.

#### CPU scheduling

- The **scheduler** is the part of the kernel that decides which task runs on which CPU (Central Processing Unit), and for how long.
- A **task** is a process or a thread.
- Linux has several scheduling classes.
- A task in a higher class always runs before a task in a lower class:

| Class | Policies | Used by |
|-------|----------|---------|
| Deadline | `SCHED_DEADLINE` | Special real-time workloads with fixed time budgets. |
| Real-time | `SCHED_FIFO`, `SCHED_RR`, priority 1 to 99 | Audio, industrial control, some kernel threads. |
| Fair | `SCHED_OTHER` (normal), `SCHED_BATCH` | Almost all normal applications. |
| Idle | `SCHED_IDLE` | Work that should run only when nothing else wants the CPU (Central Processing Unit). |

- In the fair class, recent kernels (6.6 and newer, including the 7.0 kernel in your VM (Virtual Machine)) use the **EEVDF** scheduler (Earliest Eligible Virtual Deadline First).
- Its goal is to give each runnable task a fair share of CPU (Central Processing Unit) time, weighted by its priority, and to keep the wait for a CPU (Central Processing Unit) short.

- Each CPU (Central Processing Unit) has its own **run queue**: the list of tasks that are ready to run on that CPU (Central Processing Unit).
- When a run queue has more than one task, tasks wait.
- That waiting is called **scheduler latency** or **run queue latency**.

#### Context switching

- A **context switch** is when a CPU (Central Processing Unit) stops running one task and starts running another.
- The kernel saves the registers of the old task and loads the registers of the new task.

| Type | Cause | Example |
|------|-------|---------|
| Voluntary | The task stops by itself because it must wait. | It waits for a disk read, a lock, or network data. |
| Involuntary | The scheduler takes the CPU (Central Processing Unit) away. | Its time share is used up and another task is waiting. |

- A context switch takes a few microseconds, and it also makes CPU (Central Processing Unit) caches less useful.
- Many voluntary switches point to a task that waits a lot (I/O or locks).
- Many involuntary switches point to too many runnable tasks for the number of CPUs (Central Processing Units).

#### Process priorities

- For normal tasks, the priority is set with the **nice value**, from -20 (highest priority) to 19 (lowest). The default is 0.
- Each step of nice changes the CPU (Central Processing Unit) share by about 25%.
- Example: two busy tasks on one CPU (Central Processing Unit), one with nice 0 and one with nice 5, share the CPU (Central Processing Unit) about 75% to 25%.

| Command | What it does |
|---------|--------------|
| `nice -n 10 CMD` | Start CMD with nice value 10. |
| `renice -n 5 -p PID` | Change the nice value of a running process. |
| `chrt -f 50 CMD` | Start CMD with the real-time `SCHED_FIFO` policy, priority 50. Use with care: a busy real-time task can block normal tasks. |

- Only root can lower a nice value (give a higher priority).

#### Load average

- The **load average** is the average number of tasks that are running, waiting for a CPU (Central Processing Unit), or in state `D` (uninterruptible sleep, usually waiting for the disk), over the last 1, 5 and 15 minutes.
- To read it, divide it by the number of logical CPUs (`nproc`).
- Lab 1.1, Step 2 explains this in detail with examples.

- On Linux, load average includes tasks in state `D` (uninterruptible sleep, usually waiting for the disk).
- So a high load average with idle CPUs (Central Processing Units) often means a disk problem, not a CPU (Central Processing Unit) problem.

#### CPU saturation

| Term | Meaning | How to see it |
|------|---------|---------------|
| Utilisation | How much of the time the CPU (Central Processing Unit) is busy. | `%usr` + `%sys` in `mpstat`, `us` (user time) + `sy` (kernel time) in `vmstat`. |
| Saturation | How much work waits because the CPU (Central Processing Unit) is busy. | `r` (runnable tasks) in `vmstat` larger than the CPU (Central Processing Unit) count, `/proc/pressure/cpu`, `%wait` in `pidstat`. |

- A CPU (Central Processing Unit) can be 100% utilised with no saturation: one task runs and nothing waits. That is fine.
- Saturation is when tasks wait for a CPU (Central Processing Unit), and waiting adds directly to request time.
- For latency, saturation matters more than utilisation.

---

**Tools used in this module**

| Tool                                      | What it is                                                  | Use it when                                                                           |
|-------------------------------------------|-------------------------------------------------------------|---------------------------------------------------------------------------------------|
| `ps`                                      | A snapshot of the process table with the columns you choose | You need a process's state (R, S, D, Z, T), parent, nice value or priority            |
| `/proc/PID/status`, `/proc/PID/schedstat` | Kernel files with live counters for one process             | You want raw numbers: context switches, CPU (Central Processing Unit) time, time spent waiting for a CPU (Central Processing Unit)        |
| `strace`                                  | Traces the system calls a process makes                     | You need to see what a program asks the kernel to do, such as clone, execve and wait4 |
| `stress-ng`                               | Load generator for CPU (Central Processing Unit), memory, I/O (Input/Output) and the scheduler       | You need a controlled workload to practise on                                         |
| `pidstat -w`                              | Per-process context switch rates                            | You suspect a process switches too often or keeps being preempted                     |
| `taskset`                                 | Pins a process to chosen CPUs (Central Processing Units)                               | You want contention on a known CPU (Central Processing Unit) so the effect is easy to see                       |
| `nice`, `renice`, `chrt`                  | Set a process's normal priority or real-time policy         | You want one task to get more or less CPU (Central Processing Unit) than another                                |
| `uptime`, `/proc/pressure/cpu`            | Load average, and CPU (Central Processing Unit) pressure (PSI)                        | You need to know whether tasks are waiting for CPU (Central Processing Unit), not only whether the CPU (Central Processing Unit) is busy  |

### Lab 2.1: Process states

#### What you will learn

Every Linux process is always in one **state**. The state tells you what the process is doing now: running, sleeping, stopped or finished. In this lab you will create one process in each state, then read the state in `ps` and in `/proc`.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1` exists. If not: `mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1`
- Time needed: 20 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| PID | Process ID. A unique number for each process. |
| PPID | Parent process ID. The PID of the process that started this one. |
| Signal | A short message the kernel sends to a process, for example "stop" or "continue". |
| Run queue | The list of tasks that are ready to run and wait for a CPU (Central Processing Unit). |
| `&` | At the end of a command, `&` runs the command in the background, so you get the prompt back at once. |
| `$!` | A shell variable that holds the PID (Process ID) of the last command you started in the background. |

**The five main states**

| Letter | State | Meaning |
|--------|-------|---------|
| `R` | Running or runnable | The process runs on a CPU (Central Processing Unit) now, or waits in the run queue for a CPU (Central Processing Unit). |
| `S` | Interruptible sleep | The process waits for an event, such as a timer or network data. A signal can wake it. |
| `D` | Uninterruptible sleep | The process waits, usually for disk I/O (Input/Output) or a kernel lock. Signals cannot wake it. |
| `T` | Stopped | A signal stopped the process. It does nothing until it gets the `CONT` (continue) signal. |
| `Z` | Zombie | The process has finished, but its parent has not yet read its exit code. |

---

#### Step 1: Go to the lab folder

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1
```

---

#### Step 2: Create an `R` (running) process

```bash
stress-ng --cpu 1 --timeout 300s &>/dev/null &
```

| Part | Meaning |
|------|---------|
| `stress-ng` | A load generator. It creates CPU (Central Processing Unit), memory or I/O (Input/Output) load on purpose. |
| `--cpu 1` | Start 1 worker that uses one CPU (Central Processing Unit) all the time. |
| `--timeout 300s` | Stop after 300 seconds (5 minutes). |
| `&>/dev/null` | Throw away all output (normal output and errors). |
| `&` | Run in the background. |

---

#### Step 3: Create an `S` (sleeping) process

```bash
sleep 600 &
```

`sleep 600` waits 600 seconds and does nothing else. While it waits, it is in state `S` (sleeping).

---

#### Step 4: Create a `T` (stopped) process

```bash
sleep 600 & T_PID=$!; kill -STOP $T_PID
```

| Part | Meaning |
|------|---------|
| `sleep 600 &` | Start another `sleep` in the background. |
| `T_PID=$!` | Save the PID (Process ID) of this `sleep` in the variable `T_PID`. You use it again in Step 8. |
| `kill -STOP $T_PID` | Send the `STOP` signal to that process. `kill` sends any signal, not only "kill". |

---

#### Step 5: Create a `Z` (zombie) process

```bash
bash -c 'sleep 1 & exec sleep 600' &
Z_PARENT=$!
sleep 2
```

**What this command does:**

| Part | Meaning |
|------|---------|
| `bash -c '...' &` | Start a new shell in the background. It runs the commands in the quotes. |
| `sleep 1 &` | The new shell starts a child process, `sleep 1`. The child ends after 1 second. |
| `exec sleep 600` | The shell replaces itself with `sleep 600`. The PID (Process ID) stays the same, so `sleep 600` is now the parent of `sleep 1`. `sleep` never calls `wait()`, so it never reads the exit code of its child. |
| `Z_PARENT=$!` | `$!` is the PID (Process ID) of the last program started with `&`. Save it in `Z_PARENT`. This is the parent, `sleep 600`. |
| `sleep 2` | Wait 2 seconds, so the child has ended. |

After 1 second the child ends. Its parent (`sleep 600`) does not read the exit code, so the child stays in the process table as a zombie for 600 seconds.

**Check:**

```bash
ps -o pid,ppid,stat,comm -C sleep | grep Z
```

**Expected output:**

```text
   4110    4109 Z    sleep
```

You must see one line with `Z`. If you see nothing, wait 2 seconds and run the check again.

**Show the parent and the zombie together:**

```bash
ps -o pid,ppid,stat,cmd -p $Z_PARENT --ppid $Z_PARENT
```

**What this command does:** it shows the parent and its children in one list.

| Part | Meaning |
|------|---------|
| `-o pid,ppid,stat,cmd` | Show these columns. |
| `-p $Z_PARENT` | Show the parent process. |
| `--ppid $Z_PARENT` | Also show every process whose parent is `$Z_PARENT`. This is the child. |

Run it in the same terminal as the Step 5 command. `Z_PARENT` exists only in that terminal.

**Sample output:**

```text
    PID    PPID STAT CMD
 174135  174102 S    sleep 600
 174137  174135 Z    [sleep] <defunct>
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | PID (Process ID) of the process. |
| `PPID` | PID (Process ID) of its parent. |
| `STAT` | Process state. `S` = sleeping, `Z` = zombie. |
| `CMD` | The command. A zombie shows its name in `[ ]` and the word `<defunct>`. |

**How to read the output:**

- Line 1 is the parent, `sleep 600`, in state `S` (sleeping).
- Line 2 is the zombie. Its `PPID` (174135) is the `PID` of the parent. This is how you find the parent of any zombie.

**Other zombies on your VM (Virtual Machine):** `ps aux | grep defunct` may show zombies that are not part of this lab. On my Ubuntu desktop VM I saw `[sd_espeak-ng-mb] <defunct>`. It comes from `speech-dispatcher`, the desktop text-to-speech service. Ignore it. To find your own zombie, check the `PPID`: it must be `$Z_PARENT`.

**What a zombie costs:**

- A zombie uses no CPU (Central Processing Unit) and no memory. Its program has already ended.
- It uses only one slot in the process table: its PID (Process ID) and its exit code.
- A few zombies do no harm. Thousands of zombies can use up all PIDs (Process IDs), and then no new process can start.

**How to remove a zombie:** `kill -9` on the zombie does nothing, because the process has already ended. Stop the parent instead:

```bash
kill $Z_PARENT
```

When the parent ends, `systemd` (PID 1) becomes the new parent of the zombie, reads its exit code, and the zombie goes away. Do not run this now. You need the zombie in Step 7. The Cleanup step removes it.

---

#### Step 6: Create a `D` (uninterruptible sleep) process

```bash
dd if=/dev/zero of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/ddtest bs=4k count=250000 oflag=direct,dsync status=none &
sleep 1
```

| Part | Meaning |
|------|---------|
| `dd` | Copy data from one place to another. |
| `if=/dev/zero` | Input file: `/dev/zero` gives an endless stream of zero bytes. |
| `of=.../ddtest` | Output file. |
| `bs=4k count=250000` | Write 250,000 blocks of 4 KiB (kibibytes, 4,096 bytes): about 1 GB. |
| `oflag=direct,dsync` | Write straight to the disk, without the page cache (`direct`), and wait until the disk confirms each block (`dsync`). Each small write waits for the disk, so `dd` runs for 10 seconds or more, even on a fast disk. On my test VM (Virtual Machine) it ran for about 30 seconds. With large blocks and no `dsync`, a fast SSD (Solid State Drive) writes 3 GB in about 2 seconds, and `dd` ends before you can see it. |
| `status=none` | Do not print progress. |

While `dd` waits for the disk, it is in state `D` (uninterruptible sleep, usually waiting for the disk). This state may show only for a short time, so you may need to run Step 7 more than once.

---

#### Step 7: Read the states with `ps`

```bash
ps -o pid,ppid,stat,ni,pri,wchan:20,comm -u $USER | grep -E 'STAT|stress|sleep|dd'
```

| Part | Meaning |
|------|---------|
| `ps -o ...` | Show only the columns you name. |
| `stat` | The process state, plus extra letters. |
| `ni` | Nice value (priority setting, see Lab 2.4). |
| `pri` | Priority used by the scheduler. |
| `wchan:20` | Wait channel: the kernel function where the process sleeps. 20 characters wide. |
| `comm` | Command name. |
| `-u $USER` | Only processes owned by your user. `$USER` is your Linux user name, for example `jegan`. |
| `grep -E 'STAT\|stress\|...'` | Keep the header line (`STAT`) and the lines for your test processes. |

**Sample output:**

```text
    PID    PPID STAT  NI PRI WCHAN                COMMAND
   4102    3011 SL     0  19 do_wait              stress-ng
   4103    4102 R      0  19 -                    stress-ng-cpu
   4105    3011 S      0  19 hrtimer_nanosleep    sleep
   4107    3011 T      0  19 do_signal_stop       sleep
   4109    3011 S      0  19 hrtimer_nanosleep    sleep
   4110    4109 Z      0  19 -                    sleep
   4112    3011 D      0  19 blk_mq_get_tag       dd
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `PPID` | Parent process ID: the process that started it. |
| `STAT` | Process state: R running, S sleeping, D waiting for I/O (Input/Output), T stopped, Z zombie (extra letters add details). |
| `NI` | Nice value, from -20 (highest priority) to 19 (lowest). |
| `PRI` | Kernel scheduling priority. |
| `WCHAN` | Kernel function where the process is waiting. |
| `COMMAND` | Program name. |

**How to read the output:**

| Process | State | Why |
|---------|-------|-----|
| `stress-ng-cpu` | `R` (running or ready to run) | It uses the CPU (Central Processing Unit) all the time. |
| `sleep` (first) | `S` (sleeping) | It waits for a timer (`hrtimer_nanosleep`). |
| `sleep` (second) | `T` | The `STOP` signal stopped it (`do_signal_stop`). |
| `sleep` (third, PID 4109) | `S` (sleeping) | This is `sleep 600`, the parent of the zombie. It waits for a timer and never reads its child's exit code. |
| `sleep` (PID 4110, PPID 4109) | `Z` (zombie) | This is `sleep 1`. It has exited. Its parent (PID 4109) has not read its exit code. In `ps aux` the same process shows as `[sleep] <defunct>`. |
| `dd` | `D` (uninterruptible sleep, usually waiting for the disk) | It waits for the disk (`blk_mq_get_tag` is in the block layer). |

**Important facts about each state:**

- `D` (uninterruptible sleep, usually waiting for the disk) tasks use no CPU (Central Processing Unit), but they **are counted in the load average**. A high load with idle CPUs (Central Processing Units) often means many `D` (uninterruptible sleep, usually waiting for the disk) tasks (see Lab 2.5).
- `T` (stopped) tasks continue when they get the `CONT` signal: `kill -CONT <PID>`.
- A `Z` (zombie) task uses no CPU (Central Processing Unit) and no memory. It uses only a PID (Process ID) number. You cannot kill a zombie, because it has already exited. Fix or restart the **parent** process.

**Extra letters after the state:**

| Letter | Meaning |
|--------|---------|
| `L` | Some memory pages are locked in RAM (Random Access Memory). |
| `s` | Session leader (for example, a login shell). |
| `+` | In the foreground process group of the terminal. |
| `l` | Multi-threaded (has more than one thread). |
| `<` | High priority (negative nice value). |
| `N` | Low priority (positive nice value). |

---

#### Step 8: Read the state in `/proc`

The kernel shows information about every process in the folder `/proc/<PID>/`. The file `status` contains the state.

```bash
grep -E 'State|Threads|ctxt' /proc/$T_PID/status
```

| Part | Meaning |
|------|---------|
| `$T_PID` | The PID (Process ID) of the stopped `sleep` that you saved in Step 4. Run this step in the same terminal as Step 4. |
| `/proc/<PID>/status` | A text file with the state, memory and counters of that process. |
| `grep -E 'State\|Threads\|ctxt'` | Show only the lines that contain these terms. |

**Sample output:**

```text
State: T (stopped)
Threads:    1
voluntary_ctxt_switches:    1
nonvoluntary_ctxt_switches: 0
```

**How to read the output:**

| Line | Meaning |
|------|---------|
| `State: T (stopped)` | The same state that `ps` showed. `ps` reads it from this file. |
| `Threads: 1` | The process has one thread. |
| `voluntary_ctxt_switches` | How many times the process gave up the CPU (Central Processing Unit) by itself, to wait. You will study this in Lab 2.3. |
| `nonvoluntary_ctxt_switches` | How many times the scheduler took the CPU (Central Processing Unit) away from the process. |

---

#### Cleanup

```bash
pkill stress-ng; pkill -CONT sleep; pkill sleep; pkill dd; rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/ddtest
```

| Command | What it does |
|---------|--------------|
| `pkill stress-ng` | Stop the CPU (Central Processing Unit) load. |
| `pkill -CONT sleep` | Continue the stopped `sleep`, so the next command can end it. |
| `pkill sleep` | Stop all `sleep` processes. When `sleep 600`, the parent of the zombie, ends, the zombie goes away too. |
| `pkill dd` | Stop `dd`. |
| `rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/ddtest` | Delete the test file. |

#### Summary

| State | Uses CPU (Central Processing Unit)? | Counted in load average? | What to do in an investigation |
|-------|-----------|--------------------------|--------------------------------|
| `R` | Yes, or waits for it | Yes | Many `R` (running or ready to run) tasks: check CPU (Central Processing Unit) saturation. |
| `S` | No | No | Normal for most processes. |
| `D` | No | Yes | Many `D` (uninterruptible sleep, usually waiting for the disk) tasks: check disks and storage. |
| `T` | No | No | Find out who stopped it. Continue with `kill -CONT`. |
| `Z` | No | No | Fix the parent process. |

---

### Lab 2.2: Process lifecycle: fork, exec, exit, wait

#### What you will learn

When you type a command in the shell, four steps happen. Each step is a **system call**: a request from a program to the kernel.

| Step | System call | What happens |
|------|-------------|--------------|
| 1. fork | `clone` or `clone3` | The shell makes a copy of itself. The copy is called the **child** process. |
| 2. exec | `execve` | The child replaces its own program with the new program, for example `ls`. |
| 3. exit | `exit_group` | The program finishes and gives an **exit code** (0 means success). |
| 4. wait | `wait4` | The parent (the shell) reads the exit code of the child. |

In this lab you will use `strace` to see these four system calls.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- Time needed: 10 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| System call | A request from a program to the kernel, for example "open this file" or "start a new process". |
| `strace` | A tool that prints the system calls a program makes. |
| Exit code | A number a program returns when it ends. 0 means success. Other numbers mean an error. |
| `SIGCHLD` | A signal the kernel sends to a parent process when one of its children exits. |

---

#### Step 1: Trace a small shell command

```bash
strace -f -e trace=clone,clone3,execve,exit_group,wait4 bash -c 'ls /etc/hostname; true'
```

| Part | Meaning |
|------|---------|
| `strace` | Trace system calls. |
| `-f` | Follow child processes too. Without `-f`, `strace` traces only the first process. |
| `-e trace=...` | Show only these system calls. `top` does not show the others. |
| `bash -c '...'` | Start a new `bash` shell that runs the commands in quotes. |
| `ls /etc/hostname; true` | Two commands. `ls` runs as a child process. `true` is a built-in shell command that does nothing and returns 0. |

**Sample output:**

```text
execve("/usr/bin/bash", ["bash", "-c", "ls /etc/hostname; true"], 0x7ffd... /* 31 vars */) = 0
clone(child_stack=NULL, flags=CLONE_CHILD_CLEARTID|CLONE_CHILD_SETTID|SIGCHLD, child_tidptr=0x7f...) = 5120
strace: Process 5120 attached
[pid  5120] execve("/usr/bin/ls", ["ls", "/etc/hostname"], 0x55d... /* 31 vars */) = 0
/etc/hostname
[pid  5120] exit_group(0)               = ?
[pid  5120] +++ exited with 0 +++
--- SIGCHLD {si_signo=SIGCHLD, si_code=CLD_EXITED, si_pid=5120, si_uid=1000, si_status=0, si_utime=0, si_stime=0} ---
wait4(-1, [{WIFEXITED(s) && WEXITSTATUS(s) == 0}], WNOHANG, NULL) = 5120
exit_group(0)                           = ?
+++ exited with 0 +++
```

---

#### Step 2: Read the output line by line

| Line | Meaning |
|------|---------|
| `execve("/usr/bin/bash", ...)` | `strace` starts `bash`. |
| `clone(...) = 5120` | **fork:** `bash` creates a child process. The return value `5120` is the PID (Process ID) of the child. |
| `[pid 5120] execve("/usr/bin/ls", ...)` | **exec:** the child replaces itself with the program `ls`. Lines that start with `[pid 5120]` come from the child. |
| `/etc/hostname` | The normal output of `ls`. |
| `[pid 5120] exit_group(0)` | **exit:** `ls` finishes with exit code 0. |
| `--- SIGCHLD ...` | The kernel tells the parent (`bash`) that child 5120 has exited (`CLD_EXITED`) with status 0. |
| `wait4(-1, ...) = 5120` | **wait:** `bash` reads the exit code of child 5120. The child is now completely removed. |
| `exit_group(0)` (last) | `bash` itself finishes. |

---

#### Step 3: Connect this lab to Lab 2.1

Between **exit** and **wait**, the child is a **zombie** (state `Z`). Normally this time is very short, because the parent calls `wait4` at once.

In Lab 2.1, the parent `sleep 600` never called `wait`. So the child stayed a zombie for 600 seconds. If you see many zombies on a server, the parent program has a bug: it does not call `wait`.

#### Summary

| System call | Who calls it | Result |
|-------------|--------------|--------|
| `clone` | Parent | A new child process with a new PID (Process ID). |
| `execve` | Child | The child now runs a different program. |
| `exit_group` | Child | The child ends and leaves an exit code. |
| `wait4` | Parent | The parent reads the exit code. The child is removed. |

---

### Lab 2.3: CPU scheduling and context switching

#### What you will learn

A CPU (Central Processing Unit) runs one task at a time. When the kernel takes one task off a CPU (Central Processing Unit) and puts another task on it, this is a **context switch**. There are two types:

| Type | Meaning | A high rate points to |
|------|---------|------------------------|
| **Voluntary** | The task gives up the CPU (Central Processing Unit) by itself, because it must wait for something (disk, network, a lock, a timer). | I/O (Input/Output) waits or lock waits. |
| **Involuntary** | The scheduler takes the CPU (Central Processing Unit) away, because the task's time slice ended and another task is waiting. | CPU (Central Processing Unit) contention: more tasks than CPUs (Central Processing Units). |

In this lab you will measure both types. First with fewer tasks than CPUs (Central Processing Units), then with many more tasks than CPUs (Central Processing Units).

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- Time needed: 20 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Scheduler | The part of the kernel that decides which task runs on which CPU (Central Processing Unit), and for how long. |
| Time slice | The amount of time the scheduler lets a task run before it may switch to another task. |
| Oversubscribed | More tasks want CPU (Central Processing Unit) time than there are CPUs (Central Processing Units). |
| Saturation | A resource has more work than it can do at once, so work waits in a queue. |

---

#### Step 1: Start a light load (fewer workers than CPUs)

```bash
stress-ng --cpu 2 --timeout 60s &
pidstat -w -C stress-ng 1 5
```

| Part | Meaning |
|------|---------|
| `stress-ng --cpu 2` | Start 2 CPU (Central Processing Unit) workers. The VM (Virtual Machine) has 4 CPUs (Central Processing Units), so each worker can have its own CPU (Central Processing Unit). |
| `--timeout 60s` | Stop after 60 seconds. |
| `pidstat -w` | Show context switch rates for each process. |
| `-C stress-ng` | Only processes whose name contains `stress-ng`. |
| `1 5` | Every 1 second, 5 times. |

**Sample output:**

```text
Linux 7.0.0-14-generic (sre-lab)  12/07/2026  _x86_64_    (4 CPU)

09:41:02 AM   UID       PID   cswch/s nvcswch/s  Command
09:41:03 AM  1000      5201      0.00      0.00  stress-ng
09:41:03 AM  1000      5202      0.00      2.00  stress-ng-cpu
09:41:03 AM  1000      5203      0.00      1.00  stress-ng-cpu
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `UID` | Numeric user ID of the owner. |
| `PID` | Process ID of the process. |
| `cswch/s` | Voluntary context switches per second (the task waited for something). |
| `nvcswch/s` | Involuntary context switches per second (the scheduler took the CPU (Central Processing Unit) away). |
| `Command` | Program name. |

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `cswch/s` | Voluntary context switches per second. |
| `nvcswch/s` | Involuntary context switches per second. |

Both values are close to 0. Each worker has a CPU (Central Processing Unit) to itself, so the scheduler does not need to take the CPU (Central Processing Unit) away.

---

#### Step 2: Oversubscribe the CPUs (3 workers for each CPU)

```bash
pkill stress-ng
stress-ng --cpu $(( $(nproc) * 3 )) --timeout 60s &
pidstat -w -C stress-ng 1 5 | tail -6
vmstat 1 5
```

`pkill stress-ng` stops the light load first. Then 3 workers start for each CPU (Central Processing Unit). On the 4-CPU lab VM (Virtual Machine) that is 12 workers. On my 24-CPU laptop it is 72 workers.

**Sample output:**

```text
09:43:11 AM  1000      5310      0.00     95.00  stress-ng-cpu
09:43:11 AM  1000      5311      0.00     88.00  stress-ng-cpu
09:43:11 AM  1000      5312      0.00    101.00  stress-ng-cpu
...

procs -----------memory---------- ---swap-- -----io---- -system-- -------cpu-------
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
12  0      0 5912340  61220 1350112    0    0     0    12 4310 1290 99  1  0  0  0  0
13  0      0 5912120  61220 1350116    0    0     0     0 4288 1305 99  1  0  0  0  0
12  0      0 5911980  61220 1350116    0    0     0     0 4295 1287 99  1  0  0  0  0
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
| `cswch/s` = 0 | The workers never wait for I/O (Input/Output), so they never give up the CPU (Central Processing Unit) by themselves. |
| `nvcswch/s` = about 90 to 100 | The scheduler takes the CPU (Central Processing Unit) away about 100 times per second from each worker, to give other workers a turn. This is **CPU (Central Processing Unit) contention**. |
| `vmstat` `r` = 12 to 13 | 12 or 13 tasks want a CPU (Central Processing Unit). Only 4 can run, so 8 or more tasks wait at every moment. |
| `vmstat` `id` = 0 | The CPUs (Central Processing Units) are never idle. |

**Conclusion:** the CPUs (Central Processing Units) are **saturated**, not only busy. Busy means 100% used. Saturated means 100% used **and** tasks wait in a queue.

---

#### Step 3: Read the scheduler counters for one task

The kernel keeps scheduler counters for each task in `/proc/<PID>/schedstat`.

```bash
P=$(pgrep -n stress-ng-cpu)
cat /proc/$P/schedstat
sleep 5; cat /proc/$P/schedstat
```

| Part | Meaning |
|------|---------|
| `P=$(pgrep -n stress-ng-cpu)` | Save the PID (Process ID) of the newest `stress-ng-cpu` process in the variable `P`. |
| `cat /proc/$P/schedstat` | Print the 3 scheduler counters. |
| `sleep 5` | Wait 5 seconds, then print the counters again. |

**Sample output:**

```text
6893215002 13740925571 2011
8551820443 17102336184 2493
```

**How to read the output:**

| Field | Meaning | Change in 5 seconds |
|-------|---------|---------------------|
| 1 | Total time on a CPU (Central Processing Unit), in nanoseconds. | 8551820443 - 6893215002 = 1.66 seconds |
| 2 | Total time waiting in the run queue, in nanoseconds. | 17102336184 - 13740925571 = 3.36 seconds |
| 3 | Number of time slices (times the task ran on a CPU (Central Processing Unit)). | 482 |

In 5 seconds, the task ran for 1.66 seconds and waited for 3.36 seconds. It waited twice as long as it ran.

This is the most direct proof of CPU (Central Processing Unit) saturation for one process. You will use it again in the Day 1 investigation.

---

#### Cleanup

```bash
pkill stress-ng
```

#### Summary

| Observation | Meaning |
|-------------|---------|
| High `cswch/s` (voluntary) | The task waits often: for disk, network, locks or timers. |
| High `nvcswch/s` (involuntary) | The task loses the CPU (Central Processing Unit) often, because other tasks are waiting. |
| `vmstat` `r` larger than the number of CPUs (Central Processing Units) | CPU (Central Processing Unit) saturation. |
| Field 2 of `schedstat` grows faster than field 1 | The task spends more time waiting for a CPU (Central Processing Unit) than running. |

---

### Lab 2.4: Process priorities and nice

#### What you will learn

When two tasks compete for the same CPU (Central Processing Unit), the scheduler uses the **nice value** to decide how much CPU (Central Processing Unit) time each one gets.

- The nice value goes from **-20** (highest priority) to **19** (lowest priority).
- The default is **0**.
- A normal user can only make a process "nicer" (raise the value). Only root can lower it.

In this lab you will put two tasks on the same CPU (Central Processing Unit), give them different nice values, and measure how the CPU (Central Processing Unit) time is split.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- Time needed: 15 minutes.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Nice value | A number from -20 to 19 that sets a process's share of CPU (Central Processing Unit) time. Lower numbers get more CPU (Central Processing Unit) time. |
| Weight | A number the scheduler gives to each nice value. CPU (Central Processing Unit) time is split in proportion to the weights. |
| Pin (to a CPU (Central Processing Unit)) | Allow a process to run only on chosen CPUs (Central Processing Units). |
| Real-time policy | A scheduling policy (`SCHED_FIFO`, `SCHED_RR`) whose tasks always run before normal tasks. |

---

#### Step 1: Start two tasks on the same CPU

```bash
taskset -c 0 stress-ng --cpu 1 --timeout 120s &>/dev/null &
taskset -c 0 nice -n 10 stress-ng --cpu 1 --timeout 120s &>/dev/null &
sleep 5
```

| Part | Meaning |
|------|---------|
| `taskset -c 0` | Pin the command to CPU (Central Processing Unit) 0. Both tasks must share this one CPU (Central Processing Unit). |
| `stress-ng --cpu 1` | 1 worker that uses a full CPU (Central Processing Unit). |
| `nice -n 10` | Start the second task with nice value 10 (lower priority). |
| `sleep 5` | Wait 5 seconds so both tasks are running. |

---

#### Step 2: Measure the CPU split

```bash
pidstat -u -C stress-ng-cpu 5 1 | tail -3
ps -o pid,ni,pri,psr,pcpu,comm -C stress-ng-cpu
```

| Part | Meaning |
|------|---------|
| `pidstat -u` | CPU (Central Processing Unit) usage per process. |
| `-C stress-ng-cpu` | Only the worker processes. |
| `5 1` | One report over 5 seconds. |
| `ps -o pid,ni,pri,psr,pcpu,comm` | Show PID (Process ID), nice, priority, the CPU (Central Processing Unit) the task last ran on (`psr`), CPU (Central Processing Unit) percent and name. |
| `-C stress-ng-cpu` | Only processes with this name. |

**Sample output:**

```text
Average:     1000      5402   90.40    0.20    0.00    9.40   90.60     -  stress-ng-cpu
Average:     1000      5405    9.00    0.00    0.00   91.00    9.00     -  stress-ng-cpu

    PID  NI PRI PSR %CPU COMMAND
   5402   0  19   0 90.1 stress-ng-cpu
   5405  10   9   0  9.4 stress-ng-cpu
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `NI` | Nice value, from -20 (highest priority) to 19 (lowest). |
| `PRI` | Kernel scheduling priority. |
| `PSR` | CPU (Central Processing Unit) number the process last ran on. |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `COMMAND` | Program name. |

**How to read the output:**

The `pidstat` columns are: `UID`, `PID`, `%usr`, `%system`, `%guest`, `%wait`, `%CPU`, `CPU`, `Command`.

| Value | Meaning |
|-------|---------|
| `PSR` = 0 for both | Both tasks run on CPU (Central Processing Unit) 0. |
| PID (Process ID) 5402, nice 0, `%CPU` 90 | The nice 0 task gets 90% of the CPU (Central Processing Unit). |
| PID (Process ID) 5405, nice 10, `%CPU` 9 | The nice 10 task gets 9% of the CPU (Central Processing Unit). |
| PID (Process ID) 5405, `%wait` 91 | The nice 10 task waited for the CPU (Central Processing Unit) 91% of the time. |

**Why 90% and 10%?** The scheduler gives each nice value a weight:

| Nice value | Weight |
|------------|--------|
| 0 | 1024 |
| 10 | 110 |

CPU (Central Processing Unit) share = own weight / total weight. For nice 0: 1024 / (1024 + 110) = 0.90, or 90%.

Each step of 1 in the nice value changes the CPU (Central Processing Unit) share by about 10% compared with the next level.

---

#### Step 3: Reverse the split with `renice`

Find the PID (Process ID) of the nice 10 task, and give it a higher priority than the other task:

```bash
P10=$(ps -o pid=,ni= -C stress-ng-cpu | awk '$2 == 10 {print $1}'); echo $P10
sudo renice -n -5 -p $P10
```

| Part | Meaning |
|------|---------|
| `renice` | Change the nice value of a running process. |
| `-n -5` | The new nice value: -5. |
| `ps -o pid=,ni= -C stress-ng-cpu` | Print the PID (Process ID) and nice value of each worker, without a heading line (`=`). |
| `awk '$2 == 10 {print $1}'` | Keep the PID (Process ID) of the worker with nice 10. In the sample this is 5405. |
| `-p $P10` | The PID (Process ID) of the process. |
| `sudo` | Needed, because only root can lower a nice value. |

Measure again:

```bash
pidstat -u -C stress-ng-cpu 5 1 | tail -3
```

**Expected result:** now the task with nice -5 gets most of the CPU (Central Processing Unit), and the nice 0 task waits.

---

#### Step 4: Check the scheduling policy (for reference)

```bash
chrt -p $$
```

| Part | Meaning |
|------|---------|
| `chrt -p` | Show the scheduling policy and real-time priority of a process. |
| `$$` | The PID (Process ID) of your current shell. |

**Sample output:**

```text
pid 3011's current scheduling policy: SCHED_OTHER
pid 3011's current scheduling priority: 0
```

**How to read the output:**

| Policy | Meaning |
|--------|---------|
| `SCHED_OTHER` | The normal policy for almost all processes. In kernel 7.0 it uses the EEVDF scheduler (Earliest Eligible Virtual Deadline First). Nice values apply here. |
| `SCHED_FIFO`, `SCHED_RR` | Real-time policies. These tasks always run before normal tasks. |

A busy real-time task can keep all normal tasks off its CPU (Central Processing Unit). This is called **starvation**. If you find an unexpected real-time process on a slow server, investigate it.

---

#### Cleanup

```bash
pkill stress-ng
```

#### Summary

- Nice values set the share of CPU (Central Processing Unit) time **only when tasks compete** for the same CPU (Central Processing Unit).
- Nice 0 against nice 10 gives about 90% against 10%.
- Normal users can raise a nice value. Only root can lower it.
- Real-time tasks always run before normal tasks, whatever the nice value.

---

### Lab 2.5: Load average and CPU saturation

#### What you will learn

- How the load average goes up and down when you add and remove load.
- Why load average is **not** the same as CPU (Central Processing Unit) usage.
- How to measure CPU (Central Processing Unit) saturation directly with **PSI** (Pressure Stall Information).

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The folder `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1` exists.
- Time needed: 20 minutes. Most of the time you wait and watch.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Load average | The average number of tasks that are runnable (state `R` (running or ready to run)) or in uninterruptible sleep (state `D`), over 1, 5 and 15 minutes. |
| Exponentially damped average | An average where recent values count more than old values. Old values never drop out at once. Their effect becomes smaller over time. |
| iowait (`wa`) | Percent of time a CPU (Central Processing Unit) was idle while at least one task waited for disk I/O (Input/Output). |
| PSI | Pressure Stall Information. Kernel files in `/proc/pressure/` that show the percent of time tasks waited for CPU (Central Processing Unit), memory or I/O (Input/Output). |

---

#### Step 1: Check the number of CPUs and the current load

```bash
nproc
uptime
```

`nproc` prints the number of CPUs (Central Processing Units) available. Lab 1.1, Step 2 explains logical CPUs (Central Processing Units), physical cores and how to divide the load by the CPU (Central Processing Unit) count.

**Sample output:**

```text
4
 09:52:00 up  1:12,  2 users,  load average: 0.08, 0.15, 0.10
```

The VM (Virtual Machine) has 4 CPUs (Central Processing Units), and the load is close to 0.

---

#### Step 2: Add CPU load and watch the load average

```bash
stress-ng --cpu $(( $(nproc) * 2 )) --timeout 180s &>/dev/null &
for i in $(seq 6); do uptime; sleep 30; done
```

| Part | Meaning |
|------|---------|
| `stress-ng --cpu $(( $(nproc) * 2 ))` | Twice as many CPU (Central Processing Unit) workers as CPUs (Central Processing Units): 8 on the 4-CPU lab VM (Virtual Machine), 48 on my 24-CPU laptop. |
| `--timeout 180s` | Stop after 3 minutes. |
| `for i in $(seq 6); do ...; done` | Repeat 6 times. |
| `uptime; sleep 30` | Print the load, then wait 30 seconds. |

This loop takes 3 minutes.

**Sample output:**

```text
 09:52:30 up  1:12,  2 users,  load average: 3.71, 1.02, 0.39
 09:53:00 up  1:13,  2 users,  load average: 5.98, 1.87, 0.70
 09:53:30 up  1:13,  2 users,  load average: 7.14, 2.61, 0.99
 09:54:00 up  1:14,  2 users,  load average: 7.66, 3.26, 1.25
 09:54:30 up  1:14,  2 users,  load average: 7.85, 3.83, 1.50
```

**How to read the output:**

- There are 8 runnable tasks all the time, but the 1-minute value needs about 2 minutes to get close to 8. The 1-minute value reaches about 63% of a new level after 1 minute. **Load average is always behind the real state.**
- The 5-minute and 15-minute values go up even more slowly.
- Divide the load by the number of CPUs (Central Processing Units): 7.85 / 4 = about 2. Two tasks want each CPU (Central Processing Unit). This is **CPU (Central Processing Unit) saturation**.
- When the 1-minute value is higher than the 15-minute value, the problem is getting worse. When it is lower, the system is recovering.

---

#### Step 3: Measure CPU pressure with PSI

Start the CPU (Central Processing Unit) load again and read the CPU (Central Processing Unit) pressure file:

```bash
stress-ng --cpu $(( $(nproc) * 2 )) --timeout 60s &>/dev/null &
sleep 20
cat /proc/pressure/cpu
```

**Sample output:**

```text
some avg10=71.32 avg60=58.10 avg300=19.44 total=184220931
full avg10=0.00 avg60=0.00 avg300=0.00 total=0
```

**How to read the output:**

| Field | Meaning |
|-------|---------|
| `some` | Percent of time that **at least one** task waited for a CPU (Central Processing Unit). |
| `full` | Percent of time that **all** tasks waited at the same time. For CPU (Central Processing Unit) at system level, this is always 0. |
| `avg10`, `avg60`, `avg300` | Averages over the last 10, 60 and 300 seconds. |
| `total` | Total waiting time since boot, in microseconds. |

`some avg10=71.32` means that in the last 10 seconds, at least one task was waiting for a CPU (Central Processing Unit) 71% of the time.

PSI (Pressure Stall Information) is often a better saturation signal than the load average:

- It is a percent of time, so you do not need to divide by the number of CPUs (Central Processing Units).
- The 10-second average reacts much faster than the 1-minute load average.

Wait for the load to stop before the next step (60 seconds), or run `pkill stress-ng`.

---

#### Step 4: Create load that is not CPU load

Now create tasks that wait for the disk. First create a 1 GB test file. Then start `fio` to write to it.

**Part A: Create the test file `fio.dat`**

Create the test file with `dd`:

```bash
dd if=/dev/zero of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat bs=1M count=1024 conv=fsync status=progress
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat
```

| Part | Meaning |
|------|---------|
| `dd` | Copies data, one block at a time. Here it creates a file. |
| `if=/dev/zero` | Input file. `/dev/zero` is a special file that returns only zero bytes. |
| `of=.../fio.dat` | Output file. `dd` creates this file. |
| `bs=1M` | Each block is 1 MiB (mebibyte, 1,048,576 bytes). |
| `count=1024` | Write 1024 blocks. 1024 x 1 MiB = 1 GiB. `ls -lh` shows it as `1.0G`. |
| `conv=fsync` | Write all data to the disk before `dd` ends. |
| `status=progress` | Show the progress while `dd` runs. |
| `ls -lh` | Show the file and its size in a human-readable unit. |

**Sample output:**

```text
1024+0 records in
1024+0 records out
1073741824 bytes (1.1 GB, 1.0 GiB) copied, 4.21 s, 255 MB/s
-rw-rw-r-- 1 jegan jegan 1.0G Dec 15 09:55 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `1024+0 records in` / `out` | `dd` read and wrote 1024 full blocks of 1 MiB. `+0` means no partial blocks. |
| `4.21 s, 255 MB/s` | Time taken and write speed. Your numbers will be different. |
| `1.0G` | The test file is ready. |

If `dd` says `No space left on device`, the disk is full. Check the free space with `df -h ~`. Delete the file with `rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat` and try again.

**Part B: Start the disk load**

Start `fio`. It writes to the file from Part A:

```bash
pkill stress-ng
fio --name=dwait --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat --size=1G --rw=randwrite --bs=4k \
    --direct=1 --ioengine=psync --numjobs=$(( $(nproc) + 2 )) --time_based --runtime=120 &> /tmp/fio-dwait.log &
```

| Part | Meaning |
|------|---------|
| `fio` | Flexible I/O (Input/Output) tester. Creates disk load. |
| `--name=dwait` | A name for this test. |
| `--filename=...` | The test file from Part A. |
| `--size=1G` | Use 1 GB of the test file. This is the size of the file from Part A. |
| `--rw=randwrite` | Write to random places in the file. |
| `--bs=4k` | Each write is 4 KiB (kibibytes, 1,024 bytes). |
| `--direct=1` | Write straight to the disk, without the page cache. |
| `--ioengine=psync` | Each write waits until the disk finishes it. |
| `--numjobs=$(( $(nproc) + 2 ))` | The number of CPUs (Central Processing Units) plus 2 processes write at the same time: 6 on the 4-CPU lab VM (Virtual Machine), 26 on my 24-CPU laptop. So the load is higher than the number of CPUs (Central Processing Units). |
| `--time_based --runtime=120` | Run for 120 seconds. |
| `&> /tmp/fio-dwait.log` | Save all messages from `fio`, including errors, in the file `/tmp/fio-dwait.log`. |
| `&` | Run `fio` in the background, so you get the prompt back. |

The `\` at the end of the first line continues the command on the next line.

**Check:** `fio` must be running before you go to Step 5.

```bash
sleep 10
pgrep -c fio
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat
```

| Part | Meaning |
|------|---------|
| `sleep 10` | Wait 10 seconds, so all `fio` jobs have started. |
| `pgrep -c fio` | Count the processes named `fio`. |
| `ls -lh` | Show the test file and its size in a human-readable unit. |

**Sample output:**

```text
7
-rw-rw-r-- 1 jegan jegan 1.0G Dec 15 09:56 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `7` | 1 main `fio` process plus the 6 jobs on the 4-CPU lab VM (Virtual Machine). On my 24-CPU laptop it is 27. |
| `1.0G` | The test file from Part A is still there. |

If `ls` says `No such file or directory`, do Part A again. If `pgrep` prints `0`, `fio` did not start. Read its messages:

```bash
cat /tmp/fio-dwait.log
```

| Message | Fix |
|---------|-----|
| `fio: command not found` | Install it: `sudo apt install -y fio`. Then run Step 4 again. |
| `No such file or directory` | The test file is missing. Do Part A again. |

---

#### Step 5: Compare load with CPU usage

```bash
sleep 60; uptime; vmstat 1 3; mpstat 1 1 | tail -1
```

**Sample output:**

```text
 09:57:40 up  1:18,  2 users,  load average: 4.21, 3.10, 1.88
procs -----------memory---------- ---swap-- -----io---- -system-- -------cpu-------
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
 0  6      0 5101220  64110 2101450    0    0     0 21480 6120 11833  1  6 58 35  0  0
 1  5      0 5101100  64110 2101450    0    0     0 21012 6033 11610  1  5 60 34  0  0
Average:     all    0.75    0.00    5.50   34.75    0.00    0.75    0.00    0.00    0.00   58.25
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
| Load average 4.21 | Higher than the number of CPUs (Central Processing Units). |
| `mpstat` `%idle` 58 | The CPUs (Central Processing Units) are 58% idle. |
| `vmstat` `b` = 5 to 6 | 5 or 6 tasks are blocked, waiting for the disk. These are `D` (uninterruptible sleep, usually waiting for the disk) state tasks. |
| `vmstat` `wa` = 35 | The CPUs (Central Processing Units) were idle 35% of the time while tasks waited for I/O (Input/Output). |

**Conclusion:** the load is high, but the CPUs (Central Processing Units) are mostly idle. The load comes from tasks in state `D` (uninterruptible sleep, usually waiting for the disk), not from CPU (Central Processing Unit) work. **High load with idle CPUs (Central Processing Units) means: look at the disks or at locks, not at the CPU (Central Processing Unit).**

You can confirm with the I/O (Input/Output) pressure file:

```bash
cat /proc/pressure/io
```

The `some avg10` value is high while `fio` runs.

---

#### Cleanup

```bash
pkill fio; rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/fio.dat /tmp/fio-dwait.log
```

#### Summary

| You see | Meaning | Next step |
|---------|---------|-----------|
| Load higher than `nproc`, CPUs (Central Processing Units) 0% idle, `vmstat r` high | CPU (Central Processing Unit) saturation. | Find the busy processes (`pidstat`, `top`). |
| Load higher than `nproc`, CPUs (Central Processing Units) idle, `vmstat b` high, `wa` high | Tasks wait for disk (state `D` (uninterruptible sleep, usually waiting for the disk)). | Check the disks (`iostat`, Day 2). |
| `/proc/pressure/cpu` `some avg10` high | Tasks wait for a CPU (Central Processing Unit) now. | Same as CPU (Central Processing Unit) saturation. |
| 1-minute load higher than 15-minute load | The problem is getting worse. | Act now. |

---

## Module 3: Monitoring System Health

### Module 3 theory

#### Where the numbers come from

- Almost every monitoring tool in this module reads the same kernel files in `/proc`, for example `/proc/stat` (CPU time), `/proc/meminfo` (memory), `/proc/loadavg` (load average) and `/proc/PID/stat` (one process).
- The tools differ in how they show the numbers, not in where they get them.
- When two tools disagree, read the file they both use.

#### Three kinds of tools

| Kind | What it shows | Examples |
|------|---------------|----------|
| Snapshot | The state at one moment. | `ps`, `top -b -n 1` |
| Interval | The change over each interval, for example every second. | `vmstat 1`, `mpstat 1`, `pidstat 1` |
| History | Values saved in the past, so you can see what happened before you logged in. | `sar` (from the sysstat data collector) |

- Interval tools such as `vmstat`, `mpstat` and `iostat` print a first line with averages **since boot**. Ignore that first line.
- Read the lines after it.

#### System-wide, per-CPU and per-process views

| View | Question it answers | Tools |
|------|---------------------|-------|
| System-wide | Is the whole machine busy or waiting? | `vmstat`, `sar -u`, `uptime` |
| Per-CPU | Is one CPU (Central Processing Unit) busy while the others are idle? | `mpstat -P ALL`, `htop` CPU (Central Processing Unit) bars |
| Per-process | Which process uses the resource? | `top`, `htop`, `pidstat`, `ps` |

- A typical order: start system-wide, then go per-CPU or per-process to find who is responsible.

#### CPU time categories

- Tools split CPU (Central Processing Unit) time into the same categories.
- You will see these in `top`, `vmstat`, `mpstat` and `sar`:

| Category | Meaning |
|----------|---------|
| `us` / `%usr` | User code: the application itself. |
| `sy` / `%sys` | Kernel code that runs for processes: system calls, page faults. |
| `ni` / `%nice` | User code of processes with a positive nice value. |
| `wa` / `%iowait` | The CPU (Central Processing Unit) is idle and at least one task waits for disk I/O (Input/Output). This is idle time, not busy time. |
| `hi`, `si` / `%irq`, `%soft` | Time spent handling hardware interrupts and soft interrupts. |
| `st` / `%steal` | Time the hypervisor gave this VM's CPU (Central Processing Unit) to another VM (Virtual Machine). High steal means the host is overloaded. |
| `id` / `%idle` | Nothing to do. |

#### The USE method

A simple checklist for every resource (CPU, memory, disk, network) is the **USE method**, by Brendan Gregg:

| Letter | Check | CPU (Central Processing Unit) example |
|--------|-------|-------------|
| U: Utilisation | How busy is the resource? | `%usr` + `%sys` |
| S: Saturation | How much work waits for it? | `vmstat` `r` (runnable tasks) above the CPU (Central Processing Unit) count |
| E: Errors | Are there error events? | Machine check errors in `dmesg` |

- You will use the USE method again in Module 4 and in every investigation.

---

**Tools used in this module**

| Tool      | What it is                                                                       | Use it when                                                                                        |
|-----------|----------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------|
| `ps`      | One snapshot of the process table with chosen columns                            | You need to identify processes: PID (Process ID), parent, user, state, threads                                  |
| `top`     | Live, refreshing view of CPU (Central Processing Unit), memory and the busiest processes                   | You want to see what is busy now                                                    |
| `htop`    | Interactive `top` with colours, a tree view and mouse support                    | You want to explore process trees or send signals quickly. It saves nothing, so it is not evidence |
| `pidstat` | Per-process CPU (Central Processing Unit), memory, context switch and disk I/O (Input/Output) rates over an interval      | You need per-process numbers over time that you can save as evidence                               |
| `vmstat`  | One line per interval: run queue, blocked tasks, memory, swap, I/O (Input/Output) and CPU (Central Processing Unit) split | You want a quick view of the whole system, first thing on a slow server                        |
| `mpstat`  | Utilisation broken down per CPU (Central Processing Unit)                                                  | You suspect one CPU (Central Processing Unit) is saturated while the average looks fine                                      |
| `sar`     | Collects and reports system activity, live or from history in `/var/log/sysstat` | You need to know what the system did before you logged in                                          |

Start one background load for this whole module, so every tool has something to show. It runs 2 busy workers and 1 worker that wakes up often.

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

### Lab 3.1: ps

#### What you will learn

`ps` (process status) takes **one snapshot** of the process table. You choose the columns. Use it to identify processes: their PID (Process ID), parent, user, state, threads, and the CPU (Central Processing Unit) they last ran on.

In this lab you will:

1. List the busiest processes in the default format.
2. Choose your own columns.
3. List each **thread** of a process.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running. All Module 3 labs (3.1 to 3.7) use it, so every tool has something to show. If you have not started it yet, or it has stopped (it runs for 15 minutes), start it now:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

| Part | Meaning |
|------|---------|
| `--cpu 2 --cpu-load 80` | 2 CPU (Central Processing Unit) workers. Each one keeps one CPU (Central Processing Unit) about 80% busy. |
| `--switch 1` | 1 worker that wakes up and sleeps very often. It creates many context switches. |
| `--timeout 900s` | Stop after 900 seconds (15 minutes). |
| `&>/dev/null &` | Hide all output and run in the background. |

Check that the load is running: `pgrep -a stress-ng`. You should see several `stress-ng` lines.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Thread | A part of a process that the scheduler runs on its own. A process has one or more threads. All threads of a process share its memory. |
| TID | Thread ID. Each thread has its own ID. For the first thread, TID = PID (Process ID). |
| RSS | Resident Set Size. The amount of RAM (Random Access Memory) a process uses now, in KiB. |

---

#### Step 1: List the busiest processes

```bash
ps aux --sort=-%cpu | head -6
```

| Part | Meaning |
|------|---------|
| `a` | Processes of all users. |
| `u` | User-oriented format: shows the user, %CPU (Central Processing Unit), %MEM and more. |
| `x` | Also processes that have no terminal (services). |
| `--sort=-%cpu` | Sort by CPU (Central Processing Unit). The `-` means highest first. |
| `head -6` | Show the header and the first 5 processes. |

Note: `aux` has no `-` in front. This is the older BSD style of options. Both styles work.

---

#### Step 2: Choose your own columns

```bash
ps -eo pid,ppid,user,ni,stat,psr,pcpu,pmem,rss,etime,comm --sort=-pcpu | head -6
```

| Part | Meaning |
|------|---------|
| `-e` | Every process. |
| `-o ...` | Show these columns, in this order. |
| `pid,ppid` | Process ID and parent process ID. |
| `user` | The owner. |
| `ni` | Nice value. |
| `stat` | State (see Lab 2.1). |
| `psr` | The CPU (Central Processing Unit) the process last ran on. |
| `pcpu,pmem` | Percent CPU (Central Processing Unit) and percent memory. |
| `rss` | RAM (Random Access Memory) in use, in KiB. |
| `etime` | Elapsed time since the process started. |
| `comm` | Command name. |

**Sample output:**

```text
    PID    PPID USER      NI STAT PSR %CPU %MEM   RSS     ELAPSED COMMAND
   6012    6010 jegan    0 R      1 79.6  0.0  4528       01:12 stress-ng-cpu
   6013    6010 jegan    0 R      3 79.4  0.0  4528       01:12 stress-ng-cpu
   6022    6020 jegan    0 S      2 21.8  0.0  4480       01:11 stress-ng-switch
   1855    1611 jegan    0 Ssl    0  1.2  3.1 254020    01:20:44 gnome-shell
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `PPID` | Parent process ID: the process that started it. |
| `USER` | User that owns the process. |
| `NI` | Nice value, from -20 (highest priority) to 19 (lowest). |
| `STAT` | Process state: R running, S sleeping, D waiting for I/O (Input/Output), T stopped, Z zombie (extra letters add details). |
| `PSR` | CPU (Central Processing Unit) number the process last ran on. |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `%MEM` | Share of total RAM (Random Access Memory) used. |
| `RSS` | Physical memory (RAM) the process uses now, in KB. |
| `ELAPSED` | Time since the process started. |
| `COMMAND` | Program name. |

**How to read the output:**

- The two `stress-ng-cpu` workers use about 80% CPU (Central Processing Unit) each, on CPUs (Central Processing Units) 1 and 3 (`PSR`).
- They have the same parent (`PPID` 6010).
- `gnome-shell` (the desktop) uses 254 MB of RAM (`RSS` 254020 KiB (kibibytes)).

**Important:** `%CPU` in `ps` is **total CPU (Central Processing Unit) time divided by the lifetime** of the process. A process that was very busy one hour ago, and is idle now, still shows a high `%CPU`. So:

- Use `ps` to identify processes: PID (Process ID), parent, user, state, threads.
- Use `top` or `pidstat` to see CPU (Central Processing Unit) use **now**.

---

#### Step 3: List the threads

```bash
ps -eLo pid,tid,psr,pcpu,comm | grep stress-ng-cpu
```

| Part | Meaning |
|------|---------|
| `-L` | Show one line for each thread, not for each process. |
| `tid` | Thread ID. |
| `grep stress-ng-cpu` | Keep only the worker lines. |

**How to read the output:** each line is one thread. The scheduler runs each thread separately, so threads of one process can run on different CPUs (Central Processing Units) at the same time. For a single-threaded program, `PID` and `TID` are the same.

#### Summary

| Command | Use it to |
|---------|-----------|
| `ps aux --sort=-%cpu` | List the processes with the most CPU (Central Processing Unit) time. |
| `ps -eo <columns>` | Choose the columns you need. |
| `ps -eLo pid,tid,psr,...` | See each thread and the CPU (Central Processing Unit) it last ran on. |

Keep the background load running for the next lab.

---

### Lab 3.2: top

#### What you will learn

`top` shows a **live** view of the system. It refreshes every few seconds. The top part shows load, CPU (Central Processing Unit) and memory. The bottom part lists the busiest processes. In this lab you will learn to read the header and use the keys that change the view.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running. All Module 3 labs (3.1 to 3.7) use it, so every tool has something to show. If you have not started it yet, or it has stopped (it runs for 15 minutes), start it now:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

| Part | Meaning |
|------|---------|
| `--cpu 2 --cpu-load 80` | 2 CPU (Central Processing Unit) workers. Each one keeps one CPU (Central Processing Unit) about 80% busy. |
| `--switch 1` | 1 worker that wakes up and sleeps very often. It creates many context switches. |
| `--timeout 900s` | Stop after 900 seconds (15 minutes). |
| `&>/dev/null &` | Hide all output and run in the background. |

Check that the load is running: `pgrep -a stress-ng`. You should see several `stress-ng` lines.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Interrupt | A signal from hardware (for example, a network card) that makes the CPU (Central Processing Unit) stop and handle an event. |
| Soft interrupt | Work that the kernel delays after a hardware interrupt, and does a little later. |
| Steal time | Time the hypervisor gave your virtual CPU (Central Processing Unit) to another VM (Virtual Machine) or to the host. |

---

#### Step 1: Start top

```bash
top -d 2
```

`-d 2` sets the refresh interval to 2 seconds (the default is 3).

---

#### Step 2: Show one line for each CPU

Inside `top`, press `1`.

**Sample output (header, after pressing `1`):**

```text
top - 10:05:12 up  1:25,  2 users,  load average: 2.31, 2.10, 1.62
Tasks: 241 total,   3 running, 238 sleeping,   0 stopped,   0 zombie
%Cpu0  :  9.1 us,  6.2 sy,  0.0 ni, 84.3 id,  0.0 wa,  0.0 hi,  0.4 si,  0.0 st
%Cpu1  : 80.5 us,  0.3 sy,  0.0 ni, 19.2 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
%Cpu2  : 12.8 us,  9.9 sy,  0.0 ni, 77.3 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
%Cpu3  : 80.1 us,  0.7 sy,  0.0 ni, 19.2 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   7940.2 total,   5711.3 free,   1015.6 used,   1438.9 buff/cache
MiB Swap:   4096.0 total,   4096.0 free,      0.0 used.   6924.6 avail Mem
```

**How to read the CPU (Central Processing Unit) lines:**

| Field | Meaning |
|-------|---------|
| `us` | User: time running program code. |
| `sy` | System: time running kernel code (system calls, drivers). |
| `ni` | Nice: user code of processes with a positive nice value. |
| `id` | Idle. |
| `wa` | I/O (Input/Output) wait: idle while I/O (Input/Output) is in progress. |
| `hi` | Hardware interrupts. |
| `si` | Soft interrupts. |
| `st` | Steal: time the hypervisor gave your virtual CPU (Central Processing Unit) to something else. |

In the sample, CPUs (Central Processing Units) 1 and 3 are 80% busy with user code. These are the two `stress-ng` CPU (Central Processing Unit) workers.

On a laptop VM (Virtual Machine), `st` above 5% means your laptop itself is busy. Close other applications before you measure.

---

#### Step 3: Try the keys

Press each key and watch the change.

| Key | What it does |
|-----|--------------|
| `1` | Show or hide one line for each CPU (Central Processing Unit). |
| `P` | Sort by CPU (Central Processing Unit) use. |
| `M` | Sort by memory use. |
| `H` | Show threads instead of processes. |
| `c` | Show the full command line. |
| `f` | Choose fields. Add `nTH` (number of threads) and `P` (last CPU (Central Processing Unit) used). Press `Space` to select, `q` to go back. |
| `W` | Save the current layout, so `top` starts this way next time. |
| `q` | Quit. |

---

#### Step 4: Save top output as evidence

The interactive screen cannot be saved. Use **batch mode**:

```bash
top -b -n 3 -d 2 > ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/top.txt
```

| Part | Meaning |
|------|---------|
| `-b` | Batch mode: plain text output. |
| `-n 3` | 3 screens, then exit. |
| `-d 2` | 2 seconds between screens. |
| `> FILE` | Save the output in FILE. |

Check the file: `less ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/top.txt`

#### Summary

- Press `1` to see each CPU (Central Processing Unit). The total can hide one busy CPU (Central Processing Unit).
- `us` (user time) high: programs use the CPU (Central Processing Unit). `sy` (kernel time) high: the kernel uses the CPU (Central Processing Unit). `wa` (waiting for disk) high: tasks wait for I/O (Input/Output). `st` (steal time) high: the host is busy.
- Use `top -b -n` when you need to save the output.

Keep the background load running for the next lab.

---

### Lab 3.3: htop

#### What you will learn

`htop` is an interactive version of `top`, with colours, a tree view and mouse support. It is fast for **looking**. It does not save anything to a file, so it is **not evidence**. In this lab you will find a busy group of processes in `htop`, then confirm the numbers with `pidstat`, which you can save.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running. All Module 3 labs (3.1 to 3.7) use it, so every tool has something to show. If you have not started it yet, or it has stopped (it runs for 15 minutes), start it now:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

| Part | Meaning |
|------|---------|
| `--cpu 2 --cpu-load 80` | 2 CPU (Central Processing Unit) workers. Each one keeps one CPU (Central Processing Unit) about 80% busy. |
| `--switch 1` | 1 worker that wakes up and sleeps very often. It creates many context switches. |
| `--timeout 900s` | Stop after 900 seconds (15 minutes). |
| `&>/dev/null &` | Hide all output and run in the background. |

Check that the load is running: `pgrep -a stress-ng`. You should see several `stress-ng` lines.

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Process tree | A view that shows each process under its parent process. |
| Signal | A message to a process, for example `SIGTERM` (please stop) or `SIGKILL` (stop now). |

---

#### Step 1: Start htop

```bash
htop
```

The top part shows one bar for each CPU (Central Processing Unit), plus memory and swap bars. The bottom part lists processes.

---

#### Step 2: Turn on detailed CPU colours

1. Press `F2` (Setup).
2. Choose **Display options**.
3. Tick **Detailed CPU (Central Processing Unit) time (System/IO-Wait/Hard-IRQ/Soft-IRQ/Steal/Guest)**. Use the arrow keys and `Space`.
4. Press `F10` to save and go back.

Now the CPU (Central Processing Unit) bars use different colours for user, system, nice, I/O (Input/Output) wait and steal time. Press `F1` (Help) to see which colour means what.

---

#### Step 3: Use the tree view

Press `F5` (Tree).

Find the `stress-ng` parent processes and the workers under them. You can see at once which workers belong to which parent.

---

#### Step 4: Sort by CPU

1. Press `F5` again to leave the tree view.
2. Press `F6` (Sort by).
3. Choose `PERCENT_CPU` and press `Enter`.

The busiest processes are now at the top.

---

#### Step 5: Hide threads

Press `H` to hide or show user threads. When `htop` does not show threads, each process shows once.

---

#### Step 6: Look at the signal menu (do not send)

1. Select a `stress-ng-switch` process with the arrow keys.
2. Press `F9` (Kill). A list of signals appears.
3. Press `Esc` to close the list without sending a signal.

In a real incident, you can stop a process from here. Do this only when you are sure it is the right process.

Press `q` to quit `htop`.

---

#### Step 7: Confirm with a tool that records

```bash
pidstat -u -C stress-ng 2 3 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/htop-confirm.txt
```

| Part | Meaning |
|------|---------|
| `-u` | CPU (Central Processing Unit) usage. |
| `-C stress-ng` | Only processes whose name contains `stress-ng`. |
| `2 3` | Every 2 seconds, 3 times. |
| `tee FILE` | Show the output and save it in FILE. |

The numbers must match what you saw in `htop`. Now you have evidence in a file.

#### Summary

- Use `htop` to **look** quickly: tree view (`F5`), sort (`F6`), threads (`H`), signals (`F9`).
- `htop` saves nothing. Always confirm with a tool that writes a file, such as `pidstat`.

Keep the background load running for the next lab.

---

### Lab 3.4: pidstat

#### What you will learn

`pidstat` measures each process **over an interval**, for example every 1 second. So it shows what each process does **now**, not since it started. You can save the output in a file as evidence. It can report CPU (Central Processing Unit), memory, context switches, disk I/O (Input/Output) and threads.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running (see Lab 3.1, "Before you begin"). Check with `pgrep -a stress-ng`. If nothing is listed, start it again:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

**Terms used in this lab**

| Term | Meaning |
|------|---------|
| Page fault | The process touched a memory page that is not ready in RAM (Random Access Memory), so the kernel must handle it. A **minor** fault needs no disk read. A **major** fault needs a disk read and is slow. |
| `%wait` | Percent of time a process was ready to run but waited for a CPU (Central Processing Unit). |

---

#### Step 1: CPU use for all active processes

```bash
pidstat -u 1 3
```

| Part | Meaning |
|------|---------|
| `-u` | Report CPU (Central Processing Unit) usage. This is the default. |
| `1 3` | Every 1 second, 3 times. At the end, `pidstat` prints an `Average` block. |

**Sample output:**

```text
10:08:21 AM   UID       PID    %usr %system  %guest   %wait    %CPU   CPU  Command
10:08:22 AM  1000      1855    1.00    0.00    0.00    0.00    1.00     0  gnome-shell
10:08:22 AM  1000      6012   80.00    0.00    0.00    0.00   80.00     1  stress-ng-cpu
10:08:22 AM  1000      6013   79.00    1.00    0.00    1.00   80.00     3  stress-ng-cpu
10:08:22 AM  1000      6022    9.00   12.00    0.00    0.00   21.00     2  stress-ng-switch
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `UID` | Numeric user ID of the owner. |
| `PID` | Process ID of the process. |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%system` | CPU (Central Processing Unit) time in kernel code. |
| `%guest` | CPU (Central Processing Unit) time spent running a virtual machine. |
| `%wait` | Time the task was ready but waited for a CPU (Central Processing Unit). |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `Command` | Program name. |

**How to read the output:**

| Column | Meaning |
|--------|---------|
| `%usr` | Percent of one CPU (Central Processing Unit) spent in program code. |
| `%system` | Percent of one CPU (Central Processing Unit) spent in the kernel for this process. |
| `%wait` | Percent of time the process was ready but waited for a CPU (Central Processing Unit). **This is the saturation signal for one process.** You will use it in the Day 1 investigation. |
| `%CPU` | Total: `%usr` + `%system`. 100 means one full CPU (Central Processing Unit). |
| `CPU` | The CPU (Central Processing Unit) the process ran on. |

`stress-ng-switch` spends more time in the kernel (`%system` 12) than in its own code. It switches all the time, and each switch is kernel work.

---

#### Step 2: Show the threads of one process

```bash
pidstat -t -p $(pgrep -o stress-ng-cpu) 1 2
```

| Part | Meaning |
|------|---------|
| `-t` | Show each thread as well as the process. |
| `-p PID` | Only this process. |
| `pgrep -o stress-ng-cpu` | The PID (Process ID) of the oldest (`-o`) process named `stress-ng-cpu`. |

**How to read the output:** there are two ID columns, `TGID` (the process ID) and `TID` (the thread ID). A `stress-ng-cpu` worker has one thread, so you see one line for the process and one for its thread.

---

#### Step 3: CPU, memory, context switches and disk in one command

```bash
pidstat -u -r -w -d -C stress-ng 2 2
```

| Part | Meaning |
|------|---------|
| `-u` | CPU (Central Processing Unit) usage. |
| `-r` | Memory: page faults per second (`minflt/s`, `majflt/s`), virtual size (`VSZ`), RAM (Random Access Memory) in use (`RSS`). |
| `-w` | Context switches per second: voluntary (`cswch/s`) and involuntary (`nvcswch/s`). See Lab 2.3. |
| `-d` | Disk I/O (Input/Output) per second: `kB_rd/s` (read) and `kB_wr/s` (written). |
| `-C stress-ng` | Only processes whose name contains `stress-ng`. |
| `2 2` | Every 2 seconds, 2 times. |

**How to read the output:** `pidstat` prints one block for each option. Look at the `-w` block: `stress-ng-switch` has a very high `cswch/s`, because it sleeps and wakes all the time.

---

#### Step 4: Save the output as evidence

```bash
pidstat -u -w 1 5 > ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/pidstat-$(date +%H%M).txt
```

The file name contains the current hour and minute, for example `pidstat-1012.txt`.

#### Summary

| Option | Reports |
|--------|---------|
| `-u` | CPU (Central Processing Unit), including `%wait` |
| `-r` | Memory and page faults |
| `-w` | Context switches |
| `-d` | Disk I/O (Input/Output) |
| `-t` | Threads |
| `-p PID` / `-C name` | Only one process / only processes with this name |

Keep the background load running for the next lab.

---

### Lab 3.5: vmstat

#### What you will learn

`vmstat` prints **one line for the whole system** at each interval. One line shows the run queue, blocked tasks, memory, swap, disk I/O (Input/Output), interrupts, context switches and the CPU (Central Processing Unit) split. It is often the first tool to run on a slow server.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running (see Lab 3.1, "Before you begin"). Check with `pgrep -a stress-ng`. If nothing is listed, start it again:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

---

#### Step 1: Run vmstat with wide columns

```bash
vmstat -w 2 5
```

| Part | Meaning |
|------|---------|
| `-w` | Wide output. Large numbers do not push the columns out of line. |
| `2 5` | Every 2 seconds, 5 times. |

**Sample output:**

```text
--procs-- -----------------------memory---------------------- ---swap-- -----io---- -system-- ----------cpu----------
   r    b         swpd         free         buff        cache   si   so    bi    bo   in   cs  us  sy  id  wa  st  gu
   3    0            0      5847120        65220      1405112    0    0     2     9 3561 41280  41   6  53   0   0   0
   2    0            0      5847000        65220      1405116    0    0     0    14 3502 40977  41   6  53   0   0   0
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

**Ignore the first data line.** It shows averages since boot. Read from the second line.

---

#### Step 2: Read each column group

| Group | Column | Meaning |
|-------|--------|---------|
| procs | `r` | Tasks running or waiting for a CPU (Central Processing Unit). Compare with `nproc` (4). |
| procs | `b` | Tasks blocked, usually waiting for disk (state `D` (uninterruptible sleep, usually waiting for the disk)). |
| memory | `swpd` | Swap in use, in KiB. |
| memory | `free` | Unused RAM (Random Access Memory), in KiB. |
| memory | `buff`, `cache` | RAM (Random Access Memory) used for disk buffers and the page cache, in KiB. |
| swap | `si` (swap in), `so` (swap out) | KiB per second swapped in from disk, and out to disk. |
| io | `bi` (blocks read in), `bo` (blocks written out) | Blocks per second read from (`bi` (blocks read in)) and written to (`bo` (blocks written out)) disks. |
| system | `in` | Interrupts per second. |
| system | `cs` | Context switches per second, for the whole system. |
| cpu | `us` (user time), `sy` (kernel time), `id` (idle time), `wa` (waiting for disk), `st` (steal time) | User, system, idle, I/O (Input/Output) wait and steal, in percent. |
| cpu | `gu` | Time spent running guest VMs (Virtual Machines). Always 0 on the lab VM (Virtual Machine). |

**In the sample:**

- `r` is 2 to 3, below 4 CPUs (Central Processing Units). The CPUs (Central Processing Units) are busy but not saturated.
- `cs` is about 41,000 per second. Most of this comes from the `stress-ng --switch` worker.
- `us` (user time) 41 + `sy` (kernel time) 6: about half of the total CPU (Central Processing Unit) is in use. `id` (idle time) 53 confirms it.

---

#### Step 3: See the totals since boot

```bash
vmstat -s | head -12
```

`-s` prints a list of counters and totals since boot: total memory, used memory, active and inactive memory, swap, and more. Use it when you want the memory numbers with a label on each line.

#### Summary

| Question | Column to read |
|----------|----------------|
| Do tasks wait for a CPU (Central Processing Unit)? | `r` compared with `nproc` |
| Do tasks wait for disk? | `b` (blocked tasks) and `wa` (waiting for disk) |
| Is the system swapping? | `si` (swap in), `so` (swap out) |
| Is the CPU (Central Processing Unit) busy with programs or the kernel? | `us` (user time) and `sy` (kernel time) |

Keep the background load running for the next lab.

---

### Lab 3.6: mpstat

#### What you will learn

`mpstat` shows CPU (Central Processing Unit) use **for each CPU (Central Processing Unit)** separately. The total for all CPUs (Central Processing Units) can look healthy while one CPU (Central Processing Unit) is full. In this lab you will see this problem, and also count interrupts.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running (see Lab 3.1, "Before you begin"). Check with `pgrep -a stress-ng`. If nothing is listed, start it again:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

---

#### Step 1: Show each CPU

```bash
mpstat -P ALL 2 1
```

| Part | Meaning |
|------|---------|
| `-P ALL` | One line for each CPU (Central Processing Unit), plus an `all` line. |
| `2 1` | One report over 2 seconds. |

**Sample output (`Average` lines):**

```text
Average:     CPU    %usr   %nice    %sys %iowait    %irq   %soft  %steal  %guest  %gnice   %idle
Average:     all   41.13    0.00    5.88    0.00    0.00    0.25    0.00    0.00    0.00   52.74
Average:       0    3.02    0.00    6.53    0.00    0.00    0.50    0.00    0.00    0.00   89.95
Average:       1   80.40    0.00    0.50    0.00    0.00    0.00    0.00    0.00    0.00   19.10
Average:       2    1.01    0.00   16.08    0.00    0.00    0.50    0.00    0.00    0.00   82.41
Average:       3   80.10    0.00    0.50    0.00    0.00    0.00    0.00    0.00    0.00   19.40
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%nice` | CPU (Central Processing Unit) time in user code of processes with a positive nice value. |
| `%sys` | CPU (Central Processing Unit) time in kernel code. |
| `%iowait` | CPU (Central Processing Unit) idle while a task waits for disk I/O (Input/Output). |
| `%irq` | CPU (Central Processing Unit) time handling hardware interrupts. |
| `%soft` | CPU (Central Processing Unit) time handling soft interrupts. |
| `%steal` | Time the hypervisor gave this CPU (Central Processing Unit) to another VM (Virtual Machine). |
| `%guest` | CPU (Central Processing Unit) time spent running a virtual machine. |
| `%gnice` | CPU (Central Processing Unit) time running a niced virtual machine. |
| `%idle` | CPU (Central Processing Unit) time with nothing to do. |

**How to read the output:**

- The `all` line shows 53% idle. This looks healthy.
- The per-CPU lines show that CPUs (Central Processing Units) 1 and 3 are 80% busy. These are the two `stress-ng` CPU (Central Processing Unit) workers.
- CPU (Central Processing Unit) 2 has high `%sys` (16). The `--switch` worker runs there, and context switches are kernel work.

**Example:** a single-threaded program can use only one CPU (Central Processing Unit). If it uses one CPU (Central Processing Unit) at 100%, the `all` line on a 4-CPU machine shows only 25%. **Always check each CPU (Central Processing Unit) before you say "the CPU (Central Processing Unit) is fine".**

---

#### Step 2: Count interrupts

```bash
mpstat -I SUM 2 1
```

| Part | Meaning |
|------|---------|
| `-I SUM` | Show the total number of interrupts per second, for each CPU (Central Processing Unit). |

**How to read the output:** the `intr/s` column shows interrupts per second. A very high number on one CPU (Central Processing Unit) can mean that one device (for example, a network card) sends all its interrupts to that CPU (Central Processing Unit). You will study interrupts on Day 3 (Lab 11.3).

#### Summary

- `mpstat -P ALL` shows each CPU (Central Processing Unit). Use it whenever the total looks fine but the application is slow.
- One CPU (Central Processing Unit) near 100% while others are idle: look for a single-threaded program.

Keep the background load running for the next lab.

---

### Lab 3.7: sar

#### What you will learn

`sar` (System Activity Reporter) does two things:

1. It reports **live**, like `vmstat` and `mpstat`.
2. It reads **history**. The `sysstat` timer saves system statistics every 10 minutes in `/var/log/sysstat/`. So `sar` can tell you what happened **before you logged in**.

The first question in every incident is: **when did it start?** `sar` history answers it.

#### Before you begin

- You are logged in to the lab VM (Virtual Machine) as `jegan`, in a terminal.
- The Module 3 background load is running (see Lab 3.1, "Before you begin"). Check with `pgrep -a stress-ng`. If nothing is listed, start it again:

```bash
stress-ng --cpu 2 --cpu-load 80 --timeout 900s &>/dev/null &
stress-ng --switch 1 --timeout 900s &>/dev/null &
```

---

#### Step 1: Live CPU use

```bash
sar -u 2 3
```

`-u` reports CPU (Central Processing Unit) use (`%user`, `%nice`, `%system`, `%iowait`, `%steal`, `%idle`). `2 3` means every 2 seconds, 3 times.

---

#### Step 2: Live run queue and load

```bash
sar -q 2 3
```

**Sample output:**

```text
10:12:40 AM   runq-sz  plist-sz   ldavg-1   ldavg-5  ldavg-15   blocked
10:12:42 AM         3       612      2.40      2.21      1.80         0
10:12:44 AM         2       612      2.40      2.21      1.80         0
10:12:46 AM         3       612      2.37      2.21      1.80         0
```

| Column | Meaning |
|--------|---------|
| `runq-sz` | Run queue size: tasks running or waiting for a CPU (Central Processing Unit). Same as `vmstat r`. |
| `plist-sz` | Number of tasks (processes and threads) on the system. |
| `ldavg-1`, `ldavg-5`, `ldavg-15` | Load average over 1, 5 and 15 minutes. |
| `blocked` | Tasks blocked on I/O (Input/Output). Same as `vmstat b`. |

---

#### Step 3: Find the history files

```bash
ls /var/log/sysstat/
```

There is one file for each day, named `saDD`, where `DD` is the day of the month. For example, `sa07` is the 7th.

---

#### Step 4: Read today's CPU history

```bash
sar -u -f /var/log/sysstat/sa$(date +%d) | tail -8
```

| Part | Meaning |
|------|---------|
| `-f FILE` | Read from this history file instead of measuring live. |
| `$(date +%d)` | Today's day of the month, for example `07`. |
| `tail -8` | Show the last 8 lines. |

**Sample output:**

```text
09:40:01 AM     all      0.81      0.00      0.62      0.02      0.00     98.55
09:50:01 AM     all     51.22      0.00      1.10      0.05      0.00     47.63
10:00:01 AM     all     22.10      0.00      4.88      8.91      0.00     64.11
10:10:01 AM     all     41.04      0.00      5.80      0.00      0.00     53.16
Average:        all     28.79      0.00      3.10      2.25      0.00     65.86
```

**How to read the output:**

- The columns are `%user`, `%nice`, `%system`, `%iowait`, `%steal`, `%idle`.
- At 09:40 the system was idle. At 09:50 `%user` jumped to 51%. **The CPU (Central Processing Unit) load started between 09:40 and 09:50.** (This was the Lab 2.5 test.)
- At 10:00 `%iowait` was 8.9%: this was the `fio` disk test in Lab 2.5.
- Each line is an **average over 10 minutes**. Short peaks are smoothed out.

---

#### Step 5: Limit the time window

```bash
sar -q -s 09:00:00 -e 11:00:00
```

| Part | Meaning |
|------|---------|
| `-s 09:00:00` | Start time. |
| `-e 11:00:00` | End time. |

Without `-f`, `sar` reads today's file. To see all statistics at once, use `sar -A`.

---

#### Cleanup

This is the last lab in Module 3. Stop the background load:

```bash
pkill stress-ng
```

#### Summary

| Command | Use it to |
|---------|-----------|
| `sar -u 2 3`, `sar -q 2 3` | Measure CPU (Central Processing Unit) and run queue live. |
| `sar -u -f /var/log/sysstat/saDD` | Read CPU (Central Processing Unit) history for day DD. |
| `sar -q -s HH:MM:SS -e HH:MM:SS` | Look at one time window. |
| `sar -A` | Print every statistic. |

---

## Module 4: Establishing a Performance Baseline

### Module 4 theory

#### Healthy versus abnormal system behaviour

- A number is only "high" or "low" when you compare it with something.
- A load average of 6 can be normal for a 16-CPU database server and a problem for a 4-CPU web server.
- "Abnormal" means different from the normal behaviour of **this** system, at **this** time of day, with **this** amount of traffic.

Compare like with like:

| Compare | Example |
|---------|---------|
| Same system, same time of day | Monday 10:00 today against Monday 10:00 last week. |
| Same workload | 500 requests per second now against 500 requests per second in the baseline. |
| Same measurement | Average against average, 95th percentile against 95th percentile. |

- A **percentile** is the value below which a given percentage of measurements fall.
- The 95th percentile (p95) of response time is 300 ms (milliseconds) when 95% of requests finish in 300 ms (milliseconds) or less. Averages hide slow requests. Percentiles show them.

#### CPU and process baseline metrics

- A **baseline** is a saved set of measurements from a healthy system.
- A useful CPU (Central Processing Unit) and process baseline contains:

| Metric | Tool | What it tells you |
|--------|------|----------------|
| Load average and CPU (Central Processing Unit) count | `uptime`, `nproc` | Overall demand compared with capacity. |
| CPU (Central Processing Unit) time split (us, sy, wa, st, id) | `mpstat`, `sar -u` | Shows what kind of work the CPUs (Central Processing Units) do. |
| Run queue (`r`) and blocked tasks (`b`) | `vmstat 1` | Saturation of CPU (Central Processing Unit) and disk. |
| Context switches and interrupts per second | `vmstat` (`cs` (context switches), `in` (interrupts)) | Changes point to new workload or contention. |
| Top processes by CPU (Central Processing Unit) and memory | `pidstat`, `ps` | Who normally uses the resources. |
| CPU (Central Processing Unit) pressure | `/proc/pressure/cpu` | Time that tasks waited for a CPU (Central Processing Unit). |
| Application numbers | Response time, requests per second, error rate | The link between system numbers and what users see. |

- Record the date, time, workload and system details with every baseline.
- A baseline without context cannot be compared later.

#### Resource utilisation and saturation

| Resource | Utilisation | Saturation |
|----------|-------------|------------|
| CPU (Central Processing Unit) | `%usr` + `%sys` | `vmstat r` above CPU (Central Processing Unit) count, CPU (Central Processing Unit) PSI (Pressure Stall Information) |
| Memory | Used memory, `available` in `free` | Swap in and out (`si` (swap in), `so` (swap out)), memory PSI (Pressure Stall Information), OOM (Out Of Memory) kills |
| Disk | `%util` in `iostat` | `aqu-sz` (queue size), `r_await` and `w_await` rising, I/O (Input/Output) PSI (Pressure Stall Information) |
| Network | Bytes per second against link speed | Dropped packets, retransmissions, full socket queues |

- High utilisation alone is not a problem.
- Saturation is what makes requests slower.

#### Selecting appropriate monitoring tools

Choose the tool from the question you need to answer, not from the tool you know:

| Question | Start with |
|----------|------------|
| Is the system busy at all? | `uptime`, `vmstat 1` |
| Is one CPU (Central Processing Unit) busy and the others idle? | `mpstat -P ALL 1` |
| Which process uses the CPU (Central Processing Unit)? | `pidstat -u 1`, `top` |
| Did it happen before I logged in? | `sar` with `-f` for an earlier file |
| Do tasks wait for CPU (Central Processing Unit)? | `vmstat` `r` (runnable tasks), `pidstat` `%wait`, `/proc/pressure/cpu` |

#### Creating a baseline worksheet

- A **baseline worksheet** is a form where you write the normal values of the key metrics, the tool that produced each value, and a threshold that you will treat as abnormal.
- In Lab 4.1 you capture the data with a script, and in Lab 4.2 you fill the worksheet.
- Keep it with the system documentation, and update it after every major change in hardware, software or traffic.

---

**Tools used in this module**

| Tool                                    | What it is                                                                                              | Use it when                                                          |
|-----------------------------------------|---------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------|
| `baseline.sh` (you write it in Lab 4.1) | Runs `vmstat`, `mpstat`, `pidstat`, `iostat` and `sar` together for a set time and saves each to a file | You need a record of normal to compare an incident against           |
| `nproc`, `free`, `uptime`               | Number of CPUs (Central Processing Units), memory totals and load average                                                          | You need the size of the machine to judge whether a number is high   |
| `awk`                                   | A small text-processing language                                                                        | You want averages or totals from saved tool output                   |
| `stress-ng`                             | Load generator                                                                                          | You want to create a known state, such as CPU (Central Processing Unit) saturation, on purpose |

A baseline is a record of normal. Without it, you cannot say whether 2,000 context switches per second or a load of 1.5 is a problem on this host.

### Lab 4.1: Capture a baseline

#### What you will learn

A **baseline** is a record of normal behaviour. Without it, you cannot say if 2,000 context switches per second, or a load of 1.5, is a problem on this host. In this lab you will write a script that records 5 minutes of healthy behaviour into files. You will compare against these files all week.

#### Before you begin

- No load generators are running. Check with `pgrep -a stress-ng`. If any are listed, run `pkill stress-ng`.
- Time needed: 15 minutes (5 minutes of it is the recording).

Files for this lab (in the [scripts](scripts/) folder): [`baseline.sh`](scripts/baseline.sh). The steps below create the same file with `cat`, so you can use either.

---

#### Step 1: Create the baseline script

```bash
cat > ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh <<'SHEOF'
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
SHEOF
chmod +x ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh
```

**What the script does, line by line:**

| Line | Meaning |
|------|---------|
| `D=${1:-300}` | Duration in seconds. Use the first argument, or 300 (5 minutes). |
| `I=5` | Interval: take a sample every 5 seconds. |
| `C=$((D / I))` | Count: the number of samples. 300 / 5 = 60. |
| `DIR=...` | A new folder for this baseline, named with the date and time. |
| `{ uname -a; nproc; free -m; uptime; } > system.txt` | Save the kernel version, CPU (Central Processing Unit) count, memory and load. |
| `vmstat ... &`, `mpstat ... &`, and so on | Start each tool in the background, so they all record **at the same time**. Each tool writes its own file. |
| `sar -n DEV,TCP,ETCP` | Network traffic, TCP (Transmission Control Protocol) connections and TCP (Transmission Control Protocol) errors. |
| `for f in cpu memory io; do ... done` | For each PSI (Pressure Stall Information) file, print the time and the pressure values every 5 seconds. |
| `wait` | Wait until all background tools finish. |

---

#### Step 2: Run the script for 5 minutes

```bash
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/baseline.sh 300
```

While it runs, use the VM (Virtual Machine) in a normal way: open Firefox, browse one web site, and in another terminal run `apt list --installed | wc -l`. A baseline of a completely idle machine is less useful than one with light normal activity.

**Expected output (after 5 minutes):**

```text
baseline saved in ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-20261207-1020
```

Check the files:

```bash
ls ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-*/
```

You should see: `iostat.txt`, `mpstat.txt`, `pidstat.txt`, `psi-cpu.txt`, `psi-io.txt`, `psi-memory.txt`, `sar-net.txt`, `system.txt`, `vmstat.txt`.

---

#### Step 3: Summarise the baseline

```bash
B=$(ls -d ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-* | tail -1)
awk 'NR>3 {r+=$1; cs+=$12; id+=$15; n++} END {printf "avg r=%.1f  cs/s=%.0f  idle=%.0f%%\n", r/n, cs/n, id/n}' $B/vmstat.txt
grep Average $B/mpstat.txt | head -2
grep -h some $B/psi-cpu.txt | awk '{print $2}' | sort -t= -k2 -n | tail -1
```

| Command | What it does |
|---------|--------------|
| `B=$(ls -d ... \| tail -1)` | Save the path of the newest baseline folder in `B`. |
| `awk 'NR>3 {...}'` | Skip the 2 header lines and the first data line (since boot). Add up column 1 (`r` (runnable tasks)), column 12 (`cs` (context switches)) and column 15 (`id` (idle time)), then print the averages. |
| `grep Average ... \| head -2` | Show the `mpstat` header and the `all` average line. |
| `grep -h some ... \| sort ... \| tail -1` | Find the highest CPU (Central Processing Unit) pressure (`avg10`) seen during the 5 minutes. |

**Sample output:**

```text
avg r=0.4  cs/s=1890  idle=96%
Average:     CPU    %usr   %nice    %sys %iowait    %irq   %soft  %steal  %guest  %gnice   %idle
Average:     all    2.11    0.00    1.05    0.08    0.00    0.10    0.02    0.00    0.00   96.64
avg10=1.42
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%nice` | CPU (Central Processing Unit) time in user code of processes with a positive nice value. |
| `%sys` | CPU (Central Processing Unit) time in kernel code. |
| `%iowait` | CPU (Central Processing Unit) idle while a task waits for disk I/O (Input/Output). |
| `%irq` | CPU (Central Processing Unit) time handling hardware interrupts. |
| `%soft` | CPU (Central Processing Unit) time handling soft interrupts. |
| `%steal` | Time the hypervisor gave this CPU (Central Processing Unit) to another VM (Virtual Machine). |
| `%guest` | CPU (Central Processing Unit) time spent running a virtual machine. |
| `%gnice` | CPU (Central Processing Unit) time running a niced virtual machine. |
| `%idle` | CPU (Central Processing Unit) time with nothing to do. |

**How to read the output:** on this healthy VM (Virtual Machine), on average 0.4 tasks want a CPU (Central Processing Unit), there are about 1,900 context switches per second, and the CPUs (Central Processing Units) are 96% idle. The highest CPU (Central Processing Unit) pressure was 1.42%. Write these numbers down. You need them in Lab 4.2.

#### Summary

- A baseline is a set of files that show normal behaviour, recorded at the same time by several tools.
- Record it on a healthy system, with light normal activity.
- Keep the folder. Every investigation this week compares against it.

---

### Lab 4.2: Fill in the baseline worksheet

#### What you will learn

You will turn the Lab 4.1 files into **one page** of normal values and warning thresholds for this VM (Virtual Machine). A **threshold** is the value at which a metric stops being normal and needs attention.

#### Before you begin

- You finished Lab 4.1, and the baseline folder exists.
- Time needed: 20 minutes.

---

#### Step 1: Open the baseline files

```bash
B=$(ls -d ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/baseline-* | tail -1)
cd $B
ls
```

Use `less <file>` to read each file. Ignore the first data line of `vmstat`, `iostat` and the other interval tools, because it shows averages since boot.

---

#### Step 2: Copy the worksheet

Copy this table into your notes. Fill in the "Your baseline" column from your files.

| Metric | Tool and column | Your baseline | Warning sign on this VM (Virtual Machine) |
|--------|-----------------|---------------|-------------------------|
| Load average (1 min) | `system.txt` (`uptime`) | | above `nproc` for 5 minutes |
| Run queue | `vmstat.txt`, `r` (runnable tasks) | | above `nproc` |
| Blocked tasks | `vmstat.txt`, `b` (blocked tasks) | | above 2 for 1 minute |
| CPU (Central Processing Unit) idle, all CPUs (Central Processing Units) | `mpstat.txt`, `%idle` on the `all` line | | below 20% |
| Busiest single CPU (Central Processing Unit) | `mpstat.txt`, per-CPU lines | | any CPU (Central Processing Unit) above 90% |
| iowait | `mpstat.txt`, `%iowait` | | above 10% |
| Steal | `mpstat.txt`, `%steal` | | above 5% |
| Context switches/s | `vmstat.txt`, `cs` (context switches) | | 5 times baseline |
| CPU (Central Processing Unit) pressure | `psi-cpu.txt`, `some avg10` | | above 20 |
| Memory available | `system.txt`, `free -m` `available` | | below 15% of total |
| Swap in/out | `vmstat.txt`, `si` (swap in), `so` (swap out) | | above 0 for a long time |
| Disk await | `iostat.txt`, `r_await`, `w_await` | | 5 times baseline |
| Disk utilisation | `iostat.txt`, `%util` | | above 80% with rising await |
| TCP (Transmission Control Protocol) retransmits/s | `sar-net.txt`, `retrans/s` | | above 1% of `oseg/s` |

---

#### Step 3: Useful commands to get the numbers

Average of a `vmstat` column (here `cs` (context switches), column 12):

```bash
awk 'NR>3 {s+=$12; n++} END {print s/n}' vmstat.txt
```

Change `$12` to another column number: `$1` = `r` (runnable tasks), `$2` = `b` (blocked tasks), `$7` = `si` (swap in), `$8` = `so` (swap out), `$15` = `id` (idle time), `$16` = `wa` (waiting for disk).

Average line for each disk:

```bash
grep -A3 '^Device' iostat.txt | tail -4
```

TCP (Transmission Control Protocol) retransmissions:

```bash
grep -A1 retrans sar-net.txt | tail -2
```

---

#### Step 4: Keep the worksheet

Keep the worksheet next to you for all investigations this week. When a number in an investigation is far from your baseline, write it down as evidence.

The thresholds in the last column are **starting values for this course VM (Virtual Machine)**. On real servers, set thresholds from your own baseline and from your service targets (for example, "99% of requests in under 200 ms (milliseconds)").

---

### Lab 4.3: Utilisation versus saturation, side by side

#### What you will learn

| Term | Meaning |
|------|---------|
| **Utilisation** | How busy a resource is. 100% CPU (Central Processing Unit) utilisation means the CPUs (Central Processing Units) never rest. |
| **Saturation** | Whether work **waits in a queue** because the resource is full. |

A system can be at 100% utilisation and still healthy, if no work waits. Users notice **saturation**, not utilisation. In this lab you will create two states with the same 100% CPU (Central Processing Unit) utilisation: one healthy and one saturated.

#### Before you begin

- No load generators are running (`pkill stress-ng`).
- Time needed: 10 minutes.

---

#### Step 1: 100% utilisation, no saturation

```bash
stress-ng --cpu $(nproc) --timeout 40s &>/dev/null & sleep 10
vmstat 1 3 | tail -2; head -1 /proc/pressure/cpu
```

| Part | Meaning |
|------|---------|
| `stress-ng --cpu $(nproc)` | One worker for each CPU (Central Processing Unit): 4 on the lab VM (Virtual Machine), 24 on my laptop. |
| `sleep 10` | Wait 10 seconds so the load is stable. |
| `vmstat 1 3 \| tail -2` | 3 samples, show the last 2 (skip the header and the since-boot line). |
| `head -1 /proc/pressure/cpu` | Show only the `some` line of CPU (Central Processing Unit) pressure. |

**Sample output:**

```text
 4  0      0 5903020  65800 1410220    0    0     0     0 4120  480 100  0  0  0  0  0
 4  0      0 5903020  65800 1410220    0    0     0     0 4101  466 100  0  0  0  0  0
some avg10=2.10 avg60=0.70 avg300=0.15 total=19022210
```

**How to read the output:** `us` (user time) is 100 (full utilisation). `r` (runnable tasks) is 4, equal to the number of CPUs (Central Processing Units). CPU (Central Processing Unit) pressure is only 2%. Every worker has a CPU (Central Processing Unit), so almost nothing waits.

---

#### Step 2: Wait for the first load to stop

```bash
sleep 35
```

---

#### Step 3: 100% utilisation, with saturation

```bash
stress-ng --cpu $(( $(nproc) * 4 )) --timeout 40s &>/dev/null & sleep 10
vmstat 1 3 | tail -2; head -1 /proc/pressure/cpu
```

Now there are 4 workers for each CPU (Central Processing Unit). On the lab VM (Virtual Machine), 16 workers share 4 CPUs (Central Processing Units).

**Sample output:**

```text
16  0      0 5901880  65800 1410224    0    0     0     0 4380 1630 100  0  0  0  0  0
17  0      0 5901880  65800 1410224    0    0     0     0 4392 1612 100  0  0  0  0  0
some avg10=91.80 avg60=27.40 avg300=6.03 total=29810110
```

**How to read the output:** `us` (user time) is still 100. But `r` (runnable tasks) is 16 to 17, which is 4 times the number of CPUs (Central Processing Units), and CPU (Central Processing Unit) pressure is 92%. Tasks wait almost all the time.

---

#### Step 4: Compare

| | Step 1 | Step 3 |
|-|--------|--------|
| CPU (Central Processing Unit) utilisation (`us`) | 100% | 100% |
| Run queue (`r`) | 4 | 16 to 17 |
| CPU (Central Processing Unit) pressure (`some avg10`) | 2% | 92% |
| Result | Healthy | Saturated |

**Conclusion:** utilisation tells you how busy the CPUs (Central Processing Units) are. Saturation tells you if work waits. Always check both.

---

### Lab 4.4: Choosing the right tool

#### What you will learn

For each common question in an investigation, there is a good **first tool** to run, and a second tool to **confirm** the answer. In this lab you will practise choosing them.

#### Before you begin

- Time needed: 15 minutes.

---

#### Step 1: Read the tool selection table

| Question | First tool | Confirm with |
|----------|------------|--------------|
| Is the host CPU (Central Processing Unit) saturated? | `vmstat 1` (`r` (runnable tasks) compared with `nproc`) | `/proc/pressure/cpu` |
| Which process uses the CPU (Central Processing Unit) now? | `pidstat -u 1` | `top` |
| Is one process waiting for a CPU (Central Processing Unit)? | `pidstat -u -p PID 1` (`%wait`) | `/proc/PID/schedstat` |
| Is one CPU (Central Processing Unit) busy while the others are idle? | `mpstat -P ALL 1` | `ps -eLo psr,pcpu,comm` |
| When did the problem start? | `sar -u -f` or `sar -q -f` | `journalctl --since` |
| Is it CPU (Central Processing Unit) or I/O (Input/Output)? | `vmstat` (`r` (runnable tasks) against `b` (blocked tasks), `us` (user time)+`sy` (kernel time) against `wa` (waiting for disk)) | `iostat -x` |

---

#### Step 2: Practise with a load you do not know

Ask your partner to start **one** of these loads without telling you which one.

Load C writes to a 512 MB test file, `t.dat`. Your partner creates this file with `dd` before every round, also for load A and load B. This way, you cannot guess the load from the file.

```bash
dd if=/dev/zero of=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat bs=1M count=512 conv=fsync status=progress
ls -lh ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat
```

| Part | Meaning |
|------|---------|
| `dd` | Copies data, one block at a time. Here it creates a file. |
| `if=/dev/zero` | Input file. `/dev/zero` is a special file that returns only zero bytes. |
| `of=.../t.dat` | Output file. `dd` creates this file. |
| `bs=1M` | Each block is 1 MiB (mebibyte, 1,048,576 bytes). |
| `count=512` | Write 512 blocks. 512 x 1 MiB = 512 MiB. `ls -lh` shows it as `512M`. |
| `conv=fsync` | Write all data to the disk before `dd` ends. |
| `status=progress` | Show the progress while `dd` runs. |
| `ls -lh` | Show the file and its size in a human-readable unit. |

**Sample output:**

```text
512+0 records in
512+0 records out
536870912 bytes (537 MB, 512 MiB) copied, 2.10 s, 256 MB/s
-rw-rw-r-- 1 jegan jegan 512M Dec 15 09:55 /home/jegan/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat
```

**How to read the output:**

| Value | Meaning |
|-------|---------|
| `512+0 records in` / `out` | `dd` read and wrote 512 full blocks of 1 MiB. `+0` means no partial blocks. |
| `2.10 s, 256 MB/s` | Time taken and write speed. Your numbers will be different. |
| `512M` | The test file is ready. |

If `dd` says `No space left on device`, the disk is full. Check the free space with `df -h ~`. Delete the file with `rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat` and try again.

Now start one load:

```bash
stress-ng --cpu $(( $(nproc) * 2 )) --timeout 120s &>/dev/null &    # load A
taskset -c 1 stress-ng --cpu 1 --timeout 120s &>/dev/null &         # load B
fio --name=t --filename=$HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat --size=512M --rw=randwrite --bs=4k --direct=1 --numjobs=$(nproc) --time_based --runtime=120 &> /tmp/fio-t.log &   # load C
```

Your partner then checks that the load is running:

- Load A or load B: `pgrep -c stress-ng` prints a number higher than `0`.
- Load C: `pgrep -c fio` prints the number of CPUs plus 1 (1 main process and one job for each CPU). On the 4-CPU lab VM (Virtual Machine) it prints `5`.

If the number is `0`, the load did not start. For load C, read the messages with `cat /tmp/fio-t.log`. If you see `command not found`, install the tools with `sudo apt install -y stress-ng fio`.

Use the table to find out which load it is. Write down:

1. The question you asked first.
2. The first tool you ran and what it showed.
3. The tool you used to confirm.

**Expected results:**

| Load | What you should find |
|------|----------------------|
| A | `vmstat r` about 2 x `nproc` (8 on the lab VM (Virtual Machine)), CPU (Central Processing Unit) pressure high: CPU (Central Processing Unit) saturation. |
| B | `mpstat -P ALL`: CPU (Central Processing Unit) 1 at 100%, other CPUs (Central Processing Units) idle. One single-threaded task. |
| C | `vmstat b` high, `wa` (waiting for disk) high, CPUs (Central Processing Units) mostly idle: disk I/O (Input/Output). |

---

#### Cleanup

```bash
pkill stress-ng; pkill fio; rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/t.dat /tmp/fio-t.log
```

---

## Day 1 Hands-on Investigation: The slow orders API

### The scenario

The orders API (Application Programming Interface) on `sre-lab` normally answers in about 30 ms (milliseconds). Since this morning, users report 200 ms (milliseconds) or more. Nothing was deployed.

Your task: find out whether the cause is CPU (Central Processing Unit) utilisation, process scheduling or system load. Prove it with evidence, and propose a fix.

### What you will learn

- Use the first-60-seconds method (Lab 1.1) to choose which resource to look at.
- Tell three things apart:
  - **CPU (Central Processing Unit) utilisation**: how busy the CPUs (Central Processing Units) are.
  - **Scheduling delay**: how long a process waits for a CPU (Central Processing Unit) before it can run.
  - **System load**: how many tasks are running or waiting.
- Prove which one slows the service, and test a fix.

### Before you begin

- You finished Lab 1.1, so `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh` exists.
- The folders `~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1` and `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence` exist. If not, run `mkdir -p ~/linux-for-site-reliability-engineers-dec2026-malaysia/{Day1,evidence}`.
- Time needed: 60 minutes.

Files for this lab (in the [scripts](scripts/) folder): [`orders-api.py`](scripts/orders-api.py), [`measure.sh`](scripts/measure.sh). The steps below create the same files with `cat`, so you can use either.

**Terms used in this investigation**

| Term | Meaning |
|------|---------|
| API | Application Programming Interface. Here, a small web service that answers HTTP (Hypertext Transfer Protocol) requests. |
| Latency | The time between sending a request and receiving the full answer. |
| Service (systemd) | A program that `systemd`, the Linux service manager, starts and watches. |
| cgroup | Control group. A kernel feature that groups processes so you can measure and limit their CPU (Central Processing Unit), memory and I/O (Input/Output). Each systemd service has its own cgroup. |
| Run queue | The list of tasks that are ready to run and are waiting for a CPU (Central Processing Unit). |
| Nice value | A number from -20 to 19 that sets a process's priority. Lower numbers get more CPU (Central Processing Unit) time. The default is 0. |

---

### Part A: Setup (everyone)

#### Step A1: Create the API program

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1
cat > orders-api.py <<'PYEOF'
#!/usr/bin/env python3
# orders-api.py: a small HTTP service that does a fixed amount of CPU work per request
import hashlib, http.server, socketserver, time
WORK = 60000   # tune so one request takes 20-50 ms on an idle VM
class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        t = time.perf_counter()
        d = b"order"
        for _ in range(WORK):
            d = hashlib.sha256(d).digest()
        body = f"ok work={time.perf_counter()-t:.3f}s\n".encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass
# single-threaded on purpose: one process, one thread, easy to measure
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("127.0.0.1", 8080), Handler) as s:
    s.serve_forever()
PYEOF
```

**What this does:** it creates a small web server in Python. It listens on `127.0.0.1` port `8080`. For every request, it calculates a SHA-256 hash 60,000 times. This is fixed CPU (Central Processing Unit) work, so every request needs the same amount of CPU (Central Processing Unit) time.

The server is **single-threaded**: it handles one request at a time on one CPU (Central Processing Unit).

#### Step A2: Create the measurement script

```bash
cat > measure.sh <<'SHEOF'
#!/usr/bin/env bash
# measure.sh: send N requests, print min/avg/max latency in ms
N=${1:-20}
for i in $(seq "$N"); do
  curl -s -o /dev/null -w '%{time_total}\n' http://127.0.0.1:8080/
done | awk '{ms=$1*1000; s+=ms; if(min==""||ms<min)min=ms; if(ms>max)max=ms}
  END {printf "requests=%d min=%.0fms avg=%.0fms max=%.0fms\n", NR, min, s/NR, max}'
SHEOF
chmod +x orders-api.py measure.sh
```

**What the script does:**

| Part | Meaning |
|------|---------|
| `N=${1:-20}` | The number of requests. Use the first argument, or 20 if you give none. |
| `curl -s` | Send an HTTP (Hypertext Transfer Protocol) request. `-s` (silent) does not show the progress bar. |
| `-o /dev/null` | Throw away the answer body. You only need the time. |
| `-w '%{time_total}\n'` | Print the total time of the request, in seconds. |
| `awk '...'` | Convert each time to milliseconds, then print the minimum, average and maximum. |

#### Step A3: Start the API as a service

```bash
sudo systemd-run --unit=orders-api -p User=$USER $HOME/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/orders-api.py
```

| Part | Meaning |
|------|---------|
| `systemd-run` | Start a command as a temporary (transient) systemd service. |
| `--unit=orders-api` | Name the service `orders-api.service`. |
| `-p User=$USER` | Run the program as your user, not as root. `$USER` is your Linux user name, for example `jegan`. |

The API (Application Programming Interface) now runs like a real background service (a **daemon**), with its own cgroup.

**Expected output:**

```text
Running as unit: orders-api.service; invocation ID: 4f3c1a0e9b6d4c27a1e05f2a9d3c8b71
```

#### Step A4: Measure healthy latency

```bash
./measure.sh 20 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day1-healthy-latency.txt
```

`tee` prints the output on the screen and also saves it in the file.

**Sample output:**

```text
requests=20 min=28ms avg=31ms max=39ms
```

If the average is under 15 ms (milliseconds) or over 60 ms (milliseconds), change the `WORK` value in `orders-api.py`, then restart the service:

```bash
sudo systemctl restart orders-api
```

Now wait. I will start the problem on your VM (Virtual Machine). Do not read ahead to find the cause.

| Version | What happens |
|---------|--------------|
| Trainer version (my laptop, 24 CPUs, 64 GB) | I start the problem on my laptop with the same scripts. They size themselves from the number of CPUs (Central Processing Units) and the RAM (Random Access Memory). I wait about 2 minutes before I show the next step. |
| Trainee version (lab VM (Virtual Machine)) | I start the problem on your VM (Virtual Machine). Wait about 2 minutes, until I tell you to go on. Do not stop any process that you did not start. |

---

### Part B: Investigation steps

Work through the steps in order. Save every output in `~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/`. After each step, write one sentence in your notes: what you saw, and what it rules in or rules out.

#### Step 1: Confirm the symptom

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1
./measure.sh 20 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day1-slow-latency.txt
```

**Sample output:**

```text
requests=20 min=162ms avg=214ms max=297ms
```

**How to read the output:** the average is 214 ms (milliseconds). The healthy average was 31 ms (milliseconds), so the API (Application Programming Interface) is about 7 times slower. Even the fastest request (`min`) is slow, so the problem is constant, not intermittent (not only some of the time).

#### Step 2: Run the first-60-seconds script

```bash
sudo -v
~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1/scripts/first60.sh
```

`sudo -v` asks for your password once, so the script does not stop to ask for it. Do not put `sudo` in front of the script (see Lab 1.1, Step 13).

Open the saved file. Read the `uptime`, `vmstat` and `mpstat` sections first.

```bash
less $(ls -t ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/first60-*.txt | head -1)
```

**Sample output (extract):**

```text
### uptime
 10:48:31 up  2:08,  2 users,  load average: 8.14, 6.02, 3.11

### vmstat 1 5
procs -----------memory---------- ---swap-- -----io---- -system-- -------cpu-------
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
 9  0      0 5822100  66010 1421300    0    0     0     8 4230  910 99  1  0  0  0  0
 8  0      0 5822100  66010 1421300    0    0     0     0 4198  887 100  0  0  0  0  0

### mpstat -P ALL 1 1
Average:     all   99.50    0.00    0.50    0.00    0.00    0.00    0.00    0.00    0.00    0.00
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

| Value | What it tells you |
|-------|-------------------|
| Load average `8.14, 6.02, 3.11` | Load is 8.1 on 4 CPUs (Central Processing Units). The 1-minute value is higher than the 15-minute value, so load is going up. |
| `vmstat` `r` = 8 to 9 | 8 or 9 tasks want a CPU (Central Processing Unit). That is twice the number of CPUs (Central Processing Units). |
| `vmstat` `id` = 0 | The CPUs (Central Processing Units) are never idle. |
| `vmstat` `b`, `wa`, `si`, `so` = 0 | No tasks wait for disk, and the system does not swap. |
| `mpstat` `all` = 99.5 `%usr` | All CPUs (Central Processing Units) are busy with user programs. |

**Conclusion:** this is **CPU (Central Processing Unit) saturation**: there is more CPU (Central Processing Unit) work than CPUs (Central Processing Units). It is not a disk problem and not a memory problem.

#### Step 3: Check if the API itself uses the CPU

First, find the PID (process ID) of the API (Application Programming Interface):

```bash
API=$(systemctl show -p MainPID --value orders-api)
echo $API
```

| Part | Meaning |
|------|---------|
| `systemctl show -p MainPID` | Show the `MainPID` property of the service: the PID (Process ID) of its main process. |
| `--value` | Print only the value, not `MainPID=`. |
| `API=$( ... )` | Save the output in a shell variable called `API`. |

Open a **second terminal** and keep the API (Application Programming Interface) busy:

```bash
cd ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day1 && ./measure.sh 50
```

In the **first terminal**, measure the API (Application Programming Interface) process:

```bash
pidstat -u -p $API 1 5 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day1-pidstat-api.txt
```

| Part | Meaning |
|------|---------|
| `-u` | Report CPU (Central Processing Unit) usage. |
| `-p $API` | Report only this process. |
| `1 5` | Every 1 second, 5 times. |

**Sample output:**

```text
10:51:02 AM   UID       PID    %usr %system  %guest   %wait    %CPU   CPU  Command
10:51:03 AM  1000      7120   15.00    1.00    0.00   84.00   16.00     2  orders-api.py
10:51:04 AM  1000      7120   16.00    0.00    0.00   83.00   16.00     0  orders-api.py
Average:     1000      7120   15.40    0.60    0.00   83.60   16.00     -  orders-api.py
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `UID` | Numeric user ID of the owner. |
| `PID` | Process ID of the process. |
| `%usr` | CPU (Central Processing Unit) time in user code. |
| `%system` | CPU (Central Processing Unit) time in kernel code. |
| `%guest` | CPU (Central Processing Unit) time spent running a virtual machine. |
| `%wait` | Time the task was ready but waited for a CPU (Central Processing Unit). |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `CPU` | CPU (Central Processing Unit) number (or all CPUs (Central Processing Units)). |
| `Command` | Program name. |

**How to read the output:**

- `%CPU` is only 16. The API (Application Programming Interface) is busy with requests, but it gets only 16% of one CPU (Central Processing Unit).
- `%wait` is 84. For 84% of the time, the API (Application Programming Interface) was ready to run but waited for a CPU (Central Processing Unit).

**Conclusion:** the API (Application Programming Interface) does not cause the problem. It is a **victim**: other processes take the CPUs (Central Processing Units).

#### Step 4: Prove the waiting with the scheduler counters

The kernel keeps scheduler counters for every process in `/proc/PID/schedstat`. Keep `measure.sh` running in the second terminal.

```bash
a=$(cat /proc/$API/schedstat); sleep 5; b=$(cat /proc/$API/schedstat)
echo "$a"; echo "$b"
```

This reads the file, waits 5 seconds, and reads it again.

**Sample output:**

```text
41202115510 199230118223 44011
41981402277 203338210004 44620
```

**How to read the output:** the file has 3 numbers.

| Field | Meaning | Change in 5 seconds |
|-------|---------|---------------------|
| 1 | Total time on a CPU (Central Processing Unit), in nanoseconds. | 41981402277 - 41202115510 = 0.78 seconds |
| 2 | Total time waiting in the run queue, in nanoseconds. | 203338210004 - 199230118223 = 4.11 seconds |
| 3 | Number of times the process ran on a CPU (time slices). | 609 |

**Conclusion:** in 5 seconds, the API (Application Programming Interface) ran for 0.78 seconds and waited for 4.11 seconds. For every 1 ms (milliseconds) of work, it waited more than 5 ms (milliseconds). This is **scheduling delay**.

#### Step 5: Find the processes that hold the CPUs

```bash
top -b -n 1 -o %CPU | head -17 | tee ~/linux-for-site-reliability-engineers-dec2026-malaysia/evidence/day1-top.txt
ps -eo pid,ppid,ni,pri,pcpu,etime,cgroup:60,comm --sort=-pcpu | head -10
```

| Part | Meaning |
|------|---------|
| `top -o %CPU` | Sort the `top` list by CPU (Central Processing Unit) use. |
| `ps -eo ...` | List every process (`-e`) with the columns you name (`-o`). |
| `pid,ppid` | Process ID and parent process ID. |
| `ni,pri` | Nice value and priority. |
| `pcpu` | Percent CPU (Central Processing Unit). |
| `etime` | Elapsed time since the process started. |
| `cgroup:60` | The cgroup of the process, 60 characters wide. It shows the systemd service. |
| `comm` | Command name. |
| `--sort=-pcpu` | Sort by CPU (Central Processing Unit), highest first (`-` means descending). |

**Sample output:**

```text
    PID    PPID  NI PRI %CPU     ELAPSED CGROUP                                                       COMMAND
   7301       1  -5  24 47.8       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7305    7301  -5  24 47.6       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7306    7301  -5  24 47.6       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7302    7301  -5  24 47.5       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7303    7301  -5  24 47.5       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7304    7301  -5  24 47.4       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7307    7301  -5  24 47.3       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7308    7301  -5  24 47.2       14:02 0::/system.slice/search-reindex.service                     reindex-worker
   7120       1   0  19  8.1       38:40 0::/system.slice/orders-api.service                         orders-api.py
```

**Column headings in this output:**

| Column | Meaning |
|--------|---------|
| `PID` | Process ID of the process. |
| `PPID` | Parent process ID: the process that started it. |
| `NI` | Nice value, from -20 (highest priority) to 19 (lowest). |
| `PRI` | Kernel scheduling priority. |
| `%CPU` | Share of one CPU (Central Processing Unit) used. 100 means one full CPU (Central Processing Unit). |
| `ELAPSED` | Time since the process started. |
| `CGROUP` | The cgroup that the process belongs to. |
| `COMMAND` | Program name. |

**How to read the output:**

- There are 8 `reindex-worker` processes in the `search-reindex.service` cgroup.
- Each one wants a full CPU (Central Processing Unit). 8 processes share 4 CPUs (Central Processing Units), so each gets about half a CPU (47%).
- Their nice value is `-5`. The API (Application Programming Interface) has nice `0`. So the workers have a higher priority than the API (Application Programming Interface).
- They started 14 minutes ago (`ELAPSED 14:02`). That matches the time the complaints started.

#### Step 6: Confirm when it started and what started it

```bash
systemctl status search-reindex --no-pager | head -12
journalctl -u search-reindex --no-pager | head -5
sar -q -s $(date -d '-1 hour' +%H:%M:00) | tail -8
```

| Part | Meaning |
|------|---------|
| `systemctl status` | Show the state of a service: when it started, its PID (Process ID), CPU (Central Processing Unit) and memory use. |
| `--no-pager` | Print all output directly, without `less`. |
| `journalctl -u search-reindex` | Show log messages for this service (unit). |
| `sar -q` | Show run queue and load average history from the `sysstat` records. |
| `-s $(date -d '-1 hour' +%H:%M:00)` | Start the report from 1 hour ago. |

**Sample output:**

```text
● search-reindex.service - /usr/local/bin/reindex-worker
     Loaded: loaded (/run/systemd/transient/search-reindex.service; transient)
  Transient: yes
     Active: active (running) since Mon 2026-12-07 10:34:29 +08; 14min ago
   Main PID: 7301 (reindex-worker)
      Tasks: 8 (limit: 9302)
     Memory: 31.2M (peak: 31.6M)
        CPU: 53min 41.102s
     CGroup: /system.slice/search-reindex.service
             ├─7301 /usr/bin/python3 /usr/local/bin/reindex-worker
...
Dec 07 10:34:29 sre-lab systemd[1]: Started search-reindex.service - /usr/local/bin/reindex-worker.
```

**How to read the output:**

- `Active: ... since 10:34:29`: the service started at 10:34:29. The first slow requests came at the same time.
- `CPU: 53min` in 14 minutes of clock time: 53 / 14 = about 3.8 CPUs (Central Processing Units). The job uses almost the whole VM (Virtual Machine).
- In the `sar -q` output, look for the time when `runq-sz` (run queue size) and `ldavg-1` went up. It must match 10:34.

#### Step 7: Test a fix and measure again

Try one option, measure, then try the other.

**Option A: lower the priority of the batch job.** This is easy to undo, and the job keeps running.

```bash
for p in $(pgrep reindex-worker); do sudo renice -n 19 -p $p; done
./measure.sh 20
```

| Part | Meaning |
|------|---------|
| `pgrep reindex-worker` | Print the PID (Process ID) of every process named `reindex-worker`. |
| `for p in ...; do ...; done` | Run the command once for each PID (Process ID). |
| `renice -n 19 -p $p` | Change the nice value of process `$p` to 19, the lowest priority. |

**Sample output:**

```text
7301 (process ID) old priority -5, new priority 19
...
requests=20 min=33ms avg=41ms max=58ms
```

**Option B: limit the batch job to 1 CPU (Central Processing Unit) with the cgroup CPU (Central Processing Unit) controller.**

```bash
sudo systemctl set-property --runtime search-reindex.service CPUQuota=100%
./measure.sh 20
cat /sys/fs/cgroup/system.slice/search-reindex.service/cpu.max
```

| Part | Meaning |
|------|---------|
| `systemctl set-property` | Change a setting of a running service. |
| `--runtime` | The change is lost at reboot. Use this for a test. |
| `CPUQuota=100%` | The service can use at most 100% of one CPU (Central Processing Unit) in total, for all its processes together. |
| `cpu.max` | The cgroup file where the kernel stores the CPU (Central Processing Unit) limit. |

**Sample output:**

```text
requests=20 min=30ms avg=33ms max=40ms
100000 100000
```

**How to read the output:**

- `cpu.max` shows `100000 100000`: the cgroup can use 100,000 microseconds (100 ms (milliseconds)) of CPU (Central Processing Unit) in every 100 ms (milliseconds) period. That is one CPU (Central Processing Unit).
- With Option B, latency returns to the healthy value (33 ms (milliseconds)), because the API (Application Programming Interface) no longer competes for 3 of the 4 CPUs (Central Processing Units).
- With Option A, latency is much better (41 ms (milliseconds)), but the API (Application Programming Interface) still shares the CPUs (Central Processing Units) with 8 busy processes.

#### Step 8: Write your findings

Copy this table into your notes and fill it in. You will use the full incident report template on Day 5.

| Item | Your finding |
|------|--------------|
| Symptom | API (Application Programming Interface) latency avg 214 ms (milliseconds), baseline 31 ms (milliseconds) |
| Start time | 10:34:29 (from the journal and `sar`) |
| Category | CPU (Central Processing Unit) utilisation, process scheduling, or system load? |
| Root cause | |
| Evidence files | |
| Fix applied | |
| Result after fix | |
| Prevention | |

---

### Cleanup

```bash
sudo systemctl stop search-reindex orders-api
```

This stops both services. Because they were started with `systemd-run`, systemd removes them completely when they stop.

---
