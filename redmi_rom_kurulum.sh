#!/usr/bin/env bash
# =====================================================================
#  Redmi Note 8 2021 (biloba) — Bootloader kilidi açma + LineageOS 21
#  GSI + Magisk root + uygulamalar (Ubuntu)
#
#  Cihaz : M1908C3JGG, kod adı "biloba", MediaTek Helio G85 (mt6768)
#  Stok  : MIUI V12.5.9.0.RCUMIXM Global (Android 11)
#
#  Kullanım:
#     bash redmi_rom_kurulum.sh            -> menüden adım seç
#     bash redmi_rom_kurulum.sh 3          -> sadece 3. adımı çalıştır
#
#  Her adım çalışmadan önce ne yapacağını anlatır ve onay ister.
#  Durum: 1–9 içindeki komutlar 2026-11-21 elle tek tek çalıştırıldı, LineageOS 21 açıldı.
#         5–10 bu betik halinde baştan sona henüz çalıştırılmadı (bash -n ile sözdizimi OK).
#         10 (acil durum) stok boot kısmı 2026-11-21'de kullanıldı, çalıştı.
#         11–12 (Magisk root, uygulamalar) komutları 2026-11-21 elle çalıştırıldı, çalıştı.
#
#  Neden recovery yok: biloba'da ayrı recovery bölümü yok; tek OrangeFox
#  sürümü (A12) A11 stok üzerinde BOOTLOOP yaptı. GSI için recovery gerekmez:
#  stok recovery içindeki fastbootd super bölümüne yazabiliyor.
# =====================================================================

set -euo pipefail

# ---------------------------------------------------------------------
# Ayarlar — klasör yolları ve indirme adresleri
# ---------------------------------------------------------------------
KOK="$(cd "$(dirname "$0")" && pwd)"                 # bu dosyanın klasörü (redmi_rom/)
FASTBOOT="${FASTBOOT:-/home/kerim/Android/Sdk/platform-tools/fastboot}"
ADB="${ADB:-/home/kerim/Android/Sdk/platform-tools/adb}"

# LineageOS 21 GSI (AndyYan, TrebleDroid tabanlı, arm64, GApps'li = bgN)
GSI_ADI="lineage-21.0-20261109-UNOFFICIAL-arm64_bgN-signed.img"
GSI_URL="https://sourceforge.net/projects/andyyan-gsi/files/lineage-21-pre-qpr2-td/$GSI_ADI.gz/download"
GSI_GZ_BOYUT=1433211026
GSI_GZ_MD5="01b6df14a5fb7b2683f139ea7b6c9237"
GSI_IMG_BOYUT=3203383296                            # açılmış .img boyutu
GSI_DIR="$KOK/downloads/gsi"
GSI_IMG="$GSI_DIR/$GSI_ADI"

# Magisk (root) — resmi GitHub sürümü
MAGISK_URL="https://github.com/topjohnwu/Magisk/releases/download/v31.1/Magisk-v31.1.apk"
MAGISK_SHA256="89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7"
MAGISK_DIR="$KOK/downloads/magisk"

# Uygulamalar: dosya | sha256 | indirme adresi (Root Checker APKMirror'dan elle indirildi)
APK_DIR="$KOK/downloads/apk"
APKLAR=(
  "com.aurora.store_76.apk|fd9c75d90d0f4a7c132b9b4a5a2cf1992a45e03b8d8ff988b7dcfbc0db2c4d11|https://f-droid.org/repo/com.aurora.store_76.apk"
  "org.fdroid.fdroid_2000053.apk|dac55a0d17b1edf7e7286b48cfbd70c7c52fbb32a00af062c68830a437c47959|https://f-droid.org/repo/org.fdroid.fdroid_2000053.apk"
  "org.adaway_60104.apk|0de00a58a0dbb4c4b6befc9fe1f5e53800993484baab955824798f46fbf3338e|https://f-droid.org/repo/org.adaway_60104.apk"
  "com.machiav3lli.backup_8331.apk|1485c964ba52b45c1057c2d6f7299286e456c61109f381d842c094ab5ec7e9c6|https://f-droid.org/repo/com.machiav3lli.backup_8331.apk"
  "io.github.muntashirakon.AppManager_451.apk|e1f6ba10812c74016ad626e11e27a1ae450aec2c0964a11466abb9e7a9c8ef84|https://f-droid.org/repo/io.github.muntashirakon.AppManager_451.apk"
  "dev.ukanth.ufirewall_20260801.apk|32b8ae8e687c1153d4f3a74cbcecf1078264aeda59ca102eb81537286bce5e3a|https://f-droid.org/repo/dev.ukanth.ufirewall_20260801.apk"
  "com.joeykrim.rootcheck_6.5.12.apk|cf6f0f9ea33e6e3967ec730f6d81ec55e81fb45c362b935827a406c56ae66129|"
)

