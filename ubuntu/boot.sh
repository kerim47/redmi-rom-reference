#!/bin/bash
# chroot içi açılış: servisleri başlat (systemd yok)
for fd in 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do eval "exec $fd>&-" 2>/dev/null; done   # adb/ssh soketleri miras kalmasın
mkdir -p /run/sshd /var/log; chmod 755 /run/sshd
pgrep -x sshd >/dev/null || /usr/sbin/sshd -E /var/log/sshd.log
pgrep -x cron >/dev/null || /usr/sbin/cron
if [ -x /usr/sbin/tailscaled ] && ! pgrep -x tailscaled >/dev/null; then
  nohup /usr/sbin/tailscaled --state=/var/lib/tailscale/tailscaled.state --socket=/run/tailscale/tailscaled.sock \
    ${TS_FLAGS:-} >/var/log/tailscaled.log 2>&1 &
fi
# (ip rule düzeltmesi Android tarafında: /data/ubuntu.sh ag_bekci — Ubuntu ip, Android tablo adlarını bilmez)
for f in /etc/boot.d/*.sh; do [ -x "$f" ] && "$f"; done
exit 0
