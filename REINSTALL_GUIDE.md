# Redmi Note 8 2021 — Yeniden Kurulum Rehberi

## Cihaz
- Model: M1908C3JGG
- Kod adı: biloba
- İşlemci: MediaTek Helio G85 (MT6768)
- Stok ROM: MIUI V12.5.9.0.RCUMIXM Global
- Stok Android: 11
- Kurulan ROM: LineageOS 21 / Android 14
- Root: Magisk 31.1

## Önemli cihaz özellikleri
- Ayrı recovery bölümü bulunmuyor.
- fastbootd kullanılmalı.
- GSI kurulumu için custom recovery gerekmiyor.
- Treble ve dynamic partitions destekleniyor.
- Aktif slot: _a
- super bölümü yaklaşık 9.1 GB.
- Vendor A11 olduğu için daha yeni Android sürümlerinde uyumluluk riski var.

## Gerekli bilgisayar araçları
Ubuntu ve Android SDK platform-tools gereklidir.

SDK adb/fastboot konumu:
`~/Android/Sdk/platform-tools/`

Sistemdeki `/usr/bin/adb` kullanılmamalı. SDK adb sürümüyle çakışma yaşanmış.

## Kurulum öncesi
- USB hata ayıklamayı aç.
- OEM kilit açmayı aç.
- Mi Kilit Açma durumu üzerinden hesabı ve cihazı ekle.
- Xiaomi'nin bekleme süresi dolmalı.
- USB hata ayıklama iznini onayla.
- Telefon şarjı en az %50 olmalı.
- Önemli telefon verilerini yedekle.

## Kurulum sırası
Orijinal `redmi_rom_kurulum.sh` betiği 12 adımlı Türkçe menü içerir:

1. Telefon hazırlığı
2. MiUnlockTool kurulumu
3. Bootloader kilidini açma
4. Kilidin açıldığını doğrulama
5. Stok MIUI paketini indirme
6. LineageOS 21 GSI indirme
7. vbmeta doğrulamasını kapatma
8. fastbootd üzerinden GSI yazma
9. Veriyi silme ve ilk açılış
10. Acil durumda stok boot'a dönüş
11. Magisk root
12. Uygulamaları yükleme

Komut:
`bash redmi_rom_kurulum.sh`

Belirli adım:
`bash redmi_rom_kurulum.sh 6`

Her adım onay ister. Orijinal betiği ve README.md dosyasını mutlaka incele.

## Kritik uyarılar
- Bootloader kilidini açmak telefondaki verileri siler.
- `fastboot -w` userdata ve metadata bölümlerini siler.
- GSI kurulumu öncesinde doğru cihaz ve bölüm bilgileri doğrulanmalı.
- product_a ve eski OTA cow bölümleri silinmişti.
- vendor_a'ya dokunulmamalı.
- Yanlış cihaz ROM'u kullanılmamalı. Ginkgo ve Willow ROM'ları biloba cihazına uygun değil.
- OrangeFox A12 denemesi bootloop oluşturmuştu. Tekrar kullanılması önerilmiyor.

## Geri dönüş
Stok boot.img ve vbmeta ile boot bölümünü kurtarmak mümkündür.
MIUI'ye tam dönüş için resmi stok fastboot paketi ve flash_all.sh gerekir.
Tam dönüşte telefon verileri silinir.

## Kaynak belgeler
- README.md
- STATE.md
- redmi_rom_kurulum.sh
- DOWNLOADS.md
- DEVICE_STATE.md
- TROUBLESHOOTING.md

Ayrıntılı teknik işlemler için orijinal STATE.md ve betik esas alınmalıdır.
