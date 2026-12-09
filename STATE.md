# Redmi Note 8 2021 — Custom ROM

## Şu anki durum (2026-11-21)
Telefon **LineageOS 21 (Android 14) + Magisk 31.1 root** ile çalışıyor.
- ROM: `lineage-21.0-20261109-UNOFFICIAL-arm64_bgN-signed` — AndyYan, TrebleDroid tabanlı GSI,
  b=arm64 A/B, g=GApps, N=dahili su yok. Kaynak: sourceforge.net/projects/andyyan-gsi (klasör `lineage-21-pre-qpr2-td`).
- Root: Magisk 31.1 (stok boot.img yamalı → boot_a). Root Checker "properly installed" ✓ (kullanıcı doğruladı).
- Uygulamalar: Aurora Store 4.8.4, F-Droid 2.0.3, AdAway 6.1.4, Root Checker 6.5.12, Neo Backup 8.3.18, App Manager 4.1.1, AFWall+ 4.1.0 (kararlı; 5.0 beta seçilmedi). Play'e giriş YOK (kullanıcı veri paylaşmak istemiyor).
- Kurulum sihirbazında: "Free up space" + "usage & diagnostics" KAPALI; konum + numara doğrulama açık.

## SIRADAKİ
- [ ] Kullanıcı istedi: Neo Backup / App Manager / AFWall+ kuruldu → her birine Magisk → Superuser izni + ilk ayar.
      Gereksiz uygulama kaldırma (debloat): listeyi çıkar, kullanıcıyla tek tek seç, `pm uninstall --user 0` (geri alınabilir) tercih et.
      Magisk modülleri: kullanıcı ne istediğini söylesin; önce Neo Backup ile yedek al.
- [x] **Ubuntu SUNUCU kuruldu ve doğrulandı (2026-11-21)** — ayrıntı "Ubuntu sunucu" bölümünde. Reboot testi ✓ (açılıştan ~40 sn sonra SSH).
- [x] Eski redmi-server araçları (redmi CLI, svc, panel) yeni chroot'a taşındı → `~/redmi-server/STATE.md`. Chroot'a `android` komutu (/system,/apex rbind+rslave, /dev/binderfs bind) ve root SSH (prohibit-password) eklendi.
- [ ] Ubuntu sonrası: eski Android Tailscale uygulamasını (redmi-note-8-2021 düğümü) kaldır/çıkış yap (iki TUN çakışır);
      PC'de `~/.ssh/config` kısayolu (Host redmi → redmi-sunucu, kerim, IdentityFile redmi_note8_ed25519) — kullanıcıya sorulmadı;
      Docker denemesi (opsiyonel, USER_NS/CGROUP_PIDS yok → garanti yok); kullanıcı hangi servisleri istiyor, sor.
- [ ] AdAway: kullanıcı Magisk → Settings → Systemless hosts → reboot → Superuser'da AdAway izni → AdAway "Root" modu.
      Sonra adb ile kontrol: `/system/etc/hosts` satır sayısı binlerce olmalı (şu an 2).
- [ ] Donanım testi (MIUI `*#*#6484#*#*` CIT LineageOS'ta YOK): adb ile sensör/pil/Wi-Fi/BT/SIM/kamera listesi,
      elle arama-mikrofon-kulaklık, kamera görüntüsü, parmak izi, şarj. Sorun → Ayarlar'daki "Phh Treble Settings" (MediaTek).
- [ ] İsteğe bağlı: script'e "GSI güncelle" adımı (yeni img → fastbootd → flash system, veri silinmez, root kalır;
      aynı ana sürümde kal 21→21). AndyYan ~1–2 ayda bir yayınlıyor (2026: Nis, May, Haz, Eyl, Kas).
- [ ] İsteğe bağlı: crDroid / Evolution X GSI güncel mi araştır. Kısıt: vendor A11 (MIUI 12.5) → A14 üstü riskli;
      daha yeni Android için önce MIUI 14 (A13 vendor) gerekir (veri silen iş).

