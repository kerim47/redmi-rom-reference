# Redmi Note 8 2021 (biloba) — LineageOS 21 + root

Redmi Note 8 2021'e (M1908C3JGG, kod adı `biloba`, MediaTek Helio G85) bu projede kurulanlar:

- **ROM:** LineageOS 21 (Android 14). AndyYan'ın TrebleDroid tabanlı GSI'ı (`arm64_bgN`: Google uygulamaları dahil).
- **Root:** Magisk 31.1.
- **Uygulamalar:** Aurora Store (Play uygulamaları, Google hesabı olmadan), F-Droid, AdAway (reklam engelleme), Root Checker.

Telefonda ayrı bir recovery bölümü yok ve çalışan bir custom recovery de yok. ROM, stok recovery'nin içindeki
**fastbootd** üzerinden yazılıyor.

## Gerekenler
- Ubuntu bilgisayar, Android SDK platform-tools (`~/Android/Sdk/platform-tools/`). **SDK'daki adb'yi kullan.**
  Sistemdeki `/usr/bin/adb` başka bir sürüm ve bağlantıyı koparıyor.
- İyi bir USB kablosu ve en az %50 şarj.
- Yaklaşık 10 GB boş disk.

## Kullanım
```bash
bash redmi_rom_kurulum.sh        # menü
bash redmi_rom_kurulum.sh 9      # sadece 9. adım
```
Her adım ne yapacağını anlatır ve onay ister.

| Adım | Ne yapar | Veri silinir mi? |
|---|---|---|
| 1–4 | Telefon hazırlığı, MiUnlockTool, bootloader kilidini açma, kontrol | **3: EVET** |
| 5 | Stok MIUI paketini indirir (geri dönüş için) | hayır |
| 6 | LineageOS 21 GSI'ı indirir | hayır |
| 7 | Doğrulamayı kapatır (vbmeta) | hayır |
| 8 | fastbootd'de super bölümünde yer açar, GSI'ı yazar | hayır |
| 9 | Veriyi siler, ilk açılış | **EVET** |
| 10 | Acil durum: stok boot'a geri dönüş | hayır |
| 11 | Magisk root (boot_a yamalanır) | hayır |
| 12 | Aurora, F-Droid, AdAway, Root Checker | hayır |

## Bilmen gerekenler
- **Root izni:** Magisk 31.1'de izin penceresi yok. Root isteyen uygulamaya
  **Magisk → Superuser** sekmesinden önceden izin ver. İzin verilmeyen uygulamaya root verilmez.
- **AdAway:** Magisk → Settings → *Systemless hosts* → yeniden başlat → Superuser'da AdAway'e izin ver → AdAway'de *Root* modunu seç.
- **Aurora Store:** Girişte *Anonymous* seç. Ücretli uygulamalar ve bazı bankacılık uygulamaları çalışmayabilir.
- **Donanım test menüsü** (`*#*#6484#*#*`) MIUI'ye aitti, LineageOS'ta yok.
- **Güncelleme:** OTA yok. Yeni img → `adb reboot fastboot` → `fastboot flash system yeni.img` → `fastboot reboot`.
  Aynı ana sürümde (21) veri silinmez, root da kalır.

## Geri dönüş
- **Root'u kaldırmak:** `fastboot flash boot_a downloads/stock/boot.img`
- **Telefon açılmıyorsa:** Ses Kısma + Güç → fastboot ekranı → adım 10.
- **MIUI'ye tam dönüş:** `downloads/stock/biloba_V12.5.9.0_fastboot.tgz` paketini aç → `flash_all.sh` (veri silinir).

## Klasörler
- `downloads/stock/`: stok paket, boot.img, vbmeta
- `downloads/gsi/`: LineageOS img
- `downloads/magisk/`: Magisk APK ve yamalı boot
- `downloads/apk/`: uygulama APK'ları (hepsinin sha256 ve imzası kontrol edildi)
- `downloads/orangefox/`: başarısız deneme (bootloop yaptı), kullanılmıyor
- `STATE.md`: ayrıntılı durum, yapılanlar ve öğrenilenler