# Resmi Xiaomi fastboot paketi (stoka geri dönüş ve stok boot.img için)
STOK_URL="https://bigota.d.miui.com/V12.5.9.0.RCUMIXM/biloba_global_images_V12.5.9.0.RCUMIXM_20220322.0000.00_11.0_global_682a75b494.tgz"
STOK_BOYUT=5160875810                               # byte — indirme tamam mı kontrolü için
STOK_MD5="682a75b494414112f147b3c38453d55e"
STOK_DIR="$KOK/downloads/stock"
STOK_TGZ="$STOK_DIR/biloba_V12.5.9.0_fastboot.tgz"

# ---------------------------------------------------------------------
# Yardımcı fonksiyonlar
# ---------------------------------------------------------------------
baslik() { echo; echo "=================================================="; echo " $*"; echo "=================================================="; }
onay()   { read -r -p ">> Devam edilsin mi? [e/H] " c; [[ "$c" =~ ^[eE]$ ]] || { echo "Atlandı."; return 1; }; }
hata()   { echo "HATA: $*" >&2; exit 1; }

# Telefon fastboot modunda mı? Değilse adb ile fastboot'a alır ve bekler.
fastboota_al() {
    if "$FASTBOOT" devices | grep -q fastboot; then return 0; fi
    echo "Telefon fastboot'a alınıyor (adb reboot bootloader)..."
    "$ADB" reboot bootloader || hata "adb ile telefon bulunamadı. USB hata ayıklama açık mı?"
    timeout 60 bash -c "until '$FASTBOOT' devices | grep -q fastboot; do sleep 1; done" \
        || hata "Telefon 60 sn içinde fastboot'ta görünmedi."
    "$FASTBOOT" devices
}

# Telefon fastbootd'de (userspace fastboot) mı? Değilse oraya alır.
fastbootda_al() {
    if "$FASTBOOT" getvar is-userspace 2>&1 | grep -q "is-userspace: yes"; then return 0; fi
    if "$FASTBOOT" devices | grep -q fastboot; then
        echo "Bootloader'dan fastbootd'ye geçiliyor (fastboot reboot fastboot)..."
        "$FASTBOOT" reboot fastboot
    else
        echo "Telefon fastbootd'ye alınıyor (adb reboot fastboot)..."
        "$ADB" reboot fastboot || hata "adb ile telefon bulunamadı."
    fi
    timeout 120 bash -c "until '$FASTBOOT' getvar is-userspace 2>&1 | grep -q 'is-userspace: yes'; do sleep 2; done" \
        || hata "Telefon 120 sn içinde fastbootd'de görünmedi."
    echo "fastbootd hazır."
}

# ---------------------------------------------------------------------
# ADIM 1 — Telefon hazırlığı (telefonda ELLE yapılır)
# ---------------------------------------------------------------------
adim1() {
    baslik "ADIM 1: Telefonda hazırlık (elle)"
    cat <<'EOF'
Telefonda şunları yap:
  1. Ayarlar → Telefon hakkında → "MIUI sürümü"ne 7 kez dokun
     → Geliştirici seçenekleri açılır.
  2. Ek ayarlar → Geliştirici seçenekleri:
       - "OEM kilit açma"         → AÇ
       - "USB hata ayıklama"      → AÇ
       - "Mi Kilit Açma durumu"   → "Hesap ve cihaz ekle"
         (Wi-Fi KAPALI, MOBİL VERİ açıkken yap, Mi hesabı açık olmalı)
  3. Hesap eklendikten sonra Xiaomi genelde 168 saat (7 gün) bekletir.
  4. USB kablosunu tak, telefonda çıkan "USB hata ayıklamaya izin ver"
     penceresini onayla.
Ardından bu betik telefonu kontrol eder.
EOF
    echo; echo "--- adb ile telefon bilgisi ---"
    "$ADB" devices -l
    for p in ro.product.device ro.product.model ro.build.version.incremental \
             ro.boot.flash.locked sys.oem_unlock_allowed; do
        echo "$p = $("$ADB" shell getprop "$p" 2>/dev/null | tr -d '\r')"
    done
    echo "(device=biloba olmalı; sys.oem_unlock_allowed=1 olmalı)"
}

