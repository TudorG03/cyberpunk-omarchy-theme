#!/bin/bash
# Full readout for the cyberware panel. One record per line:
#   core <n> <busy> <idle>          per-thread jiffies (deltas computed by the panel)
#   mem <total_kb> <avail_kb>
#   disk <used_bytes> <size_bytes>
#   net <rx_bytes> <tx_bytes>       summed over physical interfaces
#   gpu <util%> <vram_used_mib> <vram_total_mib> <temp_c> <name...>
#   temp <c>
#   up <seconds>
#   proc <cpu%> <mem%> <comm>       top five by CPU
awk '/^cpu[0-9]/ { n = substr($1, 4); print "core", n, $2 + $3 + $4 + $7 + $8 + $9, $5 + $6 }' /proc/stat
awk '/^MemTotal/ {t=$2} /^MemAvailable/ {a=$2} END {print "mem", t, a}' /proc/meminfo
df -B1 --output=used,size / | awk 'NR == 2 {print "disk", $1, $2}'
awk -F'[: ]+' 'NR > 2 && $2 !~ /^(lo|docker|veth|br-|virbr|tailscale|wg)/ {rx += $3; tx += $11} END {print "net", rx, tx}' /proc/net/dev
if command -v nvidia-smi >/dev/null; then
  nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,name --format=csv,noheader,nounits 2>/dev/null |
    head -1 | awk -F', ' '{print "gpu", $1, $2, $3, $4, $5}'
fi
for h in /sys/class/hwmon/hwmon*; do
  case $(<"$h/name") in k10temp|coretemp) echo "temp $(( $(<"$h/temp1_input") / 1000 ))"; break ;; esac
done
echo "up $(cut -d. -f1 /proc/uptime)"
ps -eo pcpu=,pmem=,comm= --sort=-pcpu | head -5 | awk '{print "proc", $1, $2, $3}'
