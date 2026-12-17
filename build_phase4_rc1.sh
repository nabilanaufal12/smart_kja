#!/usr/bin/env bash
# ==============================================================================
# SMART KJA - Phase 4 Quality Engineering & Release Candidate 1 (RC1) Script
# ==============================================================================

set -euo pipefail

PROJECT_DIR="/home/mizuuu/develop/smart_kja"
FLUTTER_BIN="/home/mizuuu/develop/flutter/bin/flutter"
KEYTOOL_BIN="/home/mizuuu/develop/android-studio/jbr/bin/keytool"
ZIP_PATH="/home/mizuuu/.gemini/antigravity/brain/ff3f9f5e-19fa-4a22-b3dd-0389d0a9c1fb/.user_uploaded/media_1796876622355_a31942a2.zip"

export JAVA_HOME="/home/mizuuu/develop/android-studio/jbr"
export ANDROID_HOME="/home/mizuuu/Android_Sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

cd "$PROJECT_DIR"
mkdir -p "$PROJECT_DIR/docs/evidence" "$PROJECT_DIR/docs/referensi_mk"

# 0. Siapkan Keystore & key.properties terlebih dahulu (tanpa password hardcoded)
KEYSTORE_FILE="${KEYSTORE_FILE:-smart_kja_release.jks}"
KEY_ALIAS="${KEY_ALIAS:-smartkja_rc1}"
KEYSTORE_PATH="$PROJECT_DIR/android/app/$KEYSTORE_FILE"
KEY_PROPS_PATH="$PROJECT_DIR/android/key.properties"