# ---------------------------------------------------------------------
# ADIM 2 — MiUnlockTool kurulumu (Windows exe yerine Linux aracı)
# ---------------------------------------------------------------------
adim2() {
    baslik "ADIM 2: MiUnlockTool kurulumu"
    echo "GitHub'dan MiUnlockTool indirilir ve redmi_rom/venv içine kurulur."
    onay || return 0
    cd "$KOK"
    [ -d MiUnlockTool ] || git clone --depth 1 https://github.com/offici5l/MiUnlockTool.git
    [ -d venv ] || python3 -m venv venv          # gerekirse: sudo apt install python3-venv
    ./venv/bin/pip install ./MiUnlockTool/MiUnlockTool
    echo "Kuruldu: $KOK/venv/bin/miunlock"
}

# ---------------------------------------------------------------------
# ADIM 3 — Bootloader kilidini aç  (!!! TELEFONDAKİ HER ŞEY SİLİNİR !!!)
# ---------------------------------------------------------------------
adim3() {
    baslik "ADIM 3: Bootloader kilidini aç"
    cat <<'EOF'
!!! DİKKAT: Kilit açılınca telefon fabrika ayarlarına döner, tüm veri silinir.

Akış (bu oturumda böyle çalıştı):
  - Giriş yöntemi: 1 (Browser) → tarayıcıda Mi hesabıyla giriş
  - "Account Region: TR" → "dataCenterZone: Singapore" → Enter (değiştirme)
  - "Device Codename: biloba" görünür
  - "Press 'Enter' to continue — unlock" → Enter
      * 7 gün dolmadıysa: kalan süreyi söyler, hiçbir şey silinmez
      * dolduysa: "Unlock successful", telefon sıfırlanıp yeniden başlar
EOF
    onay || return 0
    fastboota_al
    "$KOK/venv/bin/miunlock"
}

# ---------------------------------------------------------------------
# ADIM 4 — Kilidin açıldığını doğrula
# ---------------------------------------------------------------------
adim4() {
    baslik "ADIM 4: Kilit açık mı kontrol"
    echo "Kilit açılınca USB hata ayıklama kapanır → ADIM 1'deki gibi tekrar aç."
    "$ADB" wait-for-device
    echo "ro.boot.flash.locked      = $("$ADB" shell getprop ro.boot.flash.locked | tr -d '\r')  (0 olmalı)"
    echo "ro.boot.verifiedbootstate = $("$ADB" shell getprop ro.boot.verifiedbootstate | tr -d '\r')  (orange olmalı)"
}

