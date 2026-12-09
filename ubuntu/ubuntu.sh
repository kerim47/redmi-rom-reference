#!/system/bin/sh
# Telefonda: /data/ubuntu.sh {mount|shell|start|stop|umount|status}
# Ubuntu 24.04 chroot (/data/ubuntu). Magisk root ile çalışır.
R=/data/ubuntu
BB=/data/adb/magisk/busybox
PATH_IN=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

is_mounted() { grep -q " $1 " /proc/mounts; }

do_mount() {
  # /data nosuid → sudo için kökü suid ile kendine bind et
  is_mounted $R || { mount -o bind $R $R; $BB mount -o remount,bind,suid,dev $R $R; }
  is_mounted $R/proc || mount -t proc proc $R/proc
  is_mounted $R/sys || mount -t sysfs sysfs $R/sys
  # /dev private bind: chroot içindeki mount'lar Android'e yayılmasın
  is_mounted $R/dev || { mount -o bind /dev $R/dev; mount --make-rprivate $R/dev 2>/dev/null || $BB mount --make-rprivate $R/dev; }
  is_mounted $R/dev/pts || mount -o bind /dev/pts $R/dev/pts
  mkdir -p $R/dev/shm; is_mounted $R/dev/shm || mount -t tmpfs -o mode=1777 tmpfs $R/dev/shm
  is_mounted $R/run || mount -t tmpfs -o mode=755 tmpfs $R/run
  mkdir -p $R/run/sshd $R/run/lock; chmod 755 $R/run/sshd; chown 0:0 $R/run/sshd
  is_mounted $R/tmp || mount -t tmpfs -o mode=1777 tmpfs $R/tmp
  mkdir -p $R/sdcard; is_mounted $R/sdcard || mount -o bind /sdcard $R/sdcard 2>/dev/null
  # DNS: Android'de resolv.conf yok
  [ -s $R/etc/resolv.conf.keep ] || printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > $R/etc/resolv.conf
  echo "biloba" > $R/etc/hostname
  # Android sistemi chroot içinde (dumpsys/cmd/settings/reboot için): rbind + rslave (geri yayılmasın)
  for d in system vendor apex linkerconfig product system_ext odm; do
    [ -d /$d ] || continue; mkdir -p $R/$d
    is_mounted $R/$d || { $BB mount -o rbind /$d $R/$d && $BB mount --make-rslave $R/$d; }
  done
  [ -d /dev/binderfs ] && { mkdir -p $R/dev/binderfs; is_mounted $R/dev/binderfs || mount -o bind /dev/binderfs $R/dev/binderfs; }
  # TUN cihazı (tailscale)
  [ -e /dev/net/tun ] || { mkdir -p /dev/net; mknod /dev/net/tun c 10 200; }
}

# tailscaled 0x80000 işaretli paketleri main tablosuna yollar; Android'de main boş → aktif ağ tablolarına yönlendir
fix_rules() {
  for t in $(ip rule | grep -oE 'lookup (wlan[0-9]+|rmnet[^ ]*)' | awk '{print $2}' | sort -u); do
    ip rule | grep -q "fwmark 0x80000/0xff0000 lookup $t" || ip rule add pref 5200 fwmark 0x80000/0xff0000 lookup $t
  done
}
ag_bekci() {  # arka planda dakikada bir kontrol (Wi-Fi/mobil değişince tablo yeniden oluşur)
  P=/data/local/tmp/ubuntu-agbekci.pid
  [ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && return
  ( for fd in 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do eval "exec $fd>&-"; done
    while true; do fix_rules; sleep 60; done ) >/dev/null 2>&1 </dev/null &
  echo $! > $P
}

in_chroot() { $BB chroot $R /usr/bin/env -i HOME=/root TERM=${TERM:-xterm} PATH=$PATH_IN LANG=C.UTF-8 "$@"; }

case "$1" in
  mount) do_mount ;;
  # setsid -c: su -c ile gelince bash terminalin sahibi olsun (yoksa 'cannot set terminal process group', Ctrl+C/Z bozuk)
  shell) do_mount; in_chroot /bin/sh -c 'cd /root && exec /usr/bin/setsid -w -c /bin/bash -l' ;;
  start) do_mount; fix_rules; ag_bekci; echo ubuntu-sunucu > /sys/power/wake_lock;  # CPU derin uykuya girmesin (ağ kopmasın)
    [ -x $R/usr/local/sbin/boot.sh ] && in_chroot /usr/local/sbin/boot.sh ;;
  stop) [ -f /data/local/tmp/ubuntu-agbekci.pid ] && kill $(cat /data/local/tmp/ubuntu-agbekci.pid) 2>/dev/null; echo ubuntu-sunucu > /sys/power/wake_unlock 2>/dev/null; [ -x $R/usr/local/sbin/halt.sh ] && in_chroot /usr/local/sbin/halt.sh ;;
  umount)
    for m in odm system_ext product linkerconfig apex vendor system sdcard tmp run dev/binderfs dev/shm dev/pts dev sys proc; do is_mounted $R/$m && umount -l $R/$m; done
    is_mounted $R && umount -l $R ;;
  status) grep " $R" /proc/mounts ;;
  exec) shift; do_mount; in_chroot "$@" ;;
  *) echo "kullanım: $0 {mount|shell|start|stop|umount|status|exec KOMUT}" ;;
esac