## Ubuntu sunucu (chroot)
- Rootfs: Ubuntu 24.04.5 base arm64 (cdimage, sha256 ✓) → `/data/ubuntu`. İndirilen: `downloads/ubuntu/`. Betikler: `ubuntu/` (kaynak; telefona push edilir).
- `/data/ubuntu.sh {start|stop|shell|mount|umount|status|exec KOMUT}` (Android tarafı). `start` = mount + wakelock + chroot içinde `/usr/local/sbin/boot.sh`.
- `boot.sh`: sshd, cron, tailscaled (kernel TUN), `/etc/boot.d/*.sh` (şu an `batarya.sh`). `halt.sh` hepsini durdurur.
- Açılış: Magisk `/data/adb/service.d/99-ubuntu.sh` (boot_completed + 20 sn, sonra 2 dk boyunca 30 sn'de bir tekrar `start`). Log: `/data/local/tmp/ubuntu-boot.log`.
- Tailscale: düğüm `redmi-sunucu` = 100.91.86.72 (kerimakan77 hesabı). PC'den `ssh -i ~/.ssh/redmi_note8_ed25519 kerim@redmi-sunucu` ✓.
- SSH: kullanıcı `kerim` (şifresiz sudo, sadece anahtar), PC anahtarı `~/.ssh/redmi_note8_ed25519`. `ssh -i ~/.ssh/redmi_note8_ed25519 kerim@192.168.1.124` ✓ çalıştı.
- Pil: `batarya.sh` %80'de `input_suspend=1`, %75'te 0 (test edildi ✓). Ayar `/etc/default/batarya` (UST/ALT). Wi-Fi uyku politikası = hiç kapanma (2).
- **Tuzaklar (çözüldü):**
  - `devpts newinstance` mount'u shared propagation ile Android `/dev/pts`'ine yayıldı → `/dev` bind + `--make-rprivate`, `/dev/pts` bind.
  - `/data` nosuid → sudo çalışmaz → `/data/ubuntu` kendine bind + `busybox mount -o remount,bind,suid,dev` (toybox remount başarısız).
  - Android "paranoid network": chroot'ta root dışı kullanıcı aid_inet(3003)/aid_net_raw(3004) grubunda olmalı (`_apt`, `kerim` eklendi).
  - tailscaled 0x80000 fwmark'lı paketleri `main` tablosuna yolluyor, Android'de main boş → "network unreachable".
    Çözüm: `ip rule add pref 5200 fwmark 0x80000/0xff0000 lookup wlan0` (+ rmnet*). ANDROID `ip` ile eklenmeli (Ubuntu `ip` tablo adlarını bilmez,
    sessizce başarısız oldu) → `ubuntu.sh` içinde `fix_rules` + `ag_bekci` (dakikada bir, pid `/data/local/tmp/ubuntu-agbekci.pid`).
  - adb shell'den arka plan süreci başlatınca adb soket fd'lerini devralıyor → adb takılır; bekçide fd 3–20 kapatılıyor.
  - Android `/proc` hidepid=2 → `kerim` root süreçlerini göremez; `sudo pgrep` kullan. Reboot sonrası `adb root` tekrar gerekir.
  - Ubuntu iptables nf_tables → kernel 4.14'te yok → `update-alternatives --set iptables iptables-legacy` (+ip6tables). CONNMARK yok (exit-node/subnet router işlemeyebilir).
  - `pgrep -f` Android süreçlerini de görür (aynı PID ns) → guard'larda pidfile kullan.
  - systemd yok: paket kurarken `/usr/sbin/policy-rc.d` (exit 101) var; servisleri boot.sh'a ekle.
  - Hostname Android'inki (localhost); `/etc/hosts`'a localhost biloba yazıldı.

## Cihaz
- Model M1908C3JGG, kod adı `biloba`, MediaTek Helio G85 (mt6768). Stok: MIUI V12.5.9.0.RCUMIXM Global, Android 11.
- Treble ✓, dynamic partitions ✓ (super 9.1 GB), Virtual A/B, aktif slot _a, arm64.
- **Ayrı `recovery` bölümü YOK** → `fastboot flash recovery` = "partition doesn't exist". `fastboot boot <img>` ÇALIŞMIYOR.
- **fastbootd VAR** (stok recovery içinde): `adb reboot fastboot` / `fastboot reboot fastboot`. Bootloader fastboot super'a yazamaz, fastbootd yazar
  → GSI için custom recovery GEREKMEZ.
- Build userdebug → `adb root` çalışır (uid 0).

## Yapılanlar (sırayla, hepsi 2026-11-20/21)
1. Bootloader açıldı (MiUnlockTool, Linux). `ro.boot.flash.locked=0`, `orange`.
2. **OrangeFox denemesi BAŞARISIZ:** biloba için tek sürüm R11.1_0 A12 beta (supported:false). `boot_a`'ya yazıldı → BOOTLOOP
   (A12 kernel'i A11 firmware'de çöküyor). Stok boot.img geri yazılarak kurtarıldı. Hazır A11 recovery yok; derleme için disk yetmez.
3. Stok paket indirildi (5160875810 bayt, md5 682a75b4… ✓). İlk curl %98'de sessizce koptu → **boyut + hash HEP kontrol et.**
4. GSI indirildi (gz 1433211026 bayt, md5 01b6df14… ✓), açıldı (3203383296 bayt).
5. vbmeta: `fastboot --disable-verity --disable-verification flash vbmeta stock/vbmeta.img` (bootloader).
6. fastbootd: `snapshot-update cancel` (status zaten none), super doluydu → `product_a` + `system_a-cow`, `vendor_a-cow`,
   `product_a-cow` silindi (eski OTA artığı). `fastboot flash system <gsi>` OKAY (12 parça, ~3 dk). vendor_a'ya dokunulmadı.
7. `fastboot -w` (veri silindi) → reboot → ~1 dk'da açıldı, Android 14, Google kurulum sihirbazı.
8. Magisk: v31.1 (GitHub, sha256 ✓) kuruldu; telefonda stok boot.img yamalandı (boot_a md5 = stok boot.img md5 doğrulandıktan sonra);
   yamalı imajda kernel boyutu stokla aynı → `fastboot flash boot_a magisk_patched-31100_abE7V.img` → açıldı, Magisk aktif.
9. Uygulamalar: Aurora, F-Droid, AdAway → f-droid.org/repo (sha256 + imza sertifikası apksigner ile ✓).
   Root Checker → APKMirror (Chrome alt ajanı), joeykrim imzası ✓.

## Önemli tuzaklar / öğrenilenler
- **Magisk 31.1'de su İZİN PENCERESİ YOK** (sürüm notu + kaynak kod doğrulandı). Root isteyen uygulamaya
  Magisk → Superuser sekmesinden ÖNCEDEN izin verilir; yoksa logda sessizce `su: request rejected (uid)`. adb shell (2000) için de aynı.
  (`root_access=3` DB ayarı denendi, etkisiz, geri silindi.)
- Telefon kilitliyken de root istekleri reddedilir.
- PC'de **iki adb var**: `/usr/bin/adb` (34, Debian) ve SDK adb (37). Biri diğerinin sunucusunu öldürür → "cihaz yok" görünür.
  Hep SDK adb kullan: `/home/kerim/Android/Sdk/platform-tools/adb`.
- XDA'da biloba için ROM yok; "Redmi Note 8" ROM'ları ginkgo/willow (Snapdragon) → KURULMAZ. XDA otomatik okumaya 403 verir.

## Geri dönüş
- Root'u kaldır: stok `downloads/stock/boot.img` → boot_a (LineageOS açılmaya devam eder).
- MIUI'ye tam dönüş: stok tgz'yi aç → `flash_all.sh` (VERİ SİLİNİR, ~6 GB yer ister, super/product_a'yı da geri yazar).

## Kararlar
- MIUI 14'e yükseltmeden mevcut 12.5.9 (A11 vendor) üzerine kuruldu.
- Recovery yerine recovery'siz GSI (fastbootd) yolu seçildi; ROM: LineageOS 21 GApps'li.
- IMEI konusu kapandı, tekrar açma.

## Dosyalar
- `README.md` — kullanıcı için kısa kılavuz (adımlar, geri dönüş, ipuçları)
- `redmi_rom_kurulum.sh` — Türkçe menü: 1–4 kilit açma, 5 stok indir, 6 GSI indir, 7 vbmeta, 8 fastbootd+GSI yaz,
  9 wipe+açılış, 10 acil durum, 11 Magisk root, 12 uygulamalar. Komutlar elle çalıştırılıp doğrulandı;
  5–12 betik olarak baştan sona çalıştırılmadı (bash -n ✓, hash/kernel kontrolleri gerçek dosyalarla test edildi).
- `downloads/stock/` — stok tgz + boot.img, vbmeta*.img (geri dönüş)
- `downloads/gsi/` — LineageOS 21 img
- `downloads/magisk/` — Magisk-v31.1.apk, magisk_patched-31100_abE7V.img
- `downloads/apk/` — Aurora, F-Droid, AdAway, Root Checker APK'ları
- `downloads/orangefox/` — başarısız deneme, kullanılmıyor (silinebilir, ~134 MB)
- `MiUnlockTool/`, `venv/` — bootloader açma aracı
- fastboot/adb: `/home/kerim/Android/Sdk/platform-tools/`
- Disk dolu (~5 GB boş): stok tgz açılmadan saklanıyor.
