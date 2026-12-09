#!/bin/bash
# /etc/boot.d/batarya.sh — pil şişmesin: %80'de şarjı durdur, %75'te devam (telefon hep prizde)
# Ayar: /etc/default/batarya içinde UST=80 ALT=75
P=/run/batarya.pid
[ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && exit 0
UST=80; ALT=75; [ -f /etc/default/batarya ] && . /etc/default/batarya
B=/sys/class/power_supply/battery
(
  trap 'echo 0 > $B/input_suspend' EXIT
  while true; do
    c=$(cat $B/capacity)
    if [ "$c" -ge "$UST" ]; then echo 1 > $B/input_suspend
    elif [ "$c" -le "$ALT" ]; then echo 0 > $B/input_suspend; fi
    sleep 60
  done
) >/dev/null 2>&1 < /dev/null &
echo $! > $P