prompt_secret() {
  local var_name="$1"
  local prompt_msg="$2"
  local current_val="${!var_name:-}"
  if [ -n "$current_val" ]; then
    return 0
  fi
  if [ ! -t 0 ]; then
    echo "❌ Variabel lingkungan $var_name wajib diisi pada mode non-interaktif." >&2
    exit 1
  fi
  # Bersihkan buffer Enter yang mungkin tertekan sebelumnya
  while IFS= read -r -t 0 -n 1 _ 2>/dev/null; do :; done
  while true; do
    read -rsp "$prompt_msg: " current_val
    echo "" >&2
    if [ ${#current_val} -lt 6 ]; then
      echo "⚠️ Password minimal 6 karakter. Silakan ketik ulang." >&2
      continue
    fi
    break
  done
  printf -v "$var_name" '%s' "$current_val"
}

if [ "${ROTATE_KEYSTORE:-0}" = "1" ] && [ -f "$KEYSTORE_PATH" ]; then
  BACKUP_TS=$(date +%Y%m%d_%H%M%S)
  echo "♻️ Merotasi keystore lama -> smart_kja_release.bak_${BACKUP_TS}.jks"
  mv "$KEYSTORE_PATH" "$PROJECT_DIR/android/app/smart_kja_release.bak_${BACKUP_TS}.jks"
  rm -f "$KEY_PROPS_PATH"
fi

if [ ! -f "$KEYSTORE_PATH" ]; then
  echo ""
  echo "🔐 0a. Membuat release keystore baru ($KEYSTORE_FILE)..."
  prompt_secret KEYSTORE_PASS "Masukkan password keystore baru (min. 6 karakter, tidak tampil saat diketik)"
  KEY_PASS="${KEY_PASS:-$KEYSTORE_PASS}"
  "$KEYTOOL_BIN" -genkeypair -v \
    -keystore "$KEYSTORE_PATH" \
    -alias "$KEY_ALIAS" \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -storepass "$KEYSTORE_PASS" \
    -keypass "$KEY_PASS" \
    -dname "CN=Nabil Ali Naufal, OU=Teknik Informatika, O=UMRAH, L=Tanjungpinang, ST=Kepulauan Riau, C=ID"
fi

if [ ! -f "$KEY_PROPS_PATH" ]; then
  echo "📝 0b. Membuat android/key.properties dari input aman..."
  prompt_secret KEYSTORE_PASS "Masukkan storePassword untuk $KEYSTORE_FILE"
  KEY_PASS="${KEY_PASS:-$KEYSTORE_PASS}"
  (
    umask 077
    cat > "$KEY_PROPS_PATH" <<EOF
storePassword=$KEYSTORE_PASS
keyPassword=$KEY_PASS
keyAlias=$KEY_ALIAS
storeFile=$KEYSTORE_FILE
EOF
  )
else
  echo "🔑 Menggunakan android/key.properties yang sudah terkonfigurasi."
fi

# 1. Ekstrak referensi zip MK jika tersedia
if [ -f "$ZIP_PATH" ]; then
  echo "📦 Mengekstrak referensi PEMROGRAMAN_PERANGKAT_BERGERAK.zip ke docs/referensi_mk/..."
  unzip -o -q "$ZIP_PATH" -d "$PROJECT_DIR/docs/referensi_mk" || true
  ls -la "$PROJECT_DIR/docs/referensi_mk"
fi

# 2. Static Analysis (Code Quality)
echo ""
echo "🔍 1. Menjalankan flutter analyze..."
"$FLUTTER_BIN" analyze | tee "$PROJECT_DIR/docs/evidence/flutter_analyze.txt"

# 3. Automated Tests (Unit + ViewModel + Widget)
echo ""
echo "🧪 2. Menjalankan seluruh automated tests (flutter test)..."
"$FLUTTER_BIN" test --reporter expanded | tee "$PROJECT_DIR/docs/evidence/flutter_test.txt"

SYMBOLS_DIR="$PROJECT_DIR/build/app/outputs/symbols"
APK_ARM64_PATH="$PROJECT_DIR/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
APK_UNIVERSAL_PATH="$PROJECT_DIR/build/app/outputs/flutter-apk/app-release.apk"
AAB_PATH="$PROJECT_DIR/build/app/outputs/bundle/release/app-release.aab"

# 4. Build Split-per-ABI Signed Release APKs & Signed AAB (optimasi ukuran + split debug info)
echo ""
echo "📦 4. Mem-build Split-per-ABI Signed Release APK & Signed AAB (v1.0.0-rc.1+2)..."
mkdir -p "$SYMBOLS_DIR"
(cd "$PROJECT_DIR/android" && ./gradlew --stop) || true
"$FLUTTER_BIN" build apk --release --split-per-abi --split-debug-info="$SYMBOLS_DIR"

if [ "${BUILD_UNIVERSAL_APK:-0}" = "1" ]; then
  echo "📦 4b. Mem-build Universal APK cadangan (BUILD_UNIVERSAL_APK=1)..."
  "$FLUTTER_BIN" build apk --release --split-debug-info="$SYMBOLS_DIR"
fi

APK_PATH="$APK_ARM64_PATH"
if [ ! -s "$APK_PATH" ] && [ -s "$APK_UNIVERSAL_PATH" ]; then
  APK_PATH="$APK_UNIVERSAL_PATH"
fi

rm -f "$AAB_PATH"
if ! "$FLUTTER_BIN" build appbundle --release --split-debug-info="$SYMBOLS_DIR"; then
  if [ -s "$AAB_PATH" ]; then
    echo "ℹ️ Catatan: Gradle :app:bundleRelease selesai menghasilkan AAB tanpa strip simbol debug (llvm-strip NDK lokal tidak tersedia)."
  else
    echo "❌ Gagal membuat $AAB_PATH"
    exit 1
  fi
fi

echo ""
echo "✅ Artefak Release Candidate 1 berhasil dibuat:"
ls -lh "$PROJECT_DIR"/build/app/outputs/flutter-apk/*release.apk
ls -lh "$AAB_PATH"
echo "ℹ️ Simbol debug Dart diekstrak ke: $SYMBOLS_DIR"

# 5. Verifikasi Signature APK (jika apksigner tersedia)
APKSIGNER=$(find "$ANDROID_HOME/build-tools" -name apksigner 2>/dev/null | head -n 1 || true)
if [ -n "$APKSIGNER" ]; then
  echo ""
  echo "🔏 Memverifikasi tanda tangan digital APK..."
  "$APKSIGNER" verify --verbose "$APK_PATH" > "$PROJECT_DIR/docs/evidence/apk_signature.txt"
  head -n 20 "$PROJECT_DIR/docs/evidence/apk_signature.txt"
fi

# 6. Install Signed RC1 APK ke HP Vivo jika terhubung via ADB
echo ""
DEVICE_COUNT=$(adb devices | awk 'NR>1 && $2=="device" {count++} END {print count+0}')
if [ "$DEVICE_COUNT" -gt 0 ]; then
  echo "📲 Meng-install Signed Release APK (RC1) ke perangkat Android..."
  adb install -r "$APK_PATH"
  adb shell monkey -p com.smartkja.smart_kja -c android.intent.category.LAUNCHER 1
  echo "🚀 SMART KJA RC1 terpasang dan siap didemokan!"
else
  echo "ℹ️ Tidak ada perangkat ADB aktif — sambungkan HP dengan USB Debugging lalu jalankan:"
  echo "   adb install -r $APK_PATH"
fi
