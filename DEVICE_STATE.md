# Cihazın Son Bilinen Durumu

Kaynak: Orijinal STATE.md
Son kayıt tarihi: 2026-11-21

## Kurulu sistem
- LineageOS 21 / Android 14
- AndyYan TrebleDroid tabanlı arm64_bgN GSI
- Magisk 31.1 root
- Bootloader açık
- Aktif slot: _a
- Root Checker tarafından root doğrulanmış.

## Kurulu uygulamalar
- Aurora Store 4.8.4
- F-Droid 2.0.3
- AdAway 6.1.4
- Root Checker 6.5.12
- Neo Backup 8.3.18
- App Manager 4.1.1
- AFWall+ 4.1.0

Google Play hesabıyla giriş yapılmadı.

## Ubuntu sunucusu
- Ubuntu 24.04.5 arm64 rootfs
- Android üzerinde /data/ubuntu konumunda chroot
- SSH ve cron yapılandırılmış.
- Tailscale düğümü: redmi-sunucu
- Pil kontrol betiği: %80 şarjda durdurma, %75'te yeniden başlatma
- SSH bağlantısı PC'den test edilmiş.
- Android açılışında Ubuntu servislerini başlatan Magisk service.d betiği bulunuyor.

## Sonraki işler
- Neo Backup, App Manager ve AFWall+ için Magisk Superuser izinlerini kontrol et.
- Debloat öncesinde Neo Backup ile yedek al.
- AdAway Systemless hosts ayarını tamamla.
- Sensör, pil, Wi-Fi, Bluetooth, SIM, kamera, parmak izi ve şarj testlerini yap.
- İstenirse GSI güncelleme adımı ekle.
- Tailscale ve SSH yapılandırmasını kontrol et.

Ayrıntılı teknik durum, geçmiş işlemler ve sorunlar STATE.md içinde korunmuştur.
