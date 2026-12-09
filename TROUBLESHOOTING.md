# Sorun Giderme ve Teknik Notlar

## ADB sürüm çakışması
Bilgisayarda iki adb sürümü vardı:
- /usr/bin/adb (34)
- Android SDK adb (37)

Birinin diğerinin sunucusunu durdurması nedeniyle cihaz kaybolabiliyordu.

Her zaman şu sürümü kullan:
`~/Android/Sdk/platform-tools/adb`

## Recovery ve fastboot
- Biloba cihazında ayrı recovery bölümü yok.
- fastboot flash recovery çalışmaz.
- fastboot boot <img> çalışmıyor.
- GSI yazma işlemi stok recovery içindeki fastbootd ile yapılıyor.

## OrangeFox bootloop
Biloba için denenen OrangeFox R11.1_0 A12 beta, A11 firmware üzerinde bootloop oluşturdu.
Stok boot.img geri yazılarak cihaz kurtarıldı.
Bu imajı yeniden kullanma.

## Super bölümünde alan sorunu
Super dolu olduğunda eski OTA kalıntıları bulunmuştu.
fastbootd içinde snapshot-update cancel ve eski cow/product bölümlerinin temizlenmesiyle yer açıldı.
vendor_a korunmuştu.
Bölüm silme işlemleri yalnızca doğru cihaz ve durum doğrulandıktan sonra yapılmalı.

## Stok ROM indirmesi
İlk curl indirmesi %98 civarında kesilmişti.
İndirme sonrası dosya boyutu ve MD5 mutlaka kontrol edilmeli.

## Magisk
Magisk 31.1'de root izin penceresi görünmüyor.
Root isteyen uygulamalara Magisk > Superuser içinden önceden izin verilmeli.

## Ubuntu chroot
- devpts mount propagation sorunu: /dev bind ve private propagation kullanıldı.
- /data nosuid nedeniyle sudo sorunu: bind mount ve suid/dev remount uygulandı.
- Android paranoid network: aid_inet ve aid_net_raw grupları gerekti.
- tailscaled fwmark yönlendirmesi için Android ip komutuyla routing rule eklendi.
- Android /proc hidepid=2 nedeniyle root süreçleri sudo pgrep ile kontrol edilmeli.
- Android iptables nftables, kernel 4.14 ile uyumsuzdu; iptables-legacy seçildi.
- systemd yok; servisler boot.sh içine eklenmeli.

Ayrıntılı komutlar ve çözümler orijinal STATE.md içinde bulunur.
