# Reset and troubleshooting

## Reset the VM after the labs

```bash
sudo trace-cmd reset
sudo capstone-fault clear 2>/dev/null
for u in orders-api search-reindex checkout session-cache fdleak leaky memhog slowio team-a team-b noisy logsvc shop backup-job analytics; do
  sudo systemctl stop $u 2>/dev/null; sudo systemctl reset-failed $u 2>/dev/null
done
sudo ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day2/scripts/netlab.sh down 2>/dev/null
IF=$(ip route show default | awk '{print $5; exit}'); sudo tc qdisc del dev $IF root 2>/dev/null
docker rm -f c1 busy memhold memtest 2>/dev/null
pkill stress-ng; pkill fio
swapon --show                      # swap must be listed; if not: sudo swapon -a
rm -f ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day*/*.dat ~/linux-for-site-reliability-engineers-dec2026-malaysia/Day4/*.data
```

VirtualBox users can also restore the `lab-ready` snapshot from the Setup Guide, section 16.

## Troubleshooting

| Problem                                                                      | Fix                                                                                                          |
|------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------|
| `WARNING: perf not found for kernel 7.0.0-xx`                                | The kernel was updated. `sudo apt install -y "linux-tools-$(uname -r)" "linux-headers-$(uname -r)"`          |
| `perf` shows `<not supported>` for cycles or instructions                    | Expected in VirtualBox and UTM. Use `-e cpu-clock` and software events                                       |
| `perf report` shows hex addresses                                            | Binary stripped or no debug info. Rebuild with `-g`, or check `DEBUGINFOD_URLS` (Lab 15.2)                   |
| `perf record` call stacks stop early                                         | Program built without frame pointers. Rebuild with `-fno-omit-frame-pointer`, or use `--call-graph dwarf`    |
| `Permission denied` on `perf` as trainee                                     | Check `cat /proc/sys/kernel/perf_event_paranoid` is 1 (Setup Guide 14.2)                                     |
| `/sys/kernel/tracing` is empty                                               | `sudo mount -t tracefs nodev /sys/kernel/tracing`                                                            |
| `echo ... > trace_marker: Permission denied`                                 | You are not root. Use `sudo -s` or run the program with `sudo`                                               |
| Trace output lost events (`entries-written` larger than `entries-in-buffer`) | Increase buffer: `trace-cmd record -b 20000 ...`, or filter more events                                      |
| bpftrace syntax error near `args.`                                           | Older bpftrace: use `args->field`                                                                            |
| bpftrace uprobe: "Could not resolve symbol"                                  | Use the absolute path of the binary, built with symbols                                                      |
| `tc: RTNETLINK answers: File exists`                                         | A qdisc is already there. Use `tc qdisc replace ...` or delete first                                         |
| `Module sch_netem not found`                                                 | `sudo apt install -y "linux-modules-extra-$(uname -r)"`                                                      |
| Terminal or desktop killed during memory labs                                | systemd-oomd acted. Run memory loads with `systemd-run` as shown; check `journalctl -u systemd-oomd`         |
| `swapon --show` empty after Lab 5.4                                          | `sudo swapon -a`                                                                                             |
| `docker: permission denied`                                                  | Log out and in again after `usermod -aG docker trainee` (Setup Guide Group 7)                                |
| Numbers jump or timings look wrong                                           | The laptop slept, or steal time is high. Check `mpstat` %steal, close other laptop apps, keep the charger in |
