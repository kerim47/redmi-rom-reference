#!/system/bin/sh
# Magisk service.d: açılışta Ubuntu chroot servislerini başlat
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
sleep 20   # ağın (wlan0 tablosu) gelmesini bekle
/data/ubuntu.sh start > /data/local/tmp/ubuntu-boot.log 2>&1
# Wi-Fi koptuysa / tablo geç geldiyse yönlendirme kuralını 2 dk boyunca tekrar dene
for i in 1 2 3 4; do sleep 30; /data/ubuntu.sh start >> /data/local/tmp/ubuntu-boot.log 2>&1; done
