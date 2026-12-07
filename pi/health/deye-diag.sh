#!/bin/sh
# One line of system health per minute, written to the SD card (/var/log is in RAM and lost on a freeze),
# plus any new warnings from the journal. Used to find why the Pi freezes. Installed by tools/card.sh health.
DIR=/var/lib/deye-diag
LOG=$DIR/diag.log
STAMP=$DIR/last
mkdir -p "$DIR"
if [ -f "$LOG" ] && [ "$(stat -c %s "$LOG")" -gt 2000000 ]; then mv -f "$LOG" "$LOG.1"; fi
now=$(date +%s)
since=$(cat "$STAMP" 2>/dev/null)
case "$since" in ''|*[!0-9]*) since=$((now - 90)) ;; esac
[ "$since" -le "$now" ] || since=$((now - 90))  # clock jumped back (fake-hwclock before NTP)
{
  mem=$(awk '/^(MemAvailable|MemFree|SwapTotal|SwapFree):/ { v[$1] = int($2 / 1024) }
    END { printf "avail=%dM free=%dM swapfree=%d/%dM", v["MemAvailable:"], v["MemFree:"], v["SwapFree:"], v["SwapTotal:"] }' /proc/meminfo)
  temp=$(awk '{ printf "%.0fC", $1 / 1000 }' /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
  dstate=$(ps -eo stat= | grep -c '^D')
  top=$(ps -eo rss=,comm= --sort=-rss | head -3 | awk '{ printf " %s:%dM", $2, $1 / 1024 }')
  printf '%s up=%ss load=%s %s temp=%s D=%s top:%s\n' "$(date -Iseconds)" "$(cut -d. -f1 /proc/uptime)" \
    "$(cut -d' ' -f1-3 /proc/loadavg | tr ' ' /)" "$mem" "$temp" "$dstate" "$top"
  journalctl -q --no-pager -o short-iso -p warning --since=@"$since" --until=@"$now" 2>/dev/null \
    | tail -n 40 | cut -c1-300 | sed 's/^/  ! /'
} >> "$LOG" 2>&1
echo "$now" > "$STAMP"
sync "$LOG" "$STAMP" 2>/dev/null || sync
