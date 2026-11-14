#!/bin/bash
# Prints the windows on the focused workspace, then one "proc" line per window pid:
#   proc <pid> <rss_kb> <threads> <age_seconds> <comm>
# and a "sys" line with host facts for the footer.
clients=$(hyprctl -j clients 2>/dev/null)
ws=$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // 1')
echo "$clients" | jq -c --argjson ws "${ws:-1}" '[.[] | select(.workspace.id == $ws and .mapped and (.hidden | not))]'
uptime_s=$(cut -d' ' -f1 /proc/uptime | cut -d. -f1)
hz=$(getconf CLK_TCK)
for pid in $(echo "$clients" | jq -r --argjson ws "${ws:-1}" '.[] | select(.workspace.id == $ws) | .pid' | sort -u); do
  [[ -r /proc/$pid/status ]] || continue
  rss=$(awk '/^VmRSS/ {print $2}' /proc/$pid/status)
  thr=$(awk '/^Threads/ {print $2}' /proc/$pid/status)
  start=$(awk '{print $22}' /proc/$pid/stat 2>/dev/null)
  comm=$(cat /proc/$pid/comm 2>/dev/null)
  echo "proc $pid ${rss:-0} ${thr:-0} $((uptime_s - ${start:-0} / hz)) ${comm:-?}"
done
echo "sys $(cat /proc/sys/kernel/hostname) $(uname -r) $uptime_s $(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -1)"
