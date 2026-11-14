#!/bin/bash
# Character sheet facts, one "key value..." per line.
echo "cpu $(nproc) $(awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo)"
awk '/^MemTotal/ {printf "ram %d\n", $2 / 1048576 + 0.5}' /proc/meminfo
command -v nvidia-smi >/dev/null && echo "gpu $(nvidia-smi --query-gpu=memory.total,name --format=csv,noheader,nounits 2>/dev/null | head -1 | sed 's/, / /')"
echo "hz $(hyprctl -j monitors 2>/dev/null | jq -r '[.[].refreshRate] | max | floor')"
echo "pkgs $(pacman -Qq 2>/dev/null | wc -l)"
echo "up $(cut -d. -f1 /proc/uptime)"
echo "kernel $(uname -r)"
echo "free $(df -B1G --output=avail / | tail -1 | tr -d ' ')"
for h in /sys/class/hwmon/hwmon*; do
  case $(<"$h/name") in k10temp|coretemp) echo "temp $(( $(<"$h/temp1_input") / 1000 ))"; break ;; esac
done
echo "user $(id -un)"
echo "host $(cat /proc/sys/kernel/hostname)"
