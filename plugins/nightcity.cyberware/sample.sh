#!/bin/bash
# One line per reading for the cyberware widget: cpu jiffies, memory, temps, gpu.
read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
echo "cpu $((user + nice + system + irq + softirq + steal)) $((idle + iowait))"
awk '/^MemTotal/ {t=$2} /^MemAvailable/ {a=$2} END {print "mem", t, a}' /proc/meminfo
for h in /sys/class/hwmon/hwmon*; do
  if [[ $(<"$h/name") == k10temp || $(<"$h/name") == coretemp ]]; then
    echo "temp $(( $(<"$h/temp1_input") / 1000 ))"
    break
  fi
done
if command -v nvidia-smi >/dev/null; then
  echo "gpu $(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -1)"
fi