# ---------------------------------------------------------------------
# ADIM 5 — Resmi stok fastboot paketini indir (geri dönüş için ŞART)
# ---------------------------------------------------------------------
adim5() {
    baslik "ADIM 5: Stok ROM indirme (geri dönüş yedeği)"
    echo "Resmi Xiaomi fastboot paketi (~5.2 GB) indirilir, boot.img + vbmeta'lar çıkarılır."
    echo "Yarıda kalırsa tekrar çalıştır, kaldığı yerden devam eder."
    echo "(İlk denemede curl %98'de sessizce koptu → boyut + md5 her zaman kontrol edilir.)"
    onay || return 0
    mkdir -p "$STOK_DIR"
    curl -L -C - --retry 5 -o "$STOK_TGZ" "$STOK_URL"
    [ "$(stat -c %s "$STOK_TGZ")" -eq "$STOK_BOYUT" ] || hata "Stok paket boyutu tutmuyor, tekrar çalıştır."
    echo "$STOK_MD5  $STOK_TGZ" | md5sum -c - || hata "Stok paket md5 tutmuyor!"

    # Paketten sadece gereken img'ler (tamamını açmak ~6 GB yer ister)
    cd "$STOK_DIR"
    tar -xzf "$STOK_TGZ" --wildcards --strip-components=2 \
        '*/images/boot.img' '*/images/vbmeta.img' '*/images/vbmeta_system.img' '*/images/vbmeta_vendor.img'
    ls -l "$STOK_DIR"/*.img
}

# ---------------------------------------------------------------------
# ADIM 6 — LineageOS 21 GSI indir
# ---------------------------------------------------------------------
adim6() {
    baslik "ADIM 6: LineageOS 21 GSI indirme"
    echo "~1.4 GB .gz indirilir, md5 kontrol edilir, açılır (~3.2 GB), .gz silinir."
    echo "Gereken boş disk: ~4.7 GB (açarken ikisi birden durur)."
    onay || return 0
    mkdir -p "$GSI_DIR"; cd "$GSI_DIR"
    if [ ! -f "$GSI_IMG" ]; then
        curl -L -C - --retry 5 -o "$GSI_ADI.gz" "$GSI_URL"
        [ "$(stat -c %s "$GSI_ADI.gz")" -eq "$GSI_GZ_BOYUT" ] || hata "GSI boyutu tutmuyor, tekrar çalıştır."
        echo "$GSI_GZ_MD5  $GSI_ADI.gz" | md5sum -c - || hata "GSI md5 tutmuyor!"
        gunzip "$GSI_ADI.gz"                         # .gz'yi açar ve siler
    fi
    [ "$(stat -c %s "$GSI_IMG")" -eq "$GSI_IMG_BOYUT" ] || hata "Açılmış GSI boyutu tutmuyor."
    ls -l "$GSI_IMG"
}

# ---------------------------------------------------------------------
# ADIM 7 — vbmeta: doğrulamayı kapat (bootloader modunda)
# ---------------------------------------------------------------------
adim7() {
    baslik "ADIM 7: Doğrulamayı kapat (vbmeta)"
    cat <<'EOF'
Stok vbmeta.img, verity + verification kapalı olarak vbmeta'ya yazılır.
Böylece telefon değiştirilmiş system bölümünü reddetmez.
Veri SİLMEZ. Stok MIUI bununla da açılır.
EOF
    onay || return 0
    fastboota_al
    "$FASTBOOT" getvar unlocked 2>&1 | grep -q "unlocked: yes" || hata "Bootloader kilitli görünüyor!"
    "$FASTBOOT" --disable-verity --disable-verification flash vbmeta "$STOK_DIR/vbmeta.img"
}

# ---------------------------------------------------------------------
# ADIM 8 — fastbootd: super'da yer aç + GSI'yı system'e yaz
# ---------------------------------------------------------------------
adim8() {
    baslik "ADIM 8: GSI'yı system bölümüne yaz (fastbootd)"
    cat <<'EOF'
Bootloader fastboot'u super bölümüne YAZAMAZ; stok recovery içindeki fastbootd yazar.
super = 9.1 GB ve doluydu (system + vendor + product + eski OTA'dan kalan -cow bölümleri).
Yer açmak için:
  - snapshot-update cancel   (yarım kalmış OTA anlık görüntüsü varsa iptal)
  - product_a silinir        (GSI kendi product'ını system içinde taşır)
  - *_a-cow bölümleri silinir (eski OTA artığı)
vendor_a'ya DOKUNULMAZ (GSI stok vendor'u kullanır).
Ardından GSI yazılır (~3 dakika, 12 parça). "Invalid sparse file format" uyarısı normaldir.
EOF
    onay || return 0
    fastbootda_al
    "$FASTBOOT" getvar snapshot-update-status 2>&1 | head -1
    "$FASTBOOT" snapshot-update cancel || true
    for p in product_a system_a-cow vendor_a-cow product_a-cow; do
        if "$FASTBOOT" getvar "is-logical:$p" 2>&1 | grep -q "is-logical:$p: yes"; then
            "$FASTBOOT" delete-logical-partition "$p"
        fi
    done
    echo "--- super'da kalan mantıksal bölümler ---"
    "$FASTBOOT" getvar all 2>&1 | grep -E "is-logical:.*: yes" || true
    "$FASTBOOT" flash system "$GSI_IMG"
}

# ---------------------------------------------------------------------
# ADIM 9 — Veriyi sil + aç + kontrol  (!!! TÜM VERİ SİLİNİR !!!)
# ---------------------------------------------------------------------
adim9() {
    baslik "ADIM 9: Veri silme + ilk açılış"
    cat <<'EOF'
!!! DİKKAT: fastboot -w → userdata + metadata silinir, telefondaki HER ŞEY gider.
MIUI verisiyle GSI açılmaz, bu yüzden şart.
"not automatically formatting" ve "cache not found" uyarıları normaldir;
Android ilk açılışta kendisi biçimlendirir.
İlk açılış ~1–10 dk sürer (2026-11-21'de ~1 dk sürdü).
EOF
    onay || return 0
    fastbootda_al
    "$FASTBOOT" -w
    "$FASTBOOT" reboot
    echo "Açılış bekleniyor (en fazla 10 dk)..."
    timeout 600 bash -c "until [ \"\$('$ADB' shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')\" = 1 ]; do sleep 10; done" \
        || hata "10 dk'da açılmadı → ADIM 10 (acil durum)."
    echo "Android      : $("$ADB" shell getprop ro.build.version.release | tr -d '\r')  (14 olmalı)"
    echo "LineageOS    : $("$ADB" shell getprop ro.lineage.version | tr -d '\r')"
    echo "Açık ekran   : $("$ADB" shell dumpsys window | grep -m1 mCurrentFocus)"
    echo "Kurulum tamam. Test et: Wi-Fi, SIM/arama/SMS/veri, kamera, BT, ses, parmak izi, şarj."
}

# ---------------------------------------------------------------------
# ADIM 10 — ACİL DURUM: stoka geri dön
# ---------------------------------------------------------------------
adim10() {
    baslik "ADIM 10: Acil durum — stoka geri dönüş"
    cat <<'EOF'
Telefon açılmıyorsa: Ses Kısma + Güç basılı tut → fastboot ekranı.
  a) Sadece boot bozulduysa (ör. OrangeFox bootloop'u): stok boot.img + vbmeta yazılır.
  b) GSI'dan MIUI'ye tam dönüş: stok paketi açıp flash_all.sh çalıştır
     (VERİ SİLİNİR, bootloader açık kalır). Paket açılınca ~6 GB yer ister.
     flash_all.sh super'ı da yeniden yazar → silinen product_a geri gelir.
Bu adım (a)'yı yapar.
EOF
    onay || return 0
    fastboota_al
    "$FASTBOOT" flash boot_a "$STOK_DIR/boot.img"
    "$FASTBOOT" flash boot_b "$STOK_DIR/boot.img"
    "$FASTBOOT" flash vbmeta "$STOK_DIR/vbmeta.img"
    "$FASTBOOT" reboot
    echo "Hâlâ açılmıyorsa (b): tar -xzf \"$STOK_TGZ\" ve paketteki flash_all.sh."
}

# ---------------------------------------------------------------------
# ADIM 11 — Magisk ile root (boot_a yamalanır, veri SİLİNMEZ)
# ---------------------------------------------------------------------
adim11() {
    baslik "ADIM 11: Magisk root"
    cat <<'EOF'
1) Magisk indirilir (sha256 kontrol), telefona kurulur, stok boot.img telefona gönderilir.
2) SEN telefonda: Magisk → Install → Select and Patch a File → Download/stock_boot.img → LET'S GO.
3) Yamalı dosya PC'ye alınır, kernel boyutu stokla aynı mı kontrol edilir, onayla boot_a'ya yazılır.
Not: Magisk 31.1'de root İZİN PENCERESİ YOK. Root isteyen uygulamaya
     Magisk → Superuser sekmesinden ÖNCEDEN izin verilir; yoksa sessizce reddedilir.
Geri dönüş: ADIM 10 (stok boot.img → boot_a).
EOF
    onay || return 0
    mkdir -p "$MAGISK_DIR"; cd "$MAGISK_DIR"
    [ -f Magisk-v31.1.apk ] || curl -L -o Magisk-v31.1.apk "$MAGISK_URL"
    echo "$MAGISK_SHA256  Magisk-v31.1.apk" | sha256sum -c - || hata "Magisk sha256 tutmuyor!"
    "$ADB" install -r Magisk-v31.1.apk
    "$ADB" push "$STOK_DIR/boot.img" /sdcard/Download/stock_boot.img
    read -r -p ">> Telefonda yamalama bitince ('All done!') Enter'a bas... " _
    F=$("$ADB" shell 'ls -t /sdcard/Download/magisk_patched*.img' | head -1 | tr -d '\r')
    [ -n "$F" ] || hata "Yamalı dosya bulunamadı."
    "$ADB" pull "$F" .
    YAMA="$MAGISK_DIR/$(basename "$F")"
    python3 - "$YAMA" "$STOK_DIR/boot.img" <<'PY' || hata "Yamalı imaj kontrolü başarısız."
import struct,sys
y,s=[open(f,'rb').read(48) for f in sys.argv[1:3]]
assert y[:8]==b'ANDROID!', 'boot imajı değil'
ky,ks=struct.unpack('<I',y[8:12])[0],struct.unpack('<I',s[8:12])[0]
print('kernel yamalı/stok:',ky,ks); assert ky==ks, 'kernel değişmiş!'
PY
    echo "boot_a'ya yazılacak: $YAMA"
    onay || return 0
    fastboota_al
    "$FASTBOOT" flash boot_a "$YAMA"
    "$FASTBOOT" reboot
    echo "Açılınca: magisk -V → 31100 olmalı. Uygulamalara izni Magisk → Superuser'dan ver."
}

# ---------------------------------------------------------------------
# ADIM 12 — Uygulamalar (Play'e giriş yapmadan)
# ---------------------------------------------------------------------
adim12() {
    baslik "ADIM 12: Aurora, F-Droid, AdAway, Neo Backup, App Manager, AFWall+, Root Checker"
    cat <<'EOF'
Hepsi sha256 kontrolüyle kurulur (F-Droid resmi deposu; Root Checker APKMirror,
joeykrim imzası). Kurulumdan sonra telefonda:
  - Aurora Store: giriş ekranında "Anonymous" seç (Google hesabı yok).
  - AdAway: Magisk → Settings → "Systemless hosts" → telefonu yeniden başlat →
            Magisk → Superuser'da AdAway'e izin ver → AdAway'de "Root" seç → engellemeyi aç.
  - Root Checker: Magisk → Superuser'da izin ver → Verify Root.
EOF
    onay || return 0
    mkdir -p "$APK_DIR"; cd "$APK_DIR"
    for satir in "${APKLAR[@]}"; do
        IFS='|' read -r f h u <<<"$satir"
        if [ ! -f "$f" ]; then
            [ -n "$u" ] || { echo "ATLANDI: $f yok (elle indirilmesi gerek)"; continue; }
            curl -L -o "$f" "$u"
        fi
        echo "$h  $f" | sha256sum -c - || hata "$f sha256 tutmuyor!"
        "$ADB" install -r "$f"
    done
}

# ---------------------------------------------------------------------
# Menü
# ---------------------------------------------------------------------
menu() {
    cat <<'EOF'

 Redmi Note 8 2021 (biloba) — adımlar
   1) Telefon hazırlığı + kontrol
   2) MiUnlockTool kur
   3) Bootloader kilidini aç        (VERİ SİLİNİR)
   4) Kilit açık mı kontrol
   5) Stok ROM indir (geri dönüş yedeği)
   6) LineageOS 21 GSI indir
   7) Doğrulamayı kapat (vbmeta)
   8) Super'da yer aç + GSI yaz      (fastbootd)
   9) Veri sil + aç + kontrol        (VERİ SİLİNİR)
  10) Acil durum: stoka geri dön
  11) Magisk root                    (boot_a yamalanır)
  12) Uygulamalar (Aurora, F-Droid, AdAway, Neo Backup, App Manager, AFWall+, Root Checker)
   q) Çıkış
EOF
    read -r -p "Seçim: " s
    case "$s" in [1-9]|1[0-2]) "adim$s" ;; q|Q) exit 0 ;; *) echo "Geçersiz." ;; esac
}

if [ $# -ge 1 ]; then "adim$1"; else while true; do menu; done; fi
